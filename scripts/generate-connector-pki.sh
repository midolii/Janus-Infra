#!/usr/bin/env bash

set -Eeuo pipefail

server_identity="${1:?用法：generate-connector-pki.sh <服务端 IP 或 DNS 名称> [输出目录]}"
repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
output_directory="${2:-${repo_root}/runtime/connector-pki}"

command -v openssl >/dev/null 2>&1 || {
  printf '缺少 openssl，无法生成连接器证书。\n' >&2
  exit 1
}

if [[ -e "${output_directory}" ]]; then
  printf '拒绝覆盖已有证书目录：%s\n' "${output_directory}" >&2
  exit 1
fi

if [[ "${server_identity}" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]] ||
  [[ "${server_identity}" == *:* ]]; then
  subject_alt_name="IP:${server_identity}"
else
  subject_alt_name="DNS:${server_identity}"
fi

umask 077
mkdir -p -- "$(dirname -- "${output_directory}")"
mkdir -- "${output_directory}"

openssl ecparam -name prime256v1 -genkey -noout \
  -out "${output_directory}/ca.key"
openssl req -x509 -new -sha256 -days 3650 \
  -key "${output_directory}/ca.key" \
  -subj "/CN=Janus Connector Local CA" \
  -out "${output_directory}/ca.crt"

openssl ecparam -name prime256v1 -genkey -noout \
  -out "${output_directory}/server.key"
openssl req -new -sha256 \
  -key "${output_directory}/server.key" \
  -subj "/CN=${server_identity}" \
  -out "${output_directory}/server.csr"
printf '%s\n' \
  'basicConstraints=critical,CA:FALSE' \
  'keyUsage=critical,digitalSignature,keyEncipherment' \
  'extendedKeyUsage=serverAuth' \
  "subjectAltName=${subject_alt_name}" \
  >"${output_directory}/server.ext"
openssl x509 -req -sha256 -days 825 \
  -in "${output_directory}/server.csr" \
  -CA "${output_directory}/ca.crt" \
  -CAkey "${output_directory}/ca.key" \
  -CAcreateserial \
  -extfile "${output_directory}/server.ext" \
  -out "${output_directory}/server.crt"

openssl ecparam -name prime256v1 -genkey -noout \
  -out "${output_directory}/client.key"
openssl req -new -sha256 \
  -key "${output_directory}/client.key" \
  -subj "/CN=Janus Private Backend" \
  -out "${output_directory}/client.csr"
printf '%s\n' \
  'basicConstraints=critical,CA:FALSE' \
  'keyUsage=critical,digitalSignature,keyEncipherment' \
  'extendedKeyUsage=clientAuth' \
  >"${output_directory}/client.ext"
openssl x509 -req -sha256 -days 825 \
  -in "${output_directory}/client.csr" \
  -CA "${output_directory}/ca.crt" \
  -CAkey "${output_directory}/ca.key" \
  -CAcreateserial \
  -extfile "${output_directory}/client.ext" \
  -out "${output_directory}/client.crt"

chmod 0600 "${output_directory}"/*.key
chmod 0644 "${output_directory}"/*.crt
openssl verify -CAfile "${output_directory}/ca.crt" \
  -purpose sslserver "${output_directory}/server.crt"
openssl verify -CAfile "${output_directory}/ca.crt" \
  -purpose sslclient "${output_directory}/client.crt"

printf '连接器双向 TLS 文件已写入：%s\n' "${output_directory}"
printf '请勿把 ca.key 复制到网关或私有后端。\n'

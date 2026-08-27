#!/usr/bin/env bash

set -Eeuo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
output_path="${1:-${repo_root}/runtime/connector-token}"

if [[ -e "${output_path}" ]]; then
  printf '拒绝覆盖已有连接器令牌：%s\n' "${output_path}" >&2
  exit 1
fi

command -v openssl >/dev/null 2>&1 || {
  printf '缺少 openssl，无法生成高强度随机令牌。\n' >&2
  exit 1
}

umask 077
mkdir -p -- "$(dirname -- "${output_path}")"
openssl rand -base64 48 >"${output_path}"
chmod 0600 "${output_path}"
printf '连接器令牌已写入：%s\n' "${output_path}"

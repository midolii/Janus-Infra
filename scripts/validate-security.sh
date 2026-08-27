#!/usr/bin/env bash

set -Eeuo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

fail() {
  printf '安全校验失败：%s\n' "$1" >&2
  exit 1
}

if grep -R -n -E \
  '^[[:space:]]*(JANUS_.*BIND|bindAddr|proxyBindAddr|localIP|Environment=HOST|bind)[[:space:]=].*(0\.0\.0\.0|::)(["[:space:]]|$)' \
  --include='*.example' --include='*.toml' --include='*.service' --include='Caddyfile' \
  "${repo_root}/environments" "${repo_root}/roles"; then
  fail "部署文件中存在通配监听地址"
fi

if grep -R -n -E 'path .*\/ws\/\*|reverse_proxy .*\/ws' \
  "${repo_root}/roles/gateway"; then
  fail "网关配置公开了原始 /ws/*"
fi

if find "${repo_root}" -path '*/secrets/*' -type f -print -quit | grep -q .; then
  fail "仓库目录中存在 secrets 文件"
fi

if command -v caddy >/dev/null 2>&1; then
  JANUS_DOMAIN=janus.example.invalid JANUS_GATEWAY_BIND=127.0.0.1 \
    caddy validate --config "${repo_root}/roles/gateway/providers/caddy/Caddyfile"
fi

if command -v frps >/dev/null 2>&1; then
  (
    set -a
    # 只为 verify 提供非敏感样例变量；认证令牌仍从权限受限文件读取。
    source "${repo_root}/environments/current/current.env.example"
    set +a
    frps verify -c "${repo_root}/roles/connector/providers/frp/server.toml.example"
  )
fi

if command -v frpc >/dev/null 2>&1; then
  (
    set -a
    source "${repo_root}/environments/current/current.env.example"
    set +a
    frpc verify -c "${repo_root}/roles/connector/providers/frp/client.toml.example"
  )
fi

printf '安全校验通过。\n'

# 公网网关角色

网关是当前拓扑中唯一允许公开监听的角色，并且仍必须绑定明确的入口 IP。

- `/api/v1/*` 转发到私有连接器出口，其中包含 REST、SSE 与受保护 WebSocket。
- `/api/janus/*`、`/_serverFn/*` 和页面请求转发给 Janus SSR。
- 原始 `/ws/*` 不配置路由，因此不能从公网访问。
- 默认不启用 access log，避免一次性 WebSocket 票据出现在常规访问日志中。

安装 Caddy 配置时，还需要把
`systemd/caddy.service.d/janus-infra.conf` 放到对应的 systemd drop-in 目录，使 Caddy
能够读取 `/etc/janus-infra/current.env` 中的域名和绑定地址。

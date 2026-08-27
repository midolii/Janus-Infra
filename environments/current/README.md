# 当前远程网关链路

该环境对应“私有 AzurPilot 主机 + 公网网关主机”的现有部署形态。下面只描述角色，
主机名和 IP 由部署者自行填写。

## 1. 私有后端主机

1. 将 `components/azurpilot` 部署到 `/opt/azurpilot`。
2. 安装 `roles/backend/systemd/azurpilot.service`。
3. 服务必须使用 `--host 127.0.0.1 --port 25548`。
4. 把连接器共享令牌写入 `/etc/janus-infra/secrets/connector-token`，权限设为 `0600`。
5. 安装 `ca.crt`、`client.crt` 与 `client.key`，不要复制 CA 私钥或服务端私钥。
6. 根据实际网关地址渲染并安装连接器 client 配置与服务。

首次启动后，通过受限终端读取：

```bash
sudo -u azurpilot cat /opt/azurpilot/config/extension-api-bootstrap.txt
```

该令牌只用于 Janus `/setup`，初始化成功后会自动删除。

如果忘记管理员密码，只能在 AzurPilot 所在主机生成 15 分钟有效的一次性令牌：

```bash
cd /opt/azurpilot
sudo -u azurpilot /usr/local/bin/uv run python -m module.extension_api.auth.password_reset
```

随后打开 Janus `/reset-password` 完成重置。令牌使用后立即失效；不要把令牌写入环境变量、
网关配置或聊天记录。

## 2. 公网网关主机

1. 将 `components/janus` 部署到 `/srv/janus`，构建后的 SSR 仍由现有发布脚本安装。
2. 安装 `roles/dashboard/systemd/janus-web.service`。
3. 把相同连接器共享令牌写入 `/etc/janus-infra/secrets/connector-token`。
4. 安装 `ca.crt`、`server.crt` 与 `server.key`，不要复制 CA 私钥或客户端私钥。
5. 将连接器 server 的 `bindAddr` 渲染为明确的入口 IP；数据出口固定为 `127.0.0.1:62548`。
6. 设置 `JANUS_GATEWAY_BIND` 为明确的公网入口 IP，安装 Caddy 配置。
7. 为 Caddy 安装 `roles/gateway/systemd/caddy.service.d/janus-infra.conf`，让其读取
   `/etc/janus-infra/current.env`。

连接器令牌可以在任一受信任主机生成，随后通过安全通道复制到两端：

```bash
./scripts/generate-connector-token.sh
./scripts/generate-connector-pki.sh 203.0.113.10
```

第二条命令的参数必须替换为连接器服务端的实际 IP 或 DNS 名称，并与
`JANUS_CONNECTOR_TLS_SERVER_NAME` 一致。不要通过聊天、命令参数、Git 或 Caddy 配置
传递令牌，也不要把 `ca.key` 复制到运行主机。

## 3. 防火墙

- 公网只允许 `80/tcp`、`443/tcp` 和连接器控制端口。
- `3100`、`62548`、`25548` 不允许从外部访问。
- 连接器控制端口最好进一步限制为私有后端主机的出口 IP。
- 不启用连接器自带 Dashboard。

## 4. 更新顺序

涉及 API 契约变更时按下面顺序更新，避免 Janus 先请求不存在的鉴权接口：

1. AzurPilot。
2. 私有连接器。
3. 网关连接器。
4. Janus SSR。
5. Caddy 配置。

## 5. 回滚

Janus 继续使用 release 软链接回滚。AzurPilot 回滚时必须保留 `config/extension-api-auth.db`；
不要把数据库或初始化令牌纳入 Git、发布包覆盖或清理脚本。

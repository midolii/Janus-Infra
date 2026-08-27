# 私有连接器角色

连接器只负责把 AzurPilot 的回环监听端口带到网关主机的另一个回环端口。上层只依赖
以下边界，不依赖具体软件：

- 私有端输入：`127.0.0.1:${JANUS_BACKEND_PORT}`。
- 网关端输出：`127.0.0.1:${JANUS_CONNECTOR_DATA_PORT}`。
- 控制连接必须使用双向 TLS 与独立共享令牌鉴权，并绑定明确的网卡地址。
- 网关端不能把原始代理端口监听在公网接口。

当前 provider 是 FRP。未来可以增加 WireGuard、SSH tunnel 或其他 provider；只要保持
上述输入和输出边界，Caddy、Janus 与 AzurPilot 无需随之修改。

这些样例以 FRP `0.68.x` 配置结构为基准，最低要求 `0.64.0`（该版本开始支持从文件
读取认证令牌）。部署前应使用同版本的 `frpc verify` 与 `frps verify` 检查配置，不要
让两端自动漂移到不同主版本。

FRP provider 的证书路径固定在 `/etc/janus-infra/tls`。网关只安装服务端证书和私钥，
私有后端只安装客户端证书和私钥；CA 私钥应留在生成证书的受信任主机，不复制到任一
运行主机。

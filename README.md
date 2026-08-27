# Janus Infra

Janus 与 AzurPilot 的可替换部署编排仓库。顶层目录按“职责”组织，不把架构绑定到
Caddy、FRP、WireGuard、Supabase 等具体产品。

## 仓库结构

```text
components/                 Janus 与 AzurPilot Git submodule
environments/               可部署拓扑；current 表示当前远程网关链路
roles/
  backend/                  AzurPilot 核心服务
  connector/                把私有后端接入网关的可替换连接能力
    providers/frp/          当前连接器实现
  dashboard/                Janus SSR
  gateway/                  唯一公开入口
    providers/caddy/        当前网关实现
scripts/                    校验脚本
```

未来接入 WireGuard、直连或其他网关时，只新增 provider 或 environment，不改
`components` 和角色边界。

## 获取仓库

```bash
git clone --recurse-submodules git@github.com:midolii/Janus-Infra.git
cd Janus-Infra
git submodule update --init --recursive
```

## 当前安全边界

```text
浏览器
  -> 指定公网 IP 上的 HTTPS 网关
      -> 127.0.0.1:3100       Janus SSR
      -> /api/v1/*
          -> 127.0.0.1:62548  私有连接器出口
              -> 127.0.0.1:25548  AzurPilot
```

- Janus、AzurPilot 和连接器数据端均只监听回环地址。
- 连接器控制端绑定明确的入口 IP，禁止使用 `0.0.0.0` 或 `::`。
- 网关只公开 `/api/v1/*`，不会转发 AzurPilot 原有 `/ws/*`。
- REST、SSE 与 `/api/v1/ws/*` 均由 AzurPilot 扩展鉴权层保护。
- WebSocket 使用 30 秒有效、单次使用并绑定实例与用途的票据。
- 当前 provider 的共享密钥从权限为 `0600` 的文件读取，不进入 Git。
- 连接器控制链路使用双向 TLS；随机自签名证书模式不会作为生产默认值。

## 当前链路

参见 [environments/current/README.md](environments/current/README.md)。部署前先运行：

```bash
./scripts/validate-security.sh
```

首次部署可通过 `./scripts/generate-connector-token.sh` 生成连接器令牌。脚本默认写入
被 Git 忽略的 `runtime/connector-token`，并使用 `0600` 权限；之后应通过安全通道将它
安装到两台主机的 `/etc/janus-infra/secrets/connector-token`。

使用 `./scripts/generate-connector-pki.sh <连接器服务端 IP 或域名>` 生成独立 CA 与
双向 TLS 证书。CA 私钥只用于签发和续期，不应部署到网关或私有后端。

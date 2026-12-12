# WeChatPadPro 本地部署

| 版本 | 安装入口 | 默认镜像 |
| --- | --- | --- |
| **GWPad（新版 WeChatPadPro）** | [Docker 安装指南](./docker-deploy/README.md) · [官网部署包](https://gwpad.com/downloads/docker-deploy-release.zip) | `wechatpadpro/wechatpadprobusiness:latest` |
| 老版 WeChatPadPro | [原有 Compose 文件](./docker-compose.yml) · [原有环境配置](./.env) | `wechatpadpro/wechatpadpro:latest` |

## 安装 GWPad 本地版

在 Linux x86-64 服务器上准备 Docker Engine 24+ 和 Docker Compose v2.20+。从仓库根目录执行以下命令。

```bash
cd deploy/docker-deploy
chmod +x install.sh upgrade.sh version.sh check-proxy.sh
./install.sh
```

按提示填写 [GWPad 客户端密钥](https://gwpad.com/user/access-tokens)。安装完成后，在服务器本机访问 [Swagger](http://127.0.0.1:18062/)。

[远程访问 Swagger](./docker-deploy/README.md#验证服务) · [扫码登录与首次调用](./docker-deploy/README.md#扫码登录与首次调用) · [接收实时消息](./docker-deploy/README.md#接收实时消息) · [升级与维护](./docker-deploy/README.md#升级与维护)

**已部署老版的用户**可以继续使用本目录的 `.env` 和 `docker-compose.yml`。新版使用独立的 `config/app.conf` 和 `data/`，安装脚本不会迁移老版数据。同机部署前请先检查端口占用，避免服务冲突。

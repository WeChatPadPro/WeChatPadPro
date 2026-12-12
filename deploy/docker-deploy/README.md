# GWPad（新版 WeChatPadPro）本地版

[官网](https://gwpad.com/) · [本地接入凭证](https://gwpad.com/user/access-tokens) · [部署包下载](https://gwpad.com/downloads/docker-deploy-release.zip) · [老版部署](../README.md)

GWPad 通过 Docker 在自己的 Linux 服务器上运行微信服务，提供 HTTP API、Swagger 和 WebSocket 消息推送。部署包包含安装脚本和配置模板，安装时从 Docker Hub 拉取应用与 Redis 镜像。

## 安装前准备

- Linux x86-64 服务器，Docker Engine 24+，Docker Compose v2.20+，以及 `ss` 或 `netstat`。安装器使用主机网络，仅支持 Linux x86-64。
- 在 [凭证管理](https://gwpad.com/user/access-tokens) 创建客户端密钥。每套部署使用独立密钥。调用微信接口时另用对应账号的 Access Token。
- 检查下表中的端口。老版用户建议先在独立服务器上验证新版，保留原有配置和数据。

| 默认端口 | 用途 | 访问范围 |
| --- | --- | --- |
| 18062 | HTTP API 和 Swagger | 本机或受控的 HTTPS 反向代理 |
| 18089 | WebSocket 消息推送 | 本机或受控的 WSS 反向代理 |
| 18080 | Pad 人脸验证代理 | 仅在需要时允许验证手机访问 |
| 16379 | Redis | 仅宿主机回环地址 |

## 首次安装

以下方式任选一种。后续维护请始终在同一个安装目录中操作，两种方式使用相同的 Compose 项目名和默认端口。

### 从 GitHub 仓库安装

在仓库根目录执行以下命令。

```bash
cd deploy/docker-deploy
chmod +x install.sh upgrade.sh version.sh check-proxy.sh
./install.sh
```

### 从官网下载部署包

在新目录中执行以下命令。需要安装 `curl` 和 `unzip`。

```bash
curl -fL https://gwpad.com/downloads/docker-deploy-release.zip -o docker-deploy-release.zip &&
  unzip -n docker-deploy-release.zip &&
  cd docker-deploy-release &&
  chmod +x install.sh upgrade.sh version.sh check-proxy.sh &&
  ./install.sh
```

首次安装会从 `config/app.conf.example` 创建 `config/app.conf`。按终端提示粘贴客户端密钥，输入时不会回显。确认后安装器会拉取镜像、初始化 Redis、启动服务并检查 API 是否就绪。

如需改端口，在**首次安装前**复制模板并编辑配置。保留已有配置，避免覆盖密钥。

```bash
cp -n config/app.conf.example config/app.conf
chmod 600 config/app.conf
```

端口对应 `httpport`、`websocketport`、`pad_face_verifier_port` 和 `redislink`。Redis 的地址应保持为 `127.0.0.1`。

## 验证服务

```bash
./version.sh
docker compose -f docker-compose.release.yml ps
curl -fsS -o /dev/null http://127.0.0.1:18062/
```

在服务器本机打开 [Swagger](http://127.0.0.1:18062/)。若浏览器在另一台电脑上，先通过 SSH 转发端口，将下方的用户名和服务器地址替换为自己的信息。

```bash
ssh -N -L 18062:127.0.0.1:18062 user@your-server
```

保持 SSH 连接，在电脑浏览器打开同一地址。若修改过服务端口，请同步调整转发目标。

- 本机 API 基础地址为 `http://127.0.0.1:18062/api`。
- 浏览器连接 WebSocket 前，先通过已认证的 `POST /api/Runtime/WebSocketTicket` 获取短时票据，再连接 `ws://127.0.0.1:18089/ws/sync?ticket=短时票据`。上面的 SSH 示例只转发 HTTP 端口。
- 服务异常时可运行 `docker compose -f docker-compose.release.yml logs --tail=100 wechatpad`，对外分享日志前请隐去凭证和个人信息。

## 升级与维护

默认镜像为 `wechatpadpro/wechatpadprobusiness:latest`。需要固定版本时可传入精确标签。以下两种升级命令任选其一，升级期间服务会短暂中断。

```bash
./upgrade.sh                 # 跟随最新正式版
./upgrade.sh v2026.12.04.4   # 指定一个已发布的版本
```

升级前备份 `config/app.conf` 和 `data/`。这些文件包含客户端密钥、Redis 数据、登录会话和设备身份，请妥善保存，勿提交到 Git。老版的 `.env` 和 MySQL 数据不会自动迁移。

如需停止新版服务，请在本安装目录运行以下命令。

```bash
docker compose -f docker-compose.release.yml down
```

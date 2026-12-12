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

本机 API 基础地址为 `http://127.0.0.1:18062/api`。Swagger 中的接口路径已包含基础地址，手动拼接 URL 时只需写一次 `/api`。

如果服务未就绪，运行 `docker compose -f docker-compose.release.yml logs --tail=100 wechatpad` 检查启动日志。分享日志前请隐去凭证和个人信息。

## 扫码登录与首次调用

**Pad 8080** 对应 iPad 微信 8.0.80，新会话默认使用 8.0.80.34。旧会话保留原版本，切换版本时需要重新扫码。安装脚本升级容器后，已登录的会话不会自动切换微信版本。

| 凭证 | 在哪里使用 | 如何填写 |
| --- | --- | --- |
| 客户端密钥（TokenKey） | 安装器和本地服务 | 按安装提示输入，保存到 `config/app.conf` 的 `user_token_key` |
| 本地 Access Token | Swagger、机器人和业务接口 | 使用当前微信账号对应的令牌，请求头为 `X-Access-Token` |

1. 在 [GWPad 凭证管理](https://gwpad.com/user/access-tokens) 中选择可用的本地授权，创建或选用账号的 Access Token。新建凭证后请妥善保存。
2. 在本地 Swagger 的 **Access Token** 输入框中填写令牌。找到 `POST /Login/GetQR`，展开接口，按页面示例填写请求体并执行。苹果 iPad 使用 `GetQR`，安卓平板使用 `GetQRPad`。两者均无需手动传入版本号。
3. 保留「Pad扫码登录」窗口，用目标账号的手机微信扫码并确认。遇到人脸验证时，按弹窗和手机提示完成验证，返回原窗口等待自动检测。必要时点击「检测Pad二维码」。
4. 使用同一个 Access Token 调用 `GET /Login/GetLoginStatus?autoLogin=false`。确认 `online` 为 `true`，并核对 `wxid`。取码成功只表示已生成二维码。

也可以在服务器上的 Bash 终端检查登录状态。下方命令从终端读取令牌，避免把真实值写进命令历史。请勿公开包含账号信息的响应。

```bash
(
  read -rsp '本地 Access Token: ' token || exit 1
  printf '\n'
  printf 'X-Access-Token: %s\n' "$token" |
    curl -fsS -H @- 'http://127.0.0.1:18062/api/Login/GetLoginStatus?autoLogin=false'
)
```

## 接收实时消息

在本机 Swagger 的实时消息区域填入已登录账号的 Access Token 并连接。用另一个获授权的测试账号发一条文字，检查页面能否收到对应消息。

自行开发客户端时，先携带本地 `X-Access-Token` 调用 `POST /api/Runtime/WebSocketTicket`，取出响应中的 `ticket`。对票据做 URL 编码后连接 `ws://127.0.0.1:18089/ws/sync?ticket=短时票据`。每次重连都要重新换票。请勿把长期令牌拼进 URL。

远程调试 WebSocket 时，在 SSH 命令中再加上 `-L 18089:127.0.0.1:18089`。对外提供服务时，请通过 HTTPS 和 WSS 反向代理访问。

## 常见问题

| 现象 | 先检查什么 |
| --- | --- |
| 运行脚本时提示架构不支持 | 在服务器执行 `uname -sm`，应显示 `Linux x86_64`。macOS 和 ARM 主机不能直接运行此安装器。 |
| 找不到安装脚本 | 官网 ZIP 解压后进入 `docker-deploy-release/`，克隆仓库后进入 `deploy/docker-deploy/`。 |
| 远程服务器启动成功，电脑打不开 Swagger | 在服务器上先执行上方的 `curl` 检查，再确认 SSH 端口转发仍在运行。 |
| 手机打不开验证页 | 手机上的 `127.0.0.1` 指向手机自身。检查验证页地址是否能从手机访问、验证手机来源是否获准，以及 `pad_face_public_base_url` 配置。 |
| 二维码过期或确认后仍在登录中 | 先查询一次登录状态。若账号仍离线且原二维码已过期，关闭旧弹窗，用同一账号令牌重新取码。 |
| 登录成功，机器人收不到消息 | 核对账号、WebSocket 地址和票据有效性，再用 Swagger 实时消息区域测试。 |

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

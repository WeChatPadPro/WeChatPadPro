#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
COMPOSE_FILE="$SCRIPT_DIR/docker-compose.release.yml"

fail() {
  printf '错误：%s\n' "$*" >&2
  exit 1
}

metadata_or_unknown() {
  case "${1:-}" in
    ''|'<no value>'|'[]'|'null') printf '%s\n' "未知" ;;
    *) printf '%s\n' "$1" ;;
  esac
}

command -v docker >/dev/null 2>&1 || fail "未安装 Docker"
docker compose version >/dev/null 2>&1 || fail "缺少 Docker Compose v2 插件"
[ -f "$COMPOSE_FILE" ] || fail "缺少 docker-compose.release.yml"

container_id=$(docker compose -f "$COMPOSE_FILE" ps -q wechatpad 2>/dev/null || true)
[ -n "$container_id" ] || fail "未找到正在运行的 wechatpad 容器，请先执行 ./install.sh"

channel_image=$(docker inspect --format '{{.Config.Image}}' "$container_id" 2>/dev/null || true)
image_id=$(docker inspect --format '{{.Image}}' "$container_id" 2>/dev/null || true)
image_version=$(docker inspect --format '{{index .Config.Labels "org.opencontainers.image.version"}}' "$container_id" 2>/dev/null || true)
build_id=$(docker inspect --format '{{index .Config.Labels "com.wechatpadpro.build-id"}}' "$container_id" 2>/dev/null || true)
repo_digest=
if [ -n "$image_id" ]; then
  repo_digest=$(docker image inspect --format '{{if .RepoDigests}}{{index .RepoDigests 0}}{{end}}' "$image_id" 2>/dev/null || true)
fi
digest=$repo_digest
case "$digest" in
  *@*) digest=${digest##*@} ;;
  *) digest= ;;
esac

channel_image=$(metadata_or_unknown "$channel_image")
image_version=$(metadata_or_unknown "$image_version")
build_id=$(metadata_or_unknown "$build_id")
image_id=$(metadata_or_unknown "$image_id")
digest=$(metadata_or_unknown "$digest")

printf 'Channel/Image: %s\n' "$channel_image"
printf 'Version: %s\n' "$image_version"
printf 'Build ID: %s\n' "$build_id"
printf 'Image ID: %s\n' "$image_id"
printf 'Digest: %s\n' "$digest"

#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
IMAGE_REPOSITORY=wechatpadpro/wechatpadprobusiness

fail() {
  printf '错误：%s\n' "$*" >&2
  exit 1
}

is_supported_version() {
  case "$1" in
    stable|latest|beta)
      return 0
      ;;
    v*)
      printf '%s\n' "$1" | awk '
        $0 ~ /^v[0-9][0-9][0-9][0-9]\.[0-9][0-9]\.[0-9][0-9]\.[0-9][0-9]*(-beta\.[0-9][0-9]*)?$/ { found = 1 }
        END { exit !found }
      '
      ;;
    *)
      return 1
      ;;
  esac
}

[ "$#" -le 1 ] || fail "只支持一个版本参数：latest、stable、beta 或 vYYYY.MM.DD.N[-beta.M]"
version=${1:-latest}
is_supported_version "$version" || fail "不支持的版本标签：$version"

printf '将使用镜像 %s:%s 升级/回滚，部署逻辑由 install.sh 执行。\n' "$IMAGE_REPOSITORY" "$version"
WECHATPAD_IMAGE="$IMAGE_REPOSITORY:$version" exec "$SCRIPT_DIR/install.sh"

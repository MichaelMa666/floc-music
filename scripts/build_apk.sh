#!/usr/bin/env bash
#
# 打包 floc_music 安卓 APK（release）。
#
# 默认只打 arm64-v8a（现代安卓设备都是这个架构，包最小）。
#
# 用法:
#   scripts/build_apk.sh                # 只出 arm64 包（推荐，最小）
#   scripts/build_apk.sh --universal    # 出通用包（含 arm64/armeabi-v7a/x86_64，兼容老/模拟器，体积大）
#   scripts/build_apk.sh --clean        # 先 flutter clean
#   scripts/build_apk.sh --codegen      # 先跑 build_runner 重新生成 drift 代码
#   scripts/build_apk.sh --install      # 出包后用 adb 装到已连接设备
# 开关可组合，例如:  scripts/build_apk.sh --clean --codegen
#
# 产物会复制到  dist/  目录，固定文件名（带版本号+架构），每次覆盖上一个包。

set -euo pipefail

# 切到项目根目录（脚本在 scripts/ 下）
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT_DIR"

DO_CLEAN=false
DO_CODEGEN=false
DO_UNIVERSAL=false
DO_INSTALL=false
for arg in "$@"; do
  case "$arg" in
    --clean)     DO_CLEAN=true ;;
    --codegen)   DO_CODEGEN=true ;;
    --universal) DO_UNIVERSAL=true ;;
    --install)   DO_INSTALL=true ;;
    -h|--help)   sed -n '3,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "未知参数: $arg（用 --help 看用法）" >&2; exit 1 ;;
  esac
done

if ! command -v flutter >/dev/null 2>&1; then
  echo "找不到 flutter 命令，请确认已安装并加入 PATH。" >&2
  exit 1
fi

echo "==> 项目目录: $ROOT_DIR"
flutter --version | head -1

if $DO_CLEAN; then
  echo "==> flutter clean"
  flutter clean
fi

echo "==> flutter pub get"
flutter pub get

if $DO_CODEGEN; then
  echo "==> 重新生成 drift 代码 (build_runner)"
  dart run build_runner build --delete-conflicting-outputs
fi

if $DO_UNIVERSAL; then
  echo "==> flutter build apk --release（通用包，全架构）"
  # 工具链版本已固定并通过实测；跳过 Flutter 每次重复打印的“未来弃用”提示。
  flutter build apk --release --android-skip-build-dependency-validation
  ABI_SUFFIX="universal"
else
  echo "==> flutter build apk --release --target-platform android-arm64（仅 arm64）"
  # 工具链版本已固定并通过实测；跳过 Flutter 每次重复打印的“未来弃用”提示。
  flutter build apk --release --target-platform android-arm64 \
    --android-skip-build-dependency-validation
  ABI_SUFFIX="arm64"
fi

# 读取版本号 (pubspec 的 "version: 1.0.0+1" → 1.0.0-1)
VERSION="$(grep '^version:' pubspec.yaml | awk '{print $2}' | tr '+' '-')"
OUT_DIR="$ROOT_DIR/dist"
mkdir -p "$OUT_DIR"

# 这两种模式都只产出单个 app-release.apk
APK_SRC="$ROOT_DIR/build/app/outputs/flutter-apk/app-release.apk"
if [ ! -f "$APK_SRC" ]; then
  echo "没有找到生成的 APK，预期位置: $APK_SRC" >&2
  exit 1
fi

# 固定文件名（不带时间戳）。先删掉同架构的旧包，确保 dist/ 里只留最新的一个。
rm -f "$OUT_DIR"/floc_music-*-"${ABI_SUFFIX}".apk
DEST="$OUT_DIR/floc_music-${VERSION}-${ABI_SUFFIX}.apk"
cp "$APK_SRC" "$DEST"

echo ""
echo "==> 打包完成:"
echo "    $DEST  ($(du -h "$DEST" | awk '{print $1}'))"

if $DO_INSTALL; then
  if ! command -v adb >/dev/null 2>&1; then
    echo "要安装但找不到 adb，跳过。" >&2
    exit 0
  fi
  echo "==> adb install -r $DEST"
  adb install -r "$DEST"
fi

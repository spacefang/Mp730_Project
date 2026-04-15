#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  generate_bootargs_poc.sh [--sdk-base <path>] [--output-dir <path>] [--size-kb <n>]

Example:
  ./generate_bootargs_poc.sh \
    --sdk-base /mnt/d/.../01_LinuxSDK/base_package \
    --output-dir /home/$USER/work/mp730_poc/output/bootargs

Outputs:
  bootargs_linux.bin
  bootargs_ohos.bin
  bootargs.sha256
EOF
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

SDK_BASE="$REPO_ROOT/01_LinuxSDK/base_package"
OUTPUT_DIR="$REPO_ROOT/07_OpenHarmony_POC/output/bootargs"
SIZE_KB=32

while [[ $# -gt 0 ]]; do
  case "$1" in
    --sdk-base)
      SDK_BASE="$2"
      shift 2
      ;;
    --output-dir)
      OUTPUT_DIR="$2"
      shift 2
      ;;
    --size-kb)
      SIZE_KB="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage
      exit 1
      ;;
  esac
done

MKBOOTARGS_PY="$SDK_BASE/vendor/tools/host/huanglong/mkbootargs/mkbootargs.py"
LINUX_TEMPLATE="$SDK_BASE/vendor/huanglong/minorimages/bootargs/stb/wudangstick/linux/stb_wudangstick-bootargs-emmc-tee-dp.txt"
OHOS_TEMPLATE="$SDK_BASE/vendor/huanglong/minorimages/bootargs/stb/wudangstick/ohos/stb_wudangstick-bootargs-emmc-tee-dp.txt"

for f in "$MKBOOTARGS_PY" "$LINUX_TEMPLATE" "$OHOS_TEMPLATE"; do
  if [[ ! -f "$f" ]]; then
    echo "ERROR: required file not found: $f" >&2
    exit 2
  fi
done

if ! command -v python3 >/dev/null 2>&1; then
  echo "ERROR: python3 not found." >&2
  exit 3
fi

mkdir -p "$OUTPUT_DIR"

LINUX_BIN="$OUTPUT_DIR/bootargs_linux.bin"
OHOS_BIN="$OUTPUT_DIR/bootargs_ohos.bin"

rm -f "$LINUX_BIN" "$OHOS_BIN"
python3 "$MKBOOTARGS_PY" -r "$LINUX_TEMPLATE" -o "$LINUX_BIN" -s "$SIZE_KB"
python3 "$MKBOOTARGS_PY" -r "$OHOS_TEMPLATE" -o "$OHOS_BIN" -s "$SIZE_KB"

cp -f "$LINUX_TEMPLATE" "$OUTPUT_DIR/bootargs_linux.txt"
cp -f "$OHOS_TEMPLATE" "$OUTPUT_DIR/bootargs_ohos.txt"

{
  sha256sum "$LINUX_BIN"
  sha256sum "$OHOS_BIN"
} >"$OUTPUT_DIR/bootargs.sha256"

cat <<EOF
Done.
Generated files:
  $LINUX_BIN
  $OHOS_BIN
  $OUTPUT_DIR/bootargs.sha256
EOF
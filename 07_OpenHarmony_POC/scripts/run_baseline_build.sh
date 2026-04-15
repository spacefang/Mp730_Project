#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  run_baseline_build.sh [--sdk-linux-dir <dir>] [--platform-version <ver>] [--target <target>]

Default target:
  all

Examples:
  ./run_baseline_build.sh \
    --sdk-linux-dir /home/$USER/work/mp730_poc/sdk/base_package/linux

  ./run_baseline_build.sh \
    --sdk-linux-dir /home/$USER/work/mp730_poc/sdk/base_package/linux \
    --target bootargs
EOF
}

SDK_LINUX_DIR=""
PLATFORM_VERSION="R100XV735R001C00SPC007B030"
TARGET="all"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --sdk-linux-dir)
      SDK_LINUX_DIR="$2"
      shift 2
      ;;
    --platform-version)
      PLATFORM_VERSION="$2"
      shift 2
      ;;
    --target)
      TARGET="$2"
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

if [[ -z "$SDK_LINUX_DIR" ]]; then
  usage
  exit 1
fi

if [[ ! -f "$SDK_LINUX_DIR/build/env.sh" ]]; then
  echo "ERROR: not a valid sdk linux dir: $SDK_LINUX_DIR" >&2
  exit 2
fi

if [[ ! -f "$SDK_LINUX_DIR/build.sh" ]]; then
  echo "ERROR: build.sh not found: $SDK_LINUX_DIR/build.sh" >&2
  exit 3
fi

pushd "$SDK_LINUX_DIR" >/dev/null

source build/env.sh
lunch mp730-eng

if [[ "$TARGET" == "all" ]]; then
  ./build.sh HUANGLONG_PLATFORM_VERSION="$PLATFORM_VERSION"
else
  ./build.sh "$TARGET" HUANGLONG_PLATFORM_VERSION="$PLATFORM_VERSION"
fi

popd >/dev/null
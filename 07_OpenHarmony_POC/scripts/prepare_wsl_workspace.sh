#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  prepare_wsl_workspace.sh --sdk-tar-dir <dir> --workspace <dir>

Example:
  ./prepare_wsl_workspace.sh \
    --sdk-tar-dir /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔/01_LinuxSDK \
    --workspace /home/$USER/work/mp730_poc

Notes:
  1) Workspace MUST be under WSL native filesystem (e.g. /home/...).
  2) This script only extracts packages; it does not compile.
EOF
}

SDK_TAR_DIR=""
WORKSPACE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --sdk-tar-dir)
      SDK_TAR_DIR="$2"
      shift 2
      ;;
    --workspace)
      WORKSPACE="$2"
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

if [[ -z "$SDK_TAR_DIR" || -z "$WORKSPACE" ]]; then
  usage
  exit 1
fi

if [[ "$WORKSPACE" == /mnt/* ]]; then
  echo "ERROR: workspace '$WORKSPACE' is on /mnt, which is not recommended." >&2
  echo "Please use a WSL native path such as /home/<user>/work/mp730_poc" >&2
  exit 2
fi

BASE_TAR="R100X_V735R001C00SPC007B030_Software_Base-package.tar.gz"
PATCH_TAR="R100X_V735R001C00SPC007B030_Patch-on-R100X-V735R001C00SPC006B020-base-package.tar.gz"
TOOLS_WIN_TAR="R100X_V735R001C00SPC007B030_Tools_Windows-package.tar.gz"

for f in "$BASE_TAR" "$PATCH_TAR" "$TOOLS_WIN_TAR"; do
  if [[ ! -f "$SDK_TAR_DIR/$f" ]]; then
    echo "ERROR: missing file: $SDK_TAR_DIR/$f" >&2
    exit 3
  fi
done

mkdir -p "$WORKSPACE/sdk"
pushd "$WORKSPACE/sdk" >/dev/null

echo "[1/3] Extracting base package..."
tar xzf "$SDK_TAR_DIR/$BASE_TAR"

echo "[2/3] Extracting patch package..."
tar xzf "$SDK_TAR_DIR/$PATCH_TAR"

echo "[3/3] Extracting windows tools package..."
tar xzf "$SDK_TAR_DIR/$TOOLS_WIN_TAR"

if [[ ! -f "$WORKSPACE/sdk/base_package/linux/build/env.sh" ]]; then
  echo "ERROR: extract result invalid, expected env.sh not found." >&2
  exit 4
fi

cat <<EOF
Done.
SDK workspace:
  $WORKSPACE/sdk

Next:
  cd $WORKSPACE/sdk/base_package/linux
  source build/env.sh
  lunch mp730-eng
  ./build.sh HUANGLONG_PLATFORM_VERSION=R100XV735R001C00SPC007B030
EOF

popd >/dev/null

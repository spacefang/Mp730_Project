#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  assemble_burn_package.sh \
    [--images-dir <dir>] \
    [--rootfs-base <file>] \
    [--rootfs-ohos <file>] \
    [--bootargs-linux <file>] \
    [--bootargs-ohos <file>] \
    [--output-dir <dir>]

Default images-dir:
  <repo>/03_烧写固件/images_20250828
EOF
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

IMAGES_DIR="$REPO_ROOT/03_烧写固件/images_20250828"
ROOTFS_BASE="$REPO_ROOT/07_OpenHarmony_POC/output/rootfs_poc_base.ext4"
ROOTFS_OHOS="$REPO_ROOT/07_OpenHarmony_POC/output/rootfs_poc_ohos.ext4"
BOOTARGS_LINUX="$REPO_ROOT/07_OpenHarmony_POC/output/bootargs/bootargs_linux.bin"
BOOTARGS_OHOS="$REPO_ROOT/07_OpenHarmony_POC/output/bootargs/bootargs_ohos.bin"
OUTPUT_DIR="$REPO_ROOT/07_OpenHarmony_POC/output/burn_packages"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --images-dir)
      IMAGES_DIR="$2"
      shift 2
      ;;
    --rootfs-base)
      ROOTFS_BASE="$2"
      shift 2
      ;;
    --rootfs-ohos)
      ROOTFS_OHOS="$2"
      shift 2
      ;;
    --bootargs-linux)
      BOOTARGS_LINUX="$2"
      shift 2
      ;;
    --bootargs-ohos)
      BOOTARGS_OHOS="$2"
      shift 2
      ;;
    --output-dir)
      OUTPUT_DIR="$2"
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

for f in "$ROOTFS_BASE" "$ROOTFS_OHOS" "$BOOTARGS_LINUX" "$BOOTARGS_OHOS"; do
  if [[ ! -f "$f" ]]; then
    echo "ERROR: missing input file: $f" >&2
    exit 2
  fi
done

if [[ ! -d "$IMAGES_DIR" ]]; then
  echo "ERROR: images directory not found: $IMAGES_DIR" >&2
  exit 3
fi

BASE_FILES=(
  flash_d.xml
  programmer_d.bin
  fastboot_d.bin
  sbl_d.bin
  slaveboot_d.bin
  dtbo_d.img
  trustedcore_d.img
  boot_d.img
  deviceinfo.img
  logo.img
  panel.img
  baseparam.img
)

OPTIONAL_FILES=(
  bl31.bin
  hhee.bin
  hrf.img
  sensorhub.img
  dmcu.img
  bootmusic.img
  log.ext4
  securestore.ext4
)

for f in "${BASE_FILES[@]}"; do
  if [[ ! -f "$IMAGES_DIR/$f" ]]; then
    echo "ERROR: required baseline file not found: $IMAGES_DIR/$f" >&2
    exit 4
  fi
done

assemble_variant() {
  local variant_name="$1"
  local rootfs_img="$2"
  local bootargs_bin="$3"
  local out_dir="$OUTPUT_DIR/$variant_name"

  rm -rf "$out_dir"
  mkdir -p "$out_dir"

  for f in "${BASE_FILES[@]}"; do
    cp -f "$IMAGES_DIR/$f" "$out_dir/$f"
  done

  for f in "${OPTIONAL_FILES[@]}"; do
    if [[ -f "$IMAGES_DIR/$f" ]]; then
      cp -f "$IMAGES_DIR/$f" "$out_dir/$f"
    fi
  done

  cp -f "$rootfs_img" "$out_dir/rootfs.ext4"
  cp -f "$bootargs_bin" "$out_dir/bootargs.bin"

  {
    echo "variant=$variant_name"
    echo "rootfs=$(basename "$rootfs_img")"
    echo "bootargs=$(basename "$bootargs_bin")"
    echo "generated_at=$(date '+%Y-%m-%d %H:%M:%S')"
  } >"$out_dir/manifest.txt"

  (cd "$out_dir" && sha256sum * >SHA256SUMS)
}

assemble_variant "package_poc_linux" "$ROOTFS_BASE" "$BOOTARGS_LINUX"
assemble_variant "package_poc_ohos" "$ROOTFS_OHOS" "$BOOTARGS_OHOS"

cat <<EOF
Done.
Packages:
  $OUTPUT_DIR/package_poc_linux
  $OUTPUT_DIR/package_poc_ohos
EOF
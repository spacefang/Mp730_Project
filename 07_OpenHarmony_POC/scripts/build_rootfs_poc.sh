#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOT'
Usage:
  build_rootfs_poc.sh \
    --base-rootfs-dir <dir> \
    [--ohos-rootfs-dir <dir>] \
    [--output-dir <dir>] \
    [--base-size-mb <mb>] \
    [--ohos-size-mb <mb>]

Example:
  ./build_rootfs_poc.sh \
    --base-rootfs-dir /mnt/d/.../03_烧写固件/ubuntu_rootfs/ubuntu_rootfs \
    --output-dir /home/$USER/work/mp730_poc/output

Behavior:
  - rootfs_poc_base.ext4: built from base rootfs directory.
  - rootfs_poc_ohos.ext4:
      * from --ohos-rootfs-dir if provided, otherwise cloned from base rootfs.
      * always injects /init wrapper to support "init=/init" bootargs.
  - does not require sudo or loop mount; uses mkfs.ext4 -d to build ext4 directly.
EOT
}

BASE_ROOTFS_DIR=""
OHOS_ROOTFS_DIR=""
OUTPUT_DIR=""
BASE_SIZE_MB=""
OHOS_SIZE_MB=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --base-rootfs-dir)
      BASE_ROOTFS_DIR="$2"
      shift 2
      ;;
    --ohos-rootfs-dir)
      OHOS_ROOTFS_DIR="$2"
      shift 2
      ;;
    --output-dir)
      OUTPUT_DIR="$2"
      shift 2
      ;;
    --base-size-mb)
      BASE_SIZE_MB="$2"
      shift 2
      ;;
    --ohos-size-mb)
      OHOS_SIZE_MB="$2"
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

if [[ -z "$BASE_ROOTFS_DIR" ]]; then
  usage
  exit 1
fi

for cmd in dd mkfs.ext4 rsync e2fsck resize2fs sha256sum du awk; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "ERROR: command not found: $cmd" >&2
    exit 2
  fi
done

if [[ ! -d "$BASE_ROOTFS_DIR" ]]; then
  echo "ERROR: base rootfs directory not found: $BASE_ROOTFS_DIR" >&2
  exit 3
fi

if [[ -n "$OHOS_ROOTFS_DIR" && ! -d "$OHOS_ROOTFS_DIR" ]]; then
  echo "ERROR: ohos rootfs directory not found: $OHOS_ROOTFS_DIR" >&2
  exit 4
fi

if [[ -z "$OUTPUT_DIR" ]]; then
  OUTPUT_DIR="$(pwd)/output"
fi

mkdir -p "$OUTPUT_DIR"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

calc_size_mb() {
  local src_dir="$1"
  local size_mb

  size_mb="$(du -sm "$src_dir" | awk '{print $1}')"
  if [[ -z "$size_mb" || "$size_mb" -le 0 ]]; then
    echo "ERROR: failed to calculate source size for $src_dir" >&2
    exit 5
  fi

  if [[ "$size_mb" -lt 1024 ]]; then
    echo 2048
  else
    echo $((size_mb + 1024))
  fi
}

build_ext4_image() {
  local src_dir="$1"
  local out_img="$2"
  local size_mb="$3"
  local inject_init="$4"
  local stage_dir="$WORK_DIR/$(basename "$out_img" .ext4)_stage"
  local image_blocks

  if [[ -z "$size_mb" ]]; then
    size_mb="$(calc_size_mb "$src_dir")"
  fi

  echo "[build] $out_img from $src_dir (${size_mb}MB)"
  rm -f "$out_img"
  rm -rf "$stage_dir"
  mkdir -p "$stage_dir"
  rsync -aH --numeric-ids "$src_dir"/ "$stage_dir"/

  if [[ "$inject_init" == "yes" ]]; then
    cat >"$stage_dir/init" <<'EOT'
#!/bin/sh
echo "[POC] /init wrapper started" >/dev/kmsg 2>/dev/null || true
if [ -x /sbin/init ]; then
  exec /sbin/init "$@"
fi
if [ -x /bin/sh ]; then
  exec /bin/sh
fi
echo "No /sbin/init or /bin/sh found."
exit 1
EOT
    chmod 0755 "$stage_dir/init"
  fi

  image_blocks=$((size_mb * 1024))
  dd if=/dev/zero of="$out_img" bs=1K count="$image_blocks" status=none
  mkfs.ext4 -F -d "$stage_dir" "$out_img" >/dev/null
  e2fsck -pf "$out_img" >/dev/null || true
  resize2fs -M "$out_img" >/dev/null
  rm -rf "$stage_dir"
}

ROOTFS_BASE_IMG="$OUTPUT_DIR/rootfs_poc_base.ext4"
ROOTFS_OHOS_IMG="$OUTPUT_DIR/rootfs_poc_ohos.ext4"

build_ext4_image "$BASE_ROOTFS_DIR" "$ROOTFS_BASE_IMG" "$BASE_SIZE_MB" "no"

if [[ -n "$OHOS_ROOTFS_DIR" ]]; then
  build_ext4_image "$OHOS_ROOTFS_DIR" "$ROOTFS_OHOS_IMG" "$OHOS_SIZE_MB" "yes"
else
  build_ext4_image "$BASE_ROOTFS_DIR" "$ROOTFS_OHOS_IMG" "$OHOS_SIZE_MB" "yes"
fi

{
  sha256sum "$ROOTFS_BASE_IMG"
  sha256sum "$ROOTFS_OHOS_IMG"
} >"$OUTPUT_DIR/rootfs_poc.sha256"

cat <<EOT
Done.
Generated files:
  $ROOTFS_BASE_IMG
  $ROOTFS_OHOS_IMG
  $OUTPUT_DIR/rootfs_poc.sha256
EOT

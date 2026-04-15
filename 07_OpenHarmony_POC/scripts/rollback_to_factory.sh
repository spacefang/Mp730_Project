#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  rollback_to_factory.sh [--factory-images-dir <dir>] [--output-dir <dir>]

Default factory-images-dir:
  <repo>/03_烧写固件/images_20250828
EOF
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

FACTORY_DIR="$REPO_ROOT/03_烧写固件/images_20250828"
OUTPUT_DIR="$REPO_ROOT/07_OpenHarmony_POC/output"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --factory-images-dir)
      FACTORY_DIR="$2"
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

if [[ ! -d "$FACTORY_DIR" ]]; then
  echo "ERROR: factory images dir not found: $FACTORY_DIR" >&2
  exit 2
fi

STAMP="$(date +%Y%m%d_%H%M%S)"
ROLLBACK_DIR="$OUTPUT_DIR/rollback_factory_$STAMP"
mkdir -p "$ROLLBACK_DIR"

cp -a "$FACTORY_DIR"/. "$ROLLBACK_DIR"/

(
  cd "$ROLLBACK_DIR"
  sha256sum * >SHA256SUMS || true
)

cat <<EOF
Rollback package prepared:
  $ROLLBACK_DIR

Use this package in HiTool to restore factory state.
EOF
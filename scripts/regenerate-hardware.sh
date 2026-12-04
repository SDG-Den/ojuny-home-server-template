#!/usr/bin/env bash
set -euo pipefail

root="${OJUNY_ROOT:-$PWD}"
target_root="${OJUNY_TARGET_ROOT:-}"
extra_boot=""
firmware=""
boot_device=""

while [ "$#" -gt 0 ]; do
  case "$1" in
  --root)
    root="${2:?--root needs a value}"
    shift 2
    ;;
  --target-root)
    target_root="${2:?--target-root needs a value}"
    shift 2
    ;;
  --extra-boot-config)
    extra_boot="${2:?--extra-boot-config needs a value}"
    shift 2
    ;;
  --firmware)
    firmware="${2:?--firmware needs a value}"
    shift 2
    ;;
  --boot-device)
    boot_device="${2:?--boot-device needs a value}"
    shift 2
    ;;
  *)
    echo "regenerate-hardware: unknown argument: $1" >&2
    exit 2
    ;;
  esac
done

export OJUNY_ROOT="$root"
if [ -n "$target_root" ]; then
  export OJUNY_TARGET_ROOT="$target_root"
fi
if [ -n "$extra_boot" ]; then
  export OJUNY_EXTRA_BOOT_CONFIG="$extra_boot"
fi
if [ -n "$firmware" ]; then
  export OJUNY_BOOTLOADER="$firmware"
fi
if [ -n "$boot_device" ]; then
  export OJUNY_BOOT_DEVICE="$boot_device"
fi
exec "${OJUNY_GENERATE_HW:-$(dirname "$0")/generate-hw.sh}" --force

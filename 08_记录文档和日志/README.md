# MP730/Wudangstick OpenHarmony Minimal POC Kit

This directory contains implementation artifacts for a 1-week minimal migration POC:

- Keep partition layout unchanged.
- Keep `rootfs.ext4` flashing route unchanged.
- Add a `wudangstick` OpenHarmony-style `bootargs` template.
- Produce two rootfs images:
  - `rootfs_poc_base.ext4`
  - `rootfs_poc_ohos.ext4`
- Produce two bootargs binaries:
  - `bootargs_linux.bin`
  - `bootargs_ohos.bin`
- Assemble burn-ready packages and a rollback package.

## Files

- `scripts/prepare_wsl_workspace.sh`: Prepare SDK in WSL native filesystem.
- `scripts/run_baseline_build.sh`: Run baseline SDK build for `mp730-eng`.
- `scripts/build_rootfs_poc.sh`: Build `rootfs_poc_base.ext4` and `rootfs_poc_ohos.ext4`.
- `scripts/generate_bootargs_poc.sh`: Generate linux/ohos bootargs binaries.
- `scripts/assemble_burn_package.sh`: Assemble burn packages for A/B validation.
- `scripts/rollback_to_factory.sh`: Prepare a factory rollback package.
- `操作手册_最小POC.md`: Step-by-step execution guide.
- `验收记录模板.md`: Acceptance and test recording template.
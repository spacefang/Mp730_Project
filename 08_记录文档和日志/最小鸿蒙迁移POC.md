### 一周内拿到 `mp730/wudangstick` 最小鸿蒙迁移 POC（保留 rootfs 分区）

**Summary**
- 目标：在 `Windows+WSL` 条件下，1 周内完成“可烧录、可启动”的最小验证系统。
- 验收：串口能稳定进入 `init/shell/login`（外设驱动暂不要求）。
- 策略：不改分区表，保留 rootfs 路线，仅替换 `rootfs.ext4`（必要时联动 `bootargs.bin`）。
- 依据：当前工程默认是 `linux + rootfs.ext4`，且当前 SDK 已包含 `wudangstick/ohos` bootargs 子目录。

**Implementation Changes**
- 环境与基线（Day 1）：
  - 在 WSL 的 Linux 文件系统（非 `/mnt/d`）重新解压 SDK（避免 Windows 解压导致软链接/脚本异常）。
  - 先跑通一次现有基线编译与烧录，保留“可回滚包”（直接用现成 `images_20250828`）。
- 镜像链路（Day 2-3）：
  - 复用当前镜像接口，不改分区文件 [flash_d.xml](D:/测控一体机_新研发/测控一体机_新研发/方志翔/01_LinuxSDK/base_package/vendor/device/mp_linux/customize/wudangstick_d/partition/flash_d.xml)。
  - 生成并验证最小 rootfs（`rootfs.ext4`），先确保“刷得进、挂得上、能进系统”。
  - 输出两个 rootfs 工件：`rootfs_poc_base.ext4`（保底）与 `rootfs_poc_ohos.ext4`（鸿蒙尝试版）。
- 鸿蒙最小尝试（Day 4-5）：
  - 复用 SDK 内已有的 `wudangstick/ohos` bootargs 模板，并单独生成 `bootargs_ohos.bin`。
  - 沿用 rootfs 分区挂载方式，优先走 `ext4 + init=/init` 启动验证路线。
  - 仅切换 rootfs 与 bootargs 进行 A/B 启动验证，内核/bootloader 不动。
- 交付与回滚（Day 6-7）：
  - 交付“烧录包 + 串口日志 + 操作手册（一步一步命令）”。
  - 固化一键回滚方案：任意失败可恢复到 `images_20250828`。

**Public Interfaces / Artifact Contract**
- 不改分区布局契约（`fastboot/bootargs/.../rootfs/log/...` 保持不变）。
- 仅新增/替换工件：
  - `rootfs.ext4`（最小验证版）
  - `bootargs.bin`（linux/ohos 两套）
- 默认配置来源保持现状 [mp730_defconfig.mk](D:/测控一体机_新研发/测控一体机_新研发/方志翔/01_LinuxSDK/base_package/vendor/device/mp_linux/customize/wudangstick_d/mp730_defconfig.mk)，首周不做大规模内核配置迁移。

**Test Plan**
- 用例 1（保底）：烧录 `rootfs_poc_base.ext4`，串口确认 `mmcblk0p17` 挂载成功并进入 shell/login。
- 用例 2（鸿蒙尝试）：烧录 `rootfs_poc_ohos.ext4 + bootargs_ohos.bin`，串口确认 `/init` 被拉起（至少看到 init 启动日志）。
- 用例 3（稳定性）：连续冷启动 5 次，无随机 kernel panic。
- 用例 4（回滚）：刷回基线包后可正常启动（确保现场可恢复）。

**Assumptions (Locked)**
- 验收标准：最小可启动（已确认）。
- 进度目标：一周内 POC（已确认）。
- 分区策略：保留现有 rootfs 分区（已确认）。
- 当前环境：`Windows+WSL`，但实际编译与打包在 WSL 的 Linux 文件系统执行。

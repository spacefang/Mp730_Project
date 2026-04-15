# MP730/Wudangstick 最小鸿蒙迁移 POC 操作手册

## 0. 目标与边界
- 目标: 在 1 周内拿到“可烧录、可启动”的最小验证系统。
- 验收: 串口可稳定进入 `init/shell/login`。
- 边界: 不改分区布局, 不动 bootloader, 不要求外设驱动全部可用。

## 1. 目录与输入
- 仓库根目录: `D:/测控一体机_新研发/测控一体机_新研发/方志翔`
- 基线镜像目录: `03_烧写固件/images_20250828`
- 新增 POC 工具目录: `07_OpenHarmony_POC`

## 2. WSL 环境准备
在 WSL 内执行, 建议先 `cd` 到仓库根目录。

```bash
cd /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔
chmod +x 07_OpenHarmony_POC/scripts/*.sh
```

如果你要在 WSL 原生文件系统重新解压 SDK (推荐):

```bash
./07_OpenHarmony_POC/scripts/prepare_wsl_workspace.sh \
  --sdk-tar-dir /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔/01_LinuxSDK \
  --workspace /home/$USER/work/mp730_poc
```

## 2.1 基线编译 (Day1)
在 WSL 环境跑一次基线编译, 确认工具链可用。

```bash
./07_OpenHarmony_POC/scripts/run_baseline_build.sh \
  --sdk-linux-dir /home/$USER/work/mp730_poc/sdk/base_package/linux
```

如果只想快速验证单目标:

```bash
./07_OpenHarmony_POC/scripts/run_baseline_build.sh \
  --sdk-linux-dir /home/$USER/work/mp730_poc/sdk/base_package/linux \
  --target bootargs
```

## 3. 生成 rootfs POC 镜像
使用现有 Ubuntu rootfs 先做保底镜像 + ohos 尝试镜像。

```bash
./07_OpenHarmony_POC/scripts/build_rootfs_poc.sh \
  --base-rootfs-dir /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔/03_烧写固件/ubuntu_rootfs/ubuntu_rootfs \
  --output-dir /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔/07_OpenHarmony_POC/output
```

说明:
- `rootfs_poc_base.ext4`: 保底镜像。
- `rootfs_poc_ohos.ext4`: 注入 `/init` wrapper, 用于 `init=/init` 启动尝试。

## 4. 生成 linux/ohos 两套 bootargs.bin

```bash
./07_OpenHarmony_POC/scripts/generate_bootargs_poc.sh \
  --sdk-base /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔/01_LinuxSDK/base_package \
  --output-dir /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔/07_OpenHarmony_POC/output/bootargs
```

说明:
- SDK 已包含 OHOS 模板:
  `01_LinuxSDK/base_package/vendor/huanglong/minorimages/bootargs/stb/wudangstick/ohos/stb_wudangstick-bootargs-emmc-tee-dp.txt`
- 关键差异: `bootargs` 增加 `init=/init`, 其余保持 rootfs 分区路线。

## 5. 组装烧录包 (A/B)

```bash
./07_OpenHarmony_POC/scripts/assemble_burn_package.sh \
  --images-dir /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔/03_烧写固件/images_20250828 \
  --rootfs-base /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔/07_OpenHarmony_POC/output/rootfs_poc_base.ext4 \
  --rootfs-ohos /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔/07_OpenHarmony_POC/output/rootfs_poc_ohos.ext4 \
  --bootargs-linux /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔/07_OpenHarmony_POC/output/bootargs/bootargs_linux.bin \
  --bootargs-ohos /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔/07_OpenHarmony_POC/output/bootargs/bootargs_ohos.bin \
  --output-dir /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔/07_OpenHarmony_POC/output/burn_packages
```

输出:
- `package_poc_linux`
- `package_poc_ohos`

每个包内均包含 `flash_d.xml` + `rootfs.ext4` + `bootargs.bin` + 基线必要镜像。

## 6. 烧录与验证顺序
1. 先烧 `package_poc_linux`。
2. 串口确认:
   - root 分区挂载成功 (`/dev/mmcblk0p17`)
   - 可进入 shell/login
3. 再烧 `package_poc_ohos`。
4. 串口确认:
   - 内核参数中可见 `init=/init`
   - 至少看到 `/init` 拉起日志

## 7. 稳定性验证
- 冷启动连续 5 次。
- 记录每次结果: 是否启动成功、是否 panic、串口关键日志。

## 8. 一键回滚准备

```bash
./07_OpenHarmony_POC/scripts/rollback_to_factory.sh \
  --factory-images-dir /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔/03_烧写固件/images_20250828 \
  --output-dir /mnt/d/测控一体机_新研发/测控一体机_新研发/方志翔/07_OpenHarmony_POC/output
```

生成 `rollback_factory_<timestamp>` 目录, 直接用于 HiTool 回刷。

## 9. 已锁定技术约束
- 分区布局保持不变。
- `flash_d.xml` 保持现有 `rootfs` 分区路线。
- 首周不做大规模内核配置迁移。
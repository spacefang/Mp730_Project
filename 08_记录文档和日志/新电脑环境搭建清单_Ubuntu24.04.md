# 新电脑环境搭建清单（Ubuntu 24.04）

## 1. 适用范围

本文档用于在 **原生 Ubuntu 24.04** 新电脑上恢复当前 MP730 / Wudangstick OpenHarmony 移植工作环境。

本文档默认目标：

1. 能继续维护当前最小 POC。
2. 能继续生成 `bootargs` / `rootfs.ext4` / 烧录包。
3. 能开始编译 OpenHarmony standard donor 系统。

---

## 2. 总体建议

虽然新电脑是 Ubuntu 24.04，但 **不建议直接把 OpenHarmony donor 编译环境裸跑在宿主机上**。

建议拆成两层环境：

### 2.1 宿主机（Ubuntu 24.04）负责

- 项目文件存放
- 串口日志保存
- 文档与脚本编辑
- 与 Windows 烧录机或局域网共享文件
- rootfs 打包工具（`debugfs`、`mkfs.ext4`、`rsync` 等）

### 2.2 容器/隔离环境负责

- OpenHarmony standard donor 源码拉取
- `repo sync`
- `hb set`
- `hb build -f`

建议使用：

- `docker` / `podman`
- 基础镜像优先选 `Ubuntu 22.04` 或 `Ubuntu 20.04`

原因：

- OpenHarmony 官方构建文档长期以 Ubuntu 18.04 / 20.04 系环境为主。
- Ubuntu 24.04 的系统包版本更新，直接裸跑 donor 编译更容易遇到兼容性问题。
- 宿主机保留 24.04 没问题，但 donor 编译建议放进稳定容器里。

---

## 3. 新电脑目录规划

建议采用如下目录结构：

```text
~/workspace/
  mp730_project/
    01_LinuxSDK/
    03_烧写固件/
    04_驱动源码/
    06_测控一体机笔记/
    07_OpenHarmony_POC/
    08_个人笔记/
    README.md
    鸿蒙系统移植评估报告.md
    OpenHarmony迁移设计书_Hi3781V730.docx

  work/
    mp730_clean_rootfs/
      rootfs_clean/

  ohos_donor/
    OpenHarmony/
```

说明：

- `mp730_project/`：当前项目主目录。
- `work/mp730_clean_rootfs/`：当前 Ubuntu-based POC 输入目录。
- `ohos_donor/OpenHarmony/`：后续 donor standard 源码树。

---

## 4. 必须迁移的内容

从旧电脑迁移到新电脑时，至少要带走：

### 4.1 项目目录

- `01_LinuxSDK/`
- `03_烧写固件/`
- `04_驱动源码/`
- `06_测控一体机笔记/`
- `07_OpenHarmony_POC/`
- `08_个人笔记/`
- `README.md`
- `鸿蒙系统移植评估报告.md`
- `OpenHarmony迁移设计书_Hi3781V730.docx`

### 4.2 项目外工作目录

建议额外迁移：

- `~/work/mp730_clean_rootfs/rootfs_clean/`

如果不迁移，后续要重新从 `03_烧写固件/images_20250828/rootfs.ext4` 提取一遍。

---

## 5. 可不优先迁移的内容

如果新电脑磁盘空间有限，以下内容可以不优先迁移，后续重新生成：

- `07_OpenHarmony_POC/output/rootfs_poc_base.ext4`
- `07_OpenHarmony_POC/output/rootfs_poc_ohos.ext4`
- `07_OpenHarmony_POC/output/burn_packages/package_poc_linux/`
- `07_OpenHarmony_POC/output/burn_packages/package_poc_ohos/`

但以下内容必须保留：

- `07_OpenHarmony_POC/scripts/`
- `07_OpenHarmony_POC/output/bootargs/`
- `07_OpenHarmony_POC/session*.log`
- `03_烧写固件/images_20250828/`

---

## 6. 宿主机基础依赖

在 Ubuntu 24.04 宿主机执行：

```bash
sudo apt update
sudo apt install -y \
  git git-lfs curl wget unzip zip xz-utils zstd p7zip-full \
  rsync file bc bison flex gperf make cmake ninja-build \
  python3 python3-pip python3-venv python3-setuptools \
  openjdk-11-jdk \
  gcc g++ gawk \
  e2fsprogs dosfstools mtools \
  libssl-dev libncurses5-dev libncursesw5-dev zlib1g-dev \
  libc6-dev libffi-dev libelf-dev libxml2-utils xsltproc \
  device-tree-compiler ccache jq
```

再执行：

```bash
git lfs install
```

---

## 7. 当前 POC 必需工具检查

确认以下命令可用：

```bash
which debugfs
which mkfs.ext4
which resize2fs
which e2fsck
which rsync
which sha256sum
```

如果这些命令可用，当前 `07_OpenHarmony_POC` 的脚本才能继续使用。

---

## 8. 当前 POC 回归顺序

新电脑上不要一开始就编 donor。

先做当前 POC 回归：

### 8.1 回归脚本

检查以下脚本存在且可运行：

- `07_OpenHarmony_POC/scripts/build_rootfs_poc.sh`
- `07_OpenHarmony_POC/scripts/generate_bootargs_poc.sh`
- `07_OpenHarmony_POC/scripts/assemble_burn_package.sh`
- `07_OpenHarmony_POC/scripts/rollback_to_factory.sh`

### 8.2 回归产物

检查以下产物存在：

- `07_OpenHarmony_POC/output/bootargs/bootargs_linux.bin`
- `07_OpenHarmony_POC/output/bootargs/bootargs_ohos.bin`

### 8.3 回归目标

至少应能复现：

- `package_poc_linux` 可正常烧录与启动
- `package_poc_ohos` 可复现：
  - `init=/init`
  - `[POC] /init wrapper started`

只有当前 POC 回归通过后，再开始 donor 编译。

---

## 9. Ubuntu 24.04 上 donor 编译建议

### 9.1 不建议直接裸跑的原因

Ubuntu 24.04 作为宿主机本身没问题，但 donor 编译存在以下风险：

- 系统 Python 版本更高
- 默认包版本更高
- OpenHarmony 某些依赖脚本和工具可能默认按旧版 Ubuntu 测试
- 直接在宿主机上混装环境，后续排障成本更高

### 9.2 推荐方案

使用容器执行 donor 编译。

例如：

```bash
mkdir -p ~/workspace/ohos_donor
cd ~/workspace/ohos_donor

docker run -it --name ohos-builder \
  -v ~/workspace/ohos_donor:/work \
  -v ~/workspace/mp730_project:/mp730_project \
  ubuntu:22.04 bash
```

容器里再安装 donor 构建依赖，并执行 `repo` / `hb`。

---

## 10. Windows 侧烧录环境建议

如果后续继续使用 HiTool 烧录，建议保留一台 Windows 烧录机，至少准备：

- HiTool
- `tftpd64` / `tftpd32`
- 稳定的串口工具

网络建议：

- 板端：`192.168.3.10`
- PC：`192.168.3.100`
- 掩码：`255.255.255.0`

避免再次使用：

- `ipaddr=192.168.3.0`

---

## 11. 新电脑上的第一周目标

建议按以下顺序推进：

### Day 1
- 恢复项目目录
- 安装宿主机依赖
- 验证当前 POC 脚本能运行

### Day 2
- 回归 `package_poc_linux`
- 回归 `package_poc_ohos`
- 确认仍能看到 `init=/init` 和 wrapper 日志

### Day 3
- 准备 donor 编译容器
- 安装 `repo` / `hb`

### Day 4-5
- 拉取 OpenHarmony standard donor 源码
- 先编一个官方支持的 standard 产品

---

## 12. 当前环境一句话建议

> Ubuntu 24.04 适合做宿主机，不适合直接当 donor 构建环境；推荐“24.04 宿主机 + 22.04 容器”双层结构。


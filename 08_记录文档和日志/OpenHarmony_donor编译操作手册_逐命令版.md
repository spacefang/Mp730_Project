# OpenHarmony donor 编译操作手册（逐命令版）

## 1. 文档目标

本文档给出一套可以直接执行的 donor 编译流程，默认面向：

- 宿主机：Ubuntu 24.04
- donor 编译环境：Ubuntu 22.04 容器
- 目标：先编出一个官方 OpenHarmony standard donor 产品，拿到 `ramdisk.img` / `system.img` / `vendor.img`

本文档不直接针对 Hi3781V730 建产品，而是先拿官方 standard 产品作为 donor。

---

## 2. 先决条件

宿主机已经准备好：

- `docker` 或 `podman`
- 足够磁盘空间（建议至少预留 250GB）
- 稳定网络

建议目录：

```text
~/workspace/
  mp730_project/
  ohos_donor/
```

---

## 3. 宿主机准备目录

在宿主机执行：

```bash
mkdir -p ~/workspace/mp730_project
mkdir -p ~/workspace/ohos_donor
```

如果当前工程已经迁移到新电脑，确保项目目录位于：

```bash
~/workspace/mp730_project
```

---

## 4. 启动 Ubuntu 22.04 donor 容器

在宿主机执行：

```bash
docker run -it --name ohos-builder \
  -v ~/workspace/ohos_donor:/work \
  -v ~/workspace/mp730_project:/mp730_project \
  ubuntu:22.04 bash
```

说明：

- `/work`：容器内 donor 工作目录
- `/mp730_project`：当前板卡工程目录，只读/读写均可，由宿主机决定

如果容器已经存在，再次进入：

```bash
docker start -ai ohos-builder
```

---

## 5. 容器内安装基础依赖

进入容器后执行：

```bash
apt update
apt install -y \
  git git-lfs curl wget unzip zip xz-utils zstd p7zip-full \
  python3 python3-pip python3-setuptools python3-venv \
  openjdk-11-jdk \
  gcc g++ gawk make cmake ninja-build \
  bc bison flex gperf rsync file \
  libssl-dev libncurses5-dev libncursesw5-dev zlib1g-dev \
  libc6-dev libffi-dev libelf-dev libxml2-utils xsltproc \
  dosfstools mtools e2fsprogs ccache jq repo
```

然后执行：

```bash
git lfs install
python3 -m pip install --upgrade pip setuptools
```

> 说明：不同 OpenHarmony 版本对 `hb` 的安装方式可能有差异。当前文档先按“源码内自带 hb 或后续补装”处理，不在这里假定单一 pip 包名。

---

## 6. 获取 repo 工具（如果系统 repo 不可用）

如果上一步安装的 `repo` 不可用，执行：

```bash
curl -s https://gitcode.com/oschina/repo/raw/fork_flow/repo-py3 -o /usr/local/bin/repo
chmod a+x /usr/local/bin/repo
pip3 install requests
```

然后检查：

```bash
repo --help | head
```

---

## 7. 初始化 donor 源码目录

在容器内执行：

```bash
mkdir -p /work/OpenHarmony
cd /work/OpenHarmony
```

---

## 8. 拉取 OpenHarmony 4.1 Release 源码

推荐先按发布 Tag 拉一份稳定 donor：

```bash
repo init -u https://gitcode.com/openharmony/manifest \
  -b refs/tags/OpenHarmony-v4.1-Release \
  --no-repo-verify
```

然后同步：

```bash
repo sync -c
repo forall -c 'git lfs pull'
```

如果网络不稳定，可重复执行 `repo sync -c`。

---

## 9. donor 源码获取完成后的第一步检查

在容器内执行：

```bash
pwd
ls
```

确认当前目录是：

```bash
/work/OpenHarmony
```

再检查几个典型目录是否存在：

```bash
ls build
ls vendor || true
ls device || true
ls startup || true
```

---

## 10. 安装/确认 hb 工具

先尝试直接执行：

```bash
hb --help
```

如果 `hb` 可用，继续下一步。

如果不可用，优先在源码树中查找官方工具入口：

```bash
find /work/OpenHarmony -maxdepth 3 \( -name hb -o -name 'ohos-build' -o -name 'build.sh' \) | sed -n '1,50p'
```

### 10.1 常见 fallback

如果源码树里存在 `build.sh`，可以先确认：

```bash
./build.sh -h
```

但当前阶段仍建议优先使用 `hb set` / `hb build -f`。

---

## 11. 选择 donor 产品

进入 donor 源码根目录后执行：

```bash
cd /work/OpenHarmony
hb set
```

交互选择建议：

1. 选择当前路径 `.`
2. 选择一个 **官方 standard 产品**
3. 优先考虑官方文档中有 standard 支持的产品，例如 RK3568 / DAYU200 路线

原则：

- 要选 **standard** 产品
- 不要选 `mini` / `small` / `qemu-arm64-linux-min`
- donor 的目标是拿到 `system.img` / `vendor.img` / `ramdisk.img`

选择完成后执行：

```bash
hb env
```

记录以下信息：

- root path
- board
- kernel
- product
- product path
- device path

---

## 12. 开始 donor 编译

在 donor 源码根目录执行：

```bash
cd /work/OpenHarmony
hb build -f
```

说明：

- `hb build -f` = 全量编译
- donor 第一轮编译时间较长，取决于机器性能和缓存状态

---

## 13. donor 编译完成后的检查

编译成功后，先找 images 目录：

```bash
find out -type d | rg 'packages/.*/images|images$' | sed -n '1,50p'
```

然后查找关键镜像：

```bash
find out -type f \( \
  -name 'ramdisk.img' -o \
  -name 'system.img' -o \
  -name 'vendor.img' -o \
  -name 'userdata.img' \
\) | sort
```

目标是至少拿到：

- `ramdisk.img`
- `system.img`
- `vendor.img`

如果没有 `vendor.img`，说明你大概率没选到合适的 standard donor 产品。

---

## 14. donor 编译日志与产物保存建议

建议在 donor 目录记录以下信息：

```bash
hb env > /work/OpenHarmony/hb_env.txt
find out -type f \( -name 'ramdisk.img' -o -name 'system.img' -o -name 'vendor.img' -o -name 'userdata.img' \) | sort > /work/OpenHarmony/donor_images.txt
```

建议同时记录：

- 选择的 product 名称
- 所属 board/company
- 产物实际路径

---

## 15. donor 编译成功后的下一步

成功拿到 donor 产物后，不要直接烧录到 MP730。

下一步应当是：

1. 解包 `ramdisk.img`
2. 解包 `system.img`
3. 解包 `vendor.img`
4. 分析：
   - `/init`
   - `/etc/init.cfg`
   - `/system/etc/init/*.cfg`
   - `/vendor/etc/init.*.cfg`
   - `/vendor/etc/fstab.*`

这一步完成后，才进入当前工程的下一阶段：

> 把 donor 的 `ramdisk + system + vendor` 缝合到当前 `rootfs.ext4` 载体里

---

## 16. donor 编译失败时的最小排查顺序

### 16.1 `repo init` / `repo sync` 失败

先检查：

```bash
repo --version
python3 --version
git lfs version
```

然后重试：

```bash
repo sync -c
```

### 16.2 `hb` 不存在

先查：

```bash
find /work/OpenHarmony -maxdepth 4 | rg '/hb$|ohos-build|build.sh'
```

### 16.3 编译成功但没有 `vendor.img`

优先怀疑：

- 选错 donor 产品
- 选到了非 standard 形态

这时应重新：

```bash
hb set
hb env
hb build -f
```

---

## 17. donor 与当前板卡工程的边界

需要明确：

- donor 源码树：用于获取上游 standard 用户态结构
- 当前 `mp730_project`：用于适配 MP730 / Wudangstick

不要在 donor 源码树里直接做 MP730 的临时改造。

正确做法是：

- donor 用来“编”和“拆”
- `mp730_project` 用来“缝”和“适配”

---

## 18. 当前阶段一句话目标

> 先在新电脑上编出一个官方 OpenHarmony standard donor，确认拿到 `ramdisk.img/system.img/vendor.img`，再进入 MP730 的 fused rootfs 接入阶段。


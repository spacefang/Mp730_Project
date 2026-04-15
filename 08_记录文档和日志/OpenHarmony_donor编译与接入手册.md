# OpenHarmony donor 编译与接入手册

## 1. 文档目标

本文档用于指导下一阶段工作：

1. 获取并编译一个官方 OpenHarmony standard donor 系统。
2. 明确 donor 的关键产物。
3. 规划如何把 donor 用户态缝合到当前 MP730 / Wudangstick 的 rootfs 烧录链中。

---

## 2. 当前阶段的定位

当前已经完成的是：

- Linux 内核继续使用原厂 5.10
- 分区布局不变
- `rootfs.ext4` 烧录路径不变
- `bootargs` 已切换到 `init=/init`
- `/init` wrapper 已被验证可以被内核执行

因此后续真正的主线变为：

> 获取真实 OpenHarmony standard 用户态产物，并把它接入当前板卡。

---

## 3. donor 的含义

这里的 donor 指：

- 先不针对 Hi3781V730 直接建产品
- 先选一个官方支持的 OpenHarmony standard 产品
- 把这个产品编出来
- 用它的标准用户态产物作为“结构样本”和“用户态来源”

换句话说，donor 的目标不是直接运行在 MP730 上，而是为了拿到：

- `ramdisk.img`
- `system.img`
- `vendor.img`
- `userdata.img`

以及对应的：

- `init.cfg`
- `vendor init cfg`
- `fstab`
- 必要共享库和服务组织方式

---

## 4. 第一阶段目标

第一阶段不要碰 Hi3781V730 专属适配。

先完成：

1. 拉取 OpenHarmony standard 源码。
2. 运行 `hb set`。
3. 成功执行 `hb build -f`。
4. 在产物目录里找到 standard 系统镜像。

---

## 5. donor 编译建议

## 5.1 建议版本

建议优先选择：

- OpenHarmony 4.1.x

原因：

- 与当前 Linux 5.10 基础更接近
- 文档和社区资料更容易找到
- 用作第一阶段 donor 更稳妥

## 5.2 建议环境

建议在 Ubuntu 22.04 容器内执行 donor 编译。

宿主机仍然可以是 Ubuntu 24.04。

---

## 6. donor 源码目录建议

建议单独放在：

```text
~/workspace/ohos_donor/OpenHarmony/
```

不要与当前 `mp730_project` 混放。

原因：

- donor 是上游样本工程
- 当前项目是板卡适配工程
- 两者应物理隔离，避免后续脚本和产物互相污染

---

## 7. donor 第一轮编译目标

第一轮编译时，目标很简单：

- 选一个官方支持的 standard 产品
- 编译成功
- 拿到标准 images 产物

第一轮不要求：

- donor 在你手上的 MP730 上运行
- donor 内核与当前板卡匹配
- donor 驱动完整可用

---

## 8. donor 编译产物重点检查

编译完成后，重点检查输出目录中的：

- `ramdisk.img`
- `system.img`
- `vendor.img`
- `userdata.img`

如果是 standard 产品，通常应在类似以下目录找到：

```text
out/<product>/packages/phone/images/
```

不同版本目录可能略有差异，但核心目标不变：

- 找到系统用户态镜像
- 找到 vendor 镜像
- 找到 ramdisk 镜像

---

## 9. 编译完成后先不要做的事

拿到 donor 后，先不要立刻：

- 改 `flash_d.xml`
- 直接替换当前板子的 boot 镜像
- 直接打进 donor 的内核
- 直接改 HDF 驱动

第一阶段先只做 **用户态结构分析**。

---

## 10. donor 产物拆解目标

拿到 donor 镜像后，下一步要做的不是烧录，而是解包分析：

### 10.1 `ramdisk.img`

重点看：

- `/init`
- `/etc/init.cfg`
- early-init 所需基础目录
- 启动早期依赖

### 10.2 `system.img`

重点看：

- `/system/bin`
- `/system/etc/init/*.cfg`
- 系统服务和共享库布局

### 10.3 `vendor.img`

重点看：

- `/vendor/etc/init.*.cfg`
- `/vendor/etc/fstab.*`
- vendor 自定义服务与 HAL/HDF 相关目录

---

## 11. 和当前板卡框架如何缝合

当前板卡框架已经固定：

- 仍然刷 `rootfs.ext4`
- 仍然保留 Linux 内核
- 仍然保留分区方案
- `bootargs` 已支持 `init=/init`

因此后续不建议第一步就改成标准分区模型，而建议先做：

> fused rootfs

即：

- 把 donor 的 `ramdisk` 内容放到 `/`
- 把 donor 的 `system.img` 解包到 `/system`
- 把 donor 的 `vendor.img` 解包到 `/vendor`
- 最终再整体打成一个 ext4 rootfs

这样可以继续复用：

- 当前 `rootfs.ext4` 载体
- 当前 HiTool 烧录链
- 当前 rootfs 分区

---

## 12. 当前脚本后续改造方向

现有：

- `07_OpenHarmony_POC/scripts/build_rootfs_poc.sh`

后续应支持新的输入模式，例如：

```bash
--ohos-ramdisk-dir <dir>
--ohos-system-dir <dir>
--ohos-vendor-dir <dir>
```

输出目标仍然是：

- `rootfs.ext4`

但内容不再是 Ubuntu rootfs + wrapper，而是：

- OHOS ramdisk 根内容
- `/system`
- `/vendor`
- 必要挂载点

---

## 13. 真正接入前的最小目标

第一版 fused rootfs 不追求完整功能，只追求：

1. 内核执行 OHOS 真 `/init`
2. init 能输出串口日志
3. 不直接 panic
4. 至少能看见 init/fstab/cfg 解析走到哪里

也就是说，第一目标不是图形，不是应用，不是完整系统服务，而是：

> 让 OHOS init 真正接管启动链

---

## 14. 后续最容易卡住的点

预计优先会卡在：

1. `init.cfg` 导入链
2. `vendor/etc/fstab.*` 与当前单 rootfs 模型不一致
3. `ohos.boot.hardware` 对应配置文件找不到
4. `/data`、`/vendor`、`/system` 的挂载方式不匹配
5. binder / 参数服务 / 日志服务 / HDF 依赖未满足

因此后续一定要：

- 先看 donor 配置文件
- 再决定板卡侧怎么最小改造
- 不要直接盲改内核或驱动

---

## 15. 推荐推进顺序

### 阶段 A：编 donor
- 拉源码
- 编标准产品
- 拿到 `ramdisk.img/system.img/vendor.img`

### 阶段 B：拆 donor
- 解包三类镜像
- 识别 init/fstab/vendor cfg 入口

### 阶段 C：做 fused rootfs
- 改脚本
- 组装新的 ext4 rootfs
- 保留当前烧录链

### 阶段 D：跑真 OHOS init
- 去掉当前 wrapper
- 让 donor `/init` 接管
- 看串口日志

### 阶段 E：补齐内核与驱动能力
- binder
- 参数服务
- 日志
- HDF
- 关键外设

---

## 16. 当前阶段一句话目标

> 先编出官方 standard donor，拿到真实 `ramdisk/system/vendor`，再把它缝进现有 `rootfs.ext4` 框架，而不是继续在 Ubuntu rootfs 上扩展伪 OHOS 行为。


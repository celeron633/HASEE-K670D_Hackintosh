# after_v2.bin 固件 ACPI 对照

[返回文档目录](README.md)

分析及修正日期：2026-12-03。用户确认当前机器使用 `after_v2.bin`。固件静态分析后，已按用户要求修正 EFI 中确定的假 EC 重名问题；未刷写 BIOS 或执行硬件测试。

## 来源与复现

- 输入：`D:/Project/W650Kx_B09HA01_9th/dump/after_v2.bin`，6,291,456 字节（BIOS 区域，不是完整 SPI 镜像）。
- SHA-256：`20b521dddc473096be1fe51bc5ae87e0c09940333888435637c590a6bbe57493`，重新计算后与旧回读校验记录一致。
- 使用已有 UEFIExtract 解包；扫描解包二进制中的 DSDT/SSDT 表头，检查长度并按内容 SHA-256 去重。发现 1 张 DSDT、35 张 SSDT，36 张表的长度及校验和均有效，iASL 20251212 均成功反编译。
- 仓库外分析目录：`D:/Project/W650Kx_B09HA01_9th/analysis/after_v2_acpi/`。以 `manifest.json` 中的 36 个条目为准；该目录可能保留试提取文件，不能按目录文件数量计数。
- 提取脚本：同一 `analysis/` 下的 `extract_after_v2_acpi.py`；原始备份、提取表及运行日志均留在仓库外。
- 以下行号对应 `DSDT-13-A_M_I.dsl`，未把固件原生表加入 OpenCore 加载列表。

固件内同时包含多种显卡、平台和 CPU 功耗模板；36 张表不意味着启动时全部加载。固件可以修改表内容或动态加载其他表，仍需实机 ACPI 导出确认最终命名空间。

## 六张补丁的结论

| 当前补丁 | 固件证据 | 结论 |
| --- | --- | --- |
| SSDT-EC-USBX | 第 26984–26990 行定义 `\_SB.PCI0.LPCB.EC`，HID 为 PNP0C09；具有 `_GPE`、`_CRS`、`_REG` 和 EmbeddedControl 区域 | **已修正同名设备冲突**：删除补丁中的假 EC 和无用 LPCB External，仅保留 USBX；真实 EC 保持原样 |
| SSDT-PLUG | 第 10255–10257 行在 `_PR` 下定义 `Processor (CPU0, ...)` | 目标路径和 ProcessorObj 类型匹配；检查过的 CPU0 作用域未发现原生 `_DSM`。X86PlatformPlugin 是否挂载仍需实测 |
| SSDT-ARTC | 第 24371 行的 `LPCB.RTC` 只有 `_HID`、`_CRS`；资源为 0x70 起始、长度 8、IRQ 8 | 添加 RTC._STA 不与这份 DSDT 重名；未发现原生 ARTC。只能确认结构匹配，不能证明替换 RTC 是必要的，暂不调整 |
| SSDT-SBUS | 第 12084 行定义 `\_SB.PCI0.SBUS`，地址 0x001F0004 | 父路径匹配；提取表中未发现 BUS0、DVL0 的同名定义。仍为可选补丁 |
| SSDT-PNLF | 提取表中未发现 PNLF 的同名定义 | 未发现同名冲突；不据此改变 `_UID=0x10`、核显 framebuffer、EDID 或显示连接器 |
| SSDT-ALS0 | 提取表中未发现 ALS0 的同名定义 | 未发现同名冲突；虚拟传感器不代表存在真实环境光硬件 |

提取表中也未发现 USBX 的同名定义。当前 USBX 与 USBPorts 的供电数值差异仍待实机确认，本轮未改动。

参考：[Dortania：原生 PNP0C09 已命名为 EC 时，无需再创建 SSDT-EC，Skylake 及更新平台仍需 USBX](https://dortania.github.io/Getting-Started-With-ACPI/Universal/ec-methods/manual.html#pnp0c09-already-named-ec)。

## 电池识别线索

- 第 24824 行定义 `\_SB.BAT0`。`_STA` 依赖 `PCI0.LPCB.EC.ECOK` 和 `EC.BAT0`；只有两者满足时返回 0x1F，否则返回 0x0F（未报告电池存在）。
- `_BIF`（第 24906 行）和 `_BST`（第 24978 行）依赖 ECOK；更新方法还检查电池存在位。不满足时返回含 0xFFFFFFFF 的未知数据。
- `EC._REG`（第 27013 行附近）在 EmbeddedControl 区域可用且 `PSF0 & 1` 满足时设置 ECOK。可据此检查开机时 EC 初始化及电池状态通知，但静态文件不能证明满电开机问题的根因。
- `BDC0/BFC0/BPR0/BRC0/BPV0` 等 32 位电池字段属于 `OperationRegion (RAM, SystemMemory, ...)`（第 27108 行附近），并非直接属于 EmbeddedControl。`EC81` 才是 EmbeddedControl 区域，其 FCMD/FDAT/FBUF 等字段为 8 位。不能仅依据这些电池字段超过 8 位就应用 EC 字段拆分补丁。

## 修正与验证

保留文件名 `SSDT-EC-USBX.aml`，因此 `OC/config.plist` 的既有路径、启用状态和顺序无需改变。重新编译并替换完整 AML；反编译部署文件确认只有 USBX，没有假 EC 或 LPCB 引用。逐块比较确认 USBX 的 `_DSM`、`_STA` 和全部供电值未改变。

验证：iASL 20251212 编译为 0 错误、0 警告、0 提示；OpenCore 1.0.8 ocvalidate 无问题；28 个启用项及 Kext 内部文件引用有效；六张 AML 的长度和校验和通过；`git diff --check` 通过。源码及 AML 的 SHA-256 已更新至 `maintenance/acpi-review.json`。

回退时须同时恢复修正前的 AML 和 DSL；配置路径无需调整，但回退将恢复已确认的假 EC 重名问题。未修改其他五张部署 AML、核显参数、USB 映射或供电数值。

## 后续实机验证

1. 使用测试 U 盘启动，导出当前 BIOS 设置下的实机 ACPI 表，确认 EC、RTC 和 CPU0 的最终状态。
2. 分别测试满电冷启动、非满电冷启动、插拔电源和睡眠唤醒，记录电池是否存在、容量/充电状态是否更新；同时检查 X86PlatformPlugin、USB 和显示表现。

静态 EC 冲突已修正，但不能据此断言原有电池问题已经定位或修复。其余不确定项暂不修改。

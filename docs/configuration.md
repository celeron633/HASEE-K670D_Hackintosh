# 配置与组件说明

[返回文档目录](README.md)

本分支只维护 macOS Ventura 13.7.8（22H730）。下表为当前部署内容，文中的[实机检查](hardware-check.md)及修复历史均来自 Tahoe 26。

## 驱动版本

本分支采用上游 [Ventura 实验版](https://github.com/retropineaple/ForbiddenItlwm/blob/v0.7.0-beta.4/docs/VENTURA.md)，已包含 [PR #141](https://github.com/retropineaple/ForbiddenItlwm/pull/141) 的两项修复。无需运行旧版 Tahoe 构建脚本。EFI 只包含一套 Wi-Fi 驱动，内核范围用于防止误载。

| 组件 | 当前版本 | 说明 |
| --- | --- | --- |
| OpenCore / OpenRuntime / 配套 EFI 工具 | 1.0.8 | 同一 RELEASE 包 |
| HfsPlus.efi | OcBinaryData 固定提交 | 来源和哈希见 maintenance/extra-drivers.json |
| Lilu | 1.7.2 | 最先加载 |
| WhateverGreen | 1.7.1 | 保留原屏幕参数 |
| VirtualSMC / SMCProcessor / SMCSuperIO | 1.3.8 | 同版本配套 |
| SMCBatteryManager | 1.3.8 | 替代 ACPIBatteryManager |
| AppleALC | 1.9.8 | 配合系统 AppleHDA，layout-id=29 |
| NVMeFix | 1.1.3 | NVMe 电源管理 |
| RealtekRTL8111 | 发布包 v3.0.0，内部 CFBundleVersion 3.0.4 | 保留上游原始版本值 |
| ForbiddenItlwm | 0.7.0-beta.4 Ventura（内部版本 0.7.0） | 实验版，Darwin 22.0.0 至 22.99.99，仅 22H730 有上游测试记录 |
| IntelBluetoothFirmware / IntelBTPatcher | 2.5.3 | 沿用本机已初始化过控制器的 lshbluesky 维护版 |
| BlueToolFixup | 2.7.2 | 来自官方 BrcmPatchRAM 包，Intel 蓝牙也需要 |
| VoodooPS2Controller | 2.3.7 | 键盘、鼠标、触控板插件；内含 VoodooInput 1.1.6 |
| BrightnessKeys | 1.0.3 | 官方 RELEASE；依赖 Lilu；配合 BKEY revision 5，Tahoe 上已验证 Fn 亮度键 |
| USBPorts | 本机原始映射 | 11 个端口，同时保留原始键和兼容键 |

完整下载 URL、发布包 SHA-256 和 Kext 文件哈希见 `maintenance/kext-releases.json`。本分支包含 16 个顶层 Kext 和 4 个 VoodooPS2 插件。USBPorts 哈希沿用 `maintenance/usbports-tahoe.json`。

## 已做的配置调整

- 按 OC 1.0.8 的 Sample.plist 迁移字段，增加 ResetNvramEntry，保留旧 NVRAM 的 1x 显示缩放。
- 沿用 MacBookPro16,1 和原有机器标识。不要将本机标识复制给其他机器。
- USBPorts 的 model 和 personality 名同步改为 MacBookPro16,1，端口布局及内部设备标识不变；关闭 XhciPortLimit。
- 设置 DisableIoMapper=true，避免初次安装时 Intel 无线等驱动受到 VT-d / AppleVTD 映射影响。
- 移除 AirportBrcmFixup、BrcmBluetoothInjector、BrcmFirmwareData、BrcmPatchRAM3，换成 IntelBluetoothFirmware + IntelBTPatcher + BlueToolFixup；不加载 IntelBluetoothInjector。BlueToolFixup 虽来自 BrcmPatchRAM 项目，但也是当前 Intel 蓝牙组合的一部分。
- ACPIBatteryManager 改为 SMCBatteryManager；ApplePS2SmartTouchPad 改为 VoodooPS2，旧驱动及配置条目已移除，避免两套驱动同时接管设备。
- 移除 CPUFriend 和原 CPUFriendDataProvider。旧调校来自 i3-9100 / MacBookPro15,2，不直接用于新的 CPU 与 SMBIOS。
- BIOS 负责关闭独显，移除 SSDT-DDGPU_V2，去掉核显下的 disable-external-gpu 注入。
- 保留 SecureBootModel=Disabled 和原 SIP 设置。启动参数为 `keepsyms=1 -itlawdloff`，移除只用于扫描诊断的 `-itlscandiag`。本机仅启用普通 Wi-Fi，按[上游安装说明](https://github.com/retropineaple/ForbiddenItlwm/blob/v0.7.0-beta.4/docs/INSTALL.md)保留 IntelBTPatcher。不要同时加载 BTLEAdvFixup，两者会冲突。ForbiddenItlwm 排在蓝牙组件之后。

## 保留的硬件调校与 Tahoe 实测历史

以下仅记录原配置在 Tahoe 上的表现。Ventura 仍需逐项验证，尤其是内置音频、5 GHz 和睡眠恢复。

- 核显仍使用原来可用的 Kaby Lake 兼容注入：平台 ID 0x591B0000、设备 ID 0x591B，以及内屏 EDID 和显存补丁。用户确认核显和亮度正常，实机报告 Metal 3、2048 MB 动态显存；HDMI 仍待测试。
- 移除旧 SSDT-Cpu0Ist 及配套 CpuPm / Cpu0Ist 删表规则，保留 SSDT-PLUG 的 plugin-type=1 注入。实机确认 X86PlatformPlugin 已加载、machdep.xcpm.mode=1；短时采样观察到核心 C6 和动态频率，无系统温控/性能限制警告，长期温度和负载表现仍待测试。
- **内置音频：已恢复设备识别。** Tahoe 26.7.3 原先缺少 AppleHDA，Lilu / AppleALC 已加载但音频设备为空。加入 SimpleHDA 1.0.2 RELEASE 后，实机已识别内置扬声器和麦克风，保留 layout-id=29。部署、验证范围与回退见[修复记录](fixes.md)。
- Wi-Fi 使用 ForbiddenItlwm，已移除 itlwm 及其加载条目，不再使用 HeliPort。实机 PCI ID 为 `8086:24fb`，上游检查归入旧版 iwm 路径，仅支持普通 Wi-Fi，AirDrop 不受支持；保留 IntelBTPatcher，不添加 BTLEAdvFixup 或 `-btleadv`。原版此前重启及 2.4 GHz 已确认；用户确认 htchan2 内置启动及主力 5 GHz 连接修复，Wi-Fi 睡眠恢复和长期稳定性待实测。
- 蓝牙已恢复控制器初始化：USB 设备 8087:0aa7 位于 HS03，UsbConnector 与 usb-port-type 均为 255；保持 IntelBluetoothFirmware / IntelBTPatcher 2.5.3、BlueToolFixup 2.7.2，补齐 NVRAM 后状态为 On、固件 v4352 c4352。配对、重启及睡眠后的蓝牙仍待验证，修复和回退见[修复记录](fixes.md)。
- 新 VoodooPS2 的触控板手势、点击和键盘快捷键，以及 SMCBatteryManager 的电量/充电状态需要实测。电池的原有满电开机识别问题不承诺已修复。
- 已修复实机插电满电时误报 Battery Power 的问题：主 EFI 启用 ACPSR 及配套重命名，macOS 下绕过 _PSR 附带的旧 CPU 调节逻辑，仍读取原固件缓存，没有强制设为插电。用户确认重启后显示 AC Power、ExternalConnected=Yes；满电时不充电、电流为零。拔电、重新插电及睡眠唤醒仍待验证。ACDIAG 诊断表暂时保留，证据、部署及回退见 [电源状态诊断说明](ac-power-diagnostic.md)。

## ACPI 审核（2026-12-03）

逐一检查了原有 9 张表的长度、校验和、反编译及重新编译结果。ACPI 补丁没有必须随 OpenCore 一起升级的版本号，按实际作用和固件匹配情况处理。

| 补丁 | 处理 | 原因 / 待确认事项 |
| --- | --- | --- |
| SSDT-Cpu0Ist | 移除，同时撤销两条 CPU 删表规则 | 包含写死的 LPSS/TPSS、2900 MHz 常规最高档及 0x28 倍频控制值，不是 i5-9500 的定制表；改走 PLUG/XCPM，恢复固件原表 |
| SSDT-UIAC | 移除 | 定义 UIA00000/RMCF，供 USBInjectAll 读取；当前没有该驱动，已有 USBPorts 的 11 端口映射 |
| SSDT-DDGPU_V2 | 移除 | BIOS 已负责关闭独显；旧表包含多个通用 GPU 路径，独立回编译还缺少一个父 Scope 声明，不能作为本机精确补丁 |
| SSDT-PLUG | 保留原 AML | 向 `\\_PR.CPU0` 注入 plugin-type=1；after_v2 固件 DSDT 已确认路径和 Processor 类型匹配，安装后检查 X86PlatformPlugin |
| SSDT-PNLF | 小幅修正 | 删除与 _HID 并存的无用 _ADR=0，消除编译警告；保留 _UID=0x10 和现有背光行为，不盲目切换 CFL 背光参数 |
| SSDT-ALS0 | 更新 | 保留虚拟光线传感器，增加 Darwin-only _STA，不向其他系统暴露虚拟 ALS；它不等同于真实自动亮度传感器 |
| SSDT-EC-USBX | 已修正 | after_v2 分析确认假 EC 与原生 EC 重名，已删除假 EC，仅保留 USBX；保留原文件名、Darwin-only _STA 和供电值 |
| SSDT-ARTC | 暂保留原 AML | 在 macOS 下关闭原 RTC、添加替代 ARTC；after_v2 原生 RTC 没有 _STA，不存在该项重名。替换是否必要仍待实测，不因 CPU 是九代就换 AWAC 补丁 |
| SSDT-SBUS | 保留原 AML，属于可选项 | 添加 BUS0/DVL0 的 SMBus 兼容设备；after_v2 父路径匹配，未发现同名定义。不是 USB 映射，也不是必需的启动补丁 |

保留表的可读源码在 `maintenance/acpi/`，审查和编译结果在 `maintenance/acpi-review.json`。使用 ACPICA iASL 20251212；修改后的 3 张表已重新编译，其余 3 张表保持原始二进制。当前 6 张表均可编译，0 错误、0 警告；PLUG 有 3 条未使用方法参数的提示，不影响其转发接口。

已对用户确认正在使用的 `after_v2.bin` 完成固件静态提取：1 张 DSDT、35 张 SSDT 模板均通过长度、校验和检查及反编译。**已移除 SSDT-EC-USBX 中与原生 `LPCB.EC` 重名的假 EC，仅保留 USBX，重新编译并通过 OC 1.0.8 校验。** 文件名和配置引用不变，真实 EC 保持原样。CPU0 的 Processor 类型和路径匹配，原生 RTC 没有 `_STA`；SBUS 父路径存在，未发现 BUS0/DVL0、PNLF、ALS0、USBX 同名定义。详细证据、电池初始化线索、验证与回退说明见 [固件 ACPI 对照](firmware-acpi-review.md)。其余不确定项未修改；固件模板不等于启动后的最终 ACPI 表，电池问题是否改善仍需实测。

USBX 的供电总值为 5100，而 USBPorts 中睡眠/唤醒总值为 2600/3200；保留曾经可用的数值，待实机查看最终合并属性再统一，避免凭空改动充电能力。

参考：[PLUG/XCPM](https://github.com/dortania/Getting-Started-With-ACPI/blob/master/Universal/plug.md)、[USBInjectAll/UIAC](https://github.com/RehabMan/OS-X-USB-Inject-All)、[OpenCore ACPI 示例](https://github.com/acidanthera/OpenCorePkg/tree/1.0.8/Docs/AcpiSamples/Source)。

## 上游参考

- [OpenCore 1.0.8](https://github.com/acidanthera/OpenCorePkg/releases/tag/1.0.8)
- [Apple Tahoe 支持机型](https://support.apple.com/en-la/122867)
- [Apple macOS 27 支持机型](https://support.apple.com/en-us/127255)
- [WhateverGreen 核显说明](https://github.com/acidanthera/WhateverGreen/blob/master/Manual/FAQ.IntelHD.en.md)
- [AppleALC：Tahoe 的 AppleHDA 限制](https://github.com/acidanthera/AppleALC)
- [Intel 蓝牙安装组合](https://openintelwireless.github.io/IntelBluetoothFirmware/FAQ.html)
- [Intel 蓝牙 Tahoe 分支](https://github.com/lshbluesky/IntelBluetoothFirmware/releases/tag/v2.5.3)
- [ForbiddenItlwm 0.7.0-beta.4 Ventura](https://github.com/retropineaple/ForbiddenItlwm/releases/tag/v0.7.0-beta.4) / [上游安装说明](https://github.com/retropineaple/ForbiddenItlwm/blob/v0.7.0-beta.4/docs/INSTALL.md)
- [Tahoe 历史版本 0.7.0-beta.2](https://github.com/retropineaple/ForbiddenItlwm/releases/tag/v0.7.0-beta.2) / [安装与仅 Wi-Fi 组合](https://github.com/retropineaple/ForbiddenItlwm/blob/v0.7.0-beta.2/docs/INSTALL.md)

## History

- 2021/11/06：OC 0.6.5，macOS 10.14.6。
- 2021/11/07：更新 Kext 与配置。
- 2021/11/08：通过 USB 映射修复即时唤醒问题。
- 2021/11/13：OC 0.7.5，macOS 10.15.7。
- 2026/12/02：OC 1.0.8；更新 Kext，准备 i5-9500 / AC 3160 的 Tahoe 26 全新安装测试配置。旧电池问题待实测。
- 2026/12/03：审核 ACPI，移除旧 CPU 频率表、UIAC 和独显补丁，修正 ALS0、USBX 与 PNLF。
- 2026/12/03：清理 8 个停用 Kext、10 条加载配置，同步精简版本清单。

# HASEE K670D Hackintosh

## 当前目标

**macOS Tahoe 26 全新安装测试配置，OpenCore 1.0.8 RELEASE / X64。**
更新日期：2026-12-02。已通过静态校验，尚未在目标机器实际启动，不能视为完整验证的 Tahoe EFI。

macOS 27 只支持 Apple 芯片，不能在本机 i5-9500 上原生安装；经用户确认，目标改为 Tahoe 26。

| 硬件 | 配置 |
| --- | --- |
| 型号 | HASEE K670D G4E6 / Clevo W650KJ1/KK1 系列 |
| CPU | Intel Core i5-9500 |
| 核显 | Intel UHD 630 |
| 独显 | 用户在 BIOS 中彻底关闭 |
| Wi-Fi / 蓝牙 | Intel Dual Band Wireless AC 3160（用户确认） |
| 有线网卡 | RTL8111（原仓库记录） |
| 内存 / 硬盘 | Micron DDR4 2400 8G × 2 / HFS256G39TNH-73A0A（原仓库记录） |

## 驱动版本

除 Intel 蓝牙采用明确支持 Tahoe 的维护分支外，使用各项目官方最新正式发布包。

| 组件 | 当前版本 | 说明 |
| --- | --- | --- |
| OpenCore / OpenRuntime / 配套 EFI 工具 | 1.0.8 | 同一 RELEASE 包 |
| HfsPlus.efi | OcBinaryData 固定提交 | 来源和哈希见 maintenance/extra-drivers.json |
| Lilu | 1.7.2 | 最先加载 |
| WhateverGreen | 1.7.1 | 保留原屏幕参数 |
| VirtualSMC / SMCProcessor / SMCSuperIO | 1.3.8 | 同版本配套 |
| SMCBatteryManager | 1.3.8 | 替代 ACPIBatteryManager |
| AppleALC | 1.9.8 | Tahoe 内置声卡限制见下文 |
| NVMeFix | 1.1.3 | NVMe 电源管理 |
| CPUFriend | 1.3.0 | 已更新但禁用，连同旧 DataProvider 一起停用 |
| RealtekRTL8111 | 发布包 v3.0.0，内部 CFBundleVersion 3.0.4 | 保留上游原始版本值 |
| itlwm | 2.3.0 | 配合 HeliPort 1.5.0，不使用 AirportItlwm |
| IntelBluetoothFirmware / IntelBTPatcher | 2.5.3 | lshbluesky 的 Tahoe 维护分支 |
| BlueToolFixup | 2.7.2 | 来自官方 BrcmPatchRAM 包，Intel 蓝牙也需要 |
| VoodooPS2Controller | 2.3.7 | 键盘、鼠标、触控板插件；内含 VoodooInput 1.1.6 |
| USBPorts | 本机原始映射 | 保留 11 个端口，仅更新机型匹配 |

完整下载 URL、发布包 SHA-256 和 Kext 文件哈希见 `maintenance/kext-releases.json`。旧版禁用组件保留在磁盘上，不代表正在加载，也不再单独升级。

## 已做的配置调整

- 按 OC 1.0.8 的 Sample.plist 迁移字段，增加 ResetNvramEntry，保留旧 NVRAM 的 1x 显示缩放。
- SMBIOS 从 MacBookPro15,2 调整为 Tahoe 支持的 Coffee Lake 机型 MacBookPro16,1，生成新的序列号、MLB 和 UUID，保留原 ROM。不要将本机标识复制给其他机器。
- USBPorts 的 model 和 personality 名同步改为 MacBookPro16,1，端口布局及内部设备标识不变；关闭 XhciPortLimit。
- 设置 DisableIoMapper=true，避免初次安装时 Intel 无线等驱动受到 VT-d / AppleVTD 映射影响。
- 禁用 AirportBrcmFixup、BrcmBluetoothInjector、BrcmFirmwareData、BrcmPatchRAM3，换成 IntelBluetoothFirmware + IntelBTPatcher + BlueToolFixup；不加载 IntelBluetoothInjector。
- ACPIBatteryManager 改为 SMCBatteryManager；ApplePS2SmartTouchPad 改为 VoodooPS2，旧驱动保持禁用，避免两套驱动同时接管设备。
- 禁用 CPUFriend 和原 CPUFriendDataProvider。旧调校来自 i3-9100 / MacBookPro15,2，不直接用于新的 CPU 与 SMBIOS。
- BIOS 负责关闭独显，禁用 SSDT-DDGPU_V2，去掉核显下的 disable-external-gpu 注入。
- 保留 SecureBootModel=Disabled、原 SIP 设置及原有其余启动参数；没有添加全局测试版绕过参数。

## 保留的硬件调校与待实测项

- 核显仍使用原来可用的 Kaby Lake 兼容注入：平台 ID 0x591B0000、设备 ID 0x591B，以及内屏 EDID 和显存补丁。未盲目更换 framebuffer 或连接器布局；Tahoe 下需验证内屏、加速、亮度和 HDMI。
- SSDT-Cpu0Ist、SSDT-PLUG 等原有 ACPI 表仍保留。CPUFriend 停用不代表 CPU 电源管理已经完成优化；后续按 i5-9500 的实际频率、温度和睡眠表现评估这些旧表。
- **内置音频：Tahoe 已移除 AppleHDA。AppleALC 更新后仍可能没有扬声器、耳机或麦克风。** 原 layout-id=29 保留，未附带或注入来源不明的 AppleHDA，也未修改系统卷。安装后再选择恢复 AppleHDA 等方案；USB 音频可用于临时测试。
- Wi-Fi 使用 itlwm + HeliPort。安装器/恢复环境不能依赖 HeliPort，首次安装优先连接有线网络。Intel 无线不保证 AirDrop 等 Continuity 功能。
- 蓝牙连接能力、唤醒及 AC 3160 的兼容性仍需测试；固件异常时先完全关机再开机。旧 USB 映射内已有内部端口，但仍需核实蓝牙实际所在端口。
- 新 VoodooPS2 的触控板手势、点击和键盘快捷键，以及 SMCBatteryManager 的电量/充电状态需要实测。电池的原有满电开机识别问题不承诺已修复。

## 安装与回退

1. BIOS 关闭独显、关闭固件 Secure Boot，使用 UEFI 启动；其余先沿用原来能启动的设置。
2. 准备 Tahoe 26 安装 U 盘，将本项目 BOOT 和 OC 整体复制为 U 盘上的 `EFI/BOOT` 和 `EFI/OC`。不要只替换 OpenCore.efi。
3. 首次启动优先连接网线，准备 USB 键盘/鼠标作为输入备用。先测试 U 盘引导，确认正常后再备份并替换系统盘 EFI。
4. 安装进入系统后安装 HeliPort 1.5.0 管理 Wi-Fi；本地副本位于项目同级的 `HeliPort-1.5.0.dmg`。
5. 若内置输入回退：禁用 VoodooPS2Controller 及其全部插件，重新启用原 ApplePS2SmartTouchPad 的三个条目。若电池回退：禁用 SMCBatteryManager，启用原 ACPIBatteryManager。两套不要同时加载。

完整回退应恢复整套 BOOT、OC，避免版本混用。项目同级已有两个备份：

- `HASEE-K670D_Hackintosh-before-OC-1.0.8.zip`：最初的 OC 0.7.5 项目。
- `HASEE-K670D-before-Tahoe-kext-upgrade.zip`：已升级 OC 1.0.8，但尚未更换 Kext / SMBIOS 的状态。

## 验证

使用官方 OC 1.0.8 `Utilities/ocvalidate/ocvalidate.exe OC/config.plist` 检查配置；另外检查启用项文件引用、Kext 依赖顺序、发布包哈希和 USB 映射。静态校验无法代替目标机器的启动测试。

## 上游参考

- [OpenCore 1.0.8](https://github.com/acidanthera/OpenCorePkg/releases/tag/1.0.8)
- [Apple Tahoe 支持机型](https://support.apple.com/en-la/122867)
- [Apple macOS 27 支持机型](https://support.apple.com/en-us/127255)
- [WhateverGreen 核显说明](https://github.com/acidanthera/WhateverGreen/blob/master/Manual/FAQ.IntelHD.en.md)
- [AppleALC：Tahoe 的 AppleHDA 限制](https://github.com/acidanthera/AppleALC)
- [Intel 蓝牙安装组合](https://openintelwireless.github.io/IntelBluetoothFirmware/FAQ.html)
- [Intel 蓝牙 Tahoe 分支](https://github.com/lshbluesky/IntelBluetoothFirmware/releases/tag/v2.5.3)
- [itlwm](https://github.com/OpenIntelWireless/itlwm/releases/tag/v2.3.0) / [HeliPort](https://github.com/OpenIntelWireless/HeliPort/releases/tag/v1.5.0)

## History

- 2021/11/06：OC 0.6.5，macOS 10.14.6。
- 2021/11/07：更新 Kext 与配置。
- 2021/11/08：通过 USB 映射修复即时唤醒问题。
- 2021/11/13：OC 0.7.5，macOS 10.15.7。
- 2026/12/02：OC 1.0.8；更新 Kext，准备 i5-9500 / AC 3160 的 Tahoe 26 全新安装测试配置。旧电池问题待实测。

## Original author

https://github.com/cc336625 credit && thanks to his work!

# HASEE K670D Hackintosh

## 当前目标

**macOS Tahoe 26 全新安装测试配置，OpenCore 1.0.8 RELEASE / X64。**
更新日期：2026-12-04。已在目标机器进入 macOS 26.7.3；用户确认睡眠、核显、声音和 Fn 亮度键正常，USB 兼容修正后恢复。蓝牙补齐 NVRAM 后已恢复开启，配对及重启后的持久性仍待验证，不能视为完整验证的 Tahoe EFI。

macOS 27 只支持 Apple 芯片，不能在本机 i5-9500 上原生安装；经用户确认，目标改为 Tahoe 26。

| 硬件 | 配置 |
| --- | --- |
| 型号 | HASEE K670D G4E6 / Clevo W650KJ1/KK1 系列 |
| CPU | Intel Core i5-9500 |
| 核显 | Intel UHD 630 |
| 独显 | 用户在 BIOS 中彻底关闭 |
| Wi-Fi / 蓝牙 | Intel Dual Band Wireless AC 3160（用户确认） |
| 有线网卡 | RTL8111（原仓库记录） |
| 内存 / 硬盘 | Micron DDR4 2400 8G × 2（原仓库记录）/ WDC PC SN730 512 GB NVMe（本次实机读取） |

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
| AppleALC | 1.9.8 | 配合 SimpleHDA，实机已识别内置扬声器和麦克风 |
| SimpleHDA | 1.0.2 | 上游正式 RELEASE；仅 Darwin 25.x 启用 |
| NVMeFix | 1.1.3 | NVMe 电源管理 |
| RealtekRTL8111 | 发布包 v3.0.0，内部 CFBundleVersion 3.0.4 | 保留上游原始版本值 |
| itlwm | 2.3.0 | 配合 HeliPort 1.5.0，不使用 AirportItlwm |
| IntelBluetoothFirmware / IntelBTPatcher | 2.5.3 | lshbluesky 的 Tahoe 维护分支 |
| BlueToolFixup | 2.7.2 | 来自官方 BrcmPatchRAM 包，Intel 蓝牙也需要 |
| VoodooPS2Controller | 2.3.7 | 键盘、鼠标、触控板插件；内含 VoodooInput 1.1.6 |
| BrightnessKeys | 1.0.3 | 官方 RELEASE；接收 ACPI 亮度键通知，依赖 Lilu；用户确认正常 |
| USBPorts | 本机原始映射 | 保留 11 个端口，仅更新机型匹配 |

完整下载 URL、发布包 SHA-256 和 Kext 文件哈希见 `maintenance/kext-releases.json`。已移除 8 个停用的旧 Kext 及其配置条目，当前保留 17 个顶层 Kext；回退文件从 Git 历史恢复。

## 已做的配置调整

- 按 OC 1.0.8 的 Sample.plist 迁移字段，增加 ResetNvramEntry，保留旧 NVRAM 的 1x 显示缩放。
- SMBIOS 从 MacBookPro15,2 调整为 Tahoe 支持的 Coffee Lake 机型 MacBookPro16,1，生成新的序列号、MLB 和 UUID，保留原 ROM。不要将本机标识复制给其他机器。
- USBPorts 的 model 和 personality 名同步改为 MacBookPro16,1，端口布局及内部设备标识不变；关闭 XhciPortLimit。
- 设置 DisableIoMapper=true，避免初次安装时 Intel 无线等驱动受到 VT-d / AppleVTD 映射影响。
- 移除 AirportBrcmFixup、BrcmBluetoothInjector、BrcmFirmwareData、BrcmPatchRAM3，换成 IntelBluetoothFirmware + IntelBTPatcher + BlueToolFixup；不加载 IntelBluetoothInjector。BlueToolFixup 虽来自 BrcmPatchRAM 项目，但也是当前 Intel 蓝牙组合的一部分。
- ACPIBatteryManager 改为 SMCBatteryManager；ApplePS2SmartTouchPad 改为 VoodooPS2，旧驱动及配置条目已移除，避免两套驱动同时接管设备。
- 移除 CPUFriend 和原 CPUFriendDataProvider。旧调校来自 i3-9100 / MacBookPro15,2，不直接用于新的 CPU 与 SMBIOS。
- BIOS 负责关闭独显，移除 SSDT-DDGPU_V2，去掉核显下的 disable-external-gpu 注入。
- 保留 SecureBootModel=Disabled、原 SIP 设置及原有其余启动参数；没有添加全局测试版绕过参数。

## 保留的硬件调校与待实测项

- 核显仍使用原来可用的 Kaby Lake 兼容注入：平台 ID 0x591B0000、设备 ID 0x591B，以及内屏 EDID 和显存补丁。用户确认核显和亮度正常，实机报告 Metal 3、2048 MB 动态显存；HDMI 仍待测试。
- 移除旧 SSDT-Cpu0Ist 及配套 CpuPm / Cpu0Ist 删表规则，保留 SSDT-PLUG 的 plugin-type=1 注入。实机确认 X86PlatformPlugin 已加载、machdep.xcpm.mode=1；短时采样观察到核心 C6 和动态频率，无系统温控/性能限制警告，长期温度和负载表现仍待测试。
- **内置音频：已恢复设备识别。** Tahoe 26.7.3 原先缺少 AppleHDA，Lilu / AppleALC 已加载但音频设备为空。加入 SimpleHDA 1.0.2 RELEASE 后，实机已识别内置扬声器和麦克风，保留 layout-id=29。部署、验证范围与回退见下文。
- Wi-Fi 使用 itlwm + HeliPort。安装器/恢复环境不能依赖 HeliPort，首次安装优先连接有线网络。Intel 无线不保证 AirDrop 等 Continuity 功能。
- 蓝牙已恢复控制器初始化：USB 设备 8087:0aa7 位于 HS03，UsbConnector 与 usb-port-type 均为 255；保持 IntelBluetoothFirmware / IntelBTPatcher 2.5.3、BlueToolFixup 2.7.2，补齐 NVRAM 后状态为 On、固件 v4352 c4352。配对、重启及睡眠后的蓝牙仍待验证，修复和回退见下文。
- 新 VoodooPS2 的触控板手势、点击和键盘快捷键，以及 SMCBatteryManager 的电量/充电状态需要实测。电池的原有满电开机识别问题不承诺已修复。
- 已修复实机插电满电时误报 Battery Power 的问题：主 EFI 启用 ACPSR 及配套重命名，macOS 下绕过 _PSR 附带的旧 CPU 调节逻辑，仍读取原固件缓存，没有强制设为插电。用户确认重启后显示 AC Power、ExternalConnected=Yes；满电时不充电、电流为零。拔电、重新插电及睡眠唤醒仍待验证。ACDIAG 诊断表暂时保留，证据、部署及回退见 [电源状态诊断说明](maintenance/ac-power-diagnostic.md)。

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

已对用户确认正在使用的 `after_v2.bin` 完成固件静态提取：1 张 DSDT、35 张 SSDT 模板均通过长度、校验和检查及反编译。**已移除 SSDT-EC-USBX 中与原生 `LPCB.EC` 重名的假 EC，仅保留 USBX，重新编译并通过 OC 1.0.8 校验。** 文件名和配置引用不变，真实 EC 保持原样。CPU0 的 Processor 类型和路径匹配，原生 RTC 没有 `_STA`；SBUS 父路径存在，未发现 BUS0/DVL0、PNLF、ALS0、USBX 同名定义。详细证据、电池初始化线索、验证与回退说明见 [固件 ACPI 对照](maintenance/firmware-acpi-review.md)。其余不确定项未修改；固件模板不等于启动后的最终 ACPI 表，电池问题是否改善仍需实测。

USBX 的供电总值为 5100，而 USBPorts 中睡眠/唤醒总值为 2600/3200；保留曾经可用的数值，待实机查看最终合并属性再统一，避免凭空改动充电能力。

参考：[PLUG/XCPM](https://github.com/dortania/Getting-Started-With-ACPI/blob/master/Universal/plug.md)、[USBInjectAll/UIAC](https://github.com/RehabMan/OS-X-USB-Inject-All)、[OpenCore ACPI 示例](https://github.com/acidanthera/OpenCorePkg/tree/1.0.8/Docs/AcpiSamples/Source)。

## USB：Tahoe 兼容修复

实机日志确认 8086:a12f / AppleUSBXHCISPT 已匹配旧映射，但没有端口节点，随后进入 D3/Off。按 [USBMap 上游实现](https://github.com/corpnewt/USBMap/blob/master/USBMapInjectorEdit.py)，为 11 个端口补齐 `usb-port-number` 和 `usb-port-type`，保留旧字段、布局、匹配条件及供电值。来源与 SHA-256 见 `maintenance/usbports-tahoe.json`。

用户已确认 USB 恢复；各端口速率、内部设备和睡眠唤醒尚未完整验证。部署时完整替换 `OC/Kexts/USBPorts.kext`；回退则恢复修改前的完整 Kext。

## Fn 亮度键：按本机 OEM2 事件区分方向

升级前使用 ApplePS2Keyboard 4.6.8，当前使用 VoodooPS2 2.3.7。亮度滑块正常，但直接加入 BrightnessKeys 仍未收到通知；加入本机 BKEY 后按键有反应，却都加亮度。实机追踪确认：减、加键都进入 `_Q12`，对应 `EC.OEM2=0x06/0x07`。不能仅按方法名判定方向。

当前启用官方 BrightnessKeys 1.0.3 RELEASE（位于 Lilu 之后），配合 `SSDT-BKEY.aml` revision 4：macOS 下 `_Q12` 读取一次 OEM2，0x06 发送减亮度通知 0x87，0x07 发送加亮度通知 0x86；未知值、非 macOS 或目标节点缺失时调用原方法。保留 `_Q11` 的减亮度语义，不写 EC 寄存器、不改 PNLF。两条 DSDT 方法头重命名在 after_v2 中各唯一匹配，必须与新表成对启停。来源、事件证据及哈希见 `maintenance/brightness-keys-review.json`。

部署：同步替换 `OC/config.plist`、`OC/ACPI/SSDT-BKEY.aml` 和完整 `OC/Kexts/BrightnessKeys.kext`。从 DEBUG 测试退出时使用本仓库的正式文件，不再使用仓库外追踪表。重启后从中间亮度分别测试 Fn+F8 减、Fn+F9 加及连续调节。**静态校验已通过，2026-12-04 用户确认亮度快捷键正常。**

回退：同时禁用 SSDT-BKEY 和两条配套重命名；需要撤销 BrightnessKeys 时再禁用其 Kernel/Add 条目并移除完整 Kext。USB 修复可独立保留。历史调试包的来源和哈希记录于 `maintenance/brightness-keys-debug.json`，调试包及运行日志不纳入版本控制。

## 内置声卡：Tahoe AppleHDA 恢复

2026-12-04 根据实机输出加入 [SimpleHDA 1.0.2 正式版](https://github.com/laobamac/SimpleHDA/releases/tag/v1.0.2)。这是独立第三方 Lilu 插件，用于补齐 Tahoe 缺少的 AppleHDA，与 AppleALC 配合使用。上游声明其 AppleHDA 600.2 载荷来自 macOS 15.8 KDK 24H23；来源声明及许可证保存在 `maintenance/licenses/SimpleHDA/`。发布包 SHA-256 已与 GitHub 资产 digest 核对，包内清单也已校验；部署文件哈希纳入 `maintenance/kext-releases.json`。

- 加载顺序：Lilu → AppleALC → SimpleHDA；本机限定 Darwin 25.x（MinKernel=25.0.0，MaxKernel=25.99.99）。
- 所需 `DisableLinkeditJettison=true` 原本已开启；保留原 layout-id=29、ACPI、启动参数及 SIP 设置。
- 本轮仅部署 EFI 插件，不修改系统卷或重建内核集合。可选 HAL 未安装，先使用上游支持的普通 IOAudio 路径。不要叠加其他 AppleHDA 恢复方案或 VoodooHDA。

部署：同步本仓库 `OC/config.plist` 和完整 `OC/Kexts/SimpleHDA.kext` 到实际引导分区 `EFI/OC/` 的对应位置，然后重启。已有 Lilu 1.7.2 / AppleALC 1.9.8 可继续使用。重启后检查：

```bash
sudo kmutil showloaded | grep -Ei 'SimpleHDA|AppleHDA|AppleALC|Lilu'
system_profiler SPAudioDataType
```

实机验证（2026-12-04）：Lilu 1.7.2、AppleALC 1.9.8、SimpleHDA 1.0.2 均已加载；系统列出默认内置输入（Internal Microphone，双声道，48000 Hz）和默认内置输出（Internal Speakers，双声道，44100 Hz）。已确认设备枚举恢复，用户进一步确认已有声音；录音、耳机插拔及唤醒后的音频仍待单独测试。

此方案在内存恢复驱动，系统目录内仍没有 AppleHDA.kext 是正常的。若仍无设备，先确认 SimpleHDA 加载，再采集 HDEF / IOHDACodecDevice 信息核对编解码器与 layout。静态校验不能代替本机声音验证。

回退：将 Kernel/Add 中 SimpleHDA 的 Enabled 设为 false 并重启，即可回到本轮修改前的音频状态；彻底撤销时再删除该条目与完整 Kext，也可从 Git 恢复修改前配置。

## 实机只读检查（2026-12-04）

本次通过 SSH 检查 macOS 26.7.3（25G342），运行中 OpenCore 报告 REL-108。未改动实机 EFI、NVRAM 或电源设置，未触发睡眠、重启或压力测试；未对磁盘中的整套 EFI 做文件哈希比对。

- 用户确认睡眠、核显、声音、亮度快捷键正常；远程确认关键 Kext 加载、Metal 3、内置输入/输出和 XCPM 工作。
- NVMe 为 WDC PC SN730 512 GB，SMART Verified、TRIM 开启，数据卷约剩余 455 GiB。满电插电时显示 AC Power、ExternalConnected=Yes、IsCharging=No；电池报告满充容量 4092 mAh、设计容量 4400 mAh、70 次循环，仅代表固件上报值。
- 所查系统和用户诊断目录内，近 7 天没有找到 panic 或 Sleep/Wake 故障报告；本次启动日志的定向查询未发现 ACPI AE_、I/O error 或 NVMe timeout。该范围不代表完整硬件健康认证。
- **待处理：蓝牙初始化失败。** 近 7 天系统目录中有 33 份 bluetoothd 故障报告；检查时 launchd 显示本次启动已运行 162 次、上次退出码为 1。USB 枚举和内部端口类型正确，三个相关 Kext 均已加载，根因仍需继续区分冷启动固件状态与系统兼容性。[上游排障说明](https://openintelwireless.github.io/IntelBluetoothFirmware/Troubleshooting.html)要求先核对冷启动、Kext 和 USB 枚举；本轮没有执行冷启动。
- **电源设置待按使用习惯调整：** 电池与插电下 sleep=0、displaysleep=0，自动睡眠和熄屏均关闭；hibernatemode=0、standby=0，当前属于内存睡眠，没有断电恢复保障。历史日志出现 GLAN/XDCI 网络相关唤醒，插电 womp=1；用户当前确认睡眠正常，暂不改这些设置。SSH 自身也会产生临时保持唤醒断言。
- 有线 en1 已连接 1000baseT，en0 未连接，本轮未验证 Wi-Fi 联网；HDMI、蓝牙配对、USB 3 各物理端口速率、录音、非满电充电及拔插电源仍待实测。

## 蓝牙：补齐 Tahoe 控制器 NVRAM（2026-12-04）

上述只读检查后继续修复。实机原先缺少两个蓝牙变量，导致 bluetoothd 无法取得控制器信息并循环重启。[BlueToolFixup 上游](https://github.com/acidanthera/BrcmPatchRAM#bluetoolfixupkext)要求补齐变量，但其 README 的控制器信息示例为 13 字节；本机 Tahoe 26.7.3 明确报 `CFDataGetLength(internalControllerInfoRef) != 14 -- it returned 13`，因此按实机要求使用 **14 个零字节**，不能照搬 13 字节示例。

`OC/config.plist` 的 `NVRAM/Add/7C436110-AB2A-4BBB-A880-FE41995C9F82` 新增 Data：

- `bluetoothExternalDongleFailed`：1 个零字节，Base64 `AA==`。
- `bluetoothInternalControllerInfo`：14 个零字节，Base64 `AAAAAAAAAAAAAAAAAAA=`。

同时在同 GUID 的 `NVRAM/Delete` 加入这两个键，使每次 OpenCore 启动先删除再注入，避免失败状态残留。没有更换 Kext、修改 USB 映射或添加启动参数。

实机写入后仅重启蓝牙服务即恢复：地址有效、State=On、Chipset=THIRD_PARTY_DONGLE、Firmware Version=v4352 c4352，日志成功取得 8087:0AA7。这里的 THIRD_PARTY_DONGLE 是系统对第三方蓝牙的分类，不表示换成了外置硬件。服务 PID/运行次数在后续观察中保持稳定；配对、冷启动和睡眠唤醒后的连接仍待实测。

已同步到机器上唯一找到的 EFI 配置 `/Volumes/OPENCORE/EFI/OC/config.plist`，即 OPENCORE U 盘；内置盘 EFI 分区为空。本地与部署文件 SHA-256 一致，OC 1.0.8 ocvalidate、33 个启用项文件引用和 Kext 清单哈希检查通过。原配置备份在目标机 `/Users/dengxh/EFI-backups/bluetooth-20261204/config-before.plist`，不在仓库中。

回退：恢复备份配置（或从当前配置的 Add/Delete 中移除上述两键），然后用 `sudo nvram -d bluetoothExternalDongleFailed` 和 `sudo nvram -d bluetoothInternalControllerInfo` 删除本次新增的持久变量并重启。无需重置全部 NVRAM。

## 安装与回退

1. 按 [本机 BIOS 设置清单](maintenance/bios-settings.md) 核对独显关闭、CFG Lock 关闭、固件 Secure Boot 关闭、UEFI/CSM 和 AHCI 等项目；文档包含 after_v2 菜单定位、当前 EFI 的依赖及回退步骤，不确定项保留现状。
2. 准备 Tahoe 26 安装 U 盘，将本项目 BOOT 和 OC 整体复制为 U 盘上的 `EFI/BOOT` 和 `EFI/OC`。不要只替换 OpenCore.efi。
3. 首次启动优先连接网线，准备 USB 键盘/鼠标作为输入备用。先测试 U 盘引导，确认正常后再备份并替换系统盘 EFI。
4. 安装进入系统后安装 HeliPort 1.5.0 管理 Wi-Fi；本地副本位于项目同级的 `HeliPort-1.5.0.dmg`。
5. 若内置输入或电池驱动需要回退，先从 Git 提交 `2048757` 恢复对应旧 Kext 和配置条目，再禁用替代驱动、启用旧驱动。输入设备需同时处理主 Kext 及插件；电池的两套驱动也不要同时加载。

完整回退应恢复整套 BOOT、OC，避免版本混用。项目同级已有两个备份：

- `HASEE-K670D_Hackintosh-before-OC-1.0.8.zip`：最初的 OC 0.7.5 项目。
- `HASEE-K670D-before-Tahoe-kext-upgrade.zip`：已升级 OC 1.0.8，但尚未更换 Kext / SMBIOS 的状态。

后续改动使用 Git 回退，不再额外创建备份。本轮 ACPI 清理前版本为 `0aeb982`。之前生成的测试 ZIP 不会自动跟随仓库更新，测试本轮配置请从当前仓库复制 BOOT、OC。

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
- 2026/12/03：审核 ACPI，移除旧 CPU 频率表、UIAC 和独显补丁，修正 ALS0、USBX 与 PNLF。
- 2026/12/03：清理 8 个停用 Kext、10 条加载配置，同步精简版本清单。

## Original author

https://github.com/cc336625 credit && thanks to his work!

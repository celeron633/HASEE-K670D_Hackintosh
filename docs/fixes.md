# 修复记录

[返回文档目录](README.md)

本文记录 Tahoe 的问题证据、修复方式、验证范围和回退方法。文中路径相对于仓库根目录。插电识别修复另见[电源状态诊断](ac-power-diagnostic.md)，ACPI 修复见[配置与组件说明](configuration.md)及[固件对照](firmware-acpi-review.md)。

## Fn+F1：触控板开关（2026-12-04）

实机短时 DTrace 采集时，用户单独按 Fn+F1 三次，分别捕获 `_Q0A`，没有捕获到其他查询事件。基于此证据添加 `SSDT-TPAD`，以 DSDT 方法头唯一匹配将原 `_Q0A` 定义改为 `XQ0A`；macOS 下向本机 `PS2K` 发送 `0x0437`，其他系统调用原方法。没有修改 EC 寄存器或亮度补丁。尚未测试其他 Fn 键是否共用 `_Q0A`，实机回归时需检查。

[VoodooPS2 2.3.7 源码](https://github.com/acidanthera/VoodooPS2/blob/2.3.7/VoodooPS2Keyboard/VoodooPS2Keyboard.cpp)将 `0x04` 前缀通知转换为扩展扫描码的按下和松开；`e037` 在 `RemapPrntScr=true` 时切换触控板。因此仅在现有完整官方包的 Keyboard/Default 配置中加入该布尔值，二进制及版本未变，部署清单已更新。此设置也使单独 PrintScreen 成为触控板开关；与 Windows/Option 修饰键组合可同时禁用键盘和触控板，测试时只按 Fn+F1，不额外按修饰键。

校验：iASL 20251212 编译无错误、警告或提示；OpenCore 1.0.8 ocvalidate、35 个启用项引用、43 个 Kext 文件哈希、依赖顺序及 AML 校验和通过。部署后用户确认 Fn+F1 开关验证通过，并确认单独 PrintScreen 也会切换触控板；其他 Fn 键及睡眠唤醒后的行为仍待单独验证。

部署需同步 `OC/config.plist`、`OC/ACPI/SSDT-TPAD.aml` 与完整 `OC/Kexts/VoodooPS2Controller.kext`，重启生效，无需清 NVRAM。测试连续三次 Fn+F1 能否交替禁用/启用移动、点击与滚动，再检查普通 F1、其他 Fn 键和睡眠唤醒后的行为。

回退需同时恢复部署前的 config 与完整 VoodooPS2Controller 包，并删除 TPAD 表后重启；不要仅删除 AML 而保留 `_Q0A` 重命名。来源、哈希和部署备份位置见 `maintenance/touchpad-toggle.json`。

## USB：Tahoe 兼容修复

实机日志确认 8086:a12f / AppleUSBXHCISPT 已匹配旧映射，但没有端口节点，随后进入 D3/Off。按 [USBMap 上游实现](https://github.com/corpnewt/USBMap/blob/master/USBMapInjectorEdit.py)，为 11 个端口补齐 `usb-port-number` 和 `usb-port-type`，保留旧字段、布局、匹配条件及供电值。来源与 SHA-256 见 `maintenance/usbports-tahoe.json`。

用户已确认 USB 恢复；各端口速率、内部设备和睡眠唤醒尚未完整验证。部署时完整替换 `OC/Kexts/USBPorts.kext`；回退则恢复修改前的完整 Kext。

## Fn 亮度键：启用固件 ACPI 亮度模式

升级前使用 ApplePS2Keyboard 4.6.8，当前使用 VoodooPS2 2.3.7。最初滑块正常，按键通知缺失；加入 BKEY 后两键都进入 `_Q12`。此前仅根据一组 OEM2=06/07 样本硬编码方向，证据不足。用户随后复测发现加亮度无效，减亮度偶尔一次后失效，撤销“快捷键已修复”的结论。

after_v2 原 EC._REG 和唤醒路径在特定 OSYS 条件下执行 `WINF |= One`，亮度查询也按该位选择 ACPI/WMI 路径。本机 OEM2 位于 0xC9、WINF 位于 0xDA；[coreboot Clevo EC 字段说明](https://github.com/coreboot/coreboot/blob/main/src/ec/clevo/it5570e/acpi/ec_ram.asl)将同偏移分别标为旧式亮度档位和 ACPI 亮度控制位，其[初始化](https://github.com/coreboot/coreboot/blob/main/src/ec/clevo/it5570e/acpi/ec.asl)会设置后者。这是支持模式初始化修正的旁证，不证明本机当前 WINF 实测值为零。

当前 `SSDT-BKEY.aml` revision 5 删除 OEM2 方向映射，macOS 下在 EC._INI 中设置 WINF 最低位，保留其他位；沿用本机原有字段，不引入新寄存器地址。`_Q11/_Q12` 分别发送减/加通知 0x87/0x86，由官方 BrightnessKeys 1.0.3 RELEASE 接收。若固件后来清掉该模式位，下次查询重新设置并丢弃当次方向不明的旧模式事件，下一次按键再验证；非 macOS 调用原查询方法。此版本会写 WINF 的模式位，与旧版“完全不写 EC 字段”不同。电池 BFIX、ACPSR、ACDIAG、PNLF 和 USB 配置不变。来源、证据和 SHA-256 见 `maintenance/brightness-keys-review.json`。

部署：已有当前仓库配置的机器只需替换 `OC/ACPI/SSDT-BKEY.aml` 并关机再开机，无需替换电源修复配置。revision 5 已通过静态检查，2026-12-04 用户确认亮度问题彻底修复。未单独记录连续按键次数和睡眠唤醒测试结果，不将此次确认扩展为完整电源回归验证。

回退本轮：从 Git 恢复上一版 SSDT-BKEY.aml，关机再开机；若 EC 保持模式位，普通热重启不能保证恢复原值。彻底撤销亮度补丁时，同时禁用 BKEY 表与两条重命名，不能只删表。恢复为默认固件模式可能需要按厂商方式执行 EC 复位，不通过任意 EC 写值回退。USB 和电源修复可独立保留。

## 内置声卡：Tahoe AppleHDA 恢复

2026-12-04 根据实机输出加入 [SimpleHDA 1.0.2 正式版](https://github.com/laobamac/SimpleHDA/releases/tag/v1.0.2)。这是独立第三方 Lilu 插件，用于补齐 Tahoe 缺少的 AppleHDA，与 AppleALC 配合使用。上游声明其 AppleHDA 600.2 载荷来自 macOS 15.8 KDK 24H23；来源声明及许可证保存在 `maintenance/licenses/SimpleHDA/`。发布包 SHA-256 已与 GitHub 资产 digest 核对，包内清单也已校验；部署文件哈希记录在 `master` 分支的 `maintenance/kext-releases.json`。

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

## 蓝牙：补齐 Tahoe 控制器 NVRAM（2026-12-04）

[实机只读检查](hardware-check.md)后继续修复。实机原先缺少两个蓝牙变量，导致 bluetoothd 无法取得控制器信息并循环重启。[BlueToolFixup 上游](https://github.com/acidanthera/BrcmPatchRAM#bluetoolfixupkext)要求补齐变量，但其 README 的控制器信息示例为 13 字节；本机 Tahoe 26.7.3 明确报 `CFDataGetLength(internalControllerInfoRef) != 14 -- it returned 13`，因此按实机要求使用 **14 个零字节**，不能照搬 13 字节示例。

`OC/config.plist` 的 `NVRAM/Add/7C436110-AB2A-4BBB-A880-FE41995C9F82` 新增 Data：

- `bluetoothExternalDongleFailed`：1 个零字节，Base64 `AA==`。
- `bluetoothInternalControllerInfo`：14 个零字节，Base64 `AAAAAAAAAAAAAAAAAAA=`。

同时在同 GUID 的 `NVRAM/Delete` 加入这两个键，使每次 OpenCore 启动先删除再注入，避免失败状态残留。没有更换 Kext、修改 USB 映射或添加启动参数。

实机写入后仅重启蓝牙服务即恢复：地址有效、State=On、Chipset=THIRD_PARTY_DONGLE、Firmware Version=v4352 c4352，日志成功取得 8087:0AA7。这里的 THIRD_PARTY_DONGLE 是系统对第三方蓝牙的分类，不表示换成了外置硬件。服务 PID/运行次数在后续观察中保持稳定；配对、冷启动和睡眠唤醒后的连接仍待实测。

已同步到机器上唯一找到的 EFI 配置 `/Volumes/OPENCORE/EFI/OC/config.plist`，即 OPENCORE U 盘；内置盘 EFI 分区为空。本地与部署文件 SHA-256 一致，OC 1.0.8 ocvalidate、33 个启用项文件引用和 Kext 清单哈希检查通过。原配置备份在目标机 `/Users/dengxh/EFI-backups/bluetooth-20261204/config-before.plist`，不在仓库中。

回退：恢复备份配置（或从当前配置的 Add/Delete 中移除上述两键），然后用 `sudo nvram -d bluetoothExternalDongleFailed` 和 `sudo nvram -d bluetoothInternalControllerInfo` 删除本次新增的持久变量并重启。无需重置全部 NVRAM。

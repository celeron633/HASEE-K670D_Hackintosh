# 修复记录

[返回文档目录](README.md)

记录问题证据、修复方式、验证范围和回退方法。文中路径相对于仓库根目录。插电识别修复另见[电源状态诊断](ac-power-diagnostic.md)，ACPI 修复见[配置与组件说明](configuration.md)及[固件对照](firmware-acpi-review.md)。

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

## 蓝牙：补齐 Tahoe 控制器 NVRAM（2026-12-04）

[实机只读检查](hardware-check.md)后继续修复。实机原先缺少两个蓝牙变量，导致 bluetoothd 无法取得控制器信息并循环重启。[BlueToolFixup 上游](https://github.com/acidanthera/BrcmPatchRAM#bluetoolfixupkext)要求补齐变量，但其 README 的控制器信息示例为 13 字节；本机 Tahoe 26.7.3 明确报 `CFDataGetLength(internalControllerInfoRef) != 14 -- it returned 13`，因此按实机要求使用 **14 个零字节**，不能照搬 13 字节示例。

`OC/config.plist` 的 `NVRAM/Add/7C436110-AB2A-4BBB-A880-FE41995C9F82` 新增 Data：

- `bluetoothExternalDongleFailed`：1 个零字节，Base64 `AA==`。
- `bluetoothInternalControllerInfo`：14 个零字节，Base64 `AAAAAAAAAAAAAAAAAAA=`。

同时在同 GUID 的 `NVRAM/Delete` 加入这两个键，使每次 OpenCore 启动先删除再注入，避免失败状态残留。没有更换 Kext、修改 USB 映射或添加启动参数。

实机写入后仅重启蓝牙服务即恢复：地址有效、State=On、Chipset=THIRD_PARTY_DONGLE、Firmware Version=v4352 c4352，日志成功取得 8087:0AA7。这里的 THIRD_PARTY_DONGLE 是系统对第三方蓝牙的分类，不表示换成了外置硬件。服务 PID/运行次数在后续观察中保持稳定；配对、冷启动和睡眠唤醒后的连接仍待实测。

已同步到机器上唯一找到的 EFI 配置 `/Volumes/OPENCORE/EFI/OC/config.plist`，即 OPENCORE U 盘；内置盘 EFI 分区为空。本地与部署文件 SHA-256 一致，OC 1.0.8 ocvalidate、33 个启用项文件引用和 Kext 清单哈希检查通过。原配置备份在目标机 `/Users/dengxh/EFI-backups/bluetooth-20261204/config-before.plist`，不在仓库中。

回退：恢复备份配置（或从当前配置的 Add/Delete 中移除上述两键），然后用 `sudo nvram -d bluetoothExternalDongleFailed` 和 `sudo nvram -d bluetoothInternalControllerInfo` 删除本次新增的持久变量并重启。无需重置全部 NVRAM。

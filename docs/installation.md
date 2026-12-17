# 安装、验证与回退

[返回文档目录](README.md)

## Ventura 安装与回退

1. 备份数据和原 EFI，保留可启动的 Tahoe 救急 U 盘。按 [BIOS 清单](bios-settings.md)确认独显关闭等本机设置。
2. 另备 Ventura 安装 U 盘，建议选 13.7.8（22H730）。将本分支的 `BOOT/` 和 `OC/` 整体复制为 `EFI/BOOT` 和 `EFI/OC`，不要合并旧目录。准备有线网络。
3. 从测试 U 盘启动，选择新建的 APFS 宗卷或另一块盘安装，保留原系统。安装过程中继续从测试 EFI 引导，按安装阶段选择对应的安装或系统启动项。
4. 用 `sw_vers -productVersion` 和 `sw_vers -buildVersion` 核对 13.7.8 和 22H730。使用系统 Wi-Fi 菜单测试 2.4/5 GHz、重启自动连接和睡眠唤醒。无需 HeliPort。可用 `kmutil showloaded | grep -Ei 'ForbiddenItlwm|AppleALC|AppleHDA|IntelBluetoothFirmware|IntelBTPatcher|BlueToolFixup'` 核对驱动。
5. 验证核显加速、亮度键、扬声器、麦克风、蓝牙配对、USB、触控板开关、电池状态、插拔电源与睡眠恢复。确认稳定后再考虑替换内置 EFI。
6. 若失败，先用原 EFI 引导保留的 Tahoe。若内置 EFI 已替换，使用救急 U 盘启动，核对目标分区后恢复原备份或 `master` 的整套 `BOOT/` 和 `OC/`。勿将 Tahoe 的单个 Kext 混入本分支。

## Ventura 无线检查

本分支仅携带一套实验版 ForbiddenItlwm，配置允许 Darwin 22.x 加载。上游仅测试过 22H730。安装后可检查驱动标识和 AWDL 状态。

```sh
ioreg -l -w0 | grep -E '"ItlwmAWDL(InterfaceBuild|BuildCheck)"'
```

若显示构建标识，应为 `forbidden-0.7.0-beta.4-ventura`。本机通过 `-itlawdloff` 关闭 AWDL，出现 `off: -itlawdloff` 属于预期。若无线驱动影响启动，在测试 U 盘的 `Kernel → Add` 中仅停用 `ForbiddenItlwm.kext`，使用 RTL8111 有线网卡继续排查。其他系统分支的同名驱动不可混用。

## 验证

使用官方 OC 1.0.8 `Utilities/ocvalidate/ocvalidate.exe OC/config.plist` 检查配置；另外检查启用项文件引用、Kext 依赖顺序、发布包哈希和 USB 映射。静态校验无法代替目标机器的启动测试。

## Tahoe 历史记录（2026-12-04 起）

> 以下命令和备份仅适用于当时的 Tahoe 环境。Ventura 使用上方步骤。

- 使用上游 `v0.7.0-beta.2` 的 Tahoe 包，下载在本机 `D:\Project\.local\forbiddenitlwm`，并核对 GitHub asset digest 与上游 SHA256SUMS；目标机无需访问 GitHub。
- 仓库和内置 EFI 将 itlwm 完整替换为 ForbiddenItlwm，仅 Darwin 25.x 启用。现有蓝牙组合保持原样；本机 iwm 硬件不支持 AirDrop，不安装 BTLEAdvFixup。首次切换保留原 boot-args，后续诊断参数见下文。
- 目标机完整旧 EFI 备份：`~/EFI-backups/forbiddenitlwm-20261204/EFI`；本机备份：`D:\Project\.local\forbiddenitlwm\EFI-before.tar.gz`。备份不纳入 Git。
- 重启后在系统 Wi-Fi 菜单连接网络，测试开关、2.4/5 GHz、重启自动连接、睡眠唤醒及蓝牙。静态校验通过不代表实机成功；用户确认前不提交仓库。

若新驱动异常，使用可启动介质进入系统或恢复环境，确认内置 EFI 已挂载，然后恢复旧驱动和配置（系统无法启动时，备份路径需改为 Data 卷上的实际路径）：

```sh
sudo diskutil mount disk0s1
sudo ditto ~/EFI-backups/forbiddenitlwm-20261204/EFI/OC/Kexts/itlwm.kext /Volumes/EFI/EFI/OC/Kexts/itlwm.kext
sudo cp ~/EFI-backups/forbiddenitlwm-20261204/EFI/OC/config.plist /Volumes/EFI/EFI/OC/config.plist
```

旧配置不会加载 ForbiddenItlwm；恢复后可将其移出 EFI。旧 itlwm 方案需要重新安装 HeliPort。需要完整回退时，从备份恢复整套 `BOOT/` 和 `OC/`。

### 5 GHz 诊断（2026-12-05）

用户确认重启和 2.4 GHz 连接正常，主力 5 GHz 网络连接失败。路由器为 WPA2-PSK/CCMP、信道 36、HE80、PMF 关闭；密码核对一致。Mac 定向扫描却报告信道 52，关联超时，日志包含 `INVALID_AKMS`，根因尚未确定。重建目标连接、开关 Wi-Fi 和重启 airportd 均未解决。

经用户同意临时测试 VHT80，仍失败，已恢复 HE80，并核对路由器完整无线配置与测试前备份一致。没有保留路由器改动。

当前 boot-args 为 `keepsyms=1 -itlawdloff -itlscandiag`：关闭 AWDL 路径，仅保留普通 Wi-Fi，并开启不记录网络名的扫描计数诊断。2026-12-05 重启后确认参数生效，但 5 GHz 仍返回关联错误 `-3912`。经用户同意新增临时 WPA2 SSID，在路由器信道 36 上测试，客户端仍报告信道 52 且连接失败；VHT80 下更换新测试名称后未发现网络；不存在的网络名扫描返回空结果。尚不能确定根因。

临时 SSID 已删除，HE80 已恢复，路由器完整无线配置与隔离测试前备份逐字节一致。诊断前 EFI 配置备份在目标机 `~/EFI-backups/wifi-5ghz-20261205/config-before.plist`。回退本轮诊断只需恢复该文件到内置 EFI 的 `OC/config.plist`；问题定位后移除 `-itlscandiag`。仍未提交 Git。

### HT 主信道修复 htchan1（2026-12-05）

**失败实验，已回退，禁止作为可用 EFI 部署。** 用户实测 `htchan1` 导致内置 EFI kernel panic / 循环重启；通过原 U 盘启动后，已恢复内置 EFI 和仓库中的上游原版完整 Kext，以及部署实验版前的配置。文件哈希、启用项引用和 ocvalidate 已复核，内置启动仍待用户复测。失败二进制保存在目标机 `~/EFI-backups/wifi-htchan1-20261205/htchan1-failed.kext`，不在当前 EFI 中。

Panic 已定位：`invalid opcode`，位于 `AirportItlwm::configureInterface() + 0xf1`，恰好对应失败二进制相对地址 `0x491b1` 的 `ud2`。继承代码 `_if_ether.h` 中的 `ether_ifattach()` 声明返回 `int`，实际没有 return；本机 LLVM 19 将该 C++ 未定义行为内联成主动陷阱。最小编译复现中，原声明生成 `ud2`，改为 `void` 后不再生成陷阱。崩溃发生于网卡初始化，尚未进入 HT 信道补丁处理的扫描阶段。此前仅比较符号、构造/析构表和配置的验证不足以发现这一风险；本机构建与部署流程承担此次启动回归责任。当前仅记录原因，没有再次修改或部署 EFI。

进一步读取同一条 CoreWLAN 扫描记录发现：外层 `CHANNEL=52`，帧内 `HT_PRIMARY_CHAN=36`、`VHT_CENTER_CHAN_SEGMENT0=42`；路由器实际为信道 36/80 MHz。这是接收/上报信道与 AP 宣告主信道不一致，不足以证明存在同名 AP。`-itlscandiag` 的接收计数只在 iwx 路径接入，本机 iwm 的 `h0/0` 不能用来判断没有收到帧。

源码中的 `ieee80211_recv_probe_resp()` 没有从 HT Operation IE 读取主信道，非主信道上收到的帧可能覆盖正确的扫描节点。原始 itlwm 也保留该遗漏。OpenBSD 在 [b5c5cec](https://github.com/openbsd/src/commit/b5c5cec872990486cdfe9f0c2dd1c2410af32136) 中已修复同类问题：检查 HT IE 至少 22 字节并读取主信道，然后由已有信道一致性校验丢弃不一致帧。当前仅回移这部分；这是已确认的代码缺陷，与实机现象高度吻合，是否完全解决本机连接仍待验证。

- 基础源码固定到 `83ced9a9c0b16468861e4f28232c8d36c6a9978c`（0.7.0-beta.2），补丁位于 `maintenance/patches/forbiddenitlwm-0.7.0-beta.2-ht-primary-channel.patch`。
- 在本机 WSL 编译完整 Kext，目标机无需下载或安装编译工具。MacKernelSDK、编译器、链接器、源包及产物 SHA-256 记录在 `maintenance/forbiddenitlwm-ht-channel-fix.json`。
- 从修改前后真实源码提取分支进行回归：原版接受 52/36 矛盾记录，修复版拒绝；正常信道和短 HT IE 边界用例通过。x86_64 `MH_KEXT_BUNDLE`、1127 个外部符号以及初始化/析构表与上游发布版核对通过；静态检查不能代替实机测试。
- 实验版标识为 `forbidden-0.7.0-beta.2-htchan1`，已撤下；当前恢复上游标识 `forbidden-0.7.0-beta.2`。配置恢复为实验部署前的 `keepsyms=1 -itlawdloff -itlscandiag`，这组参数此前能够启动。
- 原版完整 Kext 备份在 `~/EFI-backups/wifi-htchan1-20261205/ForbiddenItlwm.kext`，现已恢复至内置 EFI；仓库尚未提交。

仅回退驱动时，挂载内置 EFI 后执行下列命令，再重启（保留失败版本供诊断，避免混合旧文件）：

```sh
sudo diskutil mount disk0s1
sudo mv /Volumes/EFI/EFI/OC/Kexts/ForbiddenItlwm.kext ~/EFI-backups/wifi-htchan1-20261205/htchan1-rejected.kext
sudo ditto ~/EFI-backups/wifi-htchan1-20261205/ForbiddenItlwm.kext /Volumes/EFI/EFI/OC/Kexts/ForbiddenItlwm.kext
```

复现构建时，在固定源码目录放置对应 MacKernelSDK，应用补丁后运行 `maintenance/diagnostics/build-forbidden-linux.py SOURCE CCTOOLS_PREFIX OUTPUT`；所有源码与输出目录放在仓库外。该辅助脚本现要求 void 返回类型修复并生成 htchan2，不能再用于复现原 htchan1。不得仅凭构建或静态检查成功直接部署到内置 EFI。

### htchan2 修复（用户确认内置启动和 5 GHz 正常）

完整的本机工具链安装、固定源码重建和验证命令见 [ForbiddenItlwm 编译](forbiddenitlwm-build.md)。

将 `ether_ifattach()` 返回类型改为 `void`，符合其只执行赋值且所有调用方均不使用返回值的行为，消除非 void 函数缺少 return 的未定义行为。补丁为 `maintenance/patches/forbiddenitlwm-0.7.0-beta.2-ether-ifattach-void.patch`。构建辅助脚本不再全局使用 `-w`，对全部编译单元启用 `-Werror=return-type`，并检查 void 修复已应用。

htchan2 已完成本机全量编译：没有返回值错误；`configureInterface()` 反汇编不再包含 `ud2`，恢复正常返回路径；1127 个外部符号与原版一致，初始化/析构表均为 72 字节。来源和文件哈希见 `maintenance/forbiddenitlwm-htchan2.json`。这些结果只能证明已消除已知编译陷阱，不能证明可启动或 5 GHz 已修好。

完整 Kext 位于本机 `D:\Project\.local\forbiddenitlwm\ForbiddenItlwm-htchan2.kext`。用户随后明确要求直接升级内置 EFI，并保留 U 盘救急：已确认目标为内置 `disk0s1`，将完整 htchan2 包部署到 `/Volumes/EFI/EFI/OC/Kexts/ForbiddenItlwm.kext`，仓库 `OC/` 同步；配置保持原样，救急 U 盘未修改。远端哈希、启用项引用、依赖顺序、组件清单和 ocvalidate 已通过。2026-12-05 用户确认重启后问题修复：内置启动和主力 5 GHz 连接正常；Wi-Fi 睡眠唤醒及长期稳定性尚未验证。

本轮部署前的完整原版驱动和配置备份在 `~/EFI-backups/wifi-htchan2-20261205/`。若启动异常，从救急 U 盘进入系统，挂载内置 EFI，将该目录下的 `ForbiddenItlwm.kext` 和 `config.plist` 恢复到内置 EFI 的对应位置；先移出失败驱动，避免混合文件。

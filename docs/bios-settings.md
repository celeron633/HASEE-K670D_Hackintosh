# BIOS 设置清单：after_v2 / Tahoe 26

[返回文档目录](README.md)

适用：HASEE K670D / W650KK 系列，i5-9500、UHD 630、Intel AC 3160，当前仓库 OpenCore 1.0.8 配置。更新日期：2026-12-03。

本清单用于进入 BIOS 后逐项核对，**不是已经读取到的当前设置值**。用户确认正在使用 after_v2，且独显已经关闭；其余设置需以 BIOS 界面为准。先记录原值，只调整与下表目标不符的必要项，不恢复整套 BIOS 默认值。

## 优先核对

| 设置 | 目标值 | 本机菜单定位 | 原因与注意事项 |
| --- | --- | --- | --- |
| Nvidia VGA: | **Disabled**，保持已关闭状态 | `Advanced → Advanced Chipset Control`；另有 `Chipset → System Agent (SA) Configuration → PEG Port Configuration` | 当前 EFI 已移除独显关闭 SSDT，依赖 BIOS 关闭独显；不要改为 Auto |
| CFG Lock | **Disabled** | `Advanced → Power & Performance → CPU - Power Management Control → CPU Lock Configuration`；进入后标题可能显示 `View/Configure CPU Lock Options` | 当前 `AppleXcpmCfgLock=false`、`AppleCpuPmCfgLock=false`，没有启用 MSR 0xE2 锁定绕过。此项是首次启动前的重点 |
| Secure Boot | **Disabled** | `Security`，或其 `Secure Boot` 子页 | 指 BIOS 固件 Secure Boot；OpenCore 的 `SecureBootModel=Disabled` 不能代替关闭此项。无需清除或重新安装 Secure Boot 密钥 |
| UEFI Boot | **Enabled** | `Boot → UEFI Setting`，或 `Boot → OS Select` | 从 UEFI 模式的安装 U 盘启动 |
| Launch CSM / CSM Support | **Disabled** | `Boot → UEFI Setting / OS Select → Launch CSM`；另核对 `Advanced → CSM Configuration → CSM Support` | 两个名称对应不同菜单变量，若均可见都应核对；不要切回 Legacy 启动 |
| SATA Mode: | **AHCI** | `Advanced`；另有 `Chipset → PCH-IO Configuration → SATA And RST Configuration` | 主要检查此项，不需要遍历模板中的 Serial ATA Controller 0/1/2。若已有 Windows 使用 RAID/RST 启动，应先安排转换，直接切换可能使原系统无法启动 |
| Fast Boot | **Disabled**，至少安装排查期间保持关闭 | `Boot`；另有 `Advanced → Advanced Chipset Control` | 便于完整初始化设备和识别测试 U 盘 |
| XHCI Hand-off | **Enabled** | `Advanced → USB Configuration` | 当前 EFI 另有 `ReleaseUsbOwnership=true`；不要因此禁用 USB 控制器或改动端口布局 |
| Execute Disable Bit | **Enabled** | `Advanced → CPU Configuration` | 保持 CPU 执行保护功能开启 |

以上基础启动建议参考 [Dortania Coffee Lake BIOS 设置](https://dortania.github.io/OpenCore-Install-Guide/config-laptop.plist/coffee-lake.html#intel-bios-settings)；CFG Lock 与 OpenCore 绕过项的关系见 [OpenCore 1.0.8 配置手册](https://github.com/acidanthera/OpenCorePkg/blob/1.0.8/Docs/Configuration.tex)。具体菜单名称取自本机固件，并非套用其他主板的菜单路径。

## 核显：保持可用状态，单独处理显存设置

定位：`Chipset → System Agent (SA) Configuration → Graphics Configuration`。after_v2 不保证出现独立 Chipset 标签；菜单不可见时先跳过，不为显示菜单再次刷 BIOS。

| 设置 | 本机处理方式 |
| --- | --- |
| Internal Graphics | 必须保留核显启用；`Enabled` 是明确的启用值。若当前 Auto 已能正常驱动内屏，先记录现状，不必与其他参数一起改 |
| Primary Display | 保留当前可点亮内屏的设置。`IGFX` 是核显优先选项，但不把 Auto/SG 一律改成 IGFX；确需改变时单独测试，勿选 PEG/PCI 作为核显方案 |
| DVMT Pre-Allocated | 建议核对为 **64M**；这是该固件菜单实际提供的选项，不写不存在的“128M/256M 预分配”步骤。若已为 64M，保持；若较低但原配置可用，作为后续单项测试，不与首次启动的必要设置同时改 |
| DVMT Total Gfx Mem | 保持原值，不把它当作 Pre-Allocated。菜单提供 128M、256M、MAX；无需为了黑苹果盲目选 MAX |
| Aperture Size、LCD Panel Type、背光及面板时序 | 保持原值。它们不能替代 macOS 的 framebuffer、EDID 或连接器调校 |

当前 EFI 保留 Kaby Lake 兼容注入和 `framebuffer-stolenmem` / `framebuffer-fbmem`。即使 BIOS 选了 64M，也不据此直接删除显存补丁或切换平台 ID；内屏、亮度和 HDMI 应分别实测。

## 可保持现状的项目

| 设置 | 处理方式 | 与当前配置的关系 |
| --- | --- | --- |
| VT-d | **保持现状，可 Enabled** | 当前 `DisableIoMapper=true`，无需为了安装强制关闭。菜单位于 Advanced Chipset Control 或 System Agent (SA) Configuration |
| Intel (VMX) Virtualization Technology / Intel Virtualization Technology | 建议保持 Enabled | 这是 VT-x，与 VT-d 不同，不要一起关闭；位于 CPU Configuration 或 Advanced Chipset Control |
| Intel(R) SpeedStep(tm) | 保持 Enabled | 位于 CPU - Power Management Control 或 Advanced Chipset Control；不通过关闭动态调频来“修复”启动 |
| Speed Shift、C-States、Turbo、PL1/PL2、CPU 电压及内存参数 | 保持已有稳定值 | 没有实测依据，不在本轮调整；CPU 电源管理仍需进入 macOS 后验证 |
| Above 4GB MMIO BIOS assignment | 暂保持原值 | 本机菜单存在，但尚无证据要求更改；独显已关闭，不直接照搬通用 Above 4G 建议。不要顺带扩大 Aperture |
| Re-Size BAR（若界面出现） | 不为本方案主动启用 | 当前 `ResizeAppleGpuBars=-1`、`ResizeGpuBars=-1`，没有配置 BAR 调整；本次未确认固件存在可用的 ReBAR 开关 |
| TPM/PTT、SGX、网络唤醒、深度睡眠和 USB 唤醒 | 暂保持原值 | 没有本机证据要求更改，不作为通用关闭清单；睡眠问题应结合实机 ACPI、USB 端口和唤醒日志处理 |

VT-d 的例外条件来自上述 Dortania 指南；各 Quirk 的行为以 OpenCore 1.0.8 手册为准。本清单没有修改 EFI 中任何 Quirk。

## 菜单找不到或变灰时

- after_v2 恢复了原始 AMITSE 的 Advanced 入口，仅解除 Setup 中 90 处固定隐藏条件；硬件条件、选项依赖和灰显条件仍存在，并非所有菜单都一定可见。
- `Advanced → Show CPU PEG Port item = Enabled` 是显示入口开关；之后到 `Advanced Chipset Control` 查找真正的 `Nvidia VGA:`。独显已经关闭时无需重新操作。
- `Show Fast Boot item`、`Switch - Fast Boot`、`Switch - Intel VT-D` 等显示控制项不等于实际功能状态。应核对真正的 Fast Boot、VT-d。
- `OS Select` 提供的是 **Others / Windows 8**，不要寻找不存在的 Windows 10/11 选项。此固件中 Others 会使部分 UEFI/CSM 项灰显；优先保持原值。若需要开放这些项，可选择 Windows 8 后再核对 UEFI Boot=Enabled、Launch CSM=Disabled、Secure Boot=Disabled；名称不代表只能安装 Windows 8。
- CFG Lock 找不到或无法关闭时，先记录界面状态。当前 EFI 没有启用绕过，不把“菜单不可见”视为“已经解锁”；后续应验证 MSR 锁定状态，再决定是否启用 `AppleXcpmCfgLock`。本清单不提供未经实机验证的变量写入命令。

## 调整与回退

1. 拍照或记录原值，优先核对第一张表；已符合目标的项目不动。
2. 保存后重新进入 BIOS 确认设置，再用 UEFI 测试 U 盘启动。显示、DVMT 和电源管理的可选调整单独进行。
3. 若某项改变后异常，先恢复该项原值；不要一键加载默认值，以免重新启用独显、CFG Lock 或改变 SATA/启动模式。
4. 调整 BIOS 不需要重新刷写 after_v2，也不自动要求 Reset NVRAM。EFI 回退按[安装与回退说明](installation.md)恢复完整 BOOT/OC；Git 不会恢复 BIOS 设置。
5. 能进入 macOS 后，再验证核显加速/亮度、CPU 电源管理、电池和睡眠。设置清单与静态检查不能代替实机结果。

## 本机证据

- BIOS：`after_v2.bin`，SHA-256 `20b521dddc473096be1fe51bc5ae87e0c09940333888435637c590a6bbe57493`。
- 从该 BIOS 解包的 Setup PE32 与此前校验的 `Setup.unlocked.bin` 完全一致，SHA-256 `1265e8d4c23c4026cf0f6182d396d29cb85dd12b84adfdc6be21c2d364e622f2`。
- 已重新提取此模块的 IFR，仓库外位置：`D:/Project/W650Kx_B09HA01_9th/analysis/after_v2_acpi/Setup-after-v2.bin` 及同名前缀的 IFR 文本。
- 关键 FormId：Advanced 0x2712、CPU Configuration 0x2724、CPU Power 0x2727、CPU Lock 0x2732、Advanced Chipset Control 0x2832、Graphics 0x2738、USB 0x2825、Boot 0x2715、UEFI Setting 0x2834。
- IFR 中的 Default 只是固件默认值，不是当前已保存值；本次未解析 NVRAM 历史副本来推断当前状态。

# HASEE K670D Hackintosh

HASEE K670D / Clevo W650KK 系列的 OpenCore EFI，本分支仅用于 **macOS Ventura 13.7.8 / OpenCore 1.0.8 RELEASE**。macOS 15 和 26 分别由 `Sequoia` 和 `master` 独立维护。

## 硬件

| 项目 | 配置 |
| --- | --- |
| CPU / 核显 | Intel i5-9500 / UHD 630 |
| 独显 | BIOS 中关闭 |
| 无线 / 蓝牙 | Intel AC 3160 |
| 有线网卡 | Realtek RTL8111 |
| 内存 / 硬盘 | 16 GB DDR4 / WDC PC SN730 512 GB NVMe |

> **实机状态**　Ventura 尚未上机。建议使用 13.7.8（22H730）安装器，先从测试 U 盘引导，保留现有内置 EFI 和救急 U 盘。

## Ventura 配置

- **Wi-Fi** 使用上游 [ForbiddenItlwm 0.7.0-beta.4 Ventura](https://github.com/retropineaple/ForbiddenItlwm/releases/tag/v0.7.0-beta.4) 实验版，包含 AC 3160 所需的 [5 GHz 主信道与初始化修复](https://github.com/retropineaple/ForbiddenItlwm/pull/141)。通过系统 Wi-Fi 菜单连接。上游仅在 [13.7.8（22H730）](https://github.com/retropineaple/ForbiddenItlwm/blob/v0.7.0-beta.4/docs/VENTURA.md) 验证了其他机型的普通 Wi-Fi。本机使用旧版 iwm 路径，不支持 AirDrop，不启用即时热点。
- **声音** 使用系统 AppleHDA 与 AppleALC 1.9.8，保留 `layout-id=29`。已移除 Tahoe 专用的 SimpleHDA。
- **蓝牙** 沿用 [lshbluesky 维护的 2.5.3](https://github.com/lshbluesky/IntelBluetoothFirmware/releases/tag/v2.5.3) 和 BlueToolFixup 2.7.2。这套驱动曾在本机 Tahoe 上成功初始化控制器。按[仅使用 Wi-Fi 的安装说明](https://github.com/retropineaple/ForbiddenItlwm/blob/v0.7.0-beta.4/docs/INSTALL.md)保留 IntelBTPatcher，不加载 BTLEAdvFixup。配对、重启与睡眠恢复待测。
- **本机调校** 保留 MacBookPro16,1、UHD 630 注入与 EDID、11 个 USB 端口、CPU 电源管理、电池通知修复、亮度键与触控板开关。此前的[实机记录](docs/hardware-check.md)来自 Tahoe。

## 测试与回退

1. 备份数据和可启动的完整 EFI，核对 [BIOS 设置](docs/bios-settings.md)。将本分支的 `BOOT/`、`OC/` 整体复制到测试 U 盘的 `EFI/` 下，避免与旧目录合并。
2. 建议将 Ventura 安装到独立 APFS 宗卷或另一块盘。首次启动备好有线网络，按[安装与验证](docs/installation.md)测试硬件后再决定是否替换内置 EFI。
3. 若测试失败，拔掉测试 U 盘，用原 EFI 启动保留的 Tahoe 系统。若已替换内置 EFI，用救急 U 盘启动后恢复原备份或 `master` 对应的整套 `BOOT/`、`OC/`。恢复 EFI 不会还原系统和数据。

[组件与配置](docs/configuration.md) · [全部文档](docs/README.md) · [来源和 SHA-256](maintenance/kext-releases.json) · [静态校验](maintenance/validation.json)

原项目作者：[cc336625](https://github.com/cc336625)，感谢原始 EFI 与调校工作。

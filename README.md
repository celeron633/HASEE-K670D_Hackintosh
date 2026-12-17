# HASEE K670D Hackintosh

HASEE K670D / Clevo W650KK 系列的 OpenCore EFI，当前用于 **macOS Tahoe 26.7.3 / OpenCore 1.0.8 RELEASE**。

## 硬件

| 项目 | 配置 |
| --- | --- |
| CPU / 核显 | Intel i5-9500 / UHD 630 |
| 独显 | BIOS 中关闭 |
| 无线 / 蓝牙 | Intel AC 3160 |
| 有线网卡 | Realtek RTL8111 |
| 内存 / 硬盘 | 16 GB DDR4 / WDC PC SN730 512 GB NVMe |

## 当前状态

截至 2026-12-17：

- 已确认：系统启动、核显加速、声音、睡眠、USB 和满电插电识别。
- 亮度快捷键：BKEY revision 5 撤销 OEM2 固定方向映射，改为启用固件 ACPI 亮度模式；用户确认此前加亮度无效、减亮度偶发的问题已修复，见[修复记录](docs/fixes.md)。
- 蓝牙已恢复开启；配对、重启及睡眠后的连接仍待测试。
- Fn+F1 触控板开关：用户已确认正常，PrintScreen 也可切换；实现与回退见[修复记录](docs/fixes.md)。
- 已修复空闲时 `kernel_task` 约 102% 的电池 ACPI 通知循环；BFIX 已部署至 OPENCORE U 盘，用户确认修复有效，电源切换与睡眠唤醒仍待验证，见[调试与回退](docs/kernel-task-debug.md)。
- Wi-Fi 使用上游 [ForbiddenItlwm 0.7.0-beta.4 Tahoe](https://github.com/retropineaple/ForbiddenItlwm/releases/tag/v0.7.0-beta.4) 预发布包，已包含 [AC 3160 的 5 GHz 主信道与初始化修复](https://github.com/retropineaple/ForbiddenItlwm/pull/141)。用系统 Wi-Fi 菜单连接，无需 HeliPort。本机旧版 iwm 路径不支持 AirDrop。
- HDMI、各 USB 端口速率、录音、触控板手势及非满电充电等仍待验证。Intel 无线不保证 AirDrop 等功能。

本配置包含本机 ACPI、USB 映射和核显调校，未完成全部实机验证。新版 Wi-Fi 驱动仅完成仓库静态校验，待实测启动、2.4/5 GHz 和睡眠恢复。此前实机验证通过的是 `htchan2`，回退时使用提交 `1c014c2` 的完整驱动，见[验证与回退](docs/installation.md)。Intel 蓝牙使用支持 Tahoe 的维护分支，原因与版本见[配置说明](docs/configuration.md)。

## 使用

1. 按 [BIOS 清单](docs/bios-settings.md)核对设置，备份当前可启动的 EFI。
2. 将仓库中的 `BOOT/`、`OC/` 整体复制到目标分区的 `EFI/` 下，先用 U 盘测试。
3. 确认正常后再部署到系统盘；异常时恢复之前完整的 `BOOT/`、`OC/`，避免混用版本。

系统使用 APFS；2026-12-04 晚重新检查，OpenCore 已部署到内置盘独立 EFI 分区 `disk0s1` 的 `/Volumes/EFI/EFI`。本次替换前已备份，详细步骤见[安装与回退](docs/installation.md)。不要将仓库中的机器标识直接用于其他机器。

## 文档

- [修复记录](docs/fixes.md)：USB、亮度、声卡、蓝牙。
- [全部文档](docs/README.md)：电源诊断、BIOS、ACPI、组件版本和实机检查。
- [维护资料](maintenance/)：来源、版本、SHA-256 与 ACPI 源码。

原项目作者：[cc336625](https://github.com/cc336625)，感谢原始 EFI 与调校工作。

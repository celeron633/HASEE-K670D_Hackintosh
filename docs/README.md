# 项目文档

[返回项目首页](../README.md)

当前分支使用 Ventura 专用 EFI。下列实机、故障和编译记录均来自 Tahoe，Ventura 实测待完成。

| 文档 | 内容 |
| --- | --- |
| [修复记录](fixes.md) | USB、亮度快捷键、声卡、蓝牙的修复与回退 |
| [电源状态诊断](ac-power-diagnostic.md) | 插电识别问题、ACDIAG / ACPSR 诊断与修复 |
| [kernel_task 调试](kernel-task-debug.md) | 电池通知循环证据、BFIX 修复与回退 |
| [配置与组件说明](configuration.md) | 驱动版本、配置调整、ACPI 审核、历史与上游来源 |
| [ForbiddenItlwm 编译](forbiddenitlwm-build.md) | htchan2 的本机 WSL 工具链、固定源码、补丁、构建与验证 |
| [实机检查](hardware-check.md) | 2026-12-04 检查结果、限制和待验证项 |
| [安装、验证与回退](installation.md) | EFI 部署、检查方法和恢复步骤 |
| [BIOS 设置清单](bios-settings.md) | 本机菜单定位及设置核对 |
| [固件 ACPI 对照](firmware-acpi-review.md) | after_v2 固件分析与补丁依据 |

版本、来源、SHA-256 清单和 ACPI 源码仍放在 [`maintenance/`](../maintenance/)；EFI 部署内容位于 [`BOOT/`](../BOOT/) 与 [`OC/`](../OC/)。BIOS 镜像说明和第三方许可证保留在各自目录。

# 安装、验证与回退

[返回文档目录](README.md)

本文中的文件路径和命令以仓库根目录为基准。2026-12-04 检查时使用 OPENCORE U 盘引导，内置硬盘 EFI 分区为空；后续部署前应重新确认实际引导位置。

## 安装与回退

1. 按 [本机 BIOS 设置清单](bios-settings.md) 核对独显关闭、CFG Lock 关闭、固件 Secure Boot 关闭、UEFI/CSM 和 AHCI 等项目；文档包含 after_v2 菜单定位、当前 EFI 的依赖及回退步骤，不确定项保留现状。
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

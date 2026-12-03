# 本机 BIOS

`W650Kx_B09HA01_9th_AdvancedUnlocked_BIOSRegion.bin`：HASEE K670D / Clevo W650Kx 九代 CPU 修改固件的高级菜单解锁 V2，用户确认当前机器正在使用。

- 来源：原工作目录 `analysis/live_backup/fix_v2/fix6m.bin`。
- 已与本机刷写后回读的 `dump/after_v2.bin` 逐字节比对，完全一致；仓库使用上述描述性文件名。
- 大小：6,291,456 字节（6 MiB），仅 BIOS 区域，**不是完整 SPI 镜像**，不能当作 8 MiB 全芯片镜像直接写入。
- SHA-256：`20b521dddc473096be1fe51bc5ae87e0c09940333888435637c590a6bbe57493`。

V2 恢复了原始 AMITSE 的 Advanced 入口，保留 Setup 中 90 处固定隐藏条件的解除；不保证所有菜单均显示。此文件来自本机备份修改流程，不作为其他机器的通用升级包分发使用，也不能替代本机完整 SPI 恢复备份。

日常调整请参阅 [BIOS 设置清单](../maintenance/bios-settings.md)，ACPI 分析见 [固件对照报告](../maintenance/firmware-acpi-review.md)。这些文档中的 `after_v2` 指同一内容的回读文件。调整设置或更新 EFI 无需再次刷写此镜像。

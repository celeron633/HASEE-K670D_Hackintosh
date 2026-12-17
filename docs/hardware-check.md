# 实机检查记录

[返回文档目录](README.md)

以下为 Tahoe 26 修复前的只读检查快照。其中蓝牙初始化问题已在随后修复，见[蓝牙修复记录](fixes.md)；配对、冷启动和睡眠后的蓝牙连接仍待验证。

## 实机只读检查（2026-12-04）

本次通过 SSH 检查 macOS 26.7.3（25G342），运行中 OpenCore 报告 REL-108。未改动实机 EFI、NVRAM 或电源设置，未触发睡眠、重启或压力测试；未对磁盘中的整套 EFI 做文件哈希比对。

- 当时用户确认睡眠、核显、声音、亮度快捷键正常；远程确认关键 Kext 加载、Metal 3、内置输入/输出和 XCPM 工作。后续亮度按键持续使用复测失败，已由 BKEY revision 5 修正并获用户确认，详见修复记录。
- NVMe 为 WDC PC SN730 512 GB，SMART Verified、TRIM 开启，数据卷约剩余 455 GiB。满电插电时显示 AC Power、ExternalConnected=Yes、IsCharging=No；电池报告满充容量 4092 mAh、设计容量 4400 mAh、70 次循环，仅代表固件上报值。
- 所查系统和用户诊断目录内，近 7 天没有找到 panic 或 Sleep/Wake 故障报告；本次启动日志的定向查询未发现 ACPI AE_、I/O error 或 NVMe timeout。该范围不代表完整硬件健康认证。
- **待处理：蓝牙初始化失败。** 近 7 天系统目录中有 33 份 bluetoothd 故障报告；检查时 launchd 显示本次启动已运行 162 次、上次退出码为 1。USB 枚举和内部端口类型正确，三个相关 Kext 均已加载，根因仍需继续区分冷启动固件状态与系统兼容性。[上游排障说明](https://openintelwireless.github.io/IntelBluetoothFirmware/Troubleshooting.html)要求先核对冷启动、Kext 和 USB 枚举；本轮没有执行冷启动。
- **电源设置待按使用习惯调整：** 电池与插电下 sleep=0、displaysleep=0，自动睡眠和熄屏均关闭；hibernatemode=0、standby=0，当前属于内存睡眠，没有断电恢复保障。历史日志出现 GLAN/XDCI 网络相关唤醒，插电 womp=1；用户当前确认睡眠正常，暂不改这些设置。SSH 自身也会产生临时保持唤醒断言。
- 有线 en1 已连接 1000baseT，en0 未连接，本轮未验证 Wi-Fi 联网；HDMI、蓝牙配对、USB 3 各物理端口速率、录音、非满电充电及拔插电源仍待实测。

# kernel_task 高占用与电池通知循环

[返回文档目录](README.md)

2026-12-04 SSH 实测：空闲桌面下 `kernel_task` 持续约 102%，整机约 81% idle；CPU 60–63°C，pmset 无温控限制，内存无交换。3 秒 spindump 中，两个 ACPI 通知工作线程合计消耗约 2.86 秒 CPU 时间。没有把温度正常等同于排除全部传感器问题。

## 已确认的执行路径

- ACPI `MethodCount` 快速增加，SCI/GPE 计数在连续观察中均维持 583，排查方向由硬件中断转为软件通知。
- DTrace 对 `OSString::getCStringNoCopy` 返回值进行只读计数，2 秒内 `_BST`、`_PSR`、`_STA` 各出现 9,240 次。单独抓取 `_BST` 的调用栈确认来自 `AcpiEvNotifyDispatch → dispatchACPINotify → IOService::messageClients → 电池驱动 → evaluateObject`，不是普通用户进程轮询。
- 对 ACPI 设备通知消息参数计数，另一次 2 秒采样得到 9,339 次 `0x81`（电池信息变化）。该探针本身统计所有 ACPI 设备；与上述调用栈及固件通知位置共同判断为电池通知反馈。
- 最后用仓库中的 5 秒脚本同步采样，`_BST`、`_PSR`、`_STA` 和 `0x81` 均为 22,583 次，四者一一对应；脚本已在目标机运行通过并自动退出。
- after_v2 DSDT 中，`BAT0._BST → UPBS` 比较 `BFCC != EC.BFC0` 后执行 `Notify (BAT0, 0x81)`。`BFCC` 只在 `UPBI/IVBI` 更新，其中 `UPBI` 存入 `BFC0 & 0xFFFF`，而原比较使用完整 32 位字段。
- [SMCBatteryManager 1.3.8 的通知处理](https://github.com/acidanthera/VirtualSMC/blob/1.3.8/Sensors/SMCBatteryManager/BatteryManager.cpp)立即调用 `checkDevices`；[静态/动态状态更新](https://github.com/acidanthera/VirtualSMC/blob/1.3.8/Sensors/SMCBatteryManager/ACPIBattery.cpp)并非每次通知都重新读取 `_BIF`。本轮高频采样未见 `_BIF`，状态读取再次产生通知，形成闭环。

尚未直接读取运行时 BFCC/BFC0，因此不能确定最初的不一致是缓存过期还是字段高 16 位非零；也没有导出实机最终 ACPI 表。现有证据确认通知驱动的高频电池读取，部署后用户确认高占用已修复；未采集修复后的定量跟踪结果。

## 修复

`maintenance/acpi/SSDT-BFIX.dsl` 编译为 `OC/ACPI/SSDT-BFIX.aml`。`OC/config.plist` 启用 BFIX，并用 DSDT 方法头唯一匹配将原 `UPBS` 定义改为 `XPBS`；原调用点保留，进入新包装方法。

Darwin 下保留原电池状态、电流、电量、电压计算及无电池处理，仅将容量比较统一为低 16 位，且在发变化通知前调用原 `UPBI` 刷新缓存。新 UPBS 序列化，避免并发重复通知。其他系统调用原 XPBS。不写 EC/RAM 硬件字段，不固定电量，不屏蔽所有电池通知，不关闭温控。

2026-12-04 已部署至远程 U 盘 `/Volumes/OPENCORE/EFI/OC`，config 与 BFIX 的 SHA-256 均与仓库一致，远程 plist 语法和启用项引用检查通过。用户随后确认高占用已修复；拔插电源、非满电充电和睡眠唤醒仍待验证。部署前的 config 与完整 ACPI 目录备份位于系统盘 `/Users/dengxh/EFI-backups/OPENCORE-before-BFIX-20261204-143544`。没有更换 Kext 或机器标识。短时尝试的 ACPI 日志 sysctl 已恢复为原来的 0，未留下持续运行的跟踪器。

验证：iASL 20251212 编译 0 错误/警告/提示；OpenCore 1.0.8 ocvalidate 通过；34 个启用项引用及 10 张 AML 长度/校验和通过；重命名在 after_v2 DSDT 中唯一匹配，替换后成功反编译（原固件有 2 个外部方法未解析，不据此声称完整固件可重编译）。配置语义比较确认只增加 BFIX 加载项和配套重命名。来源、匹配字节和 SHA-256 见 `maintenance/battery-notify-fix.json`。

## 部署、复测与回退

1. 备份当前实际启动 EFI 的 `OC/config.plist`。将仓库的 `OC/config.plist` 和 `OC/ACPI/SSDT-BFIX.aml` 成对复制过去，保存工作后重启；不需要清 NVRAM。
2. 保持原来的插电/满电条件，待桌面稳定后用 `top -l 3 -s 3 -n 5 -o cpu` 复测；比较最后两次采样，避免第一帧 0% 的误导。检查 `pmset -g batt`，确认插电、电量和充电状态仍正确。
3. 可把 `maintenance/diagnostics/battery-notify.d` 复制到实机临时目录，执行 `sudo dtrace -qs /tmp/battery-notify.d`，5 秒自动退出。确认不再有每秒数千次 `_BST/_PSR/_STA` 和 0x81 通知；它统计方法名观察次数，并非直接 AML 方法入口计数。
4. 继续验证拔插电源、非满电充电、睡眠唤醒。若 CPU 高占用仍在，应重新采样调用栈，不能直接认定补丁生效或问题已经解决。
5. 回退时同时禁用 BFIX 的 ACPI/Add 项和 `BAT0.UPBS to XPBS` Patch，或恢复本次修改前的 config；重启后生效。不要只删除 AML 而保留启用的重命名。

运行日志、spindump 和固件分析产物留在实机 `/tmp` 或仓库外，不纳入版本控制。

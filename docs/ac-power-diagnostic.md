# 插电状态诊断（2026-12-04）

[返回文档目录](README.md)

**当前部署状态：用户要求直接从仓库 scp，已将 ACDIAG、ACPSR 两张表及配套配置同步到主 `OC/`，并确认插电识别恢复。下文独立测试包及待验证描述为排查过程的历史记录，后续不默认生成 dist 包。** 当前可直接复制 `OC/config.plist`、`OC/ACPI/SSDT-ACDIAG.aml`、`OC/ACPI/SSDT-ACPSR.aml`，重命名与 ACPSR 表必须配套。回退请恢复部署前的 config，再删除不再引用的新增 AML；不要只删除 AML 而保留启用项。

最终实测：用户部署并重启后，pmset 显示 AC Power、100% charged，ExternalConnected=Yes、FullyCharged=Yes、IsCharging=No、Amperage=0。已确认插电满电状态恢复正常；尚未验证拔电、重新插电、非满电充电和睡眠唤醒。结果支持绕过旧 CPU 调节调用的修复方向，但缺少完整错误路径，不能据此归因所有 AE_NOT_FOUND。ACDIAG 仍保留用于后续观察。

实机报告：ACPI0003 设备 AC 存在，`_STA=15`；电池 100%，报告电流为 0，`ExternalConnected=No`，`pmset` 显示 Battery Power。用户在重启测试步骤之后再次提供的读数仍相同，但未单独确认已完成重启。历史日志包含 AE_NOT_FOUND，缺少对象路径，不能据此确定出错方法。

## 固件线索

`after_v2` 的 `AC._PSR` 返回 ACFG，条件满足时先执行 ADJP。ACFG 在 EC 初始化、唤醒和 _Q16 中从 ADP 更新。ADJP 引用 `\_PR.CFGD`、`\_PR.CPU0._PSS`、`\_PR.CPU0._PPC`；这些是 DSDT 的外部依赖，是否在实际加载的表中存在需要实测。ADP 属于 SystemMemory RAM 区域，不能用通用 EC 字段拆分补丁处理。

SMCBatteryManager 1.3.8 定时调用适配器 _PSR；返回零或执行失败都会报告未连接。参考：[适配器状态读取](https://github.com/acidanthera/VirtualSMC/blob/1.3.8/Sensors/SMCBatteryManager/ACPIACAdapter.cpp)、[轮询逻辑](https://github.com/acidanthera/VirtualSMC/blob/1.3.8/Sensors/SMCBatteryManager/BatteryManager.cpp)。

## 独立诊断包

源码：`maintenance/acpi/SSDT-ACDIAG.dsl`；编译产物：`maintenance/diagnostics/SSDT-ACDIAG.aml`；哈希及校验记录：`maintenance/ac-power-diagnostic.json`。

诊断表仅向原生 AC 添加 _DSM，在 macOS 请求属性时读取一次快照并输出 `acdiag-*` 属性。不替换 _PSR，不调用 ADJP、_PSS 或 _PPC，不写 EC 或缓存，不更换驱动。检查过的固件模板未发现 AC._DSM；实机最终命名空间仍需验证。主 EFI 不启用此表。

本地测试包在被忽略的 `dist/ac-power-diagnostic.zip`，内含完整 EFI 和操作说明。相比当前仓库，仅增加 `OC/ACPI/SSDT-ACDIAG.aml` 以及 config 的对应 ACPI/Add 项。现有机器标识保持原值。

1. 备份当前可启动 EFI，保留原 config 和 ACPI 目录。远程操作前确认重启后的连接及启动失败恢复方式。
2. 从诊断包向实际启动 EFI 复制 `OC/ACPI/SSDT-ACDIAG.aml` 和 `OC/config.plist`。此 config 基于当前仓库，只适用于未另行修改配置的同一台机器。其余文件相同，无需重复替换。
3. 保持插电重启，连接后运行：

```sh
ioreg -p IOService -r -n AC -d 1 -l
pmset -g batt
```

4. 返回完整 AC 节点输出。诊断表是否成功发布属性尚未实机验证；没有 `acdiag-*` 时，不据此判断电源状态。
5. 诊断结束后恢复原 config，删除添加的 SSDT-ACDIAG.aml，再重启。不需要清 NVRAM。

## 解读限制

缓冲区按小端显示：`<0100000000000000>` 为 1，全部零为 0；默认 `<ffffffff>` 表示对象缺失或未读取，不能当作零。`acdiag-revision=<01>` 标记诊断方法已运行。

- `acdiag-acfg`：固件缓存；`acdiag-adp`：适配器位，仅在 ECOK 非零时读取。
- `acdiag-ecok`：EC 初始化标志；`acdiag-psf1`、`acdiag-hkdr`：_PSR 条件分支相关值。
- `acdiag-cfgd`：存在时读取 CPU 配置位；`acdiag-has-pss/ppc/ppfg`：相关对象是否存在，不执行对应方法。

这些是 _DSM 执行时的快照，ioreg 不会主动重跑方法；采样可能早于 EC 初始化完成。ACFG 与 ADP 不一致是缓存异常线索；相同也不能证明 _PSR 执行成功。CPU 对象缺失只有在相应分支实际执行时才可能解释 AE_NOT_FOUND。不能仅凭缺失对象直接判定根因。

验证：iASL 20251212 编译 0 错误、0 警告、0 提示；主配置及诊断配置通过 OpenCore 1.0.8 ocvalidate；诊断 EFI 的 31 个启用引用及 AML 长度/校验和通过；41 个 Kext 清单哈希及现存 OpenCore 清单文件哈希通过。静态校验不等于实机启动或诊断成功。

## 实机诊断结果与 ACPSR 测试

用户已成功加载 ACDIAG，属性发布得到验证。启动快照：ACFG=1、ECOK=0、HKDR=0、PSF1=0x04182025、CFGD=0x00BF5BFF；CPU0._PSS 和 _PPC 均不存在，TZ0.PPFG 存在。ADP 为未读取标记，不是适配器断开。ECOK 是早期快照，不能据此断言运行时 EC 初始化失败。与此同时 pmset 仍报告 Battery Power。

PSF1 & 0x30 = 0x20，CFGD & 1 = 1，满足进入旧 CPU 调节相关分支的部分条件；PPFG、B15C、GPSF、IGNR 等实际值未采集，因此这些证据支持 _PSR/ADJP 依赖失败的假设，但尚不证明该分支确实执行或历史 AE_NOT_FOUND 来自此处。

准备最小测试表 `maintenance/acpi/SSDT-ACPSR.dsl` 和 `maintenance/diagnostics/SSDT-ACPSR.aml`：仅在 Darwin 下让 _PSR 直接返回原固件 ACFG，跳过附带的 ADJP 调用。保留 ACFG 原有初始化、_Q16 和唤醒更新；没有写死供电状态，没有改为直接读 ADP。其他系统调用重命名后的原方法 XPSR。此测试不能解决可能存在的 ACFG 缓存刷新问题，也不恢复缺失 CPU 方法；若其他固件调用仍依赖它们，相关错误可能继续出现。

测试包：`dist/ac-power-test.zip`，仍保留 ACDIAG。相比主 EFI，只增加两张测试表、两个 ACPI/Add 项和一条 DSDT 方法定义重命名。相对于上一版诊断包，新增 ACPSR 表及其配置。主 EFI 未修改。

部署：备份当前实际启动 EFI 的 config；复制包内 `EFI/OC/config.plist`、`EFI/OC/ACPI/SSDT-ACDIAG.aml`、`EFI/OC/ACPI/SSDT-ACPSR.aml` 至对应位置，保持插电重启。重命名补丁与 ACPSR 表必须成对启用。运行 `pmset -g batt` 并读取 AppleSmartBattery 的 ExternalConnected、IsCharging、FullyCharged、Amperage。诊断结束后恢复之前的 config，删除本次新增且不再引用的 AML，重启即可回退。

验证：ACPSR 编译 0 错误/警告/提示；重命名模式 `1448055f50535200` 在 after_v2 DSDT 中唯一匹配，替换为 `1448055850535200`，限定 DSDT、Count=1；替换后的 DSDT 成功反编译并确认 AC.XPSR 定义。32 个启用引用及全部启用 AML 长度/校验和通过；诊断配置通过 ocvalidate 1.0.8。配置语义比较确认只增加所述 ACPI 项，身份和其他配置保持原样。SHA-256 见 `maintenance/ac-power-test.json`。实机供电、拔电和唤醒行为待验证，不将静态校验视为修复成功。

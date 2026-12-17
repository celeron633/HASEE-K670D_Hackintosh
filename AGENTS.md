# 项目约定

- 使用中文沟通，说明和提交信息保持简洁；提交遵循 Conventional Commits。
- 当前目标：HASEE K670D / W650KK 系列，i5-9500、UHD 630、Intel AC 3160，macOS Ventura 13.7.8（Sequoia 15 和 Tahoe 26 分别由 Sequoia 和 master 分支独立维护）；独显由 BIOS 关闭。
- `BOOT/`、`OC/` 是 EFI 部署内容；EFI 二进制、Kext 和所需资源必须纳入版本控制。
- 默认直接修改仓库中的配置、ACPI 和驱动文件，使用 Git 查看差异和回退，便于直接 scp 部署。除非用户明确要求，不生成 `dist/`、独立 EFI 副本或测试压缩包。
- 更新优先使用上游正式发布包；使用维护分支时在 README 中说明原因，并更新 `maintenance/` 中的来源、版本和 SHA-256。
- OpenCore 主程序、引导文件和配套驱动应使用相同版本。替换 Kext 时使用完整包，避免残留旧文件。
- 修改驱动时同步检查 `OC/config.plist` 的启用状态、路径和依赖顺序；替代驱动不要同时启用。
- 核显 framebuffer、EDID、USB 端口和 ACPI 属于本机调校，未经证据不要套用通用配置。修改 SMBIOS 时同步检查 USB 映射和 CPU 电源管理。
- 不在日志、提交信息或说明中输出机器序列号、MLB、UUID；未经明确要求不要重新生成机器标识。
- 修改后运行同版本 `ocvalidate`、检查启用项文件引用及 `git diff --check`。更新组件时核验清单哈希；仅文档改动无需重复驱动校验。
- README 应反映当前配置、已知限制和回退方法；静态校验通过不等于实机启动成功。
- 备份、下载包和测试压缩包放在仓库外或被忽略的目录中；不要提交运行日志或 NVRAM 转储。

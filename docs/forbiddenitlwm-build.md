# ForbiddenItlwm htchan2 本机编译

[返回文档目录](README.md) · [实机诊断与回退](installation.md)

> 这是 Tahoe 的历史构建记录。Sequoia 分支直接使用上游 beta.4 发布包。

Tahoe 的 htchan2 在 **Windows 本机的 WSL Debian x86_64** 中交叉编译，目标为 macOS Tahoe 的 x86_64 Kext。目标 Mac 只接收完整驱动，不需要访问 GitHub，也未安装 Xcode。用户已确认这次产物能从内置 EFI 启动并连接主力 5 GHz 网络；睡眠唤醒和长期稳定性未完整验证。

## 源码与工具版本

| 项目 | 本次使用版本 |
| --- | --- |
| ForbiddenItlwm 基础源码 | `83ced9a9c0b16468861e4f28232c8d36c6a9978c`，0.7.0-beta.2 |
| MacKernelSDK | `3f750085caa17ec3a7880f11c11bf4f48cd6a164` |
| 编译器 | Debian clang 19.1.7 |
| cctools-port | `ef969083aecf77dee1814d6961a06b88af23edef`，ld64 957.1 |
| libdispatch | `swift-6.0-RELEASE`，仅用于构建主机上的链接器 |

源码包和工具来源、SHA-256 见 [htchan1 调查记录](../maintenance/forbiddenitlwm-ht-channel-fix.json)中的来源字段；**该文件的 htchan1 二进制已弃用**。当前产物、补丁和构建辅助脚本哈希见 [htchan2 记录](../maintenance/forbiddenitlwm-htchan2.json)。

本地另有 `D:\Project\ForbiddenItlwm` 克隆，分支 `fix/ht-primary-channel` 基于较新的 `next-release`，包含两个源码修复和回归测试。它用于整理贡献，**并不等于当前 EFI 的构建基线**。复现已实测版本时，应使用上表固定提交和本仓库补丁，不能直接用该分支 HEAD 替换基础源码。

## 已有环境：重新编译

以下命令均在 **WSL Debian 的 Bash** 中运行，不要直接粘贴到 PowerShell。源码、下载和构建输出均放在 EFI 仓库之外；此过程不会自动修改或部署 `OC/`。

现有工具链安装于 `$HOME/.cache/forbidden-build-tools/install`。首次搭建时先完成下一节。

```bash
set -e
efi_repo=/mnt/d/Project/HASEE-K670D_Hackintosh
upstream_repo=/mnt/d/Project/ForbiddenItlwm
build_root="$HOME/.cache/forbidden-rebuild-$(date +%Y%m%d-%H%M%S)"
source_dir="$build_root/source"
tools_root="$HOME/.cache/forbidden-build-tools"
export PATH="/usr/lib/llvm-19/bin:$PATH"
mkdir -p "$build_root"

git -C "$upstream_repo" worktree add --detach "$source_dir" \
  83ced9a9c0b16468861e4f28232c8d36c6a9978c
git clone https://github.com/acidanthera/MacKernelSDK.git "$source_dir/MacKernelSDK"
git -C "$source_dir/MacKernelSDK" checkout --detach \
  3f750085caa17ec3a7880f11c11bf4f48cd6a164

git -C "$source_dir" apply \
  "$efi_repo/maintenance/patches/forbiddenitlwm-0.7.0-beta.2-ht-primary-channel.patch" \
  "$efi_repo/maintenance/patches/forbiddenitlwm-0.7.0-beta.2-ether-ifattach-void.patch"
git -C "$source_dir" diff --check

python3 "$efi_repo/maintenance/diagnostics/build-forbidden-linux.py" \
  "$source_dir" "$tools_root/install" "$build_root/output"
```

产物是 `$build_root/output/ForbiddenItlwm.kext`，内部构建标识为 `forbidden-0.7.0-beta.2-htchan2`，CFBundleVersion 保持 `0.7.0`。辅助脚本调用固定源码中的 `tools/build.py`，以 6 个并行任务全量编译，并检查本 Kext 自身类的方法是否存在未定义引用。

源码下载也可以先在 Windows 完成后复制到 WSL。上面的下载发生在本机 WSL，不在目标 Mac。

## 首次搭建本机工具链

这部分只需运行一次。以下命令使用独立的 `cctools-src`、`dispatch-src` 目录；若已存在，应检查其版本后复用，不要覆盖已有工作。

```bash
sudo apt-get install -y git python3 clang-19 libclang-rt-19-dev \
  make cmake autoconf automake libtool pkg-config uuid-dev libssl-dev \
  libblocksruntime-dev
export PATH="/usr/lib/llvm-19/bin:$PATH"
clang --version
tools_root="$HOME/.cache/forbidden-build-tools"
mkdir -p "$tools_root"

git clone --branch swift-6.0-RELEASE --depth 1 \
  https://github.com/swiftlang/swift-corelibs-libdispatch.git \
  "$tools_root/dispatch-src"
cmake -S "$tools_root/dispatch-src" -B "$tools_root/dispatch-build" \
  -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ \
  -DBUILD_TESTING=OFF -DENABLE_SWIFT=OFF \
  -DCMAKE_C_FLAGS=-Wno-error=cast-function-type-mismatch \
  -DCMAKE_CXX_FLAGS=-Wno-error=cast-function-type-mismatch \
  -DCMAKE_INSTALL_PREFIX="$tools_root/dispatch-install"
cmake --build "$tools_root/dispatch-build" -j6
cmake --install "$tools_root/dispatch-build"

git clone https://github.com/tpoechtrager/cctools-port.git "$tools_root/cctools-src"
git -C "$tools_root/cctools-src" checkout --detach \
  ef969083aecf77dee1814d6961a06b88af23edef
cd "$tools_root/cctools-src/cctools"
./configure --prefix="$tools_root/install" --target=x86_64-apple-darwin \
  --with-libdispatch="$tools_root/dispatch-install"
make -j6
make install
```

libdispatch 的警告选项只用于适配主机 clang 19；它不会被链接进 Kext。链接器必须使用 cctools-port 的 `x86_64-apple-darwin-ld`：本机 LLD 的 Darwin 后端未实现 `-kext`，不能用它代替。

## 构建辅助脚本做了什么

除了沿用上游源码清单、优化级别和 Tahoe 私有头文件选择，脚本处理了这些交叉编译差异：

- 用 `clang --target=x86_64-apple-macos10.15` 代替 `xcrun clang`。这里的 10.15 是编译部署目标，不代表驱动能用于 Catalina；实际使用范围仍是 Tahoe，EFI 限制为 Darwin 25.x。
- 使用 `-fno-sized-deallocation`、`-fno-use-cxa-atexit` 和 `-mllvm -disable-atexit-based-global-dtor-lowering`，保留 Kext 所需的 C++ ABI 与析构表，避免引入用户态的 `__cxa_atexit`。
- 将继承代码的 `-w` 改为可单独启用诊断的警告抑制，并对**每个编译单元**加 `-Werror=return-type`。
- 用 ld64 的 `-kext -no_fixup_chains` 链接，补充 MacKernelSDK 的 `Library/universal` 搜索路径。此环境没有 Apple CLT 的 `libcc_kext`，因此脚本省略该库；必须检查最终产物是否增加未解析符号，不能将此做法无条件套用到其他源码。
- 构建前确认 `ether_ifattach()` 已改为 `void`，并设置 htchan2 标识。脚本仅适用于这里固定的基础版本，不是通用版本升级工具。

htchan1 的启动失败源于 `ether_ifattach()` 声明返回 `int` 却没有 return。本机 LLVM 19 在初始化函数中生成了 `ud2`，与实机 panic 地址完全吻合。htchan2 修正返回类型，并保留另一项 HT 主信道补丁；不能只改编译选项来掩盖该源码错误。

## 验证与实测范围

在上一节编译命令所用的 Bash 会话中，可先运行源码分支回归：

```bash
git -C "$source_dir" show HEAD:itl80211/openbsd/net80211/ieee80211_input.c \
  > "$build_root/ieee80211_input-before.c"
python3 "$efi_repo/maintenance/diagnostics/test-ht-primary-channel.py" \
  "$build_root/ieee80211_input-before.c" \
  "$source_dir/itl80211/openbsd/net80211/ieee80211_input.c"
```

该测试提取修改前后真实的 HT 解析分支与信道检查，覆盖错误信道、正常信道和短 IE。贡献分支另外提供 `tests/ht_primary_channel.py`，可在 `D:\Project\ForbiddenItlwm` 的 WSL 路径下运行，带 ASan/UBSan；它已加入该分支的 `tools/test_awdl.py`。

随后检查二进制。`reference` 指向本机已核验的上游原版包，不要拿新构建与自身比较：

```bash
binary="$build_root/output/ForbiddenItlwm.kext/Contents/MacOS/ForbiddenItlwm"
reference=/mnt/d/Project/.local/forbiddenitlwm/ForbiddenItlwm-0.7.0-beta.2-Tahoe/ForbiddenItlwm.kext/Contents/MacOS/ForbiddenItlwm
nm="$tools_root/install/bin/x86_64-apple-darwin-nm"
otool="$tools_root/install/bin/x86_64-apple-darwin-otool"
"$otool" -hv "$binary"
"$nm" -u "$reference" | LC_ALL=C sort -u > "$build_root/imports-reference.txt"
"$nm" -u "$binary" | LC_ALL=C sort -u > "$build_root/imports-built.txt"
diff -u "$build_root/imports-reference.txt" "$build_root/imports-built.txt"
"$otool" -l "$binary" | sed -n \
  '/sectname __mod_init_func/,+6p; /sectname __mod_term_func/,+6p'
sha256sum "$build_root/output/ForbiddenItlwm.kext/Contents/Info.plist" "$binary"
```

本次已实测产物为 x86_64 `MH_KEXT_BUNDLE`，与原版的 1127 个外部符号完全一致，初始化和析构表均为 72 字节；还反汇编检查了 `configureInterface()`，确认原崩溃点不再有 `ud2` 且存在正常返回路径。以上是特定版本的核对结果，不是通用通过条件；重新构建也不保证逐字节哈希一致。

实际部署时替换完整 `.kext`，保留旧包及配置备份，更新 `maintenance/` 的来源和产物哈希，运行同版本 ocvalidate、启用项引用、依赖顺序和 `git diff --check`。本次未重新完成 Sequoia、Sonoma 构建或完整上游测试套件；Tahoe 的启动与 5 GHz 结果来自用户实机确认。静态通过不能代替启动验证，其他新构建应先用测试介质验证并保留恢复路径。

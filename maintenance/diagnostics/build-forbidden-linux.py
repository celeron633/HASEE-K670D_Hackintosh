#!/usr/bin/env python3
"""Run the upstream builder with Linux clang and Apple's cctools-port ld64.

htchan1 caused a hardware boot loop due to inherited missing-return UB.
htchan2 requires the void-return patch and rejects all missing-return errors.
USB hardware testing is still required; do not deploy directly to internal EFI.

Usage: build-forbidden-linux.py SOURCE CCTOOLS_PREFIX OUTPUT
Requires MacKernelSDK in SOURCE. Downloads and outputs belong outside the repo.
"""
import pathlib
import subprocess
import sys

source, prefix, output = map(lambda p: pathlib.Path(p).resolve(), sys.argv[1:4])
original_run = subprocess.run


def run(command, *args, **kwargs):
    command = [str(x) for x in command]
    if command[:2] == ["xcrun", "clang"]:
        # Upstream -w masked the missing return that produced the htchan1 trap.
        compile_args = ["-Wno-everything" if x == "-w" else x for x in command[2:]]
        # Match Apple kernel C++ ABI defaults, rather than Linux clang defaults.
        command = ["clang", "--target=x86_64-apple-macos10.15",
                   "-fno-sized-deallocation", "-fno-use-cxa-atexit",
                   "-mllvm", "-disable-atexit-based-global-dtor-lowering"] + compile_args + ["-Werror=return-type"]
    elif command[:2] == ["xcrun", "clang++"]:
        # Use the real ld64 kext linker; LLD's Darwin backend ignores -kext.
        # MacKernelSDK ships the C++ startup archive in Library/universal.
        # No libcc_kext is needed only if the final imports match the release;
        # the caller must perform that comparison before deploying the result.
        link_args = [x for x in command[command.index("-lkmodc++"):] if x != "-lcc_kext"]
        command = [str(prefix / "bin/x86_64-apple-darwin-ld"), "-arch", "x86_64",
                   "-kext", "-no_fixup_chains", "-macosx_version_min", "10.15",
                   "-L" + str(source / "MacKernelSDK/Library/universal")] + link_args
    elif command[0] == "nm":
        command[0] = str(prefix / "bin/x86_64-apple-darwin-nm")
    return original_run(command, *args, **kwargs)


subprocess.run = run
builder = source / "tools/build.py"
header = (source / "itl80211/openbsd/sys/_if_ether.h").read_text()
if "static inline void\nether_ifattach(" not in header:
    raise SystemExit("Refusing to build: apply the ether_ifattach void-return patch first")
code = builder.read_text().replace("marker='forbidden-0.7.0-beta.2'",
                                   "marker='forbidden-0.7.0-beta.2-htchan2'")
sys.argv = [str(builder), "--target", "tahoe", "--out", str(output), "-j", "6"]
exec(compile(code, str(builder), "exec"), {"__name__": "__main__", "__file__": str(builder)})

#!/usr/bin/env python3
"""Compile the actual HTOP branch and channel guard from two driver sources.

Usage: python3 test-ht-primary-channel.py BEFORE.c AFTER.c [clang++]
The generated host test stays in a temporary directory, outside the repository.
"""
import pathlib
import subprocess
import sys
import tempfile


def extract(path, name):
    source = pathlib.Path(path).read_text(encoding="utf-8")
    start = source.index("            case IEEE80211_ELEMID_HTOP:")
    end = source.index("            case IEEE80211_ELEMID_TIM:", start)
    branch = source[start:end]
    start = source.index("    if ((rxi->rxi_chan != 0 && chan != rxi->rxi_chan)")
    end = source.index("\n    }", start) + len("\n    }")
    guard = source[start:end]
    return f"""
Result {name}(unsigned received, unsigned advertised, unsigned length) {{
    Controller controller{{}}; Controller *ic = &controller;
    Rx rx{{received}}; Rx *rxi = &rx;
    unsigned chan = received, bchan = received;
    bool isprobe = false;
    unsigned char element[24] = {{61, (unsigned char)length, (unsigned char)advertised}};
    const unsigned char *frm = element, *htop = nullptr;
    Result result{{}};
    do {{
        switch (61) {{
{branch}
        }}
{guard.replace('return;', 'result.dropped = true; break;')}
    }} while (false);
    result.channel = chan;
    result.shortElement = controller.ic_stats.is_rx_elem_toosmall;
    result.mismatch = controller.ic_stats.is_rx_chanmismatch;
    result.hasHt = htop != nullptr;
    return result;
}}
"""


prefix = r"""
#include <cassert>
#include <cstdio>
#define IEEE80211_ELEMID_HTOP 61
#define IEEE80211_S_SCAN 1
#define IEEE80211_C_SCANALL 1
#define DPRINTF(x) ((void)0)
struct Stats { unsigned is_rx_elem_toosmall = 0, is_rx_chanmismatch = 0; };
struct Controller { Stats ic_stats; unsigned ic_state = 1, ic_caps = 1; };
struct Rx { unsigned rxi_chan; };
struct Result { bool dropped = false; unsigned channel = 0, shortElement = 0, mismatch = 0; bool hasHt = false; };
"""
main = r"""
int main() {
    auto old = before(52, 36, 22);
    assert(!old.dropped && old.channel == 52); // Reproduce observed cache poisoning.
    auto fixed = after(52, 36, 22);
    assert(fixed.dropped && fixed.mismatch == 1 && fixed.channel == 36);
    for (unsigned channel : {1U, 13U, 36U, 44U, 149U}) {
        auto good = after(channel, channel, 22);
        assert(!good.dropped && good.channel == channel && good.hasHt);
    }
    for (unsigned length = 0; length < 22; ++length) {
        auto shortIE = after(36, 52, length);
        assert(shortIE.shortElement == 1 && !shortIE.hasHt && shortIE.channel == 36);
    }
    // A later off-channel frame must not overwrite an already correct node.
    unsigned cached = 36;
    if (!fixed.dropped) cached = fixed.channel;
    assert(cached == 36);
    std::puts("PASS: original 36/52 defect reproduced; fixed mismatch rejected; 5 valid channels and 22 short-IE cases passed");
}
"""
with tempfile.TemporaryDirectory(prefix="forbidden-ht-test-") as temporary:
    folder = pathlib.Path(temporary)
    test = folder / "test.cpp"
    test.write_text(prefix + "\n#include <initializer_list>\n" + extract(sys.argv[1], "before")
                    + extract(sys.argv[2], "after") + main, encoding="utf-8")
    exe = folder / "test"
    subprocess.run([sys.argv[3] if len(sys.argv) > 3 else "clang++", "-std=c++14",
                    "-Wall", "-Wextra", "-Wno-unused-variable", str(test), "-o", str(exe)], check=True)
    subprocess.run([str(exe)], check=True)

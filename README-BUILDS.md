# UACME-bin

Binary builds of UACMe starting from upstream release **v3.7.1**.

## Included builds

| File | Platform |
|---|---|
| `akagix86.exe` | Windows 7/10 x86 (32-bit) |
| `akagix64.exe` | Windows 7/10 x64 (64-bit) |
| `akagiarm32.exe` | Windows 7/10 ARM32 |
| `akagiarm64.exe` | Windows 7/10 ARM64 |

These are cross-compiled on Debian with mingw-w64 (x86/x64) and LLVM-MinGW
(ARM32/ARM64). Upstream UACMe is MSVC-only, so the `build/` directory contains
a small compatibility layer used only for these builds.

## Automatic method scan

Run any of the binaries with `all`, `-a`, `--all` or `/all` as the first
argument, for example:

```
akagix64.exe all
```

The binary iterates over every method in the dispatch table, skips those that
do not match the running system, and writes `uacme-results.txt` next to the
executable. The report lists every method that succeeded (plus the status of
every failed method and a final summary).

Normal single-method usage is unchanged:

```
akagix64.exe 23 C:\Windows\System32\cmd.exe
```

## Build notes

* MSVC `__try/__except` blocks are compiled as no-op shims in these builds
  (GCC/mingw has no C SEH), so exception handling paths are not emulated.
* `msdelta.dll` is resolved at runtime to decompress embedded payloads.
* Task Scheduler GUIDs are provided locally because `taskschd.lib` is not
  available in the cross toolchains.

Build scripts live in `build/`. Use at your own risk, for research only.

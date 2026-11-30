#!/bin/bash
# Build UACMe (hfiref0x/uacme master) with a mingw-w64 cross compiler.
# Usage: build.sh <x86|x64|arm32|arm64> <compiler-prefix> [extra-cflags]
set -u

ARCH="$1"
PREFIX="$2"
EXTRA="${3:-}"
ROOT=/root/.rsh/tmp/rsh-t1/uacme
HERE="$ROOT/buildtools"
BUILD="$ROOT/out-$ARCH"
case "$PREFIX" in
    /*) CC="${PREFIX}clang"; triplet=$(basename "${PREFIX%-}"); SYSROOT="/opt/llvm-mingw/$triplet" ;;
    *)  CC="${PREFIX}gcc"; SYSROOT="/usr/${PREFIX%-}" ;;
esac
RC="${PREFIX}windres"

cd "$ROOT" || exit 1
mkdir -p "$HERE" "$BUILD" incfix

# ---- one-time in-tree compatibility patches (temp copy only) ----
if [ ! -f .mingw-patched ]; then
    for h in bin32res bin64res resource Resource; do
        f="Source/Akagi/$h.h"
        [ -f "$f" ] || continue
        if iconv -f UTF-16 -t UTF-8 "$f" -o "$f.tmp" 2>/dev/null; then mv "$f.tmp" "$f"; else rm -f "$f.tmp"; fi
    done
    # size_t is provided by stddef.h via compat.h
    sed -i 's/^typedef unsigned __int64    size_t;/\/* size_t from stddef.h *\//' Source/Shared/rtltypes.h
    sed -i 's/^typedef __w64 unsigned int   size_t;/\/* size_t from stddef.h *\//' Source/Shared/rtltypes.h
    # winternl.h already declares these; avoid conflicting definitions
    # MSVC pragma libs are not available in mingw sysroots; link explicitly
    find Source -type f \( -name '*.c' -o -name '*.h' \) -exec sed -i '/#pragma comment(lib,/d' {} +
    # Normalize Windows-style quoted includes for clang/GCC on Linux
    find Source -type f \( -name '*.c' -o -name '*.h' \) -exec sed -i \
        -e '/#include "/s/\\/\//g' \
        -e 's/"shared\//"Shared\//g' {} +
    python3 - <<'PY'
import re
p = 'Source/Shared/ntos/ntos.h'
s = open(p, encoding='utf-8', errors='surrogateescape').read()
start = s.index('typedef struct _RTL_VERIFIER_THUNK_DESCRIPTOR {')
endm = '} RTL_VERIFIER_PROVIDER_DESCRIPTOR, *PRTL_VERIFIER_PROVIDER_DESCRIPTOR;'
end = s.index(endm, start) + len(endm)
s = s[:start] + '#ifndef UACME_SKIP_NT_CONFLICTS\n' + s[start:end] + '\n#endif\n' + s[end:]
pat = re.compile(r'NTSYSAPI\s*\nNTSTATUS\s*\nNTAPI\s*\nRtlSetHeapInformation\(.*?ReturnLength\);', re.S)
s, n = pat.subn(lambda m: '#ifndef UACME_SKIP_NT_CONFLICTS\n' + m.group(0) + '\n#endif', s)
assert n == 1, n
for startm, endm, guard in [
    ('typedef struct _UNICODE_STRING {\n', 'typedef const UNICODE_STRING *PCUNICODE_STRING;', '__UNICODE_STRING_DEFINED'),
    ('typedef struct _STRING {\n', '} STRING;', '__STRING_DEFINED'),
]:
    a = s.index(startm)
    b = s.index(endm, a) + len(endm)
    s = s[:a] + '#ifndef ' + guard + '\n' + s[a:b] + '\n#endif\n' + s[b:]
s = s.replace('typedef PVOID PMEM_EXTENDED_PARAMETER;',
              '#ifndef UACME_SKIP_NT_CONFLICTS\ntypedef PVOID PMEM_EXTENDED_PARAMETER;\n#endif')
open(p, 'w', encoding='utf-8', errors='surrogateescape').write(s)
PY
    # MSVC-generated RPC stubs declare extern then define static; make definitions external,
    # except the shared _RpcTransferSyntax which must stay file-local
    find Source/Akagi/appinfo Source/Akagi/pcasvc -type f -name '*.c' -exec sed -i 's/^static const /const /' {} +
    find Source/Akagi/appinfo Source/Akagi/pcasvc -type f -name '*.c' -exec sed -i 's/^const RPC_SYNTAX_IDENTIFIER  _RpcTransferSyntax/static const RPC_SYNTAX_IDENTIFIER  _RpcTransferSyntax/' {} +
    # Inline declarations/definitions in sup.h/sup.c; drop always_inline
    sed -i 's/^PVOID FORCEINLINE supHeapAlloc(/PVOID supHeapAlloc(/' Source/Akagi/sup.h Source/Akagi/sup.c
    sed -i 's/^BOOL FORCEINLINE supHeapFree(/BOOL supHeapFree(/' Source/Akagi/sup.h Source/Akagi/sup.c
    # Convert UTF-16 resource scripts to UTF-8 and normalize Windows paths
    python3 - <<'PY'
import re
for name in ('Resource.rc', 'bin32res.rc', 'bin64res.rc'):
    p = 'Source/Akagi/' + name
    raw = open(p, 'rb').read()
    if raw.startswith(b'//') or raw.startswith(b'#include'):
        t = raw.decode('utf-8', errors='replace')
        t = re.sub(r'bin\\+', 'Source/Akagi/bin/', t)
        t = t.replace('bin/fubuki', 'bin/Fubuki')
        t = t.replace('bin/akatsuki', 'bin/Akatsuki')
        t = t.replace('bin/kamikaze', 'bin/Kamikaze')
        open(p, 'w', encoding='utf-8').write(t)
        continue
    for enc in ('utf-16', 'utf-16-le', 'utf-16-be'):
        try:
            t = raw.decode(enc)
        except UnicodeDecodeError:
            continue
        if t.startswith('//') or '#include' in t[:120]:
            t = re.sub(r'bin\\+', 'Source/Akagi/bin/', t)
            t = t.replace('bin/fubuki', 'bin/Fubuki')
            t = t.replace('bin/akatsuki', 'bin/Akatsuki')
            t = t.replace('bin/kamikaze', 'bin/Kamikaze')
            open(p, 'w', encoding='utf-8').write(t)
            break
PY
    touch .mingw-patched
fi

# ---- include path shims: Windows-style backslash includes ----
while IFS= read -r inc; do
    [ -n "$inc" ] || continue
    rel=${inc//\\//}
    case "$rel" in
        shared/*) target="$ROOT/Source/Shared/${rel#shared/}" ;;
        ntos/*)   target="$ROOT/Source/Shared/ntos/${rel#ntos/}" ;;
        methods/*) target="$ROOT/Source/Akagi/methods/${rel#methods/}" ;;
        tests/*)  target="$ROOT/Source/Akagi/tests/${rel#tests/}" ;;
        *) continue ;;
    esac
    [ -e "$target" ] && ln -sf "$target" "incfix/$inc"
done <<'EOF'
shared\libinc.h
shared\shared.h
shared\cmdline.h
shared\consts.h
shared\_filename.h
shared\ldr.h
shared\minirtl.h
shared\ucmbase.h
shared\windefend.h
shared\wintrustex.h
shared\hde\hde64.h
shared\ntos\ntos.h
shared\ntos\ntbuilds.h
shared\ntos\ntsxs.h
ntos\ntos.h
ntos\ntbuilds.h
methods\methods.h
tests\test.h
EOF

# ---- case-mismatched system headers ----
while IFS= read -r inc; do
    [ -n "$inc" ] || continue
    base=${inc##*/}
    cand=$(find "$SYSROOT/include" -maxdepth 1 -iname "$base" -print -quit 2>/dev/null)
    [ -n "$cand" ] && ln -sf "$cand" "incfix/$inc"
done <<'EOF'
Windows.h
CommCtrl.h
AccCtrl.h
Bcrypt.h
DbgHelp.h
Rpc.h
Security.h
Shlwapi.h
EOF
ln -sf "$SYSROOT/include/windows.h" incfix/Windows.h 2>/dev/null
cp -f "$HERE/compat.h" incfix/compat.h
cp -f "$HERE/msdelta.h" incfix/msdelta.h

CFLAGS="-O2 -w -DUNICODE -D_UNICODE -DNDEBUG -D_WINDOWS -D__RPC_WIN32__ -DTARGET_IS_NT50_OR_LATER"
case "$PREFIX" in
    /*) CFLAGS="$CFLAGS -fms-extensions -Wno-unknown-warning-option" ;;
esac
case "$ARCH" in
    x64)   CFLAGS="$CFLAGS -D_WIN64 -D__RPC_WIN64__" ;;
    arm64) CFLAGS="$CFLAGS -D_WIN64 -D__RPC_WIN64__ -D_ARM64_ -D_M_AMD64 -DASSOCSTR_PROGID=2" ;;
    x86)   CFLAGS="$CFLAGS -D_WIN32" ;;
    arm32) CFLAGS="$CFLAGS -D_WIN32 -D_ARM32_ -D_M_IX86 -U_ARM_ -DASSOCSTR_PROGID=2" ;;
esac
CFLAGS="$CFLAGS -Wno-error=incompatible-pointer-types -Wno-incompatible-pointer-types -include compat.h -I incfix -I Source/Akagi -I Source/Akagi/methods -I Source/Shared -I Source/Shared/hde -I Source $EXTRA"

# ---- select architecture-specific sources ----
SRCS=()
while IFS= read -r p; do
    case "$ARCH" in
        x64|arm64) case "$p" in *x86-32*) continue ;; esac ;;
        x86|arm32) case "$p" in *x64*) continue ;; esac ;;
    esac
    case "$p" in
        ../*) SRCS+=("Source/${p#../}") ;;
        *)    SRCS+=("Source/Akagi/$p") ;;
    esac
    case "${SRCS[-1]}" in
        Source/shared/*) SRCS[-1]="Source/Shared/${SRCS[-1]#Source/shared/}" ;;
    esac
done < <(grep -o 'ClCompile Include="[^"]*"' Source/Akagi/uacme.vcxproj | sed -E 's/.*"(.*)"/\1/' | tr '\\' '/')

OBJS=()
FAILED=0
for src in "${SRCS[@]}"; do
    if [ ! -f "$src" ]; then
        d=$(dirname "$src"); b=$(basename "$src")
        actual=$(find "$d" -maxdepth 1 -iname "$b" -print -quit 2>/dev/null)
        [ -n "$actual" ] && src="$actual"
    fi
    [ -f "$src" ] || { echo "MISSING $src"; FAILED=$((FAILED+1)); continue; }
    obj="$BUILD/$(echo "$src" | tr '/' '_').o"
    if $CC $CFLAGS -c "$src" -o "$obj" 2>"$BUILD/$(basename "$src").err"; then
        OBJS+=("$obj")
    else
        echo "FAIL $src"
        head -12 "$BUILD/$(basename "$src").err"
        FAILED=$((FAILED+1))
    fi
done

$CC $CFLAGS -c "$HERE/stubs.c" -o "$BUILD/stubs.o" 2>>"$BUILD/stubs.err" || { echo "FAIL stubs.c"; cat "$BUILD/stubs.err"; FAILED=$((FAILED+1)); }
OBJS+=("$BUILD/stubs.o")

# ---- resources ----
RESOBJ=""
for rc in Resource.rc; do
    [ -f "Source/Akagi/$rc" ] || continue
    case "$ARCH" in
        x64|arm64) def="-DuseRc64" ;;
        *) def="-DuseRc32" ;;
    esac
    ro="$BUILD/${rc%.rc}.res"
    if $RC -O coff $def -I incfix -I Source/Akagi "Source/Akagi/$rc" "$ro" 2>"$BUILD/$rc.err"; then
        RESOBJ="$RESOBJ $ro"
    else
        echo "WARN resource $rc failed:"; head -8 "$BUILD/$rc.err"
    fi
done

if [ "$FAILED" -gt 0 ]; then
    echo "RESULT: $FAILED source(s) failed for $ARCH"
    exit 1
fi

OUT="$BUILD/akagi${ARCH}.exe"
LIBS="-lrpcrt4 -lsecur32 -lshlwapi -ltaskschd -lole32 -loleaut32 -luuid -ladvapi32 -lshell32 -lcomctl32 -lcabinet -luser32 -lkernel32 -lntdll -lbcrypt"
case "$ARCH" in
    arm*) LIBS=${LIBS/-ltaskschd /} ;;
esac
$CC -static -Wl,--subsystem,windows -o "$OUT" "${OBJS[@]}" $RESOBJ $LIBS 2>"$BUILD/link.err" || {
    echo "LINK FAILED"; head -40 "$BUILD/link.err"; exit 1;
}
echo "OK: $OUT"
file "$OUT"
ls -lh "$OUT"

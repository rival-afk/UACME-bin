#pragma once

/* Minimal MSVC-ism compatibility layer for building UACMe with mingw-w64. */
#include <windows.h>
#include <intrin.h>
#include <stddef.h>

/* MIDL-generated x86 RPC stubs are guarded by !_ARM_; force them visible. */
#undef _ARM_

/* clang/mingw SEH intrinsics are unusable with the no-op SEH shims below. */
#undef GetExceptionCode
#undef GetExceptionInformation
#define GetExceptionCode() ((DWORD)0)
#define GetExceptionInformation() ((void *)0)

#undef _rotr64
#undef _rotl64
#define _rotr64(x, n) (((x) >> (n)) | ((x) << (64 - (n))))
#define _rotl64(x, n) (((x) << (n)) | ((x) >> (64 - (n))))
static __inline unsigned long long __rdtsc(void) { return 0; }

#ifndef __w64
#define __w64
#endif
#ifndef __forceinline
#define __forceinline static __inline__ __attribute__((always_inline))
#endif
#ifndef CFORCEINLINE
#define CFORCEINLINE static __inline__ __attribute__((always_inline))
#endif
#ifndef __analysis_noreturn
#define __analysis_noreturn
#endif
#ifndef __declspec
#define __declspec(x)
#endif
#ifndef __assume
#define __assume(x) ((void)0)
#endif

#ifndef _Pre_maybenull_
#define _Pre_maybenull_
#endif
#ifndef _Pre_null_
#define _Pre_null_
#endif
#ifndef _Pre_notnull_
#define _Pre_notnull_
#endif
#ifndef _Pre_opt_
#define _Pre_opt_
#endif
#ifndef _Post_invalid_
#define _Post_invalid_
#endif
#ifndef _Post_ptr_invalid_
#define _Post_ptr_invalid_
#endif
#ifndef _Frees_ptr_opt_
#define _Frees_ptr_opt_
#endif
#ifndef _Frees_ptr_
#define _Frees_ptr_
#endif
#ifndef _Must_inspect_result_
#define _Must_inspect_result_
#endif
#ifndef _Check_return_
#define _Check_return_
#endif
#ifndef _Ret_maybenull_
#define _Ret_maybenull_
#endif
#ifndef _Ret_notnull_
#define _Ret_notnull_
#endif
#ifndef _In_reads_
#define _In_reads_(x)
#endif
#ifndef _Out_writes_
#define _Out_writes_(x)
#endif
#ifndef _Inout_updates_
#define _Inout_updates_(x)
#endif

#ifndef STATUS_NEEDS_REMEDIATION
#define STATUS_NEEDS_REMEDIATION ((NTSTATUS)0xC000042BL)
#endif

/* mingw-w64 SDK headers and UACMe's bundled ntos.h define the same NT types
   differently; prefer compatible definitions here. */
#define UACME_SKIP_NT_CONFLICTS 1

#ifndef __UNICODE_STRING_DEFINED
#define __UNICODE_STRING_DEFINED
typedef struct _UNICODE_STRING {
    USHORT Length;
    USHORT MaximumLength;
    PWSTR Buffer;
} UNICODE_STRING, *PUNICODE_STRING;
typedef const UNICODE_STRING *PCUNICODE_STRING;
#endif
#ifndef __STRING_DEFINED
#define __STRING_DEFINED
typedef struct _STRING {
    USHORT Length;
    USHORT MaximumLength;
    PCHAR Buffer;
} STRING, *PSTRING;
#endif

/* GCC/mingw has no MSVC-style SEH in C; compile-time-only no-op shims. */
#ifndef __try
#define __try
#endif
#ifndef __except
#define __except(x) if (0)
#endif
#ifndef __finally
#define __finally
#endif
#ifndef __leave
#define __leave break
#endif
#ifndef GetExceptionCode
#define GetExceptionCode() ((DWORD)0)
#endif
#ifndef GetExceptionInformation
#define GetExceptionInformation() ((void *)0)
#endif

#ifndef STATUS_BAD_DATA
#define STATUS_BAD_DATA ((NTSTATUS)0xC000003BL)
#endif
#ifndef TASK_RUN_IGNORE_CONSTRAINTS
#define TASK_RUN_IGNORE_CONSTRAINTS 0x00200000
#endif

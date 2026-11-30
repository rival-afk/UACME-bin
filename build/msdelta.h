#pragma once
#include <windows.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef enum _DELTA_FILE_TYPE {
    DELTA_FILE_TYPE_RAW = 1,
    DELTA_FILE_TYPE_STORE_ONLY,
    DELTA_FILE_TYPE_SET,
    DELTA_FILE_TYPE_COMPRESSIBLE,
    DELTA_FILE_TYPE_COMPRESSIBLE_SET
} DELTA_FILE_TYPE;

typedef struct _DELTA_INPUT {
    PVOID lpcStart;
    SIZE_T uSize;
    BOOL Editable;
} DELTA_INPUT, *PDELTA_INPUT;

typedef struct _DELTA_OUTPUT {
    PVOID lpStart;
    SIZE_T uSize;
} DELTA_OUTPUT, *PDELTA_OUTPUT;

BOOL WINAPI ApplyDeltaB(DELTA_FILE_TYPE FileType, DELTA_INPUT Source, DELTA_INPUT Delta, PDELTA_OUTPUT Output);
BOOL WINAPI DeltaFree(PVOID lpStart);
BOOL WINAPI CreateDeltaB(DELTA_FILE_TYPE FileType, DELTA_INPUT Source, DELTA_INPUT Target, DELTA_INPUT GlobalOptions, DELTA_INPUT TargetOptions, PDELTA_OUTPUT Output);

#ifdef __cplusplus
}
#endif

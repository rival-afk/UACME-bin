#include "msdelta.h"

/* Resolve MSDelta from the running Windows system instead of linking a
   Linux-only stub: msdelta.dll ships with Windows 7 and later. */
typedef BOOL(WINAPI *PFN_ApplyDeltaB)(DELTA_FILE_TYPE, DELTA_INPUT, DELTA_INPUT, PDELTA_OUTPUT);
typedef BOOL(WINAPI *PFN_DeltaFree)(PVOID);
typedef BOOL(WINAPI *PFN_CreateDeltaB)(DELTA_FILE_TYPE, DELTA_INPUT, DELTA_INPUT, DELTA_INPUT, DELTA_INPUT, PDELTA_OUTPUT);

static HMODULE g_hMsDelta = NULL;

static HMODULE ucmLoadMsDelta(VOID)
{
    if (g_hMsDelta == NULL)
        g_hMsDelta = LoadLibraryW(L"msdelta.dll");
    return g_hMsDelta;
}

BOOL WINAPI ApplyDeltaB(DELTA_FILE_TYPE FileType, DELTA_INPUT Source, DELTA_INPUT Delta, PDELTA_OUTPUT Output)
{
    static PFN_ApplyDeltaB pfn = NULL;
    HMODULE h = ucmLoadMsDelta();
    if (h == NULL)
        return FALSE;
    if (pfn == NULL)
        pfn = (PFN_ApplyDeltaB)GetProcAddress(h, "ApplyDeltaB");
    if (pfn == NULL)
        return FALSE;
    return pfn(FileType, Source, Delta, Output);
}

BOOL WINAPI DeltaFree(PVOID lpStart)
{
    static PFN_DeltaFree pfn = NULL;
    HMODULE h = ucmLoadMsDelta();
    if (h == NULL)
        return FALSE;
    if (pfn == NULL)
        pfn = (PFN_DeltaFree)GetProcAddress(h, "DeltaFree");
    if (pfn == NULL)
        return FALSE;
    return pfn(lpStart);
}

BOOL WINAPI CreateDeltaB(DELTA_FILE_TYPE FileType, DELTA_INPUT Source, DELTA_INPUT Target, DELTA_INPUT GlobalOptions, DELTA_INPUT TargetOptions, PDELTA_OUTPUT Output)
{
    static PFN_CreateDeltaB pfn = NULL;
    HMODULE h = ucmLoadMsDelta();
    if (h == NULL)
        return FALSE;
    if (pfn == NULL)
        pfn = (PFN_CreateDeltaB)GetProcAddress(h, "CreateDeltaB");
    if (pfn == NULL)
        return FALSE;
    return pfn(FileType, Source, Target, GlobalOptions, TargetOptions, Output);
}

/* Task Scheduler GUIDs normally provided by taskschd/uuid libs. */
const GUID CLSID_TaskScheduler = { 0x0F87369F, 0xA4E5, 0x4CFC, { 0xBD, 0x3E, 0x73, 0x0D, 0x65, 0x30, 0x45, 0xC2 } };
const GUID IID_ITaskService = { 0x2FABA4C7, 0x4DA9, 0x4014, { 0x96, 0x97, 0x20, 0xCC, 0x3D, 0x40, 0xF4, 0xFE } };

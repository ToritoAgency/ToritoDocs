# Windows assets

!!! important
    Torito ships no Microsoft binaries, DLLs, or symbol files. Copy them yourself from a Windows installation you are licensed to use, and never commit or redistribute them.

For step-by-step commands and a test run, see [Prepare the VFS](vfs.md).

## VFS layout

```text
<vfsRoot>/C/Windows/System32/   64-bit DLLs
<vfsRoot>/C/Windows/SysWOW64/   32-bit DLLs
```

Guest paths are case-insensitive, as on Windows. Create the folders:

```bash
mkdir -p /path/to/vfs/C/Windows/System32 /path/to/vfs/C/Windows/SysWOW64
```

| Files | When |
|---|---|
| `ntdll.dll`, `kernelbase.dll`, `kernel32.dll` | Nearly any ordinary Windows program |
| `ucrtbase.dll`, `advapi32.dll`, `user32.dll`, `ws2_32.dll`, `shell32.dll`, `combase.dll`, ... | As your program imports them |

Torito searches beside the main binary first, then `System32` or `SysWOW64`, then `downlevel/` for unredirected API set stubs. Missing DLLs warn rather than failing the load, routing imports to a missing-import trap. Import-free binaries run on an empty temporary VFS.

## Kernel structure offsets

Used only for [driver emulation](drivers.md) and kernel object inspection, searched in order:

1. `EngineConfig::kernelOffsetsJsonPath`
2. `ntoskrnl.exe` plus `ntoskrnl.pdb` in virtual `System32` via `llvm-pdbutil`
3. `C:\kernel_offsets.json` in the VFS
4. Installed `share/torito/kernel_offsets.json`
5. Built-in Windows 10 build 19045 layouts

`data/kernel_offsets.json` covers Windows 10 builds 19041 to 19045 using [Vergilius Project](https://www.vergiliusproject.com) offsets; other builds fall back to 19045 and may mismatch.

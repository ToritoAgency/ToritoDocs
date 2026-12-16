# Compatibility

Labels come from a pre-Lua hook source audit, not tests against Windows.

| Label | Meaning |
|---|---|
| Implemented | Stateful emulation of the behaviour |
| Partial | A subset, or simulated state with simplified semantics |
| Stub | Fixed or synthetic values, empty lists, or logging only |
| Unsupported | Explicitly rejected with a not-supported result |
| Experimental | Exists but is insufficiently validated |

## Targets and subsystems

| Target | Support |
|---|---|
| Host | Linux x86_64 only |
| x86-64 (PE32+) guests | Supported |
| x86 (PE32, WOW64) guests | Supported |
| DLLs (`DllMain`, TLS callbacks, selected export) | Supported |
| WDM drivers | [Experimental](drivers.md), 64-bit only |
| ARM, ARM64 | Unsupported |

| Area | Status | Scope |
|---|---|---|
| PE loader | Implemented | Headers, sections, imports, exports, relocations, TLS, resources |
| CPU | Implemented | Unicorn wrapper with register, memory and snapshot support |
| Memory and heaps | Implemented | Reserve, commit, protections, section views, 32 and 64-bit heaps |
| Processes | Partial | One emulated process; child processes are unsupported |
| Threads | Implemented | Creation, round-robin scheduling, TEB, TLS, FLS, APCs, suspend and resume |
| Exceptions and unwinding | Implemented | VEH, SEH, x64 unwind tables, dynamic function tables |
| Module loader | Implemented | `LoadLibrary`, API set redirection, forwarders, import patching |
| Virtual file system | Implemented | Copy-on-write, delete tombstones, enumeration, traversal guards |
| Virtual registry | Implemented | In-memory keys and values |
| Snapshots | Implemented | See [Snapshots](snapshots.md) |
| Lua runtime | Implemented | See [Hooks](hooks/overview.md) |
| Kernel emulation | Experimental | See [Kernel drivers](drivers.md) |

## Per DLL

| DLL | Total | Implemented | Partial | Stub | Unsupported | Experimental | Notes |
|---|---:|---:|---:|---:|---:|---:|---|
| `advapi32` | 136 | 105 | 3 | 26 | 2 | 0 | Registry (`Reg*`) & SCM (`OpenSCManager*`/`CreateService*`/`StartService*`) implemented; CryptoAPI (`Crypt*`) mostly stubs/placeholders; `CreateProcessWithLogonW`/`TokenW` unsupported |
| `amsi` | 1 | 0 | 0 | 1 | 0 | 0 | `AmsiScanBuffer` dumps buffer telemetry and returns `AMSI_RESULT_CLEAN` |
| `bcrypt` | 12 | 1 | 5 | 6 | 0 | 0 | `BCryptGenRandom` implemented; `BCryptDecrypt`/`Encrypt`/`DeriveKey` are copy/`0xAA` placeholders |
| `combase` | 8 | 2 | 0 | 6 | 0 | 0 | `RoInitialize`/`RoUninitialize` apartment refcounting implemented; `CoCreateInstance*`/`CoGetClassObject`/`CoGetObject` return `REGDB_E_CLASSNOTREG`/`MK_E_NOOBJECT` |
| `crypt32` | 15 | 4 | 0 | 11 | 0 | 0 | `CryptBinaryToString*`/`CryptStringToBinary*` implemented; message/DPAPI helpers stubbed |
| `cryptbase` | 3 | 1 | 0 | 2 | 0 | 0 | `SystemFunction036` (`RtlGenRandom`) implemented; `040`/`041` memory encryption stubs |
| `cryptnet` | 1 | 0 | 0 | 1 | 0 | 0 | `CryptRetrieveObjectByUrlW` offline stub |
| `dnsapi` | 4 | 0 | 0 | 4 | 0 | 0 | `DnsQuery*` log telemetry and return `DNS_ERROR_RCODE_NAME_ERROR` |
| `gdi32` | 2 | 0 | 0 | 0 | 2 | 0 | `BitBlt`, `StretchBlt` log telemetry and return `FALSE` (no GDI rendering) |
| `imagehlp` | 1 | 1 | 0 | 0 | 0 | 0 | `MapFileAndCheckSumA` computes PE checksum over VFS file |
| `inseng` | 1 | 0 | 0 | 1 | 0 | 0 | `DownloadFile` stub |
| `iphlpapi` | 5 | 0 | 0 | 5 | 0 | 0 | `GetAdaptersAddresses`/`Info`, `GetIpNetTable`, `IcmpSendEcho*` return `ERROR_NO_DATA`/timeout |
| `jscript9` | 2 | 0 | 0 | 0 | 2 | 0 | `JsParseScript`, `JsRunScript` return `JsErrorNoCurrentContext` (no JS runtime) |
| `kernel32` | 335 | 272 | 13 | 42 | 8 | 0 | File I/O, VMem, heaps, threads, sync, modules, env/time, resources, SEH/VEH implemented; `CreateProcess*`/`WinExec` unsupported |
| `kernelbase` | 138 | 121 | 4 | 9 | 4 | 0 | Core Win32 base APIs (file, memory, sync, env, process/thread queries) implemented; `CreateProcess*` unsupported |
| `mpr` | 7 | 3 | 0 | 4 | 0 | 0 | Network share enumeration/connection stubs and UNC path queries |
| `msi` | 2 | 0 | 2 | 0 | 0 | 0 | `MsiInstallProductA/W` check VFS package existence and emit telemetry without executing MSI |
| `msvcrt` | 2 | 0 | 0 | 1 | 1 | 0 | `srand` stub; `system()` returns `-1` (child process creation unsupported) |
| `mswsock` | 3 | 0 | 1 | 2 | 0 | 0 | `ConnectEx` partial simulated socket; `NSPStartup`, `TransmitFile` stubs |
| `ncrypt` | 14 | 0 | 4 | 10 | 0 | 0 | Simulated NCrypt/SSL key handles and packet stubs |
| `netapi32` | 9 | 5 | 2 | 2 | 0 | 0 | Simulated join/domain/share/user queries |
| `ntdll` | 231 | 154 | 7 | 56 | 12 | 2 | Native file/memory/section/registry/thread/sync/SEH/unwind APIs implemented; `NtCreateProcess*` & compression APIs unsupported; `NtLoadDriver`/`ZwLoadDriver` experimental |
| `ntoskrnl` | 7 | 0 | 0 | 0 | 0 | 7 | `IoCreateDevice`, `IoCreateSymbolicLink`, `ObRegisterCallbacks`, `ObUnRegisterCallbacks`, `PsSetCreateProcessNotifyRoutine*`, `RtlInitUnicodeString` |
| `ole32` | 8 | 0 | 0 | 7 | 1 | 0 | `CLSIDFromProgID*`/`CoCreateInstance*` return unregistered-class stubs; `OleConvertOLESTREAMToIStorage` unsupported |
| `oleaut32` | 3 | 2 | 0 | 1 | 0 | 0 | `SysAllocString`, `SysFreeString` implemented; `VarBstrCat` stub |
| `psapi` | 4 | 3 | 0 | 1 | 0 | 0 | `EnumProcessModules*`, `GetModuleBaseNameA`, `GetModuleFileNameExA` |
| `pstorec` | 1 | 0 | 0 | 0 | 1 | 0 | `PStoreCreateInstance` returns `E_NOTIMPL` |
| `rasapi32` | 2 | 0 | 0 | 2 | 0 | 0 | RAS notification/validation stubs |
| `rpcrt4` | 1 | 1 | 0 | 0 | 0 | 0 | `UuidFromStringA` implemented |
| `rstrtmgr` | 1 | 0 | 0 | 1 | 0 | 0 | `RmStartSession` session-handle stub |
| `sechost` | 24 | 22 | 1 | 1 | 0 | 0 | SCM forwarding (`OpenSCManager*`/`CreateService*`/`StartService*`) & ETW trace stubs |
| `setupapi` | 6 | 0 | 0 | 6 | 0 | 0 | `IsUserAdmin`, empty PnP device-set stubs (`SetupDi*`) |
| `shcore` | 1 | 1 | 0 | 0 | 0 | 0 | `CommandLineToArgvW` with Windows quoting rules |
| `shell32` | 7 | 3 | 1 | 0 | 3 | 0 | `SHGetFolderPathW`/`SHGetKnownFolderPath`/`CommandLineToArgvW` implemented; `SHGetFileInfoW` partial (no icons); `ShellExecuteA` and `ShellExecuteEx*` unsupported |
| `shlwapi` | 3 | 2 | 1 | 0 | 0 | 0 | `PathFileExistsA`, `StrCmpNICW` implemented; `UrlCanonicalizeW` partial |
| `ucrtbase` | 20 | 14 | 0 | 5 | 1 | 0 | `malloc`/`free`, `strlen`/`strcpy_s`, `_initterm*`, stdio formatting, `exit`/`abort` implemented; `system` unsupported |
| `urlmon` | 14 | 0 | 1 | 11 | 2 | 0 | `ObtainUserAgentString` partial; `URLDownloadToFile*`/`URLOpenStream*` offline stubs |
| `user32` | 81 | 60 | 2 | 19 | 0 | 0 | Window classes, message queues, hooks (`SetWindowsHookEx`/`CallNextHookEx`), keyboard/cursor state, clipboard/dialog stubs (no pixel rendering) |
| `usp10` | 1 | 0 | 0 | 1 | 0 | 0 | `ScriptIsComplex` returns `S_FALSE` |
| `vbe7` | 2 | 1 | 0 | 1 | 0 | 0 | `rtcEnvironBstr` implemented; `rtcCreateObject2` returns `REGDB_E_CLASSNOTREG` |
| `vcruntime140` | 4 | 4 | 0 | 0 | 0 | 0 | `__C_specific_handler`, `__CxxFrameHandler3`, `__CxxFrameHandler4`, `_CxxThrowException` |
| `vcruntime140_1` | 3 | 3 | 0 | 0 | 0 | 0 | `__C_specific_handler`, `__CxxFrameHandler4`, `_CxxThrowException` |
| `version` | 2 | 2 | 0 | 0 | 0 | 0 | `GetFileVersionInfoSizeW`, `GetFileVersionInfoW` read PE `VS_FIXEDFILEINFO` from VFS |
| `winhttp` | 10 | 0 | 0 | 10 | 0 | 0 | Offline session/request handle & telemetry stubs |
| `wininet` | 30 | 0 | 23 | 7 | 0 | 0 | Simulated HTTP session state (`InternetOpen*`/`Connect*`/`HttpOpenRequest*`/`InternetReadFile`) with offline responses |
| `winmm` | 2 | 1 | 0 | 1 | 0 | 0 | `timeGetTime` uses virtual clock; `timeSetEvent` returns fake timer ID |
| `wintrust` | 3 | 0 | 0 | 2 | 1 | 0 | `HTTPSCertificateTrust`/`FinalProv` simulated trust stubs; `WTGetSignatureInfo` returns `TRUST_E_NOSIGNATURE` |
| `ws2_32` | 44 | 11 | 19 | 14 | 0 | 0 | Byte-order/address helpers & `WSAStartup`/`closesocket` implemented; `socket`/`connect`/`send`/`recv` simulate sockets with optional offline fake responses |
| `wsock32` | 3 | 0 | 3 | 0 | 0 | 0 | Delegates `connect`/`recv`/`send` to `ws2_32` |
| `wtsapi32` | 2 | 0 | 0 | 2 | 0 | 0 | `WTSEnumerateProcesses*` return empty process list |
| **All** | 1,221 | 798 | 93 | 283 | 38 | 9 | |

Totals include 7 `ntoskrnl` hooks omitted from the [hook list](hooks/list.md).

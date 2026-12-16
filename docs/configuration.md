# Configuration

Configure each `Engine` via `torito::EngineConfig`; Torito reads no environment variables.

```cpp
torito::EngineConfig config = torito::EngineConfig::DefaultWithTempVfs();
config.computerName = "LAB-PC-01";
config.maxInstructions = 50'000'000;
torito::Engine engine(config);
```

`EngineConfig::Default()` requires setting `vfsRoot` or `useTemporaryVfsRoot`.

## File system

| Field | Default | Meaning |
|---|---|---|
| `vfsRoot` | empty | Host directory behind the guest drive: `C:\a.txt` is `<vfsRoot>/C/a.txt` |
| `useTemporaryVfsRoot` | `false` | With an empty `vfsRoot`, create a private temporary root, removed with the engine |
| `createVfsRootIfMissing` | `false` | Create `vfsRoot` if it does not exist |
| `vfsDriveLetter` | `'C'` | Drive for relative guest paths |

Guest writes and deletes stay in memory without modifying host files.

## Hooks and Lua

| Field | Default | Meaning |
|---|---|---|
| `hooksDirectory` | empty | Host folder of built-in Lua hooks; empty selects the source tree (build runs) or `share/torito/hooks` next to the installed library |
| `allowUnsafeLuaLibs` | `false` | Also open `os`, `io`, `package`, `debug`, `ffi` and file loaders |

## Machine identity and behavior

| Field | Default |
|---|---|
| `cpuInfo` | `CPUInfo::Intel_Core_i7_7700K()` (also `CPUInfo::AMD_Ryzen_3700X()`) |
| `disks` | `DiskInfo::Preset_OnlyC_Deterministic()` (also `Preset_CAndD_Deterministic()`) |
| `kuserSharedData` | `KUSER_SHARED_DATA::Windows10_22H2()` |
| `computerName` | `"TORITO-HOST"` |
| `userName` | `"User"` |
| `environmentVariables` | empty; additions and overrides as name and value pairs |
| `totalPhysicalMemoryBytes` | 16 GiB |

`DiskInfo::Preset_OnlyC()` and `Preset_CAndD()` randomize sizes and serials, and some hooks return fixed values regardless of these presets.

| Field | Default | Meaning |
|---|---|---|
| `aslrEnabled` | `true` | Randomize bases; set `false` for stable addresses |
| `networkFakeResponsesEnabled` | `true` | Make up offline replies to `recv` and `recvfrom` |
| `kernelOffsetsJsonPath` | empty | Explicit offsets file; must exist if set |

## Limits

`0` disables a limit:

| Field | Effect |
|---|---|
| `maxInstructions` | Stop after this many guest instructions |
| `maxGuestMemoryBytes` | Refuse guest mappings beyond this total |
| `maxEvents` | Drop events beyond this count, after one notice |

Limits stop runaway guests rather than isolating the host; pass a timeout to `Start()` too. Configure ASLR toggles, `SetDllExport`, `SetLuaScript`, `EnableDisassembly`, and [callbacks](cpp-api.md#callbacks) before `LoadBinary()`. You can add code breakpoints before or after loading.

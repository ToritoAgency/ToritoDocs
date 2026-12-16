# C++ public API

Include `<torito/Torito.hpp>` and link `Torito::Engine` with C++20. Torito exposes no C ABI or other language bindings.

| Header | Contents |
|---|---|
| `Torito.hpp` | `torito::Engine`; includes the others |
| `EngineConfig.hpp` | `torito::EngineConfig` |
| `EnvironmentTypes.hpp` | `CPUInfo`, `DiskInfo`, `KUSER_SHARED_DATA` |
| `Events.hpp` | events, trace frames, callback types, `LogLevel`, `Verbosity` |
| `Snapshot.hpp` | `torito::Snapshot` |
| `Spawn.hpp` | `torito::SpawnRequest`, `torito::SpawnReporter` |
| `Errors.hpp` | `torito::ErrorCode` and exceptions |
| `Export.hpp` | `TORITO_API` |
| `Version.hpp` | generated version macros |

`Engine` is movable and non-copyable:

```cpp
explicit Engine(const EngineConfig& config);
```

## Loading and running

```cpp
void LoadBinary(const std::string& filePath, std::vector<std::string> args = {});
void DropBase64Binary(const std::string& base64Payload, const std::string& path);
std::string DropFile(const std::filesystem::path& hostFile,
                     const std::string& guestDirectory = "%TEMP%",
                     const std::string& fileName = {});
void SetDllExport(const std::string& exportName);
void SetLuaScript(const std::string& script);
void Start(uint32_t timeoutSeconds = 0);
void Stop();
void RequestStop() noexcept;
[[nodiscard]] bool IsRunning() const noexcept;
void FeedStdin(const std::string& data);
[[nodiscard]] bool IsWaitingForStdin() const;
void SetASLR(bool enabled);
void EnableASLR();
void DisableASLR();
```

`filePath` takes a guest path like `C:\sample.exe`. `DropBase64Binary` writes up to 256 MiB into the VFS.

`DropFile` copies a file from your computer into the VFS and returns the guest path to load. It keeps the file's
own name unless you pass one, and puts it in `%TEMP%`, which is `C:\Windows\Temp` here. The folder can be any full
guest path, or use `%APPDATA%`, `%LOCALAPPDATA%`, `%USERPROFILE%` or `%PROGRAMDATA%`. If an identical file is
already there it is reused. A different file with the same name is refused.

```cpp
std::string program = engine.DropFile("/home/me/tool.exe", "%USERPROFILE%\\Desktop");
engine.LoadBinary(program);
```

## Callbacks

```cpp
void SetEventCallback(EventCallback callback);
void SetDisassemblyCallback(DisassemblyCallback callback);   // with EnableDisassembly()
void SetDumpCallback(DumpCallback callback);
void SetFileCallback(FileCallback callback);
void SetYaraScanCallback(YaraScanCallback callback);
void SetSpawnReporter(SpawnReporter reporter);
void EnableDisassembly();
```

| Type | Signature |
|---|---|
| `EventCallback` | `void(const ToritoEvent&)` |
| `DisassemblyCallback` | `void(const TraceFrame&)` |
| `DumpCallback` | `void(const char* dumpId, uint64_t address, const uint8_t* data, uint64_t size)` |
| `FileCallback` | `void(const char* fileId, const char* virtualPath, const uint8_t* data, uint64_t size)` |
| `YaraScanCallback` | `std::string(const uint8_t* data, uint64_t size)`, returning a JSON array |
| `SpawnReporter` | `void(const SpawnRequest&)` |

Optional callbacks run synchronously; pointers stay valid only during the call, and dumps and file artifacts cap at 4 MiB each. Never destroy the `Engine`, call `Start()`, or take a snapshot inside a callback. `SpawnReporter` observes `CreateProcessA/W` requests, which still fail without spawning a child.

### Events

`ToritoEvent` (`torito::Event`) carries `address`, `description[256]`, `logLevel`, `processId`, `threadId`, `type`, `category`, `execPhase`, `tlsReason`, `detail` (JSON), and `callerModule`.

| `ToritoEventType` | Value |
|---|---:|
| `EVENT_API_HOOK` | 0 |
| `EVENT_BREAKPOINT_HIT` | 1 |
| `EVENT_LOG` | 2 |
| `EVENT_PROCESS_EXIT` | 3 |
| `EVENT_TELEMETRY` | 4 |
| `EVENT_UNKNOWN` | 5 |

Append-only categories: `CATEGORY_NONE` (0), `FILE`, `PROCESS`, `THREAD`, `MODULE`, `MEMORY`, `HANDLE`, `REGISTRY`, `NETWORK`, `SYNC`, `ANTI_ANALYSIS`, `SERVICE`, `WINDOW` (12), all prefixed `CATEGORY_`.

## Debugging, inspection, and drivers

```cpp
void AddApiBreakpoint(const std::string& moduleName, const std::string& apiName);
void RemoveApiBreakpoint(const std::string& moduleName, const std::string& apiName);
void AddCodeBreakpoint(uint64_t address);
void RemoveCodeBreakpoint(uint64_t address);
void AddInstructionBreakpoint(uint32_t insnId);
void AddInterruptBreakpoint(uint32_t intNo);
void SetBreakOnAnyApiCall(bool enabled, bool uniqueOnly = true);
void SetBreakOnTlsCallback(bool enabled);
void SetPauseOnUnpack(bool enabled);
void SetStopOnUnpack(bool enabled);
ActiveBreakpoints GetActiveBreakpoints();

void Pause();
void ResumeExecution();
[[nodiscard]] bool IsPaused() const;
uint64_t Step();
void StepToNextApiCall();
bool ForceBranch(bool takeBranch);
bool OverrideReturnValue(uint64_t value);
bool OverrideFunctionArgument(uint32_t index, uint64_t value);
```

```cpp
std::string ReadMemory(uint64_t addr, size_t size = 0x1000);          // hex string
bool WriteMemory(uint64_t addr, const std::string& hexBytes);
std::map<std::string, std::string> ReadRegisters();                   // hex strings
bool WriteRegister(const std::string& regName, const std::string& hexValue);
std::vector<std::string> ReadStack(uint64_t stackPointer, size_t depth);
std::vector<InstructionData> Disassemble(uint64_t address, size_t count);
std::vector<ModuleRange> GetLoadedModuleRanges();
std::vector<MemoryRegionInfo> GetMemoryMap();                         // perms: 1 r, 2 w, 4 x
std::optional<std::pair<std::string, std::string>> ResolveExportAddress(uint64_t address);
std::vector<HandleData> GetHandles();
std::vector<FileData> GetLoadedFiles();
```

```cpp
[[nodiscard]] Snapshot CaptureSnapshot();
void ApplySnapshot(const Snapshot& snapshot);

void LoadDriver(const std::string& driverRealPath, const std::string& driverName);
int32_t DispatchDeviceIoControl(const std::string& deviceName, uint32_t ioControlCode,
                                const std::vector<uint8_t>& inputBuffer, std::vector<uint8_t>& outputBuffer);
std::vector<std::pair<std::string, std::string>> ListDeviceSymbolicLinks();
```

See [Snapshots](snapshots.md) and [Kernel drivers](drivers.md).

## Errors

SDK errors derive from `torito::Exception` (`std::runtime_error` with `code()`):

| Exception | Typical cause |
|---|---|
| `ConfigError` | bad offsets path, hooks directory problem, initialization failure |
| `LoadError` | binary or driver could not be loaded |
| `ExecutionError` | moved-from engine, scheduler or IOCTL failure |
| `SnapshotError` | not paused, empty snapshot, capture or restore failure |
| `UnsupportedOperationError` | operation not supported |

Invalid `vfsRoot` values throw `std::invalid_argument`, `RequestStop()` never throws, and methods returning `bool` or containers report failures directly.

```cpp
try {
    torito::Engine engine(torito::EngineConfig::DefaultWithTempVfs());
    engine.LoadBinary("C:\\missing.exe");
} catch (const torito::Exception& error) {
    std::cerr << static_cast<int>(error.code()) << ": " << error.what() << '\n';
}
```

## Thread safety

| Methods | Rule |
|---|---|
| `Pause`, `ResumeExecution`, `Stop`, `RequestStop`, `IsPaused`, `IsRunning`, `FeedStdin`, `IsWaitingForStdin` | Safe from another thread while `Start()` runs |
| Breakpoint add and remove, `GetLoadedModuleRanges`, `GetMemoryMap`, `ResolveExportAddress`, `GetHandles`, `GetLoadedFiles`, `ReadMemory` | Locked internally |
| Snapshots, stepping, register and memory writes, overrides, `Disassemble`, `ReadRegisters`, `ReadStack` | Only while paused or not running |
| Loading and `Set*` configuration | Before `Start()` |
| Move and destroy | Stop and join the runner thread first |

## Versioning

Semantic versioning sets `SOVERSION` and CMake compatibility to the major version. Header breaks bump the major version after at least one minor release as `[[deprecated]]` where practical.

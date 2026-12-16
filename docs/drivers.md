# Kernel drivers (experimental)

!!! warning "Experimental and untested"
    Driver emulation is incomplete with no driver test. Expect missing exports, and draw no conclusions about real drivers.

Torito maps 64-bit WDM drivers into emulated kernel space, calls `DriverEntry`, and dispatches IOCTLs:

```cpp
engine.LoadBinary("C:\\client.exe");                    // a process must exist first
engine.LoadDriver("/path/on/host/sample.sys", "sample");  // host path

for (const auto& [device, driver] : engine.ListDeviceSymbolicLinks()) {
    std::cout << device << " -> " << driver << '\n';
}

std::vector<uint8_t> input{1, 2, 3, 4};
std::vector<uint8_t> output(64);
int32_t status = engine.DispatchDeviceIoControl(deviceName, ioControlCode, input, output);
```

Pass a device name from `ListDeviceSymbolicLinks()`. Guests can also load drivers via driver services or `NtLoadDriver` and call `DeviceIoControl`.

## Scope

| Area | Supported |
|---|---|
| Kernel exports | `IoCreateDevice`, `IoCreateSymbolicLink`, `ObRegisterCallbacks`, `ObUnRegisterCallbacks`, `PsSetCreateProcessNotifyRoutine`, `PsSetCreateProcessNotifyRoutineEx`, `RtlInitUnicodeString` |
| Requests | `IRP_MJ_DEVICE_CONTROL` only |
| Transfer types | `METHOD_BUFFERED`, `METHOD_NEITHER` |
| Structures | Driver, device and IRP objects, plus a decoy process list |

32-bit drivers and kernel Lua hooks are unsupported, `METHOD_IN_DIRECT` and `METHOD_OUT_DIRECT` are placeholders, and unlisted `ntoskrnl` exports hit the missing-import trap. Structure offsets come from [Windows assets](windows-assets.md#kernel-structure-offsets).

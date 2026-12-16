# Snapshots

`torito::Snapshot` is an opaque, copyable in-memory handle to a paused `Engine` state; snapshots cannot be saved to disk.

```cpp
std::atomic<bool> hit{false};
engine.SetEventCallback([&](const torito::Event& event) {
    if (event.type == EVENT_BREAKPOINT_HIT) hit = true;
});

engine.LoadBinary("C:\\sample.exe");
engine.AddCodeBreakpoint(address);                 // an address in the loaded image
std::thread runner([&] { engine.Start(30); });

while (!hit) std::this_thread::sleep_for(std::chrono::milliseconds(5));
// Real code should also give up after a deadline.

torito::Snapshot snapshot = engine.CaptureSnapshot();
engine.WriteRegister("RAX", "0x1234");
engine.ApplySnapshot(snapshot);                    // RAX and memory are restored

engine.RemoveCodeBreakpoint(address);
engine.ResumeExecution();
runner.join();
```

## Coverage and limits

Snapshots capture process registers and memory, heaps, virtual memory allocators, threads (TLS, FLS, wait state, APC and message queues), the handle table, written VFS files with directories, deletions, and attributes, the registry, services, simulated sockets and disk writes, and emulated kernel state. They omit Lua globals and upvalues, host application state and already-delivered callback data, and unmodified host files, which re-read from `vfsRoot`.

Capture and restore require a paused `Engine`, waiting up to 5 seconds before throwing `SnapshotError`. Capture fails on written files over 16 MiB or unsupported handle types, and restore fails if a snapshotted process already exited. Lua exposes separate [snapshot methods](hooks/lua-api.md#script-snapshots), which are untested.

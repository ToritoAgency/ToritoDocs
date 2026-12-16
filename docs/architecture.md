# Architecture

<figure class="diagram">
--8<-- "architecture.svg"
<figcaption>Public API on top, internal subsystems below.</figcaption>
</figure>

## Source layout

| Directory | Contents |
|---|---|
| `include/torito/` | Public headers. No Unicorn, Capstone, Lua, sol2 or JSON types. |
| `src/include/torito/` | Private headers, never installed. |
| `src/` | `Core`, `Emulation`, `Format`, `Hooks`, `Memory`, `System`. |
| `hooks/` | Built-in Lua hooks and `manifest.json`. |

`torito::Engine` uses a private implementation pointer, and each instance owns its virtual file system, handle table, registry, kernel state, and configuration.

| Part | Role |
|---|---|
| `WindowsSystem` | Scheduler loop, handles, registry, sockets, hook registration, snapshots |
| `WindowsProcess` | One Unicorn and one Capstone instance, one Lua state, threads, user memory |
| `UnicornEngine` | CPU and memory wrapper around Unicorn |
| `PEFile`, `ModuleLoader` | PE parsing, mapping, relocations, imports, export traps |
| `MemoryAllocator`, `HeapManager` | Guest virtual memory and heaps |
| `ExceptionDispatcher`, `ExceptionUnwinder` | SEH, VEH and x64 unwinding |
| `VirtualFileSystem`, `VirtualRegistry` | Guest files and registry |
| `WindowsKernel` | Experimental driver support and structure offsets |

## Call interception and threading

When Torito maps a DLL, it records every export address and intercepts execution there on the host instead of running the DLL's code.

<figure class="diagram">
--8<-- "dispatch.svg"
<figcaption>Dispatch of one hooked call. Direct syscalls and int 2Eh reach the same layers.</figcaption>
</figure>

Hooks decide what the guest sees; an export with no implementation returns 0 and logs `(Unhandled)`. Torito also hooks `CPUID`, `RDTSC`, `RDTSCP`, `SYSCALL`, `INT 3`, and `INT 2Eh` in C++ only.

`Engine::Start()` schedules all guest threads cooperatively on the calling host thread. Other host threads can pause, resume, or stop execution; see [thread safety](cpp-api.md#thread-safety).

# Security

!!! danger "Torito is not a containment boundary"
    Unicorn, Capstone, Lua, the PE parser, and hooks run inside your process; a memory-safety bug in any of them compromises the host. Isolate untrusted binaries in a VM or a locked-down container (unprivileged user, no network, read-only root, hard resource limits).

## Hardening and bounds

Internal controls reduce exposure without replacing isolation:

| Area | Control |
|---|---|
| File system | Per-engine root; control characters, host-rooted paths, stream colons and escaping symlinks are rejected; guest writes stay in memory |
| Processes | Guest process-creation calls start nothing on the host |
| Host subprocess | Only the optional `llvm-pdbutil`, started without a shell |
| Lua | Restricted libraries by default, text chunks only, instruction budget, 16 MiB read cap |
| Limits | Instructions, guest memory, events; size caps on PE images and files |
| Cancellation | `RequestStop()` works from another thread |

Fixed caps apply regardless of configurable limits:

| Bound | Value |
|---|---|
| PE file size; mapped image size | 512 MiB each |
| PE imports; exports | 50,000 each |
| PE relocations | 500,000 |
| x64 unwind (runtime function) entries | 250,000 |
| TLS callbacks | 4,096 |
| `DropBase64Binary` payload | 256 MiB |
| Host file loaded into a virtual file | 256 MiB |
| Guest file or buffer handled by hooks | 64 MiB |
| Guest allocation request in hooks that check it | 256 MiB |
| Guest string scan | 16 Mi characters |
| Lua memory read per call | 16 MiB |
| Written file captured in a snapshot | 16 MiB |
| Memory dump or file artifact delivered to the host | 4 MiB each |
| Queued log events | 65,536; more are dropped |
| Script snapshots | 20 |

## Scripts and guest output

The hooks directory and `SetLuaScript()` execute as host code, so write access there controls Torito. Never run Lua from a sample, and keep `allowUnsafeLuaLibs` off unless the script is yours. Escape guest logs, file names, dumps, and telemetry before rendering in terminals or web pages, and treat dumped files as hostile.

## Reporting a vulnerability

Report vulnerabilities privately via GitHub Security Advisories (Security > Advisories > Report a vulnerability), never in public issues. Include version or commit, component, minimal benign reproduction, and impact. Supported releases: 2.3.x.

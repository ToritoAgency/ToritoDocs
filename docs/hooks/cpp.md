# What stays in C++

Stateless hooks use Lua bases; the rest stay in C++ for reasons in `hooks/manifest.json`:

| Reason | Meaning | Entries |
|---|---|---:|
| `snapshot state` | Reads or writes process or system state that snapshots capture, such as handles or last error | 697 |
| `not yet migrated` | No structural obstacle was detected; the hook has simply not been moved | 293 |
| `memory/loader` | Uses the allocators, heaps or the module loader | 62 |
| `context switch` | Changes the instruction pointer or ends execution | 30 |
| `re-entrant` | Calls back into guest code | 27 |
| `blocking` | Parks a thread on a wait | 20 |
| `unwinding` | Exception dispatch and stack unwinding | 11 |

An entry can list multiple reasons, so totals exceed 1,011. Reasons are heuristic, assigned by source pattern-matching; tests verify only five entries (`verified`).

You can wrap or `torito.hook` user-mode C++ hooks, or edit `src/Hooks/` and rebuild. Instruction (`CPUID`, `RDTSC`, `RDTSCP`, `SYSCALL`), interrupt (`INT 3`, `INT 2Eh`), and kernel [driver hooks](../drivers.md) cannot be hooked from Lua.

## Regenerating the manifest

After building with `-DTORITO_BUILD_TESTS=ON`:

```bash
python3 tools/gen_hook_manifest.py
python3 tools/gen_hook_manifest.py --check   # fails if stale
```

This loads built-in scripts into Torito and compares C++ registrations against the live registry (CTest target `torito_hook_manifest`).

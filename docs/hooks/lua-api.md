# Lua hook API

Each guest process has a Lua 5.4 state; `proc` is passed to callbacks and bound globally.

## `torito` table

| Binding | Signature |
|---|---|
| `torito.hook` | `(name, {argc, override?}, fn)` |
| `torito.wrap` | `(name, fn)` or `(name, {argc?, override?}, fn)` |
| `torito.base64_encode` | `(bytes) -> string` |
| `torito.CAT` | category constants |

See [Writing and editing hooks](writing.md) for `torito.hook` and `torito.wrap`.

```lua
local b64 = torito.base64_encode("MZ\x90\x00")
```

`torito.CAT` exposes `NONE`, `FILE`, `PROCESS`, `THREAD`, `MODULE`, `MEMORY`, `HANDLE`, `REGISTRY`, `NETWORK`, `SYNC`, `ANTI_ANALYSIS`, `SERVICE`, and `WINDOW`.

## Arguments and return values

| Method | Returns |
|---|---|
| `proc:get_arg(index)` | integer (signed; large 64-bit values keep their bit pattern, so they can read as negative) |
| `proc:set_arg(index, value)` | nothing |
| `proc:set_return(value)` | nothing |
| `proc:original()` | integer |

Argument indexes start at 0: `[ESP + 4 + 4*index]` on x86, or `RCX`, `RDX`, `R8`, `R9` then `[RSP + 40 + 8*(index - 4)]` on x64.

```lua
torito.wrap("kernel32!VirtualAlloc", function(proc)
    local size = proc:get_arg(1)
    if size > 0x10000000 then proc:set_arg(1, 0x10000000) end
    return proc:original()
end)
```

`set_return` writes `EAX`/`RAX` in [`hook_<Name>` overrides](#hook_name-overrides); see [`original()`](original.md).

## Memory

| Method | Returns | On failure |
|---|---|---|
| `proc:read_bytes(addr, count)` | binary string | `""` (also if `count` is 0 or over 16 MiB) |
| `proc:read_string(addr, max_len)` | string up to the first NUL | stops at unreadable memory |
| `proc:read_wstring(addr, max_len)` | UTF-16 string, converted | stops at unreadable memory |
| `proc:read_u32(addr)` | integer | 0 |
| `proc:read_u64(addr)` | integer | 0 |
| `proc:write_bytes(addr, bytes)` | boolean | `false`, logs an error |
| `proc:write_u32(addr, value)` | boolean | `false`, logs an error |
| `proc:write_u64(addr, value)` | boolean | `false`, logs an error |
| `proc:try_write_bytes(addr, bytes)` | boolean | `false`, silent |
| `proc:try_write_u32(addr, value)` | boolean | `false`, silent |

```lua
local name_ptr = proc:get_arg(0)
local name = name_ptr ~= 0 and proc:read_wstring(name_ptr, 260) or ""
local first = proc:read_bytes(proc:get_arg(1), 16)
local n = proc:read_u32(proc:get_arg(2))
local p = proc:read_u64(proc:get_arg(3))
proc:write_bytes(proc:get_arg(1), "AB\0")
proc:write_u32(proc:get_arg(2), n + 1)
proc:write_u64(proc:get_arg(3), p)
proc:try_write_u32(0, 1)        -- false, nothing logged
proc:try_write_bytes(0, "x")    -- false, nothing logged
```

Signed 64-bit Lua integers format large unsigned values as negative.

## Registers and disassembly

| Method | Returns |
|---|---|
| `proc:get_register(name)` | integer, or `nil` |
| `proc:set_register(name, value)` | boolean |
| `proc:decode_instruction(addr)` | table |

Case-insensitive names: `AX BX CX DX DI SI BP SP IP FLAGS R8`..`R15`, plus `E`- and `R`- prefixes (`EAX`, `RIP`). `decode_instruction` returns `mnemonic`, `operands`, `length`, `is_call`, `is_conditional_branch`, `is_unconditional_branch`, or `{ error = "..." }`.

```lua
local sp = proc:get_register("RSP")
proc:set_register("R11", 0)
local insn = proc:decode_instruction(proc:get_register("RIP"))
if not insn.error then proc:log(insn.mnemonic .. " " .. insn.operands) end
```

## Logging and scanning

| Method | Effect |
|---|---|
| `proc:log(message)` | Log entry at `LogLevel::CodeHook` |
| `proc:log_hook(category, message)` | The same, with a category |
| `proc:telemetry(category, description, fields[, address])` | Structured event with a JSON detail |
| `proc:dump_memory(address, size, reason)` | Memory dump to the host (at most 4 MiB) |
| `proc:yara_scan(address, size)` | Calls the host's scanner; returns a list of matches |

`telemetry` takes an optional address as its fourth argument. `fields` needs string keys and string, integer, or boolean values.

```lua
proc:log("reached")
proc:log_hook(torito.CAT.MEMORY, "buffer seen")
proc:telemetry(torito.CAT.MEMORY, "buffer seen", { api = "Example", size = 16 }, 0)
proc:dump_memory(proc:get_arg(0), 0x100, "first argument")

for _, m in ipairs(proc:yara_scan(proc:get_arg(0), 0x1000)) do
    proc:log(m.rule .. " " .. m.description .. " " .. m.technique .. " " .. table.concat(m.tags, ","))
end
```

Torito includes no YARA engine: `yara_scan` calls `Engine::SetYaraScanCallback()`, expecting a JSON array of objects with `rule`, `description`, `technique`, and `tags` (returning `{}` when unset or size is 0 or over 16 MiB).

## Introspection and breakpoints

| Method | Returns |
|---|---|
| `proc:list_handles()` | list of `{handle, name, type}` |
| `proc:list_processes()` | list of `{pid, parent_pid, thread_count}` |
| `proc:list_threads()` | list of `{tid}` for this process |
| `proc:list_files()` | list of `{virtual_path, was_written}` |
| `proc:registry_key_exists(path)` | boolean |
| `proc:registry_read_value(key_path, value_name)` | raw bytes as a string, or `nil` |

```lua
for _, h in ipairs(proc:list_handles()) do proc:log(h.type .. " " .. h.name) end
for _, p in ipairs(proc:list_processes()) do proc:log(p.pid .. " " .. p.parent_pid) end
for _, t in ipairs(proc:list_threads()) do proc:log("tid " .. t.tid) end
for _, f in ipairs(proc:list_files()) do
    if f.was_written then proc:log("written: " .. f.virtual_path) end
end
local key = [[HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion]]
if proc:registry_key_exists(key) then
    local raw = proc:registry_read_value(key, "ProductName")
end
```

| Method | Returns |
|---|---|
| `proc:add_code_breakpoint(address)` | nothing |
| `proc:remove_code_breakpoint(address)` | nothing |
| `proc:add_api_breakpoint(module, api)` | nothing (`"*"` matches any module) |
| `proc:remove_api_breakpoint(module, api)` | nothing |
| `proc:pause()` | `ok, error_message` |

```lua
proc:add_api_breakpoint("*", "VirtualProtect")
proc:remove_api_breakpoint("*", "VirtualProtect")
proc:add_code_breakpoint(0x140001000)
proc:remove_code_breakpoint(0x140001000)
local ok, err = proc:pause()
```

## Script snapshots

| Method | Returns |
|---|---|
| `proc:take_snapshot()` | `ok, id, error_message` |
| `proc:restore_snapshot(id)` | `ok, error_message` |

Both require a paused `Engine`. Torito keeps up to 20 script snapshots, dropping the oldest.

```lua
proc:pause()
local ok, id, err = proc:take_snapshot()
if ok then
    local restored, why = proc:restore_snapshot(id)
end
```

!!! warning "Untested from inside a hook"
    These methods have no tests; treat Lua snapshots as unverified and use the [C++ snapshot API](../snapshots.md).

## `hook_<Name>` overrides

When `SetLuaScript()` is used, global `hook_<Name>` functions run before Lua bases with `override` and C++ hooks calling `CheckLuaOverride("hook_...")` (many, not all; casing varies, so check the source).

```lua
function hook_createFileA(proc)
    local path = proc:read_string(proc:get_arg(0), 260)
    if path:find("secret") then
        proc:set_return(-1)     -- INVALID_HANDLE_VALUE
        return true             -- skip the built-in implementation
    end
    return false                -- continue with it
end
```

Return `true` to bypass the hook and write outputs and the return value yourself, or `false`/nothing to continue.

## Sandbox

States open `base`, `string`, `table`, `math`, and `utf8`; stock Lua 5.4 omits the requested `bit32`, so use native operators. Coroutines stay closed, `load` accepts text only, and `os`, `io`, `package`, `debug`, `ffi`, `require`, `dofile`, and `loadfile` are removed unless [`allowUnsafeLuaLibs`](../configuration.md#hooks-and-lua) is enabled for trusted scripts.

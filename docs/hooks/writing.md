# Writing and editing hooks

## Built-in hook files

Check the [hook list](list.md); `edit` entries live under `hooks/`, like `hooks/inseng.lua`:

```lua
-- Base implementation (editable). Undocumented legacy IE-setup export, left as a logged no-op.
torito.hook("inseng!DownloadFile", { argc = 0, override = "hook_downloadFile" }, function(proc)
    proc:log_hook(torito.CAT.FILE, "DownloadFile() -> HRESULT: 0x0 (S_OK, no-op — undocumented API, not modeled)")
    return 0
end)
```

`Engine` construction throws `torito::ConfigError` if the hooks directory is missing, any file fails to read or compile, or one of these required files is absent: `amsi.lua`, `crypt32.lua`, `cryptbase.lua`, `dnsapi.lua`, `inseng.lua`, `iphlpapi.lua`, `kernel32_1.lua`, `pstorec.lua`, `sechost.lua`, `usp10.lua`, `wintrust.lua`.

!!! warning
    Other base files (`ntdll_1.lua`, `user32_1.lua`, `ws2_32.lua`) are unchecked; deleting one leaves its exports unimplemented, returning 0.

## `torito.hook`

```lua
torito.hook(name, options, callback)
```

| Option | Type | Meaning |
|---|---|---|
| `argc` | integer 0 to 64, **required** | Argument count for x86 `stdcall` stack cleanup |
| `override` | string, optional | A `hook_<Name>` global consulted before the callback |

Re-registering replaces the base, keeping any prior `override` unless you pass a new one; call `torito.hook` in a new `*.lua` file or script for unhooked exports.

```lua
torito.hook("usp10!ScriptIsComplex", { argc = 3 }, function(proc)
    proc:log_hook(torito.CAT.ANTI_ANALYSIS, "ScriptIsComplex(...) -> S_FALSE")
    return 1 -- S_FALSE
end)
```

Without `original()`, `return` an integer for `EAX` (x86) or `RAX` (x64); `proc:set_return()` is overwritten on return from `torito.hook` or `torito.wrap`. On 32-bit x86, disassembly determines stack pop bytes, falling back to `argc * 4` (`stdcall`) if disassembly fails and no C++ hook ran; check `cdecl` exports.

## `torito.wrap`

```lua
torito.wrap(name, callback)
torito.wrap(name, options, callback)   -- options: argc, override
```

The last wrap registered runs outermost. Put shipped wraps in `wrap_<topic>.lua` files so deleting the file restores the base, as in `hooks/wrap_waits.lua`:

```lua
for _, name in ipairs({
    "kernel32!WaitForSingleObject",
    "kernel32!WaitForSingleObjectEx",
    "kernel32!WaitForMultipleObjects",
    "kernel32!WaitForMultipleObjectsEx",
}) do
    torito.wrap(name, function(proc)
        return proc:original()
    end)
end
```

!!! note
    Wrapping an export with neither a C++ nor a Lua base is silently ignored; use `torito.hook` instead.

## Errors and state

| Where | Result |
|---|---|
| Syntax error in a hooks file | Engine construction throws |
| Runtime error while a hooks file runs at process creation | Loading the binary fails |
| Error in your script's top level | Logged; emulation continues |
| Error in a callback before `original()` | Logged; the call returns 0 |
| Error in a callback after `original()` | Logged; the inner result is kept |

Keep callbacks stateless: [Snapshots](../snapshots.md) omit Lua state, so store emulated state in guest memory or C++ hooks.

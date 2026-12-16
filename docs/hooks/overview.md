# Hooks overview

Each hooked API has one base implementation and zero or more wraps above it.

<figure class="diagram">
--8<-- "layers.svg"
<figcaption>Where the base lives decides what you can change.</figcaption>
</figure>

| Manifest category | Base | What you can do | Count |
|---|---|---|---:|
| `edit` | Lua file in `hooks/` | Edit the file, wrap it, or replace it | 215 |
| `wrap` | C++ in `src/Hooks/DllHooks/` | Wrap it, or replace it from a script | 1,011 |

See the [hook list](list.md) for every entry's category and file.

## Changing behavior

| Tool | Effect | Use when |
|---|---|---|
| Edit a file in `hooks/` | Changes the built-in base | You want a different default |
| `torito.wrap` | Adds a layer above what exists | You want to observe or adjust |
| `torito.hook` | Sets the base | You want to add or replace a function |

Legacy global [`hook_<Name>`](lua-api.md#hook_name-overrides) functions remain supported.

```lua
-- Observe: the existing implementation still runs.
torito.wrap("kernel32!GetLastError", function(proc)
    local value = proc:original()
    proc:log("GetLastError -> " .. value)
    return value
end)

-- Replace: the existing implementation does not run.
torito.hook("kernel32!IsDebuggerPresent", { argc = 0 }, function(proc)
    return 0
end)
```

!!! warning "Replacing is total"
    Replacements own all guest-visible behavior: outputs, last error, handles, and logging.

## Names and load order

Names use `dll!Export` (case-insensitive DLL, optional `.dll`; case-sensitive export) and cover the same addresses as C++ hooks: `kernel32`, `kernelbase`, and `ntdll` aliases, debug CRTs, forwarders, `syscall`, and `int 2Eh`. Aliases bind on module load.

1. `Engine` construction syntax-checks `*.lua` files in the hooks directory in filename order.
2. Process creation runs them in that process's Lua state.
3. `Engine::SetLuaScript()` runs last.

Hook file edits apply to new `Engine` instances without rebuilding.

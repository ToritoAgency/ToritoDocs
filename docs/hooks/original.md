# original() and wraps

`proc:original()` invokes the next inner wrap or base (including a C++ hook beneath `torito.hook`) with current guest arguments and returns `EAX`/`RAX`.

```lua
torito.wrap("kernel32!Sleep", function(proc)
    local ms = proc:get_arg(0)
    proc:set_arg(0, 0)          -- change an argument first
    local result = proc:original()
    proc:log("Sleep(" .. ms .. ") shortened to 0")
    return result
end)
```

| Callback does | Guest receives |
|---|---|
| calls `original()`, returns nothing | the inner result |
| calls `original()`, returns an integer | that integer (truncated to 32 bits on x86) |
| does not call `original()`, returns an integer | that integer; inner layers do not run |

## Limits and budget

`original()` errors if called twice in one invocation, with no lower layer (a new or replaced Lua-only base), or outside `torito.hook`/`torito.wrap` (including `hook_<Name>`). All C++ hooks allow `original()`, and C++ exceptions inside it rethrow after the callback even if caught via `pcall`.

Callbacks share a 1,000,000 Lua VM instruction budget per call (checked every 1,000), billing nested callers while excluding C++ execution inside `original()`.

## Non-returning and blocking hooks

Context-switching or exiting C++ hooks keep C++ stack cleanup and warn if you alter the return value. Blocking calls (waits, `GetMessage`, standard input) re-enter the hook on wake and re-run code before `original()`, so guard call counters there. Unwinding and re-entrant C++ hooks run post-`original()` code upon returning to Torito, before guest work finishes.

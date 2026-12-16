# Getting started

!!! note
    Start with harmless, reproducible binaries. Read [Security](security.md) before running untrusted code.

## Run the example

Install [dependencies](building.md#dependencies), then build and run from the source root:

```bash
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DTORITO_BUILD_EXAMPLES=ON
cmake --build build --parallel
./build/examples/minimal_runner
```

`examples/minimal_runner.cpp` generates an import-free x64 PE in memory, runs it from a temporary VFS, and prints `RAX`. It needs no Windows DLLs.

## Write a host

Configure callbacks, scripts, and options before `LoadBinary()`:

```cpp
#include <torito/Torito.hpp>

#include <iostream>

int main() {
    torito::EngineConfig config = torito::EngineConfig::Default();
    config.vfsRoot = "/path/to/vfs";   // guest C:\ is /path/to/vfs/C/
    config.maxInstructions = 50'000'000;

    torito::Engine engine(config);
    engine.SetEventCallback([](const torito::Event& event) {
        std::cout << event.description << '\n';
    });

    engine.SetLuaScript(R"(
        torito.wrap("kernel32!CreateFileW", function(proc)
            local path = proc:read_wstring(proc:get_arg(0), 260)
            proc:log("CreateFileW wants " .. path)
            return proc:original()
        end)
    )");

    engine.LoadBinary("C:\\sample.exe");   // <vfsRoot>/C/sample.exe
    engine.Start(10);                      // timeout in seconds
}
```

!!! warning "Hooks need real DLL exports"
    Hooks trigger on exports of DLLs mapped from `vfsRoot`. Copy your licensed DLLs there first ([Windows assets](windows-assets.md)); without `kernel32`, imports stay unresolved and Lua hooks never fire.

## Link an installed build

```bash
cmake --install build --prefix /opt/torito
```

```cmake
cmake_minimum_required(VERSION 3.15)
project(my_host LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 20)

find_package(Torito CONFIG REQUIRED)
add_executable(my_host main.cpp)
target_link_libraries(my_host PRIVATE Torito::Engine)
```

```bash
cmake -S . -B build -DCMAKE_PREFIX_PATH=/opt/torito
cmake --build build
```

See [Hooks overview](hooks/overview.md), [C++ public API](cpp-api.md), and [Configuration](configuration.md).

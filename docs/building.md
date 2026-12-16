# Building and installing

## Dependencies

Torito builds on Linux x86_64 only.

| Dependency | Requirement | Pinned or CI version | Notes |
|---|---|---|---|
| CMake | 3.15 or newer | | Ninja or Makefiles |
| C++ compiler | C++20 with `<format>` and `std::filesystem` | GCC (CI) | |
| Unicorn | 2.0 or newer | 2.1.4 (CI) | pkg-config, or header and library search |
| Capstone | 5.0 or newer | 5.0.7 (CI) | CMake package, pkg-config, or header and library search |
| nlohmann/json | 3.9 or newer | | CMake package or header |
| Lua | 5.4.x | 5.4.6 when fetched | system package, or fetched by CMake |
| sol2 | 3.3 or newer | 3.5.0 when fetched | system package, or fetched by CMake |
| `llvm-pdbutil` | optional | | reads kernel structure offsets from a PDB |
| GoogleTest, Python 3 | optional | | tests and the hook manifest check |

Header or library fallback searches skip version checks, so verify minimums yourself. On Debian or Ubuntu:

```bash
sudo apt install build-essential cmake ninja-build pkg-config \
  libcapstone-dev libunicorn-dev nlohmann-json3-dev liblua5.4-dev
```

!!! note
    If distro packages are below Capstone 5.0 or Unicorn 2.0, build newer ones into a prefix and set `CMAKE_PREFIX_PATH` and `PKG_CONFIG_PATH`.

## Build

```bash
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
```

Outputs `build/libtorito.so` (version 2.3.0, `SOVERSION` 2) and `build/generated/torito/Version.hpp`.

## Options

| Option | Default | Effect |
|---|---|---|
| `TORITO_ALLOW_FETCHCONTENT` | `ON` | Download pinned, hash-checked Lua and sol2 when they are not installed |
| `TORITO_BUILD_TESTS` | `OFF` | GoogleTest suites and the manifest check ([Testing](testing.md)) |
| `TORITO_BUILD_EXAMPLES` | `OFF` | `minimal_runner` |
| `TORITO_ENABLE_ASAN` | `OFF` | AddressSanitizer |
| `TORITO_ENABLE_UBSAN` | `OFF` | UndefinedBehaviorSanitizer |

Offline build with system packages:

```bash
cmake -S . -B build -G Ninja -DTORITO_ALLOW_FETCHCONTENT=OFF
```

Or with local Lua and sol2 trees:

```bash
cmake -S . -B build -G Ninja \
  -DTORITO_ALLOW_FETCHCONTENT=OFF \
  -DFETCHCONTENT_SOURCE_DIR_LUA=/path/to/lua-5.4.6 \
  -DFETCHCONTENT_SOURCE_DIR_SOL2=/path/to/sol2-3.5.0
```

## Install

```bash
cmake --install build --prefix /opt/torito
```

| Path under the prefix | Contents |
|---|---|
| `lib/libtorito.so*` | the library |
| `lib/cmake/Torito/` | `find_package(Torito CONFIG)` files |
| `include/torito/` | public headers |
| `share/torito/hooks/` | the Lua hooks and `manifest.json` |
| `share/torito/kernel_offsets.json` | kernel structure offsets |

License and third-party notices install to the documentation directory; `cpack` produces a `TGZ` archive. Build-tree runs load source `hooks/`, while installed runs use `share/torito/hooks` (override with [`EngineConfig::hooksDirectory`](configuration.md#hooks-and-lua)).

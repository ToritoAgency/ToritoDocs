# Testing

```bash
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Debug -DTORITO_BUILD_TESTS=ON
cmake --build build --parallel
ctest --test-dir build --output-on-failure
```

`tests/fixtures/PeFixtureBuilder.hpp` synthesizes guest binaries in memory, requiring no stored PE files or cross-compiler.

| CTest name | Covers |
|---|---|
| `torito_unit_tests` | Configuration, PE parser, memory and heap, VFS and registry, Lua layers and budget, migrated Lua hooks |
| `torito_integration_tests` | Public API: execution, snapshots, Lua runtime |
| `torito_regression_tests` | Regressions and security isolation |
| `torito_hook_manifest` | `manifest.json` matches the registrations (needs Python 3) |

## Sanitizers and CI

```bash
cmake -S . -B build-asan -G Ninja -DCMAKE_BUILD_TYPE=Debug \
  -DTORITO_BUILD_TESTS=ON -DTORITO_ENABLE_ASAN=ON -DTORITO_ENABLE_UBSAN=ON
cmake --build build-asan -j 4
ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1 \
  ctest --test-dir build-asan --output-on-failure
```

Keep build parallelism low under sanitizers to limit memory usage.

CI runs two GCC jobs on Ubuntu 24.04: Release with tests and examples, and Debug with ASan and UBSan. Clang, other distributions, installed file layouts, and external `find_package` consumers go unchecked. Nothing tests drivers, most of the 1,226 hooks have no tests against real Windows, and migrated Lua hook tests compare against prior emulator output rather than Windows.

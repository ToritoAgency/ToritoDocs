# Contributing

Contributions use GPL-2.0-only. Test with benign, reproducible fixtures; commit no malware, Windows binaries, symbol files, or secrets, and report security bugs [privately](security.md#reporting-a-vulnerability).

Use C++20, 4-space indents, and 120 columns (`.clang-format`, `.clang-tidy`), formatting only changed lines. Exclude third-party types from `include/torito/`, pass `-Wall -Wextra -Wformat=2`, and keep event and category ordinals append-only. Keep Lua bases stateless so C++ owns snapshot state, label stubs plainly, and regenerate `hooks/manifest.json` ([how](hooks/cpp.md#regenerating-the-manifest)).

## Pull requests

1. Focus each PR on one change, describing the problem and behavior difference.
2. Update tests; bug fixes need a regression test failing without the fix.
3. Update *Unreleased* in `CHANGELOG.md`.
4. Pass both CI jobs.

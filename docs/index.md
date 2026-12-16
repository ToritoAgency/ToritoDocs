---
hide:
  - navigation
  - toc
---

<div class="hero" markdown>

# Torito

<img src="assets/hero-title.svg" alt="TORITO" width="600" height="90">
<img src="assets/hero-tagline.svg" alt="Windows binary emulation and instrumentation platform." width="700" height="40">

<p class="hero-links" markdown>
[Get started](getting-started.md) [Hooks](hooks/overview.md) [Limitations](limitations.md)
</p>

</div>

Torito (`libtorito.so`, CMake target `Torito::Engine`) is a C++20 shared library that runs user-mode Windows binaries on Linux x86_64. [Unicorn](https://www.unicorn-engine.org/) emulates the CPU; [layered hooks](hooks/overview.md) intercept Windows API calls so you can edit or wrap them in Lua without rebuilding.

It executes PE32 (x86, including WOW64 syscall transitions) and PE32+ (x86-64) executables and DLLs, emulating threads, virtual memory, heaps, the loader, SEH/VEH, and a virtual file system and registry. The [hook list](hooks/list.md) covers 1,226 user-mode entries: 215 editable Lua bases and 1,011 wrappable C++ bases. Optional callbacks report events, instruction traces, memory dumps, file artifacts, scanner calls, and process-creation requests. You can also take [in-memory snapshots](snapshots.md) while paused and load WDM drivers ([experimental](drivers.md)).

## Scope

Torito has no CLI or GUI. It provides no sandbox: everything runs inside your process ([Security](security.md)). Many hooks are stubs and unhooked exports return 0 ([Limitations](limitations.md)). No Windows files are included, so you [provision DLLs](windows-assets.md) lawfully yourself.

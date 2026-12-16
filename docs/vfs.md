# Prepare the VFS

Torito runs your program against a folder that stands in for the guest's `C:` drive. You fill it with DLLs from your own Windows installation, then run a small program to see that it works.

These steps were run on WSL2 with DLLs from Windows 11 build 26300. Other builds may behave differently.

## Copy the DLLs

From WSL, with Windows mounted at `/mnt/c`:

```bash
VFS=$HOME/torito-vfs
mkdir -p $VFS/C/Windows/System32 $VFS/C/Windows/SysWOW64

for d in ntdll kernelbase kernel32 msvcrt ucrtbase advapi32 sechost rpcrt4 \
         user32 gdi32 win32u shell32 ws2_32 combase ole32; do
    cp /mnt/c/Windows/System32/$d.dll $VFS/C/Windows/System32/$d.dll
    cp /mnt/c/Windows/SysWOW64/$d.dll $VFS/C/Windows/SysWOW64/$d.dll
done
```

`System32` holds the 64-bit DLLs and `SysWOW64` the 32-bit ones. The names are confusing and they are Microsoft's.

On native Linux, copy the same files from a Windows machine. In PowerShell:

```powershell
$names = "ntdll","kernelbase","kernel32","msvcrt","ucrtbase","advapi32","sechost","rpcrt4",
         "user32","gdi32","win32u","shell32","ws2_32","combase","ole32"
foreach ($dir in "System32","SysWOW64") {
    $out = "$HOME\torito-vfs\C\Windows\$dir"
    New-Item -ItemType Directory -Force $out | Out-Null
    foreach ($n in $names) { Copy-Item "$env:SystemRoot\$dir\$n.dll" "$out\$n.dll" }
}
```

The PowerShell version has not been tested.

Do not commit or share these files. They belong to Microsoft.

## Build and install Torito

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=$HOME/torito
cmake --build build -j
cmake --install build
```

The installed library looks for its hooks in `share/torito/hooks` next to itself, so `cmake --install build --prefix <dir>` works too.

## Write a test program

This one needs only `kernel32`, with no C runtime:

```c
// bare.c
#include <windows.h>
void entry(void) {
    static const char msg[] = "hello from Torito\n";
    DWORD written = 0;
    WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), msg, sizeof(msg) - 1, &written, NULL);
    ExitProcess(0);
}
```

```bash
x86_64-w64-mingw32-gcc -O2 -s -nostdlib -Wl,-e,entry -Wl,--subsystem,console \
    -o $VFS/C/bare.exe bare.c -lkernel32
```

For 32-bit, use `i686-w64-mingw32-gcc` and `-Wl,-e,_entry`.

## Write the host

```cpp
// run.cpp
#include <torito/Torito.hpp>
#include <iostream>

int main(int argc, char** argv) {
    if (argc != 4) {
        std::cerr << "usage: run <vfs-root> <guest-path> <hooks-directory>\n";
        return 2;
    }
    try {
        torito::EngineConfig config;
        config.vfsRoot = argv[1];
        config.hooksDirectory = argv[3];
        config.maxInstructions = 50000000;
        torito::Engine engine(config);
        engine.SetEventCallback([](const ToritoEvent& event) {
            std::cout << event.description << "\n";
        });
        engine.LoadBinary(argv[2]);
        engine.Start(30);
        return 0;
    } catch (const std::exception& error) {
        std::cerr << "error: " << error.what() << "\n";
        return 1;
    }
}
```

```bash
g++ -std=c++20 -I$HOME/torito/include run.cpp -L$HOME/torito/lib -ltorito \
    -Wl,-rpath,$HOME/torito/lib -o run
./run $VFS 'C:\bare.exe' $HOME/torito/share/torito/hooks
```

The output is long. Look for these lines:

```text
hello from Torito
Process ... exited with code 0 (0x0)
```

## Run your own file

You don't have to copy programs into the VFS yourself. Build with `-DTORITO_BUILD_EXAMPLES=ON` and use
`run_file`, which drops the file into the guest and runs it:

```bash
./build/examples/run_file $VFS ~/Downloads/tool.exe --dir '%USERPROFILE%\Desktop'
```

Without `--dir` the file goes to `%TEMP%`.

## Programs that use the C runtime

A normal MinGW program with `printf` also runs. Copy `msvcrt.dll` (the loop above does) and compile without `-nostdlib`:

```c
// hello.c
#include <stdio.h>
int main(void) {
    printf("hello from Torito %d\n", 42);
    return 0;
}
```

```bash
x86_64-w64-mingw32-gcc -O2 -s -o $VFS/C/hello.exe hello.c
./run $VFS 'C:\hello.exe' $HOME/torito/share/torito/hooks
```

It exits with code 0. Do not search the output for the whole sentence: without a console, `msvcrt` writes it one byte at a time, so you see a series of one-byte `WriteFile` calls.

## When it fails

| Message | Cause |
|---|---|
| `Lua hooks directory missing` | Wrong `hooksDirectory`, or the hooks were not installed |
| `not found in VFS at ".../System32/..."` | That DLL was not copied |
| `not found in VFS at ".../SysWOW64/..."` | The 32-bit DLLs were not copied |
| `(Unhandled) ...() -> Return value: 0x0` | No hook for that function, so the caller sees failure. [Write one](hooks/writing.md) |
| `Exception 0xC000001D` | The guest used an instruction Unicorn cannot run. AVX is hidden from the guest by default |

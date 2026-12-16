# Limitations

## API fidelity and subsystems

Unhooked exports return 0 and log `(Unhandled)` without running DLL code, and many registered hooks are fixed-value stubs; check [Compatibility](compatibility.md) and the source first. Behavior is largely untested against real Windows. On x86, unknown stack cleanup pops nothing and logs a warning.

Child processes never spawn: `CreateProcess*`, `ShellExecuteEx*`, and related calls fail as unsupported, `WinExec` and `ShellExecuteA` report file not found, NT process-creation calls return `STATUS_NOT_SUPPORTED`, and standard system process names are fakes. Window classes, handles, messages, and hooks are tracked for GUI loops, without rendering (`BitBlt` and `StretchBlt` return `FALSE`).

Host sockets, DNS, and HTTP never run: sockets and HTTP handles are simulated, `DnsQuery*` returns name not found, and `networkFakeResponsesEnabled` toggles offline read replies. Random bytes and base64/hex helpers work, whereas many cipher, hash, and key hooks are placeholders where decryption may copy input; expect no valid cryptography. COM/WinRT activation, JavaScript, and VBA runtimes are absent, and `AmsiScanBuffer` logs buffers and reports clean.

## Platform and non-goals

Torito supports Linux x86_64 hosts and x86/x86-64 guests only (no ARM). [Drivers](drivers.md) are experimental, [Snapshots](snapshots.md) stay in memory without Lua state, and Lua enforces an instruction budget with no memory cap.

Non-goals: CLI or GUI front ends, replacing Unicorn, other host platforms, full Windows compatibility or API count padding, C ABIs or extra bindings without a concrete need, and malware containment ([Security](security.md)).

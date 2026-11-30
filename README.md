# Double Shot 1.0.0

<p align="center"><img src="assets/DoubleShot.png" alt="Double Shot" width="160"></p>

A Windows x64 handheld companion for CemuX, AzaharX and melonDSX.

## Connect

1. Extract the entire Windows package on the handheld and open `Double Shot.exe`.
2. On the PC, open **File > Double Shot Setup** in the desired emulator.
3. Choose that emulator's tab in Double Shot and enter the displayed PC address and pairing code.
4. Connect, then use the emulator's normal input configuration to map the remote controller.

Use one emulator host at a time. Hosts share a connection port. Allow the apps
through the firewall on your trusted network. Connections are remembered
separately for each emulator. No imported connection file is required.

## Main Features

- Second-screen video and audio; PC secondary-screen handoff and restoration.
- Configurable buttons, sticks, D-pad, touch, motion and adjustable rumble.
- Microphone and live camera routing, subject to device/Windows permissions.
- Optional on-screen HOME and a compact touchscreen menu with remembered options.
- Native HOME/manual display where supported and your own system files are present.
- Virtual amiibo, Skylanders, Disney Infinity and LEGO Dimensions where the host supports them.
- Multi-slot portals, placement/movement/removal and supported automatic figure-file write-back.
- Per-emulator saved connections and automatic reconnect.

Use Handheld Companion's virtual controller if appropriate for your device.
Desktop mouse/keyboard mode is not a replacement for a joystick device.
CemuX streaming requires its supported Vulkan capture path. melonDSX camera
routing requires DSi mode; physical DSi camera acceptance testing is still pending.
Skylanders retains its portal-active removal restriction. LEGO Dimensions is
CemuX-only. Native HOME is not available on DS. Camera/motion/rumble support also
depends on the device and game. No zero-latency or universal-game claim is made.

## Privacy and Data

The release contains no personal settings, saved pairing records, live connection credentials,
logs, saves, games, figure dumps, console keys or system files. Synthetic
diagnostic fixtures use only loopback addresses and public dummy test codes;
they are not saved user credentials or connection defaults.
Pairing is saved locally using Windows data protection when the user connects.
The legacy local settings-folder name is retained for compatibility with earlier
receivers. Installing this package does not erase or replace an existing profile.

This is the Windows handheld receiver only. No physical GamePad dongle worker,
radio firmware or experimental hardware implementation is included.

## Build

Requires Windows x64, PowerShell 7.2+, Visual Studio 2022 C++/Windows SDK tools,
and SDL2 2.32.10 development headers/runtime, matching the accepted receiver.

```powershell
./Build-DoubleShot.ps1 -SDL2IncludeDirectory '<SDL2 SDK>/include' -SDL2Runtime '<SDL2 SDK>/lib/x64/SDL2.dll' -BuildAudioTest
./Test-DoubleShot.ps1 -RuntimeDirectory './build'
```

The build maps source paths to neutral build paths and uses a deterministic link.
Do not ship the build directory wholesale: it also contains objects and test tools.
The corresponding-source archive contains the receiver, required headers, icon,
resource definition, build/test scripts and licenses. No emulator host source or
unrelated experimental code is required to build this receiver.

## License

Receiver source: GPL-2.0-only. See `LICENSE.txt` and retained SPDX notices.
SDL2 runtime: zlib license, included as `LICENSE-SDL2.txt`.
See `THIRD-PARTY-NOTICES.txt` for dependencies and protocol references.

# Delivery audit

## Available evidence

| Requirement | Evidence | Status |
| --- | --- | --- |
| System alarms, one-time and weekly | AlarmStore.swift uses AlarmManager and relative schedules | Source present, device unverified |
| Authorization | Runtime request and NSAlarmKitUsageDescription | Source present, device unverified |
| Snooze | AlarmControlIntent and countdown configuration, widget controls | Source present, device unverified |
| Local import | AVAudioFile conversion and original track storage | Source present, format testing pending |
| Full-song playback | Manual local and MusicKit playback | Source present, device unverified |
| Apple Music | Search, selection, authorization and playback paths | Source present, account testing pending |
| Rust | Calculation crate, C header and static libraries for device and simulators | Cross-compiled on Windows, Mach-O architectures checked; Xcode linking unverified |
| Swift tests | XCTest target and scheme | Present, not run |
| Xcode project | OpenStep syntax and reference graph checked | Static checks passed, Xcode unverified |
| App icon | 1024 x 1024 RGB PNG and asset catalog | Image structure checked |
| Research | FULL_SONG_PLAYBACK_RESEARCH.md | Documentation review only |
| ESign | INSTALL_ESIGN.md | Guide present, installation unverified |
| Website | site/index.html and site/install.html | Static files present |
| IPA | build-macos.sh and manual GitHub Actions workflow | No IPA built |

## External requirements

The current Windows environment has no Xcode or iOS SDK. Swift parsing does
not validate types, linking, deployment or system behavior. Run the macOS build
and simulator tests using Xcode 26 or later. The optional workflow can do this
on a user-owned GitHub repository with macOS Actions access.

After a successful build, sign the app and widget using valid provisioning
for the intended device. Follow DEVICE_TEST_CHECKLIST.md on an iOS 26 device.
The alarm is not verified for dependable wake-up use until those tests pass.

The Swift app is configured to call the Rust C ABI. Verify the link and
execution in Xcode. Rebuild libraries with build-rust.sh after changing Rust.

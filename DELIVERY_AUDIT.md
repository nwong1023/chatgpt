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
| Rust | Calculation crate, C header and static libraries for device and simulators | Cross-compiled and linked by Xcode |
| Swift tests | XCTest target and scheme | Passed on macOS simulator |
| Xcode project | OpenStep syntax, reference graph and Xcode build | Xcode 26.6 simulator and device builds passed |
| App icon | 1024 x 1024 RGB PNG and asset catalog | Image structure checked |
| Research | FULL_SONG_PLAYBACK_RESEARCH.md | Documentation review only |
| ESign | INSTALL_ESIGN.md | Guide present, installation unverified |
| Website | site/index.html and site/install.html | Static files present |
| IPA | MusicAlarm-unsigned.ipa | Built and inspected, arm64 iOS app and widget, unsigned |

## External requirements

GitHub Actions run 50728633017 completed successfully on macOS with Xcode 26.6.
The downloaded IPA passed ZIP, plist and Mach-O structure checks. It has no
code signature. The build is at
https://github.com/nwong1023/chatgpt/actions/runs/50728633017.

After a successful build, sign the app and widget using valid provisioning
for the intended device. Follow DEVICE_TEST_CHECKLIST.md on an iOS 26 device.
The alarm is not verified for dependable wake-up use until those tests pass.

The Swift app linked against the Rust C ABI in the successful Xcode build.
Rebuild libraries with build-rust.sh after changing Rust.

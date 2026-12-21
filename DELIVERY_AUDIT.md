# Delivery audit — 1.1.0

GitHub Actions run [50804388081](https://github.com/nwong1023/chatgpt/actions/runs/50804388081) completed successfully on macOS with Xcode 26.2. It ran Rust and iOS simulator tests and built the unsigned device IPA.

The IPA passed ZIP, plist and Mach-O checks. It contains an arm64 iOS app and widget. It is unsigned.

SHA-256: F62D81082BCF1D269505C9F49F168FADDA32C393869402BA9077E7E9846FD9B7

## Changes

- English and Simplified Chinese selection in Settings.
- Video import from Photos or Files, with audio extraction for alarm sounds.
- Purpose and notes saved with each alarm.
- HTTPS update feed checks, update downloads and sharing to a signing tool.

## Remaining verification

Physical-device installation, alarm delivery, imported sounds, MusicKit playback and update installation remain unverified. A trusted HTTPS update feed must be configured for update checks. See UPDATE_GUIDE.md and INSTALL_ESIGN.md. Test alarms on the device before relying on them.

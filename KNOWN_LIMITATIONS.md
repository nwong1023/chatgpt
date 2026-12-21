# Known limitations

- iOS 26 or later is required.
- No iOS compilation or physical-device testing has been performed.
- AlarmKit controls system sound duration and playback. Imported alarm sounds are capped at 25 seconds. Supported formats and actual behavior need device verification.
- Full local songs and Apple Music playback require explicit user action. Automatic full-song startup from a suspended or terminated app is not guaranteed.
- Apple Music availability depends on authorization, subscription and region.
- Rust static libraries were cross-compiled for iOS. The C binding is configured in Xcode, but Swift linking and execution remain unverified.
- The download page has no IPA link until a verified artifact exists.
- The example bundle identifiers must be replaced for signing.

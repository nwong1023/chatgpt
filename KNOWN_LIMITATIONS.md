# Known limitations

- iOS 26 or later is required.
- Xcode 26.6 compilation and simulator tests passed. Physical-device testing and signing remain unverified.
- AlarmKit controls system sound duration and playback. Imported alarm sounds are capped at 25 seconds. Supported formats and actual behavior need device verification.
- Full local songs and Apple Music playback require explicit user action. Automatic full-song startup from a suspended or terminated app is not guaranteed.
- Apple Music availability depends on authorization, subscription and region.
- Rust static libraries were cross-compiled for iOS and linked by Xcode. Physical-device execution remains unverified.
- The download page has no public IPA link. The cloud artifact is unsigned.
- The example bundle identifiers must be replaced for signing.

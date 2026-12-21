# Music Alarm

An iOS 26 SwiftUI alarm app using AlarmKit. The Xcode project includes the app, a Live Activity widget extension and XCTest tests.

## Build on a Mac

1. Install Xcode 26 or later and its iOS SDK.
2. Open MusicAlarm.xcodeproj. Select the MusicAlarm scheme.
3. In Signing & Capabilities, choose your team. Replace the example bundle identifiers with unique identifiers, including the widget identifier prefix.
4. Select an iOS 26 device and build. Grant alarm permission when prompted.
5. Run Product > Test. Use a physical device to verify sound, lock-screen alerts and snooze.

From Terminal, list available destinations with `xcodebuild -project MusicAlarm.xcodeproj -scheme MusicAlarm -showdestinations`. Build with `xcodebuild -project MusicAlarm.xcodeproj -scheme MusicAlarm -destination 'generic/platform=iOS' build`.

To attempt an unsigned device IPA on a Mac, run `bash build-macos.sh`.
The script checks for the app and embedded widget before packaging.
It requires Xcode on macOS. The cloud build uses Xcode 26.2.
Use DEVICE_TEST_CHECKLIST.md for acceptance testing.

## Optional GitHub Actions build

If you place the contents of this folder at the root of your own GitHub
repository, the manual `Build Music Alarm` workflow can run on a macOS 15
runner. It runs Rust and simulator tests, builds an unsigned device IPA and
uploads it as a workflow artifact. See DELIVERY_AUDIT.md for the verified run.
It requires a GitHub account with macOS Actions access and may incur charges.
The IPA still needs valid signing for installation. Device testing remains
necessary.

## Usage

Add an alarm, choose its time, optional weekdays and sound, then save. With no weekdays selected, the next occurrence is scheduled once. Import a local audio file to retain the full track and create a short alarm sound. Select that sound in the editor. You can also select an Apple Music song for manual full-song playback. Tap the play icon beside an alarm to play its associated song. Apple Music search and playback require authorization and may require a subscription.

## Architecture

AlarmStore owns scheduling, persistence, import and local playback. AlarmKit owns system alert delivery. Shared metadata connects the app to the widget. AlarmRules calls the Rust library through a C bridging header. The app uses Rust for input validation and weekday masks.

Run Rust tests with `cargo test --manifest-path rust/Cargo.toml`. Prebuilt
static libraries are supplied for iOS arm64 and arm64/x86_64 simulators.
They were cross-compiled on Windows. The Xcode project is configured to link
them. To rebuild after Rust changes, install Rust with rustup and run
`bash build-rust.sh` on macOS. The cloud Xcode build linked the Swift app
against the supplied Rust library.

An optional syntax and project-reference check can run with
`cargo run --manifest-path tools/syntax-check/Cargo.toml -- .` from this directory.
It uses Tree-sitter to parse Swift and checks OpenStep project references.
It cannot type-check Apple APIs or replace Xcode.

## Verification status

The macOS cloud build passed simulator tests and produced an unsigned device
IPA with Xcode 26.2. Physical-device behavior, signing, MusicKit playback and
custom sound compatibility remain unverified. See INSTALL_ESIGN.md and
FULL_SONG_PLAYBACK_RESEARCH.md.

The Rust unit tests passed on Windows using Rust 1.100.1. The PowerShell
structure check passed for source references, plist XML and scheme target IDs.
Run `./verify-structure.ps1` on Windows to repeat that check. It does not validate
Swift compilation or Xcode project semantics.

The optional syntax checker also parsed all Swift files and checked the
OpenStep project reference graph on Windows. These checks do not establish
that the code type-checks against Apple's SDK.

## Version 1.1.0

Settings supports English and Simplified Chinese. Import videos from Photos or Files to extract audio, then select the imported sound in an alarm. Each alarm can include purpose notes. See UPDATE_GUIDE.md for the HTTPS update feed and signing requirements.


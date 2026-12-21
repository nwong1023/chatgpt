# ESign installation

An IPA must first be built on macOS using Xcode 26 or later. Open the project, set a unique app bundle identifier and the matching widget prefix, and select a development team. Archive the app with a generic iOS device destination.

Use Xcode Organizer to export an appropriately signed IPA with a provisioning profile valid for the intended device and distribution method. If using ESign to re-sign, import an IPA containing Payload/MusicAlarm.app and its PlugIns/MusicAlarmWidget.appex. Use a valid certificate and matching provisioning profiles for both identifiers. Verify the widget is signed as well.

ESign availability and installation depend on the device, certificate trust, provisioning and applicable Apple capabilities. Re-signing cannot grant unavailable entitlements. The app requires AlarmKit authorization at runtime and audio background mode for continued local playback. Apple Music access also depends on account and platform configuration.

After installation, grant alarm permission and schedule a short test alarm. Lock the device and verify alert, sound and snooze. Repeat after closing the app and after reboot. Keep a separate reliable alarm until these tests pass.

For automatic MusicKit developer tokens, enable MusicKit under App Services
for the app's explicit App ID in the Apple Developer account. Apple documents
this as an App Service. Do not add a fabricated MusicKit entitlement.
See https://developer.apple.com/help/account/services/musickit/.

The macOS cloud build produced an unsigned IPA. It requires valid signing
for the app and embedded widget. Installation has not been tested on a device.

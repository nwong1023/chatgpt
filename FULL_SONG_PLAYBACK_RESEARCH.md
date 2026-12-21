# Full-song playback research

## Supported approach

AlarmKit schedules system alarms on iOS 26 and later, with user authorization. It accepts a named sound in the main app bundle or the app's Library/Sounds directory. System scheduling is the appropriate foundation for lock-screen alerts. The system controls alert playback.

Apple describes named sounds but the reviewed AlarmKit documentation does not establish arbitrary full-song duration or a comprehensive format list. Legacy notification documentation specifies a 30-second limit, which must not be assumed to be an AlarmKit guarantee. Use short, locally prepared audio and verify format and duration on devices. Do not promise full-song playback through AlarmKit.

## Application playback

AVAudioPlayer or AVPlayer can play accessible local audio while the application executes. Background audio mode can allow an already playing audio session to continue under lock or in the background. It does not grant a general scheduled execution mechanism. A suspended app cannot reliably start playback at an arbitrary time. A force-quit app cannot be relied upon to launch itself. System alarm scheduling remains separate from application playback. Verify behavior on physical devices, including after force quit and reboot.

## Apple Music

Separate authorization, catalog search, selection and playback. ApplicationMusicPlayer supports continuing playback with background audio mode. SystemMusicPlayer controls the Music app and can continue existing playback independently. Neither provides a documented guarantee of starting a selected song at an alarm time while the app is suspended or terminated. Subscription, storefront and authorization may affect playback. Never extract protected audio.

## Recommended fallback

Schedule a system alarm with an available short local sound. Offer an explicit action to open the app and start full-song playback when the user chooses. Explain this limitation in the interface. Test system alerts independently from full-song playback.

## Sources

- [Apple AlarmKit scheduling](https://developer.apple.com/documentation/AlarmKit/scheduling-an-alarm-with-alarmkit)
- [Apple WWDC25 AlarmKit session](https://developer.apple.com/videos/play/wwdc2025/230/)
- [Apple ApplicationMusicPlayer](https://developer.apple.com/documentation/musickit/applicationmusicplayer)
- [Apple MusicKit integration session](https://developer.apple.com/videos/play/wwdc2026/254/)
- [Legacy notification sound limits](https://developer.apple.com/documentation/uikit/uilocalnotification/soundname)

## Verification status

Research is based on published Apple documentation. This Windows environment has no Xcode or iOS device available. No compilation or device playback validation has been performed.

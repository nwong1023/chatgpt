# Device verification checklist

Use an iOS 26 or later physical device. Record device model, OS version, build
identifier and results for each test. These tests have not been run.

1. Deny alarm authorization. Confirm the app reports failure and schedules nothing.
2. Grant authorization. Schedule a one-time alarm two minutes ahead.
3. Lock the device. Confirm the system alert and audible sound at the chosen time.
4. Snooze. Confirm the alert returns after nine minutes, then stop it.
5. Confirm the one-time alarm becomes disabled in the app after stopping.
6. Schedule a weekly alarm for the current weekday and verify its next occurrence.
7. Edit, disable, re-enable and delete an alarm. Check system state each time.
8. Import a non-DRM local audio file. Preview it, select its short sound and
   verify the alert uses it. Verify manual full-track playback separately.
9. Test alert delivery with the app in the background and after force quit.
10. Repeat after reboot and first unlock. Check silent mode and Focus behavior.
11. Authorize Apple Music, search, select and play a song. Repeat with access
    denied and with an unavailable subscription or network connection.
12. Verify widget and Dynamic Island countdown presentation where supported.
13. Export and sign the app and widget for the intended device. Install via
    the intended method and repeat the alert tests.

Record failures before relying on this app for waking up.

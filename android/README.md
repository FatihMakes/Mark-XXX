# JARVIS Android companion

This is an Android companion for the existing JARVIS desktop application. It
opens the **existing Remote Dashboard** inside an Android WebView; it does not
replace the Python/PyQt desktop engine or alter the dashboard's existing UI or
features.

## Connect

1. Start JARVIS on the computer and open its **REMOTE CONTROL** panel.
2. Make sure the phone and computer are on the same trusted Wi-Fi network.
3. Read the secure HTTPS URL shown by JARVIS (or scan its existing QR code
   with the phone camera/browser).
4. Open the JARVIS Android app and enter that URL, including its port
   (normally `https://COMPUTER-LAN-IP:8001`).
5. On first connection, compare the certificate fingerprint shown by Android
   with the certificate fingerprint on the trusted computer. Continue only
   when you know it is your own JARVIS server. The app remembers that exact
   certificate fingerprint for that host; a changed certificate triggers a
   new confirmation.

The dashboard's own login, pairing, command encryption, WebSocket, and phone
microphone flow remain responsible for authentication and assistant features.

## Build

Open the `android/` folder in Android Studio (JDK 17; Android SDK platform 35)
and let Gradle sync. Then choose **Build > Build Bundle(s) / APK(s) > Build
APK(s)**. The APK is produced under
`android/app/build/outputs/apk/debug/`.

Alternatively, from the `android/` folder with Gradle installed:

```sh
gradle assembleDebug
```

## Important scope

- The desktop Python process must remain running; this APK is a phone client,
  not a port of the desktop assistant engine.
- The phone must be able to reach the computer on the same network. The
  existing dashboard's TLS and pairing requirements are retained.
- Camera/microphone access is requested only when the dashboard asks for it.
- This initial wrapper has not been built or tested on a physical Android
  device in this repository workflow. Verify the APK on a device before
  distributing it.

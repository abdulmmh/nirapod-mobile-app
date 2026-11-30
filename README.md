# Nirapod Flutter

Android taxpayer client for the Nirapod Spring Boot API.

| Android flavor | Backend | Run |
| --- | --- | --- |
| `live` (default) | Render API | `flutter run --flavor live` |
| `local` | Spring Boot on the emulator host, port 8080 | `flutter run --flavor local` |

For a physical phone, start the backend on your PC, connect both devices to the same LAN and use the PC's address. Replace the example address in the following command.

```sh
flutter run --flavor local --dart-define=LOCAL_API_ORIGIN=http://192.168.1.20:8080
```

The two variants have separate application IDs and session storage. Quick Sign In offers Nadia Rahman, Tanvir Hasan and Farhan Kabir. The live app fills an empty password field from the web app's public settings when the API URLs match. Otherwise enter the account password for the selected backend.

Run `flutter test` for the app and API regression tests. Build an installable preview with `flutter build apk --debug --flavor live` or `flutter build apk --debug --flavor local`.

For a signed release, configure `ANDROID_KEYSTORE_PATH`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD` in your build environment and run `flutter build appbundle --release --flavor live`.

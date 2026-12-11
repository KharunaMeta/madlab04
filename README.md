# StyleTS — CSS3344 Lab 04

A complete Flutter implementation of the Lab 04 StyleTS wardrobe. It supports local accounts, seven aesthetics, real camera capture, JPEG BLOB storage in SQLite, a full-screen zoomable outfit viewer, four offline sample outfits, and encrypted light/dark theme persistence.

The supplied samples are original illustrations created for this project. No network connection, account service, or downloaded image is needed to browse them.

## Requirements

- Flutter **3.47.8 or newer**; this project was checked with **3.47.8**.
- Dart **3.13.7 or newer, below 4.0**; this project was checked with **3.13.7**.
- Android SDK with platform 36 and a Java 17 JDK. Android Studio's bundled JDK is suitable.
- Android 7.0 / API 24 or newer on the target device.

Do not lower `environment.sdk` in `pubspec.yaml` to accommodate an older Flutter installation; upgrade Flutter instead.

## Quick start on Windows

Open PowerShell in the extracted `style_ts` directory:

```powershell
flutter --version
flutter doctor
flutter doctor --android-licenses
flutter pub get
flutter analyze
flutter test -j 1 -r expanded
flutter devices
flutter run -d <device-id>
```

The first dependency resolution and Gradle build require internet access. After that, the app and its samples run offline.

For a physical 64-bit Android phone, build an installable release APK:

```powershell
flutter build apk --release --target-platform android-arm64
```

Output:

```text
build\app\outputs\flutter-apk\app-release.apk
```

To install it through USB:

```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

### Android Studio

1. Use **File > Open** and select the project root containing `pubspec.yaml`.
2. Install the Flutter and Dart plugins if prompted, then select your Flutter SDK.
3. Run **Flutter Pub Get**.
4. Select an Android device in the device menu.
5. Press **Run**. Stop and restart the app after native plugin changes; hot reload does not install native code.

### VS Code

1. Install the Flutter extension, which also installs Dart support.
2. Open the project root and allow **pub get** to run.
3. Select an Android device in the lower-right device selector.
4. Press **F5**, or run `flutter run` in the integrated terminal.

## Physical Android phone setup

1. On the phone, open **Settings > About phone** and tap **Build number** seven times.
2. In **Developer options**, enable **USB debugging**.
3. Connect the phone by USB, choose file transfer if requested, and accept the RSA debugging prompt.
4. Verify the connection:

   ```powershell
   adb devices
   flutter devices
   flutter run -d <phone-id>
   ```

5. When StyleTS requests camera access, choose **While using the app** and take a real photo.

A phone gives the most reliable camera, lifecycle, performance, and Android Keystore verification.

## Lightweight emulator for 8 GB RAM

A real phone is preferable on the stated Ryzen 7 / 8 GB laptop. If an emulator is necessary:

1. In Android Studio **Device Manager**, create a **Pixel 7**, Android 14 / **API 34**, x86_64 image.
2. In advanced settings, start with **1536 MB RAM**, **2 CPU cores**, and approximately **3–4 GB internal storage**.
3. Enable a front/back emulated camera so the camera screen can be exercised.
4. Enable AMD SVM/virtualization in firmware and use hardware acceleration where available. Software graphics are a fallback, not the fastest option.
5. Close browsers and other emulators, keep the emulator open between runs, and use one test job:

   ```powershell
   flutter emulators
   flutter emulators --launch <emulator-id>
   flutter devices
   flutter run -d emulator-5554
   ```

The included `android/gradle.properties` limits Gradle to a 1536 MB heap and disables the daemon and parallel builds to reduce peak memory use.

## Offline samples

On the login screen, tap **Preview 4 sample outfits**. The demo account is:

```text
Email:    demo@test.com
Password: secret1
```

The four samples appear under the Rock Punk wardrobe and are visibly labelled **SAMPLE**. Their source assets are in:

```text
assets/samples/friday_gig.jpg
assets/samples/friday_gig_thumb.jpg
assets/samples/studded_denim.jpg
assets/samples/studded_denim_thumb.jpg
assets/samples/band_tee_chains.jpg
assets/samples/band_tee_chains_thumb.jpg
assets/samples/tartan_boots.jpg
assets/samples/tartan_boots_thumb.jpg
```

Seeding is transactional and idempotent. A database marker plus unique sample keys prevent duplicate insertion, and user-created rows are not replaced. Once seeded, deleted samples do not reappear on every launch.

## Performance design

- `runApp` is called immediately; database/theme initialization has a branded loading state.
- Login hashing and image decoding/orientation/resizing/JPEG encoding run through Flutter background workers.
- Camera file reads, SQLite operations, asset loading, and secure-storage writes are asynchronous.
- Wardrobe queries load metadata and 420-pixel thumbnails, not every original photo BLOB.
- The original JPEG is fetched only when an outfit is opened.
- The wardrobe uses lazy sliver rows, a bounded scroll cache, repaint boundaries, and decode-size hints.
- Flutter's decoded image cache is limited to 96 images and 32 MB.
- Theme changes update immediately while encrypted persistence finishes asynchronously.
- Only small original sample assets and required plugins are bundled.

## Lab requirement checklist

| PDF requirement | Implementation |
| --- | --- |
| Flutter/Dart versions and application ID | Flutter 3.47.8, Dart 3.13.7, `com.example.style_ts`, `minSdk 24` |
| One project for Android and Windows | Android runner plus retained Windows runner; platform-selected SQLite engine |
| Login and sign up | Validation, safe error messages, password visibility, busy state |
| Password storage | Per-user random salt and 10,000-round SHA-256 hash; no plaintext passwords |
| Seven aesthetics and accent theme | Grunge, Indie, Rock Punk, Soft Boy, Y2K, Dark Academia, Streetwear |
| One shared theme file | `lib/theme.dart`; Material 3 light/dark themes and shared widgets |
| Android Back behavior | `PopScope` returns from wardrobe to aesthetic selection |
| Real camera | Official `camera` plugin, permission/error handling, switching, shutter, lifecycle release/restart |
| New fit workflow | Capture/retake, title and notes, validation, processing/saving states |
| SQLite persistence | Users/outfits, foreign keys, migrations, indexes, parameterized queries, ownership-safe deletion |
| JPEG BLOB | Original and thumbnail BLOB columns; full image loaded only for viewer |
| Outfit viewer | Hero transition, zoom, notes, Keep it, confirmed Delete |
| Secure theme preference | `app_theme_mode` = `dark`/`light` through `flutter_secure_storage`; Android Keystore-backed encryption |
| Required database tests | `test/db_test.dart`: three required groups |
| Required UI tests | `test/ui_test.dart`: eight phone/desktop layout tests |
| Additional regression coverage | Offline sample idempotency and end-to-end wardrobe/viewer/delete workflow |

## Verification results

Host-side verification completed with Flutter 3.47.8 / Dart 3.13.7:

```text
flutter analyze
No issues found!

flutter test -j 1 -r expanded
00:29 +13: All tests passed!
```

The 13 tests comprise all 11 PDF-required tests plus two additional sample/workflow tests. The extra tests verify JPEG headers, smaller thumbnails, no duplicate seeding, preservation of user entries, scrolling, opening an outfit, and confirmed deletion.

Android packaging verification also succeeded for the supplied **x86-64 debug emulator APK**: Gradle assembled it, its signature was verified, and package inspection confirmed `com.example.style_ts`, application label `StyleTS`, `minSdk 24`, target/compile SDK 36, the x86-64 Flutter/SQLite libraries, and all eight bundled sample assets. This APK is intended for an x86-64 emulator, not a normal ARM64 phone; build the phone APK with the release command above.

An Android 14 x86-64 emulator image was installed and an AVD created, but the build environment restarted under memory pressure before the emulator could launch. Therefore **no Android runtime, real-camera, permission/lifecycle, relaunch-persistence, or Logcat/ANR pass is claimed**. Complete the checks below on your laptop or phone. Host tests and APK packaging do not prove those device behaviors.

## Manual Android and performance checks

Run these on the target Android device, especially before submission:

1. **Cold launch:** force-stop StyleTS, relaunch, and confirm the loading state reaches login without freezing.
2. **Offline samples:** enable airplane mode, tap **Preview 4 sample outfits**, and confirm four sample images and titles.
3. **Repeated View scrolling:** open/close View several times and scroll repeatedly through the wardrobe.
4. **Capture:** tap **New fit**, take a just-taken photo, retake once, then save and reopen it.
5. **Permission denial:** deny camera access and confirm a readable error/retry path; re-enable it in Android Settings.
6. **Lifecycle:** while the camera preview is visible, background and resume the app; confirm the preview restarts.
7. **Delete:** delete an outfit, confirm the count changes immediately, relaunch, and verify it stays deleted.
8. **Persistence:** create an outfit, toggle light/dark, force-stop/relaunch, and verify both the outfit and theme remain.
9. **User isolation:** sign in as another account and confirm it cannot see or delete the first account's outfits.

Capture Logcat while repeating steps 1–8:

```powershell
adb logcat -c
# Exercise the app, then:
adb logcat -d -v threadtime > style_ts_logcat.txt
Select-String -Path style_ts_logcat.txt -Pattern 'ANR in|Input dispatching timed out|FATAL EXCEPTION'
```

No matches for those ANR/crash patterns is the expected result. `Skipped frames` messages can be useful performance warnings but are not, by themselves, ANRs.

For frame rendering detail, use Flutter DevTools Performance on a profile build:

```powershell
flutter run --profile -d <device-id>
flutter pub global activate devtools
flutter pub global run devtools
```

## Android database inspection

Run a **debug** build first. In PowerShell:

```powershell
cmd /c "adb exec-out run-as com.example.style_ts cat databases/styles.db > styles_android.db"
```

Open `styles_android.db` in DB Browser for SQLite and run:

```sql
SELECT u.email, o.title, o.category,
       length(o.image) AS bytes,
       hex(substr(o.image, 1, 4)) AS start
FROM outfits o
JOIN users u ON u.id = o.user_id;
```

The `start` value should begin with `FFD8FF`, demonstrating that the stored BLOB is a JPEG. `run-as` works only for debuggable builds. For a release build, use Android Studio **App Inspection > Database Inspector** instead.

Optional additional checks:

```sql
PRAGMA foreign_keys;
SELECT email, length(password_hash), length(salt) FROM users;
SELECT sample_key, length(image), length(thumbnail)
FROM outfits WHERE sample_key IS NOT NULL;
```

Do not submit a pulled `.db` file as source code; submit the query screenshot required by the PDF.

## Submission evidence

The PDF requires a public GitHub source link and one PDF containing clear Android-emulator screenshots and the GitHub link. Include:

- Login and sign-up screens.
- Aesthetic selection and accent changes.
- Wardrobe/View with at least four outfits; the four bundled samples satisfy this count.
- Real camera screen.
- New fit sheet containing a **photo just taken in that camera session**.
- Full-screen outfit viewer and delete confirmation.
- Database query output with owner email, title, category, BLOB length, and `FFD8FF…` JPEG header.
- Code snippets for SQLite BLOB storage, Android Keystore theme persistence, and camera integration.
- Terminal output showing all tests passing.

**Personal-photo requirement:** the PDF does not require a personal wardrobe or a photo of yourself. It does require evidence of a real camera screen and a just-taken cover photo. An appropriate object/scene photo taken during the demonstrated camera session satisfies that workflow; bundled illustrations do not replace it.

Exclude `.dart_tool/`, `build/`, `.idea/`, local `.db` files, crash logs, keystores, and machine-specific `android/local.properties` from the public source upload.

## Project map

```text
lib/
  main.dart               startup, routing, theme state, cache limits
  models.dart             users, outfits, previews, seven aesthetics
  database.dart           SQLite, authentication, preview/full-photo queries
  theme.dart              shared light/dark Material 3 design
  theme_prefs.dart        encrypted theme preference
  auth_screen.dart        login/sign-up and sample entry
  aesthetic_screen.dart   aesthetic selection
  wardrobe_screen.dart    lazy wardrobe and Android Back handling
  add_outfit_sheet.dart   photo processing and save workflow
  camera_screen.dart      real camera and lifecycle handling
  outfit_view_page.dart   full image, zoom, and deletion
  image_service.dart      background-safe photo transform worker
  sample_data.dart        one-time offline sample seeding
assets/samples/           four JPEG illustrations plus thumbnails
test/
  db_test.dart            required database tests
  ui_test.dart            required phone/desktop layout tests
  sample_test.dart        sample integrity/idempotency regression
  wardrobe_test.dart      end-to-end wardrobe regression
```

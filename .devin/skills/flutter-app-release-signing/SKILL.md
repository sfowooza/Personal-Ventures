---
name: flutter-app-release-signing
description: Releasing and signing this Flutter app (Ventures/Inome) for Android — launcher icons from ventures.png, keystore setup, build.gradle signing config, version bump in pubspec.yaml, signed app bundle (aab) build, and the install/run workflow. Use when preparing a release, bumping the version, regenerating icons, or building a signed bundle. Triggers on release, signing, app bundle, aab, keystore, launcher icons, version bump, or play store upload for this app.
---

# Flutter App Release & Signing (Ventures/Inome)

Patterns from releasing this app. Targets Android (iOS is disabled in `pubspec.yaml`).

## Key Rules

### Launcher icons (CRITICAL)
- Source image: `assets/ventures.png`.
- Config in `pubspec.yaml` under `flutter_launcher_icons`:
  ```yaml
  flutter_launcher_icons:
    android: true
    ios: false
    image_path: assets/ventures.png
    adaptive_icon_background: "#ffffff"
    adaptive_icon_foreground: assets/ventures.png
    remove_alpha_ios: true
    remove_alpha_android: true
  ```
- Regenerate after changing the icon: `dart run flutter_launcher_icons`.
- Remove duplicate `ic_launcher.xml` files from `android/app/src/main/res/mipmap-*` if regeneration creates conflicts.

### Version bump (HIGH)
- Version lives in `pubspec.yaml`: `version: 1.0.1+7` (`MAJOR.MINOR.PATCH+BUILD`).
- Bump BOTH the version string and the build number for every release.
- The build number (`+7`) must always increase for the Play Store to accept the upload.

### Keystore & signing config (CRITICAL)
1. Generate a keystore (ONCE — keep it forever; losing it means you can't update the app):
   ```bash
   keytool -genkey -v -keystore ~/keystore/ventures-release.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias ventures
   ```
2. Store passwords in `android/key.properties` (NOT in git — it's in `.gitignore`):
   ```properties
   storePassword=***
   keyPassword=***
   keyAlias=ventures
   storeFile=/home/avodahdevops/keystore/ventures-release.jks
   ```
3. In `android/app/build.gradle`, load `key.properties` and wire the `signingConfigs.release`:
   ```groovy
   def keystoreProperties = new Properties()
   def keystorePropertiesFile = rootProject.file('key.properties')
   if (keystorePropertiesFile.exists()) {
       keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
   }
   android {
       signingConfigs {
           release {
               keyAlias keystoreProperties['keyAlias']
               keyPassword keystoreProperties['keyPassword']
               storeFile file(keystoreProperties['storeFile'])
               storePassword keystoreProperties['storePassword']
           }
       }
       buildTypes {
           release {
               signingConfig signingConfigs.release
               minifyEnabled true
               shrinkResources true
               proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
           }
       }
   }
   ```

### Build a signed app bundle (HIGH)
```bash
flutter clean
flutter pub get
flutter build appbundle --release
```
- Output: `build/app/outputs/bundle/release/app-release.aab`.
- This is the Play Store upload format (NOT apk).
- If the build fails on signing, check `key.properties` paths and that the keystore file exists.

### Pre-release checklist (HIGH)
- [ ] Remove the `DriftService.clearAll()` dev block in `lib/main.dart` (marked `REMOVE THIS IN PRODUCTION`).
- [ ] Replace with `SeedData.seedAll()` for first-run sample data (optional).
- [ ] Remove the secure-storage clear block and the onboarding-flag clear block.
- [ ] Bump `version: X.Y.Z+N` in `pubspec.yaml`.
- [ ] Regenerate launcher icons if `ventures.png` changed.
- [ ] Run `flutter analyze` and fix warnings.
- [ ] Run `flutter test`.
- [ ] Build the signed aab.
- [ ] Smoke-test on a device/emulator before uploading.

## Common Issues

| Issue | Cause | Fix |
|-------|-------|-----|
| Play Store rejects upload | Build number not incremented | Bump `+N` in `pubspec.yaml` |
| Build fails: signing config not found | `key.properties` missing or wrong path | Recreate `android/key.properties`, verify keystore path |
| Icon shows old image | Launcher icons not regenerated | `dart run flutter_launcher_icons` after changing `ventures.png` |
| Duplicate `ic_launcher.xml` | Old mipmap files conflict | Delete duplicates in `res/mipmap-*` |
| App wipes data on every launch | Dev `clearAll()` block left in `main.dart` | Remove the `REMOVE THIS IN PRODUCTION` block |
| `flutter build appbundle` OOM | `--release` + minify on low-RAM machine | Run `flutter clean` first; close other apps |

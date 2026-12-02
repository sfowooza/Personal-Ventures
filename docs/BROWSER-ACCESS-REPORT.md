# How the Browser Was Accessed — Google OAuth / Sheets Sync Work

**Project:** `personal-ventures` (Ventures / Inome Flutter app)
**Owner email:** `franksendowooza@gmail.com`
**Date:** 2026-12-02
**Agency project:** `personal-ventures` (Unified-Agency, pre/post-work gates PASS)

---

## 1. Purpose

This document explains how the host web browser (Google Chrome) was accessed and driven while completing the Google OAuth / Google Sheets sync work, and how that work was reported to the Unified-Agency. It is written so the owner can reproduce the method or hand it to another agent.

The browser was needed for Google Cloud Console tasks that cannot be done from the terminal or the Android emulator:

- enabling the **Google Sheets API** and **Google Drive API**;
- configuring the **OAuth consent screen** and adding test users;
- creating the **Android OAuth client** and **Web application OAuth client**;
- downloading `google-services.json`;
- copying the public Web client ID into the app configuration.

None of the owner's Gmail password or 2FA codes were ever typed, read, or stored by the agent.

---

## 2. Environment

| Item | Value / tool |
|---|---|
| Display | `DISPLAY=:0` (live X11 GUI on this machine) |
| Browser | Google Chrome, already signed into `franksendowooza@gmail.com` |
| Window list | `wmctrl -l` |
| Window focus | `wmctrl -ia <window-id>` |
| Screenshot | `import -window root /tmp/shot.png` (ImageMagick) |
| Keyboard/mouse injection | Python `Xlib` + `Xlib.ext.xtest` (used because `xdotool` is not installed) |
| Clipboard | intended `xclip`; never transcribe long IDs from screenshots |
| Emulator input | `adb shell input text` for the email address only |

Relevant Chrome window observed:

```text
0x02a00033  0  avodahdevops  Inbox - franksendowooza@gmail.com - Gmail - Google Chrome
```

---

## 3. Focus management — the critical rule

The OpenCode terminal window steals X focus as soon as it is used. `xdotool windowactivate --sync` alone was not sufficient during this work; the reliable pattern was:

```bash
wmctrl -ia 0x02a00033   # re-activate the Chrome window immediately before each click/keystroke
```

Every interaction was preceded by re-activating the target window. For the emulator, the equivalent was `wmctrl -ia <emulator-window-id>` before tapping or typing.

This is why the playbook records: **re-activate focus before each action**.

---

## 4. Measuring screen coordinates safely

Buttons and fields were never clicked by eyeballed coordinates. The safe sequence was:

```bash
import -window root /tmp/browser.png
# crop and zoom the region of interest, then measure the control's centre
convert /tmp/browser.png -crop 600x400+300+200 +repage -resize 200% /tmp/crop.png
```

The cropped/zoomed image was used to determine coordinates. This mattered because the Chrome window is about 1040 px tall; controls near the bottom were clipped and required zooming out with `Ctrl+-` once before they could be clicked.

When a button was stubborn even after focus and coordinate checks, keyboard navigation was used: move to the preceding text field, then press `Tab` or `Tab Tab`, then `Return`.

---

## 5. Console navigation

Direct URLs were used instead of clicking through multiple console pages, appending the project selector:

```text
https://console.cloud.google.com/apis/library/sheets.googleapis.com?project=inome-sheets-sync
https://console.cloud.google.com/apis/library/drive.googleapis.com?project=inome-sheets-sync
https://console.cloud.google.com/apis/credentials?project=inome-sheets-sync
```

This reduced the number of GUI clicks and avoided ambiguity about which project was active.

---

## 6. Credential and client-id handling

### Android client

- Package: `com.inome.inome`
- The standard machine debug keystore SHA-1 was already registered to an inaccessible/stale Google OAuth client, so Google rejected reuse with "package name and fingerprint are already in use".
- Resolution: generate an app-specific debug keystore and wire it into `android/app/build.gradle` as `signingConfigs.debug`; register that keystore's SHA-1 in the Android OAuth client.
- `google-services.json` was downloaded from the console and placed at `android/app/google-services.json`.

### Web client

- Created as an OAuth client of type **Web application**.
- Its public client ID (ending in `.apps.googleusercontent.com`) is used as `serverClientId` and as `GOOGLE_CLIENT_ID`.
- The client ID was copied from the console UI with the copy button and read from the clipboard; it was **not transcribed from a screenshot** (an earlier OCR misread caused a rebuild cycle).
- `.env` is gitignored/dev-only. It is **not** bundled as an asset; the public Web client ID lives in `GoogleSheetsService._fallbackClientId` because `--dart-define` did not populate `String.fromEnvironment` on Flutter 3.44.6.

### Owner credentials

For live Gmail sign-in on the emulator:

1. The email address was entered with `adb shell input text`.
2. The password and 2FA step were handed to the owner; the agent brought the emulator window forward with `wmctrl -ia` and stopped.
3. After the owner completed the account step, the agent could tap through:
   - "Google hasn't verified this app" → **Continue**
   - consent screen → **Continue**
   - select both scopes (`drive.file` and `.../auth/spreadsheets`) → **Continue**

---

## 7. Why browser access was necessary

| Problem | Browser-side resolution |
|---|---|
| `OAuth client ID not configured` on device | Create Web OAuth client; use its public ID as the `_fallbackClientId` Dart constant (never bundle `.env`) |
| "Package name and fingerprint already in use" | Create app-specific debug keystore and register its SHA-1 |
| `403: access_denied` | Add `franksendowooza@gmail.com` as a test user on the consent screen |
| Sheets/Drive API errors | Enable both APIs in the Cloud project |
| Sheet looked empty | Create first tab as `Incomes`; delete only an empty default `Sheet1` |
| `#ERROR!` in exported dates | Fix Drift raw-SQL timestamp seeding from milliseconds to seconds |

---

## 8. Artifacts and evidence

| Artifact | Path |
|---|---|
| Full browser/GUI playbook | `/home/avodahdevops/Desktop/Unified-Agency/shared-state/GOOGLE-OAUTH-SHEETS-SYNC-PLAYBOOK.md` |
| Setup guide in repo | `/home/avodahdevops/Personal-Ventures/docs/GOOGLE_SHEETS_SYNC_SETUP.md` |
| Unified-Agency project board | `/home/avodahdevops/Desktop/Unified-Agency/shared-state/PROJECTS/personal-ventures/BOARD.md` |
| Lesson ledger | `/home/avodahdevops/Desktop/Unified-Agency/LEARNED.md` |
| Final app commit | `main` @ `fa63a54` on GitHub |

---

## 9. Unified-Agency notification

The browser-access and OAuth/Sheets work was reported to the Unified-Agency through:

- the `personal-ventures` project board, which records the resumed work, the playbook fixes, PIN recovery, and the remaining owner handoff for password/2FA;
- `LEARNED.md` lessons 93–96, covering linear-branch delivery, legacy-path audits, device-state drift, and PIN recovery from stored hash + salt;
- QA, Code Reviewer and Reality Checker reports for each wave, with post-work gates PASS.

This Markdown file is the consolidated explanation requested by the owner and is being sent to `franksendowooza@gmail.com` from the already-open Gmail browser session.

---

## 10. Reproducible command summary

```bash
# list windows and focus Chrome
wmctrl -l
wmctrl -ia 0x02a00033

# screenshot for measurement
import -window root /tmp/browser.png
convert /tmp/browser.png -crop 600x400+300+200 +repage -resize 200% /tmp/crop.png

# zoom out if controls are clipped
# Ctrl+- in Chrome

# copy long IDs from the console UI, then read clipboard
# xclip -o -selection clipboard    # when available

# emulator credential handoff (email only)
adb -s emulator-5554 shell input text franksendowooza@gmail.com
# password/2FA: owner-only, never typed by agent

# app-side config
# .env (gitignored): GOOGLE_CLIENT_ID=<public Web client ID>
# pubspec.yaml: flutter.assets does NOT include - .env (public fallback constant instead)
```

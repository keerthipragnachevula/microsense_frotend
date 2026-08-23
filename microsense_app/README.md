# MicroSense — Flutter Frontend

Mobile app (Person 1's part): scan a barcode or ingredients label, call the
MicroSense backend, show a color-coded risk verdict.

This zip contains **only the `lib/` code + `pubspec.yaml`** — not a full
Flutter project skeleton (no `android/`, `ios/`, `.gitignore`, etc.), because
those platform folders are large, machine-generated, and best created fresh
by the Flutter CLI on your machine. Step 2 below generates them; then you
drop these files in on top.

## 1. Install prerequisites (skip anything you already have)

1. Install the **Flutter SDK**: https://docs.flutter.dev/get-started/install
2. Install **VS Code**: https://code.visualstudio.com/
3. In VS Code, install the **Flutter** extension (this pulls in the Dart
   extension automatically) — Extensions panel → search "Flutter" → Install.
4. Install **Android Studio** (needed for the Android SDK + an emulator,
   even if you write code in VS Code): https://developer.android.com/studio
5. Verify everything is wired up correctly:
   ```bash
   flutter doctor
   ```
   Fix anything marked with a red ✗ before continuing (usually: accept
   Android licenses with `flutter doctor --android-licenses`).

## 2. Create the Flutter project skeleton

Open a terminal where you want the project to live, then:

```bash
flutter create microsense_app
cd microsense_app
```

This generates the full project including `android/`, `ios/`, `pubspec.lock`,
etc. — the platform plumbing you don't want to hand-edit.

## 3. Drop in the code from this zip

Extract this zip, then **copy/overwrite** into the project you just created:

- Replace `pubspec.yaml` with the one from this zip
- Replace the entire `lib/` folder with the one from this zip
- Copy `android_notes/AndroidManifest_permissions.md` in for reference (it's
  not code — it just tells you what to add, see step 5)

In VS Code: `File → Open Folder…` → select `microsense_app`.

## 4. Install dependencies

In the VS Code terminal (`` Ctrl+` ``), inside the `microsense_app` folder:

```bash
flutter pub get
```

This downloads `http`, `google_mlkit_barcode_scanning`,
`google_mlkit_text_recognition`, `camera`, `image_picker`, `provider`,
`shared_preferences`, and everything else in `pubspec.yaml`.

## 5. Add Android permissions

Open `android/app/src/main/AndroidManifest.xml` and add the two
`<uses-permission>` lines described in
`android_notes/AndroidManifest_permissions.md`. Skipping this makes the
camera and API calls fail silently on real devices.

## 6. Point the app at your backend

Open `lib/services/api_service.dart` and check the `baseUrl` constant:

| Where you're running | `baseUrl` |
|---|---|
| Android emulator | `http://10.0.2.2:4000` (already set — default) |
| iOS simulator | `http://127.0.0.1:4000` |
| Physical phone (same Wi-Fi as your laptop) | `http://<your-laptop-LAN-IP>:4000` |

Make sure the backend (`microsense-backend/`) is actually running on port
4000 (`npm start` or `npm run dev` in that project) before testing scans.

## 7. Run it

- In VS Code, press **F5** (or the "Run" ▷ icon top-right), pick a device —
  an Android emulator you've created in Android Studio, or a plugged-in
  physical phone with USB debugging enabled.
- Or from the terminal:
  ```bash
  flutter run
  ```

You should land on the MicroSense home screen with two entry cards: **Scan
Barcode** and **Scan Ingredients Label**.

## What's wired up vs. what's a placeholder

| Feature | Status |
|---|---|
| Home screen, navigation | ✅ Working |
| OCR scan (camera/gallery → ML Kit text recognition → editable text → API call) | ✅ Working end to end |
| Verdict screen (color-coded risk, flagged ingredients, explanations) | ✅ Working |
| Scan history (local, via `shared_preferences`) | ✅ Working |
| Report-an-issue dialog | ✅ Working |
| Barcode camera **live auto-detection** | ⚠️ Placeholder — see below |
| Barcode **manual entry** fallback | ✅ Working — fully functional right now |

**Why the live barcode auto-detect is a placeholder:** converting a raw
`CameraImage` frame into the `InputImage` format ML Kit's barcode scanner
expects depends on exact pixel format (YUV420 on Android vs BGRA8888 on
iOS) and the specific versions of `camera` / `google_mlkit_barcode_scanning`
that `flutter pub get` resolves on your machine — hardcoding it here risked
giving you code that breaks the moment your resolved versions differ. The
conversion point is clearly marked with a `NOTE` comment in
`lib/screens/barcode_scan_screen.dart` (`_startImageStream`), with a link to
follow ML Kit's official camera-image example. Until you wire that up,
**manual barcode entry works today** and exercises the exact same
scan → API → verdict pipeline, so you can demo and test everything else
right now.

## Project structure

```
lib/
  main.dart                     # App entry point, theme
  models/
    risk_result.dart            # FlaggedIngredient, RiskResult, ScanResponse
  services/
    api_service.dart            # HTTP calls to the backend
    history_service.dart        # Local scan history (SharedPreferences)
  screens/
    home_screen.dart            # Landing screen
    barcode_scan_screen.dart    # Camera + manual barcode entry
    ocr_scan_screen.dart        # Camera/gallery + OCR + edit + submit
    verdict_screen.dart         # Risk result display
    history_screen.dart         # Past scans list
```

## Matches the backend API contract

- `POST /scan/barcode` — body `{ "barcode": "..." }`
- `POST /scan/ocr` — body `{ "text": "..." }`
- `POST /report` — body `{ "barcode": "...", "message": "..." }`

If your teammate's backend response shape ever drifts from this (field
names, nesting), update `lib/models/risk_result.dart` — everything else
reads through that one file.

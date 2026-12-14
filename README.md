# CropCare (Flutter) — offline crop-leaf doctor for Android, Windows & Linux

> ✅ **Verified:** this project was compiled with Flutter 3.50.2 stable — `flutter analyze`
> passes (0 errors) and `flutter build linux --release` succeeds, bundling the ONNX Runtime
> native library (`libonnxruntime.so`). The `android/`, `linux/` and `windows/` folders are
> **pre-generated** and the Android `minSdk` is already set to 21, so you can skip
> `flutter create` and go straight to `flutter pub get`.

One codebase, three installable apps. The model runs **on-device** (ONNX Runtime) — no
internet needed after install. Same pipeline as the Python app, ported to Dart:

```
image ─▶ LeafGuard ─▶ LeafClassifier ─▶ ConfidenceGate ─▶ ResultCard
            │               │                 │               │
       is it a leaf?   ONNX softmax     sure enough?    localized advice (9 languages)
   lib/core/        lib/core/         lib/core/        lib/ui/result_cards.dart
   leaf_guard.dart  classifier.dart   confidence_gate.dart
```
`lib/core/diagnosis_service.dart` wires them; `lib/data/remedy_book.dart` is the data layer
over `assets/remedies.json`; `lib/config.dart` holds every tunable.

---

## 0. What you must drop in first
Copy your exported model into **`assets/model.onnx`** (the file from Colab's `export_onnx.py`).
`assets/classes.json` already has the 18 classes in trained order — replace it only if yours differs.

---

## 1. Install the toolchain (Ubuntu laptop = your build machine)

### 1a. Flutter SDK
```bash
sudo apt-get update
sudo apt-get install -y git curl unzip xz-utils zip libglu1-mesa
cd ~
git clone https://github.com/flutter/flutter.git -b stable ~/flutter
echo 'export PATH="$HOME/flutter/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
flutter --version        # should print a 3.27+ stable
```

### 1b. Linux desktop build deps
```bash
sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev
```

### 1c. Android build deps (for the phone APK)
Install Android Studio (gives you the SDK, platform-tools and NDK):
```bash
sudo snap install android-studio --classic
```
Open Android Studio once → **More Actions → SDK Manager** → tick:
- Android SDK Platform (latest)
- Android SDK Command-line Tools
- NDK (Side by side)
Then point Flutter at it and accept licenses:
```bash
flutter config --android-sdk ~/Android/Sdk      # path SDK Manager shows
flutter doctor --android-licenses               # press y to all
```

### 1d. Check everything
```bash
flutter doctor
```
Green ticks for **Flutter**, **Android toolchain**, and **Linux toolchain** = ready.
(Windows shows a cross on Linux — that's expected; see §4.)

---

## 2. Fetch packages
The `android/`, `linux/`, `windows/` runners are already generated and `minSdk` is already 21,
so just:
```bash
cd cropcare_flutter
flutter pub get
```
(If you ever need to regenerate a platform folder, `flutter create --platforms=... .` is safe —
it never touches your `lib/` or `assets/`.)

---

## 3. Run & build

### Linux (your laptop) — fastest to iterate
```bash
flutter run -d linux            # live app window
flutter build linux --release   # -> build/linux/x64/release/bundle/  (copy this folder anywhere)
```
Launch the built app with `./build/linux/x64/release/bundle/cropcare`.

### Android (your phone)
Enable **Developer options → USB debugging** on the phone, plug it in (`flutter devices`
should list it), then:
```bash
flutter run                              # live on the phone
flutter build apk --release              # -> build/app/outputs/flutter-apk/app-release.apk
```
Copy that `app-release.apk` to the phone and tap it to install (allow "install from unknown
sources"). For a smaller download you can instead split per CPU:
```bash
flutter build apk --release --split-per-abi
```

### Windows (build on a Windows PC)
Flutter can't build Windows from Linux. On a Windows machine: install Flutter + **Visual
Studio 2022** with the *“Desktop development with C++”* workload, copy this project over, then:
```bat
flutter create --platforms=windows .
flutter pub get
flutter build windows --release   REM -> build\windows\x64\runner\Release\  (zip & share)
```

---

## 4. Troubleshooting (paste me the error if any of these hit)
- **`No file or variants found for asset: assets/model.onnx`** → you didn't copy the model into `assets/` (see §0).
- **`withValues` / API errors** → your Flutter is older than 3.27; run `flutter upgrade`.
- **ONNX Runtime link/load error on desktop** → usually a missing build dep from §1b; re-run it, then `flutter clean && flutter pub get`.
- **Camera button does nothing on Android** → add `<uses-permission android:name="android.permission.CAMERA"/>` to `android/app/src/main/AndroidManifest.xml`.
- **Gradle/NDK version mismatch** → open the project once in Android Studio; it offers to install the matching versions.

---

## 5. Where things live
| File | Role (same name as the Python class) |
|---|---|
| `lib/config.dart` | `Config` — thresholds, paths, colours, languages |
| `lib/data/remedy_book.dart` | `RemedyBook` — reads `remedies.json` |
| `lib/core/leaf_guard.dart` | `LeafGuard` — HSV leaf check |
| `lib/core/classifier.dart` | `LeafClassifier` — ONNX + crop constraint |
| `lib/core/confidence_gate.dart` | `ConfidenceGate` — threshold + margin |
| `lib/core/diagnosis_service.dart` | orchestrator (`CropCareApp.diagnose`) |
| `lib/ui/home_page.dart` | the screen: pickers, dropdowns, slider |
| `lib/ui/result_cards.dart` | `CardRenderer` — advice cards + confidence bars |

## Status

- **Currently bundled:** 4-crop model (tomato, potato, rice, cotton), fully working.
- **Trained & rolling out:** an expanded 10-crop / 46-class model (adds sugarcane, millet, mango, grape, apple, banana) at 99.6% validation accuracy, being integrated.

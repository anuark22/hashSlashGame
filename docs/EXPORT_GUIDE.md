# 📦 Multiplatform Export Guide (Android, iOS, PC)

> **Target Test Device:** Poco X6 Pro (Android 14 / HyperOS, 2712x1220 20:9, ARM64-v8a)

---

## 1. Android (`.apk` for Poco X6 Pro / `.aab` for Google Play)
1. In Godot 4.7.2: **Editor → Manage Export Templates → Download and Install**.
2. Install **Android SDK** (Platform 34/35 + Build-Tools) and **OpenJDK 17**; set their paths in **Editor → Editor Settings → Export → Android**.
3. Go to **Project → Export → Add → Android**:
   * **Architectures:** Check `arm64-v8a` (required for Poco X6 Pro & Play Store).
   * **Screen / Orientation:** `Landscape` (already configured in `project.godot`).
   * **Gradle Build / Package:** Set `Unique Name` (e.g. `com.anuark22.ashesofvaeloria`).
4. Click **Export Project** → save `builds/ashes_of_vaeloria.apk` and install on Poco X6 Pro via USB (`adb install builds/ashes_of_vaeloria.apk`).

---

## 2. PC (Windows / Linux)
1. **Project → Export → Add → Windows Desktop** (or **Linux**).
2. Click **Export Project** → `builds/AshesOfVaeloria.exe`.

---

## 3. iOS
1. Requires macOS + Xcode + Apple Developer Account.
2. **Project → Export → Add → iOS** → export Xcode project and build/archive to TestFlight or device.

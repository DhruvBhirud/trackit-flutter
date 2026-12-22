<div align="center">

# TrackIT Mobile (iOS & Android)

**Native cross-platform Flutter companion for TrackIT featuring an iOS Liquid Glass dock, full-screen swipe-back navigation, sober black & light themes, and complete feature parity with [TrackIT Web](https://github.com/DhruvBhirud/trackit-frontend).**

<p>
  <img src="https://img.shields.io/badge/Flutter-3.44+-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.12+-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/iOS-IPA_%26_TestFlight-000000?style=for-the-badge&logo=apple&logoColor=white" alt="iOS" />
  <img src="https://img.shields.io/badge/Android-APK_%26_AAB-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android" />
  <img src="https://img.shields.io/badge/CI%2FCD-GitHub_Actions_%26_Codemagic-2088FF?style=for-the-badge&logo=githubactions&logoColor=white" alt="CI/CD" />
</p>

<img src="./docs/assets/hero.jpg" alt="TrackIT Mobile & Web Showcase" width="100%" />

</div>

---

## Mobile UI Showcase

Designed with flat sober surfaces (`#000000` black / `#0f1115` charcoal in Dark mode, `#f3f4f6` / `#ffffff` in Light mode, or automatic Device Settings), shimmer loading skeletons, and a floating **Liquid Glass** tab bar (`liquid_glass_widgets`).

<div align="center">
  <img src="./docs/assets/mobile-showcase.png" alt="TrackIT Flutter iOS & Android Screens" width="100%" />
</div>

---

## Key Features

- **Liquid Glass Dock & Swipe-Back Gestures**: Floating refractive tab bar (`Shows`, `Movies`, `Discover`, `Watchlist`, `More`) with draggable jelly physics, haptic feedback, and Instagram-style full-screen swipe-back route transitions across both iOS and Android.
- **Sober Dark, Light & Device Themes**: Switch seamlessly in **More → Theme** (`Dark`, `Light`, `Device Settings`), persisted locally via `SharedPreferences`.
- **Up Next Queue & Drop/Hide Shows**: Dedicated **Up Next** horizontal deck sorted by Recent or Air Date with one-tap **Mark Next Episode** and **Drop / Hide** controls.
- **Watch Progress & Rewatch Anywhere**: Discover & Search cards surface **Watched (`Nx`)**, **Watching (`XX%`)**, **Completed (`100%`)**, episode progress bars, and **Rewatch** shortcuts right in the results.
- **Rich Title Details**: On-the-fly TMDB lookup, Seasons & Specials pagination, catch-up dialogs (*mark prior in season* / *mark prior seasons*), per-episode & per-season rewatches, cast & trailers, *More Like This*, *Where to Watch* across regions, and on-demand **Parent-Safe Suitability** checks.
- **Personal Calendar, History, Lists & Stats**: Airing Calendar with `.ics` sync, chronological Watch History with date backdating, reorderable Custom Lists, and interactive **Year-in-Review** statistics.
- **Community & Notifications**: Activity Feed, People Discovery, Follow / Follow-Back / Requests, Private Profiles, Release Alerts with granular notification opt-outs, and Streaming Subscriptions filtering.
- **Power Settings & Backups**: Personal TMDB API Key management (with server fallback), TV Time CSV/ZIP import with live polling, native JSON export via system share sheet, API Apps / OAuth device activation, and **indefinite JWT session persistence** + runtime **Backend Server URL** configuration.

---

## Local Development

1. **Install packages**
   ```powershell
   flutter pub get
   ```

2. **Run on Android / Emulator / Desktop**
   *(Defaults to production backend; override `--dart-define=API_BASE_URL` or edit anytime in **More → Backend Server URL**.)*
   ```powershell
   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
   ```

3. **Analyze & Run Widget/Unit Tests**
   ```powershell
   flutter analyze
   flutter test -r expanded
   ```

---

## Cloud Builds & Releases (Android + iOS from Windows)

You don't need a local Mac to produce iOS `.ipa` or Android `.apk` / `.aab` artifacts:

### 1. GitHub Actions (`.github/workflows/`)
- **`build.yml` (`TrackIT Flutter CI`)**: Manual dispatch workflow (`analyze-and-test`, optional `build_android` → `app-release.apk` & `app-release.aab`, optional `build_ios` on `macos-latest` → `TrackIT-unsigned.ipa`).
- **`release.yml` (`TrackIT Release`)**: Manual release pipeline with optional semantic version (defaults to `YYYY.MM.DD.HH.MM`), building APK, AAB, and unsigned IPA and attaching them directly to a GitHub Release.
- Uses Node.js 24-ready GitHub Actions (`checkout@v5`, `setup-java@v5`, `cache@v5`, `upload-artifact@v6`, `download-artifact@v6`).

### 2. Codemagic (`codemagic.yaml`)
- **`ios-unsigned`** (`mac_mini_m2`): Unsigned release IPA (`TrackIT-unsigned.ipa`) for sideloading (AltStore / Sideloadly).
- **`ios-appstore`** (`mac_mini_m2`): Signed App Store / **TestFlight** build & automatic submission.
- **`android-release`** (`linux_x2`): Release Android APK & AAB.

---

<div align="center">
  <sub>Ecosystem: <a href="https://github.com/DhruvBhirud/trackit-backend">Backend API</a> &bull; <a href="https://github.com/DhruvBhirud/trackit-frontend">Web &amp; PWA</a> &bull; <a href="https://github.com/DhruvBhirud/trackit-flutter">iOS &amp; Android App</a></sub><br/>
  <sub>This product uses the TMDB API but is not endorsed or certified by TMDB.</sub>
</div>

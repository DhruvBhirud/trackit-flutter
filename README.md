# TrackIT Flutter (Android & iOS)

Full-featured TrackIT mobile app targeting **Android** and **iOS** with full parity with the TrackIT web app.

## Features
- **Auth & Sessions**: Persistent JWT login/register (whitespace-safe validation, clear readable error handling).
- **My Shows**: Filter (`all` / `watching` / `completed` / `plan_to_watch`), search, next-episode quick watch, mark all aired, watchlist toggle, plus Browse Shows (`Trending`, `Popular`, `Upcoming`).
- **Movies**: Watched movies list, search, play counter & rating, `+ Log Rewatch`, watchlist toggle, plus Browse Movies.
- **Discover & Smart Search**: TMDB smart search (holiday movies, horror movies, Indian patriotic movies, upcoming releases, etc.), quick prompt chips, genre/country/theme/sort filters, dedicated **Upcoming Movies & Shows** section with release dates, and concurrent per-item loading indicators.
- **Movie & Show Details**: Full TMDB Watch Providers (`Where to Watch` across streaming/free/ads/rent/buy & selectable regions), 1–10 Star Rating, Seasons & Specials tabs, paginated episode lists, Catch-up dialog (mark previous episodes in season / all prior seasons), per-episode & per-season rewatch/unwatch, and unwatch entire show.
- **Community & Profiles**: Following Activity Feed, Discover People, Followers/Following/Requests, `Follow` / `Follow Back` / `Requested` / `Following` states, Accept/Decline follow requests, Remove Follower, Public/Private account toggle, and viewing others' Shows, Movies, and Watchlist.
- **Stats & Settings**: Watch Stats (`movies_watched`, `episodes_watched`, total watch time), per-user **TMDB API Key** management & live validation (falls back to server default if expired/invalid), **Backup & Restore** (export JSON via system share sheet, import TV Time CSV/ZIP with live polling, restore JSON), **API Apps** (OAuth clients & Trakt credentials), and **Activate Device**.
- **Configurable Backend URL**: Change the backend server URL at runtime inside **More → Backend Server URL** (no rebuild needed when pointing at a local LAN backend or production server).

---

## Local Development (Windows / Android)

1. Install dependencies:
   ```powershell
   flutter pub get
   ```
2. Run against your local backend (Android emulator uses `10.0.2.2:8000` by default; physical phone can use your PC LAN IP or update inside **More → Backend Server URL**):
   ```powershell
   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
   ```
3. Run static analysis & tests:
   ```powershell
   flutter analyze
   flutter test
   ```

---

## Building iOS from Windows (Cloud macOS Compilation)

Because Apple requires macOS + Xcode to compile iOS binaries, this repository ships ready-to-run cloud macOS build pipelines so you never need a local Mac:

### Option 1: GitHub Actions (Included in `.github/workflows/build.yml`)
1. Push this repo to GitHub (`https://github.com/DhruvBhirud/trackit-flutter`).
2. *(Optional)* In **Settings → Secrets and variables → Actions → Variables**, add `API_BASE_URL` pointing to your deployed TrackIT backend.
3. Pushes/PRs to `main`/`master` run:
   - `Analyze & Test` (`flutter analyze` + `flutter test`)
   - `Build Android (APK & AAB)` → uploads `app-release.apk` & `app-release.aab`
4. To conserve macOS runner minutes (which count at 10× on private repos), `Build iOS (macOS Cloud Runner)` runs only when triggered manually via **Actions → Run workflow** (or automatically on `v*` version tags), producing **`TrackIT-unsigned.ipa`** as a downloadable artifact.
5. Sideload `TrackIT-unsigned.ipa` onto an iPhone using AltStore / Sideloadly, or use **Codemagic** below for signed TestFlight / App Store releases.

### Option 2: Codemagic (Included in `codemagic.yaml` — Signed TestFlight & Unsigned IPA)
1. Sign in at [codemagic.io](https://codemagic.io) with your GitHub account and select the `trackit-flutter` repository.
2. Codemagic automatically detects `codemagic.yaml` with three workflows:
   - **`ios-unsigned`** (`mac_mini_m2`): Builds `TrackIT-unsigned.ipa` without requiring an Apple Developer account.
   - **`ios-appstore`** (`mac_mini_m2`): Connects to App Store Connect, signs `com.trackit.trackitFlutter` cleanly, and submits to **TestFlight** automatically.
   - **`android-release`** (`linux_x2`): Builds release Android APK & AAB.

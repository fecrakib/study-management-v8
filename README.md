# StudyPro
Phase 6 adds: daily study reminder (Profile screen, local notification), DB indexes (schema v5), unit tests (database + export HTML), CI that generates android/ itself, optional release signing from GitHub Secrets, versioned APK/AAB files.
Phase 5 adds: Pomodoro timer (logs study sessions), planner, spaced-repetition revisions (customisable intervals), flashcard quiz + wrong-answer mode, analytics, global search, ZIP backup/restore (DB v4).
Phase 4 adds: bulk topic selection (Topics tab -> PDF icon), reorder, options, preview, PDF (HTML->PDF, embedded Noto fonts, KaTeX) and DOCX export.
Phase 3 adds: Library (PDF/image import, viewer, metadata, search), topic attachments, Questions + Previous Year Questions (DB v3).
Phase 2 adds: Notes table (DB v2), Tiptap editor in WebView, KaTeX math, tables, images, ChatGPT paste.
Phase 1: theme, navigation, Home, Drift DB, category + topic CRUD (drag reorder, progress, delete confirm).

## Run
1. Install Flutter (stable) + Android Studio, run `flutter doctor`.
2. Unzip, then in this folder run: `flutter create . --platforms=android --project-name studypro` and then `python3 ci/patch_android.py` (adds notification permissions + desugaring)
   (generates the android/ folder; it will not overwrite lib/ or pubspec.yaml), then delete the generated `test/widget_test.dart`
3. `./build_editor.sh` (needs Node.js 18+; builds the offline Tiptap + KaTeX editor into assets/editor)
3b. `flutter pub get` then `dart run build_runner build --delete-conflicting-outputs`
4. `flutter run`  (phone via USB or an emulator)
5. APK: `flutter build apk --release`

Push to GitHub: the workflow builds debug/release APK + AAB. Pushing a tag like `v0.1.0` publishes a Release.
Signing keys must go in GitHub Secrets, never in the repo.

## Release signing (optional)
Add these repository secrets: `KEYSTORE_BASE64` (base64 of your .jks), `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`.
Without them the release APK is signed with the debug key (installs fine, but use the same key every time or updates will fail; create your keystore once and keep it safe).
Tests: `flutter test` (needs libsqlite3 on Linux: `sudo apt install libsqlite3-dev`).

## Toolchain
CI is pinned to Flutter 3.24.5 (see `.github/workflows/build.yml`). Use the same version locally (`flutter --version`). After the first green build, download `pubspec.lock` from the build artifacts and commit it so package versions stop changing between builds.

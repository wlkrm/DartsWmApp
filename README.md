# World Darts 2026/27

Unofficial Flutter app for following the PDC World Darts Championship: bracket,
matches with filters, and followed players. Not affiliated with the PDC or the
Wikimedia Foundation.

## Getting started

    flutter run -d chrome      # browser
    flutter run                # Android device or emulator
    flutter test

## Languages

German on German devices, English otherwise. The globe icon sets a fixed
language. All texts are in `lib/ui/strings.dart`.

## Data

All data comes from the English Wikipedia (CC BY-SA 4.0):

- Tournament, results, averages:
  [2027 PDC World Darts Championship](https://en.wikipedia.org/wiki/2027_PDC_World_Darts_Championship)
- History (PDC World Championships since 1994):
  [PDC World Darts Championship](https://en.wikipedia.org/wiki/PDC_World_Darts_Championship)
- Order of Merit:
  [Module:DartsRankings/data/PDC Rankings](https://en.wikipedia.org/wiki/Module:DartsRankings/data/PDC_Rankings).
  Not live, the app shows its date.

History and ranking are bundled in `assets/` for offline use. These files and
the excerpts in `test/fixtures/` are also licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.en), not
under the licence of the source code.

For the next championship, update `Repository.page`.

## User agent

Wikimedia requires contact information in the user agent and may block apps
without it. The app states https://github.com/wlkrm/DartsWmApp
(`Repository.userAgent`), so this repository has to stay public.

See the [User-Agent Policy](https://foundation.wikimedia.org/wiki/Policy:Wikimedia_Foundation_User-Agent_Policy).

## Releases

GitHub Actions only runs the tests. Releases are built locally: update
`version` in `pubspec.yaml` and `.github/release-notes.md`, commit, then (with
the GitHub CLI signed in):

    flutter build apk --release
    cp build/app/outputs/flutter-apk/app-release.apk WorldDarts-1.2.0.apk
    git tag v1.2.0
    git push origin main v1.2.0
    gh release create v1.2.0 WorldDarts-1.2.0.apk --verify-tag --title "World Darts 1.2.0" --notes-file .github/release-notes.md

The APK is signed with the debug key of the build machine
(`~/.android/debug.keystore`). Keep that file: users can only update without
reinstalling if every release has the same key.

## Licence

The source code is licensed under the [MIT License](LICENSE). The Wikipedia
data in `assets/` and `test/fixtures/` is licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.en).

The app shows the licences of all libraries under "Data sources" → "Open source
licences". Android libraries are listed in `licenses/android.txt`; add new ones
there. After an APK build,
`build/app/outputs/sdk-dependencies/release/sdkDependencies.txt` lists them.

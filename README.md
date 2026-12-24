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

GitHub Actions tests every push to `main`. A version tag also builds the APK
and publishes a release. Update `version` in `pubspec.yaml` and
`.github/release-notes.md`, commit, then:

    git tag v1.2.0
    git push origin main v1.2.0

To let users update without reinstalling, every release needs the same signing
key. Add these repository secrets: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`,
`KEY_ALIAS` and `KEY_PASSWORD`. Without them, each build uses a new debug key.

## Licence

The source code is licensed under the [MIT License](LICENSE). The Wikipedia
data in `assets/` and `test/fixtures/` is licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.en).

The app shows the licences of all libraries under "Data sources" → "Open source
licences". Android libraries are listed in `licenses/android.txt`; add new ones
there. After an APK build,
`build/app/outputs/sdk-dependencies/release/sdkDependencies.txt` lists them.

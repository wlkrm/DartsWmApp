# Darts WM 2026/27

Flutter-App zum Verfolgen der PDC-Weltmeisterschaft: Turnierbaum, Spiele mit
Filtern und gefolgte Spieler.

## Starten

    flutter run -d chrome      # Browser
    flutter run                # Android-Gerät oder Emulator
    flutter test

## Sprachen

Deutsch auf deutschen Geräten, sonst Englisch. Alle Texte stehen in
`lib/ui/strings.dart`.

## Daten

Alle Daten stammen aus der englischen Wikipedia (CC BY-SA 4.0):

- Turnier, Ergebnisse, Averages:
  [2027 PDC World Darts Championship](https://en.wikipedia.org/wiki/2027_PDC_World_Darts_Championship)
- Historie (PDC-WM seit 1994):
  [PDC World Darts Championship](https://en.wikipedia.org/wiki/PDC_World_Darts_Championship)
- Order of Merit:
  [Module:DartsRankings/data/PDC Rankings](https://en.wikipedia.org/wiki/Module:DartsRankings/data/PDC_Rankings).
  Nicht live, das Datum steht in der App.

Historie und Rangliste liegen für den Offline-Fall in `assets/`. Diese Dateien
und die Auszüge in `test/fixtures/` stehen ebenfalls unter
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.de), nicht
unter der Lizenz des Programmcodes.

Für die nächste WM muss `Repository.page` angepasst werden.

## User-Agent

Wikimedia verlangt im User-Agent eine Kontaktangabe und kann Apps ohne sie
sperren. Die App nennt dort https://github.com/wlkrm/DartsWmApp
(`Repository.userAgent`). Das Repo muss öffentlich erreichbar sein.

Siehe [User-Agent Policy](https://foundation.wikimedia.org/wiki/Policy:Wikimedia_Foundation_User-Agent_Policy).

## Lizenz

Die App zeigt die Lizenzen aller Bibliotheken unter „Datenquellen“ →
„Open-Source-Lizenzen“. Die Android-Bibliotheken stehen in
`licenses/android.txt`. Kommen neue dazu, dort ergänzen. Nach einem APK-Build
listet sie `build/app/outputs/sdk-dependencies/release/sdkDependencies.txt`.

Der Programmcode steht unter der [MIT-Lizenz](LICENSE). Die Wikipedia-Daten in
`assets/` und `test/fixtures/` stehen unter
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.de).

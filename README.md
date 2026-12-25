# SchulNoten

Intelligenter Punkte-Tracker für die **gymnasiale Oberstufe** – entwickelt mit Swift & SwiftUI.

## Punktesystem

- **Einzelnoten:** Nur ganze Zahlen von **0 bis 15 Punkten**
- **Durchschnitte:** Mit Kommazahlen (z. B. 11,67)
- **Farben:** Automatischer Verlauf von Rot (0) bis Grün (15)

## Funktionen

- Profil für Gymnasium (Bundesland, Jahrgangsstufe, G8/G9-Modell)
- Fächer mit individuellen Zielen und geplanten Leistungen
- Gewichtete Berechnung (Klausur, Test, Referat, mündlich)
- Realschule: die aktuelle Rechnung steht in [Docs/REALSCHULE_NOTENBERECHNUNG.md](Docs/REALSCHULE_NOTENBERECHNUNG.md)
- Prognose & Simulation
- 4 Halbjahre mit Zielvergleich und Analyse
- Moderner Kalender mit freien Ereignissen und Farben
- Stundenplan (manuell oder per Bild-Upload mit Texterkennung)
- Vorbereitungs-Erinnerungen für Verbesserungsfächer
- Dunkles, modernes Design

## Starten

### In Xcode
1. `SchulNoten.xcodeproj` in Xcode öffnen
2. Oben als Ziel **SchulNoten** (nicht SchulNotenWidgets) wählen
3. Als Gerät **iPhone 17** (Simulator) wählen
4. **Run** (⌘R)

### In Cursor (mit SweetPad-Erweiterung)
1. SweetPad installieren
2. Run & Debug → **SchulNoten (iPhone 17)** starten

### Per Terminal
```bash
./scripts/run-iphone17.sh
```

### SwiftUI-Vorschau
In `HomeView.swift` oder `MainTabView.swift` Canvas aktivieren (⌥⌘↩).

## Tests

```bash
xcodebuild -project SchulNoten.xcodeproj -scheme SchulNoten \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

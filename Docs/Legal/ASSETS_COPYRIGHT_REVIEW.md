# Assets & Copyright – Review

**Stand:** 25. August 2026  
**Projekt:** GradeAim

## Bilddateien

| Asset | Pfad | Größe | Verwendung | Status |
|-------|------|-------|------------|--------|
| GradeAimLogo.jpg | `Assets.xcassets/GradeAimLogo.imageset/` | 1024×219 | Splash, Home, Onboarding | **PRÜFEN** |
| AppleIcon besser.jpg | `Assets.xcassets/AppIcon.appiconset/` | 1024×1024 | App Icon | **PRÜFEN** (EXIF: „Screenshot“) |

**Erforderliche Klärung:** Hast du die vollständigen Rechte an Logo und App-Icon (Eigenkreation, Auftrag mit Rechteübertragung, lizenzfreie Vorlage)?

## Audio

| Inhalt | Herkunft | Status |
|--------|----------|--------|
| Splash-Klavier-Töne | Programmatisch in `SplashPianoSound.swift` (Sinuswellen) | OK – keine externen Samples |

## Schriftarten

| Inhalt | Herkunft | Status |
|--------|----------|--------|
| Alle UI-Texte | Apple System Fonts / SF Pro | OK (iOS-Standard) |
| SF Symbols | Apple | OK gemäß Apple-Richtlinien |

## Vektorgrafiken / UI

| Inhalt | Herkunft | Status |
|--------|----------|--------|
| Zielscheibe (TargetBoardView) | SwiftUI im Projekt | OK (Eigenentwicklung) |
| QR-Codes | Runtime Core Image | OK |

## Textdaten

| Inhalt | Pfad | Status |
|--------|------|--------|
| Schulferien | `HolidayData.swift` | Kommentar: KMK/Landesministerien – **Quelle/Lizenz nicht dokumentiert; PRÜFEN** |
| Schulnamen-Listen | `SchoolDirectory.swift` | **PRÜFEN** – Herkunft nicht dokumentiert |
| Abi-Regeltexte | `AbiExamRules.swift` | Schulrechtliche Referenzen – **PRÜFEN** (Zitatrecht/Inhalt) |

## Marken

| Name | Status |
|------|--------|
| GradeAim | App-Name des Entwicklers – **Markenrecherche/Eintragung optional prüfen** |
| SchulNoten | Bundle-ID-Präfix `de.schulnoten.app` – interner Technikname |

## Empfehlung vor Release

1. Logo und App-Icon: Herkunft schriftlich dokumentieren (Ordner `Docs/Legal/asset-provenance/`)
2. PLZ/Ort im Impressum ergänzen
3. Bei Unsicherheit bei Ferien-/Schuldaten: Quellen nennen oder Attribution prüfen

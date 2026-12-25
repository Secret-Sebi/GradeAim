# Abweichungen zur Projektbeschreibung (wichtig)

Beim Code-Review wurden folgende Punkte festgestellt, die von deinen Angaben abweichen oder präzisiert werden müssen:

| Thema | Deine Angabe | Tatsächlicher Code |
|-------|--------------|-------------------|
| Datenübertragung | Nur QR, kein Server | **Korrekt: kein Server des Entwicklers.** Zusätzlich: Bei großen Datenmengen **Peer-Modus** mit **MultipeerConnectivity** über **lokales Netzwerk** (Bonjour `_gradeaimsync._tcp`). QR enthält dann nur Schlüssel/Transfer-ID. |
| Netzwerk | Keine Übertragung an dich | Keine Übertragung an den Entwickler. **Geräte-zu-Gerät** im lokalen Netzwerk ist implementiert. |
| Kamera | (nicht explizit genannt) | **Kamera** für QR-Import (`DataSyncView.swift`, AVFoundation). |
| Fotos | (nicht explizit genannt) | **Fotomediathek** für Zeugnis-Import (`ReportCardScanView.swift`, PhotosPicker). |
| OCR | (nicht explizit genannt) | **Apple Vision** on-device für Zeugnis-Text (`DocumentScanService.swift`). |
| Benachrichtigungen | (nicht genannt) | **Lokale** Terminerinnerungen (`SmartNotificationService.swift`). |
| Widget | (nicht genannt) | Widget-Erweiterung mit App-Group `group.com.schulnoten.shared`. |
| Analytics/Tracking | Keine | **Bestätigt** – keine SDKs gefunden. |

Die Datenschutzerklärung in der App wurde **entsprechend dem Code** formuliert, nicht blind nach den Angaben.

---

# Open-Source-Lizenzen – Übersicht

**Stand:** 25. August 2026  
**Projekt:** GradeAim (SchulNoten.xcodeproj)

## Ergebnis der Dependency-Analyse

| Prüfbereich | Ergebnis |
|-------------|----------|
| Swift Package Manager | Keine Pakete |
| CocoaPods | Nicht vorhanden |
| Carthage | Nicht vorhanden |
| Vendored Binaries | Keine |
| Externe QR-Bibliotheken | Keine (Core Image + AVFoundation) |

**Fazit:** Es sind **keine Open-Source-Bibliotheken von Drittanbietern** eingebunden, für die MIT-/Apache-/GPL-Lizenztexte in der App angezeigt werden müssten.

## Apple-Systemframeworks (Auswahl)

Diese werden mit iOS bereitgestellt und unterliegen den Apple-Entwicklervereinbarungen:

| Framework | Verwendung in GradeAim |
|-----------|------------------------|
| SwiftUI / UIKit | Benutzeroberfläche |
| Foundation | Daten, Persistenz |
| AVFoundation | QR-Scanner, Splash-Audio |
| Vision | Zeugnis-OCR |
| PhotosUI | Zeugnis-Fotoauswahl |
| UserNotifications | Lokale Erinnerungen |
| WidgetKit | Home-Screen-Widget |
| MultipeerConnectivity | Peer-Sync (große Payloads) |
| CryptoKit | AES-GCM Verschlüsselung |
| Compression | Zlib-Kompression vor Verschlüsselung |
| Core Image | QR-Code-Generierung |

**Lizenz:** Apple SDK License Agreement – keine separate OSS-Attribution in der App üblich.

## Assets – Lizenzstatus

| Asset | Status |
|-------|--------|
| GradeAimLogo.jpg | **PRÜFEN** – keine dokumentierte Herkunft |
| AppIcon (AppleIcon besser.jpg) | **PRÜFEN** – EXIF „Screenshot“, keine Lizenzdoku |
| SF Symbols | Apple-Lizenz |
| Splash-Töne | Programmatisch erzeugt (kein Sample) |
| Zielscheiben-Grafik | Im Projekt gezeichnet |

## NOTICE-Pflichten

Derzeit **keine** separaten NOTICE-Dateien von Drittanbietern erforderlich.

Bei künftigen OSS-Dependencies: Lizenztext vollständig übernehmen, Copyright-Zeilen beibehalten, ggf. NOTICE-Datei ergänzen und in der App unter „Open-Source-Lizenzen“ verlinken.

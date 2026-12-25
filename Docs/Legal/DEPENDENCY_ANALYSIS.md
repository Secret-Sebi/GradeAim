# Interne Übersicht – Drittanbieter & Dependencies

**Stand:** 25. August 2026  
**Projekt:** `/Users/jankhudaida/Projects/color-click-screen`  
**Xcode-Target:** SchulNoten (GradeAim)

---

## Package Manager

| System | Ergebnis |
|--------|----------|
| Swift Package Manager | Keine Abhängigkeiten |
| CocoaPods | Nicht vorhanden |
| Carthage | Nicht vorhanden |
| Package.resolved | Nicht vorhanden |

**Fazit:** Keine externen OSS-Dependencies.

---

## Apple Frameworks (App)

| Framework | Datei(en) | Zweck | Berechtigung |
|-----------|-----------|-------|--------------|
| SwiftUI | Views | UI | – |
| UIKit | App, Scanner, Layout | UI, Kamera-Preview | – |
| Foundation | Models, Services | Basis | – |
| Combine | Splash, TargetBoard | Timer | – |
| AVFoundation | SplashPianoSound, DataSyncView | Audio, QR-Kamera | Kamera |
| Vision | DocumentScanService | OCR | – (on-device) |
| PhotosUI | ReportCardScanView | Fotoauswahl | Fotos |
| UserNotifications | SmartNotificationService | Lokale Alerts | Benachrichtigungen |
| WidgetKit | SchulNotenWidgets | Widget | App Group |
| MultipeerConnectivity | DataSyncService | Peer-Sync | Lokales Netzwerk |
| CryptoKit | DataSyncService | AES-GCM | – |
| Compression | DataSyncService | zlib | – |
| Core Image | DataSyncService | QR-Generierung | – |
| CoreGraphics | TargetBoardMath | Geometrie | – |

---

## Entitlements

| Entitlement | Target | Wert |
|-------------|--------|------|
| application-groups | App + Widget | `group.com.schulnoten.shared` |

---

## Info.plist / Purpose Strings

| Key | Wert (DE) |
|-----|-----------|
| NSCameraUsageDescription | Zum Scannen von Zeugnissen und Prüfungsplänen |
| NSPhotoLibraryUsageDescription | Zum Importieren von Zeugnissen und Prüfungsplänen |
| NSLocalNetworkUsageDescription | Für die sichere Übertragung deiner Grade-Aim-Daten zwischen Geräten in der Nähe. |
| NSBonjourServices | `_gradeaimsync._tcp` |

---

## Privacy Manifest

| Datei | Inhalt |
|-------|--------|
| `SchulNoten/PrivacyInfo.xcprivacy` | NSPrivacyTracking=false; UserDefaults CA92.1 |

---

## Externe Netzwerkverbindungen

| Typ | Vorhanden? |
|-----|------------|
| HTTP/HTTPS APIs | Nein |
| Entwickler-Server | Nein |
| MultipeerConnectivity (lokal) | Ja (Peer-Sync) |
| iCloud/CloudKit | Nein |

---

## Tracking / Analytics / Ads

| SDK | Vorhanden? |
|-----|------------|
| Firebase | Nein |
| Google Analytics | Nein |
| Crashlytics/Sentry | Nein |
| AdMob/Werbung | Nein |

---

## Assets mit unklarer Lizenz

| Asset | Status |
|-------|--------|
| GradeAimLogo.jpg | PRÜFEN |
| AppleIcon besser.jpg | PRÜFEN |

---

## Orphan Code (nicht im Build)

| Pfad | Hinweis |
|------|---------|
| `ColorClick/` | Separates Demo-Projekt, nicht in Xcode |

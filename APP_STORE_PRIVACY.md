# APP_STORE_PRIVACY.md – GradeAim

**Stand:** 25. August 2026  
**Basis:** Code-Review des Projekts `SchulNoten` (Display Name: GradeAim)  
**Hinweis:** Keine Rechtsberatung. Angaben in App Store Connect müssen mit der veröffentlichten App übereinstimmen.

---

## Kurzfassung

| Frage | Antwort (Betreiber-Perspektive) |
|-------|----------------------------------|
| Sammeln die Betreiber Nutzerdaten auf eigenen Servern? | **Nein** |
| Werden Daten zum Tracking verwendet? | **Nein** |
| Werden Analytics eingesetzt? | **Nein** |
| Werden Werbe-SDKs eingesetzt? | **Nein** |
| Bleiben Nutzer-Inhalte lokal? | **Ja** (auf dem Gerät) |
| Gibt es ein Benutzerkonto bei den Betreibern? | **Nein** |

---

## Was die App technisch verarbeitet (Code-basiert)

### Vom Nutzer freiwillig eingegeben (lokal in `schulnoten_data.json`)

Noten, Fächer, Schulprofil, Kalender, Fehlzeiten, Stundenplan, Abi-Daten, Einstellungen — **nicht an die Betreiber übermittelt**.

### Automatisch auf dem Gerät

- Widget-Snapshot in App Group `group.com.schulnoten.shared`
- Lokale Benachrichtigungen (UserNotifications)
- Kamera-Frames für QR-Scan (AVFoundation)
- Fotos für Zeugnis-OCR (PhotosUI + Vision)

### QR-Sync (`DataSyncService.swift`)

- **Inline:** verschlüsselte Payload im QR
- **Peer:** QR + MultipeerConnectivity im lokalen Netzwerk
- **Kein Betreiber-Server**

---

## Was GradeAim nicht sammelt (Betreiber)

- Kein Firebase, Google Analytics, Sentry, Crashlytics
- Keine Nutzerprofile, keine Werbeprofile
- Keine serverseitige Speicherung
- Keine iCloud/CloudKit-Sync

---

## Dependencies / Drittanbieter-SDKs

| Prüfung | Ergebnis |
|---------|----------|
| Swift Package Manager | Keine Pakete |
| CocoaPods | Nicht vorhanden |
| Externe OSS-Bibliotheken | **Keine** |
| Werbe-/Analytics-SDKs | **Keine** |

Apple-Systemframeworks (SwiftUI, AVFoundation, Vision, MultipeerConnectivity, …) sind Teil von iOS — keine separaten OSS-Lizenzen in der App erforderlich.

---

## App Store Connect → App Privacy (voraussichtlich)

### „Do you collect data from this app?“

Aus Sicht des Betreibers (Jan Khudaida), da **keine Daten an Betreiber-Server** gehen:

**Voraussichtlich: Nein** — „Data Not Collected“ durch den Betreiber.

*(Apple kann bei lokal verarbeiteten Daten andere Kategorien abfragen; konsistent zur Datenschutzerklärung bleiben.)*

### Tracking

**Nein** — `NSPrivacyTracking = false` in `PrivacyInfo.xcprivacy`

### Daten mit Nutzer verknüpft (durch Betreiber)

**Nein** — kein Account, kein Server

### An Dritte übertragen (durch Betreiber)

**Nein**

---

## Pflichten vor Submit

1. **Privacy Policy URL** — öffentlich hosten (`PRIVACY_POLICY.md`)
2. **App Privacy Questionnaire** ausfüllen
3. **Export Compliance** — App nutzt AES (CryptoKit); in App Store Connect beantworten
4. **Support-E-Mail:** jan.khairi@icloud.com

---

## iOS-Berechtigungen (Info.plist / Build Settings)

| Key | Zweck |
|-----|-------|
| `NSCameraUsageDescription` | QR-Code scannen beim Datentransfer |
| `NSPhotoLibraryUsageDescription` | Zeugnisbilder importieren |
| `NSLocalNetworkUsageDescription` | Peer-Sync (MultipeerConnectivity) |
| `NSBonjourServices` | `_gradeaimsync._tcp` |

Benachrichtigungen: Runtime-Prompt, kein separater Info.plist-Key.

---

## Privacy Manifest

Datei: `SchulNoten/PrivacyInfo.xcprivacy`

- `NSPrivacyTracking`: false
- `NSPrivacyCollectedDataTypes`: leer
- Required Reason API: UserDefaults **CA92.1**

---

## Entitlements

- App Group: `group.com.schulnoten.shared` (Widget)

Kein iCloud, kein Push-Entitlement.

# LEGAL_REVIEW.md – GradeAim

**Stand:** 25. August 2026  
**Erstellt auf Basis einer Code-Analyse**

> **Wichtig:** Dies ist **keine Rechtsberatung** und **keine Garantie** für App-Store-Freigabe oder rechtliche Vollständigkeit. Die endgültige rechtliche Verantwortung liegt beim Betreiber **Jan Khudaida**.

---

## Was ist bereits erledigt?

| Punkt | Status |
|-------|--------|
| Datenschutzerklärung (DE) in der App | Mehr → Rechtliches → Datenschutzerklärung |
| Impressum in der App | Mehr → Rechtliches → Impressum |
| Vollständige Betreiberadresse (81829 München, Jan Khudaida) | In App + `PRIVACY_POLICY.md` + `IMPRESSUM.md` |
| Keine künstliche Open-Source-Lizenzseite | Entfernt — keine Drittanbieter-Libraries |
| Privacy Manifest | `SchulNoten/PrivacyInfo.xcprivacy` |
| Kamera-Purpose-String | An QR-Sync angepasst |
| Markdown für Web-Hosting | `PRIVACY_POLICY.md`, `IMPRESSUM.md` |
| App Store Vorbereitung | `APP_STORE_PRIVACY.md` |
| Checklisten | `RELEASE_LEGAL_CHECKLIST.md`, `FUTURE_ADS.md` |

---

## Was wurde im Code gefunden?

### Deine Angaben — größtenteils korrekt

- Kein Benutzerkonto, kein Login ✓
- Kein Entwickler-Server, kein Backend, kein CloudKit, kein iCloud-Sync ✓
- Lokale Speicherung (`schulnoten_data.json`) ✓
- Kein Firebase, Analytics, Tracking, Crash-Reporting ✓
- Keine externen OSS-Libraries / SDKs ✓

### Wichtige Präzisierung zur QR-Funktion

Die QR-Übertragung nutzt **keine Server des Entwicklers** — das stimmt.

**Zusätzlich im Code:** Bei größeren Datenmengen (**Peer-Modus**) wird der Payload **direkt zwischen zwei iPhones** über **Apple MultipeerConnectivity** im **lokalen Netzwerk** übertragen (Bonjour `gradeaimsync`). Das ist **kein externer Dienst des Entwicklers**, aber **keine reine QR-only-Übertragung** in jedem Fall.

| Modus | Technik |
|-------|---------|
| Inline | Alles im QR-Code (verschlüsselt) |
| Peer | QR + lokales Netzwerk zwischen Geräten |

Dies ist in der Datenschutzerklärung dokumentiert.

### Weitere im Code vorhandene Funktionen (nicht in allen Angaben genannt)

| Funktion | Technik |
|----------|---------|
| Zeugnis-Import | **Fotos** (PhotosPicker) + **Vision OCR** — nicht Kamera |
| Terminerinnerungen | Lokale Benachrichtigungen |
| Widget | App Group `group.com.schulnoten.shared` |

---

## Welche Daten verarbeitet die App tatsächlich?

### Freiwillig vom Nutzer eingegeben (lokal)

Noten, Fächer, Schulname, Profil, Kalender, Fehlzeiten, Stundenplan, Abi-Daten — **können personenbezogen sein**, werden **nicht an den Entwickler übermittelt**.

### Automatisch auf dem Gerät

Lokale Datei, Widget-Daten, Benachrichtigungen, Kamera-Frames (QR), Foto-OCR (Zeugnis).

### An den Entwickler/Betreiber übermittelt

**Keine** (automatisch). Kontakt: jan.khairi@icloud.com

---

## Gibt es Drittanbieter?

| Typ | Vorhanden? |
|-----|------------|
| OSS-Libraries (SPM/CocoaPods) | **Nein** |
| Analytics/Ads/Tracking SDKs | **Nein** |
| Entwickler-Server/APIs | **Nein** |
| Apple-Systemframeworks | **Ja** (Teil von iOS) |
| Apple App Store / iOS Plattform | **Ja** (Plattformbetreiber) |

**Intern dokumentiert:** Keine Drittanbieter-Lizenzen erforderlich, da keine fremden Libraries, SDKs oder sonstigen lizenzpflichtigen Drittanbieter-Komponenten gefunden wurden.

---

## Sind Open-Source-Lizenzen erforderlich?

**Nein** — für die aktuelle App-Version nicht. Es sind keine fremden OSS-Bibliotheken eingebunden. Eine Lizenzseite in der App wäre unnötig und wurde **nicht** erstellt.

Apple-Systemframeworks unterliegen Apples SDK-Bedingungen — das ist Standard für jede iOS-App und erfordert keine separate OSS-Seite im Projekt.

---

## Fehlt etwas für den App Store?

| Pflicht/Empfehlung | Status |
|--------------------|--------|
| Datenschutzerklärung in der App | ✓ |
| Impressum in der App | ✓ |
| **Privacy Policy URL (Web)** | **Du musst noch hosten** |
| App Privacy in App Store Connect | Du musst ausfüllen |
| Export Compliance (AES) | Du musst beantworten |
| Anwaltliche Prüfung | **Empfohlen**, nicht erledigt |

---

## Was musst du selbst noch machen?

1. **`PRIVACY_POLICY.md` online veröffentlichen** und URL in App Store Connect eintragen
2. **App Store Connect App Privacy** ausfüllen (`APP_STORE_PRIVACY.md`)
3. **Export Compliance** klären (Verschlüsselung im Sync)
4. **Impressum + Datenschutz anwaltlich prüfen** lassen
5. **Logo und App Icon** — Herkunft/Rechte dokumentieren (im Projekt nicht belegt)
6. Optional: **Schulferien-/Schulverzeichnis-Daten** — Quellen prüfen

---

## Welche URL musst du bereitstellen?

Apple verlangt eine **öffentlich erreichbare Datenschutz-URL**. Es ist **keine Domain** im Projekt hinterlegt. Mögliche Optionen (deine Entscheidung):

- Eigene Website
- GitHub Pages / statische Hosting-Seite
- Anderer Hosting-Dienst

Inhalt: `PRIVACY_POLICY.md` (oder identischer Text wie In-App).

---

## Vor endgültigem Release prüfen

- [ ] Web-URL live und erreichbar
- [ ] App Store Metadaten stimmen mit Datenschutz überein
- [ ] Keine Werbung in Datenschutz behauptet (aktuell korrekt: keine)
- [ ] Assets-Rechte geklärt
- [ ] Anwalt (optional aber empfohlen)

---

## Was ändert sich bei späterer Werbung?

Siehe `FUTURE_ADS.md`: SDK-Dokumentation, Datenschutz, App Privacy, ggf. ATT/Einwilligungen, ggf. Lizenztexte des SDKs.

---

## NOCH ZU KLÄREN (rechtlich)

| Thema | Warum unklar |
|-------|--------------|
| Impressumspflicht für kostenlose App | Abhängig von Einordnung — **Anwalt** |
| Urheberrecht Schulferien-/Schuldaten | Quellen nicht im Repo dokumentiert |

---

## Drittanbieter-Lizenzen — interne Dokumentation

**Keine Drittanbieter-Lizenzen erforderlich**, da keine fremden Libraries, SDKs oder sonstigen lizenzpflichtigen Drittanbieter-Komponenten gefunden wurden.

Details: `Docs/Legal/DEPENDENCY_ANALYSIS.md`

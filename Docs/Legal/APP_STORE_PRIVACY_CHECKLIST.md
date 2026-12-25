# App Store Connect – Privacy Checklist (GradeAim)

**Stand:** 25. August 2026  
**Basis:** Code-Review des SchulNoten-Projekts  
**Hinweis:** Keine Rechtsberatung. Angaben in App Store Connect müssen mit der veröffentlichten App übereinstimmen.

---

## 1. Privacy Policy URL (Pflicht)

Apple verlangt eine **öffentlich erreichbare Datenschutz-URL** in App Store Connect.

- [ ] Datenschutzerklärung online hosten (z. B. GitHub Pages, eigene Website, iCloud-öffentlicher Link)
- [ ] URL in App Store Connect eintragen
- [ ] In-App-Text und Web-Text synchron halten

**Aktuell:** Datenschutz nur in der App unter Mehr → Rechtliches. **Für den Store fehlt noch eine Web-URL.**

Quelltext zum Hosten: `Docs/Legal/PRIVACY_POLICY.de.md` (und optional EN)

---

## 2. App Privacy (Nutrition Labels) – voraussichtliche Angaben

### Sammelt die App Daten?

Aus Sicht des **Entwicklers** (kein Server, kein Analytics):

| Frage | Voraussichtliche Antwort | Begründung |
|-------|--------------------------|------------|
| Sammelt ihr Daten von dieser App? | **Nein** (oder nur „nicht verknüpft“) | Keine Übermittlung an Entwickler-Server |
| Werden Daten zum Tracking verwendet? | **Nein** | Kein Tracking-SDK, `NSPrivacyTracking = false` |
| Werden Daten mit der Identität des Nutzers verknüpft? | **Nein** (durch Entwickler) | Kein Account, kein Server |

**Wichtig:** Apple unterscheidet zwischen Daten, die **an euch als Betreiber** gehen, und Daten, die **nur auf dem Gerät** bleiben. GradeAim übermittelt Inhalte nicht an Jan Khudaida.

### Falls Apple nach „Data Types“ fragt (on-device only)

Nutzer können freiwillig eingeben (lokal gespeichert, nicht an Entwickler übermittelt):

- User Content (Noten, Fächer, Termine) – **nicht collected by developer**
- Photos/Camera – nur für App-Funktion on-device (QR, Zeugnis-Import)

### Drittanbieter, die Daten erhalten

| Dritter | Erhält Nutzerdaten? |
|---------|---------------------|
| Entwickler/Betreiber (Jan Khudaida) | Nein (automatisch) |
| Apple (Plattform) | Betriebssystem/App Store – eigene Apple-Richtlinien |
| Werbe-/Analytics-SDKs | Keine |

---

## 3. Export Compliance (Verschlüsselung)

Die App nutzt **AES-256-GCM** (CryptoKit) für Sync und **MultipeerConnectivity** mit Verschlüsselung.

- [ ] In App Store Connect Fragebogen zur Export Compliance beantworten
- [ ] Prüfen, ob **ITSAppUsesNonExemptEncryption** in Info.plist gesetzt werden soll (oft „exempt“ bei Standard-Krypto)

**Aktuell:** `ITSAppUsesNonExemptEncryption` ist **nicht** in Info.plist gesetzt.

---

## 4. Age Rating / Kinder

- App richtet sich an Schüler (ggf. Minderjährige)
- [ ] Altersfreigabe in App Store Connect passend wählen
- [ ] Kein gezieltes Tracking Minderjähriger (aktuell kein Tracking)

---

## 5. Berechtigungen vs. Store-Beschreibung

| Berechtigung | Purpose String (DE) | Funktion im Code |
|--------------|---------------------|------------------|
| Kamera | Zeugnisse/Prüfungspläne scannen | **Primär QR-Import**; Zeugnis nutzt Fotos |
| Fotos | Zeugnisse/Prüfungspläne importieren | PhotosPicker Zeugnis-Import |
| Lokales Netzwerk | Grade-Aim-Daten in der Nähe | MultipeerConnectivity Peer-Sync |

**Empfehlung:** Kamera-Purpose String prüfen/anpassen, damit er QR-Sync korrekt beschreibt (optional, technisch-rechtlich sinnvoll).

---

## 6. Support-URL / Marketing-URL

- [ ] Support-Kontakt: jan.khairi@icloud.com (in App Store Connect eintragen)
- [ ] Optional: Marketing-Website

---

## 7. Widget Extension

Widget (`SchulNotenWidgets`) liest Snapshot aus App Group – **keine zusätzliche Datensammlung durch Entwickler**.

---

## 8. Checkliste vor Submit

- [ ] Privacy Policy URL live
- [ ] App Privacy Fragen beantwortet (konsistent mit Datenschutzerklärung)
- [ ] Export Compliance geklärt
- [ ] Screenshots/Metadaten ohne irreführende Datenschutz-Aussagen
- [ ] Keine Platzhalter in Impressum/Datenschutz (PLZ/Ort ergänzen)

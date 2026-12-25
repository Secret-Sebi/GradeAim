# App Store Connect – Datenschutz einreichen (GradeAim)

**Stand:** 1. September 2026  
**Betreiber:** Jan Khudaida · jan.khairi@icloud.com

---

---

## Support URL (Pflichtfeld in App Store Connect)

Apple verlangt eine **öffentlich erreichbare HTTPS-URL** für Support.

### Empfohlene URL (nach GitHub Pages)

```
https://<DEIN-GITHUB-BENUTZERNAME>.github.io/<REPO-NAME>/Docs/Legal/support.html
```

**Beispiel** (Repo `gradeaim-legal`, Benutzer `jankhudaida`):

```
https://jankhudaida.github.io/gradeaim-legal/Docs/Legal/support.html
```

**Englische Version** (optional):

```
https://jankhudaida.github.io/gradeaim-legal/Docs/Legal/support-en.html
```

### Wo in App Store Connect eintragen?

1. [appstoreconnect.apple.com](https://appstoreconnect.apple.com) → **Apps** → GradeAim
2. **App-Informationen** (App Information)
3. Feld **Support-URL** / **Support URL**
4. Die HTTPS-URL einfügen (Deutsch reicht für den deutschen Store)

---

## Privacy Policy URL (Pflichtfeld in App Store Connect)

Apple verlangt eine **öffentlich erreichbare HTTPS-URL** zur Datenschutzerklärung.

### Empfohlene URL (nach GitHub Pages)

Wenn du die Datei `Docs/Legal/privacy-policy.html` per **GitHub Pages** veröffentlichst:

```
https://<DEIN-GITHUB-BENUTZERNAME>.github.io/<REPO-NAME>/Docs/Legal/privacy-policy.html
```

**Beispiel** (Repo `gradeaim-legal`, Benutzer `jankhudaida`):

```
https://jankhudaida.github.io/gradeaim-legal/Docs/Legal/privacy-policy.html
```

**Englische Version** (optional, für internationale Stores):

```
https://jankhudaida.github.io/gradeaim-legal/Docs/Legal/privacy-policy-en.html
```

> **Hinweis:** Im Projekt ist aktuell **kein Git-Remote** konfiguriert. Die URL wird erst gültig, nachdem du die HTML-Datei online hostest (siehe Schritte unten).

---

## In 5 Minuten online stellen (GitHub Pages)

### Variante A – Neues Mini-Repo (empfohlen, am einfachsten)

1. Auf [github.com](https://github.com) einloggen
2. **New repository** → Name z. B. `gradeaim-legal` → Public → Create
3. Diese Dateien hochladen (Drag & Drop im Browser):
   - `Docs/Legal/privacy-policy.html`
   - `Docs/Legal/privacy-policy-en.html` (optional)
   - `Docs/Legal/support.html`
   - `Docs/Legal/support-en.html` (optional)
4. **Settings → Pages**
   - Source: **Deploy from a branch**
   - Branch: **main** → Folder: **/ (root)** → Save
5. Nach 1–2 Minuten testen: URL im Browser öffnen
6. Die URL aus dem Abschnitt oben in App Store Connect eintragen

### Variante B – Bestehendes Projekt-Repo

1. Projekt auf GitHub pushen (falls noch nicht geschehen)
2. GitHub Pages wie oben aktivieren (Branch `main`, Root)
3. URL:

```
https://<BENUTZER>.github.io/color-click-screen/Docs/Legal/privacy-policy.html
```

---

## Wo in App Store Connect eintragen?

1. [appstoreconnect.apple.com](https://appstoreconnect.apple.com) → **Apps** → GradeAim
2. **App-Informationen** (App Information)
3. Feld **Datenschutzrichtlinie** / **Privacy Policy URL**
4. Die HTTPS-URL einfügen (Deutsch reicht für den deutschen Store)
5. Speichern

Zusätzlich unter **App-Datenschutz** (App Privacy):

---

## App Privacy – empfohlene Antworten

Aus Sicht des Betreibers (Jan Khudaida), da **keine Daten an Server des Betreibers** gehen:

| Frage | Antwort |
|-------|---------|
| **Do you or your third-party partners collect data from this app?** | **No** → „Data Not Collected“ |
| **Is data used to track users?** | **No** |
| **Third-party advertising / analytics SDKs?** | **No** |

**Begründung:** Noten, Fächer, Kalender usw. werden nur **lokal auf dem Gerät** gespeichert. Kein Firebase, kein Analytics, kein Backend, kein Benutzerkonto beim Betreiber.

**Tracking:** `NSPrivacyTracking = false` in `SchulNoten/PrivacyInfo.xcprivacy`

---

## Weitere Pflichtfelder in App Store Connect

| Feld | Wert |
|------|------|
| **Support-URL** | `https://jankhudaida.github.io/gradeaim-legal/Docs/Legal/support.html` (nach Hosting) |
| **Support-E-Mail** | jan.khairi@icloud.com |
| **Export Compliance** | App nutzt AES (CryptoKit) – Fragebogen in Connect ausfüllen |
| **Privacy Manifest** | Bereits vorhanden: `SchulNoten/PrivacyInfo.xcprivacy` |

---

## In der App (bereits vorhanden)

Die Datenschutzerklärung ist in der App erreichbar unter:

**Mehr → Rechtliches → Datenschutzerklärung**

(DE/EN je nach App-Sprache)

---

## Dateien in diesem Projekt

| Datei | Zweck |
|-------|--------|
| `PRIVACY_POLICY.md` | Deutsche Vollversion (Markdown) |
| `PRIVACY_POLICY.en.md` | Englische Vollversion |
| `Docs/Legal/privacy-policy.html` | **Zum Hosten für Apple (DE)** |
| `Docs/Legal/privacy-policy-en.html` | Englische HTML-Version |
| `Docs/Legal/support.html` | **Support-Seite für Apple (DE)** |
| `Docs/Legal/support-en.html` | Englische Support-Seite |
| `SchulNoten/Legal/LegalDocumentContent.swift` | In-App-Text |
| `APP_STORE_PRIVACY.md` | Technische Detail-Checkliste |

---

## Checkliste vor Submit

- [ ] `privacy-policy.html` online erreichbar (HTTPS, Browser-Test)
- [ ] `support.html` online erreichbar (HTTPS, Browser-Test)
- [ ] Privacy Policy URL in App Store Connect → App-Informationen eingetragen
- [ ] Support URL in App Store Connect → App-Informationen eingetragen
- [ ] App Privacy Fragebogen ausgefüllt („Data Not Collected“)
- [ ] Support-E-Mail: jan.khairi@icloud.com
- [ ] In-App-Text und Web-Text stimmen überein (Stand: 1. September 2026)

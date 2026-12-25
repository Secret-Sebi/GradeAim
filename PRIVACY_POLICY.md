# Datenschutzerklärung für GradeAim

**Stand:** 1. September 2026

Diese Datenschutzerklärung gilt für die iOS-App **GradeAim** (Bundle: SchulNoten).

---

## 1. Verantwortlicher / Betreiber

**Jan Khudaida**  
Georg-Kerschensteiner-Straße 16  
81829 München  
Deutschland  

E-Mail: [jan.khairi@icloud.com](mailto:jan.khairi@icloud.com)

Jan Khudaida ist Betreiber und Verantwortlicher der App GradeAim. Es besteht keine Firma, GmbH, UG oder andere juristische Person hinter der App.

**Kontakt für datenschutzrechtliche Anfragen:** jan.khairi@icloud.com

---

## 2. Überblick

GradeAim ist eine kostenlose iOS-App zur Verwaltung von Schulnoten. Die App ist derzeit ohne Werbung, ohne In-App-Käufe, ohne Benutzerkonto, ohne Registrierung, ohne Login und ohne Passwort.

Der Betreiber setzt keine Analytics-, Tracking-, Werbe- oder Crash-Reporting-Dienste ein. Es findet keine automatische Übermittlung von Nutzerdaten an den Betreiber statt.

Der Betreiber betreibt keinen eigenen Server, keine eigene Datenbank, kein Backend, keine Cloud-Datenbank, kein CloudKit und keine iCloud-Synchronisierung.

---

## 3. Welche Daten werden verarbeitet?

### a) Von dir freiwillig eingegebene Daten (lokal, nicht an den Betreiber übermittelt)

Du entscheidest selbst, welche Informationen du eingibst. Es besteht keine Pflicht, personenbezogene Daten einzugeben, damit die grundlegenden Funktionen der App genutzt werden können.

Beispiele:

- Schulnoten und Leistungsdaten
- Fächer, Kurse und Gewichtungen
- Schul- und Profilangaben (Bundesland, Schulname, Jahrgangsstufe, Schuljahr, persönliches Ziel)
- Kalendertermine, Fehlzeiten, Stundenplan
- Abi-Prüfungsdaten
- Benachrichtigungseinstellungen

Je nach Inhalt können diese Angaben personenbezene sein. Der Betreiber erhält sie nicht.

### b) Technisch auf dem Gerät verarbeitete Daten (nicht an den Betreiber übermittelt)

- Lokale Datei `schulnoten_data.json` (App-Dokumente auf deinem Gerät)
- Widget-Daten in der App-Group `group.com.schulnoten.shared` (nur zwischen App und Widget auf demselben Gerät)
- Optionale lokale Benachrichtigungen auf Basis deiner Termine (kein Push-Server des Betreibers)
- Kurzzeitige Verarbeitung von Kamerabildern beim QR-Import
- Kurzzeitige Verarbeitung von Fotos beim Zeugnis-Import (Texterkennung über Apple Vision, ausschließlich auf dem Gerät)

### c) Keine Erhebung durch den Betreiber

GradeAim übermittelt keine Nutzerdaten an den Betreiber. Es gibt kein Firebase, kein Google Analytics, kein Sentry, kein Crashlytics, kein eigenes Analytics-System, kein Tracking, keine Nutzerprofile und keine Werbeprofile.

---

## 4. Kein Benutzerkonto

Es gibt keine Registrierung, keinen Login, kein Passwort und keine Anmeldung über Apple, Google oder andere Anbieter. Die App funktioniert vollständig ohne Benutzerkonto.

---

## 5. Zwecke der Verarbeitung

- Bereitstellung der App-Funktionen (Notenverwaltung, Kalender, Stundenplan, Abi-Bereich, Widget)
- Lokale Erinnerungen zu Terminen (sofern du Benachrichtigungen erlaubst)
- Import von Zeugnisdaten aus von dir ausgewählten Fotos (OCR auf dem Gerät)
- Geräteübergreifende Datenübernahme auf deinen Wunsch (siehe Abschnitt 6)

**Rechtsgrundlagen (DSGVO):** Art. 6 Abs. 1 lit. b DSGVO (Nutzung der App) und Art. 6 Abs. 1 lit. a DSGVO (Einwilligungen für Kamera, Fotos, Benachrichtigungen, lokales Netzwerk).

---

## 6. Datenübertragung per QR-Code (keine Server des Betreibers)

Unter „Daten synchronisieren“ kannst du deine lokal gespeicherten App-Daten von einem iPhone auf ein anderes übertragen. Dabei werden keine Server des Betreibers verwendet.

| Modus | Funktion |
|-------|----------|
| **Inline** | Verschlüsselte Daten im QR-Code (`GAIM1:`), Scan per Kamera |
| **Peer** | QR enthält Schlüssel/Transfer-ID; Payload zusätzlich per MultipeerConnectivity im lokalen Netzwerk (Bonjour `gradeaimsync`) |

Verschlüsselung: AES-256-GCM (Apple CryptoKit) sowie Session-Verschlüsselung von MultipeerConnectivity.

Die Übertragung startest nur du. Der Betreiber kann sie weder mitlesen noch speichern.

---

## 7. iOS-Berechtigungen

| Berechtigung | Zweck |
|--------------|-------|
| Kamera | QR-Code scannen beim Datenimport |
| Fotos | Zeugnisbilder auswählen |
| Lokales Netzwerk | Peer-Modus der Datensynchronisation |
| Benachrichtigungen | Lokale Terminerinnerungen |

---

## 8. Speicherdauer und Löschung

Deine Daten verbleiben auf dem Gerät, bis du sie in der App löschst oder die App deinstallierst. In GradeAim kannst du alle lokalen Daten über „App zurücksetzen“ entfernen.

---

## 9. Weitergabe an Dritte

Der Betreiber gibt keine von dir eingegebenen App-Inhalte an Dritte weiter.

Apple stellt als Plattformbetreiber die iOS-Infrastruktur bereit (App Store, Betriebssystem). Apple kann hierfür eigene Datenverarbeitungen vornehmen; diese unterliegen den Datenschutzbestimmungen von Apple.

In der App sind keine Drittanbieter-Analytics-, Werbe-, Tracking- oder Crash-Reporting-SDKs integriert.

---

## 10. Nutzung durch Minderjährige

GradeAim kann auch von Schülerinnen und Schülern genutzt werden. Es gibt kein Benutzerkonto beim Betreiber und keine automatische Datenübermittlung an den Betreiber. Erziehungsberechtigte sollten die Nutzung begleiten.

---

## 11. Deine Rechte nach der DSGVO

Soweit die DSGVO anwendbar ist, hast du insbesondere Rechte auf Auskunft, Berichtigung, Löschung, Einschränkung der Verarbeitung, Widerspruch und Datenübertragbarkeit.

**Kontakt:** jan.khairi@icloud.com

Da der Betreiber keinen Zugriff auf deine lokal gespeicherten App-Inhalte hat, können viele Anfragen nur durch die Verwaltung der Daten auf deinem Gerät erfüllt werden.

---

## 12. Änderungen

Diese Datenschutzerklärung kann bei Funktionsänderungen der App angepasst werden. Es gilt die Fassung mit obigem Stand. Aktualisierte Fassungen werden in der App unter **Mehr → Rechtliches** bereitgestellt.

---

## 13. Keine Werbung (aktueller Stand)

Derzeit ist keine Werbung in GradeAim integriert.

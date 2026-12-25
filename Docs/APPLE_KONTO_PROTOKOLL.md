# GradeAim: Protokoll der Apple-Konto-Anmeldung

Stand: 5. Dezember 2026. App-Name: GradeAim (Xcode-Target SchulNoten). Bundle-ID: `de.jankhudaidagradeaim.app`. Team-ID: `H57QVHKRVA`.

Dieses Dokument beschreibt nur den aktuellen Stand der Apple-Anmeldung auf dem iPhone. Es enthält keine Schlüssel, keine Tokens und keine Passwörter.

## Auftrag

Die Apple-Anmeldung soll funktionieren, bevor ein Server (Supabase) angeschlossen wird.

Gewollt:

- Neue Nutzer sehen die Anmeldung am Anfang freiwillig. „Weiter“ startet die App ohne Konto.
- Nutzer mit einem Update behalten ihre schon vorhandenen Noten.
- In den Einstellungen steht der offizielle weiße Apple-Button direkt unter dem Ziel, nicht in einem Untermenü.
- Wer mit dem falschen Apple-Konto angemeldet ist, kann sich von diesem Apple-Konto abmelden und sich danach mit einem anderen Apple-Konto anmelden. Die Noten auf diesem iPhone bleiben dabei erhalten und werden dem nächsten Apple-Konto auf diesem Gerät zugeordnet.
- „Konto löschen“ darf keinen Fehler `Not Authenticated` zeigen.
- „Anderes GradeAim-Konto öffnen“ gibt es nicht mehr.
- Kleine Statustexte wie „Offline“, Sync-Hinweise und Erklärtexte unter den Buttons gibt es auf diesem Bildschirm nicht mehr.

Bewusst noch nicht gebaut:

- Supabase-Anmeldung und Cloud-Sync über mehrere Geräte.
- Ein eigenes GradeAim-Konto, das unabhängig von der Apple-ID auf einem Server liegt.

## Warum kein Server nötig ist

„Mit Apple anmelden“ prüft die Person über Apple. Dafür braucht das iPhone im Moment des Tippens kurz Internet, weil Apple die Anmeldung bestätigt.

Die Noten selbst liegen weiterhin lokal in der App (`schulnoten_data.json` im Dokumente-Ordner des Geräts). Solange Supabase nicht konfiguriert ist, schickt die App das Apple-Token nicht an einen eigenen Server und legt kein Cloud-Konto an.

Die Apple-Benutzerkennung (`ASAuthorizationAppleIDCredential.user`) wird nur im Schlüsselbund dieses iPhones gespeichert. Damit merkt sich die App, dass diese Person auf diesem Gerät angemeldet ist.

Ein Konto auf einem zweiten Gerät braucht später einen Server. Das ist der noch offene Supabase-Schritt.

## Wo der Button liegt

Profil-Tab, direkt unter der Karte „Ziel“:

- Nicht angemeldet: offizieller weißer `ASAuthorizationAppleIDButton` („Mit Apple anmelden“), volle Breite, 50 Punkt hoch.
- Angemeldet: nur zwei Aktionen, „Von diesem Apple-Konto abmelden“ und „Konto löschen“.

Dieselbe freiwillige Apple-Schaltfläche steht auf dem ersten Onboarding-Bildschirm. „Weiter“ überspringt die Anmeldung.

Es gibt keinen Menüpunkt mehr namens „Konto & Synchronisation“.

## Ablauf: Mit Apple anmelden

1. `AccountAuthService.signInWithApple()` öffnet das Apple-Fenster (Nonce, Scopes Name und E-Mail).
2. Bricht die Person ab, passiert nichts und es kommt kein Fehlerdialog.
3. Ist Supabase nicht konfiguriert (`GradeAimCloudConfig.isConfigured == false`, also keine echte URL und kein anon-Key in `Config/Secrets.xcconfig`), wird der Apple-Token nicht an Supabase geschickt.
4. `AccountManager.applyLocalAppleSession` speichert eine lokale Sitzung im Schlüsselbund: Apple-Benutzerkennung, falls vorhanden E-Mail und Name, Flag `isLocalApple = true`. Access-Token und Refresh-Token bleiben leer.
5. Die Noten-Datei wird nicht geleert und nicht auf einen anderen Nutzer umgestellt.
6. `CloudSyncService` startet für diese Sitzung keinen Upload und keinen Download. `schedulePush`, `pullRemote` und `bootstrapAfterLogin` prüfen `isCloudSession` und tun bei einer lokalen Apple-Sitzung nichts.
7. Nach einem Neustart stellt `restoreSessionIfNeeded` die lokale Sitzung aus dem Schlüsselbund wieder her und ruft Supabase nicht auf.

Ist Supabase später konfiguriert, nimmt derselbe Button den anderen Weg: Apple-ID-Token an Supabase (`grant_type=id_token`), dann `bootstrapAfterLogin`, das vorhandene lokale Noten mit dem Cloud-Stand zusammenführt.

## Ablauf: Von diesem Apple-Konto abmelden

`AccountManager.signOutKeepingGrades`:

- Speichert die aktuellen Noten.
- Löscht die Sitzung aus dem Schlüsselbund.
- Lässt die Noten auf dem iPhone sichtbar.
- Danach erscheint wieder „Mit Apple anmelden“. Die nächste Anmeldung, auch mit einem anderen Apple-Konto, sieht dieselben lokalen Noten.

## Ablauf: Konto löschen

Früher rief „Konto löschen“ immer Supabase auf. Ohne Cloud-Token warf `validAccessToken()` `notAuthenticated`. Das war der Fehler.

Jetzt:

- Lokale Apple-Sitzung (`isLocalApple`): kein Server-Aufruf. Die Sitzung wird auf dem Gerät beendet, die Noten bleiben.
- Cloud-Sitzung: die App versucht, die Cloud-Daten und den Auth-User zu löschen. Kommt dabei `notAuthenticated`, wird die Sitzung auf dem Gerät trotzdem beendet, statt die Rohfehlermeldung zu zeigen.
- Andere Serverfehler werden noch gemeldet, damit ein echtes Cloud-Konto nicht stillschweigend liegen bleibt.

## Was entfernt wurde

- Menüpunkt und Bildschirm „Anderes GradeAim-Konto öffnen“ / `signOutToSwitchAccount`.
- Kontostatus „Offline“ und die übrigen kleinen Infozeilen (E-Mail, Sync, Hinweise) auf diesem Profil-Block.
- Der Entwicklertext, dass ohne Supabase nur die QR-Übertragung funktioniere. QR-Geräteübertragung ist in der App nicht mehr der Weg für dieses Konto.

## Relevante Dateien

- `SchulNoten/Views/Profile/ProfileView.swift` — setzt den Apple-Block direkt unter das Ziel.
- `SchulNoten/Views/Profile/AccountSyncHubView.swift` — weißer Apple-Button, Abmelden, Konto löschen.
- `SchulNoten/Views/Onboarding/OnboardingView.swift` — optionale Anmeldung auf dem ersten Bildschirm.
- `SchulNoten/Views/Auth/SignInWithAppleButtonView.swift` — offizieller Apple-Button, Stil weiß.
- `SchulNoten/Views/Auth/AccountAuthView.swift` — `AccountSignInFlow.finishApple` verzweigt lokal oder Cloud.
- `SchulNoten/Services/Cloud/AccountAuthService.swift` — Apple-Fenster und, nur wenn konfiguriert, Supabase.
- `SchulNoten/Services/Cloud/AccountManager.swift` — lokale Sitzung, Wiederherstellen, Abmelden, Löschen.
- `SchulNoten/Services/Cloud/KeychainTokenStore.swift` — Schlüsselbund, Feld `isLocalApple`.
- `SchulNoten/Services/Cloud/CloudSyncService.swift` — Sync läuft nur bei `isCloudSession`.
- `SchulNoten/Services/Cloud/GradeAimCloudConfig.swift` — Supabase gilt als konfiguriert nur mit echter URL und echtem anon-Key.
- `SchulNoten/SchulNoten.entitlements` — `com.apple.developer.applesignin` = Default.
- `SchulNoten/Services/LocalizationManager.swift` — deutsche und englische Texte.

## Grenzen, die beim Antworten nicht ignoriert werden sollen

- Die lokale Anmeldung ist kein Cloud-Konto. Ein zweites Gerät sieht diese Noten nicht.
- Apple liefert Name und E-Mail oft nur beim ersten Zustimmen. Danach kann die E-Mail leer sein.
- Die Anmeldung auf dem Simulator ist unzuverlässig. Test auf einem echten iPhone.
- Der Apple-Schlüssel (`.p8`) gehört nicht in die App und nicht in Git. Den braucht später nur Supabase.
- Dieses Protokoll beschreibt den gebauten Stand. Ein Live-Test mit einem echten zweiten Gerät und mit Supabase ist damit nicht behauptet.

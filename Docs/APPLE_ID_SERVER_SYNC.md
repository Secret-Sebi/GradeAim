# GradeAim: Apple-ID, Supabase und Noten vom iPad aufs iPhone

Stand: 5. Dezember 2026. App-Target `SchulNoten`, Anzeigename GradeAim.
Bundle-ID `de.jankhudaidagradeaim.app`, Team `H57QVHKRVA`, Marketing-Version 1.1, Build 2.

Dieses Dokument ist für eine unabhängige Prüfung geschrieben. Es beschreibt den gebauten Weg, den bestätigten Fehler, die Prüfung am 5. Dezember 2026 und die Stellen, die noch nicht auf zwei echten Geräten gelaufen sind. Es enthält keinen API-Schlüssel und kein Access-Token.

Ein älteres Protokoll (`Docs/APPLE_KONTO_PROTOKOLL.md`, Gist `f6361c6da310af52f2eb3d062caf6fc7`) beschreibt den Stand vor dem URL-Fehler und vor der späteren Oberfläche. Dieses Dokument ersetzt es für die Prüfung.

## Was der Nutzer will

Jan hat Noten auf dem iPad. Er meldet sich dort mit seiner Apple-ID an. Danach meldet er sich auf dem iPhone mit derselben Apple-ID an. Das iPhone soll die Noten vom iPad bekommen. Noten, die schon auf dem iPhone liegen, sollen dabei nicht gelöscht werden. Die App darf beim ersten Start keine Anmeldung erzwingen. Ein App-Store-Update darf vorhandene lokale Noten nicht löschen. Die App soll nicht gelöscht und neu installiert werden müssen. Ein neues Build aus Xcode wird über die bestehende App installiert. Der Documents-Ordner bleibt dabei erhalten.

## Kurzantwort

Dieselbe Apple-ID erzeugt bei nativer Anmeldung denselben Apple-`sub`. Supabase macht daraus denselben `auth.users`-Datensatz, wenn der Apple-Provider mit der Client-ID `de.jankhudaidagradeaim.app` läuft. Beide Geräte laden und speichern eine JSON-Momentaufnahme in `public.gradeaim_snapshots`, eine Zeile pro Benutzer. Das zweite Gerät lädt diese Zeile und mischt sie mit den lokalen Noten. Neuere `syncUpdatedAt` gewinnt pro Datensatz. Verschiedene IDs werden zusammengefügt, nicht ersetzt.

Das hat auf den bisher installierten Builds nicht funktioniert, weil die Serveradresse in der App nur `https:` war. Die Anmeldung blieb lokal im Schlüsselbund und hat nie etwas hochgeladen. Der Fix ist in einem neu gebauten Binary geprüft. Ein echter Apple-Token von iPad und iPhone und eine echte Snapshot-Zeile sind am 5. Dezember 2026 noch nicht beobachtet worden.

## Server

Projekt-Referenz `ncbdubvmwwysegvzhpvo`.
Basis-URL `https://ncbdubvmwwysegvzhpvo.supabase.co`.

Der Schlüssel ist ein Supabase-Publishable-Key (`sb_publishable_…`). Er liegt nur in der gitignorierten Datei `Config/Secrets.xcconfig` als `GRADEAIM_SUPABASE_ANON_KEY` und wird in die App-Info.plist gebacken. Er ist ein öffentlicher Client-Schlüssel, kein Service-Role-Key. Er steht absichtlich nicht in diesem Dokument.

Native iOS-Anmeldung braucht kein Apple-`.p8`-Geheimnis. Das `.p8` ist nur für den Web-OAuth-Flow. Der Provider in Supabase ist Authentication → Providers → Apple, Client-ID = Bundle-ID `de.jankhudaidagradeaim.app`.

SQL wurde im Dashboard ausgeführt, nicht über die CLI:

- `Backend/supabase/migrations/20250918120000_gradeaim_cloud.sql`
- `Backend/supabase/migrations/20251130120000_gradeaim_profile_on_signup.sql`

Der erste Lauf des ersten Skripts ist einmal mit `policy "profiles_select_own" already exists` fehlgeschlagen. Das Skript löscht Policies jetzt mit `DROP POLICY IF EXISTS`, bevor es sie neu anlegt. Beide Skripte sind danach laut Nutzer erfolgreich durchgelaufen.

### Tabellen

`gradeaim_profiles`

- `user_id uuid` Primärschlüssel, Verweis auf `auth.users(id)`, Cascade Delete
- `username text unique`
- `created_at`, `updated_at`

`gradeaim_snapshots`

- `user_id uuid` Primärschlüssel, derselbe Verweis
- `revision bigint` mindestens 1, Start 1
- `payload jsonb` die komplette `AppData`
- `updated_at timestamptz`

Row Level Security ist auf beiden Tabellen an. Select, Insert, Update und Delete gelten nur für `auth.uid() = user_id`.

### Funktionen

`push_gradeaim_snapshot(p_expected_revision bigint, p_payload jsonb)` läuft als `security invoker`.

- Ohne `auth.uid()`: Exception `not_authenticated`.
- Keine Zeile für diesen User: Insert mit `revision = 1`. Der erwartete Revisionsstand wird beim ersten Insert nicht verglichen. Die App schickt beim ersten Push oft `0`. Das ist absichtlich und legt die erste Zeile an.
- Zeile vorhanden und `p_expected_revision` ungleich der gespeicherten Revision: Exception `revision_conflict`, SQLSTATE `P0001`.
- Sonst: Revision plus 1, Payload ersetzen, `updated_at = now()`.

`delete_gradeaim_account_data()` löscht Snapshot und Profil des angemeldeten Users. Die Funktion existiert. In den Einstellungen gibt es keinen Knopf dafür.

Trigger `on_auth_user_created_gradeaim` auf `auth.users` nach Insert ruft `handle_gradeaim_new_user()` auf. Die Funktion ist `security definer` und legt `gradeaim_profiles(user_id)` an, `on conflict do nothing`.

Execute ist nur an `authenticated` vergeben, nicht an `anon`.

## Wie die URL in die App kommt

`Config/GradeAim.xcconfig` inkludiert am Ende `#include? "Secrets.xcconfig"`.
Debug und Release des Targets SchulNoten nutzen diese xcconfig.

In `project.pbxproj` stehen:

- `INFOPLIST_KEY_GradeAimSupabaseURL = "$(GRADEAIM_SUPABASE_URL)"`
- `INFOPLIST_KEY_GradeAimSupabaseAnonKey = "$(GRADEAIM_SUPABASE_ANON_KEY)"`

Dieselben Schlüssel stehen auch in `SchulNoten/Info.plist` als `$(GRADEAIM_SUPABASE_URL)` und `$(GRADEAIM_SUPABASE_ANON_KEY)`. `GENERATE_INFOPLIST_FILE` ist an. Die generierten `INFOPLIST_KEY_`-Werte haben die Info.plist überschrieben. Ein älteres Gerät-Build hatte diese Schlüssel gar nicht.

Xcode-xcconfig behandelt `//` als Kommentar. Die Zeile

`GRADEAIM_SUPABASE_URL = https://ncbdubvmwwysegvzhpvo.supabase.co`

wurde deshalb zu `https:`. Der Rest der Hostadresse wurde abgeschnitten.

`GradeAimCloudConfig.isConfigured` ist nur wahr, wenn die URL den Text `supabase` enthält und der Schlüssel nicht leer und kein Platzhalter ist. `https:` enthält kein `supabase`. Die App hat sich deshalb für „nicht konfiguriert“ gehalten.

Fix in `Config/Secrets.xcconfig`:

`GRADEAIM_SUPABASE_URL = https:/$()/ncbdubvmwwysegvzhpvo.supabase.co`

`$()` ist eine leere xcconfig-Ersetzung. Sie unterbricht den Kommentar, ohne Zeichen einzufügen. Dieselbe Schreibweise steht als Platzhalter in `Config/GradeAim.xcconfig` und `Config/Secrets.xcconfig.example`.

`Secrets.xcconfig` und `Config/supabase.local.env` stehen in `.gitignore`.

## Konfiguration zur Laufzeit

`SchulNoten/Services/Cloud/GradeAimCloudConfig.swift`

- `supabaseURL` liest `GradeAimSupabaseURL` aus dem Bundle. Leer, `$(…`, ohne `supabase` oder mit `YOUR_PROJECT` ergibt `nil`.
- `anonKey` liest `GradeAimSupabaseAnonKey`. Leer, `$(…` oder `YOUR_SUPABASE` ergibt `nil`.
- `isConfigured` ist wahr, wenn beide Werte da sind.

## Zwei Arten von Sitzung

`GradeAimAccountSession.isLocalApple`

- Lokal: nur die Apple-User-ID im Schlüsselbund, leere Tokens, `isLocalApple = true`. Es gibt keinen Supabase-User und keinen Upload. Dieser Pfad entstand, damit die Apple-Taste funktionierte, bevor der Server fertig war.
- Cloud: Supabase-Access-Token und Refresh-Token, `isLocalApple = false`. `AccountManager.isCloudSession` ist genau dann wahr.

`validAccessToken()` wirft `notAuthenticated`, wenn die Sitzung lokal ist oder fehlt. Abgelaufene Cloud-Tokens werden über `grant_type=refresh_token` erneuert.

`showsAppleSignedInRow` in `ProfileView`:

- Ist Supabase konfiguriert, zählt nur eine Cloud-Sitzung als angemeldet.
- Eine alte lokale Sitzung zeigt dann wieder den weißen Apple-Knopf. Ein Tippen legt die Cloud-Sitzung an.
- Ist Supabase nicht konfiguriert, zeigt auch eine lokale Sitzung die ruhige Zeile „Mit Apple angemeldet“.

Die Oberfläche:

- Der offizielle weiße `ASAuthorizationAppleIDButton` (Höhe 50) sitzt in der Einstellungen-Karte, nach Erinnerungen und vor der Sprache.
- Angemeldet: ruhige Zeile „Mit Apple angemeldet“. Sie öffnet nur „Von diesem Apple-Konto abmelden“.
- Kein „Anderes GradeAim-Konto öffnen“, kein „Konto löschen“, kein Offline-Status, keine kleinen Hinweistexte, kein Apple-Knopf im Onboarding.

`signOutKeepingGrades` behält die Noten auf dem Gerät, schreibt sie in die Legacy-Datei `schulnoten_data.json` und löscht den Schlüsselbund. Die nächste Apple-Anmeldung kann diese Datei wieder hochladen.

## Anmeldung, Schritt für Schritt

1. `AccountAuthService.signInWithApple` erzeugt eine Nonce (32 Zeichen, `SecRandomCopyBytes`), setzt `SHA256` als Hex in `ASAuthorizationAppleIDRequest.nonce` und merkt sich die rohe Nonce.
2. Apple liefert `ASAuthorizationAppleIDCredential`. Scopes sind Name und E-Mail. Den Namen gibt Apple nur beim ersten Zustimmen.
3. Ist `isConfigured` falsch, kommt nur `credential.user` zurück. `applyLocalAppleSession` speichert das lokal. Kein Netzwerk.
4. Ist `isConfigured` wahr, wird `identityToken` als UTF-8 gebraucht. Fehlt es, gibt es einen Fehler. Es gibt keinen stillen Fallback von einem fehlgeschlagenen Cloud-Login auf lokal.
5. `POST /auth/v1/token?grant_type=id_token` mit JSON `provider=apple`, `id_token`, `nonce` = die rohe Nonce. Header `apikey` ist der Publishable-Key. `Authorization: Bearer` ist derselbe Key, solange noch kein User-JWT existiert.
6. Antwort: `access_token`, `refresh_token`, `expires_in`, `user.id`. `user.id` ist die Supabase-UUID, nicht die Apple-`sub`. Dieselbe Apple-`sub` und dieselbe Client-ID ergeben dieselbe Supabase-UUID.
7. Tokens landen im Schlüsselbund (`KeychainTokenStore`). `isLocalApple` wird false.
8. `ensureProfileExists` holt `gradeaim_profiles`. Fehlt die Zeile, wird ein Username aus dem Apple-Namen oder `user-` plus die ersten 8 Zeichen der User-ID angelegt.
9. `bootstrapAfterLogin()` läuft. Schlägt das fehl, zeigt die Einstellungen-Anmeldung `Anmeldung fehlgeschlagen (HTTP-Code) ` plus die ersten 160 Zeichen des Bodies. Der Profil-Knopf in `ProfileView` nutzt denselben `AccountSignInFlow`.

Entitlement: `com.apple.developer.applesignin` = Default. Signing ist automatisch.

## Was beim ersten Gerät passiert (iPad)

`bootstrapAfterLogin` macht nichts, wenn die Sitzung lokal ist.

Sonst:

1. `DataStore.configure(userId:)` schaltet die Datei auf `schulnoten_<supabase-user-uuid>.json` im Documents-Ordner.
2. Die Legacy-Datei `schulnoten_data.json` wird gemerged, außer `gradeaim.cloud.skipLegacyMerge` ist gesetzt. Diesen Schalter nutzt der entfernte Kontowechsel. Normales Abmelden setzt ihn auf false.
3. `GET /rest/v1/gradeaim_snapshots?select=user_id,revision,payload,updated_at&limit=1` mit dem User-JWT.
4. Keine Zeile und lokale Daten nicht leer: `pendingPush = true`.
5. Zeile da und lokal leer: Remote wird übernommen.
6. Zeile da und lokal nicht leer: `AppDataMerger.merge`, dann `pendingPush = true`, damit die Mischung wieder hochgeht.
7. `pushIfNeeded` ruft `POST /rest/v1/rpc/push_gradeaim_snapshot` mit `p_expected_revision` und `p_payload`.

`localIsEmpty` ist wahr nur wenn Fächer leer sind und Noten leer sind und das Onboarding nicht fertig ist. Ein bestehendes iPad mit Noten ist nie leer. Seine Noten werden hochgeladen, nicht verworfen.

Push wartet 1,5 Sekunden nach einer Änderung (`schedulePush`). Zusätzlich beim Netz-Wiederkommen, beim Vordergrund und alle 15 Sekunden (`pullRemote`). Upload und Download laufen nur bei `isCloudSession` und Online.

## Was beim zweiten Gerät passiert (iPhone, dieselbe Apple-ID)

Dieselbe Apple-ID, derselbe Bundle als Audience, derselbe Supabase-User, dieselbe Snapshot-Zeile.

1. Das iPhone hat oft schon eigene Noten und ein abgeschlossenes Onboarding. `localIsEmpty` ist falsch.
2. Es lädt die iPad-Zeile.
3. `AppDataMerger` hängt Datensätze mit neuer UUID an. Bei gleicher UUID gewinnt der neuere Zeitstempel (`>=` nimmt den Remote-Wert).
4. Die Mischung wird lokal gespeichert und, weil lokal etwas Eigenes dabei war, wieder hochgeladen. Die Revision steigt.

Ergebnis: Fächer und Noten vom iPad erscheinen auf dem iPhone. Eigene iPhone-Noten mit anderer ID bleiben. Es ist kein Ersetzen der ganzen Datei.

Gemerged wird pro ID für Fächer, Noten, Kalender, Fehlzeiten, Abi-Prüfungen, Realschul-Abschlussprüfungen, archivierte Schuljahre und gespeicherte Arbeitsbereiche. Profil, Stundenplan, Benachrichtigungen, Gewichtungen und Halbjahre sind ein Block: der neuere Block-Zeitstempel gewinnt den ganzen Block.

Zeitstempel:

- Note: `syncUpdatedAt`, sonst das Notendatum.
- Fach: `syncUpdatedAt`, sonst `.distantPast`.
- Kalender und Fehlzeit: `syncUpdatedAt`, sonst das Datum.

Postgres-`timestamptz` mit Sekundenbruchteilen wird von `parseGradeAimServerDate` gelesen (ISO-8601 mit und ohne Bruchteil, plus ein paar Postgres-Formate). Der Decoder sitzt in `init()`, weil ein gespeicherter Property-Initializer `Self` nicht referenzieren durfte. Das war ein Compile-Fehler und ist behoben.

Konflikt: Antworttext enthält `revision_conflict`. Die App lädt die fremde Zeile, mischt, speichert und pusht erneut mit der neuen erwarteten Revision.

## Daten, die lokal bleiben

- Ohne Cloud-Sitzung schreibt `DataStore` weiter `schulnoten_data.json`.
- Mit Cloud-Sitzung schreibt er `schulnoten_<user-uuid>.json`.
- Ein Update überschreibt Documents nicht.
- Die App löschen würde Documents und den Schlüsselbund löschen. Das ist nicht der vorgesehene Weg.

## Was am 5. Dezember 2026 geprüft wurde

Build: `xcodebuild -scheme SchulNoten -destination generic/platform=iOS`, Ergebnis `BUILD SUCCEEDED`.

`xcodebuild -showBuildSettings` lieferte

`GRADEAIM_SUPABASE_URL = https://ncbdubvmwwysegvzhpvo.supabase.co`

Die gebaute `SchulNoten.app/Info.plist` (Debug-iphoneos) enthält

- `GradeAimSupabaseURL` = `https://ncbdubvmwwysegvzhpvo.supabase.co`
- `GradeAimSupabaseAnonKey` = ein `sb_publishable_…`-Wert, nicht abgeschnitten

Vorher stand in derselben Art von Binary `GradeAimSupabaseURL` = `https:`. Das ist die Ursache, warum iPad und iPhone nichts geteilt haben.

Gegen den laufenden Server, mit dem Schlüssel aus genau diesem Binary:

- `GET /auth/v1/settings` mit `apikey` und `Authorization: Bearer` dem Publishable-Key: HTTP 200, `external.apple` wahr.
- `POST /auth/v1/token?grant_type=id_token` mit einem absichtlich falschen Token: HTTP 400, Text `Unable to detect issuer in ID token for Apple provider`.

Die 400 ist die erwartete Ablehnung eines falschen Tokens. Sie zeigt, dass der Schlüssel akzeptiert wird und der Apple-Provider den Token annimmt und prüft. Ein deaktivierter Provider oder ein abgelehnter Schlüssel sehen anders aus.

Nicht geprüft, weil dafür die Geräte und ein echter Apple-Identity-Token nötig sind:

- Ein erfolgreicher `id_token`-Tausch mit einem Token von iPad oder iPhone.
- Ob die Audience im echten Token exakt `de.jankhudaidagradeaim.app` ist. Weicht die Client-ID im Dashboard ab, lehnt Supabase den echten Token ab. Die App zeigt dann den HTTP-Body in der Fehlermeldung.
- Eine Zeile in `gradeaim_snapshots` nach der Anmeldung auf dem iPad.
- Das iPhone nach dem iPad, mit derselben Apple-ID, in diesem neuen Build.

Die bisher auf den Geräten installierten Apps haben die abgeschnittene Adresse. Sie müssen einmal durch diesen neuen Build ersetzt werden. Die lokalen Noten bleiben, solange die App nicht gelöscht wird.

## Reihenfolge auf den Geräten

1. Diesen Build aus Xcode über die bestehende App auf das iPad installieren.
2. Einstellungen, weißer Knopf, mit der Apple-ID anmelden. Eine alte lokale Anmeldung zählt nicht. Der weiße Knopf muss noch einmal gedrückt werden.
3. Denselben Build auf das iPhone installieren.
4. Dort mit derselben Apple-ID anmelden.
5. Wenn eine Meldung kommt, ist der Text nach `Anmeldung fehlgeschlagen` die nächste Diagnose. Audience, Nonce oder Provider stehen dann im Body.

Zwei verschiedene Apple-IDs sind zwei Supabase-User und zwei Snapshot-Zeilen. Die teilen nichts.

## Dateien, die den Weg bilden

- `SchulNoten/Services/Cloud/GradeAimCloudConfig.swift`
- `SchulNoten/Services/Cloud/AccountAuthService.swift`
- `SchulNoten/Services/Cloud/SupabaseHTTPClient.swift`
- `SchulNoten/Services/Cloud/AccountManager.swift`
- `SchulNoten/Services/Cloud/KeychainTokenStore.swift`
- `SchulNoten/Services/Cloud/CloudSyncService.swift`
- `SchulNoten/Services/Cloud/AppDataMerger.swift`
- `SchulNoten/Services/DataStore.swift`
- `SchulNoten/Views/Auth/AccountAuthView.swift` (`AccountSignInFlow`)
- `SchulNoten/Views/Auth/SignInWithAppleButtonView.swift`
- `SchulNoten/Views/Profile/ProfileView.swift`
- `SchulNoten/Views/Profile/AccountSyncHubView.swift`
- `SchulNoten/SchulNotenApp.swift`
- `SchulNoten/SchulNoten.entitlements`
- `Config/Secrets.xcconfig` (lokal, nicht im Git)
- `Config/GradeAim.xcconfig`
- `Backend/supabase/migrations/20250918120000_gradeaim_cloud.sql`
- `Backend/supabase/migrations/20251130120000_gradeaim_profile_on_signup.sql`

## Punkte, die eine Prüfung anschauen sollte

1. Reicht die Client-ID `de.jankhudaidagradeaim.app` für native Tokens, oder erwartet Supabase zusätzlich die Services-ID? Für native `ASAuthorization` ist die Bundle-ID die Audience. Ein zusätzliches `.p8` ändert den nativen Token nicht.
2. Ist `Authorization: Bearer <publishable key>` auf dem Token-Endpunkt korrekt? Der Test mit dem falschen Token kam bis zur Apple-Issuer-Prüfung, also hat der Endpunkt den Schlüssel angenommen.
3. Ist der erste Push mit `p_expected_revision = 0` sicher? Die SQL-Funktion vergleicht die Revision nur, wenn schon eine Zeile existiert. Der erste Insert setzt Revision 1.
4. Kann `localIsEmpty` ein Gerät mit Noten als leer behandeln? Nur wenn Fächer und Noten leer sind und das Onboarding nicht fertig ist. Ein benutztes Gerät wird gemerged.
5. Kann der Merge iPad-Noten verschlucken? Nur wenn dieselbe UUID lokal neuer ist. Neue UUIDs vom iPad werden angehängt.
6. Kann eine alte lokale Schlüsselbund-Sitzung die Cloud-Anmeldung verdecken? Bei konfiguriertem Supabase zeigt die UI den weißen Knopf, bis `isCloudSession` wahr ist.
7. Überlebt ein Update die lokalen JSON-Dateien? Ja, solange die App nicht gelöscht wird. Der Cloud-Weg funktioniert im App Store nur, wenn das Archiv dieselbe volle URL enthält wie dieser Debug-Build.

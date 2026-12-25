# Sign in with Apple – GradeAim

## Bereits in der App

- `AccountAuthService`: Apple-Login mit Nonce (SHA-256) → Supabase `grant_type=id_token`
- Offizieller `ASAuthorizationAppleIDButton` in `AccountAuthView`
- Keychain-Session, Refresh, Logout, Kontolöschung (RPC + Auth-User löschen)
- Cloud-Sync mit RLS-geschützten Tabellen (`gradeaim_profiles`, `gradeaim_snapshots`)
- Entitlement: `com.apple.developer.applesignin` in `SchulNoten.entitlements`

## Was du im Apple Developer Portal erledigen musst

1. **Identifiers → App ID** `de.jankhudaidagradeaim.app`
   - Capability **Sign In with Apple** aktivieren (Enable as primary App ID).
2. **Certificates, Identifiers & Profiles → Keys**
   - Neuen Key mit **Sign In with Apple** anlegen (für Supabase).
   - Key-ID, Team-ID und **.p8**-Datei sicher aufbewahren (nicht ins Git).
3. **Xcode → Target SchulNoten → Signing & Capabilities**
   - Sign In with Apple prüfen (sollte über Entitlements gesetzt sein).
   - **Automatically manage signing** mit Team **H57QVHKRVA** (wie im Projekt).

## Was du in Supabase erledigen musst

1. SQL aus `Backend/supabase/migrations/` ausführen (inkl. RLS).
2. Optional: `20251130120000_gradeaim_profile_on_signup.sql` für automatische Profilzeile.
3. **Authentication → Providers → Apple**
   - Enable Apple.
   - **Client IDs**: `de.jankhudaidagradeaim.app` (Bundle ID).
   - **Secret Key**: aus Apple (.p8), Key ID, Team ID eintragen.
4. **Authentication → URL Configuration**
   - Redirect URLs: `gradeaim://auth-callback` (für Google-OAuth; Apple nutzt ID-Token direkt).
5. **Project Settings → API**: URL + **anon**-Key in `Config/Secrets.xcconfig` (nicht committen).

## App-Konfiguration (lokal)

```bash
cp Config/Secrets.xcconfig.example Config/Secrets.xcconfig
# GRADEAIM_SUPABASE_URL + GRADEAIM_SUPABASE_ANON_KEY eintragen
```

Nur der **anon**-Key gehört in die App – kein Service-Role-Key.

## Manuell testen (ohne Simulator-Apple-Id allein)

1. Release/TestFlight-Build oder echtes Gerät mit iCloud-Anmeldung.
2. Profil → **Konto & Synchronisation** → **Anmelden** → **Mit Apple**.
3. Abbruch: kein Fehlerdialog.
4. Erfolg: E-Mail/Status sichtbar, Noten bleiben lokal, Cloud-Sync startet.
5. App neu starten: Session aus Keychain (erneut angemeldet).
6. Abmelden: lokale Daten bleiben in `schulnoten_data.json`.
7. Konto löschen: nur nach Bestätigung; erneut anmelden = leeres Cloud-Konto.

Diese Flows sind **nicht** vollständig in CI getestet (Apple + Supabase benötigen Live-Projekt).
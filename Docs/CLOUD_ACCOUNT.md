# GradeAim Cloud Account & Sync

Jan — this document summarizes optional cloud accounts, QR transfer, and local setup.

## Overview

- **Backend (optional):** Supabase (Auth + Postgres REST). The app works fully offline without an account.
- **Cloud sync:** After sign-in, full `AppData` JSON snapshots sync to `gradeaim_snapshots`.
- **QR / peer fallback:** Profile → **Konto & Synchronisation** → **Per QR-Code übertragen**. Small payloads embed encrypted data in the QR; larger payloads use MultipeerConnectivity (Bonjour `_gradeaimsync._tcp`) on the local network.
- **Conflict handling:** `AppDataMerger` merges per entity; newer `syncUpdatedAt` wins.
- **Offline:** Local JSON files; cloud changes use `pendingPush` when signed in.

## Secrets setup (developers)

1. Copy `Config/Secrets.xcconfig.example` → `Config/Secrets.xcconfig` (gitignored).
2. Set `GRADEAIM_SUPABASE_URL` and `GRADEAIM_SUPABASE_ANON_KEY`.
3. Xcode reads these via `Config/GradeAim.xcconfig` on the SchulNoten target (Debug + Release).

Do **not** commit real keys. Placeholder values in the example file are safe to commit.

## Supabase dashboard setup

1. Create a project and run `Backend/supabase/migrations/20250918120000_gradeaim_cloud.sql`.
2. **Authentication → Providers:** enable Email, Apple, Google.
3. **Apple:** Services ID + redirect; bundle ID `de.jankhudaidagradeaim.app`.
4. **Google:** OAuth client; add Supabase callback URL and app redirect `gradeaim://auth-callback`.
5. Optional: enable **Realtime** on `gradeaim_snapshots` (app also polls every 15s on foreground).

## iOS flow

1. Splash → optional session restore → optional cloud bootstrap (only if signed in) → onboarding or main app. **No login gate at root.**
2. Profile → **Konto & Synchronisation** for sign-in, cloud status, QR transfer, sign out, delete account.
3. After login, `CloudSyncService.bootstrapAfterLogin()` merges legacy `schulnoten_data.json` if present, pulls cloud snapshot, merges, saves locally.
4. Every `AppState.persist()` schedules a debounced cloud push when signed in (~1.5s).

## Local files

| File | Purpose |
|------|---------|
| `schulnoten_data.json` | Default local store (no account / after sign-out) |
| `schulnoten_<userId>.json` | Per-account local cache while signed in |
| Keychain | Access + refresh tokens |

## Sign out

Clears Keychain session and switches `DataStore` back to the legacy file without wiping grades already on device.

## Delete account

Calls RPC `delete_gradeaim_account_data`, then `DELETE /auth/v1/user`, clears Keychain and local session data.

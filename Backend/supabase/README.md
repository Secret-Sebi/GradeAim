# GradeAim Cloud (Supabase)

GradeAim uses [Supabase](https://supabase.com) for authentication (Apple, Google, email/password) and encrypted-at-rest Postgres storage with Row Level Security.

## Setup

1. Create a Supabase project.
2. Run the SQL migration in `migrations/20250918120000_gradeaim_cloud.sql` (SQL editor or `supabase db push`).
3. In **Authentication → Providers**, enable:
   - Email
   - Apple (add Services ID / bundle `de.jankhudaidagradeaim.app`)
   - Google (OAuth client; add redirect URL from Supabase docs)
4. Copy **Project URL** and **anon public key** into Xcode build settings or `Config/Secrets.xcconfig` (do not commit real keys):

```xcconfig
GRADEAIM_SUPABASE_URL = https://YOUR_PROJECT.supabase.co
GRADEAIM_SUPABASE_ANON_KEY = your-anon-key
```

5. Map them in `SchulNoten/Info.plist` via `$(GRADEAIM_SUPABASE_URL)` / `$(GRADEAIM_SUPABASE_ANON_KEY)`.

## Data model

- `gradeaim_snapshots`: one JSON document (`AppData`) per user, optimistic revision counter.
- `gradeaim_profiles`: optional display username.

Access is restricted with RLS (`auth.uid() = user_id`).

## Realtime

Enable Realtime on `gradeaim_snapshots` in the Supabase dashboard so devices receive `postgres_changes` updates.

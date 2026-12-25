#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENV_FILE="${ROOT}/Config/supabase.local.env"

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "Fehlt: Config/supabase.local.env (siehe Config/supabase.local.env.example)" >&2
  exit 1
fi

# shellcheck disable=SC1090
source "${ENV_FILE}"

for v in SUPABASE_ACCESS_TOKEN SUPABASE_PROJECT_REF SUPABASE_DB_PASSWORD; do
  if [[ -z "${!v:-}" ]]; then
    echo "In supabase.local.env fehlt: ${v}" >&2
    exit 1
  fi
done

export SUPABASE_ACCESS_TOKEN
cd "${ROOT}/Backend/supabase"

if ! command -v supabase >/dev/null 2>&1; then
  echo "Supabase CLI nicht gefunden. Install: npm install -g supabase" >&2
  exit 1
fi

supabase link --project-ref "${SUPABASE_PROJECT_REF}" --password "${SUPABASE_DB_PASSWORD}" -y
supabase db push -y
-- GradeAim cloud sync (Supabase Postgres + Auth)
-- Apply with: supabase db push (see Backend/supabase/README.md)

create table if not exists public.gradeaim_profiles (
    user_id uuid primary key references auth.users (id) on delete cascade,
    username text unique,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create table if not exists public.gradeaim_snapshots (
    user_id uuid primary key references auth.users (id) on delete cascade,
    revision bigint not null default 1 check (revision >= 1),
    payload jsonb not null,
    updated_at timestamptz not null default now()
);

create index if not exists gradeaim_snapshots_updated_at_idx
    on public.gradeaim_snapshots (updated_at desc);

alter table public.gradeaim_profiles enable row level security;
alter table public.gradeaim_snapshots enable row level security;

drop policy if exists "profiles_select_own" on public.gradeaim_profiles;
drop policy if exists "profiles_insert_own" on public.gradeaim_profiles;
drop policy if exists "profiles_update_own" on public.gradeaim_profiles;
drop policy if exists "profiles_delete_own" on public.gradeaim_profiles;
drop policy if exists "snapshots_select_own" on public.gradeaim_snapshots;
drop policy if exists "snapshots_insert_own" on public.gradeaim_snapshots;
drop policy if exists "snapshots_update_own" on public.gradeaim_snapshots;
drop policy if exists "snapshots_delete_own" on public.gradeaim_snapshots;

create policy "profiles_select_own"
    on public.gradeaim_profiles for select
    using (auth.uid() = user_id);

create policy "profiles_insert_own"
    on public.gradeaim_profiles for insert
    with check (auth.uid() = user_id);

create policy "profiles_update_own"
    on public.gradeaim_profiles for update
    using (auth.uid() = user_id)
    with check (auth.uid() = user_id);

create policy "profiles_delete_own"
    on public.gradeaim_profiles for delete
    using (auth.uid() = user_id);

create policy "snapshots_select_own"
    on public.gradeaim_snapshots for select
    using (auth.uid() = user_id);

create policy "snapshots_insert_own"
    on public.gradeaim_snapshots for insert
    with check (auth.uid() = user_id);

create policy "snapshots_update_own"
    on public.gradeaim_snapshots for update
    using (auth.uid() = user_id)
    with check (auth.uid() = user_id);

create policy "snapshots_delete_own"
    on public.gradeaim_snapshots for delete
    using (auth.uid() = user_id);

create or replace function public.push_gradeaim_snapshot(p_expected_revision bigint, p_payload jsonb)
returns public.gradeaim_snapshots
language plpgsql
security invoker
set search_path = public
as $$
declare
    v_uid uuid := auth.uid();
    v_row public.gradeaim_snapshots;
begin
    if v_uid is null then
        raise exception 'not_authenticated';
    end if;

    select * into v_row from public.gradeaim_snapshots where user_id = v_uid for update;

    if not found then
        insert into public.gradeaim_snapshots (user_id, revision, payload, updated_at)
        values (v_uid, 1, p_payload, now())
        returning * into v_row;
        return v_row;
    end if;

    if p_expected_revision <> v_row.revision then
        raise exception 'revision_conflict' using errcode = 'P0001';
    end if;

    update public.gradeaim_snapshots
    set revision = v_row.revision + 1,
        payload = p_payload,
        updated_at = now()
    where user_id = v_uid
    returning * into v_row;

    return v_row;
end;
$$;

grant select, insert, update, delete on table public.gradeaim_profiles to authenticated;
grant select, insert, update, delete on table public.gradeaim_snapshots to authenticated;

grant execute on function public.push_gradeaim_snapshot(bigint, jsonb) to authenticated;

create or replace function public.delete_gradeaim_account_data()
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
    v_uid uuid := auth.uid();
begin
    if v_uid is null then
        raise exception 'not_authenticated';
    end if;
    delete from public.gradeaim_snapshots where user_id = v_uid;
    delete from public.gradeaim_profiles where user_id = v_uid;
end;
$$;

grant execute on function public.delete_gradeaim_account_data() to authenticated;

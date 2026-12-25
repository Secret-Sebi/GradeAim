-- Optional: auto-create profile row when a new auth user is created (Apple / Google / email).
create or replace function public.handle_gradeaim_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
    insert into public.gradeaim_profiles (user_id)
    values (new.id)
    on conflict (user_id) do nothing;
    return new;
end;
$$;

drop trigger if exists on_auth_user_created_gradeaim on auth.users;
create trigger on_auth_user_created_gradeaim
    after insert on auth.users
    for each row
    execute function public.handle_gradeaim_new_user();
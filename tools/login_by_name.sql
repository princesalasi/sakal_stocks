-- =====================================================================
-- Login by typing your name (one-time update, Dec 2026)
-- The login screen no longer shows a list of everyone's names.
--
-- STEP 1 (before the new app version goes live): run this whole file.
-- STEP 2 (after the new version is live): run tools/hide_user_list.sql
-- =====================================================================

-- Log in with name + PIN. Same 5-tries / 15-minute lock as before.
-- A wrong name and a wrong PIN give the same answer, so names can't be guessed one by one.
create or replace function public.login_by_name(p_name text, p_pin text) returns json
language plpgsql security definer set search_path = sakal, public as $$
declare u sakal.users; t uuid;
begin
  select * into u from sakal.users where lower(btrim(name)) = lower(btrim(coalesce(p_name, ''))) and active;
  if not found then
    perform extensions.crypt(coalesce(p_pin, ''), extensions.gen_salt('bf')); -- same wait as a real check
    return json_build_object('ok', false, 'error', 'Wrong name or PIN');
  end if;
  if u.locked_until is not null and u.locked_until > now() then
    return json_build_object('ok', false, 'error', 'Too many wrong tries. Locked for ' ||
      greatest(1, ceil(extract(epoch from (u.locked_until - now())) / 60))::int || ' more minute(s).');
  end if;
  if p_pin is null or u.pin_hash <> extensions.crypt(p_pin, u.pin_hash) then
    if u.failed + 1 >= 5 then
      update sakal.users set failed = 0, locked_until = now() + interval '15 minutes' where id = u.id;
      insert into sakal.events(user_id, action, details) values (u.id, 'locked', '5 wrong PINs – locked for 15 minutes');
      return json_build_object('ok', false, 'error', 'Wrong name or PIN. Too many tries – locked for 15 minutes.');
    end if;
    update sakal.users set failed = failed + 1 where id = u.id;
    return json_build_object('ok', false, 'error', 'Wrong name or PIN');
  end if;
  update sakal.users set failed = 0, locked_until = null where id = u.id;
  delete from sakal.sessions where expires_at < now();
  insert into sakal.sessions(user_id) values (u.id) returning token into t;
  return json_build_object('ok', true, 'token', t, 'user', json_build_object('id', u.id, 'name', u.name, 'is_admin', u.is_admin));
end $$;

revoke all on function public.login_by_name(text, text) from public;
grant execute on function public.login_by_name(text, text) to anon, authenticated;

select 'Login by name ready' as result;

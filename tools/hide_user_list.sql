-- =====================================================================
-- STEP 2 of the "login by name" update. Run AFTER the new app version is live.
-- Stops the website from reading the list of names (list_users) and from
-- logging in by user number (login). Logging in now only works by typing
-- the name (login_by_name). The calculator uses calc_login and is not affected.
-- =====================================================================
revoke execute on function public.list_users() from public, anon, authenticated;
revoke execute on function public.login(int, text) from public, anon, authenticated;

select 'Name list hidden' as result;

-- Security advisor follow-up (2026-12-13). Trigger functions and the auto-RLS helper are never called by clients;
-- app_role() is used by RLS policies and by the app, so signed-in users keep it and anonymous callers lose it.
revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.log_keyword_change() from public, anon, authenticated;
revoke execute on function public.log_ref_change() from public, anon, authenticated;
revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
revoke execute on function public.app_role() from public, anon;
grant execute on function public.app_role() to authenticated;

-- Restrict execution of the internal RLS event-trigger helper and pin the
-- timestamp trigger function's search_path to trusted schemas.
REVOKE ALL ON FUNCTION public.rls_auto_enable() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.rls_auto_enable() FROM anon, authenticated;
ALTER FUNCTION public.set_updated_at() SET search_path = pg_catalog, pg_temp;

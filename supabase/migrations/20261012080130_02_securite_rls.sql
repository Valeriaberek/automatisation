ALTER TABLE public.organisations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profils ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tickets ENABLE ROW LEVEL SECURITY;

-- Lire uniquement l'organisation de l'utilisateur courant, malgré RLS sur profils.
CREATE FUNCTION public.get_user_org_id()
RETURNS UUID
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT organisation_id
    FROM public.profils
    WHERE id = (SELECT auth.uid());
$$;

REVOKE EXECUTE ON FUNCTION public.get_user_org_id() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_user_org_id() TO authenticated;

GRANT SELECT, INSERT ON public.tickets TO authenticated;

CREATE POLICY tickets_select_organisation
ON public.tickets FOR SELECT
TO authenticated
USING (organisation_id = (SELECT public.get_user_org_id()));

CREATE POLICY tickets_insert_organisation
ON public.tickets FOR INSERT
TO authenticated
WITH CHECK (
    cree_par = (SELECT auth.uid())
    AND organisation_id = (SELECT public.get_user_org_id())
);

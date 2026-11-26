-- Exécuter avec : npx supabase db query --linked --file supabase/tests/securite_rls.sql
-- Toutes les données de test sont annulées en fin de transaction.
BEGIN;

DO $$
DECLARE
    org_a UUID := extensions.uuid_generate_v4();
    org_b UUID := extensions.uuid_generate_v4();
    user_a UUID := extensions.uuid_generate_v4();
    user_b UUID := extensions.uuid_generate_v4();
BEGIN
    ASSERT (SELECT count(*) = 3 FROM pg_class
        WHERE oid IN ('public.organisations'::regclass, 'public.profils'::regclass,
                     'public.tickets'::regclass) AND relrowsecurity), 'RLS doit être activé';
    INSERT INTO public.organisations (id, nom) VALUES (org_a, 'Test A'), (org_b, 'Test B');
    INSERT INTO auth.users (id) VALUES (user_a), (user_b);
    INSERT INTO public.profils (id, organisation_id, nom_complet)
        VALUES (user_a, org_a, 'Test A'), (user_b, org_b, 'Test B');
    INSERT INTO public.tickets (organisation_id, cree_par, titre, description)
        VALUES (org_a, user_a, 'Test A', 'Test'), (org_b, user_b, 'Test B', 'Test');
    PERFORM set_config('request.jwt.claim.sub', user_a::text, true);
    PERFORM set_config('request.jwt.claims', json_build_object('sub', user_a, 'role', 'authenticated')::text, true);
    PERFORM set_config('test.org_a', org_a::text, true);
    PERFORM set_config('test.org_b', org_b::text, true);
    PERFORM set_config('test.user_b', user_b::text, true);
END;
$$;

SET LOCAL ROLE authenticated;

DO $$
DECLARE
    org_a UUID := current_setting('test.org_a')::uuid;
    org_b UUID := current_setting('test.org_b')::uuid;
BEGIN
    ASSERT public.get_user_org_id() = org_a, 'Organisation courante incorrecte';
    ASSERT (SELECT count(*) = 1 FROM public.tickets WHERE organisation_id = org_a),
        'Le ticket de son organisation doit être visible';
    ASSERT NOT EXISTS (SELECT 1 FROM public.tickets WHERE organisation_id <> org_a),
        'Les tickets des autres organisations doivent être invisibles';
    INSERT INTO public.tickets (organisation_id, cree_par, titre, description)
        VALUES (org_a, auth.uid(), 'Insertion autorisée', 'Test');
    BEGIN
        INSERT INTO public.tickets (organisation_id, cree_par, titre, description)
            VALUES (org_b, auth.uid(), 'Autre organisation', 'Test');
        RAISE EXCEPTION 'Insertion dans une autre organisation autorisée à tort';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        INSERT INTO public.tickets (organisation_id, cree_par, titre, description)
            VALUES (org_a, current_setting('test.user_b')::uuid, 'Autre créateur', 'Test');
        RAISE EXCEPTION 'Usurpation du créateur autorisée à tort';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END;
$$;

RESET ROLE;
ROLLBACK;

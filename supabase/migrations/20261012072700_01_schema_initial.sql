

CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA extensions;

CREATE TABLE public.organisations (
    id UUID PRIMARY KEY DEFAULT extensions.uuid_generate_v4(),
    nom TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE public.profils (
    id UUID PRIMARY KEY
        REFERENCES auth.users(id) ON DELETE CASCADE,
    organisation_id UUID NOT NULL
        REFERENCES public.organisations(id) ON DELETE RESTRICT,
    role TEXT CHECK (role IN ('admin', 'tech', 'client')),
    nom_complet TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now()
);

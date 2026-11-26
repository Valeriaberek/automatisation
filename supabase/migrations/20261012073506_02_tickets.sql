CREATE TABLE public.tickets (
    id UUID PRIMARY KEY DEFAULT extensions.uuid_generate_v4(),
    organisation_id UUID NOT NULL
        REFERENCES public.organisations(id) ON DELETE CASCADE,
    cree_par UUID NOT NULL
        REFERENCES public.profils(id) ON DELETE RESTRICT,
    titre VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    statut TEXT DEFAULT 'nouveau'
        CHECK (statut IN ('nouveau', 'en_cours', 'resolu', 'ferme')),
    priorite TEXT DEFAULT 'normale'
        CHECK (priorite IN ('basse', 'normale', 'haute', 'critique')),
    metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX idx_tickets_organisation_id
    ON public.tickets (organisation_id);

CREATE INDEX idx_tickets_statut
    ON public.tickets (statut);
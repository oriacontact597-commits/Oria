ALTER TABLE eleves ADD COLUMN IF NOT EXISTS bac_confirme_le timestamptz;
ALTER TABLE eleves ADD COLUMN IF NOT EXISTS bac_document_tracking_id uuid;
ALTER TABLE eleves ADD COLUMN IF NOT EXISTS suivi_conseiller_tracking_id uuid;

ALTER TABLE eleves DROP CONSTRAINT IF EXISTS eleves_type_apprenant_check;
ALTER TABLE eleves ADD CONSTRAINT eleves_type_apprenant_check
    CHECK (type_apprenant IN ('ECOLIER', 'COLLEGIEN', 'LYCEEN', 'ETUDIANT', 'PROFESSIONNEL', 'BACHELIER', 'AUTRE'));

CREATE TABLE IF NOT EXISTS suivi_actions_quotidiennes (
    eleve_id bigint NOT NULL REFERENCES eleves(id) ON DELETE CASCADE,
    jour date NOT NULL,
    action varchar(24) NOT NULL,
    PRIMARY KEY (eleve_id, jour, action)
);

CREATE TABLE IF NOT EXISTS suivi_conseils_quotidiens (
    eleve_id bigint NOT NULL REFERENCES eleves(id) ON DELETE CASCADE,
    jour date NOT NULL,
    conseiller_tracking_id uuid NOT NULL,
    conseil varchar(500) NOT NULL,
    PRIMARY KEY (eleve_id, jour)
);

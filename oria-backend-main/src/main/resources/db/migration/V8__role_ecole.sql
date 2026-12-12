DO $$
BEGIN
    IF to_regclass('public.roles') IS NOT NULL THEN
        ALTER TABLE roles DROP CONSTRAINT IF EXISTS roles_nom_check;
        ALTER TABLE roles ADD CONSTRAINT roles_nom_check CHECK (nom IN (
            'ROLE_ELEVE',
            'ROLE_PARENT',
            'ROLE_CONSEILLER',
            'ROLE_ECOLE',
            'ROLE_ADMIN'
        ));
    END IF;
END $$;

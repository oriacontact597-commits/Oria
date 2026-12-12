CREATE TABLE IF NOT EXISTS school_partners (
    account_id uuid PRIMARY KEY REFERENCES utilisateurs(tracking_id),
    establishment_id uuid NOT NULL
);

CREATE TABLE IF NOT EXISTS school_enrollments (
    student_id uuid NOT NULL REFERENCES utilisateurs(tracking_id),
    academic_year varchar(9) NOT NULL,
    establishment_id uuid NOT NULL,
    PRIMARY KEY (student_id, academic_year)
);

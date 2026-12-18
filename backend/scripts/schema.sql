-- Schéma PostgreSQL pour BOURSIFY (idempotent et rétro-compatible)

CREATE TABLE IF NOT EXISTS role (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nom_role VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS pays (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nom_pays VARCHAR(100) NOT NULL UNIQUE,
    code_iso VARCHAR(3) UNIQUE,
    description TEXT
);
ALTER TABLE pays ADD COLUMN IF NOT EXISTS description TEXT;

CREATE TABLE IF NOT EXISTS categorie (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nom_categorie VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE IF NOT EXISTS utilisateur (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role_id BIGINT NOT NULL REFERENCES role(id),
    email VARCHAR(255) NOT NULL UNIQUE,
    mot_de_passe_hash VARCHAR(255) NOT NULL,
    nom VARCHAR(100) NOT NULL,
    prenom VARCHAR(100) NOT NULL,
    est_premium BOOLEAN NOT NULL DEFAULT FALSE,
    niveau_etude VARCHAR(100),
    domaine_etude VARCHAR(150),
    nationalite_id BIGINT REFERENCES pays(id),
    date_creation TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    actif BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS organisme_source (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nom_organisme VARCHAR(200) NOT NULL UNIQUE,
    site_web VARCHAR(500),
    pays_id BIGINT REFERENCES pays(id),
    est_verifie BOOLEAN NOT NULL DEFAULT FALSE
);
DO $$
BEGIN
    UPDATE bourse b
    SET organisme_source_id = keep.min_id
    FROM organisme_source o
    JOIN (SELECT nom_organisme, MIN(id) AS min_id FROM organisme_source GROUP BY nom_organisme) keep
      ON o.nom_organisme = keep.nom_organisme
    WHERE b.organisme_source_id = o.id AND o.id <> keep.min_id;

    DELETE FROM organisme_source o
    USING (SELECT nom_organisme, MIN(id) AS min_id FROM organisme_source GROUP BY nom_organisme) keep
    WHERE o.nom_organisme = keep.nom_organisme AND o.id <> keep.min_id;
END $$;
CREATE UNIQUE INDEX IF NOT EXISTS uq_organisme_source_nom ON organisme_source(nom_organisme);

CREATE TABLE IF NOT EXISTS universite (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nom_universite VARCHAR(200) NOT NULL UNIQUE,
    pays_id BIGINT NOT NULL REFERENCES pays(id),
    ville VARCHAR(100),
    site_web VARCHAR(500),
    image_url VARCHAR(500),
    commentaire TEXT,
    classement VARCHAR(120),
    annee_fondation INTEGER,
    nombre_etudiants VARCHAR(80),
    points_forts TEXT
);
ALTER TABLE universite ADD COLUMN IF NOT EXISTS image_url VARCHAR(500);
ALTER TABLE universite ADD COLUMN IF NOT EXISTS commentaire TEXT;
ALTER TABLE universite ADD COLUMN IF NOT EXISTS classement VARCHAR(120);
ALTER TABLE universite ADD COLUMN IF NOT EXISTS annee_fondation INTEGER;
ALTER TABLE universite ADD COLUMN IF NOT EXISTS nombre_etudiants VARCHAR(80);
ALTER TABLE universite ADD COLUMN IF NOT EXISTS points_forts TEXT;

CREATE TABLE IF NOT EXISTS bourse (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    titre VARCHAR(255) NOT NULL UNIQUE,
    description TEXT NOT NULL,
    organisme_source_id BIGINT NOT NULL REFERENCES organisme_source(id),
    pays_accueil_id BIGINT REFERENCES pays(id),
    universite_id BIGINT REFERENCES universite(id),
    niveau_requis VARCHAR(100) NOT NULL,
    duree VARCHAR(100),
    langue_requise VARCHAR(255),
    montant VARCHAR(150),
    historique_ecole TEXT,
    apport_ecole TEXT,
    lien_officiel VARCHAR(500) NOT NULL,
    date_ouverture DATE NOT NULL,
    date_limite DATE NOT NULL CHECK (date_limite >= date_ouverture),
    statut VARCHAR(30) NOT NULL CHECK (statut IN ('BROUILLON', 'OUVERTE', 'EXPIREE', 'ARCHIVEE')),
    date_verification TIMESTAMPTZ NOT NULL,
    places_restantes INTEGER CHECK (places_restantes >= 0),
    date_maj_places TIMESTAMPTZ,
    date_creation TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE bourse ADD COLUMN IF NOT EXISTS universite_id BIGINT REFERENCES universite(id);
DO $$
BEGIN
    UPDATE bourse b
    SET universite_id = keep.min_id
    FROM universite u
    JOIN (SELECT nom_universite, MIN(id) AS min_id FROM universite GROUP BY nom_universite) keep
      ON u.nom_universite = keep.nom_universite
    WHERE b.universite_id = u.id AND u.id <> keep.min_id;

    DELETE FROM universite u
    USING (SELECT nom_universite, MIN(id) AS min_id FROM universite GROUP BY nom_universite) keep
    WHERE u.nom_universite = keep.nom_universite AND u.id <> keep.min_id;
END $$;
CREATE UNIQUE INDEX IF NOT EXISTS uq_universite_nom ON universite(nom_universite);
DO $$
BEGIN
    DELETE FROM bourse b
    USING (SELECT titre, MIN(id) AS min_id FROM bourse GROUP BY titre) keep
    WHERE b.titre = keep.titre AND b.id <> keep.min_id;
END $$;
CREATE UNIQUE INDEX IF NOT EXISTS uq_bourse_titre ON bourse(titre);

CREATE TABLE IF NOT EXISTS critere_eligibilite (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    bourse_id BIGINT NOT NULL REFERENCES bourse(id) ON DELETE CASCADE,
    libelle VARCHAR(255) NOT NULL,
    obligatoire BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS bourse_universite (
    bourse_id BIGINT NOT NULL REFERENCES bourse(id) ON DELETE CASCADE,
    universite_id BIGINT NOT NULL REFERENCES universite(id) ON DELETE CASCADE,
    PRIMARY KEY (bourse_id, universite_id)
);

CREATE TABLE IF NOT EXISTS bourse_categorie (
    bourse_id BIGINT NOT NULL REFERENCES bourse(id) ON DELETE CASCADE,
    categorie_id BIGINT NOT NULL REFERENCES categorie(id) ON DELETE CASCADE,
    PRIMARY KEY (bourse_id, categorie_id)
);

CREATE TABLE IF NOT EXISTS bourse_nationalite (
    bourse_id BIGINT NOT NULL REFERENCES bourse(id) ON DELETE CASCADE,
    pays_id BIGINT NOT NULL REFERENCES pays(id) ON DELETE CASCADE,
    PRIMARY KEY (bourse_id, pays_id)
);

CREATE TABLE IF NOT EXISTS favori (
    utilisateur_id BIGINT NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE,
    bourse_id BIGINT NOT NULL REFERENCES bourse(id) ON DELETE CASCADE,
    date_ajout TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (utilisateur_id, bourse_id)
);

CREATE TABLE IF NOT EXISTS pays_suivi (
    utilisateur_id BIGINT NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE,
    pays_id BIGINT NOT NULL REFERENCES pays(id) ON DELETE CASCADE,
    PRIMARY KEY (utilisateur_id, pays_id)
);

CREATE TABLE IF NOT EXISTS suivi_candidature (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    utilisateur_id BIGINT NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE,
    bourse_id BIGINT NOT NULL REFERENCES bourse(id) ON DELETE CASCADE,
    statut VARCHAR(30) NOT NULL CHECK (statut IN ('A_PREPARER', 'EN_COURS', 'SOUMISE', 'ACCEPTEE', 'REFUSEE')),
    notes TEXT,
    date_maj TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (utilisateur_id, bourse_id)
);

CREATE TABLE IF NOT EXISTS document (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    utilisateur_id BIGINT NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE,
    suivi_candidature_id BIGINT REFERENCES suivi_candidature(id) ON DELETE SET NULL,
    nom_fichier VARCHAR(255) NOT NULL,
    type_document VARCHAR(50) NOT NULL,
    chemin_stockage VARCHAR(500) NOT NULL UNIQUE,
    date_ajout TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS consentement (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    utilisateur_id BIGINT NOT NULL UNIQUE REFERENCES utilisateur(id) ON DELETE CASCADE,
    profil_automatique BOOLEAN NOT NULL DEFAULT FALSE,
    recommandations_personnalisees BOOLEAN NOT NULL DEFAULT FALSE,
    date_maj TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS recommandation (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    utilisateur_id BIGINT NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE,
    bourse_id BIGINT REFERENCES bourse(id) ON DELETE CASCADE,
    universite_id BIGINT REFERENCES universite(id) ON DELETE CASCADE,
    score NUMERIC(5,2) CHECK (score >= 0 AND score <= 100),
    date_generation TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (bourse_id IS NOT NULL OR universite_id IS NOT NULL)
);

CREATE TABLE IF NOT EXISTS signalement (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    utilisateur_id BIGINT NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE,
    bourse_id BIGINT NOT NULL REFERENCES bourse(id) ON DELETE CASCADE,
    motif VARCHAR(255) NOT NULL,
    details TEXT,
    statut VARCHAR(30) NOT NULL CHECK (statut IN ('OUVERT', 'EN_COURS', 'RESOLU', 'REJETE')),
    date_signalement TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS journal_action (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    administrateur_id BIGINT NOT NULL REFERENCES utilisateur(id),
    action VARCHAR(100) NOT NULL,
    cible_table VARCHAR(100) NOT NULL,
    cible_id BIGINT,
    details TEXT,
    date_action TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

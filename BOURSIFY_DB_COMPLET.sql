-- ============================================================================
-- BOURSIFY_DB_COMPLET.sql
-- Script complet (Schéma + Données initiales) pour PostgreSQL (base Boursify_db)
-- Idempotent : exécutable directement dans pgAdmin (Query Tool -> F5)
-- ============================================================================
-- SchÃ©ma PostgreSQL pour BOURSIFY (idempotent et rÃ©tro-compatible)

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


-- === DONNEES INITIALES ===

-- DonnÃ©es complÃ¨tes et rÃ©fÃ©rencÃ©es pour BOURSIFY (10 pays, 30+ Ã©coles, 50 bourses rÃ©elles, comptes dÃ©mo)

-- 1. RÃ´les
INSERT INTO role (nom_role) VALUES ('ETUDIANT'), ('ADMINISTRATEUR'), ('UTILISATEUR')
ON CONFLICT (nom_role) DO NOTHING;

-- 2. Pays (10 destinations majeures)
INSERT INTO pays (nom_pays, code_iso, description) VALUES
    ('France', 'FRA', 'Grandes Ã©coles, universitÃ©s publiques d''excellence et programmes Eiffel / Campus France.'),
    ('Allemagne', 'DEU', 'Frais de scolaritÃ© rÃ©duits, pÃ´les d''ingÃ©nierie de pointe et bourses DAAD / fondations.'),
    ('Royaume-Uni', 'GBR', 'UniversitÃ©s historiques (Oxford, Cambridge) et programmes Chevening / Commonwealth.'),
    ('Canada', 'CAN', 'Recherche de haut niveau, bourses Vanier et environnement multiculturel accueillant.'),
    ('Ã‰tats-Unis', 'USA', 'Campus d''innovation mondiaux, programmes Fulbright et bourses d''excellence universitaire.'),
    ('Japon', 'JPN', 'Haute technologie, recherche fondamentale et bourses gouvernementales MEXT / JASSO.'),
    ('CorÃ©e du Sud', 'KOR', 'PÃ´les STEM de rang mondial (KAIST, SNU, POSTECH) et programme Global Korea Scholarship.'),
    ('Chine', 'CHN', 'UniversitÃ©s C9 en plein essor, bourses CSC et programmes internationaux en anglais.'),
    ('Suisse', 'CHE', 'Excellence scientifique (ETH Zurich, EPFL), recherche alpine et bourses de la ConfÃ©dÃ©ration.'),
    ('Australie', 'AUS', 'UniversitÃ©s du Group of Eight, qualitÃ© de vie Ã©levÃ©e et bourses Australia Awards / RTP.')
ON CONFLICT (nom_pays) DO UPDATE SET description = EXCLUDED.description;

-- 3. CatÃ©gories
INSERT INTO categorie (nom_categorie, description) VALUES
    ('Sciences et IngÃ©nierie', 'Bourses pour les filiÃ¨res STEM, informatique, IA et gÃ©nie'),
    ('Excellence AcadÃ©mique', 'Bourses attribuÃ©es sur le mÃ©rite acadÃ©mique exceptionnel'),
    ('MobilitÃ© Internationale', 'Aides gouvernementales Ã  la mobilitÃ© Ã©tudiante'),
    ('Sciences Humaines et Politiques', 'Droit, Ã©conomie, relations internationales et sciences sociales'),
    ('Recherche et Doctorat', 'Financements dÃ©diÃ©s aux masters recherche et doctorats')
ON CONFLICT (nom_categorie) DO NOTHING;

-- 4. Comptes de dÃ©monstration (mots de passe hachÃ©s SHA-256 avec prÃ©fixe boursify:)
-- Ã‰tudiant : etudiant@boursify.org / Etudiant2026!
-- Administrateur : admin@boursify.org / Admin2026!
INSERT INTO utilisateur (role_id, email, mot_de_passe_hash, nom, prenom, est_premium, niveau_etude, domaine_etude, nationalite_id)
SELECT r.id, 'etudiant@boursify.org', '6d9d68d9b22dd013d39adacf3285af6dfbbf011a8d9730ad2173050e73cef4a7',
       'Diallo', 'Amina', FALSE, 'Master', 'Informatique & IA', p.id
FROM role r, pays p WHERE r.nom_role = 'ETUDIANT' AND p.code_iso = 'FRA'
ON CONFLICT (email) DO NOTHING;

INSERT INTO utilisateur (role_id, email, mot_de_passe_hash, nom, prenom, est_premium, niveau_etude, domaine_etude, nationalite_id)
SELECT r.id, 'admin@boursify.org', '382cb217e750a7b448529af89224e0ea7d7020397eb9f80fabf2c8f27c78e71d',
       'Kouassi', 'Christian', TRUE, 'Doctorat', 'Administration & SystÃ¨mes', p.id
FROM role r, pays p WHERE r.nom_role = 'ADMINISTRATEUR' AND p.code_iso = 'FRA'
ON CONFLICT (email) DO NOTHING;

-- 5. Organismes sources vÃ©rifiÃ©s
INSERT INTO organisme_source (nom_organisme, site_web, pays_id, est_verifie) VALUES
    ('Campus France / MEAE', 'https://www.campusfrance.org', (SELECT id FROM pays WHERE code_iso = 'FRA'), TRUE),
    ('Sciences Po Paris', 'https://www.sciencespo.fr', (SELECT id FROM pays WHERE code_iso = 'FRA'), TRUE),
    ('ENS Paris-Saclay', 'https://ens-paris-saclay.fr', (SELECT id FROM pays WHERE code_iso = 'FRA'), TRUE),
    ('UniversitÃ© Paris-Saclay', 'https://www.universite-paris-saclay.fr', (SELECT id FROM pays WHERE code_iso = 'FRA'), TRUE),
    ('DAAD', 'https://www.daad.de', (SELECT id FROM pays WHERE code_iso = 'DEU'), TRUE),
    ('BMBF Deutschlandstipendium', 'https://www.deutschlandstipendium.de', (SELECT id FROM pays WHERE code_iso = 'DEU'), TRUE),
    ('Heinrich-BÃ¶ll-Stiftung', 'https://www.boell.de', (SELECT id FROM pays WHERE code_iso = 'DEU'), TRUE),
    ('Konrad-Adenauer-Stiftung', 'https://www.kas.de', (SELECT id FROM pays WHERE code_iso = 'DEU'), TRUE),
    ('UK FCDO / Chevening', 'https://www.chevening.org', (SELECT id FROM pays WHERE code_iso = 'GBR'), TRUE),
    ('Gates Cambridge Trust', 'https://www.gatescambridge.org', (SELECT id FROM pays WHERE code_iso = 'GBR'), TRUE),
    ('University of Oxford', 'https://www.ox.ac.uk', (SELECT id FROM pays WHERE code_iso = 'GBR'), TRUE),
    ('Commonwealth Scholarship Commission', 'https://cscuk.fcdo.gov.uk', (SELECT id FROM pays WHERE code_iso = 'GBR'), TRUE),
    ('British Council GREAT', 'https://study-uk.britishcouncil.org', (SELECT id FROM pays WHERE code_iso = 'GBR'), TRUE),
    ('Gouvernement du Canada (IRSC/CRSNG/CRSH)', 'https://vanier.gc.ca', (SELECT id FROM pays WHERE code_iso = 'CAN'), TRUE),
    ('University of Toronto', 'https://www.utoronto.ca', (SELECT id FROM pays WHERE code_iso = 'CAN'), TRUE),
    ('McGill University', 'https://www.mcgill.ca', (SELECT id FROM pays WHERE code_iso = 'CAN'), TRUE),
    ('University of British Columbia', 'https://www.ubc.ca', (SELECT id FROM pays WHERE code_iso = 'CAN'), TRUE),
    ('UniversitÃ© de MontrÃ©al', 'https://admission.umontreal.ca', (SELECT id FROM pays WHERE code_iso = 'CAN'), TRUE),
    ('U.S. Department of State / Fulbright', 'https://foreign.fulbrightonline.org', (SELECT id FROM pays WHERE code_iso = 'USA'), TRUE),
    ('Stanford University / Knight-Hennessy', 'https://knight-hennessy.stanford.edu', (SELECT id FROM pays WHERE code_iso = 'USA'), TRUE),
    ('AAUW', 'https://www.aauw.org', (SELECT id FROM pays WHERE code_iso = 'USA'), TRUE),
    ('MIT Student Financial Services', 'https://sfs.mit.edu', (SELECT id FROM pays WHERE code_iso = 'USA'), TRUE),
    ('MEXT Japon', 'https://www.studyinjapan.go.jp', (SELECT id FROM pays WHERE code_iso = 'JPN'), TRUE),
    ('JASSO', 'https://www.jasso.go.jp', (SELECT id FROM pays WHERE code_iso = 'JPN'), TRUE),
    ('Asian Development Bank / UTokyo', 'https://www.adb.org', (SELECT id FROM pays WHERE code_iso = 'JPN'), TRUE),
    ('Kyoto University', 'https://www.kyoto-u.ac.jp', (SELECT id FROM pays WHERE code_iso = 'JPN'), TRUE),
    ('NIIED Study in Korea', 'https://www.studyinkorea.go.kr', (SELECT id FROM pays WHERE code_iso = 'KOR'), TRUE),
    ('KAIST', 'https://www.kaist.ac.kr', (SELECT id FROM pays WHERE code_iso = 'KOR'), TRUE),
    ('POSTECH', 'https://www.postech.ac.kr', (SELECT id FROM pays WHERE code_iso = 'KOR'), TRUE),
    ('Seoul National University', 'https://en.snu.ac.kr', (SELECT id FROM pays WHERE code_iso = 'KOR'), TRUE),
    ('China Scholarship Council (CSC)', 'https://www.campuschina.org', (SELECT id FROM pays WHERE code_iso = 'CHN'), TRUE),
    ('Tsinghua University / Schwarzman', 'https://www.schwarzmanscholars.org', (SELECT id FROM pays WHERE code_iso = 'CHN'), TRUE),
    ('Peking University / Yenching', 'https://yenchingacademy.pku.edu.cn', (SELECT id FROM pays WHERE code_iso = 'CHN'), TRUE),
    ('Shanghai Municipal Education Commission', 'https://study.edu.sh.gov.cn', (SELECT id FROM pays WHERE code_iso = 'CHN'), TRUE),
    ('Center for Language Education (CLEC)', 'https://cis.chinese.cn', (SELECT id FROM pays WHERE code_iso = 'CHN'), TRUE),
    ('ConfÃ©dÃ©ration suisse (CFBE / SEFRI)', 'https://www.sbfi.admin.ch', (SELECT id FROM pays WHERE code_iso = 'CHE'), TRUE),
    ('ETH Zurich', 'https://ethz.ch', (SELECT id FROM pays WHERE code_iso = 'CHE'), TRUE),
    ('EPFL Lausanne', 'https://www.epfl.ch', (SELECT id FROM pays WHERE code_iso = 'CHE'), TRUE),
    ('UniversitÃ© de GenÃ¨ve', 'https://www.unige.ch', (SELECT id FROM pays WHERE code_iso = 'CHE'), TRUE),
    ('UniversitÃ© de Lausanne', 'https://www.unil.ch', (SELECT id FROM pays WHERE code_iso = 'CHE'), TRUE),
    ('Australian Government (DFAT / Dept of Education)', 'https://www.dfat.gov.au', (SELECT id FROM pays WHERE code_iso = 'AUS'), TRUE),
    ('University of Melbourne', 'https://scholarships.unimelb.edu.au', (SELECT id FROM pays WHERE code_iso = 'AUS'), TRUE),
    ('University of Sydney', 'https://www.sydney.edu.au', (SELECT id FROM pays WHERE code_iso = 'AUS'), TRUE)
ON CONFLICT (nom_organisme) DO NOTHING;

-- 6. UniversitÃ©s et Ã‰coles enrichies (avec commentaire, classement, fondation, effectif, points forts)
INSERT INTO universite (nom_universite, pays_id, ville, site_web, commentaire, classement, annee_fondation, nombre_etudiants, points_forts) VALUES
    -- France
    ('Sorbonne UniversitÃ©', (SELECT id FROM pays WHERE code_iso = 'FRA'), 'Paris', 'https://www.sorbonne-universite.fr',
     'Campus historique au cÅ“ur du Quartier latin. TrÃ¨s apprÃ©ciÃ© des Ã©tudiants internationaux pour la richesse de ses bibliothÃ¨ques et la qualitÃ© de ses laboratoires en sciences et lettres.',
     'Top 60 mondial (QS)', 1257, '55 000 Ã©tudiants', 'Recherche fondamentale, rÃ©seau alumni mondial, vie culturelle parisienne.'),
    ('Sciences Po Paris', (SELECT id FROM pays WHERE code_iso = 'FRA'), 'Paris', 'https://www.sciencespo.fr',
     'Ã‰cole de rÃ©fÃ©rence en sciences politiques et relations internationales. PrÃ¨s de la moitiÃ© du campus est internationale, avec un accompagnement administratif trÃ¨s structurÃ©.',
     'Top 3 mondial en Sciences Politiques (QS)', 1872, '15 000 Ã©tudiants', '49% d''Ã©tudiants internationaux, doubles diplÃ´mes prestigieux, rÃ©seau diplomatique.'),
    ('ENS Paris-Saclay', (SELECT id FROM pays WHERE code_iso = 'FRA'), 'Gif-sur-Yvette', 'https://ens-paris-saclay.fr',
     'Campus ultra-moderne sur le plateau de Saclay. IdÃ©al pour les Ã©tudiants orientÃ©s recherche pure et doctorat grÃ¢ce aux laboratoires intÃ©grÃ©s.',
     'Membre du Top 15 mondial en MathÃ©matiques (Shanghai)', 1912, '1 600 normaliens', 'BÃ¢timent conÃ§u par Renzo Piano, immersion laboratoire dÃ¨s le Master, petites promotions.'),
    ('UniversitÃ© Paris-Saclay', (SELECT id FROM pays WHERE code_iso = 'FRA'), 'Orsay / Gif-sur-Yvette', 'https://www.universite-paris-saclay.fr',
     'PÃ´le scientifique majeur regroupant grandes Ã©coles et facultÃ©s. L''environnement verdoyant offre un cadre propice Ã  la recherche et aux projets de deep-tech.',
     '1Ã¨re universitÃ© franÃ§aise (classement de Shanghai)', 2019, '48 000 Ã©tudiants', '1Ã¨re mondiale en MathÃ©matiques, proximitÃ© immÃ©diate avec les centres R&D.'),
    -- Allemagne
    ('Technical University of Munich (TUM)', (SELECT id FROM pays WHERE code_iso = 'DEU'), 'Munich', 'https://www.tum.de',
     'L''une des meilleures universitÃ©s technologiques d''Europe. Les Ã©tudiants soulignent la forte connexion avec l''industrie allemande (BMW, Siemens) et les startups.',
     'Top 30 mondial (QS)', 1868, '52 000 Ã©tudiants', 'IngÃ©nierie de pointe, entrepreneuriat, nombreux masters 100% en anglais.'),
    ('Humboldt-UniversitÃ¤t zu Berlin', (SELECT id FROM pays WHERE code_iso = 'DEU'), 'Berlin', 'https://www.hu-berlin.de',
     'UniversitÃ© emblÃ©matique au centre de Berlin. Ambiance cosmopolite, coÃ»t de la vie plus abordable qu''Ã  Munich et forte tradition en sciences humaines et sociales.',
     'Top 130 mondial (QS)', 1810, '36 000 Ã©tudiants', '29 prix Nobel associÃ©s, campus central historique, vie Ã©tudiante dynamique.'),
    ('RWTH Aachen University', (SELECT id FROM pays WHERE code_iso = 'DEU'), 'Aix-la-Chapelle', 'https://www.rwth-aachen.de',
     'RÃ©putÃ©e pour le gÃ©nie mÃ©canique, l''Ã©nergie et l''informatique. Ville Ã©tudiante conviviale situÃ©e au carrefour de l''Allemagne, la Belgique et les Pays-Bas.',
     'Top 100 mondial en IngÃ©nierie', 1870, '47 000 Ã©tudiants', 'Forte employabilitÃ© industrielle, laboratoires europÃ©ens de pointe.'),
    -- Royaume-Uni
    ('University of Cambridge', (SELECT id FROM pays WHERE code_iso = 'GBR'), 'Cambridge', 'https://www.cam.ac.uk',
     'SystÃ¨me unique de collÃ¨ges offrant un mentorat personnalisÃ© exceptionnel. Le cadre architectural mÃ©diÃ©val et les laboratoires de recherche attirent l''Ã©lite mondiale.',
     'Top 5 mondial (QS)', 1209, '24 000 Ã©tudiants', 'SystÃ¨me collÃ©gial, 120+ prix Nobel, bourses Gates Cambridge.'),
    ('University of Oxford', (SELECT id FROM pays WHERE code_iso = 'GBR'), 'Oxford', 'https://www.ox.ac.uk',
     'La plus ancienne universitÃ© du monde anglophone. L''enseignement par tutoriels hebdomadaires pousse chaque Ã©tudiant Ã  dÃ©velopper un esprit critique rigoureux.',
     'Top 3 mondial (QS / THE)', 1096, '26 000 Ã©tudiants', 'Tutoriels individuels, bibliothÃ¨que BodlÃ©ienne, bourses Clarendon.'),
    ('London School of Economics (LSE)', (SELECT id FROM pays WHERE code_iso = 'GBR'), 'Londres', 'https://www.lse.ac.uk',
     'SituÃ©e en plein cÅ“ur de Londres, la LSE est un carrefour mondial pour l''Ã©conomie, le droit et les politiques publiques, trÃ¨s prisÃ©e des boursiers Chevening.',
     'Top 50 mondial (QS)', 1895, '12 000 Ã©tudiants', '70% d''Ã©tudiants internationaux, confÃ©rences de dirigeants mondiaux.'),
    -- Canada
    ('University of Toronto', (SELECT id FROM pays WHERE code_iso = 'CAN'), 'Toronto', 'https://www.utoronto.ca',
     'Grand campus urbain multiculturel au cÅ“ur de Toronto. Excellente offre en IA, mÃ©decine et commerce, avec un rÃ©seau d''accueil trÃ¨s actif pour les boursiers Pearson.',
     '1Ã¨re universitÃ© du Canada (QS)', 1827, '97 000 Ã©tudiants', 'Berceau du deep learning, diversitÃ© exceptionnelle, 3 campus.'),
    ('McGill University', (SELECT id FROM pays WHERE code_iso = 'CAN'), 'MontrÃ©al', 'https://www.mcgill.ca',
     'UniversitÃ© anglophone au cÅ“ur d''une ville francophone vibrante. RÃ©putÃ©e pour la qualitÃ© de ses bourses McCall MacBain et son coÃ»t de vie modÃ©rÃ©.',
     'Top 30 mondial (QS)', 1821, '39 000 Ã©tudiants', '30% d''internationaux, excellente rÃ©putation en mÃ©decine et droit.'),
    ('University of British Columbia (UBC)', (SELECT id FROM pays WHERE code_iso = 'CAN'), 'Vancouver', 'https://www.ubc.ca',
     'Campus spectaculaire entre ocÃ©an et montagnes. TrÃ¨s engagÃ©e dans le dÃ©veloppement durable et l''accueil d''Ã©tudiants internationaux Ã  fort potentiel de leadership.',
     'Top 40 mondial (QS)', 1908, '70 000 Ã©tudiants', 'Campus en bord de mer, recherche climatique, bourses Leader of Tomorrow.'),
    ('UniversitÃ© de MontrÃ©al (UdeM)', (SELECT id FROM pays WHERE code_iso = 'CAN'), 'MontrÃ©al', 'https://www.umontreal.ca',
     'Grande universitÃ© francophone de recherche, mondialement reconnue en intelligence artificielle (MILA). Ses bourses d''exemption rÃ©duisent fortement les frais de scolaritÃ©.',
     'Top 3 francophone mondial', 1878, '67 000 Ã©tudiants', 'PÃ´le IA MILA, enseignement en franÃ§ais, frais rÃ©duits via exemption.'),
    -- Ã‰tats-Unis
    ('Stanford University', (SELECT id FROM pays WHERE code_iso = 'USA'), 'Stanford (Californie)', 'https://www.stanford.edu',
     'Au cÅ“ur de la Silicon Valley, Stanford combine excellence acadÃ©mique, esprit entrepreneurial et climat californien. Le programme Knight-Hennessy y forme des leaders globaux.',
     'Top 5 mondial (QS)', 1885, '17 000 Ã©tudiants', 'Ã‰cosystÃ¨me startups unique, campus immense, financement intÃ©gral Knight-Hennessy.'),
    ('Massachusetts Institute of Technology (MIT)', (SELECT id FROM pays WHERE code_iso = 'USA'), 'Cambridge (Massachusetts)', 'https://www.mit.edu',
     'RÃ©fÃ©rence planÃ©taire en ingÃ©nierie et sciences. Le MIT applique une politique "Need-Blind" pour les admissions internationales : la capacitÃ© financiÃ¨re ne bloque pas l''admission.',
     '1er mondial (QS)', 1861, '11 900 Ã©tudiants', 'Laboratoires de pointe (CSAIL, Media Lab), aide financiÃ¨re basÃ©e sur les besoins.'),
    ('Columbia University', (SELECT id FROM pays WHERE code_iso = 'USA'), 'New York', 'https://www.columbia.edu',
     'UniversitÃ© de l''Ivy League situÃ©e Ã  Manhattan. Accueille de nombreux boursiers Fulbright et Humphrey en affaires publiques, journalisme et sciences.',
     'Top 25 mondial (QS)', 1754, '35 000 Ã©tudiants', 'ProximitÃ© ONU et institutions mondiales, campus historique Ã  New York.'),
    -- Japon
    ('The University of Tokyo (UTokyo)', (SELECT id FROM pays WHERE code_iso = 'JPN'), 'Tokyo', 'https://www.u-tokyo.ac.jp',
     'PremiÃ¨re universitÃ© du Japon, rÃ©putÃ©e pour la rigueur de ses recherches en physique, robotique et Ã©conomie du dÃ©veloppement. Campus Hongo trÃ¨s verdoyant.',
     '1Ã¨re du Japon / Top 35 mondial (QS)', 1877, '28 000 Ã©tudiants', 'Programmes PEAK en anglais, laboratoires MEXT et ADB-JSP.'),
    ('Kyoto University', (SELECT id FROM pays WHERE code_iso = 'JPN'), 'Kyoto', 'https://www.kyoto-u.ac.jp',
     'Connue pour sa culture de libertÃ© acadÃ©mique et son nombre record de prix Nobel japonais. Le programme Kyoto iUP permet d''intÃ©grer un cursus sans parler japonais au dÃ©part.',
     'Top 50 mondial (QS)', 1897, '22 000 Ã©tudiants', '11 prix Nobel, ville culturelle de Kyoto, cursus Kyoto iUP.'),
    ('Tokyo Institute of Technology (Institute of Science Tokyo)', (SELECT id FROM pays WHERE code_iso = 'JPN'), 'Tokyo', 'https://www.titech.ac.jp',
     'PÃ´le d''excellence japonais en sciences et technologies. Environnement trÃ¨s international dans les laboratoires de recherche de niveau Master et Doctorat.',
     'Top 100 mondial en IngÃ©nierie', 1881, '10 000 Ã©tudiants', 'Fort taux de boursiers MEXT et JASSO, recherche en matÃ©riaux et IA.'),
    -- CorÃ©e du Sud
    ('KAIST', (SELECT id FROM pays WHERE code_iso = 'KOR'), 'Daejeon', 'https://www.kaist.ac.kr',
     'Le "MIT de la CorÃ©e". Plus de 80% des cours de cycles supÃ©rieurs sont en anglais et la quasi-totalitÃ© des Ã©tudiants internationaux en Master/PhD reÃ§oivent une bourse complÃ¨te.',
     'Top 60 mondial (QS)', 1971, '11 000 Ã©tudiants', 'Campus technopole Ã  Daejeon, bourses quasi automatiques en Master/PhD.'),
    ('Seoul National University (SNU)', (SELECT id FROM pays WHERE code_iso = 'KOR'), 'SÃ©oul', 'https://en.snu.ac.kr',
     'L''universitÃ© la plus prestigieuse de CorÃ©e du Sud, adossÃ©e au mont Gwanak. Partenaire majeur du programme GKS et offrant le SNU President Fellowship.',
     '1Ã¨re de CorÃ©e du Sud (QS)', 1946, '28 000 Ã©tudiants', 'Campus immense au sud de SÃ©oul, bourses GKS et SPF.'),
    ('POSTECH', (SELECT id FROM pays WHERE code_iso = 'KOR'), 'Pohang', 'https://www.postech.ac.kr',
     'UniversitÃ© de recherche Ã  taille humaine axÃ©e sur les sciences et l''ingÃ©nierie, avec un ratio Ã©tudiants/professeurs exceptionnel et des logements garantis sur campus.',
     'Top 100 mondial (QS)', 1986, '3 500 Ã©tudiants', 'Petites promotions, financement intÃ©gral pour doctorants, campus moderne.'),
    -- Chine
    ('Tsinghua University', (SELECT id FROM pays WHERE code_iso = 'CHN'), 'PÃ©kin', 'https://www.tsinghua.edu.cn',
     'ConsidÃ©rÃ©e comme la premiÃ¨re universitÃ© d''ingÃ©nierie et d''informatique en Chine. Abrite le prestigieux collÃ¨ge Schwarzman Scholars sur un ancien campus impÃ©rial.',
     '1Ã¨re de Chine / Top 20 mondial (QS)', 1911, '59 000 Ã©tudiants', 'Campus jardin impÃ©rial, Schwarzman College, pÃ´le mondial en IA.'),
    ('Peking University (PKU)', (SELECT id FROM pays WHERE code_iso = 'CHN'), 'PÃ©kin', 'https://english.pku.edu.cn',
     'CÃ©lÃ¨bre pour son lac Weiming et son excellence en sciences humaines, Ã©conomie et sciences pures. La Yenching Academy y propose un master entiÃ¨rement financÃ© en anglais.',
     'Top 20 mondial (QS)', 1898, '46 000 Ã©tudiants', 'Campus historique magnifique, Yenching Academy, bourses CSC.'),
    ('Fudan University', (SELECT id FROM pays WHERE code_iso = 'CHN'), 'Shanghai', 'https://www.fudan.edu.cn',
     'UniversitÃ© trÃ¨s ouverte sur l''international au cÅ“ur de la mÃ©tropole financiÃ¨re de Shanghai. TrÃ¨s apprÃ©ciÃ©e pour ses masters en Ã©conomie, santÃ© et informatique.',
     'Top 40 mondial (QS)', 1905, '37 000 Ã©tudiants', 'Vie Ã©tudiante cosmopolite Ã  Shanghai, Ã©ligible CSC et SGS.'),
    -- Suisse
    ('ETH Zurich', (SELECT id FROM pays WHERE code_iso = 'CHE'), 'Zurich', 'https://ethz.ch',
     'Meilleure universitÃ© d''Europe continentale. Des frais de scolaritÃ© publics trÃ¨s modÃ©rÃ©s et une bourse ESOP qui couvre intÃ©gralement les Ã©tudes de Master.',
     'Top 10 mondial (QS)', 1855, '25 000 Ã©tudiants', '22 prix Nobel dont Einstein, laboratoires ultra-Ã©quipÃ©s, bourse ESOP.'),
    ('EPFL', (SELECT id FROM pays WHERE code_iso = 'CHE'), 'Lausanne', 'https://www.epfl.ch',
     'Campus dynamique au bord du lac LÃ©man face aux Alpes. TrÃ¨s forte proportion d''Ã©tudiants Ã©trangers et excellente bourse Master Excellence.',
     'Top 30 mondial (QS)', 1853, '13 000 Ã©tudiants', 'Rolex Learning Center, bilingue franÃ§ais/anglais, innovation robotique.'),
    ('UniversitÃ© de GenÃ¨ve (UNIGE)', (SELECT id FROM pays WHERE code_iso = 'CHE'), 'GenÃ¨ve', 'https://www.unige.ch',
     'Au cÅ“ur de la GenÃ¨ve internationale (ONU, CERN). Sa FacultÃ© des sciences propose des bourses d''excellence Master trÃ¨s attractives sans obligation d''enseignement.',
     'Top 150 mondial (QS)', 1559, '19 000 Ã©tudiants', 'ProximitÃ© CERN et ONU, bourses Master Sciences, cadre multilingue.'),
    ('UniversitÃ© de Lausanne (UNIL)', (SELECT id FROM pays WHERE code_iso = 'CHE'), 'Lausanne', 'https://www.unil.ch',
     'Campus verdoyant au bord du lac LÃ©man. Propose une dizaine de bourses d''excellence Master trÃ¨s sÃ©lectives avec allocation mensuelle confortable.',
     'Top 220 mondial (QS)', 1537, '17 000 Ã©tudiants', 'Campus Dorigny, bourses UNIL Master, proximitÃ© EPFL.'),
    -- Australie
    ('The University of Melbourne', (SELECT id FROM pays WHERE code_iso = 'AUS'), 'Melbourne', 'https://www.unimelb.edu.au',
     'PremiÃ¨re universitÃ© d''Australie, situÃ©e dans une ville rÃ©guliÃ¨rement Ã©lue parmi les plus agrÃ©ables au monde. Offre des centaines de bourses de recherche (RTP/MRS).',
     '1Ã¨re d''Australie / Top 15 mondial (QS)', 1853, '52 000 Ã©tudiants', 'Quartier culturel dynamique, bourses Graduate Research complÃ¨tes.'),
    ('The University of Sydney', (SELECT id FROM pays WHERE code_iso = 'AUS'), 'Sydney', 'https://www.sydney.edu.au',
     'Campus nÃ©o-gothique emblÃ©matique proche du centre de Sydney. TrÃ¨s engagÃ©e dans l''accueil d''Ã©tudiants internationaux via Australia Awards et Sydney Scholars.',
     'Top 20 mondial (QS)', 1850, '73 000 Ã©tudiants', 'Architecture historique, rÃ©seau international puissant, bourses RTP.'),
    ('Australian National University (ANU)', (SELECT id FROM pays WHERE code_iso = 'AUS'), 'Canberra', 'https://www.anu.edu.au',
     'UniversitÃ© nationale dÃ©diÃ©e Ã  la recherche et aux politiques publiques dans la capitale australienne. Cadre calme, verdoyant et fortement dotÃ© en bourses doctorales.',
     'Top 35 mondial (QS)', 1946, '20 000 Ã©tudiants', 'Forte intensitÃ© de recherche, campus parc naturel, bourses RTP.')
ON CONFLICT (nom_universite) DO UPDATE SET
    commentaire = EXCLUDED.commentaire,
    classement = EXCLUDED.classement,
    annee_fondation = EXCLUDED.annee_fondation,
    nombre_etudiants = EXCLUDED.nombre_etudiants,
    points_forts = EXCLUDED.points_forts;

-- Mise Ã  jour des photos rÃ©elles de campus pour chaque universitÃ© partenaire
UPDATE universite SET image_url = '/images/ecoles/sorbonne-universite.jpg' WHERE nom_universite = 'Sorbonne UniversitÃ©';
UPDATE universite SET image_url = '/images/ecoles/sciences-po-paris.jpg' WHERE nom_universite = 'Sciences Po Paris';
UPDATE universite SET image_url = '/images/ecoles/ens-paris-saclay.jpg' WHERE nom_universite = 'ENS Paris-Saclay';
UPDATE universite SET image_url = '/images/ecoles/universite-paris-saclay.jpg' WHERE nom_universite = 'UniversitÃ© Paris-Saclay';
UPDATE universite SET image_url = '/images/ecoles/tum-munich.jpg' WHERE nom_universite = 'Technical University of Munich (TUM)';
UPDATE universite SET image_url = '/images/ecoles/humboldt-berlin.jpg' WHERE nom_universite = 'Humboldt-UniversitÃ¤t zu Berlin';
UPDATE universite SET image_url = '/images/ecoles/rwth-aachen.jpg' WHERE nom_universite = 'RWTH Aachen University';
UPDATE universite SET image_url = '/images/ecoles/cambridge.jpg' WHERE nom_universite = 'University of Cambridge';
UPDATE universite SET image_url = '/images/ecoles/oxford.jpg' WHERE nom_universite = 'University of Oxford';
UPDATE universite SET image_url = '/images/ecoles/lse-london.jpg' WHERE nom_universite = 'London School of Economics (LSE)';
UPDATE universite SET image_url = '/images/ecoles/toronto.jpg' WHERE nom_universite = 'University of Toronto';
UPDATE universite SET image_url = '/images/ecoles/mcgill.jpg' WHERE nom_universite = 'McGill University';
UPDATE universite SET image_url = '/images/ecoles/ubc-vancouver.jpg' WHERE nom_universite = 'University of British Columbia (UBC)';
UPDATE universite SET image_url = '/images/ecoles/udem-montreal.jpg' WHERE nom_universite = 'UniversitÃ© de MontrÃ©al (UdeM)';
UPDATE universite SET image_url = '/images/ecoles/stanford.jpg' WHERE nom_universite = 'Stanford University';
UPDATE universite SET image_url = '/images/ecoles/mit.jpg' WHERE nom_universite = 'Massachusetts Institute of Technology (MIT)';
UPDATE universite SET image_url = '/images/ecoles/columbia.jpg' WHERE nom_universite = 'Columbia University';
UPDATE universite SET image_url = '/images/ecoles/utokyo.jpg' WHERE nom_universite = 'The University of Tokyo (UTokyo)';
UPDATE universite SET image_url = '/images/ecoles/kyoto.jpg' WHERE nom_universite = 'Kyoto University';
UPDATE universite SET image_url = '/images/ecoles/titech.jpg' WHERE nom_universite = 'Tokyo Institute of Technology (Institute of Science Tokyo)';
UPDATE universite SET image_url = '/images/ecoles/kaist.jpg' WHERE nom_universite = 'KAIST';
UPDATE universite SET image_url = '/images/ecoles/snu-seoul.jpg' WHERE nom_universite = 'Seoul National University (SNU)';
UPDATE universite SET image_url = '/images/ecoles/postech.jpg' WHERE nom_universite = 'POSTECH';
UPDATE universite SET image_url = '/images/ecoles/tsinghua.jpg' WHERE nom_universite = 'Tsinghua University';
UPDATE universite SET image_url = '/images/ecoles/peking-university.jpg' WHERE nom_universite = 'Peking University (PKU)';
UPDATE universite SET image_url = '/images/ecoles/fudan.jpg' WHERE nom_universite = 'Fudan University';
UPDATE universite SET image_url = '/images/ecoles/eth-zurich.jpg' WHERE nom_universite = 'ETH Zurich';
UPDATE universite SET image_url = '/images/ecoles/epfl.jpg' WHERE nom_universite = 'EPFL';
UPDATE universite SET image_url = '/images/ecoles/unige.jpg' WHERE nom_universite = 'UniversitÃ© de GenÃ¨ve (UNIGE)';
UPDATE universite SET image_url = '/images/ecoles/unil.jpg' WHERE nom_universite = 'UniversitÃ© de Lausanne (UNIL)';
UPDATE universite SET image_url = '/images/ecoles/melbourne.jpg' WHERE nom_universite = 'The University of Melbourne';
UPDATE universite SET image_url = '/images/ecoles/sydney.jpg' WHERE nom_universite = 'The University of Sydney';
UPDATE universite SET image_url = '/images/ecoles/anu-canberra.jpg' WHERE nom_universite = 'Australian National University (ANU)';

-- Fallback SVG uniquement si une universitÃ© n'a pas d'image dÃ©finie
UPDATE universite SET image_url = '/api/ecoles/' || id || '/image.svg' WHERE image_url IS NULL OR image_url = '';

-- 7. 50 Bourses rÃ©elles et rÃ©fÃ©rencÃ©es (5 par pays x 10 pays)

-- === FRANCE (5) ===
INSERT INTO bourse (titre, description, organisme_source_id, pays_accueil_id, universite_id, niveau_requis, duree, langue_requise, montant, historique_ecole, apport_ecole, lien_officiel, date_ouverture, date_limite, statut, date_verification, places_restantes, date_maj_places) VALUES
('France Excellence Eiffel (Master & Doctorat)',
 'Programme phare du ministÃ¨re franÃ§ais de l''Europe et des Affaires Ã©trangÃ¨res destinÃ© Ã  attirer les meilleurs Ã©tudiants Ã©trangers dans les Ã©tablissements franÃ§ais.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Campus France / MEAE'),
 (SELECT id FROM pays WHERE code_iso = 'FRA'),
 (SELECT id FROM universite WHERE nom_universite = 'Sorbonne UniversitÃ©'),
 'Master / Doctorat', '12 Ã  36 mois', 'FranÃ§ais B2 ou Anglais B2 selon cursus', '1 181 â‚¬ Ã  1 800 â‚¬ / mois + voyage & sÃ©curitÃ© sociale',
 'Sorbonne UniversitÃ©, fondÃ©e en 1257, est l''une des plus anciennes institutions acadÃ©miques d''Europe.',
 'Encadrement scientifique de haut niveau, accÃ¨s aux bibliothÃ¨ques historiques et accompagnement Campus France.',
 'https://www.campusfrance.org/fr/le-programme-de-bourses-eiffel',
 '2026-10-01', '2027-01-08', 'OUVERTE', NOW(), 350, NOW()),

('Bourse Ã‰mile Boutmy (Sciences Po Paris)',
 'Bourse de mÃ©rite et de profil destinÃ©e aux Ã©tudiants internationaux primo-arrivants hors Union europÃ©enne admis au CollÃ¨ge universitaire ou en Master Ã  Sciences Po.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Sciences Po Paris'),
 (SELECT id FROM pays WHERE code_iso = 'FRA'),
 (SELECT id FROM universite WHERE nom_universite = 'Sciences Po Paris'),
 'Licence / Master', '2 Ã  3 ans', 'FranÃ§ais ou Anglais (selon programme)', 'Jusqu''Ã  14 720 â‚¬ Ã  18 500 â‚¬ / an d''exonÃ©ration',
 'CrÃ©Ã©e en 1872 par Ã‰mile Boutmy pour former les Ã©lites publiques et internationales.',
 'Formation pluridisciplinaire en sciences sociales, rÃ©seau diplomatique et stage international intÃ©grÃ©.',
 'https://www.sciencespo.fr/students/fr/financer/bourses-aides-financieres/bourse-emile-boutmy.html',
 '2026-10-15', '2027-02-20', 'OUVERTE', NOW(), 60, NOW()),

('Bourse Internationale ENS Paris-Saclay',
 'Programme de bourses destinÃ© aux Ã©tudiants Ã©trangers hautement qualifiÃ©s souhaitant prÃ©parer un Master recherche ou effectuer un sÃ©jour doctoral Ã  l''ENS Paris-Saclay.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'ENS Paris-Saclay'),
 (SELECT id FROM pays WHERE code_iso = 'FRA'),
 (SELECT id FROM universite WHERE nom_universite = 'ENS Paris-Saclay'),
 'Master / Doctorat', '10 Ã  12 mois renouvelable', 'Anglais B2 ou FranÃ§ais B2', '1 000 â‚¬ / mois + hÃ©bergement prioritaire sur campus',
 'FondÃ©e en 1912, l''ENS Paris-Saclay forme des chercheurs et enseignants-chercheurs d''Ã©lite.',
 'Immersion directe dans les laboratoires CNRS/ENS et prÃ©paration privilÃ©giÃ©e au doctorat.',
 'https://ens-paris-saclay.fr/international/bourses-internationales',
 '2026-11-01', '2027-02-15', 'OUVERTE', NOW(), 25, NOW()),

('Bourses d''Excellence Master IDEX Paris-Saclay',
 'Bourses attribuÃ©es aux Ã©tudiants internationaux primo-arrivants admis dans un programme de Master de l''UniversitÃ© Paris-Saclay.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'UniversitÃ© Paris-Saclay'),
 (SELECT id FROM pays WHERE code_iso = 'FRA'),
 (SELECT id FROM universite WHERE nom_universite = 'UniversitÃ© Paris-Saclay'),
 'Master', '1 Ã  2 ans', 'Anglais B2 ou FranÃ§ais B2', '10 000 â‚¬ / an + 1 000 â‚¬ frais de voyage',
 'PÃ´le scientifique mondial issu du regroupement des grandes Ã©coles et universitÃ©s du plateau de Saclay.',
 'AccÃ¨s Ã  plus de 275 laboratoires de recherche de pointe et rÃ©seau industriel majeur.',
 'https://www.universite-paris-saclay.fr/admission/bourses-et-aides-financieres/bourses-internationales-de-master-idex',
 '2026-12-01', '2027-04-30', 'OUVERTE', NOW(), 120, NOW()),

('Programme France Excellence Charpak (Master)',
 'Bourse du gouvernement franÃ§ais soutenant les Ã©tudiants internationaux brillants (programme Charpak) pour suivre un Master en France.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Campus France / MEAE'),
 (SELECT id FROM pays WHERE code_iso = 'FRA'),
 (SELECT id FROM universite WHERE nom_universite = 'Sorbonne UniversitÃ©'),
 'Master', '10 Ã  20 mois', 'Anglais ou FranÃ§ais B2', '860 â‚¬ / mois + exonÃ©ration visa & accÃ¨s logement CROUS',
 'Dispositif bilatÃ©ral historique de coopÃ©ration universitaire avec la France.',
 'Accompagnement personnalisÃ© Ã  l''arrivÃ©e, couverture sociale et exonÃ©ration des frais d''inscription.',
 'https://www.inde.campusfrance.org/charpak-master-scholarship',
 '2026-12-10', '2027-03-31', 'OUVERTE', NOW(), 40, NOW()),

-- === ALLEMAGNE (5) ===
('DAAD EPOS (Development-Related Postgraduate Courses)',
 'Bourse complÃ¨te du DAAD permettant aux jeunes professionnels et diplÃ´mÃ©s de suivre un Master ou Doctorat liÃ© au dÃ©veloppement durable en Allemagne.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'DAAD'),
 (SELECT id FROM pays WHERE code_iso = 'DEU'),
 (SELECT id FROM universite WHERE nom_universite = 'Technical University of Munich (TUM)'),
 'Master / Doctorat', '12 Ã  36 mois', 'Anglais IELTS 6.5+ ou Allemand B2', '992 â‚¬ / mois (Master) ou 1 300 â‚¬ / mois (PhD) + voyage & assurance',
 'La TUM est l''une des meilleures universitÃ©s techniques d''Europe depuis 1868.',
 'Cours orientÃ©s vers l''impact industriel et Ã©cologique, forte insertion professionnelle.',
 'https://www.daad.de/en/studying-in-germany/scholarships/daad-scholarships/',
 '2026-08-15', '2027-01-31', 'OUVERTE', NOW(), 150, NOW()),

('DAAD Research Grants (Doctorat en Allemagne)',
 'Financement de projets de recherche doctorale complets ou de sÃ©jours de recherche dans une universitÃ© ou un institut allemand reconnu.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'DAAD'),
 (SELECT id FROM pays WHERE code_iso = 'DEU'),
 (SELECT id FROM universite WHERE nom_universite = 'RWTH Aachen University'),
 'Doctorat', '1 Ã  4 ans', 'Anglais C1 ou Allemand B2', '1 300 â‚¬ / mois + assurance santÃ© + billets d''avion',
 'RWTH Aachen forme l''Ã©lite de l''ingÃ©nierie allemande depuis 1870.',
 'AccÃ¨s Ã  des infrastructures de recherche industrielle et financements de mobilitÃ© congrÃ¨s.',
 'https://www.daad.de/en/find-funding/phd-and-postdocs/',
 '2026-09-01', '2027-02-15', 'OUVERTE', NOW(), NULL, NULL),

('Deutschlandstipendium (Bourse Nationale de MÃ©rite)',
 'Programme national public-privÃ© attribuant une bourse mensuelle de mÃ©rite Ã  des Ã©tudiants trÃ¨s performants inscrits dans une universitÃ© allemande.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'BMBF Deutschlandstipendium'),
 (SELECT id FROM pays WHERE code_iso = 'DEU'),
 (SELECT id FROM universite WHERE nom_universite = 'Technical University of Munich (TUM)'),
 'Licence / Master', '1 an renouvelable', 'Allemand ou Anglais selon cursus', '300 â‚¬ / mois (cumulable avec d''autres revenus)',
 'Partenariat unique entre l''Ã‰tat fÃ©dÃ©ral allemand et plus de 700 entreprises mÃ©cÃ¨nes.',
 'Mentorat par des entreprises partenaires, accÃ¨s Ã  des rÃ©seaux de stages et recrutement.',
 'https://www.deutschlandstipendium.de/deutschlandstipendium/de/home/home_node.html',
 '2026-11-01', '2027-05-15', 'OUVERTE', NOW(), 200, NOW()),

('Bourses de la Fondation Heinrich BÃ¶ll',
 'Soutien financier et intellectuel aux Ã©tudiants internationaux engagÃ©s sur les enjeux d''Ã©cologie, de dÃ©mocratie et de droits humains.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Heinrich-BÃ¶ll-Stiftung'),
 (SELECT id FROM pays WHERE code_iso = 'DEU'),
 (SELECT id FROM universite WHERE nom_universite = 'Humboldt-UniversitÃ¤t zu Berlin'),
 'Master / Doctorat', 'DurÃ©e du cursus', 'Allemand B2 minimum requis', '992 â‚¬ / mois + frais d''Ã©tudes + sÃ©minaires',
 'Humboldt-UniversitÃ¤t zu Berlin incarne le modÃ¨le universitaire moderne depuis 1810.',
 'IntÃ©gration Ã  un rÃ©seau de boursiers engagÃ©s, ateliers de leadership et suivi acadÃ©mique.',
 'https://www.boell.de/en/scholarships',
 '2026-12-01', '2027-03-01', 'OUVERTE', NOW(), 100, NOW()),

('Bourses Internationales Konrad-Adenauer-Stiftung (KAS)',
 'Bourses de Master et Doctorat pour Ã©tudiants Ã©trangers prÃ©sentant d''excellents rÃ©sultats acadÃ©miques et un engagement civique actif.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Konrad-Adenauer-Stiftung'),
 (SELECT id FROM pays WHERE code_iso = 'DEU'),
 (SELECT id FROM universite WHERE nom_universite = 'Humboldt-UniversitÃ¤t zu Berlin'),
 'Master / Doctorat', '2 Ã  3 ans', 'Allemand B2 minimum', '992 â‚¬ / mois (Master) ou 1 400 â‚¬ / mois (Doctorat)',
 'Fondation allemande reconnue pour son soutien Ã  la coopÃ©ration internationale et aux sciences politiques.',
 'Programme d''accompagnement culturel, sÃ©minaires politiques et rÃ©seau mondial d''anciens boursiers.',
 'https://www.kas.de/en/web/begabtenfoerderung-und-kultur/auslaenderfoerderung',
 '2026-11-15', '2027-07-15', 'OUVERTE', NOW(), 80, NOW()),

-- === ROYAUME-UNI (5) ===
('Chevening Scholarships (Master au Royaume-Uni)',
 'Programme prestigieux du gouvernement britannique finanÃ§ant intÃ©gralement un Master d''un an dans n''importe quelle universitÃ© du Royaume-Uni.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'UK FCDO / Chevening'),
 (SELECT id FROM pays WHERE code_iso = 'GBR'),
 (SELECT id FROM universite WHERE nom_universite = 'London School of Economics (LSE)'),
 'Master', '1 an', 'Anglais IELTS 6.5+', '100% frais de scolaritÃ© + allocation mensuelle + vol A/R',
 'La LSE forme depuis 1895 des dÃ©cideurs Ã©conomiques et politiques de premier plan.',
 'AccÃ¨s au rÃ©seau mondial Chevening (55 000+ alumni) et Ã©vÃ©nements officiels Ã  Londres.',
 'https://www.chevening.org/scholarships/',
 '2026-08-04', '2027-08-01', 'OUVERTE', NOW(), 1500, NOW()),

('Gates Cambridge Scholarship',
 'Bourse intÃ©grale trÃ¨s sÃ©lective financÃ©e par la Fondation Bill & Melinda Gates pour prÃ©parer un Master recherche ou un Doctorat Ã  Cambridge.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Gates Cambridge Trust'),
 (SELECT id FROM pays WHERE code_iso = 'GBR'),
 (SELECT id FROM universite WHERE nom_universite = 'University of Cambridge'),
 'Master / Doctorat', '1 Ã  4 ans', 'Anglais C1 (IELTS 7.5+)', '100% frais + ~21 000 Â£ / an d''allocation + billets & visa',
 'FondÃ©e en 1209, Cambridge est un pilier mondial de la recherche scientifique.',
 'CommunautÃ© Gates Cambridge dÃ©diÃ©e, mentorat interdisciplinaire et fonds de confÃ©rence.',
 'https://www.gatescambridge.org/',
 '2026-09-03', '2027-01-07', 'OUVERTE', NOW(), 80, NOW()),

('Clarendon Fund Scholarships (University of Oxford)',
 'Plus grand programme de bourses de troisiÃ¨me cycle d''Oxford, attribuÃ© exclusivement sur le critÃ¨re de l''excellence acadÃ©mique dans toutes les disciplines.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'University of Oxford'),
 (SELECT id FROM pays WHERE code_iso = 'GBR'),
 (SELECT id FROM universite WHERE nom_universite = 'University of Oxford'),
 'Master / Doctorat', 'DurÃ©e complÃ¨te du diplÃ´me', 'Anglais C1 (IELTS 7.5+)', '100% frais de scolaritÃ© + allocation annuelle (~19 237 Â£)',
 'Oxford, fondÃ©e en 1096, dispense un enseignement unique par tutoriels personnalisÃ©s.',
 'Appartenance au Clarendon Scholars'' Council et accÃ¨s Ã  toutes les ressources d''Oxford.',
 'https://www.ox.ac.uk/clarendon',
 '2026-10-01', '2027-01-20', 'OUVERTE', NOW(), 200, NOW()),

('Commonwealth Master''s & PhD Scholarships',
 'Bourses du gouvernement britannique destinÃ©es aux citoyens des pays du Commonwealth pour des Ã©tudes de Master ou Doctorat Ã  fort impact de dÃ©veloppement.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Commonwealth Scholarship Commission'),
 (SELECT id FROM pays WHERE code_iso = 'GBR'),
 (SELECT id FROM universite WHERE nom_universite = 'London School of Economics (LSE)'),
 'Master / Doctorat', '1 Ã  3 ans', 'Anglais IELTS 6.5+', 'Frais complets + allocation mensuelle + vol + indemnitÃ©s',
 'Programme crÃ©Ã© en 1959 pour renforcer les compÃ©tences scientifiques et publiques.',
 'Soutien logistique complet et intÃ©gration aux rÃ©seaux de recherche du Royaume-Uni.',
 'https://cscuk.fcdo.gov.uk/scholarships/',
 '2026-09-10', '2027-03-15', 'OUVERTE', NOW(), 300, NOW()),

('GREAT Scholarships (British Council)',
 'Bourses cofinancÃ©es par la campagne GREAT Britain et les universitÃ©s partenaires offrant une rÃ©duction majeure des frais de Master d''un an.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'British Council GREAT'),
 (SELECT id FROM pays WHERE code_iso = 'GBR'),
 (SELECT id FROM universite WHERE nom_universite = 'University of Oxford'),
 'Master', '1 an', 'Anglais IELTS 6.5+', 'Minimum 10 000 Â£ sur les frais de scolaritÃ©',
 'Partenariat avec plus de 50 universitÃ©s britanniques d''excellence.',
 'RÃ©duction directe des frais universitaires et accueil dÃ©diÃ© par le British Council.',
 'https://study-uk.britishcouncil.org/scholarships-funding/great-scholarships',
 '2026-11-01', '2027-05-30', 'OUVERTE', NOW(), 210, NOW()),

-- === CANADA (5) ===
('Vanier Canada Graduate Scholarships (Vanier CGS)',
 'Bourse doctorale fÃ©dÃ©rale parmi les plus prestigieuses au monde, rÃ©compensant l''excellence acadÃ©mique et le leadership au Canada.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Gouvernement du Canada (IRSC/CRSNG/CRSH)'),
 (SELECT id FROM pays WHERE code_iso = 'CAN'),
 (SELECT id FROM universite WHERE nom_universite = 'University of Toronto'),
 'Doctorat', '3 ans', 'Anglais ou FranÃ§ais selon universitÃ©', '50 000 CAD / an pendant 3 ans',
 'L''UniversitÃ© de Toronto est la premiÃ¨re universitÃ© du Canada en recherche et innovation.',
 'Financement doctoral complet permettant de se consacrer intÃ©gralement Ã  la thÃ¨se.',
 'https://vanier.gc.ca/en/home-accueil.html',
 '2026-07-01', '2027-01-15', 'OUVERTE', NOW(), 166, NOW()),

('Lester B. Pearson International Scholarship (UofT)',
 'Bourse complÃ¨te de 4 ans destinÃ©e aux lycÃ©ens internationaux exceptionnels faisant preuve de crÃ©ativitÃ© et de leadership.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'University of Toronto'),
 (SELECT id FROM pays WHERE code_iso = 'CAN'),
 (SELECT id FROM universite WHERE nom_universite = 'University of Toronto'),
 'Licence (Bachelor)', '4 ans', 'Anglais IELTS 6.5+ / TOEFL 100+', '100% frais + livres + rÃ©sidence universitaire (4 ans)',
 'FondÃ©e en 1827, UofT attire des talents de plus de 160 pays.',
 'Prise en charge intÃ©grale du premier cycle et accompagnement par les collÃ¨ges de Toronto.',
 'https://future.utoronto.ca/pearson/about/',
 '2026-09-15', '2027-01-15', 'OUVERTE', NOW(), 37, NOW()),

('McCall MacBain Scholarships (McGill University)',
 'Programme complet de bourses de Master Ã  McGill combinant financement intÃ©gral, mentorat et dÃ©veloppement du leadership.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'McGill University'),
 (SELECT id FROM pays WHERE code_iso = 'CAN'),
 (SELECT id FROM universite WHERE nom_universite = 'McGill University'),
 'Master', '2 ans', 'Anglais ou FranÃ§ais (cursus en anglais)', '100% frais de scolaritÃ© + 2 000 CAD / mois + relocalisation',
 'McGill est reconnue mondialement depuis 1821 pour sa recherche et son rayonnement.',
 'Coaching individuel, sÃ©minaires interdisciplinaires et rÃ©seau de mentors dirigeants.',
 'https://mccallmacbainscholars.org/',
 '2026-06-01', '2027-01-10', 'OUVERTE', NOW(), 30, NOW()),

('UBC International Scholars Program',
 'Ensemble de bourses d''excellence et de besoin financier pour Ã©tudiants internationaux admis en premier cycle Ã  l''UBC.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'University of British Columbia'),
 (SELECT id FROM pays WHERE code_iso = 'CAN'),
 (SELECT id FROM universite WHERE nom_universite = 'University of British Columbia (UBC)'),
 'Licence (Bachelor)', '4 ans', 'Anglais IELTS 6.5+', 'Jusqu''Ã  100% des frais de scolaritÃ© et de subsistance',
 'FondÃ©e en 1908 Ã  Vancouver, UBC est un leader mondial en durabilitÃ© et sciences.',
 'Accompagnement personnalisÃ© et accÃ¨s Ã  un campus international sur la cÃ´te Pacifique.',
 'https://you.ubc.ca/financial-planning/scholarships-awards-international-students/international-scholars/',
 '2026-09-01', '2027-01-15', 'OUVERTE', NOW(), 50, NOW()),

('Bourse d''Exemption UdeM (UniversitÃ© de MontrÃ©al)',
 'ExonÃ©ration partielle ou totale des droits de scolaritÃ© supplÃ©mentaires exigÃ©s aux Ã©tudiants internationaux Ã  l''UniversitÃ© de MontrÃ©al.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'UniversitÃ© de MontrÃ©al'),
 (SELECT id FROM pays WHERE code_iso = 'CAN'),
 (SELECT id FROM universite WHERE nom_universite = 'UniversitÃ© de MontrÃ©al (UdeM)'),
 'Licence / Master / Doctorat', 'DurÃ©e du programme', 'FranÃ§ais B2/C1', 'ExonÃ©ration jusqu''Ã  13 000 CAD Ã  25 000 CAD / an',
 'PremiÃ¨re universitÃ© francophone de recherche au Canada et berceau de l''institut MILA.',
 'RÃ©duction majeure des coÃ»ts d''Ã©tudes Ã  MontrÃ©al et intÃ©gration rapide en laboratoire.',
 'https://admission.umontreal.ca/bourses-pour-etudiants-internationaux/',
 '2026-10-01', '2027-02-01', 'OUVERTE', NOW(), NULL, NULL),

-- === Ã‰TATS-UNIS (5) ===
('Fulbright Foreign Student Program',
 'Programme phare d''Ã©change du gouvernement amÃ©ricain permettant aux diplÃ´mÃ©s et jeunes chercheurs d''Ã©tudier ou de mener des recherches aux Ã‰tats-Unis.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'U.S. Department of State / Fulbright'),
 (SELECT id FROM pays WHERE code_iso = 'USA'),
 (SELECT id FROM universite WHERE nom_universite = 'Columbia University'),
 'Master / Doctorat', '1 Ã  2 ans', 'Anglais TOEFL 90+ / IELTS 7.0', 'Frais de scolaritÃ© + allocation mensuelle + assurance + vol',
 'Columbia University (1754) offre un accÃ¨s direct aux institutions internationales de New York.',
 'Statut prestigieux Fulbright, visa J-1 accompagnÃ© et rÃ©seau mondial d''anciens boursiers.',
 'https://foreign.fulbrightonline.org/',
 '2026-03-01', '2027-05-01', 'OUVERTE', NOW(), 4000, NOW()),

('Knight-Hennessy Scholars (Stanford University)',
 'Bourse intÃ©grale formant une communautÃ© multidisciplinaire de futurs leaders mondiaux inscrits dans n''importe quel programme graduate de Stanford.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Stanford University / Knight-Hennessy'),
 (SELECT id FROM pays WHERE code_iso = 'USA'),
 (SELECT id FROM universite WHERE nom_universite = 'Stanford University'),
 'Master / Doctorat / MBA / JD', 'Jusqu''Ã  3 ans', 'Anglais TOEFL 100+', '100% frais de scolaritÃ© + allocation de vie + voyage annuel',
 'Stanford est le moteur acadÃ©mique de la Silicon Valley depuis 1885.',
 'Formation au leadership King Global Leadership Program et accÃ¨s Ã  l''Ã©cosystÃ¨me Stanford.',
 'https://knight-hennessy.stanford.edu/',
 '2026-06-01', '2027-01-15', 'OUVERTE', NOW(), 100, NOW()),

('Hubert H. Humphrey Fellowship Program',
 'Bourse non diplÃ´mante d''un an destinÃ©e aux professionnels en milieu de carriÃ¨re ayant un fort potentiel de leadership dans le service public.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'U.S. Department of State / Fulbright'),
 (SELECT id FROM pays WHERE code_iso = 'USA'),
 (SELECT id FROM universite WHERE nom_universite = 'Columbia University'),
 'Professionnel / Post-Master', '10 mois', 'Anglais TOEFL / IELTS', '100% frais + allocation mensuelle + stage professionnel + vol',
 'Programme gÃ©rÃ© par le DÃ©partement d''Ã‰tat amÃ©ricain en partenariat avec de grandes universitÃ©s.',
 'Perfectionnement professionnel, sÃ©minaires Ã  Washington et immersion dans des organisations US.',
 'https://www.humphreyfellowship.org/',
 '2026-05-01', '2027-03-01', 'OUVERTE', NOW(), 150, NOW()),

('AAUW International Fellowships',
 'Bourses dÃ©diÃ©es aux femmes non-citoyennes amÃ©ricaines poursuivant des Ã©tudes supÃ©rieures (Master, Doctorat ou Postdoc) aux Ã‰tats-Unis.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'AAUW'),
 (SELECT id FROM pays WHERE code_iso = 'USA'),
 (SELECT id FROM universite WHERE nom_universite = 'Stanford University'),
 'Master / Doctorat / Postdoc', '1 an renouvelable', 'Anglais TOEFL / IELTS', '20 000 USD (Master) Ã  50 000 USD (Postdoc)',
 'L''AAUW soutient l''accÃ¨s des femmes aux plus hauts niveaux acadÃ©miques depuis 1881.',
 'Financement direct de la recherche et rÃ©seau international de chercheuses.',
 'https://www.aauw.org/resources/programs/fellowships-grants/current-opportunities/international/',
 '2026-08-01', '2027-01-15', 'OUVERTE', NOW(), 60, NOW()),

('MIT International Need-Based Financial Aid',
 'Aide financiÃ¨re intÃ©grale basÃ©e sur les besoins rÃ©els des familles pour tout Ã©tudiant international admis en premier cycle au MIT.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'MIT Student Financial Services'),
 (SELECT id FROM pays WHERE code_iso = 'USA'),
 (SELECT id FROM universite WHERE nom_universite = 'Massachusetts Institute of Technology (MIT)'),
 'Licence (Bachelor)', '4 ans', 'Anglais TOEFL / SAT', 'Jusqu''Ã  100% des frais de scolaritÃ©, logement et repas',
 'ClassÃ© 1er mondial, le MIT applique une politique Need-Blind sans distinction de nationalitÃ©.',
 'AccÃ¨s dÃ¨s la premiÃ¨re annÃ©e aux laboratoires du MIT (programme UROP).',
 'https://sfs.mit.edu/undergraduate-students/apply-for-aid/international-students/',
 '2026-09-01', '2027-02-15', 'OUVERTE', NOW(), NULL, NULL),

-- === JAPON (5) ===
('MEXT Research Student Scholarship (Ambassade / UniversitÃ©)',
 'Bourse complÃ¨te du gouvernement japonais pour les Ã©tudiants internationaux souhaitant effectuer un Master, un Doctorat ou de la recherche au Japon.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'MEXT Japon'),
 (SELECT id FROM pays WHERE code_iso = 'JPN'),
 (SELECT id FROM universite WHERE nom_universite = 'The University of Tokyo (UTokyo)'),
 'Master / Doctorat', '2 Ã  5 ans', 'Anglais ou Japonais (cours de japonais inclus)', '100% frais + 144 000 Ã  145 000 JPY / mois + vol A/R',
 'FondÃ©e en 1877, UTokyo est la rÃ©fÃ©rence acadÃ©mique absolue au Japon.',
 'ExonÃ©ration totale des frais universitaires et 6 mois de formation intensive en japonais.',
 'https://www.studyinjapan.go.jp/en/smap-stopj-applications-research.html',
 '2026-04-15', '2027-05-30', 'OUVERTE', NOW(), 3000, NOW()),

('MEXT Undergraduate Students Scholarship',
 'Bourse gouvernementale japonaise couvrant 5 annÃ©es (1 an de langue japonaise + 4 ans de licence) dans une universitÃ© nationale du Japon.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'MEXT Japon'),
 (SELECT id FROM pays WHERE code_iso = 'JPN'),
 (SELECT id FROM universite WHERE nom_universite = 'Tokyo Institute of Technology (Institute of Science Tokyo)'),
 'Licence (Bachelor)', '5 ans', 'Formation prÃ©paratoire en japonais fournie', '100% frais + 117 000 JPY / mois + vol A/R',
 'Institute of Science Tokyo excelle dans l''ingÃ©nierie, les matÃ©riaux et la robotique.',
 'AnnÃ©e prÃ©paratoire linguistique intÃ©grÃ©e et accÃ¨s garanti aux laboratoires japonais.',
 'https://www.studyinjapan.go.jp/en/smap-stopj-applications-undergraduate.html',
 '2026-04-15', '2027-05-30', 'OUVERTE', NOW(), 500, NOW()),

('JASSO Monbukagakusho Honors Scholarship',
 'Allocation mensuelle de l''agence JASSO destinÃ©e aux Ã©tudiants internationaux autofinancÃ©s prÃ©sentant d''excellents rÃ©sultats dans une universitÃ© japonaise.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'JASSO'),
 (SELECT id FROM pays WHERE code_iso = 'JPN'),
 (SELECT id FROM universite WHERE nom_universite = 'The University of Tokyo (UTokyo)'),
 'Licence / Master / Doctorat', '6 Ã  12 mois', 'Anglais ou Japonais', '48 000 JPY / mois',
 'La Japan Student Services Organization coordonne l''aide aux Ã©tudiants Ã©trangers au Japon.',
 'ComplÃ©ment mensuel stable facilitant le logement et la vie quotidienne Ã  Tokyo.',
 'https://www.jasso.go.jp/en/study_j/scholarships/scholarship/shoureihi/index.html',
 '2026-10-01', '2027-04-30', 'OUVERTE', NOW(), 5000, NOW()),

('ADB-Japan Scholarship Program (ADB-JSP)',
 'Bourse complÃ¨te de la Banque Asiatique de DÃ©veloppement pour des Ã©tudes de Master en Ã©conomie, gestion, sciences et dÃ©veloppement au Japon.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Asian Development Bank / UTokyo'),
 (SELECT id FROM pays WHERE code_iso = 'JPN'),
 (SELECT id FROM universite WHERE nom_universite = 'The University of Tokyo (UTokyo)'),
 'Master', '2 ans', 'Anglais IELTS 6.5+', '100% frais + allocation logement/vie + livres + vol A/R',
 'Programme conjoint entre le gouvernement japonais, l''ADB et les meilleures universitÃ©s d''Asie.',
 'Financement intÃ©gral sans frais cachÃ©s et rÃ©seau professionnel international.',
 'https://www.adb.org/work-with-us/careers/japan-scholarship-program',
 '2026-09-01', '2027-03-31', 'OUVERTE', NOW(), 135, NOW()),

('Kyoto University International Undergraduate Program (Kyoto iUP)',
 'Programme complet en 4,5 ans combinant cours intensifs de japonais et licence en anglais/japonais avec bourse d''exonÃ©ration et allocation mensuelle.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Kyoto University'),
 (SELECT id FROM pays WHERE code_iso = 'JPN'),
 (SELECT id FROM universite WHERE nom_universite = 'Kyoto University'),
 'Licence (Bachelor)', '4,5 ans', 'Anglais (aucun japonais requis Ã  l''entrÃ©e)', 'ExonÃ©ration complÃ¨te + jusqu''Ã  120 000 JPY / mois',
 'Kyoto University compte 11 prix Nobel et privilÃ©gie la recherche autonome dÃ¨s la licence.',
 'Transition progressive vers les cours bilingues et accompagnement individuel.',
 'https://www.iup.kyoto-u.ac.jp/',
 '2026-11-01', '2027-02-15', 'OUVERTE', NOW(), 30, NOW()),

-- === CORÃ‰E DU SUD (5) ===
('GKS Graduate Scholarship (Global Korea Scholarship - Master/PhD)',
 'Bourse gouvernementale corÃ©enne couvrant 1 an de corÃ©en intensif suivi du Master ou Doctorat dans les meilleures universitÃ©s de CorÃ©e.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'NIIED Study in Korea'),
 (SELECT id FROM pays WHERE code_iso = 'KOR'),
 (SELECT id FROM universite WHERE nom_universite = 'Seoul National University (SNU)'),
 'Master / Doctorat', '3 Ã  4 ans', 'Anglais ou CorÃ©en (1 an de corÃ©en inclus)', '100% frais + ~1 000 000 KRW / mois + vol + assurance',
 'SNU est l''universitÃ© nationale nÂ°1 de CorÃ©e du Sud depuis 1946.',
 'Immersion culturelle complÃ¨te, apprentissage du corÃ©en et diplÃ´me de rang mondial.',
 'https://www.studyinkorea.go.kr/en/sub/gks/allnew_invite.do',
 '2026-09-15', '2027-03-15', 'OUVERTE', NOW(), 1300, NOW()),

('GKS Undergraduate Scholarship (Global Korea Scholarship)',
 'Bourse gouvernementale complÃ¨te pour les bacheliers Ã©trangers souhaitant effectuer un Bachelor (4 ans + 1 an de langue) en CorÃ©e du Sud.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'NIIED Study in Korea'),
 (SELECT id FROM pays WHERE code_iso = 'KOR'),
 (SELECT id FROM universite WHERE nom_universite = 'Seoul National University (SNU)'),
 'Licence (Bachelor)', '5 ans', 'Anglais ou CorÃ©en (formation linguistique incluse)', '100% frais + 900 000 KRW / mois + billet d''avion',
 'GÃ©rÃ© par le NIIED pour renforcer la coopÃ©ration acadÃ©mique internationale.',
 'Prise en charge de la scolaritÃ©, du logement initial et de l''assurance mÃ©dicale.',
 'https://www.studyinkorea.go.kr/en/sub/gks/allnew_invite.do',
 '2026-09-01', '2027-02-28', 'OUVERTE', NOW(), 260, NOW()),

('KAIST International Graduate Scholarship',
 'Bourse complÃ¨te attribuÃ©e aux Ã©tudiants internationaux admis en Master ou Doctorat Ã  KAIST, la rÃ©fÃ©rence corÃ©enne en sciences et technologies.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'KAIST'),
 (SELECT id FROM pays WHERE code_iso = 'KOR'),
 (SELECT id FROM universite WHERE nom_universite = 'KAIST'),
 'Master / Doctorat', '2 Ã  4 ans', 'Anglais IELTS 6.5+ / TOEFL 80+', '100% frais de scolaritÃ© + 350 000 Ã  400 000 KRW / mois + lab stipend',
 'FondÃ© en 1971, KAIST est le moteur technologique de la CorÃ©e du Sud.',
 'Cursus 100% en anglais, laboratoires ultra-modernes et logement garanti sur campus.',
 'https://admission.kaist.ac.kr/intl-graduate/Support/Scholarships',
 '2026-08-20', '2027-04-01', 'OUVERTE', NOW(), 250, NOW()),

('POSTECH Graduate International Scholarship',
 'Financement complet des Ã©tudes de Master et Doctorat en ingÃ©nierie et sciences fondamentales Ã  POSTECH.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'POSTECH'),
 (SELECT id FROM pays WHERE code_iso = 'KOR'),
 (SELECT id FROM universite WHERE nom_universite = 'POSTECH'),
 'Master / Doctorat', '2 Ã  5 ans', 'Anglais TOEFL / IELTS', '100% frais de scolaritÃ© + allocation recherche mensuelle',
 'UniversitÃ© de recherche sÃ©lective fondÃ©e en 1986 Ã  Pohang.',
 'Ratio professeurs/Ã©tudiants exceptionnel et Ã©quipements de pointe (synchrotron).',
 'https://adm-g.postech.ac.kr/',
 '2026-09-01', '2027-03-20', 'OUVERTE', NOW(), 100, NOW()),

('SNU President Fellowship (SPF)',
 'Bourse prestigieuse de l''UniversitÃ© Nationale de SÃ©oul destinÃ©e aux enseignants et chercheurs de pays en dÃ©veloppement prÃ©parant un Doctorat Ã  SNU.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Seoul National University'),
 (SELECT id FROM pays WHERE code_iso = 'KOR'),
 (SELECT id FROM universite WHERE nom_universite = 'Seoul National University (SNU)'),
 'Doctorat', '3 Ã  4 ans', 'Anglais ou CorÃ©en', '100% frais + 1 500 000 Ã  2 000 000 KRW / mois + vol + cours de corÃ©en',
 'SNU est classÃ©e 1Ã¨re universitÃ© de CorÃ©e du Sud dans tous les classements internationaux.',
 'Financement doctoral parmi les plus gÃ©nÃ©reux d''Asie et intÃ©gration de haut niveau.',
 'https://en.snu.ac.kr/admission/overview/scholarships',
 '2026-10-01', '2027-03-10', 'OUVERTE', NOW(), 20, NOW()),

-- === CHINE (5) ===
('Chinese Government Scholarship (CSC - Type A & Type B)',
 'Bourse nationale du China Scholarship Council couvrant Bachelor, Master et Doctorat dans plus de 280 universitÃ©s chinoises.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'China Scholarship Council (CSC)'),
 (SELECT id FROM pays WHERE code_iso = 'CHN'),
 (SELECT id FROM universite WHERE nom_universite = 'Tsinghua University'),
 'Licence / Master / Doctorat', '2 Ã  5 ans', 'Anglais ou Chinois HSK 4+', '100% frais + logement campus + 2 500 Ã  3 500 CNY / mois + assurance',
 'Tsinghua University est la nÂ°1 en Chine en sciences, ingÃ©nierie et IA.',
 'Prise en charge totale des frais universitaires, dortoirs et couverture mÃ©dicale.',
 'https://www.campuschina.org/',
 '2026-11-01', '2027-03-31', 'OUVERTE', NOW(), 5000, NOW()),

('Schwarzman Scholars (Tsinghua University)',
 'Master d''un an en Affaires Internationales entiÃ¨rement financÃ© Ã  PÃ©kin, conÃ§u sur le modÃ¨le des bourses Rhodes.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Tsinghua University / Schwarzman'),
 (SELECT id FROM pays WHERE code_iso = 'CHN'),
 (SELECT id FROM universite WHERE nom_universite = 'Tsinghua University'),
 'Master', '1 an', 'Anglais C1 (aucun chinois requis)', '100% frais + chambre & pension + vol + voyage d''Ã©tude + allocation',
 'Schwarzman College est un bÃ¢timent primÃ© au cÅ“ur du campus historique de Tsinghua.',
 'Cours enseignÃ©s par des leaders mondiaux, mentorat exÃ©cutif et rÃ©seau global.',
 'https://www.schwarzmanscholars.org/',
 '2026-04-01', '2027-05-20', 'OUVERTE', NOW(), 150, NOW()),

('Yenching Academy Fellowship (Peking University)',
 'Master interdisciplinaire de 2 ans en Ã‰tudes Chinoises enseignÃ© en anglais Ã  l''UniversitÃ© de PÃ©kin.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Peking University / Yenching'),
 (SELECT id FROM pays WHERE code_iso = 'CHN'),
 (SELECT id FROM universite WHERE nom_universite = 'Peking University (PKU)'),
 'Master', '2 ans', 'Anglais C1 (TOEFL 100+ / IELTS 7.0+)', '100% frais + logement + allocation mensuelle + vol A/R',
 'FondÃ©e en 1898, Peking University est le cÅ“ur intellectuel des humanitÃ©s et sciences en Chine.',
 'Voyages de terrain en Chine, mentorat acadÃ©mique et vie en collÃ¨ge rÃ©sidentiel.',
 'https://yenchingacademy.pku.edu.cn/',
 '2026-08-15', '2027-01-15', 'OUVERTE', NOW(), 120, NOW()),

('Shanghai Government Scholarship (SGS)',
 'Bourse municipale de Shanghai (Type A complÃ¨te ou Type B partielle) pour Ã©tudier Ã  Fudan, SJTU ou Tongji.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Shanghai Municipal Education Commission'),
 (SELECT id FROM pays WHERE code_iso = 'CHN'),
 (SELECT id FROM universite WHERE nom_universite = 'Fudan University'),
 'Licence / Master / Doctorat', '2 Ã  4 ans', 'Anglais ou Chinois HSK 4+', '100% frais + logement + 2 500 Ã  3 500 CNY / mois (Type A)',
 'Fudan University (1905) est l''une des universitÃ©s les plus cosmopolites de Chine.',
 'Immersion dans le pÃ´le Ã©conomique et technologique de Shanghai.',
 'https://study.edu.sh.gov.cn/en/',
 '2026-12-01', '2027-05-15', 'OUVERTE', NOW(), 400, NOW()),

('International Chinese Language Teachers Scholarship (CIS)',
 'Bourse du CLEC destinÃ©e aux Ã©tudiants internationaux souhaitant se spÃ©cialiser dans l''enseignement ou la maÃ®trise du chinois mandarin.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Center for Language Education (CLEC)'),
 (SELECT id FROM pays WHERE code_iso = 'CHN'),
 (SELECT id FROM universite WHERE nom_universite = 'Peking University (PKU)'),
 'Licence / Master / Semestre', '1 semestre Ã  4 ans', 'Chinois HSK 3 Ã  HSK 5 selon niveau', '100% frais + logement + 2 500 Ã  3 000 CNY / mois',
 'Programme gÃ©rÃ© par le Center for Language Education and Cooperation.',
 'Certification internationale d''enseignement et immersion linguistique totale.',
 'https://cis.chinese.cn/',
 '2026-11-01', '2027-05-15', 'OUVERTE', NOW(), 1000, NOW()),

-- === SUISSE (5) ===
('Bourses d''Excellence de la ConfÃ©dÃ©ration Suisse (ESKAS)',
 'Bourses gouvernementales fÃ©dÃ©rales destinÃ©es aux jeunes chercheurs Ã©trangers titulaires d''un Master souhaitant faire un Doctorat ou Postdoc en Suisse.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'ConfÃ©dÃ©ration suisse (CFBE / SEFRI)'),
 (SELECT id FROM pays WHERE code_iso = 'CHE'),
 (SELECT id FROM universite WHERE nom_universite = 'ETH Zurich'),
 'Doctorat / Postdoc / Recherche', '1 Ã  3 ans', 'Anglais, FranÃ§ais ou Allemand selon labo', '1 920 Ã  3 500 CHF / mois + assurance + vol + aide logement',
 'GÃ©rÃ©es par la Commission fÃ©dÃ©rale des bourses pour Ã©tudiants Ã©trangers (CFBE).',
 'AccÃ¨s privilÃ©giÃ© aux laboratoires fÃ©dÃ©raux suisses et Ã  l''Ã©cosystÃ¨me R&D helvÃ©tique.',
 'https://www.sbfi.admin.ch/sbfi/fr/home/formation/bourses/bourses-d-excellence-de-la-confederation-suisse-pour-chercheurs-e.html',
 '2026-08-01', '2027-01-15', 'OUVERTE', NOW(), 250, NOW()),

('ETH Zurich Excellence Scholarship & Opportunity Programme (ESOP)',
 'Bourse d''Ã©lite de l''ETH Zurich couvrant les frais de scolaritÃ© et les frais de vie pour les meilleurs candidats en Master.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'ETH Zurich'),
 (SELECT id FROM pays WHERE code_iso = 'CHE'),
 (SELECT id FROM universite WHERE nom_universite = 'ETH Zurich'),
 'Master', '1,5 Ã  2 ans', 'Anglais C1 (ou Allemand selon Master)', '13 500 CHF / semestre + exonÃ©ration complÃ¨te des frais',
 'ClassÃ©e dans le Top 10 mondial, l''ETH Zurich compte 22 prix Nobel.',
 'Mentorat par un professeur de l''ETH et intÃ©gration au rÃ©seau ETH Excellence.',
 'https://ethz.ch/students/en/studies/financial/scholarships/excellencescholarship.html',
 '2026-11-01', '2027-01-15', 'OUVERTE', NOW(), 60, NOW()),

('EPFL Master Excellence Fellowships',
 'Bourses d''excellence attribuÃ©es sur dossier aux meilleurs Ã©tudiants admis en Master Ã  l''Ã‰cole Polytechnique FÃ©dÃ©rale de Lausanne.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'EPFL Lausanne'),
 (SELECT id FROM pays WHERE code_iso = 'CHE'),
 (SELECT id FROM universite WHERE nom_universite = 'EPFL'),
 'Master', '2 ans', 'Anglais ou FranÃ§ais C1', '10 000 CHF / semestre + chambre Ã©tudiante rÃ©servÃ©e',
 'Campus innovant au bord du lac LÃ©man, leader europÃ©en en robotique et sciences du vivant.',
 'Logement garanti Ã  Lausanne et insertion dans les laboratoires de recherche de l''EPFL.',
 'https://www.epfl.ch/education/studies/en/financing-study/grants/excellence-fellowships/',
 '2026-11-15', '2027-04-15', 'OUVERTE', NOW(), 45, NOW()),

('UNIGE Excellence Master Fellowships (FacultÃ© des Sciences)',
 'Bourses d''excellence soutenant les Ã©tudiants internationaux trÃ¨s performants souhaitant suivre un Master of Science Ã  GenÃ¨ve.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'UniversitÃ© de GenÃ¨ve'),
 (SELECT id FROM pays WHERE code_iso = 'CHE'),
 (SELECT id FROM universite WHERE nom_universite = 'UniversitÃ© de GenÃ¨ve (UNIGE)'),
 'Master', '1,5 Ã  2 ans', 'Anglais ou FranÃ§ais B2/C1', '10 000 Ã  15 000 CHF / an (sans charge d''enseignement)',
 'FondÃ©e en 1559, UNIGE collabore Ã©troitement avec le CERN et les organisations de GenÃ¨ve.',
 'Financement dÃ©diÃ© aux Ã©tudes scientifiques sans obligation de tutorat.',
 'https://www.unige.ch/sciences/en/enseignements/formations/masters/excellencemasterfellowships/',
 '2026-12-01', '2027-02-28', 'OUVERTE', NOW(), 25, NOW()),

('Bourses d''Excellence Master UNIL (UniversitÃ© de Lausanne)',
 'Bourses attribuÃ©es Ã  environ 10 Ã©tudiants titulaires d''un diplÃ´me universitaire Ã©tranger pour prÃ©parer un Master Ã  l''UNIL.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'UniversitÃ© de Lausanne'),
 (SELECT id FROM pays WHERE code_iso = 'CHE'),
 (SELECT id FROM universite WHERE nom_universite = 'UniversitÃ© de Lausanne (UNIL)'),
 'Master', 'DurÃ©e rÃ©glementaire du Master', 'FranÃ§ais C1 ou Anglais C1 selon cursus', '1 600 CHF / mois + exonÃ©ration des taxes d''inscription',
 'FondÃ©e en 1537, l''UNIL offre un campus verdoyant au bord du lac LÃ©man.',
 'Allocation mensuelle complÃ¨te et proximitÃ© immÃ©diate des pÃ´les acadÃ©miques lausannois.',
 'https://www.unil.ch/international/fr/home/menuinst/etudiants-internationaux/etudiants-reguliers/bourses-master-de-lunil.html',
 '2026-09-01', '2027-01-15', 'OUVERTE', NOW(), 10, NOW()),

-- === AUSTRALIE (5) ===
('Australia Awards Scholarships (DFAT)',
 'Bourses internationales phares du gouvernement australien pour former les futurs dirigeants et professionnels des pays partenaires.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Australian Government (DFAT / Dept of Education)'),
 (SELECT id FROM pays WHERE code_iso = 'AUS'),
 (SELECT id FROM universite WHERE nom_universite = 'Australian National University (ANU)'),
 'Licence / Master', '2 Ã  4 ans', 'Anglais IELTS 6.5+', '100% frais + billet A/R + allocation bimensuelle + OSHC',
 'ANU Ã  Canberra est l''universitÃ© nationale de recherche de rÃ©fÃ©rence en Australie.',
 'Programme d''introduction acadÃ©mique (IAP) et couverture santÃ© complÃ¨te OSHC.',
 'https://www.dfat.gov.au/people-to-people/australia-awards',
 '2026-02-01', '2027-04-30', 'OUVERTE', NOW(), 1000, NOW()),

('Australian Government Research Training Program (RTP)',
 'Financement fÃ©dÃ©ral des Masters recherche et Doctorats pour Ã©tudiants internationaux dans les meilleures universitÃ©s australiennes.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Australian Government (DFAT / Dept of Education)'),
 (SELECT id FROM pays WHERE code_iso = 'AUS'),
 (SELECT id FROM universite WHERE nom_universite = 'The University of Melbourne'),
 'Master Recherche / Doctorat', '2 Ã  4 ans', 'Anglais IELTS 6.5+', '100% frais de scolaritÃ© + ~37 000 AUD / an + OSHC',
 'Melbourne (1853) est la 1Ã¨re universitÃ© d''Australie selon les classements mondiaux.',
 'Allocation de vie indexÃ©e annuellement et fonds de mobilitÃ© pour confÃ©rences.',
 'https://www.education.gov.au/research-block-grants/research-training-program',
 '2026-08-01', '2027-10-31', 'OUVERTE', NOW(), 600, NOW()),

('Melbourne Research Scholarships (UniMelb)',
 'Bourses d''excellence attribuÃ©es automatiquement aux candidats internationaux les mieux classÃ©s en Master recherche ou PhD Ã  Melbourne.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'University of Melbourne'),
 (SELECT id FROM pays WHERE code_iso = 'AUS'),
 (SELECT id FROM universite WHERE nom_universite = 'The University of Melbourne'),
 'Master Recherche / Doctorat', '2 Ã  3,5 ans', 'Anglais IELTS 6.5+', '100% frais + 38 500 AUD / an + aide Ã  la relocalisation',
 'PÃ´le biomÃ©dical, ingÃ©nierie et sciences humaines de rang mondial Ã  Melbourne.',
 'Ã‰valuation automatique lors de la demande d''admission, sans dossier sÃ©parÃ©.',
 'https://scholarships.unimelb.edu.au/awards/melbourne-research-scholarship',
 '2026-09-01', '2027-10-31', 'OUVERTE', NOW(), 350, NOW()),

('Sydney Scholars International Awards (USyd)',
 'Bourses de mÃ©rite destinÃ©es aux Ã©tudiants internationaux d''exception intÃ©grant l''UniversitÃ© de Sydney.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'University of Sydney'),
 (SELECT id FROM pays WHERE code_iso = 'AUS'),
 (SELECT id FROM universite WHERE nom_universite = 'The University of Sydney'),
 'Licence / Master', '1 Ã  4 ans', 'Anglais IELTS 6.5+', '6 000 Ã  40 000 AUD / an sur les frais de scolaritÃ©',
 'FondÃ©e en 1850, l''UniversitÃ© de Sydney possÃ¨de l''un des plus beaux campus d''OcÃ©anie.',
 'RÃ©duction substantielle des frais de scolaritÃ© et accÃ¨s aux programmes d''excellence.',
 'https://www.sydney.edu.au/scholarships/international.html',
 '2026-09-01', '2027-06-30', 'OUVERTE', NOW(), 150, NOW()),

('Destination Australia Scholarship',
 'Bourse du gouvernement australien encourageant les Ã©tudiants internationaux Ã  Ã©tudier dans les campus rÃ©gionaux australiens.',
 (SELECT id FROM organisme_source WHERE nom_organisme = 'Australian Government (DFAT / Dept of Education)'),
 (SELECT id FROM pays WHERE code_iso = 'AUS'),
 (SELECT id FROM universite WHERE nom_universite = 'Australian National University (ANU)'),
 'Licence / Master / Doctorat', '1 Ã  4 ans', 'Anglais IELTS 6.0+', '15 000 AUD / an pour les frais de vie et d''Ã©tudes',
 'Dispositif fÃ©dÃ©ral valorisant l''attractivitÃ© des campus en dehors des mÃ©gapoles.',
 'Aide financiÃ¨re directe cumulable avec certaines bourses universitaires.',
 'https://www.education.gov.au/destination-australia',
 '2026-10-01', '2027-05-31', 'OUVERTE', NOW(), 400, NOW())
ON CONFLICT (titre) DO NOTHING;


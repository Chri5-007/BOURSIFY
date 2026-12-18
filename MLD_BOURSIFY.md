# MLD — BOURSIFY (Modèle Logique de Données)

Ce document décrit le modèle logique de données (PostgreSQL) pour l'application **BOURSIFY**, basé sur les décisions validées à l'étape 1 :
- Un rôle par compte (`utilisateur` -> `role`).
- Plusieurs catégories par offre (`bourse_categorie`).
- Universités et organismes sources séparés (`universite`, `organisme_source`).
- Suivi des candidatures externes en v1 ; dépôt de dossiers réservé à la version Premium (`est_premium` / `depot_dossier`).
- Recommandations visant à la fois les bourses et les universités.
- Stockage des documents hors PostgreSQL (la base ne conserve que le chemin sécurisé).
- Architecture retenue : **API Spring Boot + interface Swing**.

---

## Conventions

- Noms de tables et de colonnes en minuscules, sans accents (`snake_case`).
- Clés primaires : `BIGINT GENERATED ALWAYS AS IDENTITY`.
- Horodatages : `TIMESTAMP WITH TIME ZONE` (`TIMESTAMPTZ`).
- Mots de passe : stockés uniquement sous forme de hash (`mot_de_passe_hash`).

---

## 1. Tables principales

### `role`
| Colonne | Type | Contraintes |
|---|---|---|
| `id` | `BIGINT` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` |
| `nom_role` | `VARCHAR(50)` | `NOT NULL UNIQUE` (ex: `UTILISATEUR`, `ADMINISTRATEUR`) |

### `utilisateur`
| Colonne | Type | Contraintes |
|---|---|---|
| `id` | `BIGINT` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` |
| `role_id` | `BIGINT` | `NOT NULL REFERENCES role(id)` |
| `email` | `VARCHAR(255)` | `NOT NULL UNIQUE` |
| `mot_de_passe_hash` | `VARCHAR(255)` | `NOT NULL` |
| `nom` | `VARCHAR(100)` | `NOT NULL` |
| `prenom` | `VARCHAR(100)` | `NOT NULL` |
| `est_premium` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` |
| `niveau_etude` | `VARCHAR(100)` | |
| `domaine_etude` | `VARCHAR(150)` | |
| `nationalite_id` | `BIGINT` | `REFERENCES pays(id)` |
| `date_creation` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` |
| `actif` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` |

### `pays`
| Colonne | Type | Contraintes |
|---|---|---|
| `id` | `BIGINT` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` |
| `nom_pays` | `VARCHAR(100)` | `NOT NULL UNIQUE` |
| `code_iso` | `VARCHAR(3)` | `UNIQUE` |

### `categorie`
| Colonne | Type | Contraintes |
|---|---|---|
| `id` | `BIGINT` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` |
| `nom_categorie` | `VARCHAR(100)` | `NOT NULL UNIQUE` |
| `description` | `TEXT` | |

### `organisme_source`
| Colonne | Type | Contraintes |
|---|---|---|
| `id` | `BIGINT` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` |
| `nom_organisme` | `VARCHAR(200)` | `NOT NULL` |
| `site_web` | `VARCHAR(500)` | |
| `pays_id` | `BIGINT` | `REFERENCES pays(id)` |
| `est_verifie` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` |

### `universite`
| Colonne | Type | Contraintes |
|---|---|---|
| `id` | `BIGINT` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` |
| `nom_universite` | `VARCHAR(200)` | `NOT NULL` |
| `pays_id` | `BIGINT` | `NOT NULL REFERENCES pays(id)` |
| `ville` | `VARCHAR(100)` | |
| `site_web` | `VARCHAR(500)` | |

### `bourse`
| Colonne | Type | Contraintes |
|---|---|---|
| `id` | `BIGINT` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` |
| `titre` | `VARCHAR(255)` | `NOT NULL` |
| `description` | `TEXT` | `NOT NULL` |
| `organisme_source_id` | `BIGINT` | `NOT NULL REFERENCES organisme_source(id)` |
| `pays_accueil_id` | `BIGINT` | `REFERENCES pays(id)` |
| `niveau_requis` | `VARCHAR(100)` | `NOT NULL` |
| `montant` | `VARCHAR(150)` | |
| `lien_officiel` | `VARCHAR(500)` | `NOT NULL` |
| `date_ouverture` | `DATE` | `NOT NULL` |
| `date_limite` | `DATE` | `NOT NULL CHECK (date_limite >= date_ouverture)` |
| `statut` | `VARCHAR(30)` | `NOT NULL CHECK (statut IN ('BROUILLON', 'OUVERTE', 'EXPIREE', 'ARCHIVEE'))` |
| `date_verification` | `TIMESTAMPTZ` | `NOT NULL` |
| `places_restantes` | `INTEGER` | `CHECK (places_restantes >= 0)` |
| `date_maj_places` | `TIMESTAMPTZ` | |
| `date_creation` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` |

### `critere_eligibilite`
| Colonne | Type | Contraintes |
|---|---|---|
| `id` | `BIGINT` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` |
| `bourse_id` | `BIGINT` | `NOT NULL REFERENCES bourse(id) ON DELETE CASCADE` |
| `libelle` | `VARCHAR(255)` | `NOT NULL` |
| `obligatoire` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` |

---

## 2. Tables de jonction (associations N..N)

### `bourse_universite`
| Colonne | Type | Contraintes |
|---|---|---|
| `bourse_id` | `BIGINT` | `NOT NULL REFERENCES bourse(id) ON DELETE CASCADE` |
| `universite_id` | `BIGINT` | `NOT NULL REFERENCES universite(id) ON DELETE CASCADE` |
| **Clé primaire** | | `PRIMARY KEY (bourse_id, universite_id)` |

### `bourse_categorie`
| Colonne | Type | Contraintes |
|---|---|---|
| `bourse_id` | `BIGINT` | `NOT NULL REFERENCES bourse(id) ON DELETE CASCADE` |
| `categorie_id` | `BIGINT` | `NOT NULL REFERENCES categorie(id) ON DELETE CASCADE` |
| **Clé primaire** | | `PRIMARY KEY (bourse_id, categorie_id)` |

### `bourse_nationalite`
| Colonne | Type | Contraintes |
|---|---|---|
| `bourse_id` | `BIGINT` | `NOT NULL REFERENCES bourse(id) ON DELETE CASCADE` |
| `pays_id` | `BIGINT` | `NOT NULL REFERENCES pays(id) ON DELETE CASCADE` |
| **Clé primaire** | | `PRIMARY KEY (bourse_id, pays_id)` |

### `favori`
| Colonne | Type | Contraintes |
|---|---|---|
| `utilisateur_id` | `BIGINT` | `NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE` |
| `bourse_id` | `BIGINT` | `NOT NULL REFERENCES bourse(id) ON DELETE CASCADE` |
| `date_ajout` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` |
| **Clé primaire** | | `PRIMARY KEY (utilisateur_id, bourse_id)` |

### `pays_suivi`
| Colonne | Type | Contraintes |
|---|---|---|
| `utilisateur_id` | `BIGINT` | `NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE` |
| `pays_id` | `BIGINT` | `NOT NULL REFERENCES pays(id) ON DELETE CASCADE` |
| **Clé primaire** | | `PRIMARY KEY (utilisateur_id, pays_id)` |

---

## 3. Suivi, documents, consentements et administration

### `suivi_candidature`
| Colonne | Type | Contraintes |
|---|---|---|
| `id` | `BIGINT` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` |
| `utilisateur_id` | `BIGINT` | `NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE` |
| `bourse_id` | `BIGINT` | `NOT NULL REFERENCES bourse(id) ON DELETE CASCADE` |
| `statut` | `VARCHAR(30)` | `NOT NULL CHECK (statut IN ('A_PREPARER', 'EN_COURS', 'SOUMISE', 'ACCEPTEE', 'REFUSEE'))` |
| `notes` | `TEXT` | |
| `date_maj` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` |
| **Unicité** | | `UNIQUE (utilisateur_id, bourse_id)` |

### `document` (stockage hors PostgreSQL, dépôt réservé Premium)
| Colonne | Type | Contraintes |
|---|---|---|
| `id` | `BIGINT` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` |
| `utilisateur_id` | `BIGINT` | `NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE` |
| `suivi_candidature_id` | `BIGINT` | `REFERENCES suivi_candidature(id) ON DELETE SET NULL` |
| `nom_fichier` | `VARCHAR(255)` | `NOT NULL` |
| `type_document` | `VARCHAR(50)` | `NOT NULL` |
| `chemin_stockage` | `VARCHAR(500)` | `NOT NULL UNIQUE` |
| `date_ajout` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` |

### `consentement`
| Colonne | Type | Contraintes |
|---|---|---|
| `id` | `BIGINT` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` |
| `utilisateur_id` | `BIGINT` | `NOT NULL UNIQUE REFERENCES utilisateur(id) ON DELETE CASCADE` |
| `profil_automatique` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` |
| `recommandations_personnalisees` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` |
| `date_maj` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` |

### `recommandation`
| Colonne | Type | Contraintes |
|---|---|---|
| `id` | `BIGINT` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` |
| `utilisateur_id` | `BIGINT` | `NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE` |
| `bourse_id` | `BIGINT` | `REFERENCES bourse(id) ON DELETE CASCADE` |
| `universite_id` | `BIGINT` | `REFERENCES universite(id) ON DELETE CASCADE` |
| `score` | `NUMERIC(5,2)` | `CHECK (score >= 0 AND score <= 100)` |
| `date_generation` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` |
| **Contrainte** | | `CHECK (bourse_id IS NOT NULL OR universite_id IS NOT NULL)` |

### `signalement`
| Colonne | Type | Contraintes |
|---|---|---|
| `id` | `BIGINT` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` |
| `utilisateur_id` | `BIGINT` | `NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE` |
| `bourse_id` | `BIGINT` | `NOT NULL REFERENCES bourse(id) ON DELETE CASCADE` |
| `motif` | `VARCHAR(255)` | `NOT NULL` |
| `details` | `TEXT` | |
| `statut` | `VARCHAR(30)` | `NOT NULL CHECK (statut IN ('OUVERT', 'EN_COURS', 'RESOLU', 'REJETE'))` |
| `date_signalement` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` |

### `journal_action`
| Colonne | Type | Contraintes |
|---|---|---|
| `id` | `BIGINT` | `PRIMARY KEY GENERATED ALWAYS AS IDENTITY` |
| `administrateur_id` | `BIGINT` | `NOT NULL REFERENCES utilisateur(id)` |
| `action` | `VARCHAR(100)` | `NOT NULL` |
| `cible_table` | `VARCHAR(100)` | `NOT NULL` |
| `cible_id` | `BIGINT` | |
| `details` | `TEXT` | |
| `date_action` | `TIMESTAMPTZ` | `NOT NULL DEFAULT NOW()` |

# Guide complet de l'équipe — Projet BOURSIFY

Bienvenue dans le projet **BOURSIFY**, une application de référence de bourses d'études internationales (Java 21, Spring Boot 3.3.5, PostgreSQL, Interface Web & Client Java Swing).

Ce guide explique l'architecture complète du projet (**Backend**, **Frontend Web & Swing**, **Base de données**, **Points d'entrée `main`**), la méthode de travail avec **Git (branches)** et la procédure complète pour **tester**.

---

## 1. Architecture globale du projet

```text
BOURSIFY/
├── README.md
├── GUIDE_EQUIPE_BOURSIFY.md          <-- Ce guide
├── backend/
│   ├── pom.xml                       <-- Dépendances Maven (Spring Web, JPA, PostgreSQL, DevTools)
│   ├── scripts/
│   │   ├── schema.sql                <-- Création des tables, contraintes et index uniques
│   │   └── seed.sql                  <-- 10 pays, 33 écoles, 50 bourses réelles, 2 comptes démo
│   └── src/main/
│       ├── resources/
│       │   ├── application.properties <-- Connexion PostgreSQL (Boursify_db) et port 8080
│       │   └── static/index.html     <-- Interface Web complète (HTML/CSS/JS connectée à l'API)
│       └── java/com/boursify/backend/
│           ├── BackendApplication.java        <-- MAIN du serveur Spring Boot
│           ├── model/                         <-- Entités JPA (tables SQL <-> objets Java)
│           ├── repository/                    <-- Accès aux données Spring Data JPA
│           ├── service/                       <-- Hachage mot de passe & gestion des sessions
│           └── controller/                    <-- API REST (/api/...)
└── frontend-swing/
    └── src/com/boursify/swing/
        └── BoursifySwingApp.java              <-- MAIN du client desktop Java Swing
```

---

## 2. Explication détaillée par partie

### A. Partie Base de Données (`PostgreSQL` — `Boursify_db`)
La base de données s'appelle **`Boursify_db`** (hébergée localement sur `localhost:5432`, utilisateur `postgres`).

- **`schema.sql`** crée les tables de manière idempotente (`CREATE TABLE IF NOT EXISTS`) et gère les index uniques :
  - `role` : rôles `ETUDIANT`, `ADMINISTRATEUR`, `UTILISATEUR`.
  - `pays` : 10 pays cibles (`France`, `Allemagne`, `Royaume-Uni`, `Canada`, `États-Unis`, `Japon`, `Corée du Sud`, `Chine`, `Suisse`, `Australie`).
  - `utilisateur` : comptes avec `email`, `mot_de_passe_hash` (SHA-256), `role_id`, `niveau_etude`, `domaine_etude`.
  - `organisme_source` : organismes officiels vérifiés (Campus France, DAAD, Chevening, MEXT, CSC, etc.).
  - `universite` : 33 universités enrichies avec `ville`, `site_web`, `image_url`, `commentaire`, `classement`, `annee_fondation`, `nombre_etudiants`, `points_forts`.
  - `bourse` : **50 bourses réelles** (5 minimum par pays) liées à leur organisme, pays d'accueil et université.
  - `favori` et `suivi_candidature` : favoris et suivi personnel des candidatures par étudiant (`A_PREPARER`, `EN_COURS`, `SOUMISE`, `ACCEPTEE`, `REFUSEE`).
  - `journal_action` : traçabilité de toutes les actions sensibles des administrateurs (création, changement de statut, suppression).
- **`seed.sql`** insère toutes les données initiales sans créer de doublons (`ON CONFLICT`).

> **Important :** Un fichier SQL autonome **`BOURSIFY_DB_COMPLET.sql`** (regroupant `schema.sql` + `seed.sql`) est fourni à part pour initialiser la base d'un seul coup dans pgAdmin.

---

### B. Partie Backend (`backend/` — Spring Boot + JPA)
Le backend expose une API REST sur `http://localhost:8080/api/...` :

1. **Modèles (`model/`)** :
   - `Bourse`, `Pays`, `Universite`, `OrganismeSource`, `Role`, `Utilisateur`, `Favori`, `FavoriId`, `SuiviCandidature`, `JournalAction`.
2. **Repositories (`repository/`)** :
   - Interfaces `JpaRepository` générant automatiquement les requêtes SQL (ex : `BourseRepository`, `UtilisateurRepository`, `UniversiteRepository`).
3. **Services (`service/`)** :
   - `PasswordUtil.java` : hachage SHA-256 préfixé (`boursify:<motdepasse>`) et vérification sécurisée.
   - `SessionService.java` : génère un token de session lors de la connexion et identifie l'utilisateur ainsi que son rôle (`ETUDIANT` ou `ADMINISTRATEUR`).
4. **Contrôleurs (`controller/`)** :
   - `AuthController` (`/api/auth/login`, `/api/auth/register`, `/api/auth/me`, `/api/auth/logout`) : **reconnaissance automatique du rôle** côté serveur à partir des identifiants saisis (aucun sélecteur de rôle côté client).
   - `BourseController` (`/api/bourses`, `/api/bourses/{id}`) : liste et recherche filtrée (`q`, `paysId`, `niveau`) des bourses ouvertes.
   - `PaysController` (`/api/pays`) : liste les 10 pays.
   - `UniversiteController` (`/api/ecoles`, `/api/ecoles/{id}/image.svg`) : retourne les écoles et génère dynamiquement l'image SVG du campus de chaque université.
   - `EspaceEtudiantController` (`/api/etudiant/favoris`, `/api/etudiant/suivis`) : gestion des favoris et du suivi de candidatures de l'étudiant connecté.
   - `AdminController` (`/api/admin/bourses`, `/api/admin/journal`, etc.) : réservé aux comptes `ADMINISTRATEUR` (retourne `403 Forbidden` sinon).

---

### C. Partie Frontend (`Web` & `Java Swing`)
1. **Interface Web (`backend/src/main/resources/static/index.html`)** :
   - Servie directement par Spring Boot sur `http://localhost:8080/`.
   - 100 % connectée à l'API REST via `fetch(...)`.
   - Onglets : **Accueil** (statistiques + 10 pays), **Bourses** (filtres pays/niveau/recherche), **Écoles & Campus** (images SVG + commentaires détaillés), **Mon espace étudiant** (favoris + suivi), **Administration** (visible uniquement si le serveur détecte un rôle `ADMINISTRATEUR`).
2. **Client Desktop Swing (`frontend-swing/src/com/boursify/swing/BoursifySwingApp.java`)** :
   - Application Java Swing autonome communiquant avec `http://localhost:8080/api/bourses` et `/api/auth/login`.
   - Affiche le tableau des bourses, les détails de l'école et son commentaire, le bouton d'ouverture du lien officiel et la connexion avec détection du rôle.

---

### D. Les points d'entrée `main`
Il y a **deux** méthodes `main` dans le projet :
1. **`com.boursify.backend.BackendApplication.main`** (`backend/src/main/java/com/boursify/backend/BackendApplication.java`) :
   - Démarre le serveur Tomcat (port `8080`), la connexion PostgreSQL et sert l'API + le site Web.
   - Nécessite la variable d'environnement `DB_PASSWORD` (ex : `kobeadmin`).
2. **`com.boursify.swing.BoursifySwingApp.main`** (`frontend-swing/src/com/boursify/swing/BoursifySwingApp.java`) :
   - Ouvre la fenêtre graphique Java Swing.
   - **Doit être lancé après** `BackendApplication` pour pouvoir charger les bourses.

---

## 3. Comment travailler en équipe sur vos branches Git

### Règle d'or
- **Ne travaillez jamais directement sur `main`.**
- Chacun crée sa propre branche à partir de `main` selon sa tâche, puis ouvre une **Pull Request (PR)** sur GitHub.
- **Ne committez jamais** de mot de passe dans `application.properties` ou `.vscode/launch.json`.

### Répartition conseillée des branches
- `feature/bdd-donnees` : schéma SQL, nouvelles bourses, nouvelles écoles (`backend/scripts/`).
- `feature/backend-api` : nouveaux services, contrôleurs ou règles de gestion (`backend/src/main/java/...`).
- `feature/frontend-web` : améliorations HTML/CSS/JS (`backend/src/main/resources/static/index.html`).
- `feature/frontend-swing` : améliorations de l'interface Swing (`frontend-swing/`).

### Commandes Git étape par étape
1. **Récupérer le projet (première fois) :**
   ```powershell
   git clone https://github.com/Chri5-007/BOURSIFY.git
   cd BOURSIFY
   ```
2. **Mettre à jour `main` et créer sa branche :**
   ```powershell
   git checkout main
   git pull origin main
   git checkout -b feature/ma-fonctionnalite
   ```
3. **Travailler, puis enregistrer ses modifications :**
   ```powershell
   git status
   git add .
   git commit -m "Ajout filtre par domaine sur /api/bourses"
   ```
4. **Envoyer sa branche sur GitHub :**
   ```powershell
   git push -u origin feature/ma-fonctionnalite
   ```
5. **Sur GitHub :** cliquer sur **Compare & pull request** vers `main`, faire relire par un coéquipier, puis fusionner (*Merge*).

### Commandes Git essentielles pour gérer les branches en équipe
- **Voir toutes les branches (locales et distantes) :**
  ```powershell
  git branch -a
  ```
- **Créer et basculer sur une nouvelle branche :**
  ```powershell
  git checkout -b feature/nom-tache
  ```
- **Basculer sur une branche existante (locale ou d'un coéquipier) :**
  ```powershell
  git fetch origin
  git checkout feature/nom-branche-collegue
  ```
- **Mettre à jour sa branche avec les dernières modifications de `main` (avant de faire une PR) :**
  ```powershell
  git checkout main
  git pull origin main
  git checkout feature/ma-fonctionnalite
  git merge main
  ```
- **Mettre de côté ses modifications en cours temporairement (pour changer de branche) :**
  ```powershell
  git stash
  git checkout main
  # ... plus tard, revenir et restaurer :
  git checkout feature/ma-fonctionnalite
  git stash pop
  ```
- **Supprimer une branche une fois fusionnée sur GitHub :**
  ```powershell
  git checkout main
  git pull origin main
  git branch -d feature/ma-fonctionnalite
  git push origin --delete feature/ma-fonctionnalite
  ```

---

## 4. Comment installer et tester de A à Z

### Étape 1 — Préparer PostgreSQL (`pgAdmin`)
1. Ouvrir **pgAdmin**, créer une base nommée **`Boursify_db`**.
2. Clic droit sur **`Boursify_db`** → **Query Tool**.
3. Ouvrir et exécuter (`F5`) le fichier **`BOURSIFY_DB_COMPLET.sql`** (ou `schema.sql` puis `seed.sql`).
4. Vérifier avec :
   ```sql
   SELECT
     (SELECT COUNT(*) FROM pays) AS pays,
     (SELECT COUNT(*) FROM universite) AS ecoles,
     (SELECT COUNT(*) FROM bourse) AS bourses,
     (SELECT COUNT(*) FROM utilisateur) AS utilisateurs;
   ```
   Résultat attendu : `10` pays, `33` écoles, `50` bourses, `2` utilisateurs.

### Étape 2 — Lancer le Backend (VS Code ou terminal)
- **Dans VS Code :** sélectionnez la configuration **`BackendApplication`** dans *Run and Debug* (elle injecte `DB_PASSWORD`), puis cliquez sur **Start**.
- **En terminal PowerShell :**
  ```powershell
  $env:DB_PASSWORD="votre_mot_de_passe"
  cd backend
  mvn spring-boot:run
  ```
- Attendre la ligne : `Started BackendApplication in ... seconds`.

### Étape 3 — Tester l'Interface Web (`http://localhost:8080/`)
1. Ouvrir `http://localhost:8080/` dans votre navigateur.
2. Vérifier l'affichage des **50 bourses**, **10 pays** et **33 écoles** (avec images SVG et commentaires).
3. Cliquer sur **Se connecter** et tester la détection automatique des rôles :
   - **Compte Étudiant :** `etudiant@boursify.org` / `Etudiant2026!` → le serveur reconnaît `ETUDIANT` et affiche **Mon espace étudiant** (favoris + suivi de candidatures).
   - **Compte Administrateur :** `admin@boursify.org` / `Admin2026!` → le serveur reconnaît `ADMINISTRATEUR` et affiche **Administration** (ajout/modification/archivage de bourses + journal des actions).

### Étape 4 — Tester le Client Java Swing
Dans un second terminal (avec le backend toujours démarré) :
```powershell
javac -d frontend-swing/out frontend-swing/src/com/boursify/swing/BoursifySwingApp.java
java -cp frontend-swing/out;frontend-swing/resources com.boursify.swing.BoursifySwingApp
```
Tester la recherche par mot-clé, la sélection d'une bourse (affichage école + commentaire) et le bouton **Se connecter**.

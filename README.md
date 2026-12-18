# BOURSIFY

Application de référence de bourses d'études internationales (Java 21, Spring Boot, Swing, PostgreSQL).

## Prérequis

- **Java 21** (JDK 21)
- **Maven** (ou wrapper `./mvnw`)
- **PostgreSQL** (localhost:5432)

## 1. Base de données PostgreSQL

1. Créer une base de données nommée `Boursify_db` (par exemple dans pgAdmin).
2. Exécuter le script de création/mise à jour du schéma :
   `backend/scripts/schema.sql`
3. Exécuter le script de données complètes (10 pays, 33 écoles, 50 bourses réelles, comptes démo) :
   `backend/scripts/seed.sql`

## 2. Comptes de démonstration (détection automatique du rôle)

Le serveur reconnaît automatiquement le rôle (`ETUDIANT` ou `ADMINISTRATEUR`) à partir des identifiants saisis :

- **Étudiant :** `etudiant@boursify.org` / `Etudiant2026!`
- **Administrateur :** `admin@boursify.org` / `Admin2026!`

## 3. Configuration et lancement du Backend

Définir la variable d'environnement `DB_PASSWORD` avec votre mot de passe PostgreSQL :

```powershell
$env:DB_PASSWORD="votre_mot_de_passe"
cd backend
mvn spring-boot:run
```

- L'interface web est servie sur `http://localhost:8080/`.
- API REST : `/api/bourses`, `/api/pays`, `/api/ecoles`, `/api/auth/login`, `/api/etudiant/...`, `/api/admin/...`.

## 4. Lancement de l'interface Swing

```powershell
javac -d frontend-swing/out frontend-swing/src/com/boursify/swing/BoursifySwingApp.java
java -cp frontend-swing/out com.boursify.swing.BoursifySwingApp
```

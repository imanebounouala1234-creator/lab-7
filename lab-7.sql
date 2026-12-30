-- ============================================================================
-- LAB : Transactions, Concurrence (Verrouillage) et Sécurité SQL (PostgreSQL)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. TRANSACTIONS DE BASE (BEGIN, COMMIT, ROLLBACK)
-- ----------------------------------------------------------------------------
-- Exemple : Virement bancaire (Atomicité : tout réussit ou rien ne change)
BEGIN;

UPDATE comptes SET solde = solde - 100 WHERE id_compte = 1;
UPDATE comptes SET solde = solde + 100 WHERE id_compte = 2;

-- Valider définitivement les modifications
COMMIT;
-- En cas d'erreur, utiliser : ROLLBACK;


-- ----------------------------------------------------------------------------
-- 2. VÉRIFICATION PRÉALABLE ET GESTION D'ERREUR
-- ----------------------------------------------------------------------------
BEGIN;

DO $$
DECLARE
    v_count INT;
BEGIN
    SELECT COUNT(*) INTO v_count FROM clients WHERE id = 1;

    IF v_count = 0 THEN
        RAISE EXCEPTION 'Client introuvable : transaction annulée.';
    END IF;

    INSERT INTO commandes (id_client, date_commande) VALUES (1, NOW());
    UPDATE clients SET dernier_achat = NOW() WHERE id = 1;
END $$;

COMMIT;


-- ----------------------------------------------------------------------------
-- 3. NIVEAUX D'ISOLATION DES TRANSACTIONS
-- ----------------------------------------------------------------------------
-- Configurer le niveau d'isolation pour éviter les anomalies de lecture
-- Niveaux : READ UNCOMMITTED | READ COMMITTED | REPEATABLE READ | SERIALIZABLE

BEGIN;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

SELECT solde FROM comptes WHERE id = 1;

COMMIT;


-- ----------------------------------------------------------------------------
-- 4. VERROUILLAGE EXPLICITE (SHARED LOCK & EXCLUSIVE LOCK)
-- ----------------------------------------------------------------------------
BEGIN;

-- Verrou partagé (Shared Lock - S) : permet la lecture, bloque l'écriture
SELECT * FROM comptes WHERE id = 1 FOR SHARE;

-- Verrou exclusif (Exclusive Lock - X) : bloque lecture et écriture pour les autres
SELECT * FROM comptes WHERE id = 1 FOR UPDATE;

-- Modification sécurisée de la ligne verrouillée
UPDATE comptes SET solde = solde - 50 WHERE id = 1;

-- Libération automatique des verrous
COMMIT;


-- ----------------------------------------------------------------------------
-- 5. PRÉVENTION DES DEADLOCKS (ORDRE D'ACCÈS COHÉRENT)
-- ----------------------------------------------------------------------------
-- Bonne pratique : toujours verrouiller/modifier les lignes par ID croissant
BEGIN;

UPDATE comptes SET solde = solde - 10 WHERE id = 1;
UPDATE comptes SET solde = solde + 10 WHERE id = 2;

COMMIT;


-- ----------------------------------------------------------------------------
-- 6. BONNE PRATIQUE : SAVEPOINTS (ÉVITER LES TRANSACTIONS IMBRIQUÉES)
-- ----------------------------------------------------------------------------
BEGIN;

INSERT INTO commandes (id_client, montant) VALUES (1, 500);
SAVEPOINT sp1;

-- Opération risquée (peut être annulée sans perdre toute la transaction)
UPDATE stock SET quantite = quantite - 1 WHERE id_produit = 10;

-- Si une erreur survient sur le stock :
-- ROLLBACK TO sp1;

COMMIT;


-- ----------------------------------------------------------------------------
-- 7. SÉCURITÉ : UTILISATEURS, RÔLES ET PRIVILÈGES (MOINDRE PRIVILÈGE)
-- ----------------------------------------------------------------------------
-- Création des utilisateurs
CREATE USER app_user WITH PASSWORD 'mot_de_passe_fort';
CREATE USER report_user WITH PASSWORD 'mot_de_passe_fort2';

-- Création des rôles
CREATE ROLE role_lecteur;
CREATE ROLE role_ecrivain;

-- Attribution des droits aux rôles / utilisateurs
GRANT USAGE ON SCHEMA public TO app_user;
GRANT CREATE ON SCHEMA app_schema TO app_user;

GRANT SELECT ON clients TO app_user;
GRANT SELECT, INSERT, UPDATE ON commandes TO app_user;

-- Attribution des rôles aux utilisateurs
GRANT role_lecteur TO report_user;
GRANT role_ecrivain TO app_user;

-- Retirer un privilège spécifique
REVOKE INSERT ON commandes FROM app_user;

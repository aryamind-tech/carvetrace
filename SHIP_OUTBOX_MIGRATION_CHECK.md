# SHIP — CARVETRACE.OUTBOX.MIGRATION.CHECK

**Date** : 2026-05-16
**Mode** : read-only verification (Phase 0 only).
**Status** : `MIGRATION_PRESENT`

---

## Verdict final

**`MIGRATION_PRESENT`** — La colonne `integrity_mac BLOB` est ajoutée à la table `carvetrace_outbox` par un changeSet Liquibase explicite déjà présent dans le code.

- **Migration** : `carvetrace-sdk-spring-boot-starter/src/main/resources/db/changelog/carvetrace-outbox.xml:48-52`
- **ChangeSet id** : `carvetrace-outbox-2-integrity-mac`
- **Type SQL** : `BLOB` (dialect-agnostic Liquibase)
- **Comportement legacy implémenté** : `OutboxIntegrityCalculator.isLegacy()` (`:73-76`) — accepte null OR mauvaise taille OR zero-MAC → skip verification. Wiré dans `OutboxScheduler.java:162`.

L'uncertainty U2 du recon GLOBAL_RECON (audit antérieur 2026-05-16) est résolue : la migration n'était pas dans `carvetrace-sdk-adapter-jdbc/` (où l'on l'avait supposée), elle est dans le starter.

---

## Phase 0 findings (résumé)

### Q1 — Framework
**Liquibase** (XSD 4.20). Aucune dépendance `liquibase-core` ni `flyway-core` déclarée dans aucun pom.xml `carvetrace*`. Le changelog est fourni sur le classpath du starter pour que l'app consommatrice l'inclue dans son master Liquibase (pattern documenté en commentaire ligne 8-18 du changelog).

### Q2 — Schema OutboxEntry
10 colonnes : `id` BIGINT PK auto-inc, `producer_id` VARCHAR(255), `payload` BLOB, `event_type` VARCHAR(255), `intended_after` BLOB, `created_at` TIMESTAMP, `published_at` TIMESTAMP, `retry_count` INTEGER, `status` VARCHAR(20), **`integrity_mac` BLOB** (camelCase Java `integrityMac` → snake_case via Hibernate naming strategy par défaut). Index `idx_carvetrace_outbox_status_created` sur `(status, created_at)`.

### Q3 — Migrations existantes
2 changeSets dans `carvetrace-outbox.xml` :
1. `carvetrace-outbox-1` : createTable + createIndex (9 colonnes initiales).
2. `carvetrace-outbox-2-integrity-mac` : addColumn `integrity_mac BLOB`.

Pas d'autre fichier de migration dans `starter/`, `adapter-jdbc/`, `cli/`.

### Q4 — Diagnostic
Branche (a) : **MIGRATION_PRESENT**.

### Q5 — Impact démarrage
- Liquibase câblé : OK.
- ddl-auto=update : OK (Hibernate ajoute la colonne, deconseillé prod).
- ddl-auto=validate + pas de Liquibase : **boot fail** (SchemaManagementException).
- ddl-auto=create-drop : OK en test/dev (cas des tests intégration).

---

## Phase 1 — Décision

Branche (a) : **STOP**. Pas de Phase 2.

Justification : migration physique présente, comportement legacy implémenté, scheduler wired (`OutboxScheduler.java:162`). Aucune action corrective requise.

---

## Phase 2

Non exécutée.

---

## Honnêteté — gaps secondaires découverts (NON corrigés, hors scope)

| # | Gap | Localisation | Impact |
|---|---|---|---|
| G1 | Operator wiring Liquibase non auto-discovered | starter pom.xml | Boot fail si operator utilise ddl-auto=validate sans câbler Liquibase (Scénario C de Q5) |
| G2 | Tests intégration utilisent ddl-auto=create-drop, pas Liquibase | `OutboxIntegrityIntegrationTest.java:56`, `OutboxIntegrationTest.java:55` | Régression dans le changelog non détectée par CI |
| G3 | Test E2E "legacy zero-MAC row → publication skip" absent | `OutboxIntegrityIntegrationTest.java` (1 seul test : `valid_row_gets_published_with_mac_stamped`) | Comportement legacy testé seulement unitairement (UNCERTAIN — `OutboxIntegrityCalculatorTest` non lu) |
| G4 | Pas de `<rollback>` explicite sur le changeSet 2 | `carvetrace-outbox.xml:48-52` | Rollback auto-généré (drop column) détruit les MACs sans préservation |
| G5 | Type `BLOB` au lieu de `BINARY(32)` / `VARBINARY(32)` | `carvetrace-outbox.xml:50` | Pas de contrainte longueur DB-side ; `MAC_LENGTH = 32` enforced code-side seulement |
| G6 | Mineure : `intended_after` nullable en DB mais initialisé `new byte[0]` au Java constructor | `OutboxEntry.java:72` vs `carvetrace-outbox.xml:27` | Inconsistence cosmétique |

---

## Outstanding

Aucun. Le work order est complet sous Phase 0 + Phase 1 décision (a).

Les gaps G1–G6 sont notés pour information mais ne sont pas dans le scope de ce work order (le scope était : vérifier l'existence de la migration `integrity_mac`).

---

## Fichiers modifiés

- `/tmp/OUTBOX_MIGRATION_CHECK.md` (recon détaillé, créé)
- `/home/othman/projects/carvetrace/SHIP_OUTBOX_MIGRATION_CHECK.md` (ce fichier, créé)

Aucun fichier code modifié. Aucun test ajouté. Aucune doc modifiée.

**Fin.**

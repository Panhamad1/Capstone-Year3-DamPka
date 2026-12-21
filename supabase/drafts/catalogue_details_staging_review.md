# Staging care plans and growth stages

The saved schema scripts `01_create_core_tables.sql` and `03_create_specialized_care_tables.sql` define the three catalogue tables below. Their saved verification scripts expect RLS enabled and zero policies at that stage of development. The staging inventory before rollout showed none of the three relations. Production was not queried and actual template review-status values remain `PENDING_REVIEW`.

| Saved schema | Verified from the scripts | Proposed staging behavior |
| --- | --- | --- |
| `plant_care_templates` | `template_item_id` is the primary key. `plant_id` references `plants`. Items have a type, order, description, review status and `is_active` defaulting to false. The status is unrestricted text. | A published `VERIFIED` parent, active template, `VERIFIED` fixture status and nonblank description are all required. Sort by `sequence`, then `template_item_id`. The `VERIFIED` template value is provisional for synthetic data until confirmed from a trusted status export or review decision. |
| `growth_stages` | `stage_id` is the primary key. `stage_name` is required and `sort_order` is unique and positive. | Read ID, label and sort order only, and only for stages linked to an eligible plant through a visible mapping. |
| `plant_growth_stage_care` | Composite primary key `(plant_id, stage_id)` links the two tables. `applies` controls UI visibility. `numerical_interval_status` refers to interval research. The saved DDL has no independent approval field for stage advice. | Read only applicable mappings on published `VERIFIED` plants. Show the stage label. Keep draft intervals, stage advice, fertilizer guidance and internal notes inaccessible. |

The existing `plants` publication gate is `is_published IS TRUE AND research_status = 'VERIFIED'`. The old core DDL predates `research_status`, so the draft reuses the current staging catalogue tables. It preserves the existing records and role and grants reads only on the detail columns. An active template or a visible stage does not authorize scheduling, garden writes or automatic watering or fertilizer recommendations.

## Files and checks

1. `catalogue_details_staging.sql` is the draft schema and RLS migration. It requires the known four synthetic plants and the existing catalogue reader role. The transaction fails on collisions with existing tables.
2. `catalogue_details_staging_fixture.sql` seeds only labelled synthetic records. A has two visible care items and two stages. Inactive, pending and blank items, a non-applicable stage and children of B and C are hidden. D serves as the empty case. The fixture adds no schedules or research claims.
3. `../tests/catalogue_details_rls.test.mjs` runs both scripts only in disposable PostgreSQL via the existing PGlite dependency. Run `node --test supabase/tests/catalogue_details_rls.test.mjs` from the repository root.

The approved rollout verified the staging project reference `ekdijwnjkgvyruvsneqz`, four synthetic plants, eight photo rows, the restricted login and all three targets absent. The schema and fixture were committed together in one transaction. Staging now has seven care items, four stage labels and five plant-stage links across the fixtures. The four existing plants and eight photo rows remain in place.

The restricted reader connected over verified TLS in a read-only transaction with RLS active. It returned A's two synthetic items and stages `YOUNG` and `ACTIVE`, no children for D, and neither the parents nor children for B and C. Effective privilege checks also denied direct client reads, writes by the catalogue reader, and catalogue reader access to draft guidance and private records. Confirm a trusted read-only export of template status values and review rules before extending this beyond synthetic data.

If the approved staging rollout needs to be reversed, stop the local details reader first and verify these tables still contain only this fixture. Drop the three new tables in one staging transaction in dependency order (`plant_growth_stage_care`, `growth_stages`, `plant_care_templates`) without `CASCADE`. If another object depends on them, the transaction should fail. Existing catalogue tables, rows and reader grants are outside this rollback.

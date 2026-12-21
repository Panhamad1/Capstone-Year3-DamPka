-- Synthetic positive and negative cases. No horticultural advice or sourced claims.
BEGIN;

INSERT INTO public.growth_stages (stage_id, stage_name, sort_order) VALUES
    ('YOUNG', 'Young', 1),
    ('ACTIVE', 'Active growth', 2),
    ('FLOWER_HARVEST', 'Flower / harvest', 3),
    ('SLOW_REST', 'Slow / resting', 4);

INSERT INTO public.plant_care_templates
    (plant_id, item_type, sequence, description, review_status, is_active) VALUES
    ('A', 'Start step', 1, 'Synthetic test item A1', 'VERIFIED', true),
    ('A', 'Milestone', 2, 'Synthetic test item A2', 'VERIFIED', true),
    ('A', 'Care task', 3, 'Synthetic pending item', 'PENDING_REVIEW', true),
    ('A', 'Care task', 4, 'Synthetic inactive item', 'VERIFIED', false),
    ('A', 'Care task', 5, '   ', 'VERIFIED', true),
    ('B', 'Care task', 1, 'Synthetic item for unpublished plant', 'VERIFIED', true),
    ('C', 'Care task', 1, 'Synthetic item for pending plant', 'VERIFIED', true);

INSERT INTO public.plant_growth_stage_care
    (plant_id, stage_id, applies, water_or_inspection_stage_guidance) VALUES
    ('A', 'ACTIVE', true, 'Synthetic internal test text'),
    ('A', 'YOUNG', true, NULL),
    ('A', 'FLOWER_HARVEST', false, NULL),
    ('B', 'FLOWER_HARVEST', true, NULL),
    ('C', 'SLOW_REST', true, NULL);

-- Plant D intentionally has no detail records.
COMMIT;

-- Run in the same transaction that links the validated PLANT-026 main photo.
DO $blue_daze$
DECLARE
  plant_profile jsonb;
  extension_url constant text := 'https://plants.ces.ncsu.edu/plants/evolvulus-glomeratus/common-name/blue-daze/';
  rhs_url constant text := 'https://www.rhs.org.uk/plants/32776/evolvulus-glomeratus-subsp-grandiflorus-blue-daze/details';
  ntbg_url constant text := 'https://ntbg.org/database/plants/detail/evolvulus-glomeratus';
  feeding_url constant text := 'https://www.rhs.org.uk/garden-jobs/nutrition-feeding-plants';
BEGIN
  UPDATE public.plants SET
    scientific_name = 'Evolvulus glomeratus',
    accepted_name_or_alias = 'Evolvulus glomeratus subsp. grandiflorus ''Blue Daze''',
    updated_at = clock_timestamp()
  WHERE plant_id = 'PLANT-026' AND common_name = 'Blue Daze'
    AND scientific_name IN ('Evolvulus nuttallianus', 'Evolvulus glomeratus')
    AND is_published AND research_status = 'VERIFIED';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'PLANT-026 is missing or its identity has changed';
  END IF;

  SELECT profile_content INTO STRICT plant_profile
  FROM public.plant_catalogue_profiles
  WHERE plant_id = 'PLANT-026' AND source_review_status = 'VERIFIED'
  FOR UPDATE;

  plant_profile := plant_profile || jsonb_build_object(
    'fields', (plant_profile -> 'fields') || jsonb_build_object(
      'description', 'A low, spreading ornamental with fuzzy green leaves and small blue flowers. The trailing stems suit a sunny container or hanging basket.',
      'light', 'Full sun is best for flowering.',
      'soil_and_pot', 'Use a container with drainage holes and a well-draining potting mix.',
      'when_to_water', 'Check the potting mix and water moderately. Let excess water drain freely.',
      'human_safety', 'Ornamental plant. Edibility and human toxicity have not been verified for this cultivar.',
      'human_safety_explanation', 'Edibility and human toxicity have not been verified for this cultivar.',
      'review_notes', 'The catalogue uses Evolvulus glomeratus for Blue Daze. RHS lists the cultivar under E. glomeratus subsp. grandiflorus. Pet safety and home feeding intervals remain unverified.',
      'approval_label', 'APPROVED — conditional safety and scheduling limitations',
      'soil_interval_caveat', 'Check the actual potting mix. Reminder intervals are app defaults rather than species-specific watering schedules.',
      'fertilizer_beginner', 'Feeding is optional. If you feed a container plant, follow the product label.',
      'fertilizer_frequency_reference', 'No home feeding interval has been verified for this cultivar.',
      'fertilizer_evidence', 'RHS general plant feeding guidance.',
      'fertilizer_scope', 'Optional container feeding. Reminders are opt-in.',
      'safety_avoid', 'Grow as an ornamental and keep flowers and foliage out of food.'
    ),
    'sources', jsonb_build_array(
      jsonb_build_object('url', extension_url, 'supports', 'Plant identity and cultivation',
        'notes', 'Species, cultivar listing, full sun, watering and normal flower closure.'),
      jsonb_build_object('url', rhs_url, 'supports', 'Cultivar name',
        'notes', 'The RHS lists the cultivar as Evolvulus glomeratus subsp. grandiflorus Blue Daze.'),
      jsonb_build_object('url', ntbg_url, 'supports', 'Growth habit and flowers',
        'notes', 'Low, spreading growth, trailing stems and blue flowers.'),
      jsonb_build_object('url', feeding_url, 'supports', 'General plant feeding',
        'notes', 'General guidance for containers. No cultivar-specific timing.')
    ),
    'problems', jsonb_build_array(
      jsonb_build_object('problem', 'Flowers close later in the day',
        'likely_cause', 'The flowers naturally close later in the day, at night or in cloudy weather.',
        'fix', 'Check them again in bright daylight.', 'source_url', extension_url,
        'notes', 'Normal flowering behaviour.'),
      jsonb_build_object('problem', 'Few flowers in a shaded spot',
        'likely_cause', 'Blue Daze grows best in full sun.',
        'fix', 'Move the container gradually to a brighter location.', 'source_url', extension_url,
        'notes', 'Use the plant and site conditions to guide the move.')
    ),
    'stages', (
      SELECT jsonb_agg(stage || jsonb_build_object(
        'source_url', extension_url,
        'caveat', 'The stage is based on visible growth. Check the potting mix before watering.',
        'moisture_trigger', 'Check the mix before watering moderately and let excess water drain.',
        'guidance', CASE stage ->> 'stage_id'
          WHEN 'YOUNG' THEN 'Watch for new shoots on a cutting. Keep the rooting medium from drying out or becoming soggy.'
          WHEN 'ACTIVE' THEN 'Provide full sun for established plants and check the potting mix and drainage.'
          WHEN 'FLOWER_HARVEST' THEN 'Blue flowers may close later in the day or in cloudy weather. Continue checking pot moisture.'
          ELSE stage ->> 'guidance'
        END,
        'fertilizer_guidance', CASE WHEN stage ->> 'stage_id' = 'FLOWER_HARVEST'
          THEN 'Feeding is optional. Use the product label if you feed container plants.'
          ELSE stage ->> 'fertilizer_guidance'
        END
      ) ORDER BY position)
      FROM jsonb_array_elements(plant_profile -> 'stages') WITH ORDINALITY AS entries(stage, position)
    )
  );

  UPDATE public.plant_catalogue_profiles SET profile_content = plant_profile
  WHERE plant_id = 'PLANT-026';

  UPDATE public.plant_care_templates AS t SET
    description = changes.description, source_url = changes.source_url,
    schedule_policy = coalesce(changes.schedule_policy, t.schedule_policy),
    research_notes = 'Reviewed for Evolvulus glomeratus Blue Daze. No fixed days were added.'
  FROM (VALUES
    ('Start step', 1, 'Choose a container with drainage holes and a well-draining potting mix.', extension_url, NULL),
    ('Start step', 2, 'Prepare a healthy stem cutting or an established nursery plant.', extension_url, NULL),
    ('Start step', 3, 'Place the container where it receives full sun.', extension_url, NULL),
    ('Start step', 4, 'Allow the stems room to trail and check that water drains freely.', ntbg_url, NULL),
    ('Milestone', 1, 'New growth appears on the cutting.', extension_url, NULL),
    ('Milestone', 2, 'The plant establishes and begins spreading.', ntbg_url, NULL),
    ('Milestone', 3, 'The first blue flowers open.', extension_url, NULL),
    ('Care task', 1, 'Check the potting mix before watering and let the excess drain.', extension_url, NULL),
    ('Care task', 3, 'Feed only if needed and follow the product label.', feeding_url, 'Condition-based / user-defined')
  ) AS changes(item_type, sequence, description, source_url, schedule_policy)
  WHERE t.plant_id = 'PLANT-026' AND t.item_type = changes.item_type AND t.sequence = changes.sequence;
END
$blue_daze$;

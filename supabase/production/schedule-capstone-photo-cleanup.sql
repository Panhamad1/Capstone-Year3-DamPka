-- Run after the production Capstone Edge Function has been deployed and tested.
-- Store the Edge Function's DAMPKA_PHOTO_CLEANUP_TOKEN in Vault as dampka_photo_cleanup_token first.
BEGIN;

DO $$
BEGIN
  IF (SELECT count(*) FROM vault.decrypted_secrets
      WHERE name = 'dampka_photo_cleanup_token' AND decrypted_secret ~ '^[A-Za-z0-9_-]{43}$') <> 1 THEN
    RAISE EXCEPTION 'Expected exactly one configured Capstone photo cleanup credential';
  END IF;
END $$;

SELECT cron.schedule('dampka-capstone-photo-cleanup', '*/10 * * * *', $job$
  SELECT net.http_post(
    url := 'https://kugffyrzcegwykinenjs.supabase.co/functions/v1/capstone/photo-cleanup',
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-dampka-cleanup-token', token.decrypted_secret),
    body := '{}'::jsonb,
    timeout_milliseconds := 10000
  )
  FROM vault.decrypted_secrets token
  WHERE token.name = 'dampka_photo_cleanup_token'
    AND token.decrypted_secret ~ '^[A-Za-z0-9_-]{43}$';
$job$);

COMMIT;

-- Idempotent upgrade for KT2 volumes. The API also applies this upgrade at startup.
BEGIN;
SELECT pg_advisory_xact_lock(260003);
ALTER TABLE reviews ADD COLUMN IF NOT EXISTS version integer NOT NULL DEFAULT 1 CHECK (version > 0);
CREATE TABLE IF NOT EXISTS user_favorites (
    user_id text NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    device_id text NOT NULL,
    PRIMARY KEY (user_id, device_id)
);
CREATE TABLE IF NOT EXISTS sync_operations (
    user_id text NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    operation_id text NOT NULL,
    body_hash text NOT NULL,
    response_status integer NOT NULL,
    response_body jsonb NOT NULL,
    completed_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, operation_id)
);
COMMIT;

BEGIN;

ALTER TABLE app.users
    ADD COLUMN account_status TEXT NOT NULL DEFAULT 'active'
        CHECK (account_status IN ('active', 'suspended', 'deletion_pending')),
    ADD COLUMN token_valid_after TIMESTAMPTZ,
    ADD COLUMN last_authenticated_at TIMESTAMPTZ,
    ADD COLUMN account_status_changed_at TIMESTAMPTZ NOT NULL DEFAULT now();

CREATE INDEX users_account_status_idx
    ON app.users(account_status, id);

COMMENT ON COLUMN app.users.account_status IS
    'Server-controlled account lifecycle state. OIDC login never automatically reactivates a suspended or deletion-pending account.';
COMMENT ON COLUMN app.users.token_valid_after IS
    'Tokens with an issued-at time earlier than this timestamp are rejected. Set to now() to invalidate existing access tokens.';
COMMENT ON COLUMN app.users.last_authenticated_at IS
    'Last successful API authentication time. Updated at most once per five-minute window.';
COMMENT ON COLUMN app.users.account_status_changed_at IS
    'Timestamp of the latest account lifecycle state change.';

COMMIT;

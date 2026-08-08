-- 0001_create_users
-- Creates the users table (auth + profile + presence).

-- up
CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE users (
    id            UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    username      VARCHAR(32) NOT NULL,
    email         VARCHAR(255) NOT NULL,
    password_hash TEXT        NOT NULL,
    display_name  VARCHAR(80),
    avatar_url    TEXT,
    status        VARCHAR(16) NOT NULL DEFAULT 'offline',
    last_seen_at  TIMESTAMPTZ,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT users_username_unique UNIQUE (username),
    CONSTRAINT users_email_unique    UNIQUE (email),
    CONSTRAINT users_status_check    CHECK (status IN ('online', 'away', 'busy', 'offline'))
);

-- down
DROP TABLE IF EXISTS users;

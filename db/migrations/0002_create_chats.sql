-- 0002_create_chats
-- Creates the chats table (direct and group conversations).

-- up
CREATE TABLE chats (
    id          UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    type        VARCHAR(16)  NOT NULL DEFAULT 'direct',
    name        VARCHAR(120),
    avatar_url  TEXT,
    created_by  UUID         REFERENCES users(id) ON DELETE SET NULL,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT chats_type_check CHECK (type IN ('direct', 'group'))
);

CREATE INDEX chats_created_by_idx ON chats(created_by);
CREATE INDEX chats_type_idx       ON chats(type);

-- down
DROP TABLE IF EXISTS chats;

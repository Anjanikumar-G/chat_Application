-- 0003_create_chat_participants
-- Creates the chat_participants join table (who is in which chat, their
-- role, and their per-chat read cursor).

-- up
CREATE TABLE chat_participants (
    chat_id      UUID        NOT NULL REFERENCES chats(id) ON DELETE CASCADE,
    user_id      UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role         VARCHAR(16) NOT NULL DEFAULT 'member',
    last_read_at TIMESTAMPTZ,
    joined_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (chat_id, user_id),
    CONSTRAINT chat_participants_role_check CHECK (role IN ('owner', 'admin', 'member'))
);

CREATE INDEX chat_participants_user_id_idx ON chat_participants(user_id);

-- down
DROP TABLE IF EXISTS chat_participants;

-- 0004_create_messages
-- Creates the messages table (content, type, reply threading, edit + soft delete).

-- up
CREATE TABLE messages (
    id            UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    chat_id       UUID        NOT NULL REFERENCES chats(id) ON DELETE CASCADE,
    sender_id     UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    body          TEXT,
    message_type  VARCHAR(16) NOT NULL DEFAULT 'text',
    replied_to_id UUID        REFERENCES messages(id) ON DELETE SET NULL,
    edited_at     TIMESTAMPTZ,
    deleted_at    TIMESTAMPTZ,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT messages_type_check CHECK (message_type IN ('text', 'image', 'file', 'system'))
);

CREATE INDEX messages_chat_id_created_at_idx ON messages(chat_id, created_at);
CREATE INDEX messages_sender_id_idx          ON messages(sender_id);
CREATE INDEX messages_replied_to_id_idx      ON messages(replied_to_id);

-- down
DROP TABLE IF EXISTS messages;

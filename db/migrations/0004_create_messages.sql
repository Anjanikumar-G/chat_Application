-- 0004_create_messages
-- MySQL: messages table (content, type, reply threading, edit + soft delete).

-- up
CREATE TABLE messages (
  id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  chat_id       BIGINT UNSIGNED NOT NULL,
  sender_id     BIGINT UNSIGNED NOT NULL,
  body          TEXT        NULL,
  message_type  VARCHAR(16) NOT NULL DEFAULT 'text',
  replied_to_id BIGINT UNSIGNED NULL,
  edited_at     DATETIME    NULL,
  deleted_at    DATETIME    NULL,
  created_at    TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_messages_chat_created (chat_id, created_at),
  KEY idx_messages_sender (sender_id),
  KEY idx_messages_replied_to (replied_to_id),
  CONSTRAINT chk_messages_type CHECK (message_type IN ('text', 'image', 'file', 'system')),
  CONSTRAINT fk_messages_chat FOREIGN KEY (chat_id) REFERENCES chats (id) ON DELETE CASCADE,
  CONSTRAINT fk_messages_sender FOREIGN KEY (sender_id) REFERENCES users (id) ON DELETE CASCADE,
  CONSTRAINT fk_messages_replied_to FOREIGN KEY (replied_to_id) REFERENCES messages (id) ON DELETE SET NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

-- down
DROP TABLE IF EXISTS messages;

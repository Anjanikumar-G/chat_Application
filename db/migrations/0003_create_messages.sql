-- 0003_create_messages
-- MySQL: messages table (id UUID, chat_id, sender_id, content, sent_at).

-- up
CREATE TABLE messages (
  id        CHAR(36)  NOT NULL,
  chat_id   CHAR(36)  NOT NULL,
  sender_id CHAR(36)  NOT NULL,
  content   TEXT      NOT NULL,
  sent_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_messages_chat_sent (chat_id, sent_at),
  KEY idx_messages_sender (sender_id),
  CONSTRAINT fk_messages_chat FOREIGN KEY (chat_id) REFERENCES chats (id) ON DELETE CASCADE,
  CONSTRAINT fk_messages_sender FOREIGN KEY (sender_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

CREATE TRIGGER trg_messages_bi BEFORE INSERT ON messages
FOR EACH ROW SET NEW.id = IFNULL(NEW.id, UUID());

-- down
DROP TRIGGER IF EXISTS trg_messages_bi;
DROP TABLE IF EXISTS messages;

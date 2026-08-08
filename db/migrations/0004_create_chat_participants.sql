-- 0004_create_chat_participants
-- MySQL: chat_participants (id UUID, chat_id, user_id, joined_at, last_read_message_id).

-- up
CREATE TABLE chat_participants (
  id                   CHAR(36)      NOT NULL,
  chat_id              CHAR(36)      NOT NULL,
  user_id              CHAR(36)      NOT NULL,
  joined_at            TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  last_read_message_id CHAR(36)      NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_cp_chat_user (chat_id, user_id),
  KEY idx_cp_user_id (user_id),
  KEY idx_cp_last_read (last_read_message_id),
  CONSTRAINT fk_cp_chat FOREIGN KEY (chat_id) REFERENCES chats (id) ON DELETE CASCADE,
  CONSTRAINT fk_cp_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
  CONSTRAINT fk_cp_last_read FOREIGN KEY (last_read_message_id) REFERENCES messages (id) ON DELETE SET NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

CREATE TRIGGER trg_cp_bi BEFORE INSERT ON chat_participants
FOR EACH ROW SET NEW.id = IFNULL(NEW.id, UUID());

-- down
DROP TRIGGER IF EXISTS trg_cp_bi;
DROP TABLE IF EXISTS chat_participants;

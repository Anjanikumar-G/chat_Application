-- 0003_create_chat_participants
-- MySQL: chat_participants join table (membership, role, per-chat read cursor).

-- up
CREATE TABLE chat_participants (
  chat_id      BIGINT UNSIGNED NOT NULL,
  user_id      BIGINT UNSIGNED NOT NULL,
  role         VARCHAR(16) NOT NULL DEFAULT 'member',
  last_read_at DATETIME    NULL,
  joined_at    TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (chat_id, user_id),
  KEY idx_cp_user_id (user_id),
  CONSTRAINT chk_cp_role CHECK (role IN ('owner', 'admin', 'member')),
  CONSTRAINT fk_cp_chat FOREIGN KEY (chat_id) REFERENCES chats (id) ON DELETE CASCADE,
  CONSTRAINT fk_cp_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

-- down
DROP TABLE IF EXISTS chat_participants;

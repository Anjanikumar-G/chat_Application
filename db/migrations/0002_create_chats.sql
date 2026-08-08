-- 0002_create_chats
-- MySQL: chats table (direct and group conversations).

-- up
CREATE TABLE chats (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  type       VARCHAR(16) NOT NULL DEFAULT 'direct',
  name       VARCHAR(120) NULL,
  avatar_url TEXT        NULL,
  created_by BIGINT UNSIGNED NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_chats_created_by (created_by),
  KEY idx_chats_type (type),
  CONSTRAINT chk_chats_type CHECK (type IN ('direct', 'group')),
  CONSTRAINT fk_chats_created_by FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE SET NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

-- down
DROP TABLE IF EXISTS chats;

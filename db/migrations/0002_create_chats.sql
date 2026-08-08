-- 0002_create_chats
-- MySQL: chats table (id UUID, type, name).

-- up
CREATE TABLE chats (
  id         CHAR(36)    NOT NULL,
  type       VARCHAR(16) NOT NULL DEFAULT 'direct',
  name       VARCHAR(120) NULL,
  created_at TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_chats_type (type),
  CONSTRAINT chk_chats_type CHECK (type IN ('direct', 'group'))
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

CREATE TRIGGER trg_chats_bi BEFORE INSERT ON chats
FOR EACH ROW SET NEW.id = IFNULL(NEW.id, UUID());

-- down
DROP TRIGGER IF EXISTS trg_chats_bi;
DROP TABLE IF EXISTS chats;

-- 0001_create_users
-- MySQL: users table (id UUID, name, email, password, role).

-- up
CREATE TABLE users (
  id         CHAR(36)     NOT NULL,
  name       VARCHAR(100) NOT NULL,
  email      VARCHAR(255) NOT NULL,
  `password` VARCHAR(255) NOT NULL,
  role       VARCHAR(32)  NOT NULL DEFAULT 'member',
  created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_users_email (email)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

CREATE TRIGGER trg_users_bi BEFORE INSERT ON users
FOR EACH ROW SET NEW.id = IFNULL(NEW.id, UUID());

-- down
DROP TRIGGER IF EXISTS trg_users_bi;
DROP TABLE IF EXISTS users;

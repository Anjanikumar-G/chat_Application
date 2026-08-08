-- MySQL schema smoke test.
-- Positive integrity checks, all inside one transaction that is ROLLED BACK so
-- the database stays pristine. (The negative CHECK test lives in smoke-test.sh.)

START TRANSACTION;

INSERT INTO users (username, email, password_hash, display_name) VALUES
  ('alice', 'alice@example.com', 'hash_alice', 'Alice'),
  ('bob',   'bob@example.com',   'hash_bob',   'Bob'),
  ('carol', 'carol@example.com', 'hash_carol', 'Carol');

INSERT INTO chats (type, name, created_by)
  VALUES ('group', 'Team Chat', (SELECT id FROM users WHERE username = 'alice'));

INSERT INTO chat_participants (chat_id, user_id, role)
  SELECT c.id, u.id, IF(u.username = 'alice', 'owner', 'member')
  FROM chats c JOIN users u WHERE c.name = 'Team Chat';

INSERT INTO messages (chat_id, sender_id, body)
  SELECT c.id, u.id, 'hello everyone'
  FROM chats c JOIN users u ON u.username = 'bob'
  WHERE c.name = 'Team Chat';

INSERT INTO messages (chat_id, sender_id, body, replied_to_id)
  SELECT c.id, u.id, 'hi bob!', m.id
  FROM chats c
  JOIN users u ON u.username = 'alice'
  JOIN messages m ON m.body = 'hello everyone'
  WHERE c.name = 'Team Chat';

-- Verify row counts
SELECT (SELECT COUNT(*) FROM users)            AS users,
       (SELECT COUNT(*) FROM chats)            AS chats,
       (SELECT COUNT(*) FROM chat_participants) AS participants,
       (SELECT COUNT(*) FROM messages)         AS messages;

-- Verify reply threading works
SELECT r.body AS reply, o.body AS replied_to
FROM messages r JOIN messages o ON o.id = r.replied_to_id;

-- Verify FK cascade: deleting alice cascades her participation + her messages
DELETE FROM users WHERE username = 'alice';
SELECT COUNT(*) AS participants_after_delete FROM chat_participants;

ROLLBACK;
SELECT 'positive checks passed (rolled back)' AS result;

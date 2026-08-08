-- Smoke test: validates the full schema end-to-end inside a transaction,
-- then rolls back so the database stays pristine.
BEGIN;

INSERT INTO users (username, email, password_hash, display_name) VALUES
  ('alice', 'alice@example.com', 'hash_alice', 'Alice'),
  ('bob',   'bob@example.com',   'hash_bob',   'Bob'),
  ('carol', 'carol@example.com', 'hash_carol', 'Carol');

INSERT INTO chats (type, name, created_by)
  VALUES ('group', 'Team Chat', (SELECT id FROM users WHERE username = 'alice'));

INSERT INTO chat_participants (chat_id, user_id, role)
  SELECT c.id, u.id, CASE WHEN u.username = 'alice' THEN 'owner' ELSE 'member' END
  FROM chats c CROSS JOIN users u WHERE c.name = 'Team Chat';

INSERT INTO messages (chat_id, sender_id, body)
  SELECT c.id, u.id, 'hello everyone'
  FROM chats c, users u WHERE c.name = 'Team Chat' AND u.username = 'bob';

INSERT INTO messages (chat_id, sender_id, body, replied_to_id)
  SELECT c.id, u.id, 'hi bob!', m.id
  FROM chats c, users u, messages m
  WHERE c.name = 'Team Chat' AND u.username = 'alice' AND m.body = 'hello everyone';

-- Verify row counts
SELECT (SELECT count(*) FROM users)            AS users,
       (SELECT count(*) FROM chats)            AS chats,
       (SELECT count(*) FROM chat_participants) AS participants,
       (SELECT count(*) FROM messages)         AS messages;

-- Verify reply threading works
SELECT reply.body AS reply, orig.body AS replied_to
FROM messages reply JOIN messages orig ON orig.id = reply.replied_to_id;

-- Verify FK cascade: deleting alice cascades her participation + her messages (sender FK)
DELETE FROM users WHERE username = 'alice';
SELECT count(*) AS remaining_participants_after_delete FROM chat_participants;

-- Verify CHECK constraint rejects an invalid chat type (should fail)
DO $$ BEGIN
  BEGIN
    INSERT INTO chats (type) VALUES ('garbage');
    RAISE EXCEPTION 'CHECK constraint did NOT fire';
  EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'ok: CHECK constraint rejected invalid chat type';
  END;
END $$;

ROLLBACK;
SELECT 'rolled back - schema and data untouched' AS result;

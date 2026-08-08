-- Seed sample data for chat_db (idempotent — run repeatedly, no duplicates).
-- Run with: npm run db:seed
-- Fixed, readable UUIDs are used so the same rows are recognisable in MySQL
-- Workbench. The BEFORE INSERT triggers leave explicit ids untouched.

-- ---------------------------------------------------------------------------
-- Users (email is UNIQUE)
-- ---------------------------------------------------------------------------
INSERT INTO users (id, name, email, `password`, role) VALUES
  ('11111111-1111-1111-1111-111111111111', 'Alice Cooper', 'alice@example.com', '$2y$10$samplehashalice000000000000000000000000000', 'member'),
  ('22222222-2222-2222-2222-222222222222', 'Bob Dylan',    'bob@example.com',   '$2y$10$samplehashbob000000000000000000000000000000',   'admin'),
  ('33333333-3333-3333-3333-333333333333', 'Carol King',   'carol@example.com', '$2y$10$samplehashcarol00000000000000000000000000000',  'member')
ON DUPLICATE KEY UPDATE id = id;

-- ---------------------------------------------------------------------------
-- Chats
-- ---------------------------------------------------------------------------
INSERT INTO chats (id, type, name) VALUES
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'group',  'Team Chat'),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'direct', NULL)
ON DUPLICATE KEY UPDATE id = id;

-- ---------------------------------------------------------------------------
-- Messages
-- ---------------------------------------------------------------------------
INSERT INTO messages (id, chat_id, sender_id, content, sent_at) VALUES
  ('eee00000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '33333333-3333-3333-3333-333333333333', 'Welcome to the team chat! 🎉', NOW()),
  ('eee00000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '22222222-2222-2222-2222-222222222222', 'Thanks Carol! Let us keep the tasks on the board.', NOW()),
  ('eee00000-0000-0000-0000-000000000003', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'Lets review the DB schema at 2pm.', NOW()),
  ('eee00000-0000-0000-0000-000000000004', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '11111111-1111-1111-1111-111111111111', 'Hey Bob, did you see the new messages table?', NOW()),
  ('eee00000-0000-0000-0000-000000000005', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '22222222-2222-2222-2222-222222222222', 'Yes — the auto-UUID triggers are neat.', NOW())
ON DUPLICATE KEY UPDATE id = id;

-- ---------------------------------------------------------------------------
-- Chat participants (unique on chat_id + user_id)
-- ---------------------------------------------------------------------------
INSERT INTO chat_participants (id, chat_id, user_id, joined_at, last_read_message_id) VALUES
  ('f0000000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', NOW(), 'eee00000-0000-0000-0000-000000000003'),
  ('f0000000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '22222222-2222-2222-2222-222222222222', NOW(), NULL),
  ('f0000000-0000-0000-0000-000000000003', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '33333333-3333-3333-3333-333333333333', NOW(), NULL),
  ('f0000000-0000-0000-0000-000000000004', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '11111111-1111-1111-1111-111111111111', NOW(), NULL),
  ('f0000000-0000-0000-0000-000000000005', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '22222222-2222-2222-2222-222222222222', NOW(), NULL)
ON DUPLICATE KEY UPDATE id = id;

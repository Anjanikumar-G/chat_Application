# Chat DB — PostgreSQL Schema & Migrations (FROZEN)

Complete PostgreSQL schema and migration system for a chat application.
**Owns exactly four application tables**: `users`, `chats`, `chat_participants`, `messages`.
The schema is **frozen** — see [Frozen schema](#frozen-schema).

## Stack

- PostgreSQL 16 (isolated local cluster on port **5433**, via Homebrew `postgresql@16`)
- `pg` (node-postgres) + a dependency-free migration runner in `db/migrate.js`

## Layout

```
db/migrations/             Sequential SQL migrations (write-only; never modify applied ones)
  0001_create_users.sql
  0002_create_chats.sql
  0003_create_chat_participants.sql
  0004_create_messages.sql
db/migrate.js              Migration runner (up / down / status / fresh)
db/schema.sql              FROZEN canonical schema snapshot (generated, do not edit)
scripts/freeze-schema.sh   Regenerates & verifies the frozen snapshot
scripts/smoke-test.sql     End-to-end integrity check (runs in a rolled-back txn)
package.json               npm scripts: db:up, db:down, db:status, db:fresh, db:freeze
.env / .env.example        DATABASE_URL
```

## Schema

All IDs are `UUID` (`gen_random_uuid()`); all timestamps are `TIMESTAMPTZ` defaulting to `now()`.

| Table | Purpose | Key columns & constraints |
| --- | --- | --- |
| `users` | Auth + profile + presence | `username`/`email` UNIQUE · `password_hash` · `status` CHECK(online,away,busy,offline) · `last_seen_at` · `created_at`/`updated_at` |
| `chats` | Conversations | `type` CHECK(direct,group) · `name` (group only) · `avatar_url` · `created_by` FK→users ON DELETE **SET NULL** · `created_at`/`updated_at` |
| `chat_participants` | Chat membership (join table) | PK `(chat_id, user_id)` · both FKs ON DELETE **CASCADE** · `role` CHECK(owner,admin,member) · `last_read_at` read cursor · `joined_at` |
| `messages` | Message content + threads | `chat_id` FK→chats ON DELETE **CASCADE** · `sender_id` FK→users ON DELETE **CASCADE** · `body` · `message_type` CHECK(text,image,file,system) · `replied_to_id` self-FK ON DELETE **SET NULL** · `edited_at` · `deleted_at` (soft delete) · `created_at` |

Relationship diagram:

```
users ─┬──< chat_participants >─── chats
       │            │                  ▲
       │            └──────< messages >┘  (messages.chat_id → chats.id)
       └───────────────────< messages    (messages.sender_id → users.id)
                                  └─ self-reference: messages.replied_to_id → messages.id
```

## Setup & Run

```bash
npm install

# 1. Start the isolated cluster + create the database (one-time)
/opt/homebrew/opt/postgresql@16/bin/pg_ctl \
  -D /opt/homebrew/var/postgresql@16 -l /tmp/pg5433.log -o "-p 5433" start
/opt/homebrew/opt/postgresql@16/bin/createdb -p 5433 -U "$(whoami)" chat_db

# 2. Point .env at your database (see .env.example)

# 3. Apply migrations
npm run db:up          # idempotent — safe to run repeatedly
npm run db:status      # applied vs pending
npm run db:down        # roll back the last migration (npm run db:down 2 → last two)
npm run db:fresh       # DROP SCHEMA public CASCADE + re-apply all (dev only)

# 4. Freeze / verify
npm run db:freeze      # regenerate db/schema.sql from the live DB
npm run db:smoke       # run scripts/smoke-test.sql (rolled-back integrity check)
```

## Frozen schema

`db/schema.sql` is the **canonical, read-only snapshot** of the schema, generated with:

```bash
npm run db:freeze
```

- It is regenerated from the live database via `pg_dump --schema-only`.
- It is **deterministic**: pg_dump's random `\restrict`/`\unrestrict` meta-tokens are
  stripped so consecutive runs produce byte-identical output (verified by `diff`).
- **Freeze rule**: never edit an applied migration (`0001`–`0004`) or the snapshot by hand.
  Evolving the schema means adding a new sequential migration (`0005_*.sql`) and running
  `npm run db:up && npm run db:freeze`.
- Reproducibility is proven by `npm run db:fresh` → all 4 migrations re-apply from an
  empty schema and the regenerated snapshot is byte-identical.

## Notes

- `schema_migrations` table tracks applied migrations (managed by the runner).
- `pgcrypto` extension is created defensively (`IF NOT EXISTS`); `gen_random_uuid()` is
  core in PostgreSQL 13+ regardless.
- The local runner talks to an isolated cluster on **5433** to avoid the shared
  port-5432 system Postgres.
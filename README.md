# Chat DB — MySQL Schema & Migrations (FROZEN)

Complete **MySQL** schema and migration system for a chat application.
**Owns exactly four application tables**: `users`, `chats`, `chat_participants`, `messages`.
The schema is **frozen** — see [Frozen schema](#frozen-schema). The data lives in a local
**MySQL** server and opens directly in **MySQL Workbench**.

## Stack

- **MySQL** 9.x (local Homebrew server on port **3306**)
- **`mysql2`** (Node driver) + a small migration runner in `db/migrate.js`

## Layout

```
db/migrations/             Sequential SQL migrations (write-only; never modify applied ones)
  0001_create_users.sql
  0002_create_chats.sql
  0003_create_chat_participants.sql
  0004_create_messages.sql
db/migrate.js              MySQL migration runner (up / down / status / fresh)
db/schema.sql              FROZEN canonical schema snapshot (generated, do not edit)
scripts/freeze-schema.sh   Regenerates the frozen snapshot (mysqldump)
scripts/smoke-test.sh      Integrity checks (positive rolled-back + negative CHECK)
scripts/smoke-test.sql     Positive smoke test SQL (run inside a rolled-back txn)
package.json               npm scripts: db:up, db:down, db:status, db:fresh, db:freeze, db:smoke
.env / .env.example        MySQL connection: DB_HOST, DB_PORT, DB_USER, DB_PASSWORD, DB_NAME
```

## Schema

Primary keys are UUIDs stored as `CHAR(36)`; every table has a `BEFORE INSERT`
trigger that auto-generates the id (`UUID()`) when none is supplied, so inserts
(including in MySQL Workbench) work without manually providing an id. Timestamps
are `TIMESTAMP`; tables are InnoDB.

| Table | Purpose | Columns & constraints |
| --- | --- | --- |
| `users` | App users | PK `id`, `name`, `email` UNIQUE, `password`, `role` (default `member`), `created_at`, `updated_at` |
| `chats` | Conversations | PK `id`, `type` CHECK(direct,group), `name`, `created_at`, `updated_at` |
| `chat_participants` | Membership (who is in a chat) | PK `id`, FK `chat_id`→chats **CASCADE**, FK `user_id`→users **CASCADE**, `joined_at`, FK `last_read_message_id`→messages **SET NULL**, unique (chat_id, user_id) |
| `messages` | Message content | PK `id`, FK `chat_id`→chats **CASCADE**, FK `sender_id`→users **CASCADE**, `content`, `sent_at` |

Relationship diagram (matches the team's design):

```
users ──< chat_participants >── chats
         │       └──(last_read_message_id)
         │             │
         └──< messages (sender_id) ──> chats (chat_id)
```

Foreign keys: `messages.chat_id`→`chats.id`, `messages.sender_id`→`users.id`,
`chat_participants.chat_id`→`chats.id`, `chat_participants.user_id`→`users.id`,
`chat_participants.last_read_message_id`→`messages.id`.

## Setup & Run

```bash
npm install

# 1. .env — set DB_PASSWORD to your local MySQL root password (and DB_NAME=chat_db)

# 2. Create the database (one-time, as MySQL root)
mysql -uroot -p -e "CREATE DATABASE IF NOT EXISTS chat_db CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;"

# 3. Apply migrations
npm run db:up          # idempotent — safe to run repeatedly
npm run db:status      # applied vs pending
npm run db:down        # roll back the last migration (npm run db:down 2 → last two)
npm run db:fresh       # DROP database + re-apply all (dev only)

# 4. Freeze / verify
npm run db:freeze      # regenerate db/schema.sql from the live DB (frozen snapshot)
npm run db:smoke       # integrity checks (rolled back — leaves DB clean)
```

## Viewing in MySQL Workbench

Connect a new MySQL connection with:
- **Hostname:** `127.0.0.1` · **Port:** `3306`
- **Username:** your `DB_USER` (default `root`) · **Password:** your `DB_PASSWORD`
- **Default schema:** `chat_db`

You'll see the four tables, their relationships (Editor → Reverse Engineer / EER diagram),
and any row data stored there.

## Frozen schema

`db/schema.sql` is the **canonical, read-only snapshot** of the MySQL schema, generated with
`npm run db:freeze` via `mysqldump --no-data`. It is **deterministic**: the timestamped
`-- Dump completed` line is stripped so consecutive runs produce byte-identical output
(verified by `diff`).

**Freeze rule**: never edit an applied migration (`0001`–`0004`) or the snapshot by hand.
Evolving the schema means adding a new sequential migration (`0005_*.sql`) and running
`npm run db:up && npm run db:freeze`. Reproducibility is proven by `npm run db:fresh`
(re-applies all migrations from an empty database).

## Notes

- `schema_migrations` table tracks applied migrations (managed by the runner).
- MySQL DDL (`CREATE/ALTER/DROP TABLE`) auto-commits and cannot be rolled back, so the
  runner runs each migration's statements and only records it after full success.
- `chats.name` and `chat_participants.last_read_message_id` are NULLable; every other column is NOT NULL.
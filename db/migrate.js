#!/usr/bin/env node
'use strict';

/**
 * Lightweight PostgreSQL migration runner.
 *
 * Migrations live in `db/migrations` and are named `<seq>_<name>.sql`.
 * Each file contains two sections:
 *     -- up    : the forward (apply) SQL
 *     -- down  : the rollback SQL
 *
 * Commands:
 *   node db/migrate.js up               Apply all pending migrations
 *   node db/migrate.js down [count]     Roll back the last N migrations (default 1)
 *   node db/migrate.js status           Show applied vs pending migrations
 *   node db/migrate.js fresh            Rebuild from zero (drops schema) — dev only
 *
 * Requires DATABASE_URL (see .env.example).
 */

const fs = require('fs');
const path = require('path');
const { Pool } = require('pg');
require('dotenv').config({ path: path.join(__dirname, '..', '.env') });

const MIGRATIONS_DIR = path.join(__dirname, 'migrations');
const MIGRATIONS_TABLE = 'schema_migrations';

const USAGE = `Lightweight PostgreSQL migration runner

Usage:
  node db/migrate.js up               Apply all pending migrations
  node db/migrate.js down [count]     Roll back the last N migrations (default 1)
  node db/migrate.js status           Show applied vs pending migrations
  node db/migrate.js fresh            Rebuild from zero (drops schema) - dev only

Requires DATABASE_URL (see .env.example).`;

function parseMigrationFile(file) {
  const raw = fs.readFileSync(path.join(MIGRATIONS_DIR, file), 'utf8');

  const upMatch = raw.match(/--\s*up\b([\s\S]*?)--\s*down\b/);
  const downMatch = raw.match(/--\s*down\b([\s\S]*)$/);

  if (!upMatch) {
    throw new Error(`Migration ${file} is missing a "-- up" section`);
  }

  const up = upMatch[1].trim();
  const down = downMatch ? downMatch[1].trim() : '';

  return { name: file, up, down };
}

function listMigrations() {
  return fs
    .readdirSync(MIGRATIONS_DIR)
    .filter((f) => f.endsWith('.sql'))
    .sort()
    .map(parseMigrationFile);
}

function getPool() {
  const connectionString = process.env.DATABASE_URL;
  if (!connectionString) {
    console.error('FATAL: DATABASE_URL is not set. Copy .env.example to .env and adjust.');
    process.exit(1);
  }
  return new Pool({ connectionString, max: 5 });
}

async function ensureMigrationsTable(pool) {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS ${MIGRATIONS_TABLE} (
      name       TEXT        PRIMARY KEY,
      applied_at TIMESTAMPTZ NOT NULL DEFAULT now()
    )
  `);
}

async function appliedMigrations(pool) {
  const { rows } = await pool.query(`SELECT name FROM ${MIGRATIONS_TABLE}`);
  return new Set(rows.map((r) => r.name));
}

async function cmdUp(pool, migrationList) {
  const applied = await appliedMigrations(pool);
  const pending = migrationList.filter((m) => !applied.has(m.name));

  if (pending.length === 0) {
    console.log('Nothing to apply - schema is up to date.');
    return;
  }

  for (const m of pending) {
    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      await client.query(m.up);
      await client.query(`INSERT INTO ${MIGRATIONS_TABLE} (name) VALUES ($1)`, [m.name]);
      await client.query('COMMIT');
      console.log(`  ok  applied  ${m.name}`);
    } catch (err) {
      await client.query('ROLLBACK');
      throw new Error(`Failed migration ${m.name}: ${err.message}`);
    } finally {
      client.release();
    }
  }
  console.log(`Applied ${pending.length} migration(s).`);
}

async function cmdDown(pool, migrationList, count) {
  const { rows } = await pool.query(
    `SELECT name FROM ${MIGRATIONS_TABLE} ORDER BY applied_at DESC, name DESC LIMIT $1`,
    [count]
  );
  if (rows.length === 0) {
    console.log('Nothing to roll back.');
    return;
  }
  for (const { name } of rows) {
    const m = migrationList.find((x) => x.name === name);
    if (!m || !m.down) {
      console.warn(`  !! cannot roll back ${name}: no "-- down" section found`);
      continue;
    }
    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      await client.query(m.down);
      await client.query(`DELETE FROM ${MIGRATIONS_TABLE} WHERE name = $1`, [name]);
      await client.query('COMMIT');
      console.log(`  ok  rolled back  ${name}`);
    } catch (err) {
      await client.query('ROLLBACK');
      throw new Error(`Rollback failed ${name}: ${err.message}`);
    } finally {
      client.release();
    }
  }
}



async function cmdStatus(pool, migrationList) {
  const applied = await appliedMigrations(pool);
  for (const m of migrationList) {
    console.log(`  ${applied.has(m.name) ? 'ok    applied' : '....  pending'}  ${m.name}`);
  }
  const pending = migrationList.filter((m) => !applied.has(m.name)).length;
  console.log(`\n${applied.size} applied, ${pending} pending.`);
}

async function cmdFresh(pool, migrationList) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query('DROP SCHEMA public CASCADE');
    await client.query('CREATE SCHEMA public');
    await client.query('GRANT ALL ON SCHEMA public TO PUBLIC');
    await client.query('GRANT ALL ON SCHEMA public TO pg_database_owner');
    await client.query('COMMIT');
    console.log('  ok  dropped and recreated public schema');
  } catch (err) {
    await client.query('ROLLBACK');
    throw new Error(`fresh failed: ${err.message}`);
  } finally {
    client.release();
  }
  await ensureMigrationsTable(pool);
  await cmdUp(pool, migrationList);
}

async function main() {
  const [cmd, arg] = process.argv.slice(2);
  const pool = getPool();
  const migrations = listMigrations();

  try {
    switch (cmd) {
      case 'up':
        await ensureMigrationsTable(pool);
        await cmdUp(pool, migrations);
        break;
      case 'down':
        await ensureMigrationsTable(pool);
        await cmdDown(pool, migrations, arg ? parseInt(arg, 10) : 1);
        break;
      case 'status':
        await ensureMigrationsTable(pool);
        await cmdStatus(pool, migrations);
        break;
      case 'fresh':
        await cmdFresh(pool, migrations);
        break;
      default:
        console.log(USAGE);
        process.exitCode = 1;
    }
  } catch (err) {
    console.error(`\nError: ${err.message}`);
    process.exitCode = 1;
  } finally {
    await pool.end();
  }
}

main();

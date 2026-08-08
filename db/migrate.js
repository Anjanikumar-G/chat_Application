#!/usr/bin/env node
'use strict';

/**
 * Lightweight MySQL migration runner (mysql2).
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
 *   node db/migrate.js fresh            Rebuild from zero (drops DB) - dev only
 *
 * Connection settings come from .env: DB_HOST, DB_PORT, DB_USER, DB_PASSWORD,
 * DB_NAME.
 *
 * NOTE: MySQL DDL (CREATE/ALTER/DROP TABLE) implicitly commits and cannot be
 * rolled back, so each migration's statements run directly; the migration is
 * only recorded in schema_migrations after it fully succeeds.
 */

const mysql = require('mysql2/promise');
const fs = require('fs');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '..', '.env') });

const MIGRATIONS_DIR = path.join(__dirname, 'migrations');
const MIGRATIONS_TABLE = 'schema_migrations';

const USAGE = `Lightweight MySQL migration runner

Usage:
  node db/migrate.js up               Apply all pending migrations
  node db/migrate.js down [count]     Roll back the last N migrations (default 1)
  node db/migrate.js status           Show applied vs pending migrations
  node db/migrate.js fresh            Rebuild from zero (drops DB) - dev only

Connection from .env: DB_HOST, DB_PORT, DB_USER, DB_PASSWORD, DB_NAME.`;

function parseMigrationFile(file) {
  const raw = fs.readFileSync(path.join(MIGRATIONS_DIR, file), 'utf8');
  const upMatch = raw.match(/--\s*up\b([\s\S]*?)--\s*down\b/);
  const downMatch = raw.match(/--\s*down\b([\s\S]*)$/);
  if (!upMatch) {
    throw new Error(`Migration ${file} is missing a "-- up" section`);
  }
  return {
    name: file,
    up: upMatch[1].trim(),
    down: downMatch ? downMatch[1].trim() : '',
  };
}

function listMigrations() {
  return fs
    .readdirSync(MIGRATIONS_DIR)
    .filter((f) => f.endsWith('.sql'))
    .sort()
    .map(parseMigrationFile);
}

async function getConnection({ withDatabase = true } = {}) {
  const cfg = {
    host: process.env.DB_HOST || '127.0.0.1',
    port: parseInt(process.env.DB_PORT || '3306', 10),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    multipleStatements: true,
    charset: 'utf8mb4',
  };
  if (withDatabase) {
    if (!process.env.DB_NAME) {
      console.error('FATAL: DB_NAME is not set. See .env.example');
      process.exit(1);
    }
    cfg.database = process.env.DB_NAME;
  }
  return mysql.createConnection(cfg);
}

async function ensureMigrationsTable(conn) {
  await conn.query(`CREATE TABLE IF NOT EXISTS ${MIGRATIONS_TABLE} (
    name       VARCHAR(255) NOT NULL,
    applied_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (name)
  ) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci`);
}

async function appliedMigrations(conn) {
  const [rows] = await conn.query(`SELECT name FROM ${MIGRATIONS_TABLE}`);
  return new Set(rows.map((r) => r.name));
}

async function cmdUp(conn, migrationList) {
  const applied = await appliedMigrations(conn);
  const pending = migrationList.filter((m) => !applied.has(m.name));

  if (pending.length === 0) {
    console.log('Nothing to apply - schema is up to date.');
    return;
  }

  for (const m of pending) {
    try {
      await conn.query(m.up);
      await conn.execute(`INSERT INTO ${MIGRATIONS_TABLE} (name) VALUES (?)`, [m.name]);
      console.log(`  ok  applied  ${m.name}`);
    } catch (err) {
      throw new Error(`Failed migration ${m.name}: ${err.message}`);
    }
  }
  console.log(`Applied ${pending.length} migration(s).`);
}

async function cmdDown(conn, migrationList, count) {
  const n = Math.max(1, parseInt(count, 10) || 1);
  const [rows] = await conn.query(
    `SELECT name FROM ${MIGRATIONS_TABLE} ORDER BY applied_at DESC, name DESC LIMIT ${n}`
  );
  if (rows.length === 0) {
    console.log('Nothing to roll back.');
    return;
  }
  for (const row of rows) {
    const m = migrationList.find((x) => x.name === row.name);
    if (!m || !m.down) {
      console.warn(`  !! cannot roll back ${row.name}: no "-- down" section found`);
      continue;
    }
    try {
      await conn.query(m.down);
      await conn.execute(`DELETE FROM ${MIGRATIONS_TABLE} WHERE name = ?`, [row.name]);
      console.log(`  ok  rolled back  ${row.name}`);
    } catch (err) {
      throw new Error(`Rollback failed ${row.name}: ${err.message}`);
    }
  }
}

async function cmdStatus(conn, migrationList) {
  const applied = await appliedMigrations(conn);
  for (const m of migrationList) {
    console.log(`  ${applied.has(m.name) ? 'ok    applied' : '....  pending'}  ${m.name}`);
  }
  const pending = migrationList.filter((m) => !applied.has(m.name)).length;
  console.log(`\n${applied.size} applied, ${pending} pending.`);
}

async function cmdFresh(rootConn, migrationList) {
  const db = process.env.DB_NAME;
  if (!db) {
    throw new Error('DB_NAME is not set');
  }
  await rootConn.query(`DROP DATABASE IF EXISTS \`${db}\``);
  await rootConn.query(`CREATE DATABASE \`${db}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci`);
  console.log(`  ok  dropped and recreated database ${db}`);

  const conn = await getConnection({ withDatabase: true });
  await ensureMigrationsTable(conn);
  await cmdUp(conn, migrationList);
  await conn.end();
}

async function main() {
  const [cmd, arg] = process.argv.slice(2);

  try {
    switch (cmd) {
      case 'up': {
        const conn = await getConnection({ withDatabase: true });
        await ensureMigrationsTable(conn);
        await cmdUp(conn, listMigrations());
        await conn.end();
        break;
      }
      case 'down': {
        const conn = await getConnection({ withDatabase: true });
        await ensureMigrationsTable(conn);
        await cmdDown(conn, listMigrations(), arg ? parseInt(arg, 10) : 1);
        await conn.end();
        break;
      }
      case 'status': {
        const conn = await getConnection({ withDatabase: true });
        await ensureMigrationsTable(conn);
        await cmdStatus(conn, listMigrations());
        await conn.end();
        break;
      }
      case 'fresh': {
        const rootConn = await getConnection({ withDatabase: false });
        await cmdFresh(rootConn, listMigrations());
        await rootConn.end();
        break;
      }
      default:
        console.log(USAGE);
        process.exitCode = 1;
    }
  } catch (err) {
    console.error(`\nError: ${err.message}`);
    process.exitCode = 1;
  }
}

main();


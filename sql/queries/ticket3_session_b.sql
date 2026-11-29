USE music_curator;

-- ============================================================
-- TICKET 3 - CONCURRENT APPENDS, SESSION B
-- Aga
-- Run alongside ticket3_session_a.sql in a second connection.
--
-- Run one step at a time, in this order:
--   Part 1 (no lock):  A1, B1, A2, B2, A3, B3
--   Part 2 (lock):     A4, B4, A5, B5, A6
--
-- B2 and B4 wait for Session A. A lock wait gives up after
-- innodb_lock_wait_timeout seconds (default 50) with a lock wait
-- timeout error; only that statement is undone, so ROLLBACK and
-- redo the part. B0 raises the limit for a live demo.
-- ============================================================

-- B0 (optional, before anything else)
SET SESSION innodb_lock_wait_timeout = 120;


-- ============================================================
-- PART 1: NO LOCK
-- ============================================================

-- B1 (after A1): start and read the next position
START TRANSACTION;

SELECT COALESCE(MAX(position), 0) + 1
FROM ListSongs
WHERE list_id = 1
INTO @next_position;

-- A has not committed yet, so B reads the same MAX.
-- Expected: 4
SELECT @next_position;


-- B2 (after A2): append song 5 at the same position
-- A holds a lock on its uncommitted row at position 4, so B waits
-- to see whether A commits or rolls back.
-- Expected: waits until A3, then UNIQUE constraint violation
INSERT INTO ListSongs (list_id, song_id, position)
VALUES (1, 5, @next_position);


-- B3 (after A3): read again, then give up

-- A's row is committed, but a plain read still uses the snapshot
-- B took at B1 (REPEATABLE READ).
-- Expected: 4 (stale)
SELECT COALESCE(MAX(position), 0) + 1
FROM ListSongs
WHERE list_id = 1
INTO @next_position;

SELECT @next_position;

-- A locking read always reads the latest committed rows.
-- Expected: 5
SELECT COALESCE(MAX(position), 0) + 1
FROM ListSongs
WHERE list_id = 1
FOR UPDATE
INTO @next_position;

SELECT @next_position;

ROLLBACK;


-- ============================================================
-- PART 2: LOCK THE LIST FIRST
-- ============================================================

-- B4 (after A4): read the list, then try to lock it
START TRANSACTION;

-- This plain read starts B's snapshot before A appends.
-- Expected: four rows, positions 1-4
SELECT *
FROM ListSongs
WHERE list_id = 1
ORDER BY position;

-- A already holds this lock.
-- Expected: waits until A5 commits, then one row (list 1)
SELECT list_id
FROM Lists
WHERE list_id = 1
FOR UPDATE;


-- B5 (after B4 returns): append song 6 and commit

-- Holding the lock does not refresh B's snapshot, so a plain read
-- would still give a position A has already used.
-- Expected: 5 (stale)
SELECT COALESCE(MAX(position), 0) + 1
FROM ListSongs
WHERE list_id = 1
INTO @next_position;

SELECT @next_position;

-- The locking read sees A's committed row.
-- Expected: 6
SELECT COALESCE(MAX(position), 0) + 1
FROM ListSongs
WHERE list_id = 1
FOR UPDATE
INTO @next_position;

SELECT @next_position;

INSERT INTO ListSongs (list_id, song_id, position)
VALUES (1, 6, @next_position);

COMMIT;

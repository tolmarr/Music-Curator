USE music_curator;

-- ============================================================
-- TICKET 3 - CONCURRENT APPENDS, SESSION A
-- Aga
-- Run after schema.sql, seed_music.sql and seed_activity.sql
--
-- Needs two separate connections: two mysql windows, or the
-- Workbench connection opened twice from the home screen.
-- This file is Session A, ticket3_session_b.sql is Session B.
--
-- Run one step at a time, in this order:
--   Part 1 (no lock):  A1, B1, A2, B2, A3, B3
--   Part 2 (lock):     A4, B4, A5, B5, A6
-- B2 and B4 wait for a lock; run the next A step while they wait.
--
-- Both sessions append a song to seed list 1, which starts with
-- songs 1-3 at positions 1-3. A6 removes the added songs.
-- ============================================================
-- ISOLATION LEVEL
-- default REPEATABLE READ plus an explicit row lock on the list;
-- only appends to the same list wait for each other
-- READ COMMITTED: plain reads see new commits, but both sessions
-- can still read the same MAX before either commits, so the lock
-- is still needed
-- SERIALIZABLE: plain reads become shared locks; the sessions
-- still compute the same position, so one fails (deadlock or
-- duplicate) and has to retry
-- ============================================================


-- ============================================================
-- PART 1: NO LOCK
-- ============================================================

-- A1: start and read the next position
START TRANSACTION;

SELECT COALESCE(MAX(position), 0) + 1
FROM ListSongs
WHERE list_id = 1
INTO @next_position;

-- Expected: 4
SELECT @next_position;


-- A2 (after B1): append song 4
INSERT INTO ListSongs (list_id, song_id, position)
VALUES (1, 4, @next_position);


-- A3 (while B2 waits): commit; B2 then fails
COMMIT;


-- ============================================================
-- PART 2: LOCK THE LIST FIRST
-- ============================================================

-- A4 (after B3): lock list 1
START TRANSACTION;

-- Expected: one row (list 1)
SELECT list_id
FROM Lists
WHERE list_id = 1
FOR UPDATE;


-- A5 (while B4 waits): append song 5 and commit
SELECT COALESCE(MAX(position), 0) + 1
FROM ListSongs
WHERE list_id = 1
FOR UPDATE
INTO @next_position;

-- Expected: 5
SELECT @next_position;

INSERT INTO ListSongs (list_id, song_id, position)
VALUES (1, 5, @next_position);

COMMIT;


-- A6 (after B5): check the list, then clean up

-- Expected: six rows, positions 1-6, no gaps or repeats
--   1 | 1 | Airbag
--   2 | 2 | Paranoid Android
--   3 | 3 | Subterranean Homesick Alien
--   4 | 4 | Exit Music (for a Film)
--   5 | 5 | Let Down
--   6 | 6 | Karma Police
SELECT ls.position, ls.song_id, s.title
FROM ListSongs AS ls
JOIN Songs AS s ON s.song_id = ls.song_id
WHERE ls.list_id = 1
ORDER BY ls.position;

DELETE FROM ListSongs
WHERE list_id = 1
  AND song_id IN (4, 5, 6);

-- Expected: three rows, songs 1-3 at positions 1-3 (seed state)
SELECT *
FROM ListSongs
WHERE list_id = 1
ORDER BY position;

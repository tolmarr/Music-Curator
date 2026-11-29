USE music_curator;

-- ============================================================
-- TICKET 3 - TRANSACTIONS AND CONSISTENCY
-- Aga
-- Run after schema.sql, seed_music.sql and seed_activity.sql
--
-- Run tests in order using the same database session.
-- Tests 2 and 3 intentionally produce errors.
-- In Workbench, turn off "stop script execution on errors" or
-- run those statements individually.
-- In the mysql CLI, run the file with --force.
--
-- No DDL inside the transactions; DDL commits implicitly.
-- ============================================================


-- ============================================================
-- TEST 1: Commit a new song list
-- ============================================================

START TRANSACTION;

INSERT INTO Lists (username, title, list_type)
VALUES ('s2_target', 'Ticket 3 Commit Demo', 'SONG');

SET @commit_list_id = LAST_INSERT_ID();

-- the create_list_subtype trigger has already added the SongLists row
INSERT INTO ListSongs (list_id, song_id, position)
VALUES
    (@commit_list_id, 4, 1),
    (@commit_list_id, 5, 2),
    (@commit_list_id, 6, 3);

COMMIT;

-- Expected: one SONG row
SELECT *
FROM Lists
WHERE list_id = @commit_list_id;

-- Expected: one SONG row
SELECT *
FROM SongLists
WHERE list_id = @commit_list_id;

-- Expected: three rows
--   1 | Exit Music (for a Film)
--   2 | Let Down
--   3 | Karma Police
SELECT ls.position, s.title
FROM ListSongs AS ls
JOIN Songs AS s ON s.song_id = ls.song_id
WHERE ls.list_id = @commit_list_id
ORDER BY ls.position;


-- ============================================================
-- TEST 2: Roll back a list when one insert fails
-- ============================================================

START TRANSACTION;

INSERT INTO Lists (username, title, list_type)
VALUES ('s2_target', 'Ticket 3 Rollback Demo', 'SONG');

SET @rollback_list_id = LAST_INSERT_ID();

INSERT INTO ListSongs (list_id, song_id, position)
VALUES (@rollback_list_id, 1, 1);

INSERT INTO ListSongs (list_id, song_id, position)
VALUES (@rollback_list_id, 2, 2);

-- Position 2 is already taken.
-- Expected: UNIQUE constraint violation
INSERT INTO ListSongs (list_id, song_id, position)
VALUES (@rollback_list_id, 3, 2);

-- The second row repeats position 3, so the whole statement fails
-- and the first row (song 3 at position 3) is not kept either.
-- Expected: UNIQUE constraint violation
INSERT INTO ListSongs (list_id, song_id, position)
VALUES
    (@rollback_list_id, 3, 3),
    (@rollback_list_id, 7, 3);

-- A failed statement only undoes itself. The transaction is still
-- open and the list plus its first two songs are still there.
-- Expected: lists 1, song_lists 1, list_songs 2
SELECT
    (SELECT COUNT(*) FROM Lists     WHERE list_id = @rollback_list_id) AS lists,
    (SELECT COUNT(*) FROM SongLists WHERE list_id = @rollback_list_id) AS song_lists,
    (SELECT COUNT(*) FROM ListSongs WHERE list_id = @rollback_list_id) AS list_songs;

-- The explicit ROLLBACK is what undoes the whole list.
ROLLBACK;

-- Expected: lists 0, song_lists 0, list_songs 0
SELECT
    (SELECT COUNT(*) FROM Lists     WHERE list_id = @rollback_list_id) AS lists,
    (SELECT COUNT(*) FROM SongLists WHERE list_id = @rollback_list_id) AS song_lists,
    (SELECT COUNT(*) FROM ListSongs WHERE list_id = @rollback_list_id) AS list_songs;


-- ============================================================
-- TEST 3: Reject invalid changes to a list
-- ============================================================

START TRANSACTION;

-- Attempt to add an album to the song list from Test 1.
-- ListAlbums.list_id references AlbumLists.
-- Expected: foreign key constraint violation
INSERT INTO ListAlbums (list_id, album_id, position)
VALUES (@commit_list_id, 1, 4);

-- Expected: CHECK constraint violation
INSERT INTO ListSongs (list_id, song_id, position)
VALUES (@commit_list_id, 7, 0);

-- Position 1 is already taken.
-- Expected: UNIQUE constraint violation
INSERT INTO ListSongs (list_id, song_id, position)
VALUES (@commit_list_id, 7, 1);

-- Expected: the same three rows as Test 1
SELECT *
FROM ListSongs
WHERE list_id = @commit_list_id
ORDER BY position;

ROLLBACK;


-- ============================================================
-- CLEANUP
-- ============================================================

-- Only delete from the parent Lists table.
-- The deletion trigger removes the SongLists row.
-- ON DELETE CASCADE removes the membership rows.
DELETE FROM Lists
WHERE list_id = @commit_list_id;

-- Expected: lists 0, song_lists 0, list_songs 0
SELECT
    (SELECT COUNT(*) FROM Lists     WHERE list_id = @commit_list_id) AS lists,
    (SELECT COUNT(*) FROM SongLists WHERE list_id = @commit_list_id) AS song_lists,
    (SELECT COUNT(*) FROM ListSongs WHERE list_id = @commit_list_id) AS list_songs;


-- ============================================================
-- CLEANUP VERIFICATION
-- ============================================================

-- The original seed data should remain unchanged.

-- Expected: 3
SELECT COUNT(*) AS total_lists FROM Lists;

-- Expected: 1
SELECT COUNT(*) AS total_song_lists FROM SongLists;

-- Expected: 2
SELECT COUNT(*) AS total_album_lists FROM AlbumLists;

-- Expected: 3
SELECT COUNT(*) AS total_list_songs FROM ListSongs;

-- Expected: 4
SELECT COUNT(*) AS total_list_albums FROM ListAlbums;

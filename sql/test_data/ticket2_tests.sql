USE music_curator;

-- ============================================================
-- TICKET 2 - TRIGGERS, CONSTRAINTS AND FOREIGN KEYS
-- Chris
-- Run after schema.sql, seed_music.sql and seed_activity.sql
--
-- Run tests in order using the same database session.
-- Tests 2 and 3 intentionally produce errors.
-- Run those statements individually.
-- ============================================================


-- ============================================================
-- TEST 1: Automatic subtype creation
-- ============================================================

INSERT INTO Lists (username, title, list_type)
VALUES ('s2_target', 'Ticket 2 Song Test', 'SONG');

SET @song_list_id = LAST_INSERT_ID();

INSERT INTO Lists (username, title, list_type)
VALUES ('s2_target', 'Ticket 2 Album Test', 'ALBUM');

SET @album_list_id = LAST_INSERT_ID();

-- Expected: one SONG row
SELECT *
FROM SongLists
WHERE list_id = @song_list_id;

-- Expected: one ALBUM row
SELECT *
FROM AlbumLists
WHERE list_id = @album_list_id;

-- Expected: zero rows (no incorrect subtype)
SELECT *
FROM AlbumLists
WHERE list_id = @song_list_id;

-- Expected: zero rows (no incorrect subtype)
SELECT *
FROM SongLists
WHERE list_id = @album_list_id;


-- ============================================================
-- TEST 2: Reject an invalid list type
-- ============================================================

-- Expected: CHECK constraint violation
INSERT INTO Lists (username, title, list_type)
VALUES ('s2_target', 'Ticket 2 Invalid Test', 'ARTIST');

-- Expected: zero rows
SELECT *
FROM Lists
WHERE title = 'Ticket 2 Invalid Test';


-- ============================================================
-- TEST 3: Reject an incorrect subtype
-- ============================================================

-- Attempt to make a song list an album list.
-- Expected: foreign key constraint violation
INSERT INTO AlbumLists (list_id)
VALUES (@song_list_id);

-- Attempt to make an album list a song list.
-- Expected: foreign key constraint violation
INSERT INTO SongLists (list_id)
VALUES (@album_list_id);


-- ============================================================
-- TEST 4: Populate both lists
-- ============================================================

INSERT INTO ListSongs (list_id, song_id, position)
VALUES
    (@song_list_id, 1, 1),
    (@song_list_id, 2, 2);

INSERT INTO ListAlbums (list_id, album_id, position)
VALUES
    (@album_list_id, 1, 1),
    (@album_list_id, 2, 2);

-- Expected: two song membership rows
SELECT *
FROM ListSongs
WHERE list_id = @song_list_id;

-- Expected: two album membership rows
SELECT *
FROM ListAlbums
WHERE list_id = @album_list_id;


-- ============================================================
-- TEST 5: Delete populated lists
-- ============================================================

-- Only delete from the parent Lists table.
-- The deletion trigger removes the matching subtype.
-- ON DELETE CASCADE removes the membership rows.

DELETE FROM Lists
WHERE list_id = @song_list_id;

DELETE FROM Lists
WHERE list_id = @album_list_id;

-- Expected: zero rows
SELECT *
FROM Lists
WHERE list_id IN (@song_list_id, @album_list_id);

-- Expected: zero rows
SELECT *
FROM SongLists
WHERE list_id = @song_list_id;

-- Expected: zero rows
SELECT *
FROM AlbumLists
WHERE list_id = @album_list_id;

-- Expected: zero rows
SELECT *
FROM ListSongs
WHERE list_id = @song_list_id;

-- Expected: zero rows
SELECT *
FROM ListAlbums
WHERE list_id = @album_list_id;


-- ============================================================
-- TEST 6: Verify original music is preserved
-- ============================================================

-- Expected: two songs remain
SELECT *
FROM Songs
WHERE song_id IN (1, 2);

-- Expected: two albums remain
SELECT *
FROM Albums
WHERE album_id IN (1, 2);


-- ============================================================
-- CLEANUP VERIFICATION
-- ============================================================

-- All temporary lists and memberships were removed in Test 5.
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
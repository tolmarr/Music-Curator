-- TICKET 4: VIEWS AND PERMISSIONS
--
-- Purpose:
--   Create a public user view and a read only MySQL account.
--
-- Requirements:
--   - Expose usernames, display names, and certification status.
--   - Exclude password hashes.
--   - Allow read only access to public user and catalogue data.
--   - Prevent access to private user information.
--
-- Execution:
--   Run this script as a MySQL administrator (root).

USE music_curator;


-- 1. CREATE PUBLIC USER VIEW


CREATE OR REPLACE VIEW PublicUsers AS
SELECT
    username,
    display_name,
    is_certified_curator
FROM Users;


-- 2. CREATE READ ONLY VIEWER ACCOUNT


-- Create the account if it does not already exist.
-- Set its password separately after creation.
-- NOTE:
-- If the account already exists, this statement does not
-- change its password. Use ALTER USER separately if needed
CREATE USER IF NOT EXISTS 'music_viewer'@'localhost'
IDENTIFIED BY 'REPLACE_WITH_A_NEW_RANDOM_PASSWORD';


-- 3. GRANT ACCESS TO PUBLIC USER VIEW


GRANT SELECT ON music_curator.PublicUsers
TO 'music_viewer'@'localhost';


-- 4. GRANT READ ONLY ACCESS TO MUSIC CATALOGUE


GRANT SELECT ON music_curator.Artists
TO 'music_viewer'@'localhost';

GRANT SELECT ON music_curator.Albums
TO 'music_viewer'@'localhost';

GRANT SELECT ON music_curator.Songs
TO 'music_viewer'@'localhost';

GRANT SELECT ON music_curator.AlbumSongs
TO 'music_viewer'@'localhost';

GRANT SELECT ON music_curator.Performs
TO 'music_viewer'@'localhost';

GRANT SELECT ON music_curator.ArtistAlbums
TO 'music_viewer'@'localhost';

GRANT SELECT ON music_curator.AlbumGenreTags
TO 'music_viewer'@'localhost';

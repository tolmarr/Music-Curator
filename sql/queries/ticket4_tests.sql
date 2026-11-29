-- TICKET 4: VIEWS AND PERMISSIONS TESTS
--
-- Purpose:
--   Verify public view access, read-only permissions,
--   private data protection, view updates, and REVOKE.
--
-- Prerequisites:
--   - ticket4_views_permissions.sql has been executed.
--   - music_viewer account exists.
--   - Seed data has been loaded.
--
-- DISCLAIMER:
--   This file contains commands for TWO MySQL accounts.
--   Follow the account instructions above each section.
--   Some statements are intentionally expected to fail.
-- ============================================================


-- 1. VIEWER: VERIFY PERMITTED READ OPERATIONS


-- Connect as music_viewer before running this section.

USE music_curator;

-- Expected: SUCCESS.
-- Displays public user information without password hashes.
SELECT * FROM PublicUsers;

-- Expected: SUCCESS.
-- Viewer can read music catalogue information.
SELECT * FROM Albums LIMIT 5;


-- 2. VIEWER: VERIFY RESTRICTED OPERATIONS


-- Expected: DENIED.
-- Viewer must not access the underlying Users table.
SELECT password_hash FROM Users;

-- Expected: DENIED.
-- Viewer has SELECT permission, but not UPDATE permission.
UPDATE Albums
SET title = 'Unauthorized Change'
WHERE album_id = 1;


-- 3. ADMINISTRATOR: DEMONSTRATE VIEW UPDATES


-- Exit music_viewer and reconnect as root before this section.

-- Change a public field in the underlying Users table.
UPDATE Users
SET display_name = 'Updated Rating User 1'
WHERE username = 's2_user01';

-- Expected: SUCCESS when run as music_viewer.
-- Reconnect as music_viewer and verify the updated display name.
SELECT *
FROM PublicUsers
WHERE username = 's2_user01';

-- Restore the original display name as root.
UPDATE Users
SET display_name = 'Rating User 1'
WHERE username = 's2_user01';


-- 4. ADMINISTRATOR: REVOKE VIEW ACCESS

-- Run as root.
REVOKE SELECT ON music_curator.PublicUsers
FROM 'music_viewer'@'localhost';


-- 5. VIEWER: VERIFY REVOKED ACCESS

-- Exit root and reconnect as music_viewer.

-- Expected: DENIED.
-- Viewer can no longer read the public user view.
SELECT * FROM PublicUsers;

-- Expected: SUCCESS.
-- Catalogue permissions remain unchanged after the REVOKE.
SELECT * FROM Albums LIMIT 5;


-- 6. ADMINISTRATOR: RESTORE VIEW ACCESS

-- Exit music_viewer and reconnect as root.

GRANT SELECT ON music_curator.PublicUsers
TO 'music_viewer'@'localhost';

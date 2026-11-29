# Music-Curator
Music curation database system

# Requirements

## Concept

A Letterbox'd-style music curation platform focused primarily on albums.

Users can:
- Rate albums
- Favourite albums
- Create curated song lists
- Create curated album lists
- Add songs to song lists and albums to album lists
- Browse artists, albums, and songs

Users cannot:
- Rate individual songs
- Favourite individual songs
- Log listening history

## Core Data

- Users
- Artists
- Albums
- Songs
- Lists (each list is either a song list or an album list)

## Important Rules

- Ratings apply only to albums.
- Ratings are on a scale of 1-5 stars, one rating per user per album.
- Users can mark another user's written review as helpful or not helpful, once per review, and never their own.
- Helpful counts are calculated from the votes and never stored.
- Votes on ratings without review text are accepted but ignored by the review queries.
- Songs cannot be rated or favourited.
- Albums can be explicitly favourited, once per user.
- A song may appear on multiple albums, but only once per album.
- Track numbers are positive and unique within an album. Multi-disc albums just continue the numbering.
- Songs and albums can each have multiple credited artists, each with a credit type (e.g. primary, feature, collaboration).
- Lists are either song lists or album lists (`list_type` is 'SONG' or 'ALBUM').
- Song lists only contain songs and album lists only contain albums.
- Items in a list are ordered by a position that is positive and unique within the list.
- The same song can appear in multiple song lists, and the same album in multiple album lists.

# Schema

The schema is in `sql/schema.sql`.

| ERD relationship | Table |
|---|---|
| CREATES | `Lists.username` (foreign key) |
| RATES | `Rates` |
| FAVOURITES | `Favourites` |
| CONTAINS_SONG | `ListSongs` |
| CONTAINS_ALBUM | `ListAlbums` |
| APPEARS_ON | `AlbumSongs` |
| PERFORMS | `Performs` |
| CREDITED_ON | `ArtistAlbums` |

# Transactions (Ticket 3)

Run in this order on a fresh database:

1. `sql/schema.sql`, `sql/test_data/seed_music.sql`, `sql/test_data/seed_activity.sql`
2. `sql/queries/ticket3_tests.sql`: commit, rollback and constraint tests. Some statements fail on purpose.
   - CLI: `mysql --login-path=local --force --table < sql/queries/ticket3_tests.sql`
   - Workbench: turn off "stop script execution on errors", or run the statements one at a time.
3. `sql/queries/ticket3_session_a.sql` and `sql/queries/ticket3_session_b.sql`: two sessions appending to the same list. Open two connections (two CLI windows, or the Workbench connection opened twice) and run the steps in the order listed at the top of each file.
   - Workbench: set the row limit to "Don't Limit" so it doesn't add `LIMIT` to the locking reads.
4. `sql/queries/ticket3_undo_recovery.md`: paper undo logging example.

Every script cleans up after itself and ends back at the seed state. To start over completely, rerun step 1.

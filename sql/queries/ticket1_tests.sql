use music_curator;
SET @voter_username = 's2_voter01';

-- ORIGINAL QUERY - unvoted_reviews.sql
-- expected:
-- row 1:       s2_user03 | album1
-- row 2:       s2_user01 | album2

SET @voter_username = 'some_username';

SELECT
    r.username AS reviewer_username,
    r.album_id,
    r.rated_at,
    r.review
FROM Rates AS r
WHERE r.review IS NOT NULL
  AND r.username <> @voter_username
  AND NOT EXISTS (
      SELECT 1
      FROM ReviewVotes AS v
      WHERE v.voter_username = @voter_username
        AND v.reviewer_username = r.username
        AND v.album_id = r.album_id
  )
ORDER BY
    r.rated_at DESC,
    r.username ASC,
    r.album_id ASC;

-- REWRITTEN - unvoted_reviews_join.sql
-- expected:
-- row 1:       s2_user03 | album1
-- row 2:       s2_user01 | album2      

SELECT
    r.username AS reviewer_username,
    r.album_id,
    r.rated_at,
    r.review
FROM Rates AS r
LEFT JOIN ReviewVotes AS v ON
    v.voter_username = @voter_username AND
    v.reviewer_username = r.username AND
    v.album_id = r.album_id
WHERE 
    r.review IS NOT NULL AND
    r.username <> @voter_username AND
    v.voter_username IS NULL
ORDER BY
    r.rated_at DESC,
    r.username ASC,
    r.album_id ASC;




-- NULL comparison
-- expected: returns ratings without written reviews
SELECT username, album_id, review
FROM Rates
WHERE review IS NULL;

-- expected: no rows, because = NULL produces UNKNOWN
SELECT username, album_id, review
FROM Rates
WHERE review = NULL;


-- NULL and counting
-- expected with the unchanged activity seed:
-- total_ratings: 67
-- written_reviews: 7
SELECT
    COUNT(*) AS total_ratings,
    COUNT(review) AS written_reviews
FROM Rates;

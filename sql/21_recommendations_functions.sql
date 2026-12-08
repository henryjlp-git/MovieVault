-- ---------- 1. "You might also like" for one movie ----------
-- Ranks other movies by: (a) how many fans of this movie (users who currently
-- rate it 8+) also rate them 8+, then (b) how many genres they share, then
-- (c) IMDb score. Genre matching means results appear even with few reviews.
CREATE OR REPLACE FUNCTION similar_movies(p_movie_id integer, p_limit integer DEFAULT 6)
RETURNS TABLE (movie_id integer, title text, poster_url text, imdb_score numeric,
               shared_genres bigint, fans_liked bigint)
LANGUAGE sql STABLE AS $$
  WITH fans AS (
    SELECT rc.user_id FROM review_current rc
    WHERE rc.movie_id = p_movie_id AND rc.current_stars >= 8
  ), fan_picks AS (
    SELECT rc.movie_id, COUNT(*) AS fans_liked
    FROM review_current rc JOIN fans f ON f.user_id = rc.user_id
    WHERE rc.movie_id <> p_movie_id AND rc.current_stars >= 8
    GROUP BY rc.movie_id
  ), genre_match AS (
    SELECT mg2.movie_id, COUNT(*) AS shared_genres
    FROM movie_genres mg1
    JOIN movie_genres mg2 ON mg2.genre_id = mg1.genre_id AND mg2.movie_id <> mg1.movie_id
    WHERE mg1.movie_id = p_movie_id
    GROUP BY mg2.movie_id
  )
  SELECT s.movie_id, s.title::text, s.poster_url, s.imdb_score::numeric,
         COALESCE(gm.shared_genres, 0), COALESCE(fp.fans_liked, 0)
  FROM movie_summary s
  LEFT JOIN genre_match gm ON gm.movie_id = s.movie_id
  LEFT JOIN fan_picks  fp ON fp.movie_id = s.movie_id
  WHERE s.movie_id <> p_movie_id
    AND (gm.movie_id IS NOT NULL OR fp.movie_id IS NOT NULL)
  ORDER BY COALESCE(fp.fans_liked, 0) DESC,
           COALESCE(gm.shared_genres, 0) DESC,
           s.imdb_score DESC NULLS LAST
  LIMIT p_limit
$$;

-- ---------- 2. "Recommended for you" for the logged-in user ----------
-- Taste = genres of the movies you favorited or rated 8+ (weighted by how often
-- each genre appears). Candidates are movies you have not reviewed or favorited.
-- Ranked by friends who rated it 8+, then genre match, then IMDb score.
CREATE OR REPLACE FUNCTION recommend_for_me(p_limit integer DEFAULT 10)
RETURNS TABLE (movie_id integer, title text, poster_url text, imdb_score numeric,
               genre_matches bigint, friends_liked bigint)
LANGUAGE sql STABLE AS $$
  WITH liked AS (
    SELECT rc.movie_id FROM review_current rc
    WHERE rc.user_id = auth.uid() AND rc.current_stars >= 8
    UNION
    SELECT li.movie_id FROM list_items li JOIN lists l ON l.list_id = li.list_id
    WHERE l.user_id = auth.uid() AND l.kind = 'favorites'
  ), taste AS (
    SELECT mg.genre_id, COUNT(*) AS weight
    FROM liked JOIN movie_genres mg ON mg.movie_id = liked.movie_id
    GROUP BY mg.genre_id
  ), seen AS (
    SELECT rc.movie_id FROM review_current rc WHERE rc.user_id = auth.uid()
    UNION
    SELECT liked.movie_id FROM liked
  ), genre_score AS (
    SELECT mg.movie_id, SUM(t.weight) AS genre_matches
    FROM movie_genres mg JOIN taste t ON t.genre_id = mg.genre_id
    GROUP BY mg.movie_id
  ), friend_ids AS (
    SELECT CASE WHEN f.requester_id = auth.uid() THEN f.addressee_id ELSE f.requester_id END AS id
    FROM friendships f
    WHERE f.status = 'accepted' AND auth.uid() IN (f.requester_id, f.addressee_id)
  ), friend_picks AS (
    SELECT rc.movie_id, COUNT(*) AS friends_liked
    FROM review_current rc
    WHERE rc.user_id IN (SELECT id FROM friend_ids) AND rc.current_stars >= 8
    GROUP BY rc.movie_id
  )
  SELECT s.movie_id, s.title::text, s.poster_url, s.imdb_score::numeric,
         COALESCE(gs.genre_matches, 0)::bigint, COALESCE(fp.friends_liked, 0)
  FROM movie_summary s
  LEFT JOIN genre_score  gs ON gs.movie_id = s.movie_id
  LEFT JOIN friend_picks fp ON fp.movie_id = s.movie_id
  WHERE s.movie_id NOT IN (SELECT seen.movie_id FROM seen)
    AND (gs.movie_id IS NOT NULL OR fp.movie_id IS NOT NULL)
  ORDER BY COALESCE(fp.friends_liked, 0) DESC,
           COALESCE(gs.genre_matches, 0) DESC,
           s.imdb_score DESC NULLS LAST
  LIMIT p_limit
$$;

GRANT EXECUTE ON FUNCTION similar_movies(integer, integer) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION recommend_for_me(integer)        TO authenticated;

-- ---------- Demo query for your PDF (run separately) ----------
-- SELECT * FROM similar_movies((SELECT movie_id FROM movies WHERE title = 'Inception'));
-- (recommend_for_me depends on who is logged in, so test it from the website)

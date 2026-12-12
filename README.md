# MovieVault

MovieVault is a database-driven movie website for browsing movies, comparing ratings from several sources, and sharing reviews. It was built for the SDSU CS 514 (Database Theory and Implementation) final database product project.

## Overview

Movie ratings are scattered across sites that use different scales: IMDb scores out of 10, Rotten Tomatoes and Metacritic use a 0 to 100 scale. MovieVault stores each movie's runtime, release date, plot, poster, genres, and ratings in one PostgreSQL database, and lets signed-in users add star ratings and written reviews of their own, keep watchlists and favorites, make public lists, follow friends, and get recommendations.

The project has three parts: a Python import script that loads movie data from the OMDb API into PostgreSQL (hosted on Supabase), a set of SQL scripts that define the schema, security rules, views, and functions, and a single-page website (`index.html`) hosted on GitHub Pages that reads and writes the database through Supabase's API. The website has no server of its own. The database's row-level security rules decide what each visitor may do.

Live app: [[GitHub Pages link](https://henryjlp-git.github.io/MovieVault/)]

Project website: [[Google Sites link](https://sites.google.com/view/movievaultproject/product-overview-instruction?authuser=0)]

## Features

### Implemented Features

- Import movies from the OMDb API into PostgreSQL, including runtime, release date, plot, poster, genres, and IMDb, Rotten Tomatoes, and Metacritic scores.
- Skip movies that have no poster or no plot during import.
- Browse movies as poster cards with search by title, a genre filter, and sorting by IMDb rating, Rotten Tomatoes score, Metacritic score, user rating, release date, runtime, or title.
- Load the full movie list in pages and show 120 cards at a time with a Show more button.
- Movie detail view with plot, ratings from every source, average user rating, and user reviews.
- Sign up and log in through Supabase Auth, with a public username profile created automatically by a database trigger.
- Post a review with a 1 to 10 star rating and text, limited to one review per user per movie.
- Review history: a user can update their rating and explain why. The original review is kept, and the update is shown on top of it.
- Watchlist and favorites lists for every user.
- Custom lists that users can create, fill, and make public.
- Friends: send, accept, decline, and remove friend requests, and see friends' recent reviews and public lists.
- Recommendations: a "You might also like" section on every movie, and a "For you" button based on favorites, high ratings, and friends' ratings.
- Database-enforced rules: primary and foreign keys, unique and check constraints, row-level security policies, and role grants.
- Demonstration SQL queries covering joins, aggregates, subqueries, views, transactions, constraints, and indexes.

### Current Limitations

- Sub-genres and "where to watch" are planned. The database has a `parent_genre_id` column and availability tables, but they are not populated and the website does not display them.
- Metacritic scores come from OMDb, which does not have a score for every movie, so some movies show no Metacritic badge.
- The website loads all movies into the browser and filters them there. A much larger dataset would need server-side search and paging.
- Friend requests need the exact username. There are no notifications.
- Users cannot edit or delete a review. They can add a rating update, which keeps the original.
- Usernames are publicly readable. Emails are not stored in the public tables.
- The OMDb free tier allows 1,000 requests per day, which limits how many movies can be imported at once.
- The application does not provide streaming availability or live data.

## Prerequisites

- Python 3.10 or newer, with pip and venv.
- A free Supabase account and project (hosted PostgreSQL).
- A free OMDb API key from [omdbapi.com](https://www.omdbapi.com/apikey.aspx). The key must be activated through the link OMDb emails you.
- Git and a GitHub account.
- A network that can reach the Supabase database. Direct connections need IPv6, so use the Session pooler address if the connection fails (see Troubleshooting).

The import script has been run on macOS. Other operating systems have not been independently tested.

## Setup and Running the Application

### 1. Clone the repository

```
git clone https://github.com/henryjlp-git/MovieVault.git
cd MovieVault
```

### 2. Create a Python virtual environment and install dependencies

macOS / Linux:

```
python3 -m venv venv
source venv/bin/activate
python -m pip install -r requirements.txt
```

Windows (PowerShell):

```
py -3 -m venv venv
.\venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

If `python` is not found on macOS, use `python3` for every command below. If pip reports `externally-managed-environment`, use the virtual environment above.

### 3. Create the Supabase project and build the database

1. Create a project at [supabase.com](https://supabase.com) and save the database password somewhere private.
2. Open **SQL Editor** and run the scripts below, each as its own query, in this order. When Supabase asks whether to enable Row Level Security for new tables, choose **Run and enable RLS**.

| Order | Script | What it does |
|---|---|---|
| 1 | `sql/01_create_tables.sql` | Creates the nine core tables, indexes, and foreign keys |
| 2 | `sql/02_constraints_and_security.sql` | Adds check constraints, the sign-up trigger, and row-level security policies |
| 3 | `sql/03_seed_data.sql` | Adds the IMDb and Rotten Tomatoes rating sources |
| 4 | The `CREATE VIEW movie_summary` section of `sql/06_demo_queries.sql` (query 13) | Creates the view the website reads |
| 5 | `sql/19_grant_api_access.sql` | Lets the website's roles read the tables and view |
| 6 | `sql/20_phase2_features.sql` | Adds review history, lists, friends, Metacritic, sub-genre and availability tables, and the updated view |
| 7 | `sql/21_recommendations.sql` | Adds the recommendation functions |

Run each script once. Each runs as a single unit, so if it fails nothing from that script is applied. The reset statements at the end of `01-05_setup_queries.sql` delete all data and should be used only on a failed setup.

3. Confirm all tables exist under the `public` schema in **Table Editor**.

### 4. Configure Python access

Copy `.env.example` to `.env` and fill in the values:

```
OMDB_API_KEY=your_omdb_key
DB_HOST=aws-0-us-west-1.pooler.supabase.com
DB_PORT=5432
DB_NAME=postgres
DB_USER=postgres.yourprojectref
DB_PASSWORD=your_database_password
```

In Supabase, click **Connect** at the top of the project page, choose **Session pooler**, and copy the host and user from there. The user must keep the `postgres.` prefix and your project ID. The password is the one you set when creating the project, and it can be reset under **Project Settings → Database**.

The password is passed to the database as a separate setting, so special characters need no encoding. If you ever build a full `postgresql://` connection string instead, percent-encode the password.

`.env` is listed in `.gitignore`. Never commit it.

### 5. Import the movies

The repository includes movie lists, one title per line. A year in parentheses avoids mix-ups with remakes, and an IMDb ID such as `tt0111161` also works. Lines starting with `#` are ignored.

| File | Contents |
|---|---|
| `movie_list.txt` | About 94 well-known movies (starter set) |
| `movie_list_2.txt` | About 363 more movies across genres and eras |
| `movie_list_3a.txt` | Movies from 2000 to 2012 |
| `movie_list_3b.txt` | Movies from 2013 to 2025 |

Run the starter list first:

```
python3 import_movies.py
```

Then add more, one list at a time:

```
python3 import_movies.py movie_list_2.txt
python3 import_movies.py movie_list_3a.txt
python3 import_movies.py movie_list_3b.txt
```

For each title, the script calls OMDb, cleans the values (for example, "142 min" becomes 142, "14 Oct 1994" becomes a date, "91%" becomes 91, and "N/A" becomes empty), and writes the movie, its genres, and its ratings. Each movie is saved in its own transaction, so a failed title rolls back without affecting the others. The inserts use `ON CONFLICT`, so the script can be re-run to refresh data without creating duplicates. Movies with no poster or plot are skipped and reported as `SKIPPED`. A summary at the end lists any title OMDb could not find. Add the year or the IMDb ID to that line and run it again.

Each title uses one OMDb request, so stay under 1,000 requests per day. If OMDb replies "Request limit reached", run the remaining list the next day.

To remove incomplete movies that were loaded before the skip rule existed, use `sql/23_remove_incomplete_movies.sql`. It counts them, lists them, and then deletes them. Review its second step before running the delete.

### 6. Verify the imported data

```sql
SELECT COUNT(*) FROM movies;
SELECT COUNT(*) FROM genres;
SELECT title, imdb_score, rt_score, meta_score FROM movie_summary ORDER BY title LIMIT 10;
```

Expected movie count: [your count after importing].

### 7. Configure and deploy the website

1. Open `index.html` and set the two values near the top of the script:

```
const SUPABASE_URL = 'https://yourprojectid.supabase.co';
const SUPABASE_ANON_KEY = 'your-anon-public-key';
```

Find both in Supabase under **Project Settings → API**. The URL must end at `.supabase.co`, with no trailing slash or extra path. Use the anon (or publishable) key. These two values are designed to be public. Never put the `service_role` key or the database password in the website.

2. Commit and push `index.html` to the `main` branch.
3. In the GitHub repository, open **Settings → Pages**, set **Source** to **Deploy from a branch**, choose `main` and `/ (root)`, and save. The site appears at `https://henryjlp-git.github.io/MovieVault/` after a minute or two.
4. In Supabase, open **Authentication → URL Configuration** and set **Site URL** to that address. While testing, you can turn off **Confirm email** under **Authentication → Providers → Email** to avoid waiting for confirmation emails.

To run the site locally, open `index.html` in a browser.

### 8. Try the features

1. Browse, search, filter by genre, and sort the list.
2. Sign up, log in, open a movie, and post a review.
3. Use **Update my rating** on your review. The new rating shows above the original.
4. Add a movie to your watchlist and favorites, then open **My lists**.
5. Create a custom list, make it public, and add movies from a movie page.
6. With a second account, send and accept a friend request from **Friends**, then post a review and check the friends' feed.
7. Click **For you** after favoriting a few movies.

## Demonstration Queries

`sql/06_demo_queries.sql` contains queries that demonstrate the course concepts on the real data. Run each section separately in the SQL Editor. Sections 16 and 17 are meant to produce errors, which show the transaction and constraints working.

| Query | Concept |
|---|---|
| 06 | SELECT, WHERE, ORDER BY |
| 07 | Three-table join |
| 08 | Many-to-many join, GROUP BY |
| 09 | Aggregate (COUNT) |
| 10 | Aggregate with HAVING |
| 11 | Subquery |
| 12 | Computed columns, same table joined twice |
| 13 | Creating a view |
| 14 | Querying a view |
| 15 | INSERT, UPDATE, DELETE |
| 16 | Transaction rollback |
| 17 | CHECK, UNIQUE, and FOREIGN KEY failures |
| 18 | Query plan with EXPLAIN ANALYZE |

Queries 15 to 17 need a test user. Create one in Supabase under **Authentication → Users → Add user**, with **Auto Confirm User** ticked.

## Database Design

The database is PostgreSQL, hosted on Supabase. The schema is defined by the scripts in `sql/`. The ER diagram is in `docs/er-diagram.png`, and its source is `movie_database_schema.dbml`, which can be pasted into [dbdiagram.io](https://dbdiagram.io).

### Core tables

| Table | Purpose |
|---|---|
| `movies` | One row per film: IMDb ID, title, release date, runtime, plot, poster |
| `genres` | Genre names, with an optional parent genre for sub-genres |
| `movie_genres` | Links movies and genres (many-to-many) |
| `people` | Directors, writers, and actors |
| `movie_credits` | Links people to movies with a role |
| `rating_sources` | IMDb, Rotten Tomatoes, and Metacritic, with each scale |
| `external_ratings` | One score per movie per source |
| `users` | Public profile (username) for each login |
| `reviews` | A user's star rating and text for a movie |

### Phase 2 tables

| Table | Purpose |
|---|---|
| `review_updates` | Rating updates that sit on top of an original review |
| `lists` | Watchlist, favorites, and custom lists, each public or private |
| `list_items` | Movies in a list |
| `friendships` | Friend requests and accepted friendships |
| `streaming_services` | Services where a movie may be watched (planned) |
| `movie_availability` | Which service offers which movie, by region (planned) |

### Views and functions

- `movie_summary` combines each movie's details, IMDb, Rotten Tomatoes, and Metacritic scores, average user rating, review count, and genres into one row. Each calculated column uses its own subquery, so counts are not multiplied by the number of genres or ratings.
- `review_current` returns each review with its latest rating, using a lateral join.
- `friend_feed` returns recent reviews from the logged-in user's accepted friends.
- `handle_new_user()` is a trigger function that creates a user's profile, watchlist, and favorites when they sign up.
- `similar_movies(movie_id, limit)` ranks other movies by fans who also rated them 8 or higher, then shared genres, then IMDb score.
- `recommend_for_me(limit)` suggests unseen movies based on the logged-in user's favorites, high ratings, and friends' ratings.

### Design choices

- **Normalization.** The schema is in third normal form. Genres and credits live in junction tables, and each name is stored once. Ratings are rows in `external_ratings` instead of one column per site, so adding a source needs one new row and no schema change. Emails are kept only in Supabase's private `auth.users` table.
- **Keys and constraints.** Every table has a primary key. `imdb_id` is unique but is not the primary key. Foreign keys use `ON DELETE CASCADE`. Check constraints require a positive runtime and a star rating from 1 to 10. A unique rule on `(user_id, movie_id)` allows one review per user per movie, and a partial unique index allows one watchlist and one favorites list per user.
- **Security.** The anon key is visible in the website, so protection lives in the database. Row-level security is on for every table. Everyone can read movies, ratings, and reviews. Only logged-in users can post, and only as themselves. Lists are visible to their owner, or to everyone if marked public. Friendships are visible only to the two people involved. Reviews and rating updates cannot be edited or deleted through the website.
- **Transactions.** The import script saves each movie in its own transaction, and `sql/06_demo_queries.sql` includes a rollback demonstration.

## Repository Files

| File | Purpose |
|---|---|
| `index.html` | The single-page website |
| `import_movies.py` | Loads movies from OMDb into PostgreSQL |
| `movie_list.txt`, `movie_list_2.txt`, `movie_list_3a.txt`, `movie_list_3b.txt` | Movie lists for the importer |
| `requirements.txt` | Python dependencies |
| `.env.example` | Template for the private `.env` file |
| `sql/01_create_tables.sql` | Core tables, indexes, and foreign keys |
| `sql/02_constraints_and_security.sql` | Constraints, sign-up trigger, and security policies |
| `sql/03_seed_data.sql` | Rating source seed data |
| `sql/06_demo_queries.sql` | Demonstration queries, including the `movie_summary` view |
| `sql/19_grant_api_access.sql` | Role grants for the website |
| `sql/20_phase2_features.sql` | Review history, lists, friends, Metacritic, and planned-feature tables |
| `sql/21_recommendations.sql` | Recommendation functions |
| `sql/23_remove_incomplete_movies.sql` | Finds and removes movies without a poster or plot |
| `movie_database_schema.dbml` | ER diagram source for dbdiagram.io |
| `docs/` | ER diagram image, screenshots, and the technical document |

## Troubleshooting

- **`python: command not found`:** use `python3`, or activate the virtual environment first.
- **`KeyError: 'OMDB_API_KEY'`:** the script cannot find `.env`. It must be named exactly `.env` and sit in the folder you run the command from.
- **`could not translate host name "db...supabase.co"`:** the direct database address needs IPv6, which some networks lack. Use the Session pooler host and user in `.env`, or try another network such as a phone hotspot. Also check that the Supabase project is not paused.
- **`Tenant or user not found`:** the pooler host or user is wrong. Copy both from the Connect panel, and keep the `postgres.` prefix on the user.
- **`password authentication failed`:** reset the database password under **Project Settings → Database**, and update `DB_PASSWORD`.
- **`relation "movies" does not exist`:** the first script did not finish. Check for text pasted into the editor that is not SQL, such as the Row Level Security warning, then run it again.
- **`type "credit_role" already exists`:** an earlier attempt partly ran. Use the reset statements in `01-05_setup_queries.sql` on an empty database, then run script 1 again.
- **`column "email" of relation "users" does not exist`:** the `users` table was created without an email column. This is expected, so do not drop it.
- **Website says "Invalid path specified in request URL":** the Supabase URL in `index.html` has a trailing slash or an extra path. It must be the base address only.
- **Website says "permission denied for view movie_summary":** run `sql/19_grant_api_access.sql`.
- **Movies do not appear, or a sort looks random:** check the browser console (F12), and confirm the view exists and the import has run. Metacritic sort needs the import re-run after script 6.
- **Sign-up says the username may be taken:** usernames must be unique.
- **Changes do not show on the live site:** GitHub Pages can take a minute or two. Hard-refresh with Cmd+Shift+R.
- **Git reports divergent branches on pull:** run `git config pull.rebase false`, then pull again.
- **A skipped or failed movie:** OMDb may not have the title or a poster. Add the year or IMDb ID to the line, or leave it out.

## Development Status

MovieVault has a PostgreSQL-backed data pipeline, a deployed website, and the features listed above. The Phase 1 draft was completed with the core schema, the import script, the demonstration queries, and the website with sign-up, search, and reviews. Phase 2 adds review history, watchlist and favorites, public lists, friends, recommendations, Metacritic, and a larger movie set. Sub-genres and "where to watch" remain planned.

Movies loaded: [1069]. Test accounts used: [4].

## Data Attribution

Movie details, posters, and the IMDb, Rotten Tomatoes, and Metacritic scores come from the [OMDb API](https://www.omdbapi.com/) and are subject to its terms of use. IMDb, Rotten Tomatoes, and Metacritic ratings belong to their respective owners. MovieVault is an educational project and is not affiliated with or endorsed by any of them. All reviews, ratings, lists, and accounts in the database were created by the team and testers for demonstration.

## License

[MIT License. Add a `LICENSE` file with the team's names in the copyright line.] The license covers this project's code only, not the OMDb data or the posters.

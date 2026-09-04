# sql/

MySQL schema, indexes, views, and seed data. This directory is the database itself. Docker and Terraform only host it.

## Role in the scale targets

Throughput and latency are won or lost here first.

- Every foreign key used in joins gets an index. Unindexed joins will miss the P95 budgets immediately.
- Read-heavy views (standings, player form, tournament results) must be cacheable: stable keys, no wide scans.
- Write path stays narrow: inserts into `MATCH`, `MATCH_MAP`, and the two stats tables. Avoid triggers that write to many tables per event.
- Seed data must be large enough that benchmark queries are not accidentally hitting a tiny in-memory working set. A 20-row demo will “pass” latency and prove nothing.

## Planned files (not created yet)

| File | Contents |
|---|---|
| `01_schema.sql` | `CREATE DATABASE`, tables, primary keys, foreign keys, check constraints |
| `02_indexes.sql` | Secondary indexes for the read paths below |
| `03_views.sql` | Reporting views used by benchmarks and as cache source queries |
| `04_seed.sql` | Deterministic sample data across all tables |

Apply order is numeric. All files target MySQL 8, InnoDB, `utf8mb4_0900_ai_ci`.

## Schema (from Excalidraw, plus one addition)

### Reference

| Table | Purpose | Notes |
|---|---|---|
| `GAME` | Title (Valorant, League, …) | Small, cached |
| `SEASON` | Competitive season | FK to `GAME` optional if seasons are global; prefer per-game |
| `ORGANIZATION` | Club / org | Parent of teams |
| `TEAM` | Roster brand under an org | FK `organization_id` |
| `PLAYER` | Person | Independent of team; membership is temporal |
| `MAP` | Playable map | FK `game_id` |

### Events

| Table | Purpose | Notes |
|---|---|---|
| `TOURNAMENT` | Event | FK `game_id`, `season_id` |
| `MATCH` | Series or single match | FK `tournament_id` |
| `AWARD` | Award definition at a tournament | FK `tournament_id` |

### Junctions

| Table | Purpose | Keys |
|---|---|---|
| `TOURNAMENT_TEAM` | Who entered | (`tournament_id`, `team_id`) |
| `TOURNAMENT_PLACEMENT` | Final standing + prize | (`tournament_id`, `team_id`) |
| `PLAYER_TEAM` | Roster history | (`player_id`, `team_id`, `start_date`) |
| `MATCH_MAP` | Maps played in a match | (`match_id`, `map_id`, `map_order`) |
| `MATCH_TEAM` | Who played the match | (`match_id`, `team_id`) — **added; not on the Excalidraw** |
| `PLAYER_AWARD` | Who won an award | (`award_id`, `player_id`) |

`MATCH_TEAM` exists so “who played whom” does not depend on stats rows being written.

### Facts (hot write + hot read)

| Table | Grain | Grows with |
|---|---|---|
| `PLAYER_MATCH_STATS` | one row per player per match | matches × roster size |
| `TEAM_MATCH_STATS` | one row per team per match | matches × teams in match |

These two tables, plus `MATCH` and `MATCH_MAP`, are the write bottleneck at 1k–10k writes/s.

## Attribute rules (until game-specific columns are chosen)

Every table gets:

- `id` `BIGINT UNSIGNED AUTO_INCREMENT` primary key, except junctions that use a composite primary key
- `created_at` / `updated_at` `DATETIME(3)` where useful for ops, not for gameplay
- Foreign keys with `ON DELETE RESTRICT` on reference data, `ON DELETE CASCADE` only on pure children (stats, junction rows)

Placeholder stat columns until a title is chosen:

- Player: `kills`, `deaths`, `assists`, plus a nullable `rating` decimal
- Team: `score`, `won` (boolean / tinyint)

Do not invent title-specific columns (ACS, ADR, CS, vision score) until that title is locked.

## Indexes required for the SLOs

Minimum secondary indexes (exact names later):

- `MATCH (tournament_id, played_at)`
- `MATCH_MAP (match_id)`, `MATCH_MAP (map_id)`
- `PLAYER_MATCH_STATS (player_id, match_id)` unique, plus `(match_id)`
- `TEAM_MATCH_STATS (team_id, match_id)` unique, plus `(match_id)`
- `PLAYER_TEAM (team_id, start_date)`, `PLAYER_TEAM (player_id, start_date)`
- `TOURNAMENT (game_id, season_id)`
- `TOURNAMENT_PLACEMENT (tournament_id, placement)`

If a benchmark query uses a filter that is not in this list, add an index rather than widening the query.

## Views (cache sources)

| View | Question | Cache key |
|---|---|---|
| `v_tournament_standings` | placements + team names | `tournament:{id}:standings` |
| `v_player_match_averages` | player averages in a season | `player:{id}:season:{id}` |
| `v_team_form` | last N matches for a team | `team:{id}:form` |
| `v_match_scoreboard` | players + teams for one match | `match:{id}:scoreboard` |

Views are read models. They are not write targets. Benchmarks hit the views (or the SQL behind them) to represent a cache miss.

## Seed requirements

Seed enough data that indexes matter:

- ≥ 2 games, ≥ 2 seasons
- ≥ 20 organizations, ≥ 40 teams, ≥ 200 players
- ≥ 8 tournaments, ≥ 400 matches
- Stats rows for every player in every match they played

Use fixed IDs / deterministic names so benchmark scripts can address known keys.

## Out of scope here

- Users, auth, sessions
- Partitioning (note only: long-term may partition stats by `season_id` if a single table becomes the write limit)
- Stored procedures for business logic

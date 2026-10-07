# sql/

MySQL schema, indexes, and seed data. This directory is the database itself. Docker and Terraform only host it.

**Source of truth for the data model:** `esports_schema.sql`.

## Role in the scale targets

Throughput and latency are won or lost here first.

- Every foreign key used in joins gets an index. Unindexed joins will miss the P95 budgets immediately.
- Read queries (standings, scoreboard, player averages, team form) must stay point lookups or small indexed joins. No saved views. Wide scans miss the P95 budgets.
- Write path stays narrow: inserts into `` `MATCH` ``, `MATCH_TEAM`, `MATCH_MAP`, `PLAYER_MAP_STATS` (plus optional game-specific extension row), and `TEAM_MATCH_STATS`. Avoid triggers that write to many tables per event.
- Seed data must be large enough that benchmark queries are not accidentally hitting a tiny in-memory working set. A 20-row demo will “pass” latency and prove nothing.

## Files

| File | Status | Contents |
|---|---|---|
| `esports_schema.sql` | **exists** | `CREATE DATABASE esports_db`, all tables, FKs, checks, secondary indexes, initial `GAME` rows (VALORANT, Rainbow Six Siege, Counter-Strike 2) |
| `generate_mock_data.py` | **exists** | Writes `seed.sql` with `random.seed(4560)` |
| `seed.sql` | **exists** | Deterministic mock rows. Docker primary init mounts it after the schema |

Apply order when Docker boots: `esports_schema.sql`, then `seed.sql`. Engine: MySQL 8, InnoDB, `utf8mb4_0900_ai_ci`. Database name: **`esports_db`**. There is no `views.sql`. sysbench and bench-app query these tables directly.

## Schema (matches `esports_schema.sql`)

Games locked for this project: **VALORANT**, **Rainbow Six Siege**, **Counter-Strike 2**.

### Reference

| Table | Purpose | Notes |
|---|---|---|
| `GAME` | Title | Seeded with the three games above |
| `MAP` | Playable map | FK `game_id`; unique `(game_id, map_name)` |
| `ORGANIZATION` | Club / org | May operate teams in multiple games |
| `TEAM` | Roster brand | FK `organization_id` (nullable), FK `game_id` (required); unique `(game_id, team_name)` |
| `PLAYER` | Person | Independent of team; membership is temporal via `PLAYER_TEAM` |
| `SEASON` | Competitive season | FK `game_id`; unique `(game_id, season_name)` |
| `AWARD` | Award definition | Standalone catalog; tournament link is on `PLAYER_AWARD` |

### Events

| Table | Purpose | Notes |
|---|---|---|
| `TOURNAMENT` | Event | FK `game_id`, optional FK `season_id` |
| `` `MATCH` `` | Series / match | FK `tournament_id`; teams via `MATCH_TEAM` (not team1/team2 columns) |

### Junctions

| Table | Purpose | Keys |
|---|---|---|
| `PLAYER_TEAM` | Roster history | (`player_id`, `team_id`, `join_date`); optional `leave_date`, `player_role` |
| `TOURNAMENT_TEAM` | Who entered + placement/prize | (`tournament_id`, `team_id`); `placement`, `prize_money` |
| `TOURNAMENT_PLAYER` | Who actually played, for which team | (`tournament_id`, `player_id`); also FK `team_id` |
| `MATCH_TEAM` | Who played the match | (`match_id`, `team_id`); `maps_won`, `result` ∈ {WIN, LOSS, DRAW} |
| `MATCH_MAP` | Maps played in a match | PK `match_map_id`; unique `(match_id, map_number)`; FKs to `MATCH`, `MAP`, optional `winner_team_id` |
| `PLAYER_AWARD` | Who won an award | PK `player_award_id`; FKs to `PLAYER`, `AWARD`, optional `TOURNAMENT` |

`MATCH_TEAM` exists so “who played whom” does not depend on stats rows being written. Placement lives on **`TOURNAMENT_TEAM`**, not a separate placement table.

### Facts (hot write + hot read)

| Table | Grain | Notes |
|---|---|---|
| `PLAYER_MAP_STATS` | one row per player per **map** | Common kills/deaths/assists/headshots/damage; unique `(match_map_id, player_id)` |
| `VALORANT_PLAYER_STATS` | 1:1 extension of `PLAYER_MAP_STATS` | first_kills, first_deaths, plants, defuses, ACS; `ON DELETE CASCADE` |
| `R6_PLAYER_STATS` | 1:1 extension of `PLAYER_MAP_STATS` | entry_kills/deaths, plants, disables, clutches; `ON DELETE CASCADE` |
| `CS2_PLAYER_STATS` | 1:1 extension of `PLAYER_MAP_STATS` | first_kills/deaths, KAST %, rating; `ON DELETE CASCADE` |
| `TEAM_MATCH_STATS` | one row per team per match | Aggregate kills/deaths/assists for the match |

Player stats hang off **`MATCH_MAP`**, not `` `MATCH` ``. Game-specific tables share the same PK/FK as `PLAYER_MAP_STATS.player_map_stats_id`.

Write bottleneck at 1k–10k writes/s: `` `MATCH` ``, `MATCH_TEAM`, `MATCH_MAP`, `PLAYER_MAP_STATS` (+ one extension row), `TEAM_MATCH_STATS`.

### Attribute conventions (as implemented)

- Surrogate keys are named `*_id` (`INT UNSIGNED` or `BIGINT UNSIGNED` for high-volume stats/awards), not a generic `id` column.
- Junctions use composite primary keys where natural.
- No `created_at` / `updated_at` columns in the current schema.
- FK deletes default to RESTRICT; game-specific stats use `ON DELETE CASCADE` from `PLAYER_MAP_STATS`.

## Indexes (already in `esports_schema.sql`)

| Index | On |
|---|---|
| `idx_team_organization` | `TEAM(organization_id)` |
| `idx_player_team_team` | `PLAYER_TEAM(team_id)` |
| `idx_tournament_game` | `TOURNAMENT(game_id)` |
| `idx_tournament_season` | `TOURNAMENT(season_id)` |
| `idx_tournament_player_team` | `TOURNAMENT_PLAYER(team_id)` |
| `idx_match_tournament` | `` `MATCH`(tournament_id) `` |
| `idx_match_date` | `` `MATCH`(match_date) `` |
| `idx_match_team_team` | `MATCH_TEAM(team_id)` |
| `idx_match_map_map` | `MATCH_MAP(map_id)` |
| `idx_player_map_stats_player` | `PLAYER_MAP_STATS(player_id)` |
| `idx_player_map_stats_team` | `PLAYER_MAP_STATS(team_id)` |

If a benchmark query uses a filter that is not covered (including unique/PK paths), add an index rather than widening the query. The match-list filter uses `` `MATCH`(tournament_id, match_date) ``; add that composite if the existing single-column indexes are not enough.

## Read queries (cache sources)

No views. bench-app and sysbench run these `SELECT`s against seeded tables. Cache keys stay the same.

| Question | Tables | Cache key |
|---|---|---|
| Tournament standings | `TOURNAMENT_TEAM` joined to `TEAM` on `tournament_id`, ordered by `placement` | `tournament:{id}:standings` |
| Match scoreboard | `MATCH_TEAM` + `TEAM`, `MATCH_MAP` + `MAP`, `PLAYER_MAP_STATS` + `PLAYER` for one `match_id` | `match:{id}:scoreboard` |
| Player season averages | `AVG` of kills/deaths/assists in `PLAYER_MAP_STATS`, joined through `MATCH_MAP` → `` `MATCH` `` → `TOURNAMENT` where `player_id` and `season_id` match | `player:{id}:season:{id}` |
| Team recent form | `MATCH_TEAM` joined to `` `MATCH` `` for one `team_id`, latest `match_date` first, limited to the last N rows | `team:{id}:form` |
| Matches in a date window | `` `MATCH` `` filtered by `tournament_id` and `match_date` | none (forced miss) |

These are read models only. Writes still `INSERT` into `` `MATCH` ``, `MATCH_TEAM`, `MATCH_MAP`, `PLAYER_MAP_STATS` (plus the matching game-specific row), and `TEAM_MATCH_STATS`.

## Seed (what `generate_mock_data.py` writes)

`esports_schema.sql` inserts the three games. `seed.sql` then inserts:

- 6 maps per game
- 8 organizations and 8 teams per game (24 teams)
- 5 players per team (120 players) plus `PLAYER_TEAM` rows
- 2 seasons per game, 2 tournaments per season (12 tournaments)
- 4 matches per tournament (48 matches), each with 2 maps, map stats, and team match stats
- 3 awards and one `PLAYER_AWARD` per tournament

IDs are deterministic (`random.seed(4560)`), so benchmark scripts can use fixed keys such as team 1 and tournament 1.

## Out of scope here

- Users, auth, sessions
- Partitioning (note only: long-term may partition map stats by season or match date if a single table becomes the write limit)
- Stored procedures for business logic

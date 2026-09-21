# sql/

MySQL schema, indexes, views, and seed data. This directory is the database itself. Docker and Terraform only host it.

**Source of truth for the data model:** `esports_schema.sql`.

## Role in the scale targets

Throughput and latency are won or lost here first.

- Every foreign key used in joins gets an index. Unindexed joins will miss the P95 budgets immediately.
- Read-heavy views (standings, player form, tournament results) must be cacheable: stable keys, no wide scans.
- Write path stays narrow: inserts into `` `MATCH` ``, `MATCH_TEAM`, `MATCH_MAP`, `PLAYER_MAP_STATS` (plus optional game-specific extension row), and `TEAM_MATCH_STATS`. Avoid triggers that write to many tables per event.
- Seed data must be large enough that benchmark queries are not accidentally hitting a tiny in-memory working set. A 20-row demo will “pass” latency and prove nothing.

## Files

| File | Status | Contents |
|---|---|---|
| `esports_schema.sql` | **exists** | `CREATE DATABASE esports_db`, all tables, FKs, checks, secondary indexes, initial `GAME` rows (VALORANT, Rainbow Six Siege, Counter-Strike 2) |
| `views.sql` | planned | Reporting views used by benchmarks and as cache source queries |
| `seed.sql` | planned | Deterministic sample data large enough for SLO benchmarks |

Apply order when Docker boots: `esports_schema.sql`, then `views.sql`, then `seed.sql`. Engine: MySQL 8, InnoDB, `utf8mb4_0900_ai_ci`. Database name: **`esports_db`**.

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

If a benchmark query uses a filter that is not covered (including unique/PK paths), add an index rather than widening the query. Likely additions when `views.sql` lands: composite `(tournament_id, match_date)` on `` `MATCH` `` if standings/date filters need it; covering indexes for view joins.

## Views (planned in `views.sql` — cache sources)

| View | Question | Cache key |
|---|---|---|
| `v_tournament_standings` | `TOURNAMENT_TEAM` placement + team names | `tournament:{id}:standings` |
| `v_player_season_averages` | player averages in a season (from `PLAYER_MAP_STATS` via match → tournament → season) | `player:{id}:season:{id}` |
| `v_team_form` | last N matches for a team (via `MATCH_TEAM`) | `team:{id}:form` |
| `v_match_scoreboard` | teams + players/stats for one match (via `MATCH_TEAM` / `MATCH_MAP` / `PLAYER_MAP_STATS`) | `match:{id}:scoreboard` |

Views are read models. They are not write targets. sysbench hits them as SQL. bench-app hits them on a Redis miss.

## Seed requirements

`esports_schema.sql` already inserts the three games. `seed.sql` must add enough volume that indexes matter:

- ≥ 2 seasons per game (or mixed coverage across the three titles)
- ≥ 20 organizations, ≥ 40 teams, ≥ 200 players
- ≥ 8 tournaments, ≥ 400 matches
- `MATCH_MAP` + `PLAYER_MAP_STATS` (+ correct game-specific extension) for played maps
- `TEAM_MATCH_STATS` / `MATCH_TEAM` for every participating team

Use fixed IDs / deterministic names so benchmark scripts can address known keys.

## Out of scope here

- Users, auth, sessions
- Partitioning (note only: long-term may partition map stats by season or match date if a single table becomes the write limit)
- Stored procedures for business logic

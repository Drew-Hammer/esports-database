-- ============================================================
-- Esports Database Schema
-- Games: VALORANT, Rainbow Six Siege, Counter-Strike 2
-- DBMS: MySQL 8+
-- Storage Engine: InnoDB
-- Character Set: utf8mb4
-- ============================================================

DROP DATABASE IF EXISTS esports_db;

CREATE DATABASE esports_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE esports_db;

-- ============================================================
-- 1. GAME
-- ============================================================
CREATE TABLE GAME (
    game_id INT UNSIGNED AUTO_INCREMENT,
    game_name VARCHAR(100) NOT NULL,
    developer VARCHAR(100),
    release_date DATE,

    CONSTRAINT pk_game PRIMARY KEY (game_id),
    CONSTRAINT uq_game_name UNIQUE (game_name)
) ENGINE=InnoDB;

-- ============================================================
-- 2. MAP
-- Each map belongs to one game.
-- ============================================================
CREATE TABLE MAP (
    map_id INT UNSIGNED AUTO_INCREMENT,
    game_id INT UNSIGNED NOT NULL,
    map_name VARCHAR(100) NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT pk_map PRIMARY KEY (map_id),
    CONSTRAINT fk_map_game
        FOREIGN KEY (game_id) REFERENCES GAME(game_id),
    CONSTRAINT uq_map_game_name UNIQUE (game_id, map_name)
) ENGINE=InnoDB;

-- ============================================================
-- 3. ORGANIZATION
-- An organization may operate teams in multiple games.
-- ============================================================
CREATE TABLE ORGANIZATION (
    organization_id INT UNSIGNED AUTO_INCREMENT,
    organization_name VARCHAR(100) NOT NULL,
    country VARCHAR(100),
    founded_date DATE,
    website VARCHAR(255),

    CONSTRAINT pk_organization PRIMARY KEY (organization_id),
    CONSTRAINT uq_organization_name UNIQUE (organization_name)
) ENGINE=InnoDB;

-- ============================================================
-- 4. TEAM
-- A team belongs to a game and may belong to an organization.
-- ============================================================
CREATE TABLE TEAM (
    team_id INT UNSIGNED AUTO_INCREMENT,
    organization_id INT UNSIGNED,
    game_id INT UNSIGNED NOT NULL,
    team_name VARCHAR(100) NOT NULL,
    region VARCHAR(50),

    CONSTRAINT pk_team PRIMARY KEY (team_id),
    CONSTRAINT fk_team_organization
        FOREIGN KEY (organization_id) REFERENCES ORGANIZATION(organization_id),
    CONSTRAINT fk_team_game
        FOREIGN KEY (game_id) REFERENCES GAME(game_id),
    CONSTRAINT uq_team_game UNIQUE (game_id, team_name)
) ENGINE=InnoDB;

-- ============================================================
-- 5. PLAYER
-- Team membership is stored in PLAYER_TEAM so history is kept.
-- ============================================================
CREATE TABLE PLAYER (
    player_id INT UNSIGNED AUTO_INCREMENT,
    username VARCHAR(100) NOT NULL,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    country VARCHAR(100),
    birth_date DATE,

    CONSTRAINT pk_player PRIMARY KEY (player_id),
    CONSTRAINT uq_player_username UNIQUE (username)
) ENGINE=InnoDB;

-- ============================================================
-- 6. PLAYER_TEAM
-- Junction table that preserves roster history.
-- ============================================================
CREATE TABLE PLAYER_TEAM (
    player_id INT UNSIGNED NOT NULL,
    team_id INT UNSIGNED NOT NULL,
    join_date DATE NOT NULL,
    leave_date DATE,
    player_role VARCHAR(50),

    CONSTRAINT pk_player_team
        PRIMARY KEY (player_id, team_id, join_date),
    CONSTRAINT fk_player_team_player
        FOREIGN KEY (player_id) REFERENCES PLAYER(player_id),
    CONSTRAINT fk_player_team_team
        FOREIGN KEY (team_id) REFERENCES TEAM(team_id),
    CONSTRAINT chk_player_team_dates
        CHECK (leave_date IS NULL OR leave_date >= join_date)
) ENGINE=InnoDB;

-- ============================================================
-- 7. SEASON
-- ============================================================
CREATE TABLE SEASON (
    season_id INT UNSIGNED AUTO_INCREMENT,
    game_id INT UNSIGNED NOT NULL,
    season_name VARCHAR(100) NOT NULL,
    start_date DATE,
    end_date DATE,

    CONSTRAINT pk_season PRIMARY KEY (season_id),
    CONSTRAINT fk_season_game
        FOREIGN KEY (game_id) REFERENCES GAME(game_id),
    CONSTRAINT uq_season_game_name UNIQUE (game_id, season_name),
    CONSTRAINT chk_season_dates
        CHECK (end_date IS NULL OR start_date IS NULL OR end_date >= start_date)
) ENGINE=InnoDB;

-- ============================================================
-- 8. TOURNAMENT
-- game_id is stored explicitly so the tournament's game is clear.
-- ============================================================
CREATE TABLE TOURNAMENT (
    tournament_id INT UNSIGNED AUTO_INCREMENT,
    game_id INT UNSIGNED NOT NULL,
    season_id INT UNSIGNED,
    tournament_name VARCHAR(150) NOT NULL,
    tournament_type VARCHAR(50),
    location VARCHAR(150),
    start_date DATE,
    end_date DATE,
    prize_pool DECIMAL(15,2),

    CONSTRAINT pk_tournament PRIMARY KEY (tournament_id),
    CONSTRAINT fk_tournament_game
        FOREIGN KEY (game_id) REFERENCES GAME(game_id),
    CONSTRAINT fk_tournament_season
        FOREIGN KEY (season_id) REFERENCES SEASON(season_id),
    CONSTRAINT chk_tournament_dates
        CHECK (end_date IS NULL OR start_date IS NULL OR end_date >= start_date),
    CONSTRAINT chk_tournament_prize
        CHECK (prize_pool IS NULL OR prize_pool >= 0)
) ENGINE=InnoDB;

-- ============================================================
-- 9. TOURNAMENT_TEAM
-- Teams participating in a tournament.
-- ============================================================
CREATE TABLE TOURNAMENT_TEAM (
    tournament_id INT UNSIGNED NOT NULL,
    team_id INT UNSIGNED NOT NULL,
    placement INT UNSIGNED,
    prize_money DECIMAL(15,2),

    CONSTRAINT pk_tournament_team
        PRIMARY KEY (tournament_id, team_id),
    CONSTRAINT fk_tournament_team_tournament
        FOREIGN KEY (tournament_id) REFERENCES TOURNAMENT(tournament_id),
    CONSTRAINT fk_tournament_team_team
        FOREIGN KEY (team_id) REFERENCES TEAM(team_id),
    CONSTRAINT chk_tournament_team_placement
        CHECK (placement IS NULL OR placement >= 1),
    CONSTRAINT chk_tournament_team_prize
        CHECK (prize_money IS NULL OR prize_money >= 0)
) ENGINE=InnoDB;

-- ============================================================
-- 10. TOURNAMENT_PLAYER
-- Records which players actually participated and for which team.
-- ============================================================
CREATE TABLE TOURNAMENT_PLAYER (
    tournament_id INT UNSIGNED NOT NULL,
    player_id INT UNSIGNED NOT NULL,
    team_id INT UNSIGNED NOT NULL,

    CONSTRAINT pk_tournament_player
        PRIMARY KEY (tournament_id, player_id),
    CONSTRAINT fk_tournament_player_tournament
        FOREIGN KEY (tournament_id) REFERENCES TOURNAMENT(tournament_id),
    CONSTRAINT fk_tournament_player_player
        FOREIGN KEY (player_id) REFERENCES PLAYER(player_id),
    CONSTRAINT fk_tournament_player_team
        FOREIGN KEY (team_id) REFERENCES TEAM(team_id)
) ENGINE=InnoDB;

-- ============================================================
-- 11. MATCH
-- Teams are related through MATCH_TEAM rather than team1/team2.
-- ============================================================
CREATE TABLE `MATCH` (
    match_id INT UNSIGNED AUTO_INCREMENT,
    tournament_id INT UNSIGNED NOT NULL,
    match_date DATETIME,
    match_round VARCHAR(50),
    best_of TINYINT UNSIGNED,
    status VARCHAR(30),

    CONSTRAINT pk_match PRIMARY KEY (match_id),
    CONSTRAINT fk_match_tournament
        FOREIGN KEY (tournament_id) REFERENCES TOURNAMENT(tournament_id),
    CONSTRAINT chk_match_best_of
        CHECK (best_of IS NULL OR best_of >= 1)
) ENGINE=InnoDB;

-- ============================================================
-- 12. MATCH_TEAM
-- Junction table for teams participating in a match.
-- ============================================================
CREATE TABLE MATCH_TEAM (
    match_id INT UNSIGNED NOT NULL,
    team_id INT UNSIGNED NOT NULL,
    maps_won TINYINT UNSIGNED NOT NULL DEFAULT 0,
    result VARCHAR(10),

    CONSTRAINT pk_match_team
        PRIMARY KEY (match_id, team_id),
    CONSTRAINT fk_match_team_match
        FOREIGN KEY (match_id) REFERENCES `MATCH`(match_id),
    CONSTRAINT fk_match_team_team
        FOREIGN KEY (team_id) REFERENCES TEAM(team_id),
    CONSTRAINT chk_match_team_result
        CHECK (result IS NULL OR result IN ('WIN', 'LOSS', 'DRAW'))
) ENGINE=InnoDB;

-- ============================================================
-- 13. MATCH_MAP
-- One match can contain multiple maps.
-- ============================================================
CREATE TABLE MATCH_MAP (
    match_map_id INT UNSIGNED AUTO_INCREMENT,
    match_id INT UNSIGNED NOT NULL,
    map_id INT UNSIGNED NOT NULL,
    map_number TINYINT UNSIGNED NOT NULL,
    winner_team_id INT UNSIGNED,
    team1_score INT UNSIGNED,
    team2_score INT UNSIGNED,

    CONSTRAINT pk_match_map PRIMARY KEY (match_map_id),
    CONSTRAINT fk_match_map_match
        FOREIGN KEY (match_id) REFERENCES `MATCH`(match_id),
    CONSTRAINT fk_match_map_map
        FOREIGN KEY (map_id) REFERENCES MAP(map_id),
    CONSTRAINT fk_match_map_winner
        FOREIGN KEY (winner_team_id) REFERENCES TEAM(team_id),
    CONSTRAINT uq_match_map_number UNIQUE (match_id, map_number),
    CONSTRAINT chk_match_map_number CHECK (map_number >= 1)
) ENGINE=InnoDB;

-- ============================================================
-- 14. PLAYER_MAP_STATS
-- Common statistics shared by all three games.
-- One player has one common-stat row per played map.
-- ============================================================
CREATE TABLE PLAYER_MAP_STATS (
    player_map_stats_id BIGINT UNSIGNED AUTO_INCREMENT,
    match_map_id INT UNSIGNED NOT NULL,
    player_id INT UNSIGNED NOT NULL,
    team_id INT UNSIGNED NOT NULL,
    kills INT UNSIGNED NOT NULL DEFAULT 0,
    deaths INT UNSIGNED NOT NULL DEFAULT 0,
    assists INT UNSIGNED NOT NULL DEFAULT 0,
    headshots INT UNSIGNED NOT NULL DEFAULT 0,
    damage INT UNSIGNED,

    CONSTRAINT pk_player_map_stats PRIMARY KEY (player_map_stats_id),
    CONSTRAINT fk_player_map_stats_match_map
        FOREIGN KEY (match_map_id) REFERENCES MATCH_MAP(match_map_id),
    CONSTRAINT fk_player_map_stats_player
        FOREIGN KEY (player_id) REFERENCES PLAYER(player_id),
    CONSTRAINT fk_player_map_stats_team
        FOREIGN KEY (team_id) REFERENCES TEAM(team_id),
    CONSTRAINT uq_player_map_stats UNIQUE (match_map_id, player_id)
) ENGINE=InnoDB;

-- ============================================================
-- 15. VALORANT_PLAYER_STATS
-- Statistics specific to VALORANT.
-- ============================================================
CREATE TABLE VALORANT_PLAYER_STATS (
    player_map_stats_id BIGINT UNSIGNED NOT NULL,
    first_kills INT UNSIGNED NOT NULL DEFAULT 0,
    first_deaths INT UNSIGNED NOT NULL DEFAULT 0,
    plants INT UNSIGNED NOT NULL DEFAULT 0,
    defuses INT UNSIGNED NOT NULL DEFAULT 0,
    average_combat_score DECIMAL(7,2),

    CONSTRAINT pk_valorant_player_stats
        PRIMARY KEY (player_map_stats_id),
    CONSTRAINT fk_valorant_player_stats_common
        FOREIGN KEY (player_map_stats_id)
        REFERENCES PLAYER_MAP_STATS(player_map_stats_id)
        ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- 16. R6_PLAYER_STATS
-- Statistics specific to Rainbow Six Siege.
-- ============================================================
CREATE TABLE R6_PLAYER_STATS (
    player_map_stats_id BIGINT UNSIGNED NOT NULL,
    entry_kills INT UNSIGNED NOT NULL DEFAULT 0,
    entry_deaths INT UNSIGNED NOT NULL DEFAULT 0,
    plants INT UNSIGNED NOT NULL DEFAULT 0,
    disables INT UNSIGNED NOT NULL DEFAULT 0,
    clutches INT UNSIGNED NOT NULL DEFAULT 0,

    CONSTRAINT pk_r6_player_stats
        PRIMARY KEY (player_map_stats_id),
    CONSTRAINT fk_r6_player_stats_common
        FOREIGN KEY (player_map_stats_id)
        REFERENCES PLAYER_MAP_STATS(player_map_stats_id)
        ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- 17. CS2_PLAYER_STATS
-- Statistics specific to Counter-Strike 2.
-- ============================================================
CREATE TABLE CS2_PLAYER_STATS (
    player_map_stats_id BIGINT UNSIGNED NOT NULL,
    first_kills INT UNSIGNED NOT NULL DEFAULT 0,
    first_deaths INT UNSIGNED NOT NULL DEFAULT 0,
    kast_percentage DECIMAL(5,2),
    rating DECIMAL(5,2),

    CONSTRAINT pk_cs2_player_stats
        PRIMARY KEY (player_map_stats_id),
    CONSTRAINT fk_cs2_player_stats_common
        FOREIGN KEY (player_map_stats_id)
        REFERENCES PLAYER_MAP_STATS(player_map_stats_id)
        ON DELETE CASCADE,
    CONSTRAINT chk_cs2_kast
        CHECK (kast_percentage IS NULL OR
              (kast_percentage >= 0 AND kast_percentage <= 100))
) ENGINE=InnoDB;

-- ============================================================
-- 18. TEAM_MATCH_STATS
-- Overall statistics for a team in a match.
-- ============================================================
CREATE TABLE TEAM_MATCH_STATS (
    match_id INT UNSIGNED NOT NULL,
    team_id INT UNSIGNED NOT NULL,
    kills INT UNSIGNED NOT NULL DEFAULT 0,
    deaths INT UNSIGNED NOT NULL DEFAULT 0,
    assists INT UNSIGNED NOT NULL DEFAULT 0,

    CONSTRAINT pk_team_match_stats
        PRIMARY KEY (match_id, team_id),
    CONSTRAINT fk_team_match_stats_match
        FOREIGN KEY (match_id) REFERENCES `MATCH`(match_id),
    CONSTRAINT fk_team_match_stats_team
        FOREIGN KEY (team_id) REFERENCES TEAM(team_id)
) ENGINE=InnoDB;

-- ============================================================
-- 19. AWARD
-- ============================================================
CREATE TABLE AWARD (
    award_id INT UNSIGNED AUTO_INCREMENT,
    award_name VARCHAR(100) NOT NULL,
    description VARCHAR(500),

    CONSTRAINT pk_award PRIMARY KEY (award_id),
    CONSTRAINT uq_award_name UNIQUE (award_name)
) ENGINE=InnoDB;

-- ============================================================
-- 20. PLAYER_AWARD
-- Links awards to players and, optionally, tournaments.
-- ============================================================
CREATE TABLE PLAYER_AWARD (
    player_award_id BIGINT UNSIGNED AUTO_INCREMENT,
    player_id INT UNSIGNED NOT NULL,
    award_id INT UNSIGNED NOT NULL,
    tournament_id INT UNSIGNED,
    award_date DATE,

    CONSTRAINT pk_player_award PRIMARY KEY (player_award_id),
    CONSTRAINT fk_player_award_player
        FOREIGN KEY (player_id) REFERENCES PLAYER(player_id),
    CONSTRAINT fk_player_award_award
        FOREIGN KEY (award_id) REFERENCES AWARD(award_id),
    CONSTRAINT fk_player_award_tournament
        FOREIGN KEY (tournament_id) REFERENCES TOURNAMENT(tournament_id)
) ENGINE=InnoDB;

-- ============================================================
-- INDEXES
-- Foreign keys are commonly searched/joined, so these support
-- frequent tournament, match, team, and player lookups.
-- ============================================================
CREATE INDEX idx_team_organization
    ON TEAM(organization_id);

CREATE INDEX idx_player_team_team
    ON PLAYER_TEAM(team_id);

CREATE INDEX idx_tournament_game
    ON TOURNAMENT(game_id);

CREATE INDEX idx_tournament_season
    ON TOURNAMENT(season_id);

CREATE INDEX idx_tournament_player_team
    ON TOURNAMENT_PLAYER(team_id);

CREATE INDEX idx_match_tournament
    ON `MATCH`(tournament_id);

CREATE INDEX idx_match_date
    ON `MATCH`(match_date);

CREATE INDEX idx_match_team_team
    ON MATCH_TEAM(team_id);

CREATE INDEX idx_match_map_map
    ON MATCH_MAP(map_id);

CREATE INDEX idx_player_map_stats_player
    ON PLAYER_MAP_STATS(player_id);

CREATE INDEX idx_player_map_stats_team
    ON PLAYER_MAP_STATS(team_id);

-- ============================================================
-- INITIAL GAME DATA
-- ============================================================
INSERT INTO GAME (game_name, developer, release_date)
VALUES
    ('VALORANT', 'Riot Games', '2020-06-02'),
    ('Rainbow Six Siege', 'Ubisoft', '2015-12-01'),
    ('Counter-Strike 2', 'Valve', '2023-09-27');

-- ============================================================
-- END OF SCHEMA
-- ============================================================

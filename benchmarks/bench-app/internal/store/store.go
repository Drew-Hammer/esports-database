package store

import (
	"context"
	"database/sql"
	"encoding/json"
	"fmt"
	"time"

	"esports/bench-app/internal/cache"
)

type Store struct {
	db *sql.DB
}

func New(db *sql.DB) *Store {
	return &Store{db: db}
}

func (s *Store) Standings(ctx context.Context, tournamentID int) ([]byte, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT tt.placement, tt.prize_money, t.team_id, t.team_name
		FROM TOURNAMENT_TEAM tt
		JOIN TEAM t ON t.team_id = tt.team_id
		WHERE tt.tournament_id = ?
		ORDER BY tt.placement`, tournamentID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	type row struct {
		Placement  *int     `json:"placement"`
		PrizeMoney *float64 `json:"prize_money"`
		TeamID     int      `json:"team_id"`
		TeamName   string   `json:"team_name"`
	}
	out := []row{}
	for rows.Next() {
		var r row
		if err := rows.Scan(&r.Placement, &r.PrizeMoney, &r.TeamID, &r.TeamName); err != nil {
			return nil, err
		}
		out = append(out, r)
	}
	return json.Marshal(out)
}

func (s *Store) Scoreboard(ctx context.Context, matchID int) ([]byte, error) {
	teams, err := s.queryJSON(ctx, `
		SELECT mt.team_id, t.team_name, mt.maps_won, mt.result
		FROM MATCH_TEAM mt
		JOIN TEAM t ON t.team_id = mt.team_id
		WHERE mt.match_id = ?
		ORDER BY mt.team_id`, matchID)
	if err != nil {
		return nil, err
	}
	maps, err := s.queryJSON(ctx, `
		SELECT mm.map_number, mm.map_id, m.map_name, mm.winner_team_id, mm.team1_score, mm.team2_score
		FROM MATCH_MAP mm
		JOIN MAP m ON m.map_id = mm.map_id
		WHERE mm.match_id = ?
		ORDER BY mm.map_number`, matchID)
	if err != nil {
		return nil, err
	}
	players, err := s.queryJSON(ctx, `
		SELECT pms.player_id, p.username, pms.team_id, mm.map_number,
		       pms.kills, pms.deaths, pms.assists
		FROM PLAYER_MAP_STATS pms
		JOIN PLAYER p ON p.player_id = pms.player_id
		JOIN MATCH_MAP mm ON mm.match_map_id = pms.match_map_id
		WHERE mm.match_id = ?
		ORDER BY mm.map_number, pms.team_id, pms.player_id`, matchID)
	if err != nil {
		return nil, err
	}
	return json.Marshal(map[string]json.RawMessage{
		"teams":   teams,
		"maps":    maps,
		"players": players,
	})
}

func (s *Store) SeasonAverages(ctx context.Context, playerID, seasonID int) ([]byte, error) {
	var kills, deaths, assists sql.NullFloat64
	var maps int
	err := s.db.QueryRowContext(ctx, `
		SELECT AVG(pms.kills), AVG(pms.deaths), AVG(pms.assists), COUNT(*)
		FROM PLAYER_MAP_STATS pms
		JOIN MATCH_MAP mm ON mm.match_map_id = pms.match_map_id
		JOIN `+"`MATCH`"+` m ON m.match_id = mm.match_id
		JOIN TOURNAMENT t ON t.tournament_id = m.tournament_id
		WHERE pms.player_id = ? AND t.season_id = ?`, playerID, seasonID).Scan(&kills, &deaths, &assists, &maps)
	if err != nil {
		return nil, err
	}
	return json.Marshal(map[string]any{
		"player_id": playerID,
		"season_id": seasonID,
		"maps":      maps,
		"kills":     nullFloat(kills),
		"deaths":    nullFloat(deaths),
		"assists":   nullFloat(assists),
	})
}

func (s *Store) TeamForm(ctx context.Context, teamID int) ([]byte, error) {
	return s.queryJSON(ctx, `
		SELECT m.match_id, m.tournament_id, m.match_date, mt.maps_won, mt.result
		FROM MATCH_TEAM mt
		JOIN `+"`MATCH`"+` m ON m.match_id = mt.match_id
		WHERE mt.team_id = ?
		ORDER BY m.match_date DESC
		LIMIT ?`, teamID, cache.FormLimit)
}

func (s *Store) TournamentMatches(ctx context.Context, tournamentID int, from, to string) ([]byte, error) {
	return s.queryJSON(ctx, `
		SELECT match_id, match_date, match_round, best_of, status
		FROM `+"`MATCH`"+`
		WHERE tournament_id = ? AND match_date >= ? AND match_date < ?
		ORDER BY match_date`, tournamentID, from, to)
}

func (s *Store) ListGames(ctx context.Context) ([]byte, error) {
	return s.queryJSON(ctx, `
		SELECT game_id, game_name
		FROM GAME
		ORDER BY game_id`)
}

func (s *Store) ListSeasons(ctx context.Context, gameID int) ([]byte, error) {
	return s.queryJSON(ctx, `
		SELECT season_id, game_id, season_name, start_date, end_date
		FROM SEASON
		WHERE game_id = ?
		ORDER BY season_id`, gameID)
}

func (s *Store) ListTournaments(ctx context.Context, gameID int) ([]byte, error) {
	return s.queryJSON(ctx, `
		SELECT tournament_id, game_id, season_id, tournament_name, tournament_type,
		       location, start_date, end_date, prize_pool
		FROM TOURNAMENT
		WHERE game_id = ?
		ORDER BY tournament_id`, gameID)
}

func (s *Store) ListTeams(ctx context.Context, gameID int) ([]byte, error) {
	return s.queryJSON(ctx, `
		SELECT team_id, game_id, organization_id, team_name, region
		FROM TEAM
		WHERE game_id = ?
		ORDER BY team_id`, gameID)
}

func (s *Store) ListPlayers(ctx context.Context, gameID int) ([]byte, error) {
	return s.queryJSON(ctx, `
		SELECT p.player_id, p.username, p.first_name, p.last_name, p.country,
		       pt.team_id, t.team_name, pt.player_role
		FROM PLAYER p
		JOIN PLAYER_TEAM pt ON pt.player_id = p.player_id AND pt.leave_date IS NULL
		JOIN TEAM t ON t.team_id = pt.team_id
		WHERE t.game_id = ?
		ORDER BY t.team_id, p.player_id`, gameID)
}

func (s *Store) ListMatches(ctx context.Context, gameID int) ([]byte, error) {
	return s.queryJSON(ctx, `
		SELECT m.match_id, m.tournament_id, tr.tournament_name, m.match_date,
		       m.match_round, m.best_of, m.status
		FROM `+"`MATCH`"+` m
		JOIN TOURNAMENT tr ON tr.tournament_id = m.tournament_id
		WHERE tr.game_id = ?
		ORDER BY m.match_date DESC, m.match_id DESC`, gameID)
}

type player struct {
	id   int
	team int
}

type NewMatch struct {
	TournamentID int `json:"tournament_id"`
	TeamA        int `json:"team_a"`
	TeamB        int `json:"team_b"`
	MapID        int `json:"map_id"`
	WinnerTeamID int `json:"winner_team_id"`
}

type WriteResult struct {
	MatchID    int64
	SeasonID   int
	PlayerIDs  []int
	Invalidate []string
}

func (s *Store) InsertMatch(ctx context.Context, in NewMatch) (WriteResult, error) {
	if in.TeamA == in.TeamB || in.TeamA == 0 || in.TeamB == 0 || in.TournamentID == 0 || in.MapID == 0 {
		return WriteResult{}, fmt.Errorf("tournament_id, distinct team_a and team_b, and map_id are required")
	}
	if in.WinnerTeamID == 0 {
		in.WinnerTeamID = in.TeamA
	}
	if in.WinnerTeamID != in.TeamA && in.WinnerTeamID != in.TeamB {
		return WriteResult{}, fmt.Errorf("winner_team_id must be team_a or team_b")
	}

	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return WriteResult{}, err
	}
	defer tx.Rollback()

	var gameID, seasonID int
	err = tx.QueryRowContext(ctx, `SELECT game_id, season_id FROM TOURNAMENT WHERE tournament_id = ?`, in.TournamentID).Scan(&gameID, &seasonID)
	if err == sql.ErrNoRows {
		return WriteResult{}, fmt.Errorf("tournament %d not found", in.TournamentID)
	}
	if err != nil {
		return WriteResult{}, err
	}
	var mapGame int
	err = tx.QueryRowContext(ctx, `SELECT game_id FROM MAP WHERE map_id = ?`, in.MapID).Scan(&mapGame)
	if err != nil || mapGame != gameID {
		return WriteResult{}, fmt.Errorf("map %d is not in this tournament's game", in.MapID)
	}

	res, err := tx.ExecContext(ctx, `
		INSERT INTO `+"`MATCH`"+` (tournament_id, match_date, match_round, best_of, status)
		VALUES (?, ?, 'benchmark', 1, 'COMPLETED')`, in.TournamentID, time.Now().UTC())
	if err != nil {
		return WriteResult{}, err
	}
	matchID, err := res.LastInsertId()
	if err != nil {
		return WriteResult{}, err
	}

	loser := in.TeamB
	if in.WinnerTeamID == in.TeamB {
		loser = in.TeamA
	}
	if _, err := tx.ExecContext(ctx, `INSERT INTO MATCH_TEAM (match_id, team_id, maps_won, result) VALUES (?, ?, 1, 'WIN'), (?, ?, 0, 'LOSS')`, matchID, in.WinnerTeamID, matchID, loser); err != nil {
		return WriteResult{}, err
	}
	res, err = tx.ExecContext(ctx, `
		INSERT INTO MATCH_MAP (match_id, map_id, map_number, winner_team_id, team1_score, team2_score)
		VALUES (?, ?, 1, ?, 13, 7)`, matchID, in.MapID, in.WinnerTeamID)
	if err != nil {
		return WriteResult{}, err
	}
	mapRowID, err := res.LastInsertId()
	if err != nil {
		return WriteResult{}, err
	}

	rows, err := tx.QueryContext(ctx, `
		SELECT player_id, team_id FROM PLAYER_TEAM
		WHERE team_id IN (?, ?) AND leave_date IS NULL`, in.TeamA, in.TeamB)
	if err != nil {
		return WriteResult{}, err
	}
	var roster []player
	for rows.Next() {
		var p player
		if err := rows.Scan(&p.id, &p.team); err != nil {
			rows.Close()
			return WriteResult{}, err
		}
		roster = append(roster, p)
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return WriteResult{}, err
	}

	killsByTeam := map[int]int{}
	playerIDs := make([]int, 0, len(roster))
	for _, p := range roster {
		killsByTeam[p.team] += 10
		playerIDs = append(playerIDs, p.id)
		res, err := tx.ExecContext(ctx, `
			INSERT INTO PLAYER_MAP_STATS (match_map_id, player_id, team_id, kills, deaths, assists, headshots, damage)
			VALUES (?, ?, ?, 10, 8, 3, 4, 1500)`, mapRowID, p.id, p.team)
		if err != nil {
			return WriteResult{}, err
		}
		statID, err := res.LastInsertId()
		if err != nil {
			return WriteResult{}, err
		}
		if err := insertGameStats(ctx, tx, gameID, statID); err != nil {
			return WriteResult{}, err
		}
	}
	for _, teamID := range []int{in.TeamA, in.TeamB} {
		if _, err := tx.ExecContext(ctx, `
			INSERT INTO TEAM_MATCH_STATS (match_id, team_id, kills, deaths, assists)
			VALUES (?, ?, ?, ?, 0)`, matchID, teamID, killsByTeam[teamID], 8*countTeam(roster, teamID)); err != nil {
			return WriteResult{}, err
		}
	}
	if err := tx.Commit(); err != nil {
		return WriteResult{}, err
	}

	keys := []string{
		fmt.Sprintf("tournament:%d:standings", in.TournamentID),
		fmt.Sprintf("match:%d:scoreboard", matchID),
		fmt.Sprintf("team:%d:form", in.TeamA),
		fmt.Sprintf("team:%d:form", in.TeamB),
	}
	for _, id := range playerIDs {
		keys = append(keys, fmt.Sprintf("player:%d:season:%d", id, seasonID))
	}
	return WriteResult{MatchID: matchID, SeasonID: seasonID, PlayerIDs: playerIDs, Invalidate: keys}, nil
}

func insertGameStats(ctx context.Context, tx *sql.Tx, gameID int, statID int64) error {
	switch gameID {
	case 1:
		_, err := tx.ExecContext(ctx, `
			INSERT INTO VALORANT_PLAYER_STATS (player_map_stats_id, first_kills, first_deaths, plants, defuses, average_combat_score)
			VALUES (?, 1, 1, 0, 0, 200.00)`, statID)
		return err
	case 2:
		_, err := tx.ExecContext(ctx, `
			INSERT INTO R6_PLAYER_STATS (player_map_stats_id, entry_kills, entry_deaths, plants, disables, clutches)
			VALUES (?, 1, 1, 0, 0, 0)`, statID)
		return err
	default:
		_, err := tx.ExecContext(ctx, `
			INSERT INTO CS2_PLAYER_STATS (player_map_stats_id, first_kills, first_deaths, kast_percentage, rating)
			VALUES (?, 1, 1, 70.00, 1.00)`, statID)
		return err
	}
}

func countTeam(roster []player, team int) int {
	n := 0
	for _, p := range roster {
		if p.team == team {
			n++
		}
	}
	return n
}

func (s *Store) queryJSON(ctx context.Context, query string, args ...any) (json.RawMessage, error) {
	rows, err := s.db.QueryContext(ctx, query, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	cols, err := rows.Columns()
	if err != nil {
		return nil, err
	}
	out := []map[string]any{}
	for rows.Next() {
		vals := make([]any, len(cols))
		ptrs := make([]any, len(cols))
		for i := range vals {
			ptrs[i] = &vals[i]
		}
		if err := rows.Scan(ptrs...); err != nil {
			return nil, err
		}
		row := map[string]any{}
		for i, col := range cols {
			row[col] = normalize(vals[i])
		}
		out = append(out, row)
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}
	return json.Marshal(out)
}

func normalize(v any) any {
	switch t := v.(type) {
	case []byte:
		return string(t)
	case time.Time:
		return t.UTC().Format(time.RFC3339)
	default:
		return t
	}
}

func nullFloat(v sql.NullFloat64) any {
	if !v.Valid {
		return nil
	}
	return v.Float64
}

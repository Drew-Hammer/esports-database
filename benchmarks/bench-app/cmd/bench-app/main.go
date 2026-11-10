package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"os"
	"strconv"
	"time"

	"esports/bench-app/internal/cache"
	"esports/bench-app/internal/store"

	_ "github.com/go-sql-driver/mysql"
)

func main() {
	dsn := env("MYSQL_DSN", "esports:esportspass@tcp(127.0.0.1:6033)/esports_db?parseTime=true&multiStatements=false")
	db, err := sql.Open("mysql", dsn)
	if err != nil {
		log.Fatal(err)
	}
	db.SetMaxOpenConns(50)
	db.SetMaxIdleConns(25)
	db.SetConnMaxLifetime(5 * time.Minute)

	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if err := db.PingContext(ctx); err != nil {
		log.Fatal(err)
	}

	aside := cache.New(env("REDIS_ADDR", "127.0.0.1:6379"), env("REDIS_PASSWORD", ""), env("REDIS_CLUSTER", "") == "1")
	if err := aside.Ping(ctx); err != nil {
		log.Fatal(err)
	}

	app := &server{db: store.New(db), cache: aside}
	mux := http.NewServeMux()
	mux.HandleFunc("GET /games", app.games)
	mux.HandleFunc("GET /games/{id}/seasons", app.seasons)
	mux.HandleFunc("GET /games/{id}/tournaments", app.tournaments)
	mux.HandleFunc("GET /games/{id}/teams", app.teams)
	mux.HandleFunc("GET /games/{id}/players", app.players)
	mux.HandleFunc("GET /games/{id}/matches", app.gameMatches)
	mux.HandleFunc("GET /matches/{id}/scoreboard", app.scoreboard)
	mux.HandleFunc("GET /tournaments/{id}/standings", app.standings)
	mux.HandleFunc("GET /players/{id}/season/{sid}", app.season)
	mux.HandleFunc("GET /teams/{id}/form", app.form)
	mux.HandleFunc("GET /tournaments/{id}/matches", app.matches)
	mux.HandleFunc("POST /matches", app.createMatch)

	addr := env("HTTP_ADDR", ":8080")
	log.Printf("bench-app listening on %s", addr)
	log.Fatal(http.ListenAndServe(addr, mux))
}

type server struct {
	db    *store.Store
	cache *cache.Aside
}

func (s *server) games(w http.ResponseWriter, r *http.Request) {
	body, err := s.db.ListGames(r.Context())
	writeCached(w, body, "BYPASS", err)
}

func (s *server) seasons(w http.ResponseWriter, r *http.Request) {
	id, ok := pathInt(w, r.PathValue("id"))
	if !ok {
		return
	}
	body, err := s.db.ListSeasons(r.Context(), id)
	writeCached(w, body, "BYPASS", err)
}

func (s *server) tournaments(w http.ResponseWriter, r *http.Request) {
	id, ok := pathInt(w, r.PathValue("id"))
	if !ok {
		return
	}
	body, err := s.db.ListTournaments(r.Context(), id)
	writeCached(w, body, "BYPASS", err)
}

func (s *server) teams(w http.ResponseWriter, r *http.Request) {
	id, ok := pathInt(w, r.PathValue("id"))
	if !ok {
		return
	}
	body, err := s.db.ListTeams(r.Context(), id)
	writeCached(w, body, "BYPASS", err)
}

func (s *server) players(w http.ResponseWriter, r *http.Request) {
	id, ok := pathInt(w, r.PathValue("id"))
	if !ok {
		return
	}
	body, err := s.db.ListPlayers(r.Context(), id)
	writeCached(w, body, "BYPASS", err)
}

func (s *server) gameMatches(w http.ResponseWriter, r *http.Request) {
	id, ok := pathInt(w, r.PathValue("id"))
	if !ok {
		return
	}
	body, err := s.db.ListMatches(r.Context(), id)
	writeCached(w, body, "BYPASS", err)
}

func (s *server) standings(w http.ResponseWriter, r *http.Request) {
	id, ok := pathInt(w, r.PathValue("id"))
	if !ok {
		return
	}
	body, hit, err := s.cache.GetOrLoad(r.Context(), fmt.Sprintf("tournament:%d:standings", id), cache.StandingsTTL, func(ctx context.Context) ([]byte, error) {
		return s.db.Standings(ctx, id)
	})
	writeCached(w, body, hitLabel(hit), err)
}

func (s *server) scoreboard(w http.ResponseWriter, r *http.Request) {
	id, ok := pathInt(w, r.PathValue("id"))
	if !ok {
		return
	}
	body, hit, err := s.cache.GetOrLoad(r.Context(), fmt.Sprintf("match:%d:scoreboard", id), cache.ScoreboardTTL, func(ctx context.Context) ([]byte, error) {
		return s.db.Scoreboard(ctx, id)
	})
	writeCached(w, body, hitLabel(hit), err)
}

func (s *server) season(w http.ResponseWriter, r *http.Request) {
	id, ok := pathInt(w, r.PathValue("id"))
	if !ok {
		return
	}
	sid, ok := pathInt(w, r.PathValue("sid"))
	if !ok {
		return
	}
	body, hit, err := s.cache.GetOrLoad(r.Context(), fmt.Sprintf("player:%d:season:%d", id, sid), cache.SeasonTTL, func(ctx context.Context) ([]byte, error) {
		return s.db.SeasonAverages(ctx, id, sid)
	})
	writeCached(w, body, hitLabel(hit), err)
}

func (s *server) form(w http.ResponseWriter, r *http.Request) {
	id, ok := pathInt(w, r.PathValue("id"))
	if !ok {
		return
	}
	body, hit, err := s.cache.GetOrLoad(r.Context(), fmt.Sprintf("team:%d:form", id), cache.FormTTL, func(ctx context.Context) ([]byte, error) {
		return s.db.TeamForm(ctx, id)
	})
	writeCached(w, body, hitLabel(hit), err)
}

func (s *server) matches(w http.ResponseWriter, r *http.Request) {
	id, ok := pathInt(w, r.PathValue("id"))
	if !ok {
		return
	}
	from := r.URL.Query().Get("from")
	to := r.URL.Query().Get("to")
	if from == "" || to == "" {
		http.Error(w, "from and to are required", http.StatusBadRequest)
		return
	}
	body, err := s.db.TournamentMatches(r.Context(), id, from, to)
	writeCached(w, body, "BYPASS", err)
}

func (s *server) createMatch(w http.ResponseWriter, r *http.Request) {
	var in store.NewMatch
	if err := json.NewDecoder(r.Body).Decode(&in); err != nil {
		http.Error(w, err.Error(), http.StatusBadRequest)
		return
	}
	result, err := s.db.InsertMatch(r.Context(), in)
	if err != nil {
		http.Error(w, err.Error(), http.StatusBadRequest)
		return
	}
	if err := s.cache.Del(r.Context(), result.Invalidate...); err != nil {
		http.Error(w, err.Error(), http.StatusInternalServerError)
		return
	}
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(http.StatusCreated)
	json.NewEncoder(w).Encode(map[string]any{"match_id": result.MatchID})
}

func writeCached(w http.ResponseWriter, body []byte, cacheStatus string, err error) {
	if err != nil {
		http.Error(w, err.Error(), http.StatusInternalServerError)
		return
	}
	w.Header().Set("Content-Type", "application/json")
	w.Header().Set("X-Cache", cacheStatus)
	w.WriteHeader(http.StatusOK)
	w.Write(body)
}

func hitLabel(hit bool) string {
	if hit {
		return "HIT"
	}
	return "MISS"
}

func pathInt(w http.ResponseWriter, raw string) (int, bool) {
	n, err := strconv.Atoi(raw)
	if err != nil || n < 1 {
		http.Error(w, "invalid id", http.StatusBadRequest)
		return 0, false
	}
	return n, true
}

func env(name, fallback string) string {
	if v := os.Getenv(name); v != "" {
		return v
	}
	return fallback
}

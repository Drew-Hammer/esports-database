# frontend/

Demo UI for the esports stack. Talks **HTTP** to the Go API
(`benchmarks/bench-app/`). It does **not** open MySQL, ProxySQL, or Redis.

```
browser  ──/api──►  Vite proxy  ──►  Go API (:8080)  ──► Redis
                                         └── miss / write ──► ProxySQL ──► MySQL
```

## Run

Three terminals:

```bash
# 1) Database stack
cd docker
docker compose up -d

# 2) Go API (ProxySQL :6033 + Redis :6379)
cd benchmarks/bench-app
go run ./cmd/bench-app

# 3) Frontend
cd frontend
npm install
npm run dev
```

Open `http://localhost:5173`. Vite proxies `/api/*` to `http://127.0.0.1:8080`.

## Pages → API

| UI | Call |
|---|---|
| Match scoreboard | `GET /matches/{id}/scoreboard` |
| Tournament standings | `GET /tournaments/{id}/standings` |
| Player season averages | `GET /players/{id}/season/{sid}` |
| Team recent form | `GET /teams/{id}/form` |
| Tournament matches | `GET /tournaments/{id}/matches?from=&to=` |

Nav links use seed ID `1` as a starting point. Change the URL IDs to other
rows that exist in `sql/seed.sql`.

The game selector is visual only — it does not filter API results. Use the
correct IDs for each game’s records.

## Notes

- Empty results usually mean the ID is not in the seed data.
- `ECONNREFUSED` from Vite means the Go server is not running on `:8080`.
- Docker seed loads only on a fresh volume; `docker compose down -v` wipes data.

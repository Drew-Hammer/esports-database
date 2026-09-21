# frontend/

Optional UI for demos and screenshots. The scaled system is still MySQL + ProxySQL + Redis; this directory is **not** part of the SLO proof path.

## Role

A thin client that talks **HTTP** to the Go process (`benchmarks/bench-app/` today; a real API later). It must **not** open MySQL, ProxySQL, or Redis connections.

```
browser  ──HTTP──►  Go harness / API  ──► Redis
                         └── miss / write ──► ProxySQL ──► MySQL
```

k6 already pretends to be this client. The frontend is the human-facing version of the same routes.

## What we need

### Pages / views (map 1:1 to bench-app routes)

| UI | Calls |
|---|---|
| Match scoreboard | `GET /matches/{id}/scoreboard` |
| Tournament standings | `GET /tournaments/{id}/standings` |
| Player season averages | `GET /players/{id}/season/{sid}` |
| Team recent form | `GET /teams/{id}/form` |
| Match list by tournament + date | `GET /tournaments/{id}/matches?from=&to=` |
| Submit match result (demo write) | `POST /matches` |

Show loading / empty / error states. Prefer known seed IDs so demos work without a search backend.

### Technical constraints

- Static SPA or simple multi-page app is fine (React, Vue, Svelte, or plain HTML + JS).
- Configurable API base URL (Docker: `http://localhost:<bench-app-port>`).
- No auth, accounts, or sessions in v1 (out of scope for the database project).
- No direct SQL, connection strings, or Redis clients in the browser.
- Keep the UI light: tables and simple charts for standings / form / scoreboard. Not a full esports product site.

### Out of scope

- Production hosting, CDN, HTTPS termination
- Kubernetes / ECS for the UI
- Replacing k6 or sysbench as the SLO clients
- Business logic that belongs in the Go layer (cache-aside, invalidation, write orchestration)

## Success for this directory

Someone can open the UI against Docker, hit a standings page (cache hit path), force a miss via the match-list filter, and submit a match write that clears related cache keys — enough to show graders the request path without claiming frontend QPS.

## Run (structure only so far)

```bash
cd frontend
npm install
npm run dev
```

Pages exist with titles and route params; no API calls yet.

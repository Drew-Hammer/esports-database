import { Link } from 'react-router-dom'
import { useApi, ApiState } from '../api.jsx'
import PaginatedList from '../components/PaginatedList.jsx'

const PAGE_SIZE = 10

export default function Home({ gameId, selectedGameName }) {
  const tournaments = useApi(`/games/${gameId}/tournaments`)
  const teams = useApi(`/games/${gameId}/teams`)
  const players = useApi(`/games/${gameId}/players`)
  const seasons = useApi(`/games/${gameId}/seasons`)
  const matches = useApi(`/games/${gameId}/matches`)

  return (
    <div className="home">
      <section className="hero">
        <p className="eyebrow">ESPORTS DATABASE</p>
        <h1>{selectedGameName}</h1>
        <p className="hero-text">
          Browse every tournament, team, player, and match for this game from
          the live MySQL seed through the Go API.
        </p>
      </section>

      <section className="explore">
        <h2>Tournaments</h2>
        <ApiState {...tournaments}>
          {(rows) => (
            <PaginatedList items={rows} pageSize={PAGE_SIZE} resetKey={gameId}>
              {(pageRows) => (
                <div className="standings-card">
                  <table className="standings-table">
                    <thead>
                      <tr>
                        <th>ID</th>
                        <th>Tournament</th>
                        <th>Type</th>
                        <th>Dates</th>
                        <th>Actions</th>
                      </tr>
                    </thead>
                    <tbody>
                      {pageRows.map((row) => (
                        <tr key={row.tournament_id}>
                          <td>{row.tournament_id}</td>
                          <td className="team-name">{row.tournament_name}</td>
                          <td>{row.tournament_type}</td>
                          <td>
                            {String(row.start_date).slice(0, 10)} →{' '}
                            {String(row.end_date).slice(0, 10)}
                          </td>
                          <td>
                            <Link
                              to={`/tournaments/${row.tournament_id}/standings`}
                            >
                              Standings
                            </Link>
                            {' · '}
                            <Link
                              to={`/tournaments/${row.tournament_id}/matches`}
                            >
                              Matches
                            </Link>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </PaginatedList>
          )}
        </ApiState>
      </section>

      <section className="explore">
        <h2>Teams</h2>
        <ApiState {...teams}>
          {(rows) => (
            <PaginatedList items={rows} pageSize={PAGE_SIZE} resetKey={gameId}>
              {(pageRows) => (
                <div className="standings-card">
                  <table className="standings-table">
                    <thead>
                      <tr>
                        <th>ID</th>
                        <th>Team</th>
                        <th>Region</th>
                        <th>Actions</th>
                      </tr>
                    </thead>
                    <tbody>
                      {pageRows.map((row) => (
                        <tr key={row.team_id}>
                          <td>{row.team_id}</td>
                          <td className="team-name">{row.team_name}</td>
                          <td>{row.region}</td>
                          <td>
                            <Link to={`/teams/${row.team_id}/form`}>
                              Recent form
                            </Link>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </PaginatedList>
          )}
        </ApiState>
      </section>

      <section className="explore">
        <h2>Players</h2>
        <ApiState {...players}>
          {(rows) => (
            <PaginatedList items={rows} pageSize={PAGE_SIZE} resetKey={gameId}>
              {(pageRows) => (
                <div className="standings-card">
                  <table className="standings-table">
                    <thead>
                      <tr>
                        <th>ID</th>
                        <th>Username</th>
                        <th>Team</th>
                        <th>Role</th>
                        <th>Season stats</th>
                      </tr>
                    </thead>
                    <tbody>
                      {pageRows.map((row) => (
                        <tr key={row.player_id}>
                          <td>{row.player_id}</td>
                          <td className="team-name">{row.username}</td>
                          <td>{row.team_name}</td>
                          <td>{row.player_role}</td>
                          <td>
                            {(seasons.data || []).map((season, index) => (
                              <span key={season.season_id}>
                                {index > 0 ? ' · ' : null}
                                <Link
                                  to={`/players/${row.player_id}/season/${season.season_id}`}
                                >
                                  {season.season_name}
                                </Link>
                              </span>
                            ))}
                            {!seasons.loading &&
                              (!seasons.data || seasons.data.length === 0) &&
                              '—'}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </PaginatedList>
          )}
        </ApiState>
      </section>

      <section className="explore">
        <h2>Matches</h2>
        <ApiState {...matches}>
          {(rows) => (
            <PaginatedList items={rows} pageSize={PAGE_SIZE} resetKey={gameId}>
              {(pageRows) => (
                <div className="standings-card">
                  <table className="standings-table">
                    <thead>
                      <tr>
                        <th>ID</th>
                        <th>Date</th>
                        <th>Tournament</th>
                        <th>Round</th>
                        <th>Status</th>
                        <th>Actions</th>
                      </tr>
                    </thead>
                    <tbody>
                      {pageRows.map((row) => (
                        <tr key={row.match_id}>
                          <td>{row.match_id}</td>
                          <td>{String(row.match_date).slice(0, 10)}</td>
                          <td className="team-name">{row.tournament_name}</td>
                          <td>{row.match_round}</td>
                          <td>{row.status}</td>
                          <td>
                            <Link to={`/matches/${row.match_id}/scoreboard`}>
                              Scoreboard
                            </Link>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </PaginatedList>
          )}
        </ApiState>
      </section>
    </div>
  )
}

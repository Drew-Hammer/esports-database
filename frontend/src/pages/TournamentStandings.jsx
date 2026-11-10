import { useParams } from 'react-router-dom'
import { useApi, ApiState } from '../api.jsx'

export default function TournamentStandings({ selectedGameName }) {
  const { id } = useParams()
  const { data, loading, error } = useApi(`/tournaments/${id}/standings`)

  return (
    <div className="standings-page">
      <div className="page-header">
        <p className="eyebrow">{selectedGameName}</p>
        <h1>Tournament Standings</h1>
        <p className="page-description">Live database results</p>
        <p className="tournament-id">Tournament ID: {id}</p>
      </div>

      <ApiState loading={loading} error={error} data={data}>
        {(rows) => (
          <div className="standings-card">
            <table className="standings-table">
              <thead>
                <tr>
                  <th>Place</th>
                  <th>Team</th>
                  <th>Prize Money</th>
                </tr>
              </thead>
              <tbody>
                {rows.map((team) => (
                  <tr key={team.team_id}>
                    <td>
                      <span className="place-number">
                        {team.placement ?? '—'}
                      </span>
                    </td>
                    <td className="team-name">{team.team_name}</td>
                    <td>
                      {team.prize_money == null
                        ? '—'
                        : `$${Number(team.prize_money).toLocaleString()}`}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </ApiState>
    </div>
  )
}

import { Link, useParams } from 'react-router-dom'
import { useApi, ApiState } from '../api.jsx'

export default function TeamForm({ selectedGameName }) {
  const { id } = useParams()
  const { data, loading, error } = useApi(`/teams/${id}/form`)

  return (
    <div className="team-form-page">
      <div className="page-header">
        <p className="eyebrow">{selectedGameName}</p>
        <h1>Team Recent Form</h1>
        <p className="page-description">
          Recent match results from the live database
        </p>
        <p className="tournament-id">Team ID: {id}</p>
      </div>

      <ApiState loading={loading} error={error} data={data}>
        {(matches) => {
          const wins = matches.filter(
            (match) => String(match.result).toUpperCase() === 'WIN'
          ).length
          const losses = matches.filter(
            (match) => String(match.result).toUpperCase() === 'LOSS'
          ).length
          const total = matches.length
          const winRate = total ? ((wins / total) * 100).toFixed(0) : '0'

          return (
            <>
              <div className="team-profile-card">
                <div className="team-profile-icon">T</div>
                <div>
                  <h2>Team #{id}</h2>
                  <p>{selectedGameName} Competitive Team</p>
                </div>
              </div>

              <h2 className="section-title">Performance Overview</h2>
              <div className="team-stat-grid">
                <div className="team-stat-card">
                  <p>Matches Shown</p>
                  <h2>{total}</h2>
                </div>
                <div className="team-stat-card">
                  <p>Wins</p>
                  <h2>{wins}</h2>
                </div>
                <div className="team-stat-card">
                  <p>Losses</p>
                  <h2>{losses}</h2>
                </div>
                <div className="team-stat-card">
                  <p>Win Rate</p>
                  <h2>{winRate}%</h2>
                </div>
              </div>

              <h2 className="section-title">Recent Results</h2>
              <div className="recent-form-card">
                <div className="form-indicators">
                  {matches.map((match) => {
                    const isWin = String(match.result).toUpperCase() === 'WIN'
                    return (
                      <span
                        key={match.match_id}
                        className={`form-result ${isWin ? 'form-win' : 'form-loss'}`}
                        title={`Match #${match.match_id}: ${match.result}`}
                      >
                        {isWin ? 'W' : 'L'}
                      </span>
                    )
                  })}
                </div>
                <p className="form-description">
                  Last {total} matches (newest first)
                </p>
              </div>

              <h2 className="section-title">Match History</h2>
              <div className="standings-card">
                <table className="standings-table">
                  <thead>
                    <tr>
                      <th>Date</th>
                      <th>Match</th>
                      <th>Maps Won</th>
                      <th>Result</th>
                    </tr>
                  </thead>
                  <tbody>
                    {matches.map((match) => {
                      const isWin = String(match.result).toUpperCase() === 'WIN'
                      return (
                        <tr key={match.match_id}>
                          <td>{String(match.match_date).slice(0, 10)}</td>
                          <td className="team-name">
                            <Link to={`/matches/${match.match_id}/scoreboard`}>
                              #{match.match_id}
                            </Link>
                          </td>
                          <td>{match.maps_won}</td>
                          <td>
                            <span
                              className={isWin ? 'result-win' : 'result-loss'}
                            >
                              {match.result}
                            </span>
                          </td>
                        </tr>
                      )
                    })}
                  </tbody>
                </table>
              </div>
            </>
          )
        }}
      </ApiState>
    </div>
  )
}

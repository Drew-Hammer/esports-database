import { useParams } from 'react-router-dom'
import { useApi, ApiState } from '../api.jsx'

export default function MatchScoreboard({ selectedGameName }) {
  const { id } = useParams()
  const { data, loading, error } = useApi(`/matches/${id}/scoreboard`)

  return (
    <div className="scoreboard-page">
      <div className="page-header">
        <p className="eyebrow">{selectedGameName}</p>
        <h1>Match Scoreboard</h1>
        <p className="page-description">Live database results</p>
        <p className="tournament-id">Match ID: {id}</p>
      </div>

      <ApiState loading={loading} error={error} data={data}>
        {(board) => {
          const teams = board.teams ?? []
          const maps = board.maps ?? []
          const players = board.players ?? []
          const team1 = teams[0]
          const team2 = teams[1]

          return (
            <>
              {team1 && team2 && (
                <div className="match-card">
                  <p className="match-status">
                    {team1.result === 'WIN' || team2.result === 'WIN'
                      ? 'Completed'
                      : team1.result}
                  </p>
                  <div className="match-teams">
                    <div className="match-team">
                      <h2>{team1.team_name}</h2>
                      {team1.result === 'WIN' && (
                        <span className="winner-label">Winner</span>
                      )}
                    </div>
                    <div className="match-score">
                      <span
                        className={
                          team1.result === 'WIN' ? 'winning-score' : undefined
                        }
                      >
                        {team1.maps_won}
                      </span>
                      <span className="score-divider">:</span>
                      <span
                        className={
                          team2.result === 'WIN' ? 'winning-score' : undefined
                        }
                      >
                        {team2.maps_won}
                      </span>
                    </div>
                    <div className="match-team">
                      <h2>{team2.team_name}</h2>
                      {team2.result === 'WIN' && (
                        <span className="winner-label">Winner</span>
                      )}
                    </div>
                  </div>
                </div>
              )}

              <h2 className="section-title">Maps</h2>
              <div className="standings-card">
                <table className="standings-table">
                  <thead>
                    <tr>
                      <th>#</th>
                      <th>Map</th>
                      <th>Score</th>
                    </tr>
                  </thead>
                  <tbody>
                    {maps.map((map) => (
                      <tr key={map.map_number}>
                        <td>{map.map_number}</td>
                        <td className="team-name">{map.map_name}</td>
                        <td>
                          {map.team1_score}–{map.team2_score}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>

              <h2 className="section-title">Player Statistics</h2>
              <div className="standings-card">
                <table className="standings-table">
                  <thead>
                    <tr>
                      <th>Map #</th>
                      <th>Player</th>
                      <th>Kills</th>
                      <th>Deaths</th>
                      <th>Assists</th>
                      <th>K/D</th>
                    </tr>
                  </thead>
                  <tbody>
                    {players.map((player, index) => (
                      <tr
                        key={`${player.player_id}-${player.map_number}-${index}`}
                      >
                        <td>{player.map_number}</td>
                        <td className="team-name">{player.username}</td>
                        <td>{player.kills}</td>
                        <td>{player.deaths}</td>
                        <td>{player.assists}</td>
                        <td>
                          {player.deaths
                            ? (player.kills / player.deaths).toFixed(2)
                            : player.kills}
                        </td>
                      </tr>
                    ))}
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

import { useParams } from 'react-router-dom'
import { useApi, ApiState } from '../api.jsx'

function fmt(value) {
  if (typeof value !== 'number' || Number.isNaN(value)) return '—'
  return Number(value.toFixed(2))
}

export default function PlayerSeasonAverages({ selectedGameName }) {
  const { id, sid } = useParams()
  const { data, loading, error } = useApi(`/players/${id}/season/${sid}`)

  return (
    <div className="player-page">
      <div className="page-header">
        <p className="eyebrow">{selectedGameName}</p>
        <h1>Player Season Averages</h1>
        <p className="page-description">Per-map averages from live database</p>
        <p className="tournament-id">
          Player ID: {id} | Season ID: {sid}
        </p>
      </div>

      <ApiState loading={loading} error={error} data={data}>
        {(stats) => {
          if (stats.maps === 0) {
            return <p>No map statistics found for this player and season.</p>
          }

          const kd = stats.deaths
            ? Number((stats.kills / stats.deaths).toFixed(2))
            : (stats.kills ?? '—')

          return (
            <>
              <div className="player-profile-card">
                <div className="player-avatar">P</div>
                <div className="player-details">
                  <h2>Player #{id}</h2>
                  <p>Season #{sid}</p>
                  <span className="player-season">{selectedGameName}</span>
                </div>
              </div>

              <h2 className="section-title">Season Overview</h2>
              <div className="player-stat-grid">
                <div className="player-stat-card">
                  <p>Maps Played</p>
                  <h2>{stats.maps}</h2>
                </div>
                <div className="player-stat-card">
                  <p>Average Kills</p>
                  <h2>{fmt(stats.kills)}</h2>
                </div>
                <div className="player-stat-card">
                  <p>Average Deaths</p>
                  <h2>{fmt(stats.deaths)}</h2>
                </div>
                <div className="player-stat-card">
                  <p>K/D Ratio</p>
                  <h2>{kd}</h2>
                </div>
              </div>

              <h2 className="section-title">Detailed Statistics</h2>
              <div className="standings-card">
                <table className="standings-table">
                  <thead>
                    <tr>
                      <th>Statistic</th>
                      <th>Average Per Map</th>
                    </tr>
                  </thead>
                  <tbody>
                    <tr>
                      <td className="team-name">Kills</td>
                      <td>{fmt(stats.kills)}</td>
                    </tr>
                    <tr>
                      <td className="team-name">Deaths</td>
                      <td>{fmt(stats.deaths)}</td>
                    </tr>
                    <tr>
                      <td className="team-name">Assists</td>
                      <td>{fmt(stats.assists)}</td>
                    </tr>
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

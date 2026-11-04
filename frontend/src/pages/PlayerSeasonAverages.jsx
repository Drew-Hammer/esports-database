
import { useParams } from 'react-router-dom'
import NoGameData from '../components/NoGameData.jsx'

export default function PlayerSeasonAverages({ selectedGame }) {
  const { id, sid } = useParams()

  if (selectedGame !== 'valorant') {
    return <NoGameData selectedGame={selectedGame} />
  }

  // Temporary example data until the API is ready
  const player = {
    name: 'Player 1',
    team: 'Quantum Guard',
    game: 'VALORANT',
    season: 'Season 1',
    matchesPlayed: 18,
    kills: 342,
    deaths: 261,
    assists: 128,
    headshots: 147,
    damage: 48250,
  }

  const kdRatio = (player.kills / player.deaths).toFixed(2)
  const avgKills = (player.kills / player.matchesPlayed).toFixed(1)
  const avgDeaths = (player.deaths / player.matchesPlayed).toFixed(1)
  const avgAssists = (player.assists / player.matchesPlayed).toFixed(1)

  const stats = [
    { label: 'Kills', total: player.kills, average: avgKills },
    { label: 'Deaths', total: player.deaths, average: avgDeaths },
    { label: 'Assists', total: player.assists, average: avgAssists },
    {
      label: 'Headshots',
      total: player.headshots,
      average: (player.headshots / player.matchesPlayed).toFixed(1),
    },
    {
      label: 'Damage',
      total: player.damage.toLocaleString(),
      average: (player.damage / player.matchesPlayed).toFixed(0),
    },
  ]

  return (
    <div className="player-page">
      <div className="page-header">
        <p className="eyebrow">{player.game}</p>
        <h1>Player Season Averages</h1>
        <p className="page-description">
          Individual player performance for {player.season}
        </p>
        <p className="tournament-id">
          Player ID: {id} | Season ID: {sid}
        </p>
      </div>

      <div className="player-profile-card">
        <div className="player-avatar">
          {player.name.charAt(0)}
        </div>

        <div className="player-details">
          <h2>{player.name}</h2>
          <p>{player.team}</p>
          <span className="player-season">{player.season}</span>
        </div>
      </div>

      <h2 className="section-title">Season Overview</h2>

      <div className="player-stat-grid">
        <div className="player-stat-card">
          <p>Matches Played</p>
          <h2>{player.matchesPlayed}</h2>
        </div>

        <div className="player-stat-card">
          <p>Total Kills</p>
          <h2>{player.kills}</h2>
        </div>

        <div className="player-stat-card">
          <p>K/D Ratio</p>
          <h2>{kdRatio}</h2>
        </div>

        <div className="player-stat-card">
          <p>Average Kills</p>
          <h2>{avgKills}</h2>
        </div>
      </div>

      <h2 className="section-title">Detailed Statistics</h2>

      <div className="standings-card">
        <table className="standings-table">
          <thead>
            <tr>
              <th>Statistic</th>
              <th>Season Total</th>
              <th>Average Per Match</th>
            </tr>
          </thead>
          <tbody>
            {stats.map((stat) => (
              <tr key={stat.label}>
                <td className="team-name">{stat.label}</td>
                <td>{stat.total}</td>
                <td>{stat.average}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <p className="mock-data-note">
        Displaying mock player statistics
      </p>
    </div>
  )
}


import { useParams } from 'react-router-dom'
import NoGameData from '../components/NoGameData.jsx'

export default function MatchScoreboard({ selectedGame }) {
  const { id } = useParams()

  if (selectedGame !== 'valorant') {
    return <NoGameData selectedGame={selectedGame} />
  }

  // Temporary mock data until the API is ready
  const match = {
    tournament: 'VALORANT Mock Cup S1-1',
    game: 'VALORANT',
    status: 'Completed',
    team1: 'Quantum Guard',
    team2: 'Neon Giants',
    score1: 2,
    score2: 1,
  }

  const players = [
    { name: 'Player 1', team: 'Quantum Guard', kills: 54, deaths: 32, assists: 18 },
    { name: 'Player 2', team: 'Quantum Guard', kills: 47, deaths: 38, assists: 22 },
    { name: 'Player 3', team: 'Quantum Guard', kills: 41, deaths: 35, assists: 25 },
    { name: 'Player 4', team: 'Neon Giants', kills: 49, deaths: 40, assists: 16 },
    { name: 'Player 5', team: 'Neon Giants', kills: 43, deaths: 42, assists: 19 },
    { name: 'Player 6', team: 'Neon Giants', kills: 38, deaths: 44, assists: 21 },
  ]

  return (
    <div className="scoreboard-page">
      <div className="page-header">
        <p className="eyebrow">{match.game}</p>
        <h1>Match Scoreboard</h1>
        <p className="page-description">{match.tournament}</p>
        <p className="tournament-id">Match ID: {id}</p>
      </div>

      <div className="match-card">
        <p className="match-status">{match.status}</p>

        <div className="match-teams">
          <div className="match-team">
            <h2>{match.team1}</h2>
            <span className="winner-label">Winner</span>
          </div>

          <div className="match-score">
            <span className="winning-score">{match.score1}</span>
            <span className="score-divider">:</span>
            <span>{match.score2}</span>
          </div>

          <div className="match-team">
            <h2>{match.team2}</h2>
          </div>
        </div>
      </div>

      <h2 className="section-title">Player Statistics</h2>

      <div className="standings-card">
        <table className="standings-table">
          <thead>
            <tr>
              <th>Player</th>
              <th>Team</th>
              <th>Kills</th>
              <th>Deaths</th>
              <th>Assists</th>
              <th>K/D</th>
            </tr>
          </thead>
          <tbody>
            {players.map((player) => (
              <tr key={player.name}>
                <td className="team-name">{player.name}</td>
                <td>{player.team}</td>
                <td>{player.kills}</td>
                <td>{player.deaths}</td>
                <td>{player.assists}</td>
                <td>
                  {(player.kills / player.deaths).toFixed(2)}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <p className="mock-data-note">
        Displaying mock match data
      </p>
    </div>
  )
}

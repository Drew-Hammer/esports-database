
import { useParams } from 'react-router-dom'
import NoGameData from '../components/NoGameData.jsx'

export default function TeamForm({ selectedGame }) {
  const { id } = useParams()

  if (selectedGame !== 'valorant') {
    return <NoGameData selectedGame={selectedGame} />
  }

  // Temporary example data until the API is ready
  const team = {
    name: 'Quantum Guard',
    game: 'VALORANT',
    wins: 8,
    losses: 2,
    streak: '3 Wins',
  }

  const recentMatches = [
    { id: 1, opponent: 'Neon Giants', result: 'Win', score: '2 - 1', date: 'Feb 7, 2026' },
    { id: 2, opponent: 'Storm Legion', result: 'Win', score: '2 - 0', date: 'Feb 6, 2026' },
    { id: 3, opponent: 'Crimson Giants', result: 'Win', score: '2 - 1', date: 'Feb 5, 2026' },
    { id: 4, opponent: 'Vertex Reapers', result: 'Loss', score: '1 - 2', date: 'Feb 3, 2026' },
    { id: 5, opponent: 'Solar Dragons', result: 'Win', score: '2 - 0', date: 'Feb 2, 2026' },
  ]

  const totalMatches = team.wins + team.losses
  const winRate = ((team.wins / totalMatches) * 100).toFixed(0)

  return (
    <div className="team-form-page">
      <div className="page-header">
        <p className="eyebrow">{team.game}</p>
        <h1>Team Recent Form</h1>
        <p className="page-description">
          Recent match results and team performance
        </p>
        <p className="tournament-id">Team ID: {id}</p>
      </div>

      <div className="team-profile-card">
        <div className="team-profile-icon">
          {team.name.charAt(0)}
        </div>

        <div>
          <h2>{team.name}</h2>
          <p>{team.game} Competitive Team</p>
        </div>
      </div>

      <h2 className="section-title">Performance Overview</h2>

      <div className="team-stat-grid">
        <div className="team-stat-card">
          <p>Matches Played</p>
          <h2>{totalMatches}</h2>
        </div>

        <div className="team-stat-card">
          <p>Wins</p>
          <h2>{team.wins}</h2>
        </div>

        <div className="team-stat-card">
          <p>Win Rate</p>
          <h2>{winRate}%</h2>
        </div>

        <div className="team-stat-card">
          <p>Current Streak</p>
          <h2>{team.streak}</h2>
        </div>
      </div>

      <h2 className="section-title">Recent Results</h2>

      <div className="recent-form-card">
        <div className="form-indicators">
          {recentMatches.map((match) => (
            <span
              key={match.id}
              className={`form-result ${match.result === 'Win' ? 'form-win' : 'form-loss'}`}
              title={`${match.opponent}: ${match.result}`}
            >
              {match.result === 'Win' ? 'W' : 'L'}
            </span>
          ))}
        </div>

        <p className="form-description">
          Last {recentMatches.length} matches (newest first)
        </p>
      </div>

      <h2 className="section-title">Match History</h2>

      <div className="standings-card">
        <table className="standings-table">
          <thead>
            <tr>
              <th>Date</th>
              <th>Opponent</th>
              <th>Result</th>
              <th>Score</th>
            </tr>
          </thead>

          <tbody>
            {recentMatches.map((match) => (
              <tr key={match.id}>
                <td>{match.date}</td>
                <td className="team-name">{match.opponent}</td>
                <td>
                  <span className={match.result === 'Win' ? 'result-win' : 'result-loss'}>
                    {match.result}
                  </span>
                </td>
                <td>{match.score}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <p className="mock-data-note">
        Displaying mock team performance data
      </p>
    </div>
  )
}


import { useParams } from 'react-router-dom'
import NoGameData from '../components/NoGameData.jsx'

export default function TournamentStandings({ selectedGame }) {
  const { id } = useParams()

  if (selectedGame !== 'valorant') {
    return <NoGameData selectedGame={selectedGame} />
  }

  const standings = [
    { place: 1, team: 'Quantum Guard', prize: 10000 },
    { place: 2, team: 'Neon Giants', prize: 5000 },
    { place: 3, team: 'Storm Legion', prize: 0 },
    { place: 4, team: 'Crimson Giants', prize: 0 },
    { place: 5, team: 'Vertex Reapers', prize: 0 },
    { place: 6, team: 'Storm Foxes', prize: 0 },
    { place: 7, team: 'Arctic Legion', prize: 0 },
    { place: 8, team: 'Solar Dragons', prize: 0 },
  ]

  return (
    <div className="standings-page">
      <div className="page-header">
        <p className="eyebrow">VALORANT</p>
        <h1>Tournament Standings</h1>
        <p className="page-description">
          VALORANT Mock Cup S1-1
        </p>
        <p className="tournament-id">Tournament ID: {id}</p>
      </div>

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
            {standings.map((team) => (
              <tr key={team.place}>
                <td>
                  <span className="place-number">{team.place}</span>
                </td>
                <td className="team-name">{team.team}</td>
                <td>${team.prize.toLocaleString()}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <p className="mock-data-note">
        Displaying mock tournament data
      </p>
    </div>
  )
}

import { useParams } from 'react-router-dom'
import { useState } from 'react'
import NoGameData from '../components/NoGameData.jsx'

export default function TournamentMatches({ selectedGame }) {
  const { id } = useParams()

  // Temporary example data until the API is ready
  const tournament = {
    name: 'VALORANT Mock Cup S1-1',
    game: 'VALORANT',
    startDate: 'Jan 31, 2026',
    endDate: 'Feb 7, 2026',
  }

  const matches = [
    { id: 1, date: '2026-02-07', team1: 'Quantum Guard', team2: 'Neon Giants', score1: 2, score2: 1, status: 'Completed' },
    { id: 2, date: '2026-02-06', team1: 'Storm Legion', team2: 'Crimson Giants', score1: 2, score2: 0, status: 'Completed' },
    { id: 3, date: '2026-02-05', team1: 'Quantum Guard', team2: 'Storm Legion', score1: 2, score2: 1, status: 'Completed' },
    { id: 4, date: '2026-02-04', team1: 'Neon Giants', team2: 'Vertex Reapers', score1: 2, score2: 0, status: 'Completed' },
    { id: 5, date: '2026-02-03', team1: 'Solar Dragons', team2: 'Arctic Legion', score1: 1, score2: 2, status: 'Completed' },
    { id: 6, date: '2026-02-08', team1: 'Storm Foxes', team2: 'Crimson Giants', score1: null, score2: null, status: 'Upcoming' },
  ]

  const [fromDate, setFromDate] = useState('')
  const [toDate, setToDate] = useState('')

  if (selectedGame !== 'valorant') {
    return <NoGameData selectedGame={selectedGame} />
  }

  const filteredMatches = matches.filter((match) => {
    const afterStart = !fromDate || match.date >= fromDate
    const beforeEnd = !toDate || match.date <= toDate
    return afterStart && beforeEnd
  })

  const completedCount = matches.filter(
    (match) => match.status === 'Completed'
  ).length

  const upcomingCount = matches.filter(
    (match) => match.status === 'Upcoming'
  ).length

  return (
    <div className="tournament-matches-page">
      <div className="page-header">
        <p className="eyebrow">{tournament.game}</p>
        <h1>Tournament Matches</h1>
        <p className="page-description">{tournament.name}</p>
        <p className="tournament-id">Tournament ID: {id}</p>
      </div>

      <div className="tournament-summary-grid">
        <div className="tournament-summary-card">
          <p>Total Matches</p>
          <h2>{matches.length}</h2>
        </div>

        <div className="tournament-summary-card">
          <p>Completed</p>
          <h2>{completedCount}</h2>
        </div>

        <div className="tournament-summary-card">
          <p>Upcoming</p>
          <h2>{upcomingCount}</h2>
        </div>

        <div className="tournament-summary-card">
          <p>Tournament Dates</p>
          <span className="summary-date">
            {tournament.startDate} - {tournament.endDate}
          </span>
        </div>
      </div>

      <h2 className="section-title">Match Schedule & Results</h2>

      <div className="match-filter-card">
        <div className="filter-field">
          <label htmlFor="from-date">From Date</label>
          <input
            id="from-date"
            type="date"
            value={fromDate}
            onChange={(e) => setFromDate(e.target.value)}
          />
        </div>

        <div className="filter-field">
          <label htmlFor="to-date">To Date</label>
          <input
            id="to-date"
            type="date"
            value={toDate}
            onChange={(e) => setToDate(e.target.value)}
          />
        </div>

        <button
          className="clear-filter-button"
          onClick={() => {
            setFromDate('')
            setToDate('')
          }}
        >
          Clear Filters
        </button>
      </div>

      <div className="standings-card">
        <table className="standings-table">
          <thead>
            <tr>
              <th>Date</th>
              <th>Team 1</th>
              <th>Score</th>
              <th>Team 2</th>
              <th>Status</th>
            </tr>
          </thead>

          <tbody>
            {filteredMatches.map((match) => (
              <tr key={match.id}>
                <td>{match.date}</td>
                <td className="team-name">{match.team1}</td>
                <td className="match-table-score">
                  {match.status === 'Completed'
                    ? `${match.score1} - ${match.score2}`
                    : 'VS'}
                </td>
                <td className="team-name">{match.team2}</td>
                <td>
                  <span
                    className={
                      match.status === 'Completed'
                        ? 'status-completed'
                        : 'status-upcoming'
                    }
                  >
                    {match.status}
                  </span>
                </td>
              </tr>
            ))}

            {filteredMatches.length === 0 && (
              <tr>
                <td colSpan="5" className="empty-matches">
                  No matches found for the selected dates.
                </td>
              </tr>
            )}
          </tbody>
        </table>
      </div>

      <p className="mock-data-note">
        Displaying mock tournament match data
      </p>
    </div>
  )
}


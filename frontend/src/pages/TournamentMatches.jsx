import { Link, useParams } from 'react-router-dom'
import { useState } from 'react'
import { useApi, ApiState } from '../api.jsx'

export default function TournamentMatches({ selectedGameName }) {
  const { id } = useParams()
  const [fromDate, setFromDate] = useState('2020-01-01')
  const [toDate, setToDate] = useState('2035-01-01')

  // API uses an exclusive upper bound for `to`.
  const path = `/tournaments/${id}/matches?from=${encodeURIComponent(fromDate)}&to=${encodeURIComponent(toDate)}`
  const { data, loading, error } = useApi(path)

  return (
    <div className="tournament-matches-page">
      <div className="page-header">
        <p className="eyebrow">{selectedGameName}</p>
        <h1>Tournament Matches</h1>
        <p className="page-description">Live database results</p>
        <p className="tournament-id">Tournament ID: {id}</p>
      </div>

      <h2 className="section-title">Match Schedule & Results</h2>

      <div className="match-filter-card">
        <div className="filter-field">
          <label htmlFor="from-date">From Date (inclusive)</label>
          <input
            id="from-date"
            type="date"
            value={fromDate}
            onChange={(e) => setFromDate(e.target.value)}
          />
        </div>
        <div className="filter-field">
          <label htmlFor="to-date">To Date (exclusive)</label>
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
            setFromDate('2020-01-01')
            setToDate('2035-01-01')
          }}
        >
          Reset Filters
        </button>
      </div>

      <ApiState loading={loading} error={error} data={data}>
        {(matches) => {
          const completedCount = matches.filter((match) =>
            String(match.status).toUpperCase().includes('COMPLETE')
          ).length
          const upcomingCount = matches.length - completedCount

          return (
            <>
              <div className="tournament-summary-grid">
                <div className="tournament-summary-card">
                  <p>Matches In Range</p>
                  <h2>{matches.length}</h2>
                </div>
                <div className="tournament-summary-card">
                  <p>Completed</p>
                  <h2>{completedCount}</h2>
                </div>
                <div className="tournament-summary-card">
                  <p>Other</p>
                  <h2>{upcomingCount}</h2>
                </div>
                <div className="tournament-summary-card">
                  <p>Date Filter</p>
                  <span className="summary-date">
                    {fromDate} → {toDate}
                  </span>
                </div>
              </div>

              <div className="standings-card">
                <table className="standings-table">
                  <thead>
                    <tr>
                      <th>Date</th>
                      <th>Match</th>
                      <th>Round</th>
                      <th>Best Of</th>
                      <th>Status</th>
                    </tr>
                  </thead>
                  <tbody>
                    {matches.map((match) => (
                      <tr key={match.match_id}>
                        <td>{String(match.match_date).slice(0, 10)}</td>
                        <td className="team-name">
                          <Link to={`/matches/${match.match_id}/scoreboard`}>
                            #{match.match_id}
                          </Link>
                        </td>
                        <td>{match.match_round}</td>
                        <td>{match.best_of}</td>
                        <td>
                          <span
                            className={
                              String(match.status)
                                .toUpperCase()
                                .includes('COMPLETE')
                                ? 'status-completed'
                                : 'status-upcoming'
                            }
                          >
                            {match.status}
                          </span>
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

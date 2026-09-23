import { Link } from 'react-router-dom'

export default function Home() {
  return (
    <div className="home">
      <section className="hero">
        <p className="eyebrow">ESPORTS DATABASE</p>

        <h1>Track the competition.</h1>

        <p className="hero-text">
          View match results, tournament standings, player statistics,
          and team performance all in one place.
        </p>

        <div className="hero-buttons">
          <Link className="primary-button" to="/tournaments/1/standings">
            View Standings
          </Link>

          <Link className="secondary-button" to="/tournaments/1/matches">
            View Matches
          </Link>
        </div>
      </section>

      <section className="explore">
        <h2>Explore</h2>

        <div className="card-grid">
          <Link className="home-card" to="/matches/1/scoreboard">
            <h3>Match Scoreboard</h3>
            <p>View scores and results from individual matches.</p>
          </Link>

          <Link className="home-card" to="/tournaments/1/standings">
            <h3>Tournament Standings</h3>
            <p>See team rankings and tournament performance.</p>
          </Link>

          <Link className="home-card" to="/players/1/season/1">
            <h3>Player Statistics</h3>
            <p>View individual player performance by season.</p>
          </Link>

          <Link className="home-card" to="/teams/1/form">
            <h3>Team Form</h3>
            <p>See how teams have performed in recent matches.</p>
          </Link>
        </div>
      </section>
    </div>
  )
}

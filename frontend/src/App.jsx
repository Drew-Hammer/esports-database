import { Link, Route, Routes } from 'react-router-dom'
import Home from './pages/Home.jsx'
import MatchScoreboard from './pages/MatchScoreboard.jsx'
import TournamentStandings from './pages/TournamentStandings.jsx'
import PlayerSeasonAverages from './pages/PlayerSeasonAverages.jsx'
import TeamForm from './pages/TeamForm.jsx'
import TournamentMatches from './pages/TournamentMatches.jsx'
import SubmitMatch from './pages/SubmitMatch.jsx'
import { useState } from 'react'
import GameSelector from './components/GameSelector.jsx'

export default function App() {
  const [selectedGame, setSelectedGame] = useState('valorant')
  return (
    <>
      <nav style={{ padding: '1rem 1.5rem', borderBottom: '1px solid #ccc' }}>
        <strong style={{ marginRight: '1.5rem' }}>Esports Demo</strong>
        <Link to="/">Home</Link>
        <Link to="/matches/1/scoreboard">Scoreboard</Link>
        <Link to="/tournaments/1/standings">Standings</Link>
        <Link to="/players/1/season/1">Player season</Link>
        <Link to="/teams/1/form">Team form</Link>
        <Link to="/tournaments/1/matches">Matches</Link>
      </nav>

      
    <main>
      <GameSelector
        selectedGame={selectedGame}
        onSelectGame={setSelectedGame}
      />

      <Routes>
        <Route path="/" element={<Home />} />

        <Route
          path="/matches/:id/scoreboard"
          element={<MatchScoreboard selectedGame={selectedGame} />}
        />

        <Route
          path="/tournaments/:id/standings"
          element={<TournamentStandings selectedGame={selectedGame} />}
        />

        <Route
          path="/players/:id/season/:sid"
          element={<PlayerSeasonAverages selectedGame={selectedGame} />}
        />

        <Route
          path="/teams/:id/form"
          element={<TeamForm selectedGame={selectedGame} />}
        />

        <Route
          path="/tournaments/:id/matches"
          element={<TournamentMatches selectedGame={selectedGame} />}
        />
      </Routes>
    </main>

    </>
  )
}

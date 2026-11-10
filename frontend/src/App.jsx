import { Link, Route, Routes } from 'react-router-dom'
import { useState } from 'react'
import Home from './pages/Home.jsx'
import MatchScoreboard from './pages/MatchScoreboard.jsx'
import TournamentStandings from './pages/TournamentStandings.jsx'
import PlayerSeasonAverages from './pages/PlayerSeasonAverages.jsx'
import TeamForm from './pages/TeamForm.jsx'
import TournamentMatches from './pages/TournamentMatches.jsx'
import GameSelector, { gameName } from './components/GameSelector.jsx'

export default function App() {
  const [selectedGameId, setSelectedGameId] = useState(1)
  const selectedGameName = gameName(selectedGameId)

  return (
    <>
      <nav style={{ padding: '1rem 1.5rem', borderBottom: '1px solid #ccc' }}>
        <strong style={{ marginRight: '1.5rem' }}>Esports Demo</strong>
        <Link to="/">Browse</Link>
      </nav>

      <main>
        <GameSelector
          selectedGame={selectedGameId}
          onSelectGame={setSelectedGameId}
        />

        <Routes>
          <Route
            path="/"
            element={
              <Home
                gameId={selectedGameId}
                selectedGameName={selectedGameName}
              />
            }
          />
          <Route
            path="/matches/:id/scoreboard"
            element={<MatchScoreboard selectedGameName={selectedGameName} />}
          />
          <Route
            path="/tournaments/:id/standings"
            element={
              <TournamentStandings selectedGameName={selectedGameName} />
            }
          />
          <Route
            path="/players/:id/season/:sid"
            element={
              <PlayerSeasonAverages selectedGameName={selectedGameName} />
            }
          />
          <Route
            path="/teams/:id/form"
            element={<TeamForm selectedGameName={selectedGameName} />}
          />
          <Route
            path="/tournaments/:id/matches"
            element={
              <TournamentMatches selectedGameName={selectedGameName} />
            }
          />
        </Routes>
      </main>
    </>
  )
}

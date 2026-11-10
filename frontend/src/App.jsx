import { Link, Route, Routes } from 'react-router-dom'
import { useState } from 'react'
import Home from './pages/Home.jsx'
import MatchScoreboard from './pages/MatchScoreboard.jsx'
import TournamentStandings from './pages/TournamentStandings.jsx'
import PlayerSeasonAverages from './pages/PlayerSeasonAverages.jsx'
import TeamForm from './pages/TeamForm.jsx'
import TournamentMatches from './pages/TournamentMatches.jsx'
import GameSelector, { games } from './components/GameSelector.jsx'

export default function App() {
  const [selectedGame, setSelectedGame] = useState('valorant')
  const selectedGameName =
    games.find((game) => game.id === selectedGame)?.name ?? selectedGame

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
            element={<MatchScoreboard selectedGameName={selectedGameName} />}
          />
          <Route
            path="/tournaments/:id/standings"
            element={<TournamentStandings selectedGameName={selectedGameName} />}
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


import { games } from './GameSelector.jsx'

export default function NoGameData({ selectedGame }) {
  const game = games.find((item) => item.id === selectedGame)

  return (
    <div className="no-game-data">
      <h2>No Data Available Yet</h2>
      <p>
        {game?.name || 'This game'} statistics and match data
        are currently being prepared.
      </p>
      <p>
        Please select VALORANT to view the available mock data.
      </p>
    </div>
  )
}

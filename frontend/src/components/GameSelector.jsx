
export const games = [
  { id: 'valorant', name: 'VALORANT' },
  { id: 'r6', name: 'Rainbow Six Siege' },
  { id: 'cs2', name: 'Counter-Strike 2' },
]

export default function GameSelector({ selectedGame, onSelectGame }) {
  return (
    <div className="game-selector">
      {games.map((game) => (
        <button
          key={game.id}
          type="button"
          className={`game-selector-button ${
            selectedGame === game.id ? 'active' : ''
          }`}
          onClick={() => onSelectGame(game.id)}
          aria-pressed={selectedGame === game.id}
        >
          {game.name}
        </button>
      ))}
    </div>
  )
}

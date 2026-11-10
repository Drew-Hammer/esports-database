export const games = [
  { id: 1, slug: 'valorant', name: 'VALORANT' },
  { id: 2, slug: 'r6', name: 'Rainbow Six Siege' },
  { id: 3, slug: 'cs2', name: 'Counter-Strike 2' },
]

export function gameName(gameId) {
  return games.find((game) => game.id === gameId)?.name ?? `Game ${gameId}`
}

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

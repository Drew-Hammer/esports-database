import { useParams } from 'react-router-dom'

export default function MatchScoreboard() {
  const { id } = useParams()

  return (
    <>
      <h1>Match scoreboard</h1>
      <p>Match ID: {id}</p>
      <p>Will call GET /matches/{id}/scoreboard</p>
    </>
  )
}

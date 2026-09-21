import { useParams } from 'react-router-dom'

export default function TournamentMatches() {
  const { id } = useParams()

  return (
    <>
      <h1>Tournament matches</h1>
      <p>Tournament ID: {id}</p>
      <p>Will call GET /tournaments/{id}/matches?from=&amp;to=</p>
    </>
  )
}

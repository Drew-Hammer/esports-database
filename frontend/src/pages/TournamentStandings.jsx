import { useParams } from 'react-router-dom'

export default function TournamentStandings() {
  const { id } = useParams()

  return (
    <>
      <h1>Tournament standings</h1>
      <p>Tournament ID: {id}</p>
      <p>Will call GET /tournaments/{id}/standings</p>
    </>
  )
}

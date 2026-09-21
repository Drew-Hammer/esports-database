import { useParams } from 'react-router-dom'

export default function PlayerSeasonAverages() {
  const { id, sid } = useParams()

  return (
    <>
      <h1>Player season averages</h1>
      <p>Player ID: {id}</p>
      <p>Season ID: {sid}</p>
      <p>Will call GET /players/{id}/season/{sid}</p>
    </>
  )
}

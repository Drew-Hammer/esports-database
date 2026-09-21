import { useParams } from 'react-router-dom'

export default function TeamForm() {
  const { id } = useParams()

  return (
    <>
      <h1>Team recent form</h1>
      <p>Team ID: {id}</p>
      <p>Will call GET /teams/{id}/form</p>
    </>
  )
}

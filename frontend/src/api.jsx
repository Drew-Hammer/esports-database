import { useEffect, useState } from 'react'

export function useApi(path) {
  const [state, setState] = useState({ data: null, loading: true, error: null })
  useEffect(() => {
    const controller = new AbortController()
    setState({ data: null, loading: true, error: null })
    fetch(`/api${path}`, { signal: controller.signal })
      .then(async (response) => {
        if (!response.ok) throw new Error(`API returned HTTP ${response.status}`)
        return response.json()
      })
      .then((data) => setState({ data, loading: false, error: null }))
      .catch((error) => {
        if (error.name !== 'AbortError') {
          setState({ data: null, loading: false, error: error.message })
        }
      })
    return () => controller.abort()
  }, [path])
  return state
}

// children must be a function: (data) => <JSX />
// so we never evaluate data.* while loading/error.
export function ApiState({ loading, error, data, children }) {
  if (loading) return <p role="status">Loading live database data…</p>
  if (error) {
    return (
      <p role="alert">
        Could not reach the API: {error}. Make sure Docker, ProxySQL, Redis, and
        the Go server are running.
      </p>
    )
  }
  if (data == null || (Array.isArray(data) && data.length === 0)) {
    return <p>No records found for this ID.</p>
  }
  return typeof children === 'function' ? children(data) : children
}

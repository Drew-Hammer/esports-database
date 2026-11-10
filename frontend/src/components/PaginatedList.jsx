import { useEffect, useState } from 'react'

const DEFAULT_PAGE_SIZE = 10

export default function PaginatedList({
  items,
  pageSize = DEFAULT_PAGE_SIZE,
  resetKey,
  children,
}) {
  const [page, setPage] = useState(0)
  const total = items.length
  const pageCount = Math.max(1, Math.ceil(total / pageSize))

  useEffect(() => {
    setPage(0)
  }, [resetKey, pageSize, total])

  const safePage = Math.min(page, pageCount - 1)
  const start = safePage * pageSize
  const pageItems = items.slice(start, start + pageSize)
  const end = Math.min(start + pageSize, total)

  return (
    <div className="paginated-list">
      {children(pageItems)}

      <div className="pagination-bar">
        <span className="pagination-meta">
          {total === 0
            ? '0 items'
            : `Showing ${start + 1}–${end} of ${total}`}
        </span>
        <div className="pagination-controls">
          <button
            type="button"
            className="pagination-button"
            disabled={safePage <= 0}
            onClick={() => setPage((p) => Math.max(0, p - 1))}
          >
            Previous
          </button>
          <span className="pagination-page">
            Page {safePage + 1} / {pageCount}
          </span>
          <button
            type="button"
            className="pagination-button"
            disabled={safePage >= pageCount - 1}
            onClick={() => setPage((p) => Math.min(pageCount - 1, p + 1))}
          >
            Next
          </button>
        </div>
      </div>
    </div>
  )
}

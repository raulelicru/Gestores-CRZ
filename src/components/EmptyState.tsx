import type { ReactNode } from 'react'

export function EmptyState({
  title,
  children,
  icon = '📭',
}: {
  title: string
  children?: ReactNode
  icon?: string
}) {
  return (
    <div className="card flex flex-col items-center gap-2 py-12 text-center">
      <div className="text-4xl" aria-hidden>
        {icon}
      </div>
      <h2 className="text-lg font-semibold text-slate-800">{title}</h2>
      {children && <p className="max-w-xs text-sm text-slate-500">{children}</p>}
    </div>
  )
}

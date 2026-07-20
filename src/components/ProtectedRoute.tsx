import type { ReactNode } from 'react'
import { Navigate } from 'react-router-dom'
import { useAuth } from '../hooks/useAuth'
import { Spinner } from './Spinner'

export function ProtectedRoute({ children }: { children: ReactNode }) {
  const { session, cargando } = useAuth()

  if (cargando) return <Spinner label="Verificando sesión…" />
  if (!session) return <Navigate to="/login" replace />

  return <>{children}</>
}

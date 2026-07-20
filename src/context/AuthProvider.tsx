import {
  createContext,
  useCallback,
  useEffect,
  useMemo,
  useRef,
  useState,
  type ReactNode,
} from 'react'
import type { Session } from '@supabase/supabase-js'
import { supabase, limpiarDatosLocales } from '../lib/supabaseClient'
import { env } from '../lib/env'
import type { Gestor } from '../lib/types'

interface AuthState {
  session: Session | null
  perfil: Gestor | null
  cargando: boolean
  signOut: () => Promise<void>
}

// eslint-disable-next-line react-refresh/only-export-components
export const AuthContext = createContext<AuthState | undefined>(undefined)

const ACTIVIDAD_EVENTOS = ['mousedown', 'keydown', 'touchstart', 'scroll', 'visibilitychange']

export function AuthProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Session | null>(null)
  const [perfil, setPerfil] = useState<Gestor | null>(null)
  const [cargando, setCargando] = useState(true)
  const timerRef = useRef<ReturnType<typeof setTimeout> | null>(null)

  const signOut = useCallback(async () => {
    await supabase.auth.signOut()
    await limpiarDatosLocales()
    setPerfil(null)
  }, [])

  // Carga inicial de la sesión + suscripción a cambios de auth.
  useEffect(() => {
    supabase.auth.getSession().then(({ data }) => {
      setSession(data.session)
      setCargando(false)
    })

    const { data: sub } = supabase.auth.onAuthStateChange((_event, s) => {
      setSession(s)
    })
    return () => sub.subscription.unsubscribe()
  }, [])

  // Al tener sesión, cargamos el perfil (gestor) para conocer rol y zona.
  useEffect(() => {
    if (!session?.user) {
      setPerfil(null)
      return
    }
    let activo = true
    supabase
      .from('gestores')
      .select('*')
      .eq('id', session.user.id)
      .single()
      .then(({ data }) => {
        if (activo) setPerfil((data as Gestor) ?? null)
      })
    return () => {
      activo = false
    }
  }, [session])

  // Auto-logout por inactividad (dato sensible: cerramos sesión y purgamos).
  useEffect(() => {
    if (!session) return
    const timeoutMs = Math.max(1, env.inactivityTimeoutMin) * 60_000

    const reset = () => {
      if (timerRef.current) clearTimeout(timerRef.current)
      timerRef.current = setTimeout(() => {
        void signOut()
      }, timeoutMs)
    }

    ACTIVIDAD_EVENTOS.forEach((e) => window.addEventListener(e, reset, { passive: true }))
    reset()

    return () => {
      ACTIVIDAD_EVENTOS.forEach((e) => window.removeEventListener(e, reset))
      if (timerRef.current) clearTimeout(timerRef.current)
    }
  }, [session, signOut])

  const value = useMemo<AuthState>(
    () => ({ session, perfil, cargando, signOut }),
    [session, perfil, cargando, signOut],
  )

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>
}

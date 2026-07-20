import { useAuth } from '../hooks/useAuth'
import { useRutaHoy } from '../hooks/useRutaHoy'
import { ParadaCard } from '../components/ParadaCard'
import { Spinner } from '../components/Spinner'
import { EmptyState } from '../components/EmptyState'

const fechaLarga = new Intl.DateTimeFormat('es-MX', {
  weekday: 'long',
  day: 'numeric',
  month: 'long',
})

export function RutaHoyPage() {
  const { perfil, signOut } = useAuth()
  const esSupervisor = perfil?.rol === 'supervisor'
  const { data, isLoading, isError, refetch, isFetching } = useRutaHoy(
    esSupervisor ? undefined : perfil?.id,
  )

  const paradas = data?.paradas ?? []
  const visitadas = paradas.filter((p) => p.visita !== null).length
  const total = paradas.length
  const indiceActual = paradas.findIndex((p) => p.visita === null)

  return (
    <div className="mx-auto min-h-screen max-w-md">
      <header className="sticky top-0 z-10 flex items-center justify-between gap-3 border-b border-slate-100 bg-slate-50/90 px-4 py-3 backdrop-blur">
        <div className="min-w-0">
          <p className="truncate text-sm text-slate-500">
            {perfil ? `Hola, ${perfil.nombre.split(' ')[0]}` : '…'}
            {perfil?.zona ? ` · ${perfil.zona}` : ''}
          </p>
          <h1 className="truncate text-lg font-bold capitalize text-slate-900">
            {fechaLarga.format(new Date())}
          </h1>
        </div>
        <button onClick={() => void signOut()} className="btn-ghost !px-3 !py-2 text-sm">
          Salir
        </button>
      </header>

      <main className="flex flex-col gap-3 p-4">
        {esSupervisor ? (
          <EmptyState title="Panel de supervisor" icon="🗺️">
            El tablero de cumplimiento y el mapa por zonas llegan en la Fase 4. Por ahora
            este perfil es de supervisión; los gestores ven aquí su ruta del día.
          </EmptyState>
        ) : isLoading ? (
          <Spinner label="Cargando tu ruta…" />
        ) : isError ? (
          <EmptyState title="No se pudo cargar la ruta" icon="⚠️">
            Revisa tu conexión e inténtalo de nuevo.
          </EmptyState>
        ) : total === 0 ? (
          <EmptyState title="Sin ruta para hoy" icon="✅">
            No tienes paradas asignadas hoy. Si esperabas una ruta, avísale a tu supervisor.
          </EmptyState>
        ) : (
          <>
            <section className="card flex items-center justify-between">
              <div>
                <p className="text-sm text-slate-500">Progreso del día</p>
                <p className="text-2xl font-bold text-slate-900">
                  {visitadas}
                  <span className="text-base font-medium text-slate-400"> / {total}</span>
                </p>
              </div>
              <div className="flex flex-col items-end gap-1">
                <div className="h-2 w-28 overflow-hidden rounded-full bg-slate-100">
                  <div
                    className="h-full rounded-full bg-brand-600 transition-all"
                    style={{ width: `${total ? (visitadas / total) * 100 : 0}%` }}
                  />
                </div>
                <button
                  onClick={() => void refetch()}
                  className="text-xs font-medium text-brand-700 disabled:opacity-50"
                  disabled={isFetching}
                >
                  {isFetching ? 'Actualizando…' : 'Actualizar'}
                </button>
              </div>
            </section>

            <ol className="flex flex-col gap-3">
              {paradas.map((parada, i) => (
                <ParadaCard key={parada.cliente.id} parada={parada} esActual={i === indiceActual} />
              ))}
            </ol>

            <p className="px-1 pt-2 text-center text-xs text-slate-400">
              La navegación guiada y el registro de visitas se activan en la Fase 3.
            </p>
          </>
        )}
      </main>
    </div>
  )
}

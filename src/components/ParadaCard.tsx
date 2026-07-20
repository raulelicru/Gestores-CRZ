import type { Parada, ResultadoVisita } from '../lib/types'

const mxn = new Intl.NumberFormat('es-MX', {
  style: 'currency',
  currency: 'MXN',
  maximumFractionDigits: 0,
})

const RESULTADO_LABEL: Record<ResultadoVisita, string> = {
  contacto: 'Contacto',
  no_contacto: 'Sin contacto',
  promesa: 'Promesa de pago',
  pago: 'Pago',
  negativa: 'Negativa',
  no_localizado: 'No localizado',
}

const RESULTADO_TONO: Record<ResultadoVisita, string> = {
  contacto: 'bg-sky-100 text-sky-800',
  no_contacto: 'bg-slate-100 text-slate-600',
  promesa: 'bg-amber-100 text-amber-800',
  pago: 'bg-emerald-100 text-emerald-800',
  negativa: 'bg-rose-100 text-rose-800',
  no_localizado: 'bg-slate-100 text-slate-600',
}

export function ParadaCard({ parada, esActual }: { parada: Parada; esActual: boolean }) {
  const { cliente, visita, orden } = parada
  const visitado = visita !== null

  return (
    <li
      className={[
        'card flex gap-3',
        esActual ? 'ring-2 ring-brand-600' : '',
        visitado ? 'opacity-70' : '',
      ].join(' ')}
    >
      <div
        className={[
          'flex h-9 w-9 shrink-0 items-center justify-center rounded-full text-sm font-bold',
          esActual ? 'bg-brand-700 text-white' : 'bg-slate-100 text-slate-600',
        ].join(' ')}
        aria-hidden
      >
        {orden}
      </div>

      <div className="min-w-0 flex-1">
        <div className="flex items-start justify-between gap-2">
          <div className="min-w-0">
            <p className="truncate font-semibold text-slate-900">{cliente.nombre}</p>
            <p className="truncate text-sm text-slate-500">{cliente.direccion_texto}</p>
          </div>
          {esActual && !visitado && (
            <span className="shrink-0 rounded-full bg-brand-100 px-2 py-0.5 text-xs font-semibold text-brand-800">
              Parada actual
            </span>
          )}
        </div>

        <div className="mt-2 flex flex-wrap items-center gap-x-4 gap-y-1 text-sm">
          <span className="font-semibold text-slate-900">{mxn.format(cliente.saldo)}</span>
          <span className="text-slate-500">
            {cliente.dias_mora} {cliente.dias_mora === 1 ? 'día' : 'días'} de mora
          </span>
          {visita ? (
            <span
              className={`rounded-full px-2 py-0.5 text-xs font-medium ${RESULTADO_TONO[visita.resultado]}`}
            >
              {RESULTADO_LABEL[visita.resultado]}
            </span>
          ) : (
            <span className="rounded-full bg-slate-100 px-2 py-0.5 text-xs font-medium text-slate-500">
              Pendiente
            </span>
          )}
        </div>
      </div>
    </li>
  )
}

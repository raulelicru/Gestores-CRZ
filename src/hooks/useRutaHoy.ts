import { useQuery } from '@tanstack/react-query'
import { supabase } from '../lib/supabaseClient'
import type { Cliente, Parada, Ruta, Visita } from '../lib/types'

/** Fecha local en formato YYYY-MM-DD (zona horaria del dispositivo). */
function hoyISO(): string {
  const d = new Date()
  const off = d.getTimezoneOffset()
  return new Date(d.getTime() - off * 60_000).toISOString().slice(0, 10)
}

export interface RutaHoy {
  ruta: Ruta | null
  paradas: Parada[]
}

/**
 * Lee la ruta YA construida del gestor para hoy (no dispara ningún cálculo).
 * Minimización: solo baja los clientes de la ruta del día, no la cartera completa.
 * RLS garantiza que solo se devuelven datos del propio gestor.
 */
async function fetchRutaHoy(gestorId: string): Promise<RutaHoy> {
  const fecha = hoyISO()

  const { data: rutaRow, error: rutaErr } = await supabase
    .from('rutas')
    .select('*')
    .eq('gestor_id', gestorId)
    .eq('fecha', fecha)
    .maybeSingle()

  if (rutaErr) throw rutaErr
  if (!rutaRow) return { ruta: null, paradas: [] }

  const ruta = rutaRow as Ruta
  const ordenIds = Array.isArray(ruta.orden) ? ruta.orden : []
  if (ordenIds.length === 0) return { ruta, paradas: [] }

  const [{ data: clientes, error: cliErr }, { data: visitas, error: visErr }] =
    await Promise.all([
      supabase.from('clientes').select('*').in('id', ordenIds),
      supabase
        .from('visitas')
        .select('*')
        .eq('gestor_id', gestorId)
        .in('cliente_id', ordenIds)
        .gte('timestamp', `${fecha}T00:00:00`),
    ])

  if (cliErr) throw cliErr
  if (visErr) throw visErr

  const clientePorId = new Map((clientes as Cliente[]).map((c) => [c.id, c]))
  // Última visita del día por cliente.
  const visitaPorCliente = new Map<string, Visita>()
  for (const v of (visitas as Visita[]) ?? []) {
    const prev = visitaPorCliente.get(v.cliente_id)
    if (!prev || v.timestamp > prev.timestamp) visitaPorCliente.set(v.cliente_id, v)
  }

  const paradas: Parada[] = ordenIds
    .map((id, i) => {
      const cliente = clientePorId.get(id)
      if (!cliente) return null
      return {
        orden: i + 1,
        cliente,
        visita: visitaPorCliente.get(id) ?? null,
      } satisfies Parada
    })
    .filter((p): p is Parada => p !== null)

  return { ruta, paradas }
}

export function useRutaHoy(gestorId: string | undefined) {
  return useQuery({
    queryKey: ['ruta-hoy', gestorId, hoyISO()],
    queryFn: () => fetchRutaHoy(gestorId as string),
    enabled: Boolean(gestorId),
    staleTime: 60_000,
  })
}

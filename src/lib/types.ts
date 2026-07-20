/**
 * Tipos del dominio, alineados con el schema de Supabase (supabase/migrations).
 * En fases posteriores se pueden reemplazar por tipos autogenerados
 * (`supabase gen types typescript`).
 */

export type Rol = 'gestor' | 'supervisor'

export type EstadoRuta = 'pendiente' | 'en_progreso' | 'completada'

export type ResultadoVisita =
  | 'contacto'
  | 'no_contacto'
  | 'promesa'
  | 'pago'
  | 'negativa'
  | 'no_localizado'

export interface Gestor {
  id: string
  nombre: string
  email: string
  zona: string | null
  rol: Rol
  created_at: string
}

export interface Cliente {
  id: string
  nombre: string
  direccion_texto: string
  lat: number | null
  lng: number | null
  geocode_confianza: number | null
  saldo: number
  dias_mora: number
  prob_pago: number
  prioridad: number | null
  zona: string | null
  gestor_id: string | null
  created_at: string
}

export interface Ruta {
  id: string
  gestor_id: string
  fecha: string // YYYY-MM-DD
  orden: string[] // secuencia de cliente_id ya optimizada
  estado: EstadoRuta
  generada_en: string
}

export interface Visita {
  id: string
  cliente_id: string
  gestor_id: string
  timestamp: string
  lat_captura: number | null
  lng_captura: number | null
  distancia_a_cliente_m: number | null
  resultado: ResultadoVisita
  monto_promesa: number | null
  monto_pago: number | null
  notas: string | null
  foto_url: string | null
  ubicacion_sospechosa: boolean
}

/** Parada de la ruta del día: cliente + su posición en el orden + última visita. */
export interface Parada {
  orden: number
  cliente: Cliente
  visita: Visita | null
}

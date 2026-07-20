import { createClient } from '@supabase/supabase-js'
import { env } from './env'

/**
 * Cliente Supabase para el navegador. Usa exclusivamente la anon/publishable key.
 * RLS protege los datos; nunca se expone la service_role en el cliente.
 */
export const supabase = createClient(env.supabaseUrl, env.supabaseAnonKey, {
  auth: {
    persistSession: true,
    autoRefreshToken: true,
    detectSessionInUrl: true,
  },
})

/**
 * Minimización de datos en dispositivo: al cerrar sesión limpiamos
 * cualquier rastro local (la cola offline cifrada se purga en Fase 4).
 */
export async function limpiarDatosLocales() {
  try {
    // supabase-js ya limpia su sesión en signOut; forzamos por si acaso.
    Object.keys(localStorage)
      .filter((k) => k.startsWith('sb-') || k.startsWith('gcrz-'))
      .forEach((k) => localStorage.removeItem(k))
  } catch {
    /* localStorage puede no estar disponible en algunos contextos */
  }
}

/**
 * Lee y valida las variables de entorno del cliente.
 * En el frontend SOLO va la anon/publishable key de Supabase.
 * La service_role nunca debe existir aquí.
 */
function required(name: keyof ImportMetaEnv): string {
  const value = import.meta.env[name]
  if (!value) {
    throw new Error(
      `Falta la variable de entorno ${name}. Copia .env.example a .env y complétala.`,
    )
  }
  return value
}

export const env = {
  supabaseUrl: required('VITE_SUPABASE_URL'),
  supabaseAnonKey: required('VITE_SUPABASE_ANON_KEY'),
  tomtomKey: import.meta.env.VITE_TOMTOM_KEY ?? '',
  inactivityTimeoutMin: Number(import.meta.env.VITE_INACTIVITY_TIMEOUT_MIN ?? '15'),
}

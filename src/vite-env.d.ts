/// <reference types="vite/client" />
/// <reference types="vite-plugin-pwa/client" />

interface ImportMetaEnv {
  readonly VITE_SUPABASE_URL: string
  readonly VITE_SUPABASE_ANON_KEY: string
  readonly VITE_TOMTOM_KEY?: string
  readonly VITE_INACTIVITY_TIMEOUT_MIN?: string
}

interface ImportMeta {
  readonly env: ImportMetaEnv
}

# Gestores CRZ — Cobranza de campo (PWA)

Aplicación web **mobile-first (PWA)** para gestores de cobranza que hacen visitas
presenciales. El gestor inicia sesión y **su ruta del día ya está lista** (pre-asignada
y optimizada de antemano); la app lo guía parada por parada y registra el resultado de
cada visita con su ubicación GPS. Un supervisor asigna cartera y monitorea cumplimiento.

> Estado: **Fase 1** completa (scaffold + Supabase con schema/RLS/seed + login +
> pantalla "Mi ruta de hoy"). Las Fases 2–4 están descritas más abajo.

## Stack

- **Frontend:** React + Vite + TypeScript, Tailwind CSS, PWA instalable (`vite-plugin-pwa`).
- **Datos/Auth:** Supabase (Postgres + Auth + RLS). En el cliente solo la **anon/publishable key**.
- **Estado remoto:** TanStack Query.
- **Mapas y rutas (Fase 2+):** TomTom (Maps SDK for Web + Search/Geocoding + Routing con
  `computeBestOrder`), siempre server-side vía Edge Functions.

## Puesta en marcha

```bash
# 1. Dependencias
npm install

# 2. Variables de entorno
cp .env.example .env
#   VITE_SUPABASE_URL      -> URL del proyecto Supabase
#   VITE_SUPABASE_ANON_KEY -> anon/publishable key (NUNCA la service_role)

# 3. Desarrollo
npm run dev            # http://localhost:5173

# 4. Build de producción
npm run build && npm run preview
```

### Base de datos (Supabase)

Las migraciones y el seed viven en `supabase/`:

```
supabase/
├── migrations/
│   ├── 0001_schema.sql            # tablas + enums + índices
│   ├── 0002_rls.sql               # RLS + políticas por rol
│   ├── 0003_audit.sql             # tabla auditoría + triggers
│   └── 0004_harden_functions.sql  # helpers y trigger en schema `private` (no expuesto)
├── seed.sql                       # 1 supervisor, 2 gestores, 30 clientes CDMX, rutas del día
└── tests/
    └── rls_test.sql               # pruebas de las políticas RLS
```

Aplicar con la CLI de Supabase (o pegando el SQL en el SQL Editor):

```bash
supabase db push          # aplica migrations/
psql "$DATABASE_URL" -f supabase/seed.sql
psql "$DATABASE_URL" -f supabase/tests/rls_test.sql   # debe terminar sin errores
```

### Credenciales de demo (seed)

| Rol        | Email                | Password        |
|------------|----------------------|-----------------|
| Supervisor | `supervisor@crz.mx`  | `Cobranza2026!` |
| Gestor 1   | `gestor1@crz.mx`     | `Cobranza2026!` |
| Gestor 2   | `gestor2@crz.mx`     | `Cobranza2026!` |

Los 30 clientes están en colonias centrales de CDMX (Roma, Condesa, Doctores, Centro…)
con coordenadas reales. Cada gestor tiene 15 clientes y una ruta sembrada para *hoy*
con ~9 paradas.

## Modelo de datos

- `gestores` — perfil (1:1 con `auth.users`): nombre, email, zona, rol (`gestor` | `supervisor`).
- `clientes` — cartera: dirección, lat/lng, `geocode_confianza`, saldo, días de mora,
  `prob_pago`, prioridad, zona, `gestor_id`.
- `rutas` — una por gestor por día: `orden` (jsonb con la secuencia de `cliente_id` ya
  optimizada), estado, `generada_en`.
- `visitas` — resultado de cada visita: timestamp, lat/lng de captura, distancia al
  cliente, resultado, montos, notas, `ubicacion_sospechosa`.
- `auditoria` — bitácora de escrituras (quién editó qué y cuándo).

## Seguridad y privacidad (desde la Fase 1)

- **RLS activado** en todas las tablas:
  - Gestor: solo su cartera, sus rutas y sus visitas.
  - Supervisor: solo lo de su zona.
  - Bitácora de auditoría: solo lectura para supervisores.
- Los **helpers RLS** (`mi_rol`, `mi_zona`, `es_supervisor`, `puede_ver_gestor`) y el
  **trigger de auditoría** viven en el schema `private`, que PostgREST **no expone** como
  API — no son invocables como RPC.
- En el frontend **solo** va la anon key; la `service_role` nunca llega al cliente.
- Al cerrar sesión (manual o **auto-logout por inactividad**) se purgan los datos locales.
- Minimización: la app baja **solo la ruta del día**, no la cartera completa.

### Pendiente de configurar en el panel de Supabase

- **Auth → Leaked password protection**: actívalo (comprueba contra HaveIBeenPwned).
  No se puede activar por SQL; es un toggle del proyecto.

## Roadmap

- **Fase 1 (hecha):** scaffold + Supabase (schema + RLS + seed) + login + "Mi ruta de hoy".
- **Fase 2:** geocodificación server-side + Edge Function programada (cron) que genera y
  guarda la ruta optimizada (valor → selección; geografía → orden con TomTom) + mapa TomTom.
- **Fase 3:** vista guiada (parada actual/siguiente + deep link a navegación nativa) +
  registro de visita con GPS, cálculo de distancia y control anti-fraude (>200 m).
- **Fase 4:** PWA/offline con cola de sincronización cifrada + tablero del supervisor.

-- ─────────────────────────────────────────────────────────────
-- 0001_schema.sql — Gestores CRZ
-- Tablas base: gestores, clientes, rutas, visitas.
-- (RLS y auditoría se activan en migraciones 0002 y 0003.)
-- ─────────────────────────────────────────────────────────────

create extension if not exists pgcrypto;

-- ── Enums ────────────────────────────────────────────────────
do $$ begin
  create type rol_gestor as enum ('gestor', 'supervisor');
exception when duplicate_object then null; end $$;

do $$ begin
  create type estado_ruta as enum ('pendiente', 'en_progreso', 'completada');
exception when duplicate_object then null; end $$;

do $$ begin
  create type resultado_visita as enum (
    'contacto', 'no_contacto', 'promesa', 'pago', 'negativa', 'no_localizado'
  );
exception when duplicate_object then null; end $$;

-- ── gestores (1:1 con auth.users) ────────────────────────────
create table if not exists public.gestores (
  id         uuid primary key references auth.users (id) on delete cascade,
  nombre     text not null,
  email      text not null unique,
  zona       text,
  rol        rol_gestor not null default 'gestor',
  created_at timestamptz not null default now()
);
comment on table public.gestores is 'Perfil de gestor/supervisor, ligado a auth.users por id.';

-- ── clientes (cartera) ───────────────────────────────────────
create table if not exists public.clientes (
  id                uuid primary key default gen_random_uuid(),
  nombre            text not null,
  direccion_texto   text not null,
  lat               double precision,
  lng               double precision,
  geocode_confianza numeric,               -- 0..1, se llena en la Fase 2
  saldo             numeric(12, 2) not null default 0,
  dias_mora         integer not null default 0,
  prob_pago         numeric not null default 0.5, -- 0..1
  prioridad         integer,               -- score derivado (Fase 2)
  zona              text,
  gestor_id         uuid references public.gestores (id) on delete set null,
  created_at        timestamptz not null default now(),
  constraint prob_pago_rango check (prob_pago >= 0 and prob_pago <= 1),
  constraint confianza_rango check (
    geocode_confianza is null or (geocode_confianza >= 0 and geocode_confianza <= 1)
  )
);
create index if not exists idx_clientes_gestor on public.clientes (gestor_id);
create index if not exists idx_clientes_zona on public.clientes (zona);

-- ── rutas (una por gestor por día) ───────────────────────────
create table if not exists public.rutas (
  id          uuid primary key default gen_random_uuid(),
  gestor_id   uuid not null references public.gestores (id) on delete cascade,
  fecha       date not null,
  orden       jsonb not null default '[]'::jsonb, -- ["cliente_id", ...] ya optimizado
  estado      estado_ruta not null default 'pendiente',
  generada_en timestamptz not null default now(),
  unique (gestor_id, fecha)
);
create index if not exists idx_rutas_gestor_fecha on public.rutas (gestor_id, fecha);

-- ── visitas ──────────────────────────────────────────────────
create table if not exists public.visitas (
  id                     uuid primary key default gen_random_uuid(),
  cliente_id             uuid not null references public.clientes (id) on delete cascade,
  gestor_id              uuid not null references public.gestores (id) on delete cascade,
  timestamp              timestamptz not null default now(),
  lat_captura            double precision,
  lng_captura            double precision,
  distancia_a_cliente_m  numeric,
  resultado              resultado_visita not null,
  monto_promesa          numeric(12, 2),
  monto_pago             numeric(12, 2),
  notas                  text,
  foto_url               text,
  ubicacion_sospechosa   boolean not null default false
);
create index if not exists idx_visitas_gestor on public.visitas (gestor_id);
create index if not exists idx_visitas_cliente on public.visitas (cliente_id);
create index if not exists idx_visitas_timestamp on public.visitas ("timestamp");

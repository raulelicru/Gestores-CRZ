-- ─────────────────────────────────────────────────────────────
-- 0002_rls.sql — Row Level Security
-- Reglas:
--   · Gestor: solo su propia cartera, sus rutas y sus visitas.
--   · Supervisor: solo lo de su zona.
-- Los helpers son SECURITY DEFINER para leer `gestores` sin recursión
-- de políticas (una policy sobre gestores que consultara gestores se
-- llamaría a sí misma).
-- ─────────────────────────────────────────────────────────────

-- ── Helpers ──────────────────────────────────────────────────
create or replace function public.mi_rol()
returns rol_gestor
language sql
stable
security definer
set search_path = public
as $$
  select rol from public.gestores where id = auth.uid();
$$;

create or replace function public.mi_zona()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select zona from public.gestores where id = auth.uid();
$$;

create or replace function public.es_supervisor()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(public.mi_rol() = 'supervisor', false);
$$;

-- ¿El usuario actual puede ver los datos de este gestor?
-- (es él mismo, o es supervisor de la misma zona)
create or replace function public.puede_ver_gestor(target uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select
    auth.uid() = target
    or (
      public.es_supervisor()
      and public.mi_zona() is not distinct from
          (select zona from public.gestores where id = target)
    );
$$;

grant execute on function public.mi_rol() to authenticated;
grant execute on function public.mi_zona() to authenticated;
grant execute on function public.es_supervisor() to authenticated;
grant execute on function public.puede_ver_gestor(uuid) to authenticated;

-- ── Activar RLS ──────────────────────────────────────────────
alter table public.gestores enable row level security;
alter table public.clientes enable row level security;
alter table public.rutas    enable row level security;
alter table public.visitas  enable row level security;

-- ── gestores ─────────────────────────────────────────────────
drop policy if exists gestores_select on public.gestores;
create policy gestores_select on public.gestores
  for select to authenticated
  using (public.puede_ver_gestor(id));

-- ── clientes ─────────────────────────────────────────────────
-- Gestor ve su cartera; supervisor ve la cartera de su zona.
drop policy if exists clientes_select on public.clientes;
create policy clientes_select on public.clientes
  for select to authenticated
  using (
    gestor_id = auth.uid()
    or (public.es_supervisor() and zona is not distinct from public.mi_zona())
  );

-- Corrección de pin / datos: gestor sobre su cartera, supervisor sobre su zona.
drop policy if exists clientes_update on public.clientes;
create policy clientes_update on public.clientes
  for update to authenticated
  using (
    gestor_id = auth.uid()
    or (public.es_supervisor() and zona is not distinct from public.mi_zona())
  )
  with check (
    gestor_id = auth.uid()
    or (public.es_supervisor() and zona is not distinct from public.mi_zona())
  );

-- Alta de clientes: solo supervisor, dentro de su zona.
drop policy if exists clientes_insert on public.clientes;
create policy clientes_insert on public.clientes
  for insert to authenticated
  with check (public.es_supervisor() and zona is not distinct from public.mi_zona());

-- ── rutas ────────────────────────────────────────────────────
drop policy if exists rutas_select on public.rutas;
create policy rutas_select on public.rutas
  for select to authenticated
  using (public.puede_ver_gestor(gestor_id));

-- El gestor puede actualizar el estado de su propia ruta.
drop policy if exists rutas_update on public.rutas;
create policy rutas_update on public.rutas
  for update to authenticated
  using (gestor_id = auth.uid())
  with check (gestor_id = auth.uid());

-- ── visitas ──────────────────────────────────────────────────
drop policy if exists visitas_select on public.visitas;
create policy visitas_select on public.visitas
  for select to authenticated
  using (public.puede_ver_gestor(gestor_id));

-- El gestor registra únicamente sus propias visitas.
drop policy if exists visitas_insert on public.visitas;
create policy visitas_insert on public.visitas
  for insert to authenticated
  with check (gestor_id = auth.uid());

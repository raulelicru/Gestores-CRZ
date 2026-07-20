-- ─────────────────────────────────────────────────────────────
-- 0003_audit.sql — Auditoría
-- Registra quién editó qué y cuándo (INSERT/UPDATE/DELETE) sobre las
-- tablas sensibles. La auditoría de LECTURAS de PII se hace en la capa
-- de Edge Functions (Fase 2+), donde pasa el acceso a datos sensibles.
-- ─────────────────────────────────────────────────────────────

create table if not exists public.auditoria (
  id          bigint generated always as identity primary key,
  actor_id    uuid,                 -- auth.uid() del que ejecutó la acción
  accion      text not null,        -- INSERT | UPDATE | DELETE
  tabla       text not null,
  registro_id text,
  detalle     jsonb,
  created_at  timestamptz not null default now()
);
create index if not exists idx_auditoria_tabla on public.auditoria (tabla, created_at desc);
create index if not exists idx_auditoria_actor on public.auditoria (actor_id, created_at desc);

-- Trigger genérico. SECURITY DEFINER para poder insertar en auditoria
-- aunque la tabla tenga RLS y el rol del cliente no tenga policy de INSERT.
create or replace function public.fn_auditoria()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_registro_id text;
  v_detalle jsonb;
begin
  if tg_op = 'DELETE' then
    v_registro_id := (old.id)::text;
    v_detalle := to_jsonb(old);
  else
    v_registro_id := (new.id)::text;
    v_detalle := to_jsonb(new);
  end if;

  insert into public.auditoria (actor_id, accion, tabla, registro_id, detalle)
  values (auth.uid(), tg_op, tg_table_name, v_registro_id, v_detalle);

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_audit_clientes on public.clientes;
create trigger trg_audit_clientes
  after insert or update or delete on public.clientes
  for each row execute function public.fn_auditoria();

drop trigger if exists trg_audit_rutas on public.rutas;
create trigger trg_audit_rutas
  after insert or update or delete on public.rutas
  for each row execute function public.fn_auditoria();

drop trigger if exists trg_audit_visitas on public.visitas;
create trigger trg_audit_visitas
  after insert or update or delete on public.visitas
  for each row execute function public.fn_auditoria();

drop trigger if exists trg_audit_gestores on public.gestores;
create trigger trg_audit_gestores
  after insert or update or delete on public.gestores
  for each row execute function public.fn_auditoria();

-- ── RLS de auditoria ─────────────────────────────────────────
alter table public.auditoria enable row level security;

-- Solo supervisores pueden leer la bitácora. Nadie inserta directo desde
-- el cliente: los INSERT llegan por el trigger (SECURITY DEFINER).
drop policy if exists auditoria_select on public.auditoria;
create policy auditoria_select on public.auditoria
  for select to authenticated
  using (public.es_supervisor());

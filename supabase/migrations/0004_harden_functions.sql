-- ─────────────────────────────────────────────────────────────
-- 0004_harden_functions.sql — Endurecimiento
-- Los helpers RLS son SECURITY DEFINER. Si viven en `public` quedan
-- expuestos como RPC (/rest/v1/rpc/...). Los movemos a un schema
-- `private` que PostgREST no expone, y bloqueamos el trigger de auditoría
-- para que no sea invocable como RPC.
-- ─────────────────────────────────────────────────────────────

create schema if not exists private;
grant usage on schema private to authenticated;

-- ── Helpers en `private` (fully-qualified para evitar depender del search_path) ──
create or replace function private.mi_rol()
returns rol_gestor language sql stable security definer set search_path = public as $$
  select rol from public.gestores where id = auth.uid();
$$;

create or replace function private.mi_zona()
returns text language sql stable security definer set search_path = public as $$
  select zona from public.gestores where id = auth.uid();
$$;

create or replace function private.es_supervisor()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(private.mi_rol() = 'supervisor', false);
$$;

create or replace function private.puede_ver_gestor(target uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select
    auth.uid() = target
    or (
      private.es_supervisor()
      and private.mi_zona() is not distinct from
          (select zona from public.gestores where id = target)
    );
$$;

revoke all on function private.mi_rol() from public;
revoke all on function private.mi_zona() from public;
revoke all on function private.es_supervisor() from public;
revoke all on function private.puede_ver_gestor(uuid) from public;
grant execute on function private.mi_rol() to authenticated;
grant execute on function private.mi_zona() to authenticated;
grant execute on function private.es_supervisor() to authenticated;
grant execute on function private.puede_ver_gestor(uuid) to authenticated;

-- ── Re-apuntar las políticas a private.* ─────────────────────
drop policy if exists gestores_select on public.gestores;
create policy gestores_select on public.gestores
  for select to authenticated using (private.puede_ver_gestor(id));

drop policy if exists clientes_select on public.clientes;
create policy clientes_select on public.clientes
  for select to authenticated
  using (
    gestor_id = auth.uid()
    or (private.es_supervisor() and zona is not distinct from private.mi_zona())
  );

drop policy if exists clientes_update on public.clientes;
create policy clientes_update on public.clientes
  for update to authenticated
  using (
    gestor_id = auth.uid()
    or (private.es_supervisor() and zona is not distinct from private.mi_zona())
  )
  with check (
    gestor_id = auth.uid()
    or (private.es_supervisor() and zona is not distinct from private.mi_zona())
  );

drop policy if exists clientes_insert on public.clientes;
create policy clientes_insert on public.clientes
  for insert to authenticated
  with check (private.es_supervisor() and zona is not distinct from private.mi_zona());

drop policy if exists rutas_select on public.rutas;
create policy rutas_select on public.rutas
  for select to authenticated using (private.puede_ver_gestor(gestor_id));

drop policy if exists visitas_select on public.visitas;
create policy visitas_select on public.visitas
  for select to authenticated using (private.puede_ver_gestor(gestor_id));

drop policy if exists auditoria_select on public.auditoria;
create policy auditoria_select on public.auditoria
  for select to authenticated using (private.es_supervisor());

-- ── Eliminar los helpers públicos expuestos ──────────────────
drop function if exists public.puede_ver_gestor(uuid);
drop function if exists public.es_supervisor();
drop function if exists public.mi_zona();
drop function if exists public.mi_rol();

-- ── El trigger de auditoría tampoco debe ser invocable como RPC ──
-- Lo movemos a `private` (no expuesto por PostgREST) y recableamos los
-- triggers. El trigger sigue disparándose normalmente.
create or replace function private.fn_auditoria()
returns trigger language plpgsql security definer set search_path = public as $$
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

  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;
revoke all on function private.fn_auditoria() from public;

drop trigger if exists trg_audit_clientes on public.clientes;
create trigger trg_audit_clientes after insert or update or delete on public.clientes
  for each row execute function private.fn_auditoria();

drop trigger if exists trg_audit_rutas on public.rutas;
create trigger trg_audit_rutas after insert or update or delete on public.rutas
  for each row execute function private.fn_auditoria();

drop trigger if exists trg_audit_visitas on public.visitas;
create trigger trg_audit_visitas after insert or update or delete on public.visitas
  for each row execute function private.fn_auditoria();

drop trigger if exists trg_audit_gestores on public.gestores;
create trigger trg_audit_gestores after insert or update or delete on public.gestores
  for each row execute function private.fn_auditoria();

drop function if exists public.fn_auditoria();

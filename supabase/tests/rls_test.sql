-- ─────────────────────────────────────────────────────────────
-- rls_test.sql — Pruebas de las políticas RLS de Gestores CRZ
--
-- Simula sesiones reales cambiando el rol a `authenticated` y las claims
-- del JWT (auth.uid()). Cada aserción lanza una excepción si falla.
-- Toda la prueba corre dentro de una transacción con ROLLBACK: no deja
-- rastro en la base.
--
-- Cómo correr:
--   psql "$DATABASE_URL" -f supabase/tests/rls_test.sql
--   (o pegarlo en el SQL Editor de Supabase)
--
-- Requiere que el schema (0001), RLS (0002), auditoría (0003) y el seed
-- estén aplicados.
-- ─────────────────────────────────────────────────────────────

begin;

create or replace function pg_temp.assert(cond boolean, msg text)
returns void language plpgsql as $$
begin
  if cond is not true then
    raise exception 'FALLO RLS ✗ %', msg;
  end if;
  raise notice 'OK ✓ %', msg;
end $$;

-- IDs del seed
--   supervisor: 1111...  gestor1: 2222...  gestor2: 3333...
--   clientes g1: ...0001..0015   clientes g2: ...0016..0030

-- Cliente en OTRA zona, para probar el filtrado por zona del supervisor.
insert into public.clientes (id, nombre, direccion_texto, saldo, zona, gestor_id)
values ('c0000000-0000-4000-8000-000000000099', 'Cliente Otra Zona',
        'Calle X 1, Otra Zona', 1000, 'GDL Centro', null);

-- ╭─────────────────────────────────────────────────────────╮
-- │ GESTOR 1                                                 │
-- ╰─────────────────────────────────────────────────────────╯
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}', true);

select pg_temp.assert((select count(*) from public.clientes) = 15,
  'gestor1 ve exactamente su cartera (15 clientes)');
select pg_temp.assert((select count(*) from public.clientes
  where gestor_id = '33333333-3333-4333-8333-333333333333') = 0,
  'gestor1 NO ve la cartera del gestor2');
select pg_temp.assert((select count(*) from public.rutas) = 1,
  'gestor1 solo ve su ruta');
select pg_temp.assert((select public.es_supervisor()) = false,
  'gestor1 no es supervisor');
select pg_temp.assert((select count(*) from public.auditoria) = 0,
  'gestor1 NO puede leer la bitácora de auditoría');

-- Negativo: gestor1 no puede registrar una visita a nombre de otro gestor.
do $$
begin
  begin
    insert into public.visitas (cliente_id, gestor_id, resultado)
    values ('c0000000-0000-4000-8000-000000000016',
            '33333333-3333-4333-8333-333333333333', 'contacto');
    raise exception 'FALLO RLS ✗ gestor1 pudo insertar una visita ajena';
  exception when insufficient_privilege then
    raise notice 'OK ✓ gestor1 no puede insertar visitas de otro gestor';
  end;
end $$;

-- Positivo: gestor1 sí puede registrar su propia visita.
do $$
begin
  insert into public.visitas (cliente_id, gestor_id, resultado)
  values ('c0000000-0000-4000-8000-000000000001',
          '22222222-2222-4222-8222-222222222222', 'contacto');
  raise notice 'OK ✓ gestor1 registra su propia visita';
end $$;

-- ╭─────────────────────────────────────────────────────────╮
-- │ GESTOR 2                                                 │
-- ╰─────────────────────────────────────────────────────────╯
select set_config('request.jwt.claims',
  '{"sub":"33333333-3333-4333-8333-333333333333","role":"authenticated"}', true);

select pg_temp.assert((select count(*) from public.clientes) = 15,
  'gestor2 ve exactamente su cartera (15 clientes)');
select pg_temp.assert((select count(*) from public.clientes
  where gestor_id = '22222222-2222-4222-8222-222222222222') = 0,
  'gestor2 NO ve la cartera del gestor1');

-- ╭─────────────────────────────────────────────────────────╮
-- │ SUPERVISOR                                               │
-- ╰─────────────────────────────────────────────────────────╯
select set_config('request.jwt.claims',
  '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}', true);

select pg_temp.assert((select public.es_supervisor()) = true,
  'supervisor es reconocido como supervisor');
select pg_temp.assert((select count(*) from public.clientes) = 30,
  'supervisor ve toda su zona (30) y NO al cliente de otra zona');
select pg_temp.assert((select count(*) from public.clientes
  where zona = 'GDL Centro') = 0,
  'supervisor NO ve clientes de otra zona');
select pg_temp.assert((select count(*) from public.rutas) = 2,
  'supervisor ve las rutas de los gestores de su zona');
select pg_temp.assert((select count(*) from public.gestores) = 3,
  'supervisor ve a los gestores de su zona');
select pg_temp.assert((select count(*) from public.auditoria) > 0,
  'supervisor SÍ puede leer la bitácora de auditoría');

reset role;

do $$ begin raise notice '───────────────────────────────'; raise notice 'TODAS LAS PRUEBAS RLS PASARON ✓'; raise notice '───────────────────────────────'; end $$;

rollback;

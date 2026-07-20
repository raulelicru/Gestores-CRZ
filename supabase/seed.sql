-- ─────────────────────────────────────────────────────────────
-- seed.sql — Gestores CRZ
-- Datos de demo: 1 supervisor, 2 gestores, 30 clientes (CDMX), rutas del día.
-- Credenciales de demo (email / password):
--   supervisor@crz.mx / Cobranza2026!
--   gestor1@crz.mx    / Cobranza2026!
--   gestor2@crz.mx    / Cobranza2026!
-- Idempotente: se puede correr varias veces.
-- ─────────────────────────────────────────────────────────────

create extension if not exists pgcrypto;

-- Usuarios de autenticación
insert into auth.users
  (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
   created_at, updated_at, raw_app_meta_data, raw_user_meta_data, is_super_admin,
   confirmation_token, recovery_token, email_change_token_new, email_change)
  values
  ('00000000-0000-0000-0000-000000000000', '11111111-1111-4111-8111-111111111111', 'authenticated', 'authenticated',
   'supervisor@crz.mx', crypt('Cobranza2026!', gen_salt('bf')), now(), now(), now(),
   '{"provider":"email","providers":["email"]}', '{}', false, '', '', '', '')
  on conflict (id) do nothing;
insert into auth.users
  (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
   created_at, updated_at, raw_app_meta_data, raw_user_meta_data, is_super_admin,
   confirmation_token, recovery_token, email_change_token_new, email_change)
  values
  ('00000000-0000-0000-0000-000000000000', '22222222-2222-4222-8222-222222222222', 'authenticated', 'authenticated',
   'gestor1@crz.mx', crypt('Cobranza2026!', gen_salt('bf')), now(), now(), now(),
   '{"provider":"email","providers":["email"]}', '{}', false, '', '', '', '')
  on conflict (id) do nothing;
insert into auth.users
  (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
   created_at, updated_at, raw_app_meta_data, raw_user_meta_data, is_super_admin,
   confirmation_token, recovery_token, email_change_token_new, email_change)
  values
  ('00000000-0000-0000-0000-000000000000', '33333333-3333-4333-8333-333333333333', 'authenticated', 'authenticated',
   'gestor2@crz.mx', crypt('Cobranza2026!', gen_salt('bf')), now(), now(), now(),
   '{"provider":"email","providers":["email"]}', '{}', false, '', '', '', '')
  on conflict (id) do nothing;

insert into auth.identities
  (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values
  ('11111111-1111-4111-8111-111111111111', '11111111-1111-4111-8111-111111111111', jsonb_build_object('sub','11111111-1111-4111-8111-111111111111','email','supervisor@crz.mx'), 'email', now(), now(), now())
  on conflict (provider, provider_id) do nothing;
insert into auth.identities
  (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values
  ('22222222-2222-4222-8222-222222222222', '22222222-2222-4222-8222-222222222222', jsonb_build_object('sub','22222222-2222-4222-8222-222222222222','email','gestor1@crz.mx'), 'email', now(), now(), now())
  on conflict (provider, provider_id) do nothing;
insert into auth.identities
  (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values
  ('33333333-3333-4333-8333-333333333333', '33333333-3333-4333-8333-333333333333', jsonb_build_object('sub','33333333-3333-4333-8333-333333333333','email','gestor2@crz.mx'), 'email', now(), now(), now())
  on conflict (provider, provider_id) do nothing;

-- Perfiles (gestores / supervisor)
insert into public.gestores (id, nombre, email, zona, rol) values
  ('11111111-1111-4111-8111-111111111111', 'Supervisor CRZ', 'supervisor@crz.mx', 'CDMX Centro', 'supervisor'),
  ('22222222-2222-4222-8222-222222222222',  'Gestor Uno',     'gestor1@crz.mx',    'CDMX Centro', 'gestor'),
  ('33333333-3333-4333-8333-333333333333',  'Gestor Dos',     'gestor2@crz.mx',    'CDMX Centro', 'gestor')
on conflict (id) do update set
  nombre = excluded.nombre, email = excluded.email, zona = excluded.zona, rol = excluded.rol;

-- Clientes (cartera)
insert into public.clientes
  (id, nombre, direccion_texto, lat, lng, geocode_confianza, saldo, dias_mora, prob_pago, zona, gestor_id) values
  ('c0000000-0000-4000-8000-000000000001', 'María González Ramírez', 'Álvaro Obregón 145, Col. Roma Norte, Cuauhtémoc, CDMX', 19.41905, -99.16012, 0.9, 10650, 158, 0.48, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000002', 'José Luis Hernández', 'Orizaba 88, Col. Roma Norte, Cuauhtémoc, CDMX', 19.41738, -99.16233, 0.85, 5450, 174, 0.37, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000003', 'Guadalupe Martínez', 'Colima 210, Col. Roma Norte, Cuauhtémoc, CDMX', 19.42092, -99.16389, 0.63, 4700, 74, 0.66, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000004', 'Juan Carlos Pérez', 'Tabasco 302, Col. Roma Norte, Cuauhtémoc, CDMX', 19.42204, -99.16671, 0.91, 11200, 67, 0.6, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000005', 'Ana Laura Sánchez', 'Av. Yucatán 44, Col. Condesa, Cuauhtémoc, CDMX', 19.41277, -99.17064, 0.84, 13050, 18, 0.4, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000006', 'Roberto Jiménez', 'Michoacán 120, Col. Condesa, Cuauhtémoc, CDMX', 19.41155, -99.17385, 0.93, 29200, 85, 0.15, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000007', 'Patricia Torres', 'Amsterdam 210, Col. Hipódromo, Cuauhtémoc, CDMX', 19.41022, -99.16998, 0.63, 20400, 132, 0.62, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000008', 'Miguel Ángel Flores', 'Nuevo León 155, Col. Hipódromo, Cuauhtémoc, CDMX', 19.41333, -99.17561, 0.95, 20700, 80, 0.63, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000009', 'Verónica Díaz', 'Insurgentes Sur 300, Col. Roma Norte, Cuauhtémoc, CDMX', 19.415, -99.167, 0.82, 28150, 38, 0.55, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000010', 'Fernando Vázquez', 'Monterrey 190, Col. Roma Norte, Cuauhtémoc, CDMX', 19.4168, -99.1642, 0.87, 19400, 129, 0.52, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000011', 'Rosa María Cruz', 'Chihuahua 78, Col. Roma Norte, Cuauhtémoc, CDMX', 19.4186, -99.1625, 0.8, 24500, 41, 0.28, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000012', 'Luis Alberto Morales', 'Zacatecas 40, Col. Roma Norte, Cuauhtémoc, CDMX', 19.41955, -99.161, 0.49, 15250, 101, 0.45, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000013', 'Claudia Ortiz', 'Guanajuato 125, Col. Roma Norte, Cuauhtémoc, CDMX', 19.4179, -99.1598, 0.64, 27550, 172, 0.63, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000014', 'Jorge Ramírez', 'Puebla 240, Col. Roma Norte, Cuauhtémoc, CDMX', 19.4223, -99.1615, 0.79, 14650, 109, 0.76, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000015', 'Sandra Gómez', 'Jalapa 55, Col. Roma Norte, Cuauhtémoc, CDMX', 19.4162, -99.1633, 0.91, 12900, 46, 0.65, 'CDMX Centro', '22222222-2222-4222-8222-222222222222'),
  ('c0000000-0000-4000-8000-000000000016', 'Ricardo Mendoza', 'Dr. Vértiz 310, Col. Doctores, Cuauhtémoc, CDMX', 19.4054, -99.153, 0.75, 21500, 97, 0.88, 'CDMX Centro', '33333333-3333-4333-8333-333333333333'),
  ('c0000000-0000-4000-8000-000000000017', 'Elena Castro', 'Dr. Lucio 110, Col. Doctores, Cuauhtémoc, CDMX', 19.41, -99.1498, 0.91, 19600, 139, 0.35, 'CDMX Centro', '33333333-3333-4333-8333-333333333333'),
  ('c0000000-0000-4000-8000-000000000018', 'Alejandro Ruiz', 'Niños Héroes 90, Col. Doctores, Cuauhtémoc, CDMX', 19.4118, -99.151, 0.91, 16200, 78, 0.73, 'CDMX Centro', '33333333-3333-4333-8333-333333333333'),
  ('c0000000-0000-4000-8000-000000000019', 'Gabriela Núñez', 'Eje Central 500, Col. Obrera, Cuauhtémoc, CDMX', 19.402, -99.1465, 0.87, 16550, 120, 0.91, 'CDMX Centro', '33333333-3333-4333-8333-333333333333'),
  ('c0000000-0000-4000-8000-000000000020', 'Héctor Reyes', 'San Antonio Abad 220, Col. Obrera, Cuauhtémoc, CDMX', 19.415, -99.136, 0.43, 28950, 163, 0.34, 'CDMX Centro', '33333333-3333-4333-8333-333333333333'),
  ('c0000000-0000-4000-8000-000000000021', 'Norma Aguilar', 'Av. Cuauhtémoc 180, Col. Doctores, Cuauhtémoc, CDMX', 19.413, -99.1545, 0.9, 4450, 173, 0.71, 'CDMX Centro', '33333333-3333-4333-8333-333333333333'),
  ('c0000000-0000-4000-8000-000000000022', 'Arturo Salazar', 'Bolívar 340, Col. Centro, Cuauhtémoc, CDMX', 19.4245, -99.1402, 0.81, 19550, 151, 0.46, 'CDMX Centro', '33333333-3333-4333-8333-333333333333'),
  ('c0000000-0000-4000-8000-000000000023', 'Leticia Vargas', 'República de Cuba 60, Col. Centro, Cuauhtémoc, CDMX', 19.437, -99.1365, 0.88, 14550, 57, 0.86, 'CDMX Centro', '33333333-3333-4333-8333-333333333333'),
  ('c0000000-0000-4000-8000-000000000024', 'Raúl Domínguez', 'Regina 95, Col. Centro, Cuauhtémoc, CDMX', 19.4275, -99.1348, 0.84, 8700, 145, 0.18, 'CDMX Centro', '33333333-3333-4333-8333-333333333333'),
  ('c0000000-0000-4000-8000-000000000025', 'Martha Rivera', 'Isabel la Católica 210, Col. Centro, Cuauhtémoc, CDMX', 19.429, -99.1375, 0.85, 25000, 58, 0.43, 'CDMX Centro', '33333333-3333-4333-8333-333333333333'),
  ('c0000000-0000-4000-8000-000000000026', 'Sergio Guzmán', 'Donceles 100, Col. Centro, Cuauhtémoc, CDMX', 19.4362, -99.1329, 0.88, 8850, 67, 0.57, 'CDMX Centro', '33333333-3333-4333-8333-333333333333'),
  ('c0000000-0000-4000-8000-000000000027', 'Adriana Campos', 'Álvaro Obregón 300, Col. Roma Norte, Cuauhtémoc, CDMX', 19.4185, -99.1655, 0.87, 26200, 159, 0.31, 'CDMX Centro', '33333333-3333-4333-8333-333333333333'),
  ('c0000000-0000-4000-8000-000000000028', 'Francisco Luna', 'Medellín 210, Col. Roma Sur, Cuauhtémoc, CDMX', 19.408, -99.1625, 0.51, 27550, 80, 0.83, 'CDMX Centro', '33333333-3333-4333-8333-333333333333'),
  ('c0000000-0000-4000-8000-000000000029', 'Beatriz Fuentes', 'Coahuila 130, Col. Roma Sur, Cuauhtémoc, CDMX', 19.4065, -99.161, 0.77, 19600, 126, 0.77, 'CDMX Centro', '33333333-3333-4333-8333-333333333333'),
  ('c0000000-0000-4000-8000-000000000030', 'Óscar Peña', 'Av. Baja California 250, Col. Roma Sur, Cuauhtémoc, CDMX', 19.4035, -99.1648, 0.81, 20550, 144, 0.59, 'CDMX Centro', '33333333-3333-4333-8333-333333333333')
on conflict (id) do update set
  nombre = excluded.nombre, direccion_texto = excluded.direccion_texto,
  lat = excluded.lat, lng = excluded.lng, geocode_confianza = excluded.geocode_confianza,
  saldo = excluded.saldo, dias_mora = excluded.dias_mora, prob_pago = excluded.prob_pago,
  zona = excluded.zona, gestor_id = excluded.gestor_id;

-- Rutas del día
insert into public.rutas (gestor_id, fecha, orden, estado, generada_en) values
  ('22222222-2222-4222-8222-222222222222', current_date, '["c0000000-0000-4000-8000-000000000001","c0000000-0000-4000-8000-000000000002","c0000000-0000-4000-8000-000000000003","c0000000-0000-4000-8000-000000000004","c0000000-0000-4000-8000-000000000005","c0000000-0000-4000-8000-000000000006","c0000000-0000-4000-8000-000000000007","c0000000-0000-4000-8000-000000000008","c0000000-0000-4000-8000-000000000009"]'::jsonb, 'pendiente', now())
on conflict (gestor_id, fecha) do update set
  orden = excluded.orden, estado = excluded.estado, generada_en = excluded.generada_en;

insert into public.rutas (gestor_id, fecha, orden, estado, generada_en) values
  ('33333333-3333-4333-8333-333333333333', current_date, '["c0000000-0000-4000-8000-000000000016","c0000000-0000-4000-8000-000000000017","c0000000-0000-4000-8000-000000000018","c0000000-0000-4000-8000-000000000019","c0000000-0000-4000-8000-000000000020","c0000000-0000-4000-8000-000000000021","c0000000-0000-4000-8000-000000000022","c0000000-0000-4000-8000-000000000023","c0000000-0000-4000-8000-000000000024"]'::jsonb, 'pendiente', now())
on conflict (gestor_id, fecha) do update set
  orden = excluded.orden, estado = excluded.estado, generada_en = excluded.generada_en;

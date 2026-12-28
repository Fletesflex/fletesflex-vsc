-- L1: tablas, permisos y buckets acordados en docs/BASE_DE_DATOS.md.
--
-- Los permisos se otorgan de forma explícita: por defecto nadie puede leer ni
-- escribir. Lo que la app no puede hacer directamente (publicar, ofertar, elegir,
-- pagar...) se agrega en su tarea, con una función.

alter default privileges in schema public
  revoke all on tables from anon, authenticated;

-- Funciones internas: este esquema no se expone en la API.
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

-- ---------------------------------------------------------------- Personas

create table public.perfiles (
  id uuid primary key references auth.users (id) on delete cascade,
  nombre text not null default '' check (char_length(nombre) <= 80),
  foto_path text,
  promedio numeric(2, 1),
  cantidad_calificaciones integer not null default 0,
  creado_en timestamptz not null default now()
);

create table public.datos_privados (
  id uuid primary key references public.perfiles (id) on delete cascade,
  apellido text not null default '' check (char_length(apellido) <= 80),
  telefono text check (char_length(telefono) <= 30),
  creado_en timestamptz not null default now()
);

create table public.transportistas (
  id uuid primary key references public.perfiles (id) on delete cascade,
  verificacion text not null default 'sin_iniciar'
    check (verificacion in ('sin_iniciar', 'en_revision', 'aprobado', 'rechazado')),
  motivo_rechazo text,
  en_servicio boolean not null default false,
  trabajos_completados integer not null default 0,
  creado_en timestamptz not null default now()
);

create table public.vehiculos (
  id uuid primary key default gen_random_uuid(),
  transportista_id uuid not null unique
    references public.transportistas (id) on delete cascade,
  tipo text not null check (char_length(tipo) <= 40),
  modelo text check (char_length(modelo) <= 80),
  patente text check (char_length(patente) <= 10),
  volumen_m3 numeric(5, 1) check (volumen_m3 > 0),
  carga_kg integer check (carga_kg > 0),
  equipo text[] not null default '{}',
  fotos text[] not null default '{}',
  creado_en timestamptz not null default now()
);

create table public.documentos (
  id uuid primary key default gen_random_uuid(),
  transportista_id uuid not null
    references public.transportistas (id) on delete cascade,
  tipo text not null
    check (tipo in ('dni_frente', 'dni_dorso', 'selfie', 'cedula', 'seguro', 'vtv')),
  archivo_path text not null
    check (starts_with(archivo_path, transportista_id::text || '/')),
  estado text not null default 'en_revision'
    check (estado in ('en_revision', 'aprobado', 'rechazado')),
  motivo_rechazo text,
  vence_el date,
  creado_en timestamptz not null default now(),
  unique (transportista_id, tipo)
);

create table public.datos_cobro (
  transportista_id uuid primary key
    references public.transportistas (id) on delete cascade,
  titular text not null check (char_length(titular) <= 120),
  cuil text not null check (char_length(cuil) <= 13),
  cbu_alias text not null check (char_length(cbu_alias) <= 30),
  creado_en timestamptz not null default now()
);

-- ----------------------------------------------------------------- Pedidos

create table public.solicitudes (
  id uuid primary key default gen_random_uuid(),
  numero bigint generated always as identity (start with 1001) unique,
  solicitante_id uuid not null references public.perfiles (id) on delete cascade,
  tipo text not null check (tipo in ('mudanza', 'flete', 'mensajeria')),
  estado text not null default 'publicada'
    check (estado in ('publicada', 'asignada', 'cancelada', 'vencida')),
  fecha date,
  franja text,
  lo_antes_posible boolean not null default false,
  origen_zona text not null,
  destino_zona text not null,
  precio integer not null check (precio > 0),
  necesidades text[] not null default '{}',
  detalle jsonb not null default '{}',
  fotos text[] not null default '{}',
  creado_en timestamptz not null default now(),
  check (lo_antes_posible or fecha is not null)
);
create index on public.solicitudes (solicitante_id);
create index on public.solicitudes (creado_en desc) where estado = 'publicada';

create table public.solicitud_direcciones (
  solicitud_id uuid primary key references public.solicitudes (id) on delete cascade,
  origen text not null,
  origen_detalle text,
  destino text not null,
  destino_detalle text,
  creado_en timestamptz not null default now()
);

create table public.ofertas (
  id uuid primary key default gen_random_uuid(),
  solicitud_id uuid not null references public.solicitudes (id) on delete cascade,
  transportista_id uuid not null references public.transportistas (id) on delete cascade,
  precio integer not null check (precio > 0),
  llegada time,
  nota text check (char_length(nota) <= 500),
  estado text not null default 'pendiente'
    check (estado in ('pendiente', 'elegida', 'rechazada', 'retirada')),
  creado_en timestamptz not null default now(),
  unique (solicitud_id, transportista_id)
);
create index on public.ofertas (transportista_id);

-- ---------------------------------------------------------------- Servicio

-- Sin "on delete cascade": un servicio es historial y no se pierde por borrar
-- una cuenta. Ver T11 en docs/PLAN.md.
create table public.servicios (
  id uuid primary key default gen_random_uuid(),
  solicitud_id uuid not null unique references public.solicitudes (id),
  oferta_id uuid not null unique references public.ofertas (id),
  solicitante_id uuid not null references public.perfiles (id),
  transportista_id uuid not null references public.transportistas (id),
  precio integer not null check (precio > 0),
  estado text not null default 'pendiente_pago'
    check (estado in ('pendiente_pago', 'confirmado', 'en_camino', 'en_curso',
                      'finalizado', 'cancelado')),
  cancelado_por uuid references public.perfiles (id),
  motivo_cancelacion text,
  comentario_cancelacion text,
  creado_en timestamptz not null default now(),
  check (solicitante_id <> transportista_id)
);
create index on public.servicios (solicitante_id);
create index on public.servicios (transportista_id);

create table public.servicio_historial (
  id bigint generated always as identity primary key,
  servicio_id uuid not null references public.servicios (id) on delete cascade,
  estado text not null,
  creado_en timestamptz not null default now()
);
create index on public.servicio_historial (servicio_id);

create table public.pagos (
  id uuid primary key default gen_random_uuid(),
  servicio_id uuid not null references public.servicios (id),
  metodo text not null check (metodo in ('transferencia', 'mercado_pago')),
  monto integer not null check (monto > 0),
  estado text not null default 'pendiente'
    check (estado in ('pendiente', 'en_revision', 'aprobado', 'rechazado', 'devuelto')),
  comprobante_path text,
  referencia_externa text,
  creado_en timestamptz not null default now()
);
create index on public.pagos (servicio_id);

create table public.mensajes (
  id uuid primary key default gen_random_uuid(),
  servicio_id uuid not null references public.servicios (id) on delete cascade,
  autor_id uuid not null references public.perfiles (id),
  texto text check (char_length(texto) between 1 and 2000),
  foto_path text,
  leido_en timestamptz,
  creado_en timestamptz not null default now(),
  check (texto is not null or foto_path is not null)
);
create index on public.mensajes (servicio_id, creado_en);

create table public.calificaciones (
  id uuid primary key default gen_random_uuid(),
  servicio_id uuid not null references public.servicios (id),
  autor_id uuid not null references public.perfiles (id),
  destinatario_id uuid not null references public.perfiles (id),
  estrellas smallint not null check (estrellas between 1 and 5),
  etiquetas text[] not null default '{}',
  comentario text check (char_length(comentario) <= 1000),
  creado_en timestamptz not null default now(),
  unique (servicio_id, autor_id),
  check (autor_id <> destinatario_id)
);
create index on public.calificaciones (destinatario_id);

create table public.reclamos (
  id uuid primary key default gen_random_uuid(),
  numero bigint generated always as identity (start with 1001) unique,
  servicio_id uuid not null references public.servicios (id),
  autor_id uuid not null references public.perfiles (id),
  motivo text not null check (char_length(motivo) <= 120),
  descripcion text check (char_length(descripcion) <= 2000),
  fotos text[] not null default '{}',
  estado text not null default 'abierto' check (estado in ('abierto', 'resuelto')),
  resolucion text,
  creado_en timestamptz not null default now()
);
create index on public.reclamos (servicio_id);

create table public.reclamo_aportes (
  id uuid primary key default gen_random_uuid(),
  reclamo_id uuid not null references public.reclamos (id) on delete cascade,
  autor_id uuid not null references public.perfiles (id),
  texto text not null check (char_length(texto) between 1 and 2000),
  fotos text[] not null default '{}',
  creado_en timestamptz not null default now()
);
create index on public.reclamo_aportes (reclamo_id);

create table public.avisos (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.perfiles (id) on delete cascade,
  tipo text not null,
  titulo text not null,
  cuerpo text not null default '',
  solicitud_id uuid references public.solicitudes (id) on delete cascade,
  servicio_id uuid references public.servicios (id) on delete cascade,
  leido_en timestamptz,
  creado_en timestamptz not null default now()
);
create index on public.avisos (usuario_id, creado_en desc);

-- --------------------------------------------------- Funciones auxiliares
-- "security definer" evita que las políticas se consulten entre sí sin fin.

create function private.es_transportista_aprobado() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.transportistas
    where id = auth.uid() and verificacion = 'aprobado'
  );
$$;

create function private.es_dueno_solicitud(solicitud uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.solicitudes
    where id = solicitud and solicitante_id = auth.uid()
  );
$$;

create function private.oferto_en(solicitud uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.ofertas
    where solicitud_id = solicitud and transportista_id = auth.uid()
  );
$$;

create function private.es_transportista_elegido(solicitud uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.servicios
    where solicitud_id = solicitud
      and transportista_id = auth.uid()
      and estado <> 'cancelado'
  );
$$;

create function private.es_parte(servicio uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.servicios
    where id = servicio and auth.uid() in (solicitante_id, transportista_id)
  );
$$;

create function private.es_solicitante_del_servicio(servicio uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.servicios
    where id = servicio and solicitante_id = auth.uid()
  );
$$;

create function private.es_parte_del_reclamo(reclamo uuid, solo_abierto boolean)
returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1
    from public.reclamos r
    join public.servicios s on s.id = r.servicio_id
    where r.id = reclamo
      and auth.uid() in (s.solicitante_id, s.transportista_id)
      and (r.estado = 'abierto' or not solo_abierto)
  );
$$;

-- ------------------------------------------------------------ Disparadores

-- Crea el perfil al registrarse. Google manda el nombre completo: el apellido
-- queda en los datos privados. Con mail no hay nombre y se completa en la app.
create function private.crear_perfil() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  completo text := trim(coalesce(
    new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name', ''));
  nombre_pila text := split_part(completo, ' ', 1);
begin
  insert into public.perfiles (id, nombre) values (new.id, left(nombre_pila, 80));
  insert into public.datos_privados (id, apellido)
  values (new.id, left(trim(substr(completo, char_length(nombre_pila) + 1)), 80));
  return new;
end;
$$;

create trigger crear_perfil after insert on auth.users
  for each row execute function private.crear_perfil();

-- Cuentas creadas antes de esta migración.
insert into public.perfiles (id, nombre)
select id, left(split_part(trim(coalesce(
  raw_user_meta_data ->> 'full_name', raw_user_meta_data ->> 'name', '')), ' ', 1), 80)
from auth.users;
insert into public.datos_privados (id) select id from public.perfiles;

-- Un documento reemplazado vuelve a revisión, aunque el anterior estuviera aprobado.
create function private.documento_a_revision() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.archivo_path is distinct from old.archivo_path
     or (new.vence_el is distinct from old.vence_el and new.estado = old.estado) then
    new.estado := 'en_revision';
    new.motivo_rechazo := null;
  end if;
  return new;
end;
$$;

create trigger documento_a_revision before update on public.documentos
  for each row execute function private.documento_a_revision();

create function private.guardar_historial() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'INSERT' or new.estado is distinct from old.estado then
    insert into public.servicio_historial (servicio_id, estado)
    values (new.id, new.estado);
  end if;
  return null;
end;
$$;

create trigger guardar_historial after insert or update on public.servicios
  for each row execute function private.guardar_historial();

-- ---------------------------------------------- Lectura de columnas ocultas

create function public.mi_transportista() returns setof public.transportistas
language sql stable security definer set search_path = '' as $$
  select * from public.transportistas where id = auth.uid();
$$;

create function public.mi_vehiculo() returns setof public.vehiculos
language sql stable security definer set search_path = '' as $$
  select * from public.vehiculos where transportista_id = auth.uid();
$$;

revoke execute on function public.mi_transportista(), public.mi_vehiculo()
  from public, anon;
grant execute on function public.mi_transportista(), public.mi_vehiculo()
  to authenticated;

revoke execute on all functions in schema private from public, anon;
grant execute on function
  private.es_transportista_aprobado(),
  private.es_dueno_solicitud(uuid),
  private.oferto_en(uuid),
  private.es_transportista_elegido(uuid),
  private.es_parte(uuid),
  private.es_solicitante_del_servicio(uuid),
  private.es_parte_del_reclamo(uuid, boolean)
to authenticated;

-- ---------------------------------------------------------------- Permisos

revoke all on all tables in schema public from anon, authenticated;
grant all on all tables in schema public to service_role;

grant select on
  public.perfiles, public.datos_privados, public.documentos, public.datos_cobro,
  public.solicitudes, public.solicitud_direcciones, public.ofertas,
  public.servicios, public.servicio_historial, public.pagos, public.mensajes,
  public.calificaciones, public.reclamos, public.reclamo_aportes, public.avisos
to authenticated;

-- Sin "motivo_rechazo" ni "patente": cada dueño los lee con las funciones de arriba.
grant select (id, verificacion, en_servicio, trabajos_completados, creado_en)
  on public.transportistas to authenticated;
grant select (id, transportista_id, tipo, modelo, volumen_m3, carga_kg, equipo, fotos,
              creado_en)
  on public.vehiculos to authenticated;

grant update (nombre, foto_path) on public.perfiles to authenticated;
grant update (apellido, telefono) on public.datos_privados to authenticated;
grant insert (id, en_servicio), update (en_servicio)
  on public.transportistas to authenticated;
grant insert (transportista_id, tipo, modelo, patente, volumen_m3, carga_kg, equipo, fotos),
      update (tipo, modelo, patente, volumen_m3, carga_kg, equipo, fotos)
  on public.vehiculos to authenticated;
grant insert (transportista_id, tipo, archivo_path, vence_el),
      update (archivo_path, vence_el)
  on public.documentos to authenticated;
grant insert (transportista_id, titular, cuil, cbu_alias), update (titular, cuil, cbu_alias)
  on public.datos_cobro to authenticated;
grant insert (servicio_id, autor_id, texto, foto_path), update (leido_en)
  on public.mensajes to authenticated;
grant insert (servicio_id, autor_id, motivo, descripcion, fotos)
  on public.reclamos to authenticated;
grant insert (reclamo_id, autor_id, texto, fotos)
  on public.reclamo_aportes to authenticated;
grant update (leido_en) on public.avisos to authenticated;

-- --------------------------------------------------------------- Políticas

alter table public.perfiles enable row level security;
alter table public.datos_privados enable row level security;
alter table public.transportistas enable row level security;
alter table public.vehiculos enable row level security;
alter table public.documentos enable row level security;
alter table public.datos_cobro enable row level security;
alter table public.solicitudes enable row level security;
alter table public.solicitud_direcciones enable row level security;
alter table public.ofertas enable row level security;
alter table public.servicios enable row level security;
alter table public.servicio_historial enable row level security;
alter table public.pagos enable row level security;
alter table public.mensajes enable row level security;
alter table public.calificaciones enable row level security;
alter table public.reclamos enable row level security;
alter table public.reclamo_aportes enable row level security;
alter table public.avisos enable row level security;

create policy "leer perfiles" on public.perfiles
  for select to authenticated using (true);
create policy "editar el propio" on public.perfiles
  for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy "leer los propios" on public.datos_privados
  for select to authenticated using (id = (select auth.uid()));
create policy "editar los propios" on public.datos_privados
  for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy "leer transportistas" on public.transportistas
  for select to authenticated using (true);
create policy "darse de alta" on public.transportistas
  for insert to authenticated with check (id = (select auth.uid()));
create policy "editar el propio" on public.transportistas
  for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy "leer vehiculos" on public.vehiculos
  for select to authenticated using (true);
create policy "cargar el propio" on public.vehiculos
  for insert to authenticated with check (transportista_id = (select auth.uid()));
create policy "editar el propio" on public.vehiculos
  for update to authenticated
  using (transportista_id = (select auth.uid()))
  with check (transportista_id = (select auth.uid()));

create policy "leer los propios" on public.documentos
  for select to authenticated using (transportista_id = (select auth.uid()));
create policy "cargar los propios" on public.documentos
  for insert to authenticated with check (transportista_id = (select auth.uid()));
create policy "reemplazar los propios" on public.documentos
  for update to authenticated
  using (transportista_id = (select auth.uid()))
  with check (transportista_id = (select auth.uid()));

create policy "leer los propios" on public.datos_cobro
  for select to authenticated using (transportista_id = (select auth.uid()));
create policy "cargar los propios" on public.datos_cobro
  for insert to authenticated with check (transportista_id = (select auth.uid()));
create policy "editar los propios" on public.datos_cobro
  for update to authenticated
  using (transportista_id = (select auth.uid()))
  with check (transportista_id = (select auth.uid()));

create policy "leer solicitudes" on public.solicitudes
  for select to authenticated using (
    solicitante_id = (select auth.uid())
    or (estado = 'publicada' and (select private.es_transportista_aprobado()))
    or private.oferto_en(id)
  );

create policy "leer direcciones" on public.solicitud_direcciones
  for select to authenticated using (
    private.es_dueno_solicitud(solicitud_id)
    or private.es_transportista_elegido(solicitud_id)
  );

create policy "leer ofertas" on public.ofertas
  for select to authenticated using (
    transportista_id = (select auth.uid())
    or private.es_dueno_solicitud(solicitud_id)
  );

create policy "leer los propios" on public.servicios
  for select to authenticated
  using ((select auth.uid()) in (solicitante_id, transportista_id));
create policy "leer historial" on public.servicio_historial
  for select to authenticated using (private.es_parte(servicio_id));
create policy "leer los propios" on public.pagos
  for select to authenticated
  using (private.es_solicitante_del_servicio(servicio_id));

create policy "leer mensajes" on public.mensajes
  for select to authenticated using (private.es_parte(servicio_id));
create policy "enviar mensajes" on public.mensajes
  for insert to authenticated
  with check (autor_id = (select auth.uid()) and private.es_parte(servicio_id));
create policy "marcar leidos los recibidos" on public.mensajes
  for update to authenticated
  using (autor_id <> (select auth.uid()) and private.es_parte(servicio_id))
  with check (autor_id <> (select auth.uid()) and private.es_parte(servicio_id));

create policy "leer calificaciones" on public.calificaciones
  for select to authenticated using (true);

create policy "leer reclamos" on public.reclamos
  for select to authenticated using (private.es_parte(servicio_id));
create policy "reclamar" on public.reclamos
  for insert to authenticated
  with check (autor_id = (select auth.uid()) and private.es_parte(servicio_id));
create policy "leer aportes" on public.reclamo_aportes
  for select to authenticated using (private.es_parte_del_reclamo(reclamo_id, false));
create policy "aportar" on public.reclamo_aportes
  for insert to authenticated
  with check (autor_id = (select auth.uid())
              and private.es_parte_del_reclamo(reclamo_id, true));

create policy "leer los propios" on public.avisos
  for select to authenticated using (usuario_id = (select auth.uid()));
create policy "marcar leidos los propios" on public.avisos
  for update to authenticated
  using (usuario_id = (select auth.uid())) with check (usuario_id = (select auth.uid()));

-- -------------------------------------------------------- Cambios en vivo

alter publication supabase_realtime
  add table public.ofertas, public.servicios, public.mensajes, public.avisos;

-- ---------------------------------------------------------------- Archivos

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('fotos-perfil', 'fotos-perfil', true, 5242880,
   '{image/jpeg,image/png,image/webp}'),
  ('vehiculos', 'vehiculos', true, 10485760,
   '{image/jpeg,image/png,image/webp}'),
  ('documentos', 'documentos', false, 10485760,
   '{image/jpeg,image/png,image/webp,application/pdf}'),
  ('solicitudes', 'solicitudes', false, 10485760,
   '{image/jpeg,image/png,image/webp}'),
  ('servicios', 'servicios', false, 10485760,
   '{image/jpeg,image/png,image/webp}'),
  ('comprobantes', 'comprobantes', false, 10485760,
   '{image/jpeg,image/png,image/webp,application/pdf}');

-- La primera carpeta de cada archivo es el id del usuario, la solicitud o el servicio.
create policy "fletesflex: leer lo propio" on storage.objects
  for select to authenticated using (
    bucket_id in ('fotos-perfil', 'vehiculos', 'documentos')
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy "fletesflex: subir lo propio" on storage.objects
  for insert to authenticated with check (
    bucket_id in ('fotos-perfil', 'vehiculos', 'documentos')
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
-- Los documentos no se pisan ni se borran: se sube otro archivo, que vuelve a revisión.
create policy "fletesflex: reemplazar fotos propias" on storage.objects
  for update to authenticated using (
    bucket_id in ('fotos-perfil', 'vehiculos')
    and (storage.foldername(name))[1] = (select auth.uid())::text
  ) with check (
    bucket_id in ('fotos-perfil', 'vehiculos')
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy "fletesflex: borrar fotos propias" on storage.objects
  for delete to authenticated using (
    bucket_id in ('fotos-perfil', 'vehiculos')
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- Estas consultas respetan las políticas de "solicitudes" y "servicios".
create policy "fletesflex: leer fotos de solicitudes" on storage.objects
  for select to authenticated using (
    bucket_id = 'solicitudes' and exists (
      select 1 from public.solicitudes s
      where s.id::text = (storage.foldername(objects.name))[1])
  );
create policy "fletesflex: subir fotos de solicitudes" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'solicitudes' and exists (
      select 1 from public.solicitudes s
      where s.id::text = (storage.foldername(objects.name))[1]
        and s.solicitante_id = (select auth.uid()))
  );
create policy "fletesflex: leer archivos del servicio" on storage.objects
  for select to authenticated using (
    bucket_id = 'servicios' and exists (
      select 1 from public.servicios s
      where s.id::text = (storage.foldername(objects.name))[1])
  );
create policy "fletesflex: subir archivos del servicio" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'servicios' and exists (
      select 1 from public.servicios s
      where s.id::text = (storage.foldername(objects.name))[1])
  );
create policy "fletesflex: leer comprobantes propios" on storage.objects
  for select to authenticated using (
    bucket_id = 'comprobantes' and exists (
      select 1 from public.servicios s
      where s.id::text = (storage.foldername(objects.name))[1]
        and s.solicitante_id = (select auth.uid()))
  );
create policy "fletesflex: subir comprobantes propios" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'comprobantes' and exists (
      select 1 from public.servicios s
      where s.id::text = (storage.foldername(objects.name))[1]
        and s.solicitante_id = (select auth.uid()))
  );

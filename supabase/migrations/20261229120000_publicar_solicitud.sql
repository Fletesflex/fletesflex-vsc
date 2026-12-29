-- L2: tarifas, precio calculado por la base y publicación de solicitudes.

-- Los montos se cambian desde el Table Editor, sin tocar código.
create table public.tarifas (
  concepto text primary key,
  monto integer not null check (monto >= 0),
  creado_en timestamptz not null default now()
);
alter table public.tarifas enable row level security;
create policy "leer tarifas" on public.tarifas
  for select to authenticated using (true);
grant select on public.tarifas to authenticated;
grant all on public.tarifas to service_role;

-- PROVISORIAS: faltan definir (D2 en docs/PLAN.md).
insert into public.tarifas (concepto, monto) values
  ('base_mudanza', 45000),
  ('base_flete', 30000),
  ('base_mensajeria', 12000),
  ('extra_ayudantes', 20000),
  ('extra_escalera', 10000),
  ('extra_sogas', 15000);

-- Precio en pesos. Falla si el tipo o alguna necesidad no existen.
create function private.calcular_precio(tipo text, necesidades text[]) returns integer
language plpgsql stable security definer set search_path = '' as $$
declare
  conceptos text[] := array['base_' || tipo] || array(
    select distinct 'extra_' || n from unnest(necesidades) as n);
  total integer;
  encontrados integer;
begin
  select sum(monto), count(*) into total, encontrados
  from public.tarifas where concepto = any (conceptos);
  if encontrados is distinct from cardinality(conceptos) or total <= 0 then
    raise exception 'datos_invalidos';
  end if;
  return total;
end;
$$;

create function public.cotizar_solicitud(tipo text, necesidades text[] default '{}')
returns integer
language sql stable security definer set search_path = '' as $$
  select private.calcular_precio(tipo, coalesce(necesidades, '{}'));
$$;

-- Guarda la solicitud y sus direcciones. El formato de "datos" está en
-- docs/BASE_DE_DATOS.md. Los errores son códigos que la app traduce.
create function public.publicar_solicitud(datos jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  usuario uuid := auth.uid();
  hoy date := (now() at time zone 'America/Argentina/Buenos_Aires')::date;
  v_tipo text := datos ->> 'tipo';
  v_urgente boolean := coalesce((datos ->> 'lo_antes_posible')::boolean, false);
  v_fecha date := (datos ->> 'fecha')::date;
  v_franja text := datos ->> 'franja';
  v_detalle jsonb := coalesce(datos -> 'detalle', '{}');
  v_origen_zona text := trim(coalesce(datos ->> 'origen_zona', ''));
  v_destino_zona text := trim(coalesce(datos ->> 'destino_zona', ''));
  v_origen text := trim(coalesce(datos ->> 'origen', ''));
  v_destino text := trim(coalesce(datos ->> 'destino', ''));
  v_necesidades text[] := array(
    select distinct jsonb_array_elements_text(coalesce(datos -> 'necesidades', '[]')));
  v_precio integer;
  v_id uuid;
begin
  if usuario is null then
    raise exception 'sin_sesion';
  end if;

  if v_urgente then
    v_fecha := null;
    v_franja := null;
  elsif v_fecha is null or v_fecha < hoy or v_fecha > hoy + 365 then
    raise exception 'fecha_invalida';
  elsif v_franja is null or v_franja not in ('manana', 'tarde', 'noche') then
    raise exception 'datos_invalidos';
  end if;

  if char_length(v_origen_zona) not between 1 and 60
     or char_length(v_destino_zona) not between 1 and 60
     or char_length(v_origen) not between 5 and 200
     or char_length(v_destino) not between 5 and 200
     or char_length(coalesce(datos ->> 'origen_detalle', '')) > 200
     or char_length(coalesce(datos ->> 'destino_detalle', '')) > 200
     or jsonb_typeof(v_detalle) <> 'object'
     or char_length(v_detalle::text) > 8000
     or (v_urgente and v_tipo is distinct from 'mensajeria')
     or (v_necesidades <> '{}' and v_tipo is distinct from 'mudanza') then
    raise exception 'datos_invalidos';
  end if;

  if (select count(*) from public.solicitudes
      where solicitante_id = usuario and estado = 'publicada') >= 10 then
    raise exception 'demasiadas_solicitudes';
  end if;

  -- El usuario confirma el precio que vio: si cambió, tiene que verlo de nuevo.
  v_precio := private.calcular_precio(v_tipo, v_necesidades);
  if v_precio is distinct from (datos ->> 'precio_visto')::integer then
    raise exception 'precio_cambio';
  end if;

  insert into public.solicitudes
    (solicitante_id, tipo, fecha, franja, lo_antes_posible, origen_zona, destino_zona,
     precio, necesidades, detalle)
  values
    (usuario, v_tipo, v_fecha, v_franja, v_urgente, v_origen_zona, v_destino_zona,
     v_precio, v_necesidades, v_detalle)
  returning id into v_id;

  insert into public.solicitud_direcciones
    (solicitud_id, origen, origen_detalle, destino, destino_detalle)
  values
    (v_id, v_origen, nullif(trim(datos ->> 'origen_detalle'), ''),
     v_destino, nullif(trim(datos ->> 'destino_detalle'), ''));

  return v_id;
end;
$$;

create function public.cancelar_solicitud(solicitud_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.solicitudes set estado = 'cancelada'
  where id = cancelar_solicitud.solicitud_id
    and solicitante_id = auth.uid() and estado = 'publicada';
  if not found then
    raise exception 'no_se_puede_cancelar';
  end if;
  update public.ofertas o set estado = 'rechazada'
  where o.solicitud_id = cancelar_solicitud.solicitud_id and o.estado = 'pendiente';
end;
$$;

revoke execute on function private.calcular_precio(text, text[])
  from public, anon, authenticated;
revoke execute on function
  public.cotizar_solicitud(text, text[]),
  public.publicar_solicitud(jsonb),
  public.cancelar_solicitud(uuid)
from public, anon;
grant execute on function
  public.cotizar_solicitud(text, text[]),
  public.publicar_solicitud(jsonb),
  public.cancelar_solicitud(uuid)
to authenticated;

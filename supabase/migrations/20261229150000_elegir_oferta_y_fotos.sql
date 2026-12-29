-- L3: elegir una oferta. L2b: fotos de la solicitud.

-- En un solo paso: elige la oferta, rechaza el resto y crea el servicio. Devuelve su id.
create function public.elegir_oferta(oferta_id uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  hoy date := (now() at time zone 'America/Argentina/Buenos_Aires')::date;
  v_solicitud public.solicitudes;
  v_oferta public.ofertas;
  v_servicio uuid;
begin
  -- Bloquea la solicitud: dos elecciones a la vez se hacen de a una.
  select s.* into v_solicitud from public.solicitudes s
  where s.id = (select o.solicitud_id from public.ofertas o where o.id = elegir_oferta.oferta_id)
    and s.solicitante_id = auth.uid()
  for update;
  if not found then
    raise exception 'oferta_no_disponible';
  end if;
  if v_solicitud.estado <> 'publicada' then
    raise exception 'solicitud_no_disponible';
  end if;
  if v_solicitud.fecha < hoy then
    raise exception 'solicitud_vencida';
  end if;

  select o.* into v_oferta from public.ofertas o
  where o.id = elegir_oferta.oferta_id for update;
  if v_oferta.estado <> 'pendiente' or not exists (
    select 1 from public.transportistas t
    where t.id = v_oferta.transportista_id and t.verificacion = 'aprobado'
      and t.id <> v_solicitud.solicitante_id
  ) then
    raise exception 'oferta_no_disponible';
  end if;

  update public.ofertas o
  set estado = case when o.id = v_oferta.id then 'elegida' else 'rechazada' end
  where o.solicitud_id = v_solicitud.id and o.estado = 'pendiente';
  update public.solicitudes set estado = 'asignada' where id = v_solicitud.id;
  insert into public.servicios
    (solicitud_id, oferta_id, solicitante_id, transportista_id, precio)
  values
    (v_solicitud.id, v_oferta.id, v_solicitud.solicitante_id, v_oferta.transportista_id,
     v_oferta.precio)
  returning id into v_servicio;
  return v_servicio;
end;
$$;

-- La app sube los archivos al bucket "solicitudes" y después los registra acá.
create function public.guardar_fotos_solicitud(solicitud_id uuid, fotos text[]) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if fotos is null or cardinality(fotos) > 5
     or cardinality(fotos) <> (select count(distinct f) from unnest(fotos) as f)
     or exists (
       select 1 from unnest(fotos) as f
       where not starts_with(f, guardar_fotos_solicitud.solicitud_id::text || '/')
          or not exists (select 1 from storage.objects a
                         where a.bucket_id = 'solicitudes' and a.name = f)
     ) then
    raise exception 'fotos_invalidas';
  end if;
  update public.solicitudes s set fotos = guardar_fotos_solicitud.fotos
  where s.id = guardar_fotos_solicitud.solicitud_id
    and s.solicitante_id = auth.uid() and s.estado = 'publicada';
  if not found then
    raise exception 'solicitud_no_disponible';
  end if;
end;
$$;

revoke execute on function
  public.elegir_oferta(uuid), public.guardar_fotos_solicitud(uuid, text[])
from public, anon;
grant execute on function
  public.elegir_oferta(uuid), public.guardar_fotos_solicitud(uuid, text[])
to authenticated;

-- T4: un transportista aprobado envia y retira ofertas de precio fijo.

-- Copia el precio de la solicitud: no es negociable (D1). Falla si el
-- transportista no esta aprobado, si ya ofrecio en esta solicitud, si la
-- solicitud es propia o si ya no esta disponible.
create function public.enviar_oferta(solicitud_id uuid, llegada time, nota text default null)
returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  usuario uuid := auth.uid();
  hoy date := (now() at time zone 'America/Argentina/Buenos_Aires')::date;
  v_solicitud public.solicitudes;
  v_nota text := nullif(trim(coalesce(nota, '')), '');
  v_id uuid;
begin
  if usuario is null then
    raise exception 'sin_sesion';
  end if;
  if not exists (
    select 1 from public.transportistas
    where id = usuario and verificacion = 'aprobado'
  ) then
    raise exception 'no_aprobado';
  end if;
  if char_length(coalesce(v_nota, '')) > 500 then
    raise exception 'datos_invalidos';
  end if;

  select s.* into v_solicitud from public.solicitudes s
  where s.id = enviar_oferta.solicitud_id;
  if not found or v_solicitud.estado <> 'publicada' then
    raise exception 'solicitud_no_disponible';
  end if;
  if not v_solicitud.lo_antes_posible and v_solicitud.fecha < hoy then
    raise exception 'solicitud_vencida';
  end if;
  if v_solicitud.solicitante_id = usuario then
    raise exception 'oferta_propia';
  end if;

  begin
    insert into public.ofertas (solicitud_id, transportista_id, precio, llegada, nota)
    values (v_solicitud.id, usuario, v_solicitud.precio, enviar_oferta.llegada, v_nota)
    returning id into v_id;
  exception
    when unique_violation then
      raise exception 'oferta_duplicada';
  end;

  return v_id;
end;
$$;

-- Solo mientras siga pendiente: una vez elegida o rechazada, ya no se retira.
create function public.retirar_oferta(oferta_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.ofertas set estado = 'retirada'
  where id = retirar_oferta.oferta_id
    and transportista_id = auth.uid() and estado = 'pendiente';
  if not found then
    raise exception 'oferta_no_disponible';
  end if;
end;
$$;

revoke execute on function public.enviar_oferta(uuid, time, text), public.retirar_oferta(uuid)
from public, anon;
grant execute on function public.enviar_oferta(uuid, time, text), public.retirar_oferta(uuid)
to authenticated;

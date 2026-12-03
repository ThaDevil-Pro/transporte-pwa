-- Suspender un viaje de camión (2026-12-03)
-- El chofer de un camión puede suspender UNA salida (por ejemplo, no va a salir a las 13:00).
-- Solo esa salida deja de aparecer para apartar; las demás siguen normales. Sus apartados se
-- liberan sin cobro y se avisa a cada alumno. Se puede reanudar mientras la salida no haya pasado.
-- Las vans no cambian: ellas se activan por viaje (privado.viajes_activados).
create table if not exists privado.viajes_suspendidos (
  fecha date not null,
  hora time not null,
  camion integer not null,
  suspendido_por text,
  creado_en timestamptz not null default now(),
  primary key (fecha, hora, camion)
);
revoke all on privado.viajes_suspendidos from anon, authenticated;

-- ¿Se puede apartar en esta salida? Camiones: si no está suspendida. Vans: si el chofer la activó.
create or replace function privado.salida_activa(p_fecha date, p_hora time, p_camion integer)
returns boolean
language sql
stable
set search_path to ''
as $$
  select case when privado.es_van(p_camion)
    then exists (select 1 from privado.viajes_activados v where v.fecha = p_fecha and v.hora = p_hora and v.camion = p_camion)
    else not exists (select 1 from privado.viajes_suspendidos v where v.fecha = p_fecha and v.hora = p_hora and v.camion = p_camion)
  end
$$;

create or replace function privado.motivo_salida(p_fecha date, p_hora time, p_camion integer)
returns text
language sql
stable
set search_path to ''
as $$
  select case
    when privado.salida_activa(p_fecha, p_hora, p_camion) then null
    when privado.es_van(p_camion)
      then format('%s todavía no confirma este viaje. Aparecerá para apartar cuando el chofer lo active.', public._camion_nombre(p_camion))
    else format('El chofer de %s suspendió este viaje. Elige otra salida.', public._camion_nombre(p_camion))
  end
$$;

create or replace function public.chofer_suspender_viaje(p_token uuid, p_camion integer, p_fecha date, p_hora time without time zone, p_suspender boolean)
returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_ref text := _validar_sesion(p_token, array['Chofer', 'Admin']);
  v_rol text := (select rol from sesiones where token = p_token);
  v_q record;
  v_liberados int := 0;
begin
  perform _camion_valido(p_camion);
  if privado.es_van(p_camion) then
    raise exception 'Las vans no se suspenden: usa «Desactivar» en sus viajes';
  end if;
  if not exists (select 1 from _salidas_programadas(p_fecha, 1) s where s.camion = p_camion and s.hora = p_hora) then
    raise exception 'Esa salida ya no está en el horario';
  end if;
  if _salida_ts(p_fecha, p_hora) <= _ahora() - interval '3 hours' or privado.salida_cerrada(p_fecha, p_hora, p_camion) then
    raise exception 'Esa salida ya pasó';
  end if;
  perform pg_advisory_xact_lock(hashtext('salida:' || p_fecha::text || 'T' || p_hora::text));

  if coalesce(p_suspender, true) then
    insert into privado.viajes_suspendidos (fecha, hora, camion, suspendido_por)
    values (p_fecha, p_hora, p_camion, v_ref)
    on conflict (fecha, hora, camion) do nothing;
    -- Los apartados de esa salida se liberan sin cobro y se avisa a cada quien
    for v_q in
      delete from reservas where fecha = p_fecha and hora = p_hora and camion = p_camion returning matricula
    loop
      update privado.cambios_asiento set estado = 'cancelada', respondida_en = now()
      where estado = 'pendiente' and fecha = p_fecha and hora = p_hora and v_q.matricula in (pide, a);
      perform _avisar(v_q.matricula, 'viaje_suspendido', format(
        'El viaje de %s de la salida del %s se suspendió. Tu asiento se liberó sin cobro: aparta en otra salida.',
        _camion_nombre(p_camion), _salida_texto(p_fecha, p_hora)));
      v_liberados := v_liberados + 1;
    end loop;
  else
    delete from privado.viajes_suspendidos where fecha = p_fecha and hora = p_hora and camion = p_camion;
  end if;

  perform privado.log(v_rol, v_ref, case when coalesce(p_suspender, true) then 'viaje_suspendido' else 'viaje_reanudado' end,
    jsonb_build_object('camion', p_camion, 'fecha', p_fecha, 'hora', to_char(p_hora, 'HH24:MI'), 'liberados', v_liberados));
  perform _senal('salida:' || p_fecha::text || 'T' || p_hora::text || ':' || p_camion);
  return json_build_object('suspendida', coalesce(p_suspender, true), 'liberados', v_liberados);
end;
$function$;
revoke all on function public.chofer_suspender_viaje(uuid, integer, date, time without time zone, boolean) from public;
grant execute on function public.chofer_suspender_viaje(uuid, integer, date, time without time zone, boolean) to anon, authenticated;

-- Título de la notificación del aviso nuevo
do $$
declare
  v_def text := pg_get_functiondef('privado.push_titulo_aviso(text)'::regprocedure);
begin
  if position('viaje_suspendido' in v_def) = 0 then
    execute replace(v_def, $a$    else 'CAMIFY'$a$, $b$    when 'viaje_suspendido' then 'Se suspendió tu viaje'
    else 'CAMIFY'$b$);
  end if;
end $$;

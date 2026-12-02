-- El alumno sigue viendo su asiento y su camión mientras el viaje va en curso (2026-11-30)
-- Queja: los de Chinacates suben ~30 min después del corte y, como la salida ya tiene corte, la app
-- ocultaba «Tu asiento» y la tarjeta del viaje cambiaba a otro vehículo.
-- · privado.salida_en_curso: la salida es la del último corte del vehículo y este sigue EN_CAMINO.
-- · alumno_salidas: muestra esa salida a quien la apartó y aún no sube (sin dejar apartar: abierta = false).
-- · alumno_perfil: el «apartado» del alumno cuenta esa salida (así la tarjeta del viaje muestra su camión).

create or replace function privado.salida_en_curso(p_fecha date, p_hora time, p_camion integer)
returns boolean
language sql
stable
set search_path to ''
as $function$
  select exists (
    select 1 from public.estado_viaje e
    where e.id = p_camion and e.estado = 'EN_CAMINO'
      and (select (c.salida_fecha, c.salida_hora) from privado.cortes c
           where c.camion = p_camion order by c.id desc limit 1) = (p_fecha, p_hora))
$function$;
revoke all on function privado.salida_en_curso(date, time, integer) from public, anon, authenticated;

do $$
declare
  r record;
  v_def text;
begin
  for r in select * from (values
    ('public.alumno_salidas(uuid)',
     '        and not privado.salida_cerrada(s.fecha, s.hora, s.camion)',
     '        and (not privado.salida_cerrada(s.fecha, s.hora, s.camion)
             or (m.asiento is not null and privado.salida_en_curso(s.fecha, s.hora, s.camion)
                 and not exists (select 1 from abordajes b where b.matricula = v_yo)))'),
    ('public.alumno_salidas(uuid)',
     '_ahora() >= _salida_ts(s.fecha, s.hora) - interval ''12 hours'' as abierta,',
     '_ahora() >= _salida_ts(s.fecha, s.hora) - interval ''12 hours'' and not privado.salida_cerrada(s.fecha, s.hora, s.camion) as abierta,
             privado.salida_cerrada(s.fecha, s.hora, s.camion) as en_curso,'),
    ('public.alumno_perfil(uuid)',
     'and not privado.salida_cerrada(r.fecha, r.hora, r.camion)',
     'and (not privado.salida_cerrada(r.fecha, r.hora, r.camion) or privado.salida_en_curso(r.fecha, r.hora, r.camion))')
  ) t(fn, de, a) loop
    v_def := pg_get_functiondef(r.fn::regprocedure);
    if position(r.de in v_def) = 0 then
      raise exception 'No encontré el texto a cambiar en %: %', r.fn, r.de;
    end if;
    execute replace(v_def, r.de, r.a);
  end loop;
end $$;

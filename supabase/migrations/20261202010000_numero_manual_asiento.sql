-- Número manual de asientos en el editor de vehículos (2026-12-02)
-- · Un bloque puede traer "num": [n] o [n, m] (uno por asiento). Esos asientos llevan ese número;
--   los demás se numeran solos, en el orden de siempre, saltándose los números ya usados.
-- · Bloqueos: enteros del 1 al 80, sin repetidos, en una fila de dos deben ser consecutivos,
--   y no se le pone número a un asiento S/N.
-- · admin_vehiculo_guardar: cada apartado se queda en su mismo lugar físico (fila y columna);
--   si su número cambió, se mueve al número nuevo y se avisa al alumno. Las solicitudes de cambio
--   pendientes se ajustan igual (o se cancelan si su asiento ya no existe).

create or replace function privado.armar_asientos(p_cols integer, p_bloques jsonb, p_numeracion text default 'chofer')
returns jsonb
language plpgsql
immutable
set search_path to ''
as $function$
declare
  v_celdas int;
  v_distintas int;
  v_asientos int;
  v_rep int;
  v_res jsonb;
begin
  if p_cols is null or p_cols not between 3 and 6 then
    raise exception 'El ancho del vehículo no es válido';
  end if;
  if p_bloques is null or jsonb_typeof(p_bloques) <> 'array' then
    raise exception 'El acomodo de asientos no es válido';
  end if;
  if exists (
    select 1 from jsonb_array_elements(p_bloques) x
    where jsonb_typeof(x) <> 'object'
       or coalesce(x ->> 'w', '') not in ('1', '2')
       or coalesce(x ->> 'r', '') !~ '^[0-9]{1,2}$'
       or coalesce(x ->> 'c', '') !~ '^[0-9]$'
       or (x ->> 'r')::int > 29
       or (x ->> 'c')::int + (x ->> 'w')::int > p_cols
       or coalesce(jsonb_typeof(x -> 'roto'), 'boolean') <> 'boolean'
       or coalesce(jsonb_typeof(x -> 'extra'), 'boolean') <> 'boolean'
       or coalesce(jsonb_typeof(x -> 'sn'), 'boolean') <> 'boolean'
       or coalesce(jsonb_typeof(x -> 'antes'), 'boolean') <> 'boolean'
  ) then
    raise exception 'Hay asientos fuera del vehículo: acomódalos dentro del dibujo';
  end if;

  -- Números manuales
  if exists (
    select 1 from jsonb_array_elements(p_bloques) x
    where x ? 'num' and (
         jsonb_typeof(x -> 'num') <> 'array'
      or jsonb_array_length(x -> 'num') <> (x ->> 'w')::int
      or exists (select 1 from jsonb_array_elements(x -> 'num') v
                 where jsonb_typeof(v) <> 'number' or v::text !~ '^[0-9]{1,2}$' or v::text::int not between 1 and 80))
  ) then
    raise exception 'Los números de asiento deben ser enteros del 1 al 80';
  end if;
  if exists (select 1 from jsonb_array_elements(p_bloques) x
             where x ? 'num' and coalesce((x ->> 'sn')::boolean, false)) then
    raise exception 'Un asiento S/N no lleva número';
  end if;
  if exists (select 1 from jsonb_array_elements(p_bloques) x
             where x ? 'num' and (x ->> 'w')::int = 2
               and abs((x -> 'num' ->> 0)::int - (x -> 'num' ->> 1)::int) <> 1) then
    raise exception 'En una fila de dos los números deben ser seguidos (por ejemplo 27 y 28)';
  end if;
  select v into v_rep from (
    select (x -> 'num' ->> k)::int v
    from jsonb_array_elements(p_bloques) x, generate_series(0, (x ->> 'w')::int - 1) k
    where x ? 'num' and not coalesce((x ->> 'roto')::boolean, false)
  ) t group by v having count(*) > 1 order by v limit 1;
  if v_rep is not null then
    raise exception 'Hay dos asientos con el número %', v_rep;
  end if;

  with b as (
    select (x ->> 'r')::int r, (x ->> 'c')::int c, (x ->> 'w')::int w, coalesce((x ->> 'roto')::boolean, false) roto
    from jsonb_array_elements(p_bloques) x
  ), celdas as (
    select b.r, b.c + k as c, b.roto from b, generate_series(0, b.w - 1) k
  )
  select count(*), count(distinct (r, c)), count(*) filter (where not roto) into v_celdas, v_distintas, v_asientos from celdas;

  if v_asientos = 0 then
    raise exception 'Agrega al menos un asiento';
  end if;
  if v_celdas > 80 then
    raise exception 'Un vehículo puede tener hasta 80 asientos';
  end if;
  if v_celdas <> v_distintas then
    raise exception 'Hay asientos encimados: acomódalos en lugares distintos';
  end if;

  with b as (
    select x, (x ->> 'r')::int r, (x ->> 'c')::int c, (x ->> 'w')::int w,
           coalesce((x ->> 'extra')::boolean, false) extra, coalesce((x ->> 'sn')::boolean, false) sn,
           coalesce((x ->> 'antes')::boolean, false) antes, o
    from jsonb_array_elements(p_bloques) with ordinality t(x, o)
    where not coalesce((x ->> 'roto')::boolean, false)
  ), celdas as (
    select b.r, b.c + k as c, b.o, b.extra, b.sn, b.antes, (b.x -> 'num' ->> k)::int as manual
    from b, generate_series(0, b.w - 1) k
  ), auto as (
    -- Sin número al final, luego extras; en cada fila primero los marcados «antes» y,
    -- con numeración «puerta», luego el lado de la puerta
    select r, c, row_number() over (order by sn, extra, r, not antes,
             case when p_numeracion = 'puerta' and c * 2 >= p_cols then 0 else 1 end, c) as k
    from celdas where manual is null
  ), libres as (
    select g as n, row_number() over (order by g) as k
    from generate_series(1, 80) g
    where g not in (select manual from celdas where manual is not null)
  ), num as (
    select ce.r, ce.c, ce.o, ce.sn, coalesce(ce.manual, (select l.n from libres l join auto a on a.k = l.k where a.r = ce.r and a.c = ce.c))::int as n
    from celdas ce
  )
  select jsonb_agg(jsonb_build_object(
           'n', a.n, 'r', a.r, 'c', a.c,
           'par', (select p.n from num p where p.o = a.o and p.n <> a.n))
           || case when a.sn then '{"sn": true}'::jsonb else '{}'::jsonb end order by a.n)
    into v_res
  from num a;
  return v_res;
end;
$function$;
revoke all on function privado.armar_asientos(integer, jsonb, text) from public, anon, authenticated;

create or replace function public.admin_vehiculo_guardar(p_token uuid, p_id integer, p_nombre text, p_tipo text, p_cols integer, p_bloques jsonb, p_exclusivo boolean default false)
returns integer
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_admin text := _validar_sesion(p_token, array['Admin']);
  v_nombre text := regexp_replace(trim(coalesce(p_nombre, '')), '\s+', ' ', 'g');
  v_excl boolean := coalesce(p_exclusivo, false);
  v_asientos jsonb;
  v_viejos jsonb;
  v_mapa jsonb;
  v_mov jsonb;
  v_id int := p_id;
  v_q record;
  v_avisados int := 0;
  v_movidos int := 0;
  v_paleta text[] := array['#ff3b30', '#0a84ff', '#ffcc00', '#34c759', '#af52de', '#ff9500', '#5ac8fa', '#8e8e93'];
begin
  if char_length(v_nombre) not between 1 and 40 then
    raise exception 'Escribe un nombre de hasta 40 caracteres';
  end if;
  if v_nombre ~ '[<>&"''`\\]' then
    raise exception 'El nombre no puede llevar los signos < > & " '' ` \';
  end if;
  if p_tipo is null or p_tipo not in ('minivan', 'camion') then
    raise exception 'Elige si es minivan o camión';
  end if;
  v_asientos := privado.armar_asientos(p_cols, p_bloques, coalesce((select numeracion from estado_viaje where id = p_id), 'chofer'));
  if exists (select 1 from estado_viaje where activo and lower(nombre) = lower(v_nombre) and id is distinct from v_id) then
    raise exception 'Ya hay un vehículo con ese nombre';
  end if;

  if v_id is null then
    insert into estado_viaje (nombre, color, tipo, cols, bloques, asientos, estado, temporizador_activo, exclusivo_chinacates)
    values (v_nombre, v_paleta[1 + ((select count(*) from estado_viaje)::int % 8)], p_tipo, p_cols, p_bloques, v_asientos,
            'ESPERANDO', false, v_excl)
    returning id into v_id;
  else
    select asientos into v_viejos from estado_viaje where id = v_id and activo for update;
    if not found then
      raise exception 'Ese vehículo ya no existe';
    end if;
    update estado_viaje
       set nombre = v_nombre, tipo = p_tipo, cols = p_cols, bloques = p_bloques, asientos = v_asientos,
           exclusivo_chinacates = v_excl, updated_at = now()
     where id = v_id;

    -- Número viejo -> número nuevo del asiento que está en el mismo lugar (fila y columna)
    select coalesce(jsonb_object_agg(o ->> 'n', (nv ->> 'n')::int), '{}'::jsonb) into v_mapa
    from jsonb_array_elements(coalesce(v_viejos, '[]'::jsonb)) o
    join jsonb_array_elements(v_asientos) nv on nv ->> 'r' = o ->> 'r' and nv ->> 'c' = o ->> 'c';

    -- 1) Pierden su lugar: el asiento ya no existe, o el vehículo pasó a ser exclusivo de Chinacates
    for v_q in
      delete from reservas r
      where r.camion = v_id and r.fecha >= privado.hoy() and _salida_ts(r.fecha, r.hora) > _ahora()
        and (not v_mapa ? r.asiento::text
             or (v_excl and (select a.ubicacion from alumnos a where a.matricula = r.matricula) is distinct from 'chinacates'))
      returning r.matricula, r.fecha, r.hora
    loop
      perform _avisar(v_q.matricula, 'asiento_movido',
        format('El vehículo %s cambió y tu asiento de la salida del %s ya no está disponible. Vuelve a apartar tu lugar.',
               v_nombre, _salida_texto(v_q.fecha, v_q.hora)));
      v_avisados := v_avisados + 1;
    end loop;

    -- 2) Su lugar sigue pero cambió de número: se sacan y se vuelven a poner (por el índice único)
    with d as (
      delete from reservas r
      where r.camion = v_id and r.fecha >= privado.hoy() and _salida_ts(r.fecha, r.hora) > _ahora()
        and (v_mapa ->> r.asiento::text)::int <> r.asiento
      returning r.id, r.fecha, r.hora, r.tipo, r.matricula, r.creado_en, r.camion, (v_mapa ->> r.asiento::text)::int as nuevo
    )
    select coalesce(jsonb_agg(to_jsonb(d)), '[]'::jsonb) into v_mov from d;
    insert into reservas (id, fecha, hora, tipo, asiento, matricula, creado_en, camion)
    overriding system value
    select m.id, m.fecha, m.hora, m.tipo, m.nuevo, m.matricula, m.creado_en, m.camion
    from jsonb_to_recordset(v_mov) as m(id bigint, fecha date, hora time, tipo text, matricula text, creado_en timestamptz, camion smallint, nuevo int);
    for v_q in select * from jsonb_to_recordset(v_mov) as m(matricula text, fecha date, hora time, nuevo int) loop
      perform _avisar(v_q.matricula, 'asiento_movido',
        format('El vehículo %s cambió su numeración. Tu lugar es el mismo; ahora su número es el %s (salida del %s).',
               v_nombre, privado.etiqueta_asiento(v_id, v_q.nuevo), _salida_texto(v_q.fecha, v_q.hora)));
      v_movidos := v_movidos + 1;
    end loop;

    -- 3) Solicitudes de cambio pendientes: mismo lugar, número nuevo; si su asiento ya no existe, se cancelan
    update privado.cambios_asiento c
       set estado = 'cancelada', respondida_en = now()
     where c.camion = v_id and c.estado = 'pendiente'
       and (not v_mapa ? c.asiento_pide::text
            or (c.asiento_actual is not null and not v_mapa ? c.asiento_actual::text)
            or (c.asiento_nuevo is not null and not v_mapa ? c.asiento_nuevo::text));
    update privado.cambios_asiento c
       set asiento_pide = (v_mapa ->> c.asiento_pide::text)::int,
           asiento_actual = coalesce((v_mapa ->> c.asiento_actual::text)::int, c.asiento_actual),
           asiento_nuevo = coalesce((v_mapa ->> c.asiento_nuevo::text)::int, c.asiento_nuevo)
     where c.camion = v_id and c.estado = 'pendiente';
  end if;

  perform privado.log('Admin', v_admin, 'vehiculo_guardado', jsonb_build_object(
    'camion', v_id, 'nombre', v_nombre, 'tipo', p_tipo, 'asientos', jsonb_array_length(v_asientos),
    'exclusivo', v_excl, 'nuevo', p_id is null, 'avisados', v_avisados, 'movidos', v_movidos));
  return v_id;
end;
$function$;

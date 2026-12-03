-- El apartado perdido cuenta como boleto (2026-12-02)
-- Antes, después de un apartado perdido el conteo del día se reiniciaba y el siguiente viaje se
-- cobraba como nuevo: ida $60 + regreso perdido $60 + otro regreso $60 = $180 por un día.
-- Ahora cada boleto del día (viaje cobrado o apartado perdido) cubre dos viajes: el suyo y su par.
--   · Viaje sin viaje cubierto pendiente → se cobra y deja cubierto el siguiente.
--   · Viaje con uno cubierto pendiente → gratis.
--   · Apartado perdido → paga el viaje que se perdió y deja cubierto su par.
-- Equivale a: el viaje es gratis si movimientos < 2 × boletos. Se cuenta por orden y no por monto,
-- para que los becados (precio 0) y un cambio de beca a medio día no rompan los pares.
-- cobrar_perdido no cambia: el castigo sigue siendo el boleto completo.
create or replace function privado.cobro_viaje(p_matricula text)
returns numeric
language plpgsql
stable
set search_path to ''
as $function$
declare
  v_perdido boolean;
  v_cubiertos int := 0;
begin
  for v_perdido in
    select h.perdido from public.historial_viajes h
    where h.matricula = p_matricula
      and (h.fecha_hora at time zone 'America/Mexico_City')::date = (now() at time zone 'America/Mexico_City')::date
    order by h.fecha_hora, h.id
  loop
    if v_perdido then
      v_cubiertos := v_cubiertos + 1;
    elsif v_cubiertos > 0 then
      v_cubiertos := v_cubiertos - 1;
    else
      v_cubiertos := 1;
    end if;
  end loop;
  return case when v_cubiertos > 0 then 0 else privado.precio_boleto(p_matricula) end;
end;
$function$;

-- El aviso de apartado perdido ya no dice que el siguiente viaje se cobra como nuevo
do $$
declare
  v_f record;
  v_def text;
begin
  for v_f in
    select p.oid from pg_proc p
    where p.pronamespace = 'privado'::regnamespace and p.proname in ('hacer_corte', 'cobrar_perdidos_chinacates')
  loop
    v_def := pg_get_functiondef(v_f.oid);
    if position('Tu siguiente viaje se cobra como nuevo.' in v_def) > 0 then
      execute replace(v_def, 'Tu siguiente viaje se cobra como nuevo.',
        'Ese cobro cuenta como tu boleto del día: si viajas más tarde hoy, tu siguiente viaje ya está pagado.');
    end if;
  end loop;
end $$;

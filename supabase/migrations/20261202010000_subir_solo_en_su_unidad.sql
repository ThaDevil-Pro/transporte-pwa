-- No puede subir a una unidad si tiene apartado en otra (2026-12-02)
-- Al escanear el QR (o en el registro manual del chofer), si el alumno tiene asiento apartado en
-- OTRA unidad para la salida en curso, no se le deja subir: debe ir a su unidad o liberar su asiento.
-- «Salida en curso» es la misma ventana que usa _salida_actual: de 3 h antes a 1 h después de la
-- hora de salida, y sin corte todavía. Un apartado para el regreso de la tarde no bloquea la ida.
do $$
declare
  v_def text := pg_get_functiondef('public._abordar(integer,text,boolean,integer)'::regprocedure);
  v_ancla text := $a$  if v_corte_id is not null then
    -- Después del corte la salida es la del corte$a$;
begin
  if position(v_ancla in v_def) = 0 or position('  v_monto numeric := 0;' in v_def) = 0 then
    raise exception '_abordar cambió: revisa dónde va la validación';
  end if;
  v_def := replace(v_def, '  v_monto numeric := 0;', E'  v_monto numeric := 0;\n  v_r record;');
  execute replace(v_def, v_ancla, $b$  -- Tiene asiento apartado en otra unidad para la salida en curso: tiene que subir a esa
  select r.camion, r.asiento, r.hora into v_r
  from reservas r
  where r.matricula = p_matricula and r.camion <> p_camion
    and _salida_ts(r.fecha, r.hora) between _ahora() - interval '3 hours' and _ahora() + interval '1 hour'
    and not privado.salida_cerrada(r.fecha, r.hora, r.camion)
  order by abs(extract(epoch from _salida_ts(r.fecha, r.hora) - _ahora()))
  limit 1;
  if v_r.camion is not null then
    raise exception '% tiene apartado el asiento % en % (salida de las %). Debe subir a esa unidad o liberar su asiento en la app.',
      split_part(v_nombre, ' ', 1), v_r.asiento, _camion_nombre(v_r.camion), to_char(v_r.hora, 'HH24:MI');
  end if;

$b$ || v_ancla);
end $$;

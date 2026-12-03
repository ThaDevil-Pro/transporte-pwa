---
tags: [camify, decisiones]
actualizado: 2026-12-03
---

# Decisiones

Volver a [Inicio](Inicio.md)

| Fecha | Decisión | Por qué |
|---|---|---|
| 2026-12-03 | Los choferes de camión pueden **suspender una salida** (solo esa); sus apartados se liberan sin cobro con aviso | Para cuando un viaje no sale sin sacar la unidad de servicio todo el día (eso es la emergencia) |
| 2026-12-02 | No se sube a una unidad si tiene **apartado en otra** para la salida en curso (QR y manual) | Alumnos que apartaban en una y se subían a otra, dejando el asiento vacío y cobrando perdido |
| 2026-12-02 | El **apartado perdido cuenta como boleto** y cubre su par; ya no reinicia el conteo del día | Cobraba $180 por un día de ida y vuelta (caso 26010148) |
| 2026-11-18 | Notificaciones push para alumnos y botón **Instalar app** siempre visible si no está instalada | Avisar al abordar y emergencias; en iPhone solo hay push con la app instalada |
| 2026-11-18 | El buzón **bloquea** groserías en lugar de censurarlas | Que el buzón sirva para quejas respetuosas |
| 2026-11-18 | Push también para choferes y admins (ver [Notificaciones](negocio/Notificaciones.md)) | Que la administración se entere de emergencias aunque tenga la app cerrada |
| 2026-11-18 | No usar el sistema de avisos para mensajes personales | Es un canal oficial de la escuela |
| 2026-11-19 | Mapa por consulta cada ~3 s en vez de en vivo ([Tiempo real y carga](tecnico/Tiempo%20real%20y%20carga.md)) | Aguantar 150 alumnos apartando a la vez en el plan gratis |
| 2026-11-19 | **Un viaje apartado a la vez** ([Apartados y asientos](negocio/Apartados%20y%20asientos.md)) | Que nadie acapare lugares; liberar sí permite apartar otro; respaldo de 3 h si no se finaliza |
| 2026-11-21 | La **administración** también edita horarios y qué unidad sale ([Viaje del chofer](negocio/Viaje%20del%20chofer.md)) | Lo pidió la administración; no depender de que cada chofer los capture |
| 2026-11-22 | La deuda solo cuenta para **apartar (≤ $60) y subir (≤ $600)**; quien debe más de $60 puede ir de pie | La regla anterior (asiento forzado o no sube) no se había decidido y dejaba sin transporte a quien sí podía subir |
| 2026-11-25 | Camión Gris: el plegable y los 2 de la primera fila de la puerta son **S/N** (se apartan, sin número); se cuenta 1-2 tras el chofer, 3-4 puerta… fondo 35-36-37 | Así están en el camión; los 39 apartados de ese día se movieron al mismo lugar con aviso |
| 2026-11-26 | Los de **Chinacates suben después del corte** (QR o a mano) y se les cobra al momento en ese mismo corte; su «apartado perdido» se cobra al finalizar, no en el corte. **Finalizar** solo 40 min después del corte | El camión hace el corte al salir y después pasa por Chinacates |
| 2026-11-26 | **Corte automático** cuando el conteo llega a 0 (pg_cron cada 10 s, en el servidor); con el conteo encendido el chofer ya no puede hacer el corte a mano | Evitar errores humanos (cortar antes o tarde); no depende de que el teléfono del chofer esté abierto |
| 2026-11-26 | **Finalizar automático** a los 60 min del corte (antes 6 h) | Por si al chofer se le olvida; libera a los alumnos para apartar su siguiente viaje |
| 2026-12-02 | Camión Gris (Aarón Jr): tras el 25-26 van **27-28 del lado del chofer y 29-30 de la puerta**; luego 31-32 chofer y 33-34 puerta (bloques `antes`) | Así está numerado el camión; los 6 apartados de la salida de 13:00 de ese día se movieron al mismo lugar con aviso |
| 2026-12-02 | **Número manual de asientos** en el editor, con bloqueos (1-80, sin repetidos, filas de dos seguidas); al guardar, los apartados se quedan en su mismo lugar físico con aviso si cambió su número | Algunos camiones no siguen el orden automático; antes, al renumerar, los apartados se quedaban con el número y cambiaban de lugar sin avisar |
| 2026-12-02 | Con el viaje en camino, quien apartó y aún no sube **sigue viendo su asiento y su camión** | Queja de Chinacates: suben ~30 min después del corte y la app les ocultaba su lugar |
| 2026-11-24 | Camión Gris: numeración **puerta primero** y asiento plegable 40 en la escalera | Así están numerados los asientos en el camión; los apartados se movieron al mismo lugar físico con aviso |
| 2026-11-23 | Detector de congelamientos en la app y mejoras de velocidad (apertura rápida, barras sin desenfoque, lector QR bajo demanda) | Todos reportan congelamientos en iPhone que no se reproducen fuera del teléfono |
| 2026-11-23 | **v1.1**: QR válido **12 horas** y fijo mientras está abierto | Que la captura sirva todo el día y no haya rechazos en la parada |
| 2026-11-23 | Sesión de **chofer y admin sin vencimiento** | Se cerraba en pleno trabajo; es urgente que no pase |
| 2026-11-23 | **Vans**: sin pasajeros de pie y cada viaje se aparta solo si el chofer lo activa | No caben de pie y no salen todos los días; tenerlas siempre abiertas dejaba apartados en viajes que no salían |
| 2026-11-23 | En pantalla el saldo se muestra con signo de banco: **debe en negativo, a favor en positivo** (la base no cambia) | Lo pidió la administración: era confuso ver la deuda en positivo |
| 2026-11-23 | El código QR se acepta **hasta 1 hora** (antes 2 min) | Que el alumno pueda tomarle captura en su casa y subir aunque no tenga señal o batería |
| 2026-11-23 | «Pareja de viaje» pasa a llamarse **Compañero de viaje** (solo textos; el código sigue diciendo `pareja`) | Petición de la administración |
| 2026-11-23 | **Asientos rotos**: un bloque del acomodo con `roto: true` se dibuja en gris y no se numera ni se puede apartar | Camión Rojo: la fila 8 del lado de la puerta no tiene asientos; así no se recorre la numeración |
| 2026-11-23 | Emergencia: unidad **fuera de servicio el resto del día** y aviso solo a quien apartó o viaja en ella | Seguían apartando en la unidad descompuesta y el aviso asustaba a todos |
| 2026-11-23 | La tarjeta del viaje del alumno sigue a **su** camión hasta 3 h después de la hora programada | El camión sale tarde y el alumno veía el contador de la siguiente salida |
| 2026-11-23 | La pareja puede apartar **solo** y cualquiera puede liberar el del otro o los dos; en la última hora se cobra a cada quien su boleto | Hay parejas que un día no pueden o no quieren ir juntas |
| 2026-11-22 | **Se apaga el reacomodo de parejas**: sin filas dobles, la pareja elige separarse, otro vehículo o pedir el cambio (el otro alumno acepta o no) | Mover a alguien sin preguntar era lo más criticado por los alumnos |
| 2026-11-22 | Registro manual muestra el asiento apartado (y el de la pareja) con su lado | Que el chofer acomode rápido a quien no trae su QR |
| 2026-11-22 | **En vivo solo el personal**; alumnos consultan cada 15–25 s ([Tiempo real y carga](tecnico/Tiempo%20real%20y%20carga.md)) | Con 150 alumnos conectados cada cambio de un camión rebasaba los 100 mensajes/s del plan gratis |
| 2026-11-22 | Viajes olvidados se limpian solos (4 h sin corte / 6 h sin finalizar) ([Viaje del chofer](negocio/Viaje%20del%20chofer.md)) | Un abordaje del 4 de noviembre seguía "a bordo" y se iba a cobrar en el siguiente corte |
| 2026-11-22 | Emergencia libera los apartados de esa unidad | Si no, los alumnos quedaban bloqueados para apartar otra |
| 2026-11-22 | QR con 2 h de códigos guardados | Paradas sin señal: antes solo 5 min |
| 2026-11-21 | Cuentas `developer` excluidas de cortes y reportes ([Roles y cuentas](negocio/Roles%20y%20cuentas.md)) | Probar en producción sin ensuciar los números reales |
| 2026-11-21 | Cambiar o borrar una salida con apartados **pide confirmar y libera sin cobro**, con aviso; pasar de unidad conserva el asiento si cabe | Antes el alumno se quedaba con un asiento de una salida que ya no existía y bloqueado 3 h para apartar otra |
| 2026-11-21 | Lista de horarios del alumno: vehículo **completo debajo de la hora** | Los nombres largos ("Camión Rojo (Luis)") se partían o se cortaban |
| 2026-11-21 | **Becas de transporte** 50% / 100% con oficio firmado ([Cobros y adeudos](negocio/Cobros%20y%20adeudos.md)) | Lo pidió la administración; Finanzas no quería saldos inventados, así que el descuento va en el precio de cada cobro |
| 2026-11-19 | Aviso de privacidad y términos con datos reales del TecNM Campus Santiago Papasquiaro y correo camifyapptransporte@gmail.com | Lo exige la ley de datos personales y era la crítica más fácil de sostener |

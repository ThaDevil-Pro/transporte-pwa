// =====================================================================
// Vans: no siempre salen, así que cada salida aparece para apartar solo
// cuando el chofer activa el viaje. Camiones: siempre aparecen, pero el
// chofer puede suspender una salida (solo esa; las demás siguen normales).
// =====================================================================
import { $, esc, haptic, toast, confirm, setLoading } from './ui.js'
import { claveSalida, horaTexto, etiquetaDia } from './asientos.js'

export function initChoferViajes({ rpc, camion }) {
  const card = $('#driver-viajes')
  const lista = $('#driver-viajes-list')
  let salidas = []
  let peticion = 0

  async function cargar() {
    const bus = camion()
    if (!bus) return limpiar()
    const id = ++peticion
    const { data, error } = await rpc('chofer_salidas', { p_camion: bus })
    // Llegó tarde: el chofer ya cambió de vehículo
    if (id !== peticion || bus !== camion() || error) return
    salidas = (data || []).filter(s => new Date(s.salida_en) > Date.now())
    pintar()
  }

  function limpiar() {
    peticion++
    salidas = []
    card.hidden = true
  }

  function pintar() {
    card.hidden = !salidas.length
    const van = salidas[0]?.van
    $('#driver-viajes-titulo').textContent = van ? 'Viajes de la van' : 'Tus viajes'
    $('#driver-viajes-lead').textContent = van
      ? 'Las vans no siempre salen: los alumnos solo pueden apartar en un viaje cuando lo activas.'
      : 'Si un viaje no va a salir, suspéndelo: solo esa salida deja de aparecer para apartar.'
    lista.innerHTML = salidas.slice(0, 4).map(s => (s.van ? filaVan(s) : filaCamion(s))).join('')
  }

  // Camión: «Suspender viaje» libera sus apartados sin cobro; «Reanudar» lo vuelve a abrir
  function filaCamion(s) {
    const estado = s.activa
      ? s.ocupados ? `Normal · ${s.ocupados} ${s.ocupados === 1 ? 'apartado' : 'apartados'}` : 'Normal'
      : 'Suspendido · no aparece para apartar'
    const boton = s.activa
      ? `<button type="button" class="btn btn-sm btn-danger" data-suspender="1" data-k="${esc(claveSalida(s))}">Suspender viaje</button>`
      : `<button type="button" class="btn btn-sm btn-secondary" data-suspender="0" data-k="${esc(claveSalida(s))}">Reanudar</button>`
    return `<div class="row viaje-row${s.activa ? '' : ' is-suspendido'}">
        <span class="row-text"><span class="row-title">${esc(etiquetaDia(s.fecha))} · ${esc(horaTexto(s.hora))}</span>
        <span class="row-sub">${s.tipo === 'REGRESO' ? 'Regreso' : 'Ida'} · ${estado}</span></span>
        ${boton}
      </div>`
  }

  function filaVan(s) {
    const estado = s.activa
      ? s.ocupados ? `Activado · ${s.ocupados} ${s.ocupados === 1 ? 'apartado' : 'apartados'}` : 'Activado · ya se puede apartar'
      : 'Sin activar · no aparece para apartar'
    // Con apartados ya no se desactiva: si no sale, se usa Emergencia (avisa y libera)
    const boton = !s.activa
      ? `<button type="button" class="btn btn-sm btn-primary" data-activar="1" data-k="${esc(claveSalida(s))}">Activar viaje</button>`
      : !s.ocupados
        ? `<button type="button" class="btn btn-sm btn-secondary" data-activar="0" data-k="${esc(claveSalida(s))}">Desactivar</button>`
        : ''
    return `<div class="row viaje-row${s.activa ? ' is-activo' : ''}">
      <span class="row-text"><span class="row-title">${esc(etiquetaDia(s.fecha))} · ${esc(horaTexto(s.hora))}</span>
      <span class="row-sub">${s.tipo === 'REGRESO' ? 'Regreso' : 'Ida'} · ${estado}</span></span>
      ${boton}
    </div>`
  }

  lista.addEventListener('click', async e => {
    const sus = e.target.closest('[data-suspender]')
    if (sus) return suspender(sus)
    const btn = e.target.closest('[data-activar]')
    if (!btn) return
    const s = salidas.find(x => claveSalida(x) === btn.dataset.k)
    if (!s) return
    const activar = btn.dataset.activar === '1'
    if (!activar) {
      const ok = await confirm({
        title: '¿Desactivar este viaje?',
        message: `La salida de las ${horaTexto(s.hora)} dejará de aparecer para que los alumnos aparten.`,
        confirmLabel: 'Desactivar',
        destructive: true
      })
      if (!ok) return
    }
    haptic(8)
    setLoading(btn, true)
    const { error } = await rpc('chofer_activar_viaje', { p_camion: s.camion, p_fecha: s.fecha, p_hora: s.hora, p_activar: activar })
    setLoading(btn, false)
    if (error) {
      toast(error.message || 'No se pudo cambiar el viaje', { type: 'error', duration: 5000 })
      return
    }
    toast(activar ? `Viaje de las ${horaTexto(s.hora)} activado: ya aparece para apartar` : 'Viaje desactivado', { type: 'success' })
    cargar()
  })

  async function suspender(btn) {
    const s = salidas.find(x => claveSalida(x) === btn.dataset.k)
    if (!s) return
    const suspender = btn.dataset.suspender === '1'
    if (suspender) {
      const ok = await confirm({
        title: `¿Suspender el viaje de las ${horaTexto(s.hora)}?`,
        message: `Solo esta salida deja de aparecer para apartar; las demás siguen normales.${s.ocupados ? ` Se liberarán ${s.ocupados} ${s.ocupados === 1 ? 'apartado' : 'apartados'} sin cobro y les avisaremos.` : ''}`,
        confirmLabel: 'Suspender',
        destructive: true
      })
      if (!ok) return
    }
    haptic(8)
    setLoading(btn, true)
    const { data, error } = await rpc('chofer_suspender_viaje', { p_camion: s.camion, p_fecha: s.fecha, p_hora: s.hora, p_suspender: suspender })
    setLoading(btn, false)
    if (error) {
      toast(error.message || 'No se pudo cambiar el viaje', { type: 'error', duration: 5000 })
      return
    }
    toast(suspender
      ? `Viaje de las ${horaTexto(s.hora)} suspendido${data?.liberados ? ` · ${data.liberados} ${data.liberados === 1 ? 'apartado liberado' : 'apartados liberados'}` : ''}`
      : `Viaje de las ${horaTexto(s.hora)} reanudado: ya aparece para apartar`, { type: 'success', duration: 4000 })
    cargar()
  }

  return { cargar, limpiar }
}

extends Node3D

enum EstadoHilo {
	LIBRE,
	TRAZANDO_LAZO,
	LAZO_FORMADO,
	ENGANCHADO,
	AJUSTANDO,
	AJUSTADO,
	CADENETA,
	PUNTO_BAJO,
}

@export var color_hilo: Color = Color("#B49AD8")
@export var color_punta_normal: Color = Color(0.78, 0.68, 0.94, 1.0)
@export var color_punta_cerca: Color = Color(0.95, 0.88, 1.0, 1.0)
@export var color_punta_agarrada: Color = Color(0.55, 0.95, 0.68, 1.0)
@export var grosor: float = 0.0048

const CANTIDAD_PUNTOS: int = 9
const LONGITUD_SEGMENTO_MIN: float = 0.045
const LONGITUD_SEGMENTO_MAX: float = 0.14
const ALTURA_SUPERFICIE_MESA: float = 0.815
const ITERACIONES_RELAJACION: int = 6

const PASO_MUESTREO_TRAZO: float = 0.018
const ANGULO_MIN_LAZO: float = 3.85
const RADIO_MIN_LAZO: float = 0.030
const DISTANCIA_CRUCE_LAZO: float = 0.095

var estado_hilo: EstadoHilo = EstadoHilo.LIBRE
var puntos: Array[Vector3] = []
var tramos_extra: Array = []
var tramos_base_pb: Array = []
var tramos_resaltado_pb: Array = []
var trazo_puntos: Array[Vector3] = []
var lazo_puntos: Array[Vector3] = []

var malla_hilo: MeshInstance3D
var material_hilo: StandardMaterial3D
var malla_base_pb: MeshInstance3D
var material_base_pb: StandardMaterial3D
var malla_resaltado_pb: MeshInstance3D
var material_resaltado_pb: StandardMaterial3D
var etiqueta_pb: Label3D
var punta_visual: MeshInstance3D
var material_punta: StandardMaterial3D
var ovillo: Node3D
var ganchillo_objetivo: Node3D

var ultima_pos_ovillo: Vector3 = Vector3.ZERO
var ultima_tf_ganchillo: Transform3D = Transform3D.IDENTITY
var centro_lazo_local: Vector3 = Vector3.ZERO
var radio_lazo_real: float = 0.07
var lazo_en_dedo: bool = false
var centro_dedo_local: Vector3 = Vector3.ZERO
var eje_dedo_local: Vector3 = Vector3.FORWARD
var angulo_dedo_acumulado: float = 0.0
var vec_dedo_anterior: Vector3 = Vector3.ZERO
var progreso_trazo_lazo: float = 0.0
var progreso_salida_nudo: float = 0.0
var factor_ajuste: float = 0.0
var cantidad_cadenetas: int = 0
var cantidad_puntos_bajos: int = 0
var ultimo_pb_base_renderizado: int = -1
var lazos_en_ganchillo: int = 1
var lazada_en_ganchillo: bool = false
var gancho_en_eslabon_pb: bool = false
var progreso_jalon_cadeneta: float = 0.0
var progreso_jalon_pb: float = 0.0
var punto_tension_local: Vector3 = Vector3.ZERO
var usando_tension_manual: bool = false
var tiene_dedos_izq: bool = false
var enhebrado_menique_fijo: bool = false
var enhebrado_anular_fijo: bool = false
var enhebrado_indice_fijo: bool = false
var pos_indice_izq_local: Vector3 = Vector3.ZERO
var pos_anular_izq_local: Vector3 = Vector3.ZERO
var pos_menique_izq_local: Vector3 = Vector3.ZERO
var pos_palma_izq_local: Vector3 = Vector3.ZERO
var pos_pulgar_izq_local: Vector3 = Vector3.ZERO
var longitud_segmento: float = LONGITUD_SEGMENTO_MIN
var arrastrando: bool = false
var _malla_sucia: bool = false
var _tiempo_malla: float = 0.0
var _ultimo_estado_resaltado_pb: int = -1


func _ready() -> void:
	ovillo = get_parent().get_node_or_null("OvilloLila")

	material_hilo = StandardMaterial3D.new()
	material_hilo.albedo_color = color_hilo
	material_hilo.roughness = 0.9

	malla_hilo = MeshInstance3D.new()
	malla_hilo.material_override = material_hilo
	add_child(malla_hilo)

	material_base_pb = StandardMaterial3D.new()
	material_base_pb.albedo_color = Color(0.54, 0.44, 0.72, 1.0)
	material_base_pb.roughness = 0.85

	malla_base_pb = MeshInstance3D.new()
	malla_base_pb.material_override = material_base_pb
	malla_base_pb.visible = false
	add_child(malla_base_pb)

	material_resaltado_pb = StandardMaterial3D.new()
	material_resaltado_pb.albedo_color = Color(0.02, 0.58, 1.0, 1.0)
	material_resaltado_pb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	malla_resaltado_pb = MeshInstance3D.new()
	malla_resaltado_pb.material_override = material_resaltado_pb
	malla_resaltado_pb.visible = false
	add_child(malla_resaltado_pb)

	etiqueta_pb = Label3D.new()
	etiqueta_pb.pixel_size = 0.00085
	etiqueta_pb.font_size = 24
	etiqueta_pb.outline_size = 4
	etiqueta_pb.modulate = Color(1.0, 0.96, 0.78, 1.0)
	etiqueta_pb.visible = false
	add_child(etiqueta_pb)

	material_punta = StandardMaterial3D.new()
	material_punta.albedo_color = color_punta_normal

	var esfera_punta := SphereMesh.new()
	esfera_punta.radius = 0.022
	esfera_punta.height = 0.044

	punta_visual = MeshInstance3D.new()
	punta_visual.mesh = esfera_punta
	punta_visual.material_override = material_punta
	add_child(punta_visual)

	_inicializar_puntos()
	_actualizar_malla()


func _process(delta: float) -> void:
	if ovillo == null:
		return

	_tiempo_malla += delta
	var ancla_actual: Vector3 = _calcular_ancla_ovillo()
	var ovillo_movido: bool = ancla_actual.distance_squared_to(ultima_pos_ovillo) > 0.000001

	if estado_hilo in [EstadoHilo.ENGANCHADO, EstadoHilo.AJUSTANDO, EstadoHilo.AJUSTADO, EstadoHilo.CADENETA, EstadoHilo.PUNTO_BAJO] and ganchillo_objetivo:
		var tf_actual: Transform3D = ganchillo_objetivo.global_transform
		var gancho_movido: bool = (
			tf_actual.origin.distance_squared_to(ultima_tf_ganchillo.origin) > 0.000002
			or tf_actual.basis.y.dot(ultima_tf_ganchillo.basis.y) < 0.9996
			or tf_actual.basis.x.dot(ultima_tf_ganchillo.basis.x) < 0.9996
		)
		if ovillo_movido or gancho_movido:
			ultima_pos_ovillo = ancla_actual
			ultima_tf_ganchillo = tf_actual
			_malla_sucia = true

		if _malla_sucia and (_tiempo_malla >= 0.040 or estado_hilo not in [EstadoHilo.CADENETA, EstadoHilo.PUNTO_BAJO]):
			_malla_sucia = false
			_tiempo_malla = 0.0
			if estado_hilo == EstadoHilo.CADENETA:
				_reconstruir_cadeneta()
			elif estado_hilo == EstadoHilo.PUNTO_BAJO:
				_reconstruir_punto_bajo()
			else:
				_reconstruir_segunda_mitad_ganchillo()
			_actualizar_malla()
		return

	if arrastrando:
		return

	if ovillo_movido:
		ultima_pos_ovillo = ancla_actual
		puntos[0] = ancla_actual
		if estado_hilo == EstadoHilo.LIBRE:
			_relajar_cadena(delta)
			_aplicar_ruta_enhebrado()
		_actualizar_malla()
	elif estado_hilo == EstadoHilo.LIBRE and (enhebrado_menique_fijo or enhebrado_anular_fijo or enhebrado_indice_fijo):
		_aplicar_ruta_enhebrado()
		_actualizar_malla()


func reiniciar() -> void:
	estado_hilo = EstadoHilo.LIBRE
	ganchillo_objetivo = null
	arrastrando = false
	tramos_extra.clear()
	trazo_puntos.clear()
	lazo_puntos.clear()
	progreso_trazo_lazo = 0.0
	progreso_salida_nudo = 0.0
	factor_ajuste = 0.0
	cantidad_cadenetas = 0
	cantidad_puntos_bajos = 0
	ultimo_pb_base_renderizado = -1
	lazos_en_ganchillo = 1
	lazada_en_ganchillo = false
	gancho_en_eslabon_pb = false
	progreso_jalon_cadeneta = 0.0
	progreso_jalon_pb = 0.0
	usando_tension_manual = false
	lazo_en_dedo = false
	angulo_dedo_acumulado = 0.0
	vec_dedo_anterior = Vector3.ZERO
	tiene_dedos_izq = false
	enhebrado_menique_fijo = false
	enhebrado_anular_fijo = false
	enhebrado_indice_fijo = false
	if punta_visual:
		punta_visual.visible = true
	_inicializar_puntos()
	_actualizar_malla()


func _inicializar_puntos() -> void:
	puntos.clear()
	var inicio: Vector3 = _calcular_ancla_ovillo()
	var fin: Vector3 = inicio + Vector3(0.22, -0.04, 0.18)
	ultima_pos_ovillo = inicio

	for i in range(CANTIDAD_PUNTOS):
		var t: float = float(i) / float(CANTIDAD_PUNTOS - 1)
		var punto: Vector3 = inicio.lerp(fin, t)
		punto.y -= sin(t * PI) * 0.02
		puntos.append(_limitar_sobre_mesa(punto))


func _calcular_ancla_ovillo() -> Vector3:
	if ovillo == null:
		return Vector3.ZERO
	return to_local(ovillo.global_position) + Vector3(0.08, -0.05, 0.05)


func obtener_longitud_extendida() -> float:
	if puntos.size() < 2:
		return 0.0
	return _calcular_ancla_ovillo().distance_to(puntos[puntos.size() - 1])


func obtener_punta_global() -> Vector3:
	if estado_hilo in [EstadoHilo.CADENETA, EstadoHilo.PUNTO_BAJO]:
		return to_global(_obtener_punto_hebra_cadeneta_local())
	if puntos.is_empty():
		return global_position
	return to_global(puntos[puntos.size() - 1])


func obtener_centro_lazo_global() -> Vector3:
	return to_global(centro_lazo_local)


func obtener_radio_lazo() -> float:
	return radio_lazo_real


func obtener_punto_hebra_trabajo_global() -> Vector3:
	if estado_hilo in [EstadoHilo.CADENETA, EstadoHilo.PUNTO_BAJO]:
		return to_global(_obtener_punto_hebra_cadeneta_local())
	if puntos.size() >= 2:
		return to_global(puntos[0].lerp(puntos[1], 0.5))
	return to_global(_calcular_ancla_ovillo())


func puede_agarrar_punta() -> bool:
	return estado_hilo in [
		EstadoHilo.LIBRE,
		EstadoHilo.TRAZANDO_LAZO,
		EstadoHilo.LAZO_FORMADO,
		EstadoHilo.AJUSTANDO,
		EstadoHilo.CADENETA,
		EstadoHilo.PUNTO_BAJO,
	]


func iniciar_trazo_lazo() -> void:
	if estado_hilo != EstadoHilo.LIBRE:
		return
	estado_hilo = EstadoHilo.TRAZANDO_LAZO
	progreso_trazo_lazo = 0.0
	lazo_en_dedo = false
	angulo_dedo_acumulado = 0.0
	vec_dedo_anterior = Vector3.ZERO
	trazo_puntos.clear()
	if not puntos.is_empty():
		trazo_puntos.append(puntos[puntos.size() - 1])
	else:
		trazo_puntos.append(_calcular_ancla_ovillo() + Vector3(0.20, 0.0, 0.14))


func actualizar_dedo_nudo(pos_dedo_mundo: Vector3, eje_dedo_mundo: Vector3) -> void:
	centro_dedo_local = to_local(pos_dedo_mundo)
	var eje_loc: Vector3 = (global_transform.basis.inverse() * eje_dedo_mundo).normalized()
	if eje_loc.length_squared() > 0.01:
		eje_dedo_local = eje_loc
	if estado_hilo == EstadoHilo.LAZO_FORMADO and lazo_en_dedo:
		centro_lazo_local = centro_dedo_local
		_reconstruir_lazo_en_dedo()
		_actualizar_malla()


func evaluar_enrollado_en_dedo(pos_dedo_mundo: Vector3, eje_dedo_mundo: Vector3, pos_punta_mundo: Vector3) -> bool:
	if estado_hilo != EstadoHilo.TRAZANDO_LAZO:
		return false
	actualizar_dedo_nudo(pos_dedo_mundo, eje_dedo_mundo)
	var punta_loc: Vector3 = to_local(pos_punta_mundo)
	var rel: Vector3 = punta_loc - centro_dedo_local
	if rel.length() > 0.125:
		angulo_dedo_acumulado = maxf(0.0, angulo_dedo_acumulado - 0.08)
		vec_dedo_anterior = Vector3.ZERO
		progreso_trazo_lazo = clampf(angulo_dedo_acumulado / 2.9, 0.0, 1.0)
		return false

	var perp: Vector3 = rel - eje_dedo_local * rel.dot(eje_dedo_local)
	if perp.length() >= 0.015:
		if vec_dedo_anterior != Vector3.ZERO:
			var d_ang: float = vec_dedo_anterior.signed_angle_to(perp, eje_dedo_local)
			angulo_dedo_acumulado += clampf(d_ang, -0.45, 0.45)
		vec_dedo_anterior = perp

	progreso_trazo_lazo = clampf(absf(angulo_dedo_acumulado) / 2.1, 0.0, 1.0)
	if absf(angulo_dedo_acumulado) >= 2.1:
		estado_hilo = EstadoHilo.LAZO_FORMADO
		lazo_en_dedo = true
		centro_lazo_local = centro_dedo_local
		radio_lazo_real = 0.036
		_reconstruir_lazo_en_dedo()
		_actualizar_malla()
		return true
	return false


func _reconstruir_lazo_en_dedo() -> void:
	var ref: Vector3 = Vector3.UP if absf(eje_dedo_local.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var u: Vector3 = eje_dedo_local.cross(ref).normalized()
	var v: Vector3 = eje_dedo_local.cross(u).normalized()

	lazo_puntos.clear()
	for i in range(17):
		var ang: float = float(i) / 16.0 * TAU
		lazo_puntos.append(centro_dedo_local + (u * cos(ang) + v * sin(ang)) * radio_lazo_real)

	tramos_extra = [lazo_puntos]
	var entrada_lazo: Vector3 = centro_dedo_local - u * radio_lazo_real
	var cola: Vector3 = entrada_lazo + Vector3(0.0, -0.045, 0.025)
	puntos = [_calcular_ancla_ovillo(), entrada_lazo, cola]


func mover_punta_global(pos_mundo: Vector3) -> void:
	if puntos.is_empty() or estado_hilo in [EstadoHilo.ENGANCHADO, EstadoHilo.AJUSTADO]:
		return

	arrastrando = true
	var destino_local: Vector3 = _limitar_sobre_mesa(to_local(pos_mundo))

	match estado_hilo:
		EstadoHilo.LIBRE:
			puntos[0] = _calcular_ancla_ovillo()
			ultima_pos_ovillo = puntos[0]
			puntos[puntos.size() - 1] = destino_local
			_relajar_cadena(get_process_delta_time())
			_aplicar_ruta_enhebrado()

		EstadoHilo.TRAZANDO_LAZO:
			_actualizar_trazo_lazo(destino_local)

		EstadoHilo.LAZO_FORMADO:
			# Mueve la cola libre sin destruir el bucle creado por el estudiante.
			_reconstruir_con_cola(destino_local)

		EstadoHilo.AJUSTANDO:
			_actualizar_cola_ajuste(destino_local)

		EstadoHilo.CADENETA, EstadoHilo.PUNTO_BAJO:
			usando_tension_manual = true
			punto_tension_local = destino_local
			if estado_hilo == EstadoHilo.PUNTO_BAJO:
				_reconstruir_punto_bajo()
			else:
				_reconstruir_cadeneta()

	_actualizar_malla()


func soltar_trabajo_en_mesa() -> void:
	arrastrando = false
	usando_tension_manual = false
	tiene_dedos_izq = false
	ganchillo_objetivo = null
	if punta_visual:
		punta_visual.visible = false
	if estado_hilo == EstadoHilo.PUNTO_BAJO:
		ultimo_pb_base_renderizado = -1
		_reconstruir_punto_bajo()
	elif estado_hilo == EstadoHilo.CADENETA:
		_reconstruir_cadeneta()
	_actualizar_malla()


func soltar_punta() -> void:
	arrastrando = false
	if estado_hilo == EstadoHilo.LIBRE:
		_relajar_cadena(0.016)
		_actualizar_malla()
	elif estado_hilo in [EstadoHilo.CADENETA, EstadoHilo.PUNTO_BAJO]:
		usando_tension_manual = false
		if estado_hilo == EstadoHilo.PUNTO_BAJO:
			_reconstruir_punto_bajo()
		else:
			_reconstruir_cadeneta()
		_actualizar_malla()


func _actualizar_trazo_lazo(destino_local: Vector3) -> void:
	if trazo_puntos.is_empty():
		trazo_puntos.append(destino_local)
	else:
		var ultimo: Vector3 = trazo_puntos[trazo_puntos.size() - 1]
		if ultimo.distance_to(destino_local) >= PASO_MUESTREO_TRAZO:
			trazo_puntos.append(destino_local)
			if trazo_puntos.size() > 65:
				trazo_puntos.remove_at(0)

	var nuevos: Array[Vector3] = [_calcular_ancla_ovillo()]
	nuevos.append_array(trazo_puntos)
	if nuevos[nuevos.size() - 1].distance_to(destino_local) > 0.004:
		nuevos.append(destino_local)
	puntos = nuevos

	_evaluar_cierre_lazo(destino_local)


func _evaluar_cierre_lazo(punta_actual: Vector3) -> void:
	if trazo_puntos.size() < 10:
		progreso_trazo_lazo = 0.0
		return

	# Centroide de los puntos trazados por la mano en el espacio 3D.
	var centro := Vector3.ZERO
	for p in trazo_puntos:
		centro += p
	centro /= float(trazo_puntos.size())

	var angulo_acumulado: float = 0.0
	var radio_suma: float = 0.0
	var muestras_validas: int = 0

	for i in range(trazo_puntos.size() - 1):
		var v1 := Vector2(trazo_puntos[i].x - centro.x, trazo_puntos[i].z - centro.z)
		var v2 := Vector2(trazo_puntos[i + 1].x - centro.x, trazo_puntos[i + 1].z - centro.z)
		var r1: float = v1.length()
		if r1 > 0.015 and v2.length() > 0.015:
			angulo_acumulado += v1.angle_to(v2)
			radio_suma += r1
			muestras_validas += 1

	if muestras_validas < 6:
		return

	var radio_medio: float = radio_suma / float(muestras_validas)
	var vueltas: float = absf(angulo_acumulado)
	progreso_trazo_lazo = clampf(vueltas / ANGULO_MIN_LAZO, 0.0, 1.0)

	if vueltas < ANGULO_MIN_LAZO or radio_medio < RADIO_MIN_LAZO:
		return

	# Comprobamos si la mano volvió a cruzar sobre un tramo previo del bucle o sobre la hebra base.
	var cruzo_hebra: bool = false
	var limite_previo: int = maxi(1, trazo_puntos.size() - 8)
	for i in range(limite_previo):
		if punta_actual.distance_to(trazo_puntos[i]) <= DISTANCIA_CRUCE_LAZO:
			cruzo_hebra = true
			break

	if not cruzo_hebra:
		var punto_base: Vector3 = Geometry3D.get_closest_point_to_segment(
			punta_actual,
			_calcular_ancla_ovillo(),
			trazo_puntos[0]
		)
		if punta_actual.distance_to(punto_base) <= DISTANCIA_CRUCE_LAZO:
			cruzo_hebra = true

	if not cruzo_hebra:
		return

	# El bucle del usuario queda fijado con su centro y tamaño reales.
	estado_hilo = EstadoHilo.LAZO_FORMADO
	centro_lazo_local = centro
	radio_lazo_real = clampf(radio_medio, 0.045, 0.13)
	lazo_puntos = trazo_puntos.duplicate()
	_reconstruir_con_cola(punta_actual)


func _reconstruir_con_cola(cola_local: Vector3) -> void:
	var nuevos: Array[Vector3] = [_calcular_ancla_ovillo()]
	nuevos.append_array(lazo_puntos)
	var fin_lazo: Vector3 = lazo_puntos[lazo_puntos.size() - 1]
	nuevos.append(fin_lazo.lerp(cola_local, 0.5))
	nuevos.append(cola_local)
	puntos = nuevos


func punto_dentro_de_lazo(pos_mundo: Vector3) -> bool:
	if estado_hilo != EstadoHilo.LAZO_FORMADO:
		return false
	var pos_local: Vector3 = to_local(pos_mundo)
	if lazo_en_dedo:
		return pos_local.distance_to(centro_lazo_local) <= maxf(radio_lazo_real * 1.45, 0.062)
	var dist_xz: float = Vector2(pos_local.x - centro_lazo_local.x, pos_local.z - centro_lazo_local.z).length()
	var dist_y: float = absf(pos_local.y - centro_lazo_local.y)
	return dist_xz <= maxf(radio_lazo_real * 0.95, 0.075) and dist_y <= 0.075


func actualizar_guia_enhebrado(
	menique_ok: bool,
	anular_ok: bool,
	indice_ok: bool,
	pos_menique_mundo: Vector3,
	pos_anular_mundo: Vector3,
	pos_indice_mundo: Vector3
) -> void:
	enhebrado_menique_fijo = menique_ok
	enhebrado_anular_fijo = anular_ok
	enhebrado_indice_fijo = indice_ok
	if pos_menique_mundo != Vector3.ZERO:
		pos_menique_izq_local = _limitar_sobre_mesa(to_local(pos_menique_mundo))
	if pos_anular_mundo != Vector3.ZERO:
		pos_anular_izq_local = _limitar_sobre_mesa(to_local(pos_anular_mundo))
	if pos_indice_mundo != Vector3.ZERO:
		pos_indice_izq_local = _limitar_sobre_mesa(to_local(pos_indice_mundo))
	if estado_hilo == EstadoHilo.LIBRE:
		_aplicar_ruta_enhebrado()
		_actualizar_malla()


func _aplicar_ruta_enhebrado() -> void:
	if puntos.size() < CANTIDAD_PUNTOS:
		return
	if not (enhebrado_menique_fijo or enhebrado_anular_fijo or enhebrado_indice_fijo):
		return

	var ancla: Vector3 = _calcular_ancla_ovillo()
	var ruta: Array[Vector3] = [ancla]
	if enhebrado_menique_fijo:
		ruta.append(pos_menique_izq_local)
	if enhebrado_anular_fijo:
		ruta.append(pos_anular_izq_local)
	if enhebrado_indice_fijo:
		ruta.append(pos_indice_izq_local)

	var punta_actual: Vector3 = puntos[puntos.size() - 1]
	if enhebrado_indice_fijo and not arrastrando:
		punta_actual = _limitar_sobre_mesa(pos_indice_izq_local + Vector3(0.055, -0.025, 0.025))
	ruta.append(punta_actual)

	var total_seg: int = ruta.size() - 1
	for i in range(CANTIDAD_PUNTOS):
		var u: float = float(i) / float(CANTIDAD_PUNTOS - 1)
		var pos_f: float = u * float(total_seg)
		var idx: int = mini(int(pos_f), total_seg - 1)
		var frac: float = pos_f - float(idx)
		puntos[i] = ruta[idx].lerp(ruta[idx + 1], frac)


func actualizar_mano_izquierda_tejer(
	pos_indice_mundo: Vector3,
	pos_anular_mundo: Vector3,
	activa: bool,
	pos_menique_mundo: Vector3 = Vector3.ZERO,
	pos_pulgar_mundo: Vector3 = Vector3.ZERO,
	pos_palma_mundo: Vector3 = Vector3.ZERO
) -> void:
	var prev_activa: bool = tiene_dedos_izq
	tiene_dedos_izq = activa
	if not activa or pos_indice_mundo == Vector3.ZERO:
		return
	var nuevo_ind: Vector3 = _sanitizar_punto_trabajo(to_local(pos_indice_mundo))
	var nuevo_anu: Vector3 = _sanitizar_punto_trabajo(to_local(pos_anular_mundo)) if pos_anular_mundo != Vector3.ZERO else nuevo_ind
	var nuevo_men: Vector3 = _sanitizar_punto_trabajo(to_local(pos_menique_mundo)) if pos_menique_mundo != Vector3.ZERO else nuevo_anu
	var movido: bool = (
		not prev_activa
		or nuevo_ind.distance_squared_to(pos_indice_izq_local) > 0.000004
		or nuevo_anu.distance_squared_to(pos_anular_izq_local) > 0.000004
		or nuevo_men.distance_squared_to(pos_menique_izq_local) > 0.000004
	)
	pos_indice_izq_local = nuevo_ind
	pos_anular_izq_local = nuevo_anu
	pos_menique_izq_local = nuevo_men
	pos_palma_izq_local = (
		_sanitizar_punto_trabajo(to_local(pos_palma_mundo))
		if pos_palma_mundo != Vector3.ZERO
		else pos_anular_izq_local
	)
	pos_pulgar_izq_local = (
		_sanitizar_punto_trabajo(to_local(pos_pulgar_mundo))
		if pos_pulgar_mundo != Vector3.ZERO
		else pos_indice_izq_local + Vector3(0.0, -0.045, 0.02)
	)
	if movido and estado_hilo in [EstadoHilo.CADENETA, EstadoHilo.PUNTO_BAJO]:
		if punta_visual:
			punta_visual.visible = false
		_malla_sucia = true


func enganchar_con_ganchillo(nodo_ganchillo: Node3D) -> void:
	estado_hilo = EstadoHilo.ENGANCHADO
	arrastrando = false
	ganchillo_objetivo = nodo_ganchillo
	if punta_visual:
		punta_visual.visible = false
	if ganchillo_objetivo:
		ultima_tf_ganchillo = ganchillo_objetivo.global_transform
	_reconstruir_segunda_mitad_ganchillo()
	_actualizar_malla()


func actualizar_salida_nudo(progreso: float) -> void:
	if estado_hilo != EstadoHilo.ENGANCHADO:
		return
	progreso_salida_nudo = clampf(maxf(progreso_salida_nudo, progreso), 0.0, 1.0)
	_reconstruir_segunda_mitad_ganchillo()
	_actualizar_malla()


func iniciar_ajuste_en_ganchillo(nodo_ganchillo: Node3D) -> void:
	estado_hilo = EstadoHilo.AJUSTANDO
	ganchillo_objetivo = nodo_ganchillo
	factor_ajuste = 0.0
	if punta_visual:
		punta_visual.visible = true
	_reconstruir_segunda_mitad_ganchillo()
	_actualizar_malla()


func actualizar_progreso_ajuste(nuevo_factor: float) -> void:
	if estado_hilo != EstadoHilo.AJUSTANDO:
		return
	factor_ajuste = clampf(maxf(factor_ajuste, nuevo_factor), 0.0, 1.0)
	if factor_ajuste >= 0.98:
		estado_hilo = EstadoHilo.AJUSTADO
		factor_ajuste = 1.0
		if punta_visual:
			punta_visual.visible = false
	_reconstruir_segunda_mitad_ganchillo()
	_actualizar_malla()


func _actualizar_cola_ajuste(destino_local: Vector3) -> void:
	if puntos.size() >= 2:
		puntos[puntos.size() - 1] = destino_local


func _reconstruir_segunda_mitad_ganchillo() -> void:
	if ganchillo_objetivo == null:
		return

	if estado_hilo == EstadoHilo.ENGANCHADO:
		# Mientras saca la lazada, el bucle exterior se contrae gradualmente siguiendo el tirón.
		var punta_ganchillo: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, 0.19, 0.0)))
		var nuevos: Array[Vector3] = [_calcular_ancla_ovillo()]
		var compresion: float = progreso_salida_nudo * 0.45
		for p in lazo_puntos:
			nuevos.append(p.lerp(centro_lazo_local, compresion))
		nuevos.append(centro_lazo_local)
		nuevos.append(punta_ganchillo)
		nuevos.append(centro_lazo_local + Vector3(0.04, 0.01, 0.03))
		puntos = nuevos
		return

	# En AJUSTANDO / AJUSTADO el lazo rodea el vástago y se cierra según factor_ajuste.
	var centro: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, 0.14, 0.0)))
	var basis_local: Basis = global_transform.basis.inverse() * ganchillo_objetivo.global_transform.basis
	var eje_x: Vector3 = basis_local.x.normalized()
	var eje_y: Vector3 = basis_local.y.normalized()
	var eje_z: Vector3 = basis_local.z.normalized()

	var radio_actual: float = lerpf(0.055, 0.013, factor_ajuste)
	var nudo_puntos: Array[Vector3] = []
	nudo_puntos.append(_calcular_ancla_ovillo())
	nudo_puntos.append(centro - eje_x * (radio_actual + 0.03))

	for i in range(17):
		var ang: float = float(i) / 16.0 * TAU
		nudo_puntos.append(centro + (eje_x * cos(ang) + eje_z * sin(ang)) * radio_actual)

	var largo_cola: float = lerpf(0.11, 0.055, factor_ajuste)
	nudo_puntos.append(centro + eje_x * (radio_actual + 0.025) - eje_y * 0.02)
	nudo_puntos.append(centro + eje_x * (radio_actual + largo_cola) - eje_y * 0.05)
	puntos = nudo_puntos


func iniciar_modo_cadeneta(nodo_ganchillo: Node3D) -> void:
	estado_hilo = EstadoHilo.CADENETA
	ganchillo_objetivo = nodo_ganchillo
	arrastrando = false
	cantidad_cadenetas = 0
	lazada_en_ganchillo = false
	usando_tension_manual = false
	tramos_extra.clear()
	if punta_visual:
		punta_visual.visible = true
	if ganchillo_objetivo:
		ultima_tf_ganchillo = ganchillo_objetivo.global_transform
	_reconstruir_cadeneta()
	_actualizar_malla()


func activar_lazada_cadeneta() -> void:
	if estado_hilo != EstadoHilo.CADENETA:
		return
	lazada_en_ganchillo = true
	progreso_jalon_cadeneta = 0.0
	_reconstruir_cadeneta()
	_actualizar_malla()


func actualizar_jalon_cadeneta(progreso: float) -> void:
	if estado_hilo != EstadoHilo.CADENETA or not lazada_en_ganchillo:
		return
	progreso_jalon_cadeneta = clampf(progreso, 0.0, 1.0)
	_reconstruir_cadeneta()
	_actualizar_malla()


func completar_eslabon_cadeneta() -> void:
	if estado_hilo != EstadoHilo.CADENETA:
		return
	lazada_en_ganchillo = false
	progreso_jalon_cadeneta = 0.0
	cantidad_cadenetas += 1
	_reconstruir_cadeneta()
	_actualizar_malla()


func tension_cadeneta_activa() -> bool:
	if not (estado_hilo in [EstadoHilo.CADENETA, EstadoHilo.PUNTO_BAJO]) or ganchillo_objetivo == null:
		return false
	var centro: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, 0.145, 0.0)))
	if tiene_dedos_izq and pos_indice_izq_local.y >= 0.84 and pos_indice_izq_local.distance_to(centro) >= 0.085:
		return true
	if not usando_tension_manual:
		return false
	return punto_tension_local.y >= 0.82 and punto_tension_local.distance_to(centro) >= 0.085


func obtener_segmento_hebra_cadeneta_global() -> Array[Vector3]:
	var p_hebra: Vector3 = to_global(_obtener_punto_hebra_cadeneta_local())
	var p_gancho: Vector3 = ganchillo_objetivo.to_global(Vector3(0.0, 0.14, 0.0)) if ganchillo_objetivo else p_hebra
	return [p_hebra, p_gancho]


func mostrar_demo_postura(fase: float, nodo_ganchillo: Node3D) -> void:
	if nodo_ganchillo == null:
		return

	ganchillo_objetivo = nodo_ganchillo
	tramos_extra.clear()
	var ancla: Vector3 = _calcular_ancla_ovillo()
	var elevacion: float = 0.84 + smoothstep(0.0, 1.0, minf(fase * 1.5, 1.0)) * 0.14
	var pos_punta := Vector3(-0.08, elevacion, -1.52)
	var medio: Vector3 = ancla.lerp(pos_punta, 0.5) - Vector3(0.0, 0.02, 0.0)
	puntos = [ancla, medio, pos_punta]

	var pos_gancho := Vector3(0.14, 0.85 + sin(minf(fase, 0.5) * PI) * 0.11, -1.52)
	nodo_ganchillo.global_transform = Transform3D(
		Basis.from_euler(Vector3(-0.85, 0.45, -0.15)),
		get_parent().to_global(pos_gancho)
	)
	if punta_visual:
		punta_visual.visible = true
	_actualizar_malla()


func mostrar_demo_nudo(fase: float, nodo_ganchillo: Node3D) -> void:
	if nodo_ganchillo == null:
		return

	ganchillo_objetivo = nodo_ganchillo
	tramos_extra.clear()
	if punta_visual:
		punta_visual.visible = false

	var ancla: Vector3 = _calcular_ancla_ovillo()
	var centro_lazo := Vector3(-0.06, 0.96, -1.56)
	var pos_reposo_gancho := Vector3(0.16, 0.96, -1.52)
	var radio_lazo := 0.048

	if fase < 0.30:
		# Fase 1: la lana se enrolla formando un círculo vertical (como alrededor del índice izquierdo).
		var t: float = clampf(fase / 0.30, 0.0, 1.0)
		var curva: Array[Vector3] = [ancla, centro_lazo + Vector3(-radio_lazo - 0.04, -0.02, 0.0)]
		var pasos: int = maxi(2, int(round(t * 20.0)))
		for i in range(pasos + 1):
			var ang: float = float(i) / 20.0 * TAU
			curva.append(centro_lazo + Vector3(-cos(ang) * radio_lazo, sin(ang) * radio_lazo, sin(ang) * 0.012))
		puntos = curva
		nodo_ganchillo.global_transform = Transform3D(
			Basis.from_euler(Vector3(-0.85, 0.45, -0.15)),
			get_parent().to_global(pos_reposo_gancho)
		)
	elif fase < 0.65:
		# Fase 2: el ganchillo entra de frente al círculo, engancha la hebra y saca la lazada.
		var t2: float = clampf((fase - 0.30) / 0.35, 0.0, 1.0)
		var entrada: Vector3 = centro_lazo + Vector3(0.08, 0.02, 0.09)
		var dentro: Vector3 = centro_lazo + Vector3(0.0, 0.0, -0.07)
		var salida: Vector3 = centro_lazo + Vector3(0.04, 0.06, 0.06)
		var pos_cabeza: Vector3 = entrada.lerp(dentro, clampf(t2 * 2.0, 0.0, 1.0))
		if t2 > 0.5:
			pos_cabeza = dentro.lerp(salida, (t2 - 0.5) * 2.0)

		var orient := Basis.from_euler(Vector3(-0.95, 0.40, -0.15))
		var origen_gancho: Vector3 = pos_cabeza - orient.y * 0.19
		nodo_ganchillo.global_transform = Transform3D(orient, get_parent().to_global(origen_gancho))

		var lazo_demo: Array[Vector3] = [ancla, centro_lazo + Vector3(-radio_lazo - 0.04, -0.02, 0.0)]
		for i in range(21):
			var ang2: float = float(i) / 20.0 * TAU
			lazo_demo.append(centro_lazo + Vector3(-cos(ang2) * radio_lazo, sin(ang2) * radio_lazo, sin(ang2) * 0.012))
		if t2 > 0.45:
			lazo_demo.append(centro_lazo)
			lazo_demo.append(pos_cabeza)
			lazo_demo.append(centro_lazo + Vector3(0.04, -0.02, 0.04))
		puntos = lazo_demo
	else:
		# Fase 3: el nudo se ajusta alrededor del cuello del ganchillo.
		var t3: float = clampf((fase - 0.65) / 0.25, 0.0, 1.0)
		var orient3 := Basis.from_euler(Vector3(-0.90, 0.42, -0.15))
		var pos_cuello := Vector3(0.02, 0.98, -1.56)
		nodo_ganchillo.global_transform = Transform3D(orient3, get_parent().to_global(pos_cuello - orient3.y * 0.14))
		factor_ajuste = t3
		estado_hilo = EstadoHilo.AJUSTANDO
		_reconstruir_segunda_mitad_ganchillo()
		estado_hilo = EstadoHilo.LIBRE

	_actualizar_malla()


func mostrar_demo_cadeneta(fase: float, nodo_ganchillo: Node3D) -> void:
	if nodo_ganchillo == null:
		return

	ganchillo_objetivo = nodo_ganchillo
	estado_hilo = EstadoHilo.CADENETA
	usando_tension_manual = true
	punto_tension_local = Vector3(-0.14, 1.02, -1.62)
	cantidad_cadenetas = 2 if fase >= 0.72 else 1
	lazada_en_ganchillo = (fase >= 0.35 and fase < 0.72)

	var base_gancho := Vector3(0.06, 0.96, -1.58)
	var offset_gancho := Vector3.ZERO
	var rot_gancho := Vector3(-1.15, 0.35, 0.0)

	if fase < 0.40:
		# Rodea la hebra tensada (lazada / yarn over).
		var t: float = fase / 0.40
		var ang: float = t * TAU * 0.75
		offset_gancho = Vector3(-0.04 + cos(ang) * 0.045, -0.02 + sin(ang) * 0.045, 0.02)
		rot_gancho.z = sin(ang) * 0.35
	elif fase < 0.75:
		# Gira el gancho y jala la lazada hacia atrás atravesando el lazo anterior.
		var t2: float = (fase - 0.40) / 0.35
		offset_gancho = Vector3(0.0, -0.02 * t2, 0.09 * t2)
		rot_gancho.x = -1.15 - 0.35 * t2
	else:
		# Vuelve suavemente a la posición inicial con el nuevo eslabón tejido.
		var t3: float = (fase - 0.75) / 0.25
		offset_gancho = Vector3(0.0, -0.02 * (1.0 - t3), 0.09 * (1.0 - t3))

	var orient := Basis.from_euler(rot_gancho)
	nodo_ganchillo.global_transform = Transform3D(orient, get_parent().to_global(base_gancho + offset_gancho))
	if punta_visual:
		punta_visual.visible = true

	_reconstruir_cadeneta()
	_actualizar_malla()


func _obtener_punto_hebra_cadeneta_local() -> Vector3:
	if tiene_dedos_izq:
		return pos_indice_izq_local
	if usando_tension_manual:
		return punto_tension_local
	var ancla: Vector3 = _calcular_ancla_ovillo()
	if ganchillo_objetivo == null:
		return ancla + Vector3(0.15, 0.04, 0.10)
	var centro: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, 0.14, 0.0)))
	return _limitar_sobre_mesa(ancla.lerp(centro, 0.55) + Vector3(0.0, 0.06, 0.05))


func _construir_hebra_trabajo(destino_trabajo: Vector3) -> Array[Vector3]:
	if tiene_dedos_izq:
		# Trayecto natural por la cara palmar: ovillo -> meñique -> palma -> índice extendido -> ganchillo.
		return [
			_calcular_ancla_ovillo(),
			pos_menique_izq_local,
			pos_palma_izq_local,
			pos_indice_izq_local,
			destino_trabajo,
		]
	return [
		_calcular_ancla_ovillo(),
		_obtener_punto_hebra_cadeneta_local(),
		destino_trabajo,
	]


func _reconstruir_cadeneta() -> void:
	if ganchillo_objetivo == null:
		return

	tramos_extra.clear()
	var centro: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, 0.14, 0.0)))
	var punta_gancho: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, 0.185, 0.0)))
	var basis_local: Basis = global_transform.basis.inverse() * ganchillo_objetivo.global_transform.basis
	var eje_x: Vector3 = basis_local.x.normalized()
	var eje_y: Vector3 = basis_local.y.normalized()
	var eje_z: Vector3 = basis_local.z.normalized()

	var destino_trabajo: Vector3 = punta_gancho if lazada_en_ganchillo else centro
	var principal: Array[Vector3] = _construir_hebra_trabajo(destino_trabajo)
	if lazada_en_ganchillo:
		for i in range(13):
			var ang_laz: float = float(i) / 12.0 * TAU
			principal.append(punta_gancho + (eje_x * cos(ang_laz) + eje_z * sin(ang_laz)) * 0.013)
	puntos = principal

	# Lazo activo que se desliza hacia la punta del gancho al pasar la lazada.
	var offset_desliz: float = lerpf(0.14, 0.192, progreso_jalon_cadeneta) if lazada_en_ganchillo else 0.14
	var radio_desliz: float = lerpf(0.020, 0.015, progreso_jalon_cadeneta) if lazada_en_ganchillo else 0.019
	var centro_desliz: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, offset_desliz, 0.0)))
	var lazo_activo: Array[Vector3] = []
	for i in range(17):
		var ang: float = float(i) / 16.0 * TAU
		lazo_activo.append(centro_desliz + (eje_x * cos(ang) + eje_z * sin(ang)) * radio_desliz)
	tramos_extra.append(lazo_activo)

	# Eslabones de cadeneta ya tejidos colgando naturalmente hacia abajo / hacia el pulgar izquierdo.
	var dir_cadena: Vector3 = Vector3.DOWN
	if tiene_dedos_izq and pos_pulgar_izq_local.distance_to(centro) > 0.025:
		dir_cadena = (pos_pulgar_izq_local - centro).normalized().lerp(Vector3.DOWN, 0.45).normalized()
	var ancho_cad: Vector3 = dir_cadena.cross(Vector3.FORWARD)
	if ancho_cad.length_squared() < 0.001:
		ancho_cad = eje_x
	else:
		ancho_cad = ancho_cad.normalized()
	var prof_cad: Vector3 = ancho_cad.cross(dir_cadena).normalized()

	for k in range(cantidad_cadenetas):
		var centro_eslabon: Vector3 = centro + dir_cadena * (0.028 + float(k) * 0.032)
		var eslabon: Array[Vector3] = []
		for j in range(13):
			var ang_e: float = float(j) / 12.0 * TAU
			var desplazamiento: Vector3 = (
				ancho_cad * (cos(ang_e) * 0.015)
				+ dir_cadena * (sin(ang_e) * 0.021)
				+ prof_cad * (cos(ang_e * 2.0) * 0.004)
			)
			eslabon.append(centro_eslabon + desplazamiento)
		tramos_extra.append(eslabon)

	# Colita corta al final de la cadeneta (donde queda el nudo inicial).
	var base_cola: Vector3 = centro + dir_cadena * (0.020 + float(cantidad_cadenetas) * 0.032)
	var cola: Array[Vector3] = [
		base_cola,
		base_cola + dir_cadena * 0.042 + ancho_cad * 0.012,
	]
	tramos_extra.append(cola)


func iniciar_modo_punto_bajo(nodo_ganchillo: Node3D) -> void:
	estado_hilo = EstadoHilo.PUNTO_BAJO
	ganchillo_objetivo = nodo_ganchillo
	arrastrando = false
	cantidad_puntos_bajos = 0
	ultimo_pb_base_renderizado = -1
	lazos_en_ganchillo = 1
	lazada_en_ganchillo = false
	gancho_en_eslabon_pb = false
	progreso_jalon_pb = 0.0
	usando_tension_manual = false
	if punta_visual:
		punta_visual.visible = true
	if ganchillo_objetivo:
		ultima_tf_ganchillo = ganchillo_objetivo.global_transform
	_reconstruir_punto_bajo()
	_actualizar_malla()


func _obtener_centros_eslabones_pb() -> Array[Vector3]:
	if tiene_dedos_izq:
		var base_pulgar: Vector3 = pos_pulgar_izq_local + Vector3(0.018, -0.014, -0.008)
		return [
			base_pulgar + Vector3(-0.052, 0.0, 0.0),
			base_pulgar,
			base_pulgar + Vector3(0.052, 0.0, 0.0),
		]
	return [
		Vector3(-0.072, 0.94, -1.50),
		Vector3(-0.012, 0.94, -1.50),
		Vector3(0.048, 0.94, -1.50),
	]


func _crear_ovalo_eslabon(centro_esl: Vector3, radio_x: float, radio_y: float) -> Array[Vector3]:
	var eslabon: Array[Vector3] = []
	for j in range(15):
		var ang_e: float = float(j) / 14.0 * TAU
		eslabon.append(centro_esl + Vector3(cos(ang_e) * radio_x, sin(ang_e) * radio_y, sin(ang_e) * 0.005))
	return eslabon


func obtener_posicion_eslabon_pb_global() -> Vector3:
	var eslabones: Array[Vector3] = _obtener_centros_eslabones_pb()
	var idx: int = 1 if cantidad_puntos_bajos == 0 else 0
	return to_global(eslabones[idx])


func entrar_eslabon_pb() -> void:
	if estado_hilo != EstadoHilo.PUNTO_BAJO:
		return
	gancho_en_eslabon_pb = true
	_reconstruir_punto_bajo()
	_actualizar_malla()


func activar_lazada_pb() -> void:
	if estado_hilo != EstadoHilo.PUNTO_BAJO:
		return
	lazada_en_ganchillo = true
	progreso_jalon_pb = 0.0
	_reconstruir_punto_bajo()
	_actualizar_malla()


func actualizar_jalon_pb(progreso: float) -> void:
	if estado_hilo != EstadoHilo.PUNTO_BAJO or not lazada_en_ganchillo:
		return
	progreso_jalon_pb = clampf(progreso, 0.0, 1.0)
	_reconstruir_punto_bajo()
	_actualizar_malla()


func completar_primer_lazo_pb() -> void:
	if estado_hilo != EstadoHilo.PUNTO_BAJO:
		return
	lazos_en_ganchillo = 2
	lazada_en_ganchillo = false
	gancho_en_eslabon_pb = false
	progreso_jalon_pb = 0.0
	_reconstruir_punto_bajo()
	_actualizar_malla()


func completar_punto_bajo() -> void:
	if estado_hilo != EstadoHilo.PUNTO_BAJO:
		return
	lazos_en_ganchillo = 1
	lazada_en_ganchillo = false
	gancho_en_eslabon_pb = false
	progreso_jalon_pb = 0.0
	cantidad_puntos_bajos += 1
	_reconstruir_punto_bajo()
	_actualizar_malla()


func mostrar_demo_punto_bajo(fase: float, nodo_ganchillo: Node3D) -> void:
	if nodo_ganchillo == null:
		return

	ganchillo_objetivo = nodo_ganchillo
	estado_hilo = EstadoHilo.PUNTO_BAJO
	usando_tension_manual = true
	punto_tension_local = Vector3(-0.12, 1.01, -1.58)
	cantidad_puntos_bajos = 1 if fase >= 0.92 else 0

	var eslabon_demo: Vector3 = _obtener_centros_eslabones_pb()[1]
	var pos_reposo := eslabon_demo + Vector3(0.055, 0.035, 0.075)
	var pos_dentro := eslabon_demo + Vector3(0.0, 0.004, -0.035)
	var pos_cabeza: Vector3 = pos_reposo

	if fase < 0.20:
		# Paso 1/5: Se mete por la cadena.
		var t1: float = smoothstep(0.0, 1.0, fase / 0.20)
		pos_cabeza = pos_reposo.lerp(pos_dentro, t1)
		lazos_en_ganchillo = 1
		lazada_en_ganchillo = false
		gancho_en_eslabon_pb = (t1 > 0.60)
		progreso_jalon_pb = 0.0
	elif fase < 0.40:
		# Paso 2/5: Se toma lazada detrás de la cadena.
		var t2: float = (fase - 0.20) / 0.20
		var ang_p: float = t2 * TAU * 0.75
		pos_cabeza = pos_dentro + Vector3(cos(ang_p) * 0.018, sin(ang_p) * 0.018, 0.0)
		lazos_en_ganchillo = 1
		lazada_en_ganchillo = (t2 > 0.35)
		gancho_en_eslabon_pb = true
		progreso_jalon_pb = 0.0
	elif fase < 0.60:
		# Paso 3/5: Se jala por la cadena -> quedan 2 orificios en el gancho.
		var t3: float = (fase - 0.40) / 0.20
		if t3 < 0.70:
			var t_sal: float = smoothstep(0.0, 1.0, t3 / 0.70)
			pos_cabeza = pos_dentro.lerp(pos_reposo, t_sal)
			lazos_en_ganchillo = 1
			lazada_en_ganchillo = true
			gancho_en_eslabon_pb = true
			progreso_jalon_pb = t_sal
		else:
			pos_cabeza = pos_reposo
			lazos_en_ganchillo = 2
			lazada_en_ganchillo = false
			gancho_en_eslabon_pb = false
			progreso_jalon_pb = 0.0
	elif fase < 0.80:
		# Paso 4/5: Con los 2 orificios en el gancho, se toma lazada de nuevo.
		var t4: float = (fase - 0.60) / 0.20
		var ang: float = t4 * TAU * 0.85
		pos_cabeza = pos_reposo + Vector3(-0.025 + cos(ang) * 0.030, sin(ang) * 0.030, 0.0)
		lazos_en_ganchillo = 2
		lazada_en_ganchillo = (t4 > 0.40)
		gancho_en_eslabon_pb = false
		progreso_jalon_pb = 0.0
	else:
		# Paso 5/5: Se pasa la lazada por los 2 orificios que quedan -> nace el Punto Bajo.
		var t5: float = (fase - 0.80) / 0.20
		var t_cierre: float = smoothstep(0.0, 1.0, minf(t5 / 0.65, 1.0))
		pos_cabeza = pos_reposo + Vector3(0.025 * t_cierre, -0.008 * t_cierre, 0.085 * t_cierre)
		lazos_en_ganchillo = 1 if fase >= 0.92 else 2
		lazada_en_ganchillo = (fase < 0.92)
		gancho_en_eslabon_pb = false
		progreso_jalon_pb = t_cierre

	# Inclinación lateral para ver de perfil el ganchillo y distinguir claramente 1 o 2 orificios.
	var orient := Basis.from_euler(Vector3(-0.72, 0.68, -0.12))
	nodo_ganchillo.global_transform = Transform3D(orient, get_parent().to_global(pos_cabeza - orient.y * 0.205))
	if punta_visual:
		punta_visual.visible = true

	_reconstruir_punto_bajo()
	_actualizar_malla()


func _reconstruir_punto_bajo() -> void:
	if ganchillo_objetivo == null:
		return

	tramos_extra.clear()
	tramos_resaltado_pb.clear()

	var centro: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, 0.145, 0.0)))
	var punta_gancho: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, 0.205, 0.0)))
	var basis_local: Basis = global_transform.basis.inverse() * ganchillo_objetivo.global_transform.basis
	var eje_x: Vector3 = basis_local.x.normalized()
	var eje_y: Vector3 = basis_local.y.normalized()
	var eje_z: Vector3 = basis_local.z.normalized()

	var ancho_lazo: Vector3 = eje_y.cross(Vector3.DOWN)
	if ancho_lazo.length_squared() < 0.001:
		ancho_lazo = eje_x
	else:
		ancho_lazo = ancho_lazo.normalized()

	var destino_trabajo: Vector3 = punta_gancho if lazada_en_ganchillo else centro
	var principal: Array[Vector3] = _construir_hebra_trabajo(destino_trabajo)
	if lazada_en_ganchillo:
		var envuelta: Array[Vector3] = []
		for i in range(13):
			var ang_laz: float = float(i) / 12.0 * TAU
			var pt_env: Vector3 = punta_gancho + (eje_x * cos(ang_laz) + eje_z * sin(ang_laz)) * 0.015
			principal.append(pt_env)
			envuelta.append(pt_env)
		tramos_resaltado_pb.append(envuelta)
	puntos = principal

	# Base estática de cadenetas y postes completados (solo se reconstruye cuando cambia el conteo).
	var eslabones: Array[Vector3] = _obtener_centros_eslabones_pb()
	var idx_objetivo: int = 1 if cantidad_puntos_bajos == 0 else 0
	var indices_hechos: Array[int] = [1, 0]
	if ultimo_pb_base_renderizado != cantidad_puntos_bajos:
		tramos_base_pb.clear()
		for k in range(eslabones.size()):
			tramos_base_pb.append(_crear_ovalo_eslabon(eslabones[k], 0.028, 0.019))
			if k < eslabones.size() - 1:
				tramos_base_pb.append([
					eslabones[k] + Vector3(0.026, 0.0, 0.0),
					eslabones[k + 1] - Vector3(0.026, 0.0, 0.0),
				])
		# Colita inicial en el extremo izquierdo de la cadeneta.
		tramos_base_pb.append([
			eslabones[0] - Vector3(0.028, 0.0, 0.0),
			eslabones[0] - Vector3(0.055, 0.035, -0.015),
		])
		# Postes en "V" de Punto Bajo ya completados encima de cada eslabón.
		for p_idx in range(mini(cantidad_puntos_bajos, indices_hechos.size())):
			var base_pb: Vector3 = eslabones[indices_hechos[p_idx]]
			var tope_pb: Vector3 = base_pb + Vector3(0.0, 0.048, 0.0)
			tramos_base_pb.append([base_pb + Vector3(-0.014, 0.008, 0.0), tope_pb + Vector3(-0.009, 0.0, 0.004)])
			tramos_base_pb.append([base_pb + Vector3(0.014, 0.008, 0.0), tope_pb + Vector3(0.009, 0.0, -0.004)])
			tramos_base_pb.append(_crear_ovalo_eslabon(tope_pb + Vector3(0.0, 0.010, 0.0), 0.022, 0.011))

	if cantidad_puntos_bajos < 2:
		if lazada_en_ganchillo:
			if material_resaltado_pb:
				material_resaltado_pb.albedo_color = Color(1.0, 0.72, 0.08, 1.0)
		elif gancho_en_eslabon_pb:
			if material_resaltado_pb:
				material_resaltado_pb.albedo_color = Color(0.10, 0.86, 0.44, 1.0)
			tramos_resaltado_pb.append(_crear_ovalo_eslabon(eslabones[idx_objetivo], 0.031, 0.022))
		else:
			if material_resaltado_pb:
				material_resaltado_pb.albedo_color = Color(0.02, 0.58, 1.0, 1.0)
			tramos_resaltado_pb.append(_crear_ovalo_eslabon(eslabones[idx_objetivo], 0.031, 0.022))

	# Orificios/lazos colgando claramente debajo del vástago metálico (1 o 2 orificios).
	var pos_fondo_lazo0: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, 0.125, 0.0))) + Vector3(0.0, -0.032, 0.0)
	var centros_orificios: Array[Vector3] = []
	for l_idx in range(lazos_en_ganchillo):
		var base_y: float = 0.125 + float(l_idx) * 0.040
		var y_lazo: float = lerpf(base_y, 0.208, progreso_jalon_pb) if (lazada_en_ganchillo and lazos_en_ganchillo == 2) else base_y
		var alto_o: float = lerpf(0.021, 0.011, progreso_jalon_pb) if (lazada_en_ganchillo and lazos_en_ganchillo == 2) else 0.021
		var ancho_o: float = lerpf(0.015, 0.009, progreso_jalon_pb) if (lazada_en_ganchillo and lazos_en_ganchillo == 2) else 0.015
		var tope_gancho: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, y_lazo, 0.0)))
		var centro_o: Vector3 = tope_gancho + Vector3(0.0, -(alto_o - 0.008), 0.0)
		centros_orificios.append(centro_o)
		if l_idx == 0:
			pos_fondo_lazo0 = centro_o + Vector3(0.0, -alto_o, 0.0)

		var aro_lazo: Array[Vector3] = []
		for i in range(15):
			var ang_l: float = float(i) / 14.0 * TAU
			aro_lazo.append(centro_o + ancho_lazo * (cos(ang_l) * ancho_o) + Vector3(0.0, sin(ang_l) * alto_o, 0.0))
		tramos_extra.append(aro_lazo)

	# Conexión dinámica de la cadena hacia el fondo del primer orificio en el gancho.
	var ancla_tejido: Vector3 = eslabones[2] + Vector3(0.026, 0.008, 0.0)
	if cantidad_puntos_bajos > 0:
		ancla_tejido = eslabones[indices_hechos[cantidad_puntos_bajos - 1]] + Vector3(0.0, 0.056, 0.0)
	tramos_extra.append([ancla_tejido, ancla_tejido.lerp(pos_fondo_lazo0, 0.5), pos_fondo_lazo0])

	if gancho_en_eslabon_pb and lazada_en_ganchillo and lazos_en_ganchillo == 1:
		var esl_actual: Vector3 = eslabones[idx_objetivo]
		tramos_resaltado_pb.append([
			esl_actual + Vector3(0.0, 0.0, -0.028),
			esl_actual + Vector3(0.0, 0.006, 0.012),
			esl_actual.lerp(punta_gancho, 0.45 + progreso_jalon_pb * 0.45),
			punta_gancho,
		])
	elif lazada_en_ganchillo and lazos_en_ganchillo == 2 and centros_orificios.size() == 2:
		# Muestra visualmente cómo la lazada dorada atraviesa ambos orificios al jalar.
		var origen_pasada: Vector3 = centros_orificios[0] - eje_y * 0.025
		tramos_resaltado_pb.append([
			origen_pasada.lerp(centros_orificios[1], 1.0 - progreso_jalon_pb),
			centros_orificios[0],
			centros_orificios[1],
			punta_gancho,
		])

	if etiqueta_pb:
		etiqueta_pb.visible = false
		etiqueta_pb.text = ""


func cambiar_color_lana(nuevo_color: Color) -> void:
	color_hilo = nuevo_color
	color_punta_normal = nuevo_color.lightened(0.14)
	color_punta_cerca = nuevo_color.lightened(0.32)
	if material_hilo:
		material_hilo.albedo_color = color_hilo
	if material_base_pb:
		material_base_pb.albedo_color = nuevo_color.darkened(0.22)
	if material_punta:
		material_punta.albedo_color = color_punta_normal


func aplicar_estado_visual(modo: String) -> void:
	if material_punta == null:
		return

	match modo:
		"agarrado":
			material_punta.albedo_color = color_punta_agarrada
			material_punta.emission_enabled = true
			material_punta.emission = Color(0.15, 0.35, 0.20, 1.0)
		"cerca":
			material_punta.albedo_color = color_punta_cerca
			material_punta.emission_enabled = true
			material_punta.emission = Color(0.24, 0.18, 0.35, 1.0)
		_:
			material_punta.albedo_color = color_punta_normal
			material_punta.emission_enabled = false


func _relajar_cadena(delta: float) -> void:
	if puntos.size() < 2:
		return

	var cantidad: int = puntos.size()
	var distancia_extremos: float = puntos[0].distance_to(puntos[cantidad - 1])
	var seg_necesario: float = distancia_extremos / float(cantidad - 1)
	longitud_segmento = clampf(
		maxf(LONGITUD_SEGMENTO_MIN, seg_necesario),
		LONGITUD_SEGMENTO_MIN,
		LONGITUD_SEGMENTO_MAX
	)

	var caida: float = 0.12 * minf(delta, 0.033)
	for i in range(1, cantidad - 1):
		puntos[i].y -= caida

	for _iter in range(ITERACIONES_RELAJACION):
		puntos[0] = _calcular_ancla_ovillo()
		for i in range(cantidad - 1):
			var p1: Vector3 = puntos[i]
			var p2: Vector3 = puntos[i + 1]
			var diff: Vector3 = p2 - p1
			var dist: float = diff.length()
			if dist < 0.0001:
				continue

			var error: float = (dist - longitud_segmento) / dist
			var correccion: Vector3 = diff * error

			if i == 0:
				puntos[i + 1] = p2 - correccion
			elif i + 1 == cantidad - 1 and arrastrando:
				puntos[i] = p1 + correccion
			else:
				puntos[i] = p1 + correccion * 0.5
				puntos[i + 1] = p2 - correccion * 0.5

		for i in range(1, cantidad):
			if i == cantidad - 1 and arrastrando:
				continue
			puntos[i] = _limitar_sobre_mesa(puntos[i])


func _sanitizar_punto_trabajo(punto: Vector3) -> Vector3:
	var p: Vector3 = _limitar_sobre_mesa(punto)
	p.x = clampf(p.x, -0.78, 0.78)
	p.y = clampf(p.y, ALTURA_SUPERFICIE_MESA, 1.48)
	p.z = clampf(p.z, -2.15, -1.05)
	return p


func _limitar_sobre_mesa(punto: Vector3) -> Vector3:
	if absf(punto.x) <= 0.80 and punto.z >= -2.25 and punto.z <= -1.35:
		if punto.y < ALTURA_SUPERFICIE_MESA:
			punto.y = ALTURA_SUPERFICIE_MESA
	return punto


func _construir_malla_desde_tramos(tramos: Array, radio: float) -> Mesh:
	if tramos.is_empty():
		return null

	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiene_geometria: bool = false
	for tramo in tramos:
		if _agregar_tramo_a_superficie(superficie, tramo, radio):
			tiene_geometria = true
	return superficie.commit() if tiene_geometria else null


func _actualizar_malla() -> void:
	if puntos.size() < 2 or malla_hilo == null:
		return

	var tramos_hilo: Array = [puntos]
	tramos_hilo.append_array(tramos_extra)
	var nueva_malla: Mesh = _construir_malla_desde_tramos(tramos_hilo, grosor)
	if nueva_malla:
		malla_hilo.mesh = nueva_malla

	var en_punto_bajo: bool = (estado_hilo == EstadoHilo.PUNTO_BAJO)
	if malla_base_pb:
		malla_base_pb.visible = en_punto_bajo
		if en_punto_bajo:
			if ultimo_pb_base_renderizado != cantidad_puntos_bajos:
				malla_base_pb.mesh = _construir_malla_desde_tramos(tramos_base_pb, grosor * 1.05)
				ultimo_pb_base_renderizado = cantidad_puntos_bajos
		else:
			ultimo_pb_base_renderizado = -1
			malla_base_pb.mesh = null

	if malla_resaltado_pb:
		if not en_punto_bajo:
			malla_resaltado_pb.visible = false
			_ultimo_estado_resaltado_pb = -1
		else:
			var clave_res: int = cantidad_puntos_bajos * 2 + (1 if gancho_en_eslabon_pb else 0)
			if clave_res != _ultimo_estado_resaltado_pb:
				_ultimo_estado_resaltado_pb = clave_res
				var malla_res: Mesh = _construir_malla_desde_tramos(tramos_resaltado_pb, grosor * 1.18)
				malla_resaltado_pb.visible = malla_res != null
				malla_resaltado_pb.mesh = malla_res

	if etiqueta_pb and not en_punto_bajo:
		etiqueta_pb.visible = false

	if punta_visual:
		if estado_hilo in [EstadoHilo.CADENETA, EstadoHilo.PUNTO_BAJO]:
			punta_visual.position = _obtener_punto_hebra_cadeneta_local()
		else:
			punta_visual.position = puntos[puntos.size() - 1]


func _emitir_vertice_tubo(superficie: SurfaceTool, pos: Vector3, norm: Vector3) -> void:
	superficie.set_normal(norm)
	superficie.add_vertex(pos)


func _agregar_tramo_a_superficie(superficie: SurfaceTool, tramo: Array, radio: float = grosor) -> bool:
	var puntos_suaves: Array = _suavizar_tramo(tramo)
	var limpios: Array[Vector3] = []
	for pt in puntos_suaves:
		var v: Vector3 = pt
		if limpios.is_empty() or limpios[limpios.size() - 1].distance_squared_to(v) >= 0.000001:
			limpios.append(v)

	if limpios.size() < 2:
		return false

	const SEGMENTOS: int = 6
	var anillos: Array = []
	var anterior_normal := Vector3.RIGHT

	for i in range(limpios.size()):
		var pos: Vector3 = limpios[i]
		var tangente: Vector3
		if i == 0:
			tangente = limpios[1] - pos
		elif i == limpios.size() - 1:
			tangente = pos - limpios[i - 1]
		else:
			tangente = limpios[i + 1] - limpios[i - 1]

		if tangente.length_squared() < 0.000001:
			tangente = Vector3.UP
		else:
			tangente = tangente.normalized()

		var normal: Vector3 = anterior_normal - tangente * anterior_normal.dot(tangente)
		if normal.length_squared() < 0.0001:
			var ref: Vector3 = Vector3.RIGHT if absf(tangente.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
			normal = ref.cross(tangente)
		normal = normal.normalized()
		anterior_normal = normal

		var binormal: Vector3 = tangente.cross(normal).normalized()
		var anillo: Array = []
		for j in range(SEGMENTOS + 1):
			var ang: float = float(j) / float(SEGMENTOS) * TAU
			var dir: Vector3 = normal * cos(ang) + binormal * sin(ang)
			anillo.append([pos + dir * radio, dir])
		anillos.append(anillo)

	for i in range(anillos.size() - 1):
		var r0: Array = anillos[i]
		var r1: Array = anillos[i + 1]
		for j in range(SEGMENTOS):
			var a: Array = r0[j]
			var b: Array = r0[j + 1]
			var c: Array = r1[j + 1]
			var d: Array = r1[j]

			_emitir_vertice_tubo(superficie, a[0], a[1])
			_emitir_vertice_tubo(superficie, d[0], d[1])
			_emitir_vertice_tubo(superficie, c[0], c[1])

			_emitir_vertice_tubo(superficie, a[0], a[1])
			_emitir_vertice_tubo(superficie, c[0], c[1])
			_emitir_vertice_tubo(superficie, b[0], b[1])
	return true


func _suavizar_tramo(tramo: Array) -> Array:
	if tramo.size() < 4 or tramo.size() >= 11:
		return tramo

	var resultado: Array = []
	var n: int = tramo.size()
	for i in range(n - 1):
		var p0: Vector3 = tramo[maxi(0, i - 1)]
		var p1: Vector3 = tramo[i]
		var p2: Vector3 = tramo[i + 1]
		var p3: Vector3 = tramo[mini(n - 1, i + 2)]
		resultado.append(p1)
		resultado.append(p1.cubic_interpolate(p2, p0, p3, 0.5))
	resultado.append(tramo[n - 1])
	return resultado

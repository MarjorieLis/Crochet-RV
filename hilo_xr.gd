extends Node3D

const MaterialesVisualesXR = preload("res://materiales_visuales_xr.gd")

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
@export var grosor: float = 0.0026

const Y_CUELLO_GANCHO: float = 0.042
const Y_PUNTA_GANCHO: float = 0.064
const CANTIDAD_PUNTOS: int = 12
const LONGITUD_SEGMENTO_MIN: float = 0.032
const LONGITUD_SEGMENTO_MAX: float = 0.11
const ALTURA_SUPERFICIE_MESA: float = 0.815
const ITERACIONES_RELAJACION: int = 6

# Nudo deslizado: medidas parecidas a las reales.
const ANGULO_VUELTA_NUDO: float = 5.4      # unos 310 grados: la lana llega a cruzarse
const RADIO_VUELTA_DEDO: float = 0.0115    # lana pegada a la yema del índice
const RADIO_LAZO_NUDO: float = 0.019
const DIST_HEBRA_TRAS_LAZO: float = 0.020  # la hebra del ovillo pasa justo detrás del lazo
const PUNTOS_LAZO: int = 24
const SEPARACION_PELLIZCO_PB: float = 0.030
const CAIDA_HEBRAS := Vector3(-0.015, -0.095, 0.0)

var estado_hilo: EstadoHilo = EstadoHilo.LIBRE
var puntos: Array[Vector3] = []
var tramos_extra: Array = []
var tramos_hebra_activa: Array = []
var tramos_base_pb: Array = []
var tramos_resaltado_pb: Array = []
var lazo_puntos: Array[Vector3] = []

var malla_hilo: MeshInstance3D
var material_hilo: StandardMaterial3D
var malla_hebra_activa: MeshInstance3D
var material_hebra_activa: StandardMaterial3D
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
var cruce_nudo_local: Vector3 = Vector3.ZERO
var normal_lazo_local: Vector3 = Vector3(0.7, 0.0, 0.7)
var mezcla_colgar: float = 1.0
var abrazo_hebra: float = 0.0           # 0: la hebra cuelga suelta; 1: está dentro de la boca del ganchillo
var garganta_local: Vector3 = Vector3.ZERO
var hebras_sueltas: bool = false        # las dos hebras cuelgan del nudo, nadie las sujeta
var lazo_inicial: Array[Vector3] = []
var centro_dedo_local: Vector3 = Vector3.ZERO
var eje_dedo_local: Vector3 = Vector3.FORWARD
var angulo_dedo_acumulado: float = 0.0
var vec_dedo_anterior: Vector3 = Vector3.ZERO
var progreso_trazo_lazo: float = 0.0
var progreso_salida_nudo: float = 0.0
var factor_ajuste: float = 0.0
var cantidad_cadenetas: int = 0
var cantidad_puntos_bajos: int = 0
var total_puntos_bajos_objetivo: int = 2
var ultimo_pb_base_renderizado: int = -1
var lazos_en_ganchillo: int = 1
var lazada_en_ganchillo: bool = false
var gancho_en_eslabon_pb: bool = false
var progreso_lazada_cadeneta: float = 0.0
var progreso_jalon_cadeneta: float = 0.0
var progreso_lazada_pb: float = 0.0
var progreso_jalon_pb: float = 0.0
var punto_tension_local: Vector3 = Vector3.ZERO
var usando_tension_manual: bool = false
var tiene_dedos_izq: bool = false
# Agarre para tejer: 0 nada, 1 hebra dentro del puño, 2 también sobre el índice, 3 el tejido pellizcado con pulgar y medio.
var fase_agarre_tejer: int = 0
var puno_izq_local: Vector3 = Vector3.ZERO
var pellizco_izq_local: Vector3 = Vector3.ZERO
var eslabon_visible_pb: float = 0.0
var enhebrado_menique_fijo: bool = false
var enhebrado_anular_fijo: bool = false
var enhebrado_indice_fijo: bool = false
var pos_indice_izq_local: Vector3 = Vector3.ZERO
var pos_anular_izq_local: Vector3 = Vector3.ZERO
var pos_menique_izq_local: Vector3 = Vector3.ZERO
var pos_palma_izq_local: Vector3 = Vector3.ZERO
var pos_pulgar_izq_local: Vector3 = Vector3.ZERO
var pos_medio_izq_local: Vector3 = Vector3.ZERO
var pos_medio_punta_izq_local: Vector3 = Vector3.ZERO
var longitud_segmento: float = LONGITUD_SEGMENTO_MIN
var arrastrando: bool = false
var _malla_sucia: bool = false
var _tiempo_malla: float = 0.0
var _ultimo_estado_resaltado_pb: int = -1


func _ready() -> void:
	ovillo = get_parent().get_node_or_null("OvilloLila")

	var tex_hebra: Dictionary = MaterialesVisualesXR.crear_textura_hebra()

	material_hilo = StandardMaterial3D.new()
	material_hilo.albedo_color = color_hilo
	material_hilo.albedo_texture = tex_hebra["albedo"]
	material_hilo.normal_enabled = true
	material_hilo.normal_texture = tex_hebra["normal"]
	material_hilo.normal_scale = 0.9
	material_hilo.roughness = 0.92

	malla_hilo = MeshInstance3D.new()
	malla_hilo.material_override = material_hilo
	add_child(malla_hilo)

	material_hebra_activa = StandardMaterial3D.new()
	material_hebra_activa.albedo_color = color_hilo.lightened(0.62)
	material_hebra_activa.albedo_texture = tex_hebra["albedo"]
	material_hebra_activa.normal_enabled = true
	material_hebra_activa.normal_texture = tex_hebra["normal"]
	material_hebra_activa.normal_scale = 0.9
	material_hebra_activa.emission_enabled = true
	material_hebra_activa.emission = color_hilo.lightened(0.50) * 0.30
	material_hebra_activa.roughness = 0.85

	malla_hebra_activa = MeshInstance3D.new()
	malla_hebra_activa.material_override = material_hebra_activa
	malla_hebra_activa.visible = false
	add_child(malla_hebra_activa)

	material_base_pb = StandardMaterial3D.new()
	material_base_pb.albedo_color = Color(0.54, 0.44, 0.72, 1.0)
	material_base_pb.albedo_texture = tex_hebra["albedo"]
	material_base_pb.normal_enabled = true
	material_base_pb.normal_texture = tex_hebra["normal"]
	material_base_pb.normal_scale = 0.9
	material_base_pb.roughness = 0.90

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
	esfera_punta.radius = 0.011
	esfera_punta.height = 0.022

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
	tramos_hebra_activa.clear()
	lazo_puntos.clear()
	lazo_inicial.clear()
	mezcla_colgar = 1.0
	abrazo_hebra = 0.0
	hebras_sueltas = false
	progreso_trazo_lazo = 0.0
	progreso_salida_nudo = 0.0
	factor_ajuste = 0.0
	cantidad_cadenetas = 0
	cantidad_puntos_bajos = 0
	ultimo_pb_base_renderizado = -1
	lazos_en_ganchillo = 1
	lazada_en_ganchillo = false
	gancho_en_eslabon_pb = false
	progreso_lazada_cadeneta = 0.0
	progreso_jalon_cadeneta = 0.0
	progreso_lazada_pb = 0.0
	progreso_jalon_pb = 0.0
	usando_tension_manual = false
	angulo_dedo_acumulado = 0.0
	vec_dedo_anterior = Vector3.ZERO
	tiene_dedos_izq = false
	fase_agarre_tejer = 0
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


func obtener_punto_hebra_trabajo_global() -> Vector3:
	if estado_hilo in [EstadoHilo.CADENETA, EstadoHilo.PUNTO_BAJO]:
		return to_global(_obtener_punto_hebra_cadeneta_local())
	if estado_hilo == EstadoHilo.LAZO_FORMADO:
		return to_global(_centro_hebra_tras_lazo())
	if puntos.size() >= 2:
		return to_global(puntos[0].lerp(puntos[1], 0.5))
	return to_global(_calcular_ancla_ovillo())


func puede_agarrar_punta() -> bool:
	if estado_hilo in [EstadoHilo.CADENETA, EstadoHilo.PUNTO_BAJO] and tiene_dedos_izq:
		return false
	return estado_hilo in [
		EstadoHilo.LIBRE,
		EstadoHilo.TRAZANDO_LAZO,
		EstadoHilo.CADENETA,
		EstadoHilo.PUNTO_BAJO,
	]


func iniciar_trazo_lazo() -> void:
	if estado_hilo != EstadoHilo.LIBRE:
		return
	estado_hilo = EstadoHilo.TRAZANDO_LAZO
	progreso_trazo_lazo = 0.0
	angulo_dedo_acumulado = 0.0
	vec_dedo_anterior = Vector3.ZERO


func actualizar_vuelta_dedo(inter_mundo: Vector3, yema_mundo: Vector3, sosteniendo: bool) -> void:
	# Cuenta cuánto ha girado la punta de la lana alrededor de la yema. Desenrollar resta; soltarla no borra nada.
	if estado_hilo != EstadoHilo.TRAZANDO_LAZO or puntos.is_empty():
		return
	var a: Vector3 = to_local(inter_mundo)
	var b: Vector3 = to_local(yema_mundo)
	if a.distance_to(b) > 0.005:
		eje_dedo_local = (b - a).normalized()
	centro_dedo_local = a.lerp(b, 0.72)

	var punta: Vector3 = puntos[puntos.size() - 1]
	var rel: Vector3 = punta - centro_dedo_local
	var lado: Vector3 = rel - eje_dedo_local * rel.dot(eje_dedo_local)
	var cerca: bool = lado.length() >= 0.012 and lado.length() <= 0.16 and absf(rel.dot(eje_dedo_local)) <= 0.075
	if sosteniendo and cerca:
		if vec_dedo_anterior != Vector3.ZERO:
			var giro: float = vec_dedo_anterior.signed_angle_to(lado, eje_dedo_local)
			# Un salto casi opuesto es un fallo del seguimiento de manos, no una vuelta.
			if absf(giro) <= 2.0:
				angulo_dedo_acumulado = clampf(angulo_dedo_acumulado + giro, -TAU * 1.15, TAU * 1.15)
		vec_dedo_anterior = lado
	elif not sosteniendo:
		vec_dedo_anterior = Vector3.ZERO
	progreso_trazo_lazo = clampf(absf(angulo_dedo_acumulado) / ANGULO_VUELTA_NUDO, 0.0, 1.0)
	_reconstruir_vuelta_dedo(punta)
	_actualizar_malla()


func _vuelta_en_dedo(hacia: Vector3) -> Array[Vector3]:
	# Hélice pegada a la yema. Termina del lado donde está la mano derecha, así la lana sale directa hacia ella.
	var rel: Vector3 = hacia - centro_dedo_local
	var lado: Vector3 = rel - eje_dedo_local * rel.dot(eje_dedo_local)
	if lado.length() < 0.002:
		lado = eje_dedo_local.cross(Vector3.UP if absf(eje_dedo_local.y) < 0.9 else Vector3.RIGHT)
	lado = lado.normalized() * RADIO_VUELTA_DEDO
	# Al menos un cuarto de vuelta: la lana ya está apoyada sobre el dedo.
	var signo: float = 1.0 if angulo_dedo_acumulado >= 0.0 else -1.0
	var total: float = signo * maxf(absf(angulo_dedo_acumulado), 0.9)
	var vuelta: Array[Vector3] = []
	for i in range(PUNTOS_LAZO + 1):
		var t: float = float(i) / float(PUNTOS_LAZO)
		vuelta.append(
			centro_dedo_local
			+ lado.rotated(eje_dedo_local, -total * (1.0 - t))
			+ eje_dedo_local * lerpf(-0.0035, 0.0035, t)
		)
	return vuelta


func _camino_al_ovillo(desde: Vector3) -> Array[Vector3]:
	var ancla: Vector3 = _calcular_ancla_ovillo()
	var medio: Vector3 = ancla.lerp(desde, 0.5)
	medio.y = maxf(ALTURA_SUPERFICIE_MESA, medio.y - 0.045)
	return [ancla, medio, desde]


func _reconstruir_vuelta_dedo(punta: Vector3) -> void:
	tramos_extra.clear()
	tramos_hebra_activa.clear()
	var vuelta: Array[Vector3] = _vuelta_en_dedo(punta)
	var camino: Array[Vector3] = _camino_al_ovillo(vuelta[0])
	camino.append_array(vuelta)
	camino.append(punta)
	puntos = camino


func formar_lazo_en_cruce(cruce_mundo: Vector3, normal_mundo: Vector3) -> void:
	# El pulgar ya sujeta el cruce: la vuelta sale de la yema y queda colgando como un lazo abierto.
	if estado_hilo != EstadoHilo.TRAZANDO_LAZO:
		return
	lazo_inicial = _vuelta_en_dedo(puntos[puntos.size() - 1])
	estado_hilo = EstadoHilo.LAZO_FORMADO
	arrastrando = false
	mezcla_colgar = 0.0
	normal_lazo_local = (global_transform.basis.inverse() * normal_mundo).normalized()
	if punta_visual:
		punta_visual.visible = false
	actualizar_cruce_nudo(cruce_mundo, 0.0)


func actualizar_cruce_nudo(cruce_mundo: Vector3, delta: float) -> void:
	cruce_nudo_local = to_local(cruce_mundo)
	mezcla_colgar = minf(1.0, mezcla_colgar + delta / 0.7)
	centro_lazo_local = cruce_nudo_local + _direccion_lazo() * RADIO_LAZO_NUDO
	if estado_hilo == EstadoHilo.LAZO_FORMADO:
		_reconstruir_lazo_colgante()
		_actualizar_malla()
	elif estado_hilo in [EstadoHilo.ENGANCHADO, EstadoHilo.AJUSTANDO]:
		_malla_sucia = true


func _direccion_lazo() -> Vector3:
	# Cuelga del pellizco hacia abajo y un poco hacia la mano derecha.
	var costado: Vector3 = Vector3.UP.cross(normal_lazo_local).normalized()
	return (Vector3.DOWN * 0.80 + costado * 0.60).normalized()


func _centro_hebra_tras_lazo() -> Vector3:
	# Un poco hacia la derecha para que el pulgar no la tape.
	return centro_lazo_local - normal_lazo_local * DIST_HEBRA_TRAS_LAZO + Vector3.UP.cross(normal_lazo_local).normalized() * 0.008


func _puntos_lazo_colgante(encogido: float = 0.0) -> Array[Vector3]:
	var dir: Vector3 = _direccion_lazo()
	var costado: Vector3 = normal_lazo_local.cross(dir).normalized()
	var r: float = RADIO_LAZO_NUDO * (1.0 - encogido)
	var lazo: Array[Vector3] = []
	for i in range(PUNTOS_LAZO + 1):
		var t: float = float(i) / float(PUNTOS_LAZO)
		var ang: float = t * TAU
		var p: Vector3 = cruce_nudo_local + dir * r * (1.0 - cos(ang)) + costado * r * sin(ang)
		# Los dos extremos se cruzan bajo el pulgar: uno por delante y otro por detrás.
		p += normal_lazo_local * lerpf(-0.0022, 0.0022, t)
		lazo.append(p)
	return lazo


func _reconstruir_lazo_colgante() -> void:
	lazo_puntos = _puntos_lazo_colgante()
	if mezcla_colgar < 1.0 and lazo_inicial.size() == lazo_puntos.size():
		var m: float = smoothstep(0.0, 1.0, mezcla_colgar)
		for i in range(lazo_puntos.size()):
			lazo_puntos[i] = lazo_inicial[i].lerp(lazo_puntos[i], m)

	# Cola corta: cae por detrás de los dedos.
	var costado: Vector3 = Vector3.UP.cross(normal_lazo_local).normalized()
	var cola: Array[Vector3] = [
		lazo_puntos[lazo_puntos.size() - 1],
		cruce_nudo_local - costado * 0.012 + Vector3(0.0, -0.020, 0.0),
		cruce_nudo_local - costado * 0.018 + Vector3(0.0, -0.075, 0.0),
	]
	tramos_extra = [lazo_puntos, cola]

	# Hebra del ovillo: baja por detrás del hueco del lazo. Es la que hay que atrapar.
	var detras: Vector3 = -normal_lazo_local * DIST_HEBRA_TRAS_LAZO
	var bajo: Vector3 = _centro_hebra_tras_lazo() + Vector3(0.0, -0.040, 0.0)
	# Al girar el ganchillo, la hebra se dobla y se mete en su boca.
	var medio: Vector3 = _centro_hebra_tras_lazo().lerp(garganta_local, abrazo_hebra)
	tramos_hebra_activa = [[
		lazo_puntos[0],
		cruce_nudo_local + detras * 0.7 + Vector3(0.0, 0.002, 0.0),
		medio + Vector3(0.0, 0.004, 0.0),
		medio - Vector3(0.0, 0.004, 0.0),
		bajo,
	]]
	puntos = _camino_al_ovillo(bajo)


func poner_abrazo_hebra(cantidad: float, garganta_mundo: Vector3, delta: float) -> void:
	garganta_local = to_local(garganta_mundo)
	abrazo_hebra = move_toward(abrazo_hebra, clampf(cantidad, 0.0, 1.0), delta * 6.0)


func distancia_a_las_dos_hebras(pos_mundo: Vector3) -> float:
	# Qué tan cerca está un pellizco de las dos hebras que cuelgan debajo del nudo.
	if ganchillo_objetivo == null:
		return 999.0
	var cuello: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, Y_CUELLO_GANCHO, 0.0)))
	var pos: Vector3 = to_local(pos_mundo)
	return pos.distance_to(Geometry3D.get_closest_point_to_segment(pos, cuello + CAIDA_HEBRAS * 0.35, cuello + CAIDA_HEBRAS * 1.35))


func profundidad_en_lazo(pos_mundo: Vector3) -> float:
	# Positivo: del lado de la mano derecha. Negativo: ya pasó al otro lado del lazo.
	return (to_local(pos_mundo) - centro_lazo_local).dot(normal_lazo_local)


func distancia_cruce_plano(a_mundo: Vector3, b_mundo: Vector3) -> float:
	# A qué distancia del centro del lazo atraviesa su plano el segmento a-b (999 si no lo atraviesa).
	var da: float = profundidad_en_lazo(a_mundo)
	var db: float = profundidad_en_lazo(b_mundo)
	if da * db > 0.0 or is_equal_approx(da, db):
		return 999.0
	return to_local(a_mundo.lerp(b_mundo, da / (da - db))).distance_to(centro_lazo_local)


func distancia_a_hebra_trabajo(a_mundo: Vector3, b_mundo: Vector3) -> float:
	# Distancia entre la cabeza del ganchillo (segmento a-b) y la hebra clara de detrás del lazo.
	var h: Vector3 = _centro_hebra_tras_lazo()
	var par: PackedVector3Array = Geometry3D.get_closest_points_between_segments(
		to_local(a_mundo), to_local(b_mundo), h + Vector3(0.0, 0.016, 0.0), h + Vector3(0.0, -0.034, 0.0)
	)
	return par[0].distance_to(par[1])


func mover_punta_global(pos_mundo: Vector3) -> void:
	if puntos.is_empty() or estado_hilo in [EstadoHilo.LAZO_FORMADO, EstadoHilo.ENGANCHADO, EstadoHilo.AJUSTANDO, EstadoHilo.AJUSTADO]:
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
			# La vuelta sobre el dedo se dibuja en actualizar_vuelta_dedo().
			puntos[puntos.size() - 1] = destino_local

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
	fase_agarre_tejer = 0
	ganchillo_objetivo = null
	if punta_visual:
		punta_visual.visible = false
	tramos_extra.clear()
	tramos_hebra_activa.clear()
	tramos_resaltado_pb.clear()
	var y_mesa: float = ALTURA_SUPERFICIE_MESA + 0.004
	var ancla: Vector3 = _calcular_ancla_ovillo()
	var inicio_trenza := Vector3(-0.04, y_mesa, -1.56)
	var mid_caida: Vector3 = ancla.lerp(inicio_trenza, 0.5)
	mid_caida.y = minf(mid_caida.y, y_mesa + 0.015)
	puntos = [ancla, mid_caida, inicio_trenza]
	# Pequeña trenza tejida apoyada limpiamente sobre la mesa.
	var dir_mesa := Vector3(1.0, 0.0, 0.08).normalized()
	var ancho_mesa := Vector3(-0.08, 0.0, 1.0).normalized()
	var total_esl: int = maxi(3, cantidad_cadenetas + cantidad_puntos_bajos)
	for k in range(total_esl):
		var c_esl: Vector3 = inicio_trenza + dir_mesa * (float(k) * 0.015)
		tramos_extra.append(_crear_eslabon_v(c_esl, dir_mesa, ancho_mesa, Vector3.UP, 0.0085, 0.0055))
	var fin_trenza: Vector3 = inicio_trenza + dir_mesa * (float(total_esl) * 0.015)
	tramos_extra.append([fin_trenza, fin_trenza + Vector3(0.032, 0.0, 0.018)])
	ultimo_pb_base_renderizado = -1
	if malla_base_pb:
		malla_base_pb.visible = false
		malla_base_pb.mesh = null
	if malla_resaltado_pb:
		malla_resaltado_pb.visible = false
		malla_resaltado_pb.mesh = null
	_actualizar_malla()


func soltar_punta() -> void:
	arrastrando = false
	if estado_hilo == EstadoHilo.LIBRE:
		if not (enhebrado_menique_fijo or enhebrado_anular_fijo or enhebrado_indice_fijo):
			_relajar_cadena(0.016)
		_actualizar_malla()
	elif estado_hilo in [EstadoHilo.CADENETA, EstadoHilo.PUNTO_BAJO]:
		usando_tension_manual = false
		if estado_hilo == EstadoHilo.PUNTO_BAJO:
			_reconstruir_punto_bajo()
		else:
			_reconstruir_cadeneta()
		_actualizar_malla()


func actualizar_guia_enhebrado(
	menique_ok: bool,
	anular_ok: bool,
	indice_ok: bool,
	pos_menique_mundo: Vector3,
	pos_anular_mundo: Vector3,
	pos_indice_mundo: Vector3,
	pos_palma_mundo: Vector3 = Vector3.ZERO,
	pos_medio_mundo: Vector3 = Vector3.ZERO,
	pos_medio_punta_mundo: Vector3 = Vector3.ZERO,
	pos_pulgar_mundo: Vector3 = Vector3.ZERO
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
	if pos_palma_mundo != Vector3.ZERO:
		pos_palma_izq_local = _limitar_sobre_mesa(to_local(pos_palma_mundo))
	if pos_medio_mundo != Vector3.ZERO:
		pos_medio_izq_local = _limitar_sobre_mesa(to_local(pos_medio_mundo))
	else:
		pos_medio_izq_local = pos_anular_izq_local.lerp(pos_indice_izq_local, 0.48)
	if pos_medio_punta_mundo != Vector3.ZERO:
		pos_medio_punta_izq_local = _limitar_sobre_mesa(to_local(pos_medio_punta_mundo))
	else:
		pos_medio_punta_izq_local = pos_medio_izq_local
	if pos_pulgar_mundo != Vector3.ZERO:
		pos_pulgar_izq_local = _limitar_sobre_mesa(to_local(pos_pulgar_mundo))
	else:
		pos_pulgar_izq_local = pos_palma_izq_local + Vector3(0.0, -0.02, 0.02)
	if estado_hilo == EstadoHilo.LIBRE:
		_aplicar_ruta_enhebrado()
		_actualizar_malla()


func _aplicar_ruta_enhebrado() -> void:
	if puntos.size() < CANTIDAD_PUNTOS:
		return
	if not (enhebrado_menique_fijo or enhebrado_anular_fijo or enhebrado_indice_fijo):
		return

	var ancla: Vector3 = _calcular_ancla_ovillo()
	# Normal anatómica de la palma izquierda (apunta hacia la cara interna de la palma).
	var v_men: Vector3 = pos_menique_izq_local - pos_palma_izq_local
	var v_ind: Vector3 = pos_indice_izq_local - pos_palma_izq_local
	var normal_palma: Vector3 = v_men.cross(v_ind)
	if normal_palma.length_squared() < 0.00001:
		normal_palma = Vector3(0.0, 0.0, 1.0)
	else:
		normal_palma = normal_palma.normalized()

	var gap_men_anu: Vector3 = pos_menique_izq_local.lerp(pos_anular_izq_local, 0.50)
	var dorso_entrada: Vector3 = _limitar_sobre_mesa(gap_men_anu - normal_palma * 0.022)
	var frente_anu: Vector3 = _limitar_sobre_mesa(pos_anular_izq_local + normal_palma * 0.015)
	var frente_med: Vector3 = _limitar_sobre_mesa(pos_medio_izq_local + normal_palma * 0.016)
	var gap_med_ind: Vector3 = _limitar_sobre_mesa(pos_medio_izq_local.lerp(pos_indice_izq_local, 0.52))
	var dorso_ind: Vector3 = _limitar_sobre_mesa(pos_indice_izq_local - normal_palma * 0.017)
	var tope_ind: Vector3 = _limitar_sobre_mesa(pos_indice_izq_local + Vector3(0.0, 0.012, 0.0))

	var caida_ovillo: Vector3 = ancla.lerp(dorso_entrada, 0.5)
	caida_ovillo.y = maxf(ALTURA_SUPERFICIE_MESA, caida_ovillo.y - 0.035)

	var ruta: Array[Vector3] = [ancla, caida_ovillo]
	if enhebrado_menique_fijo:
		ruta.append(dorso_entrada)
		ruta.append(gap_men_anu)
	if enhebrado_anular_fijo:
		ruta.append(frente_anu)
		ruta.append(frente_med)
	if enhebrado_indice_fijo:
		ruta.append(gap_med_ind)
		ruta.append(dorso_ind)
		ruta.append(tope_ind)

	var punta_actual: Vector3 = puntos[puntos.size() - 1]
	if enhebrado_indice_fijo and not arrastrando:
		# Pasa por encima del índice y cae por delante de la palma, por el lado del pulgar.
		var frente_ind: Vector3 = _limitar_sobre_mesa(tope_ind + normal_palma * 0.022)
		var cola_frente: Vector3 = _limitar_sobre_mesa(frente_ind + normal_palma * 0.010 + Vector3(0.0, -0.075, 0.0))
		ruta.append(frente_ind)
		ruta.append(cola_frente)
		if punta_visual:
			punta_visual.visible = false
	else:
		ruta.append(punta_actual)

	var total_seg: int = ruta.size() - 1
	for i in range(CANTIDAD_PUNTOS):
		var u: float = float(i) / float(CANTIDAD_PUNTOS - 1)
		var pos_f: float = u * float(total_seg)
		var idx: int = mini(int(pos_f), total_seg - 1)
		var frac: float = pos_f - float(idx)
		puntos[i] = ruta[idx].lerp(ruta[idx + 1], frac)


func actualizar_agarre_tejer(fase: int, puno_mundo: Vector3, indice_mundo: Vector3, pellizco_mundo: Vector3) -> void:
	fase_agarre_tejer = fase
	tiene_dedos_izq = fase >= 2
	puno_izq_local = _sanitizar_punto_trabajo(to_local(puno_mundo))
	pos_indice_izq_local = _sanitizar_punto_trabajo(to_local(indice_mundo))
	pellizco_izq_local = _sanitizar_punto_trabajo(to_local(pellizco_mundo))
	# Al terminar un punto, la cadena se corre poco a poco para dejar el siguiente junto a los dedos.
	eslabon_visible_pb = lerpf(eslabon_visible_pb, float(_indice_eslabon_objetivo_pb()), 0.12)
	_malla_sucia = true


func soltar_agarre_tejer() -> void:
	fase_agarre_tejer = 0
	tiene_dedos_izq = false


func obtener_hebra_para_agarrar_global() -> Array[Vector3]:
	# Tramo de lana que la mano izquierda puede tomar: del ovillo (o del puño) al ganchillo.
	var fin: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, Y_CUELLO_GANCHO, 0.0))) if ganchillo_objetivo else _calcular_ancla_ovillo()
	if fase_agarre_tejer >= 1:
		return [to_global(puno_izq_local), to_global(fin)]
	var libre: Array[Vector3] = _construir_hebra_trabajo(fin)
	var salida: Array[Vector3] = []
	for p in libre:
		salida.append(to_global(p))
	return salida


func obtener_base_tejido_global() -> Vector3:
	# Dónde se pellizca: el nudo, o la cadena al lado del punto que toca.
	if ganchillo_objetivo == null:
		return global_position
	if estado_hilo == EstadoHilo.PUNTO_BAJO:
		return obtener_posicion_eslabon_pb_global() - global_transform.basis.x * SEPARACION_PELLIZCO_PB
	return ganchillo_objetivo.to_global(Vector3(0.0, Y_CUELLO_GANCHO, 0.0)) + Vector3(-0.004, -0.026, 0.0)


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
	progreso_salida_nudo = clampf(progreso, 0.0, 1.0)
	_reconstruir_segunda_mitad_ganchillo()
	_actualizar_malla()


func iniciar_ajuste_en_ganchillo(nodo_ganchillo: Node3D) -> void:
	estado_hilo = EstadoHilo.AJUSTANDO
	ganchillo_objetivo = nodo_ganchillo
	factor_ajuste = 0.0
	if punta_visual:
		punta_visual.visible = false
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


func _reconstruir_segunda_mitad_ganchillo() -> void:
	if ganchillo_objetivo == null:
		return
	var cuello: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, 0.054 if estado_hilo == EstadoHilo.ENGANCHADO else Y_CUELLO_GANCHO, 0.0)))
	var base_gancho: Basis = global_transform.basis.inverse() * ganchillo_objetivo.global_transform.basis
	var eje_x: Vector3 = base_gancho.x.normalized()
	var eje_z: Vector3 = base_gancho.z.normalized()
	var costado: Vector3 = Vector3.UP.cross(normal_lazo_local).normalized()

	if estado_hilo == EstadoHilo.ENGANCHADO:
		# La hebra atrapada sale doblada en "U" por dentro del lazo, siguiendo al ganchillo.
		lazo_puntos = _puntos_lazo_colgante(progreso_salida_nudo * 0.30)
		var cola: Array[Vector3] = [
			lazo_puntos[lazo_puntos.size() - 1],
			cruce_nudo_local - costado * 0.012 + Vector3(0.0, -0.020, 0.0),
			cruce_nudo_local - costado * 0.018 + Vector3(0.0, -0.075, 0.0),
		]
		tramos_extra = [lazo_puntos, cola]
		var detras: Vector3 = -normal_lazo_local * 0.008
		var bajo: Vector3 = centro_lazo_local + detras * 2.0 + Vector3(0.0, -0.040, 0.0)
		var hebra: Array[Vector3] = [lazo_puntos[0], cruce_nudo_local + detras * 1.8]
		var afuera: bool = (cuello - centro_lazo_local).dot(normal_lazo_local) > 0.0
		if afuera:
			hebra.append(centro_lazo_local + costado * 0.005 + detras * 0.4)
		hebra.append(cuello + eje_x * 0.0055)
		hebra.append(cuello + (cuello - centro_lazo_local).normalized() * 0.0055)
		hebra.append(cuello - eje_x * 0.0055)
		if afuera:
			hebra.append(centro_lazo_local - costado * 0.005 + detras * 0.4)
		hebra.append(bajo)
		tramos_hebra_activa = [hebra]
		puntos = _camino_al_ovillo(bajo)
		return

	# AJUSTANDO / AJUSTADO: lazo en el cuello metálico, nudo justo debajo y las dos hebras bajan juntas.
	tramos_hebra_activa.clear()
	tramos_extra.clear()
	var hacia: Vector3 = cruce_nudo_local - cuello
	if estado_hilo == EstadoHilo.AJUSTADO or hebras_sueltas or hacia.length() < 0.02:
		hacia = CAIDA_HEBRAS
	var abajo: Vector3 = hacia.normalized()
	var radio: float = lerpf(0.017, 0.0075, factor_ajuste)
	var nudo: Vector3 = cuello + abajo * lerpf(0.034, 0.012, factor_ajuste)
	var fin: Vector3 = cuello + hacia

	var lazo: Array[Vector3] = [nudo]
	for i in range(13):
		var ang: float = lerpf(-0.35, 1.35, float(i) / 12.0) * PI
		# Arco que abraza el ganchillo por arriba; sus dos lados bajan hasta el nudo.
		lazo.append(cuello + (eje_x * cos(ang) + eje_z * sin(ang)) * radio)
	lazo.append(nudo)
	tramos_extra.append(lazo)

	# El nudito: dos vueltas cortas alrededor de las hebras.
	var u: Vector3 = abajo.cross(eje_z)
	u = u.normalized() if u.length() > 0.01 else eje_x
	var v: Vector3 = abajo.cross(u).normalized()
	var bolita: Array[Vector3] = []
	for i in range(21):
		var t: float = float(i) / 20.0
		bolita.append(nudo + (u * cos(t * TAU * 2.0) + v * sin(t * TAU * 2.0)) * lerpf(0.0060, 0.0036, factor_ajuste) + abajo * (t - 0.5) * 0.008)
	tramos_extra.append(bolita)
	var par: Array = [
		[nudo + v * 0.003, fin + v * 0.003, fin + v * 0.006 + Vector3(0.010, -0.050, 0.0)],
		[nudo - v * 0.003, fin - v * 0.003],
	]
	puntos = _camino_al_ovillo(fin - v * 0.003)
	# Mientras se ajusta, las dos hebras se ven claras: son las que hay que tomar y jalar.
	if estado_hilo == EstadoHilo.AJUSTANDO:
		tramos_hebra_activa = par
	else:
		tramos_extra.append_array(par)


func iniciar_modo_cadeneta(nodo_ganchillo: Node3D) -> void:
	estado_hilo = EstadoHilo.CADENETA
	ganchillo_objetivo = nodo_ganchillo
	arrastrando = false
	cantidad_cadenetas = 0
	lazada_en_ganchillo = false
	progreso_lazada_cadeneta = 0.0
	progreso_jalon_cadeneta = 0.0
	usando_tension_manual = false
	tramos_extra.clear()
	tramos_hebra_activa.clear()
	if punta_visual:
		punta_visual.visible = true
	if ganchillo_objetivo:
		ultima_tf_ganchillo = ganchillo_objetivo.global_transform
	_reconstruir_cadeneta()
	_actualizar_malla()


func actualizar_progreso_lazada_cadeneta(progreso: float) -> void:
	if estado_hilo != EstadoHilo.CADENETA:
		return
	progreso_lazada_cadeneta = clampf(progreso, 0.0, 1.0)
	_reconstruir_cadeneta()
	_actualizar_malla()


func activar_lazada_cadeneta() -> void:
	if estado_hilo != EstadoHilo.CADENETA:
		return
	lazada_en_ganchillo = true
	progreso_lazada_cadeneta = 1.0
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
	progreso_lazada_cadeneta = 0.0
	progreso_jalon_cadeneta = 0.0
	cantidad_cadenetas += 1
	_reconstruir_cadeneta()
	_actualizar_malla()


func tension_cadeneta_activa() -> bool:
	if not (estado_hilo in [EstadoHilo.CADENETA, EstadoHilo.PUNTO_BAJO]) or ganchillo_objetivo == null:
		return false
	var centro: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, Y_CUELLO_GANCHO, 0.0)))
	if tiene_dedos_izq and pos_indice_izq_local.y >= 0.78 and pos_indice_izq_local.distance_to(centro) >= 0.045:
		return true
	if not usando_tension_manual:
		return false
	return punto_tension_local.y >= 0.78 and punto_tension_local.distance_to(centro) >= 0.045


func obtener_segmento_hebra_cadeneta_global() -> Array[Vector3]:
	var p_hebra: Vector3 = to_global(_obtener_punto_hebra_cadeneta_local())
	var p_gancho: Vector3 = ganchillo_objetivo.to_global(Vector3(0.0, Y_CUELLO_GANCHO, 0.0)) if ganchillo_objetivo else p_hebra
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
	# Usa los mismos dibujos que la práctica: vuelta en la yema, lazo colgando, hebra que sale y nudo que se ajusta.
	if nodo_ganchillo == null:
		return
	ganchillo_objetivo = nodo_ganchillo
	tramos_extra.clear()
	tramos_hebra_activa.clear()
	if punta_visual:
		punta_visual.visible = false

	normal_lazo_local = Vector3(0.7071, 0.0, 0.7071)
	eje_dedo_local = Vector3(0.80, -0.10, -0.55).normalized()
	centro_dedo_local = Vector3(-0.05, 1.02, -1.50)
	cruce_nudo_local = centro_dedo_local
	centro_lazo_local = cruce_nudo_local + _direccion_lazo() * RADIO_LAZO_NUDO
	mezcla_colgar = 1.0
	abrazo_hebra = 0.0
	hebras_sueltas = false
	var gancho := Basis.looking_at(Vector3(-0.80, 0.0, -0.60), Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5)
	# El ganchillo gira para atrapar la hebra antes de salir.
	var giro_demo: float = smoothstep(0.52, 0.60, fase)
	gancho = gancho * Basis(Vector3.UP, giro_demo * 1.3)
	hebras_sueltas = false
	var espera: Vector3 = centro_lazo_local + normal_lazo_local * 0.11 + Vector3(0.0, 0.01, 0.0)
	var dentro: Vector3 = centro_lazo_local - normal_lazo_local * 0.034
	var afuera: Vector3 = centro_lazo_local + normal_lazo_local * 0.060
	var arriba: Vector3 = cruce_nudo_local + Vector3(0.05, 0.10, 0.02)
	var punta: Vector3 = espera

	if fase < 0.30:
		var giro: float = clampf(fase / 0.26, 0.0, 1.0) * ANGULO_VUELTA_NUDO
		angulo_dedo_acumulado = giro
		var u: Vector3 = eje_dedo_local.cross(Vector3.UP).normalized()
		_reconstruir_vuelta_dedo(centro_dedo_local + u.rotated(eje_dedo_local, giro) * 0.055)
	elif fase < 0.60:
		if fase < 0.38:
			angulo_dedo_acumulado = ANGULO_VUELTA_NUDO
			lazo_inicial = _vuelta_en_dedo(centro_dedo_local + Vector3(0.05, 0.0, 0.0))
			mezcla_colgar = clampf((fase - 0.30) / 0.08, 0.0, 1.0)
		punta = espera.lerp(dentro, smoothstep(0.40, 0.51, fase))
		abrazo_hebra = giro_demo
		garganta_local = punta - gancho.y * 0.010
		_reconstruir_lazo_colgante()
	elif fase < 0.75:
		var t: float = smoothstep(0.60, 0.73, fase)
		punta = dentro.lerp(afuera, t)
		progreso_salida_nudo = t
	else:
		punta = afuera.lerp(arriba, smoothstep(0.75, 0.92, fase))
	nodo_ganchillo.global_transform = Transform3D(gancho, to_global(punta - gancho.y * Y_PUNTA_GANCHO))

	if fase >= 0.60:
		estado_hilo = EstadoHilo.ENGANCHADO if fase < 0.75 else EstadoHilo.AJUSTANDO
		factor_ajuste = smoothstep(0.78, 0.94, fase)
		_reconstruir_segunda_mitad_ganchillo()
		estado_hilo = EstadoHilo.LIBRE
	_actualizar_malla()


func mostrar_demo_cadeneta(fase: float, nodo_ganchillo: Node3D) -> void:
	if nodo_ganchillo == null:
		return

	ganchillo_objetivo = nodo_ganchillo
	estado_hilo = EstadoHilo.CADENETA
	soltar_agarre_tejer()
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
	var centro: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, Y_CUELLO_GANCHO, 0.0)))
	return _limitar_sobre_mesa(ancla.lerp(centro, 0.55) + Vector3(0.0, 0.05, 0.04))


func _construir_hebra_trabajo(destino_trabajo: Vector3) -> Array[Vector3]:
	var ancla: Vector3 = _calcular_ancla_ovillo()
	if fase_agarre_tejer >= 1:
		# Como en la vida real: ovillo, puño (meñique y anular), por encima del índice y al ganchillo.
		var baja: Vector3 = ancla.lerp(puno_izq_local, 0.5)
		baja.y = maxf(ALTURA_SUPERFICIE_MESA, baja.y - 0.045)
		var camino: Array[Vector3] = [ancla, baja, puno_izq_local]
		if fase_agarre_tejer >= 2:
			camino.append(pos_indice_izq_local)
		camino.append(destino_trabajo)
		return camino
	var p_hebra: Vector3 = _obtener_punto_hebra_cadeneta_local()
	var caida_libre: Vector3 = ancla.lerp(p_hebra, 0.5)
	caida_libre.y = maxf(ALTURA_SUPERFICIE_MESA, caida_libre.y - 0.045)
	return [
		ancla,
		caida_libre,
		p_hebra,
		destino_trabajo,
	]


func _crear_eslabon_v(
	centro_esl: Vector3,
	dir_cadena: Vector3,
	ancho_cad: Vector3,
	prof_cad: Vector3,
	largo: float = 0.0095,
	ancho: float = 0.0052
) -> Array[Vector3]:
	# Eslabón en "V" / espiga compacto como una cadeneta real de crochet.
	return [
		centro_esl - dir_cadena * largo,
		centro_esl - dir_cadena * (largo * 0.35) + ancho_cad * (ancho * 0.92) + prof_cad * 0.0018,
		centro_esl + dir_cadena * (largo * 0.55) + ancho_cad * (ancho * 0.65) + prof_cad * 0.0012,
		centro_esl + dir_cadena * largo,
		centro_esl + dir_cadena * (largo * 0.55) - ancho_cad * (ancho * 0.65) - prof_cad * 0.0012,
		centro_esl - dir_cadena * (largo * 0.35) - ancho_cad * (ancho * 0.92) - prof_cad * 0.0018,
		centro_esl - dir_cadena * largo,
	]


func _reconstruir_cadeneta() -> void:
	if ganchillo_objetivo == null:
		return

	tramos_extra.clear()
	tramos_hebra_activa.clear()
	var centro: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, Y_CUELLO_GANCHO, 0.0)))
	var punta_gancho: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, Y_PUNTA_GANCHO, 0.0)))
	var basis_local: Basis = global_transform.basis.inverse() * ganchillo_objetivo.global_transform.basis
	var eje_x: Vector3 = basis_local.x.normalized()
	var eje_y: Vector3 = basis_local.y.normalized()
	var eje_z: Vector3 = basis_local.z.normalized()

	var t_lazada: float = 1.0 if lazada_en_ganchillo else progreso_lazada_cadeneta
	var destino_trabajo: Vector3 = centro.lerp(punta_gancho, t_lazada)

	# 1. Hebra de trabajo en tono más claro: se envuelve progresivamente (0% -> 100%) alrededor del gancho.
	var hebra_activa: Array[Vector3] = _construir_hebra_trabajo(destino_trabajo)
	if t_lazada > 0.05:
		var pasos_env: int = maxi(2, int(round(t_lazada * 12.0)))
		var ang_max: float = t_lazada * TAU * 0.85
		var radio_env: float = 0.0072
		for i in range(pasos_env + 1):
			var ang_laz: float = float(i) / float(pasos_env) * ang_max
			hebra_activa.append(punta_gancho + (eje_x * cos(ang_laz) + eje_z * sin(ang_laz)) * radio_env)
	if lazada_en_ganchillo and progreso_jalon_cadeneta > 0.02:
		# Al jalar hacia atrás, se ve la lazada doblada en "U" atravesando el lazo anterior.
		var offset_bucle: float = lerpf(Y_PUNTA_GANCHO, Y_CUELLO_GANCHO - 0.006, progreso_jalon_cadeneta)
		var pos_u: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, offset_bucle, 0.0)))
		hebra_activa.append(pos_u - eje_x * 0.005)
		hebra_activa.append(pos_u)
	tramos_hebra_activa.append(hebra_activa)

	# 2. Lazo activo en el gancho (escala didáctica clara de ~2.2 cm) que se desliza por la punta al pasar la lazada.
	var offset_desliz: float = lerpf(Y_CUELLO_GANCHO, Y_PUNTA_GANCHO + 0.012, progreso_jalon_cadeneta) if lazada_en_ganchillo else Y_CUELLO_GANCHO
	var radio_desliz: float = lerpf(0.0115, 0.0075, progreso_jalon_cadeneta) if lazada_en_ganchillo else 0.0110
	var centro_desliz: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, offset_desliz, 0.0)))
	var lazo_activo: Array[Vector3] = []
	for i in range(17):
		var ang: float = float(i) / 16.0 * TAU
		lazo_activo.append(centro_desliz + (eje_x * cos(ang) + eje_z * sin(ang)) * radio_desliz)
	puntos = lazo_activo

	# 3. Trenza de cadenetas en "V": baja del ganchillo a los dedos que la pellizcan y lo que sobra cuelga debajo.
	var sujeta: Vector3 = pellizco_izq_local if fase_agarre_tejer >= 3 else centro + Vector3(-0.004, -0.026, 0.0)
	var hacia: Vector3 = sujeta - centro
	var largo: float = maxf(hacia.length(), 0.012)
	var dir_cadena: Vector3 = hacia.normalized() if hacia.length() > 0.004 else Vector3.DOWN
	var en_trenza := func(d: float) -> Vector3:
		return centro + dir_cadena * d if d <= largo else centro + dir_cadena * largo + Vector3.DOWN * (d - largo)
	for k in range(cantidad_cadenetas):
		var d_esl: float = 0.016 + float(k) * 0.018
		var dir_esl: Vector3 = dir_cadena if d_esl <= largo else Vector3.DOWN
		var ancho_cad: Vector3 = dir_esl.cross(Vector3.FORWARD)
		ancho_cad = ancho_cad.normalized() if ancho_cad.length() > 0.03 else eje_x
		tramos_extra.append(_crear_eslabon_v(en_trenza.call(d_esl), dir_esl, ancho_cad, ancho_cad.cross(dir_esl).normalized(), 0.0125, 0.0068))

	# Nudo inicial y colita al final de la trenza.
	var d_nudo: float = 0.016 + float(cantidad_cadenetas) * 0.018
	var nudo: Vector3 = en_trenza.call(d_nudo)
	var dir_nudo: Vector3 = dir_cadena if d_nudo <= largo else Vector3.DOWN
	var u: Vector3 = dir_nudo.cross(Vector3.FORWARD)
	u = u.normalized() if u.length() > 0.03 else eje_x
	var v: Vector3 = dir_nudo.cross(u).normalized()
	var bolita: Array[Vector3] = [en_trenza.call(maxf(0.0, d_nudo - 0.012))]
	for i in range(17):
		var t: float = float(i) / 16.0
		bolita.append(nudo + (u * cos(t * TAU * 2.0) + v * sin(t * TAU * 2.0)) * 0.0042 + dir_nudo * (t - 0.5) * 0.007)
	tramos_extra.append(bolita)
	tramos_extra.append([
		nudo,
		en_trenza.call(d_nudo + 0.018) + Vector3(0.0, -0.004, 0.0),
		en_trenza.call(d_nudo + 0.018) + Vector3(0.006, -0.040, 0.006),
	])


func iniciar_modo_punto_bajo(nodo_ganchillo: Node3D, total_pb: int = 2) -> void:
	estado_hilo = EstadoHilo.PUNTO_BAJO
	ganchillo_objetivo = nodo_ganchillo
	arrastrando = false
	tramos_hebra_activa.clear()
	cantidad_puntos_bajos = 0
	total_puntos_bajos_objetivo = maxi(2, total_pb)
	eslabon_visible_pb = float(_indice_eslabon_objetivo_pb())
	ultimo_pb_base_renderizado = -1
	lazos_en_ganchillo = 1
	lazada_en_ganchillo = false
	gancho_en_eslabon_pb = false
	progreso_lazada_pb = 0.0
	progreso_jalon_pb = 0.0
	usando_tension_manual = false
	if punta_visual:
		punta_visual.visible = true
	if ganchillo_objetivo:
		ultima_tf_ganchillo = ganchillo_objetivo.global_transform
	_reconstruir_punto_bajo()
	_actualizar_malla()


func _indice_eslabon_objetivo_pb() -> int:
	var ultimo: int = maxi(3, total_puntos_bajos_objetivo + 1) - 2
	return clampi(ultimo - cantidad_puntos_bajos, 0, ultimo)


func _obtener_centros_eslabones_pb() -> Array[Vector3]:
	var n_esl: int = maxi(3, total_puntos_bajos_objetivo + 1)
	var paso_x: float = 0.028 if n_esl <= 3 else 0.022
	var salida: Array[Vector3] = []
	if usando_tension_manual or ganchillo_objetivo == null:
		# Demostración: la cadena queda quieta en un sitio fijo.
		for k in range(n_esl):
			salida.append(Vector3(-0.018, 0.94, -1.50) + Vector3((float(k) - float(n_esl - 1) * 0.5) * paso_x, 0.0, 0.0))
		return salida
	# El punto que toca queda siempre justo a la derecha de los dedos que pellizcan la cadena.
	var trabajo: Vector3 = pellizco_izq_local + Vector3(SEPARACION_PELLIZCO_PB, 0.0, 0.0)
	if fase_agarre_tejer < 3:
		trabajo = to_local(ganchillo_objetivo.to_global(Vector3(0.0, Y_CUELLO_GANCHO, 0.0))) + Vector3(-0.024, -0.036, 0.0)
	for k in range(n_esl):
		salida.append(trabajo + Vector3((float(k) - eslabon_visible_pb) * paso_x, 0.0, 0.0))
	return salida


func _crear_ovalo_eslabon(centro_esl: Vector3, radio_x: float, radio_y: float) -> Array[Vector3]:
	var eslabon: Array[Vector3] = []
	for j in range(15):
		var ang_e: float = float(j) / 14.0 * TAU
		eslabon.append(centro_esl + Vector3(cos(ang_e) * radio_x, sin(ang_e) * radio_y, sin(ang_e) * 0.005))
	return eslabon


func obtener_posicion_eslabon_pb_global() -> Vector3:
	var eslabones: Array[Vector3] = _obtener_centros_eslabones_pb()
	return to_global(eslabones[_indice_eslabon_objetivo_pb()])


func entrar_eslabon_pb() -> void:
	if estado_hilo != EstadoHilo.PUNTO_BAJO:
		return
	gancho_en_eslabon_pb = true
	_reconstruir_punto_bajo()
	_actualizar_malla()


func actualizar_progreso_lazada_pb(progreso: float) -> void:
	if estado_hilo != EstadoHilo.PUNTO_BAJO:
		return
	progreso_lazada_pb = clampf(progreso, 0.0, 1.0)
	_reconstruir_punto_bajo()
	_actualizar_malla()


func activar_lazada_pb() -> void:
	if estado_hilo != EstadoHilo.PUNTO_BAJO:
		return
	lazada_en_ganchillo = true
	progreso_lazada_pb = 1.0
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
	progreso_lazada_pb = 0.0
	progreso_jalon_pb = 0.0
	_reconstruir_punto_bajo()
	_actualizar_malla()


func completar_punto_bajo() -> void:
	if estado_hilo != EstadoHilo.PUNTO_BAJO:
		return
	lazos_en_ganchillo = 1
	lazada_en_ganchillo = false
	gancho_en_eslabon_pb = false
	progreso_lazada_pb = 0.0
	progreso_jalon_pb = 0.0
	cantidad_puntos_bajos += 1
	_reconstruir_punto_bajo()
	_actualizar_malla()


func mostrar_demo_punto_bajo(fase: float, nodo_ganchillo: Node3D) -> void:
	if nodo_ganchillo == null:
		return

	ganchillo_objetivo = nodo_ganchillo
	estado_hilo = EstadoHilo.PUNTO_BAJO
	soltar_agarre_tejer()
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
	nodo_ganchillo.global_transform = Transform3D(orient, get_parent().to_global(pos_cabeza - orient.y * Y_PUNTA_GANCHO))
	if punta_visual:
		punta_visual.visible = true

	_reconstruir_punto_bajo()
	_actualizar_malla()


func _reconstruir_punto_bajo() -> void:
	if ganchillo_objetivo == null:
		return

	tramos_extra.clear()
	tramos_hebra_activa.clear()
	tramos_resaltado_pb.clear()

	var centro: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, Y_CUELLO_GANCHO, 0.0)))
	var punta_gancho: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, Y_PUNTA_GANCHO, 0.0)))
	var basis_local: Basis = global_transform.basis.inverse() * ganchillo_objetivo.global_transform.basis
	var eje_x: Vector3 = basis_local.x.normalized()
	var eje_y: Vector3 = basis_local.y.normalized()
	var eje_z: Vector3 = basis_local.z.normalized()

	var ancho_lazo: Vector3 = eje_y.cross(Vector3.DOWN)
	if ancho_lazo.length_squared() < 0.001:
		ancho_lazo = eje_x
	else:
		ancho_lazo = ancho_lazo.normalized()

	var t_laz_pb: float = 1.0 if lazada_en_ganchillo else progreso_lazada_pb
	var destino_trabajo: Vector3 = centro.lerp(punta_gancho, t_laz_pb)
	var hebra_act_pb: Array[Vector3] = _construir_hebra_trabajo(destino_trabajo)
	if t_laz_pb > 0.05:
		var pasos_env: int = maxi(2, int(round(t_laz_pb * 12.0)))
		var ang_max: float = t_laz_pb * TAU * 0.85
		var envuelta: Array[Vector3] = []
		for i in range(pasos_env + 1):
			var ang_laz: float = float(i) / float(pasos_env) * ang_max
			var pt_env: Vector3 = punta_gancho + (eje_x * cos(ang_laz) + eje_z * sin(ang_laz)) * 0.0072
			hebra_act_pb.append(pt_env)
			envuelta.append(pt_env)
		if lazada_en_ganchillo:
			tramos_resaltado_pb.append(envuelta)
	tramos_hebra_activa.append(hebra_act_pb)

	# Base dinámica de cadenetas en "V" y puntos bajos compactos (sigue siempre la mano izquierda).
	var eslabones: Array[Vector3] = _obtener_centros_eslabones_pb()
	var max_idx: int = eslabones.size() - 2
	var idx_objetivo: int = clampi(max_idx - cantidad_puntos_bajos, 0, max_idx)
	tramos_base_pb.clear()
	for k in range(eslabones.size()):
		tramos_base_pb.append(_crear_eslabon_v(eslabones[k], Vector3.RIGHT, Vector3.UP, Vector3.FORWARD, 0.0115, 0.0072))
	# Colita inicial en el extremo izquierdo de la cadeneta.
	tramos_base_pb.append([
		eslabones[0] - Vector3(0.013, 0.0, 0.0),
		eslabones[0] - Vector3(0.032, 0.018, -0.006),
	])
	# Puntos bajos compactos en "V" tejida encima de cada eslabón (de derecha a izquierda).
	for p_idx in range(mini(cantidad_puntos_bajos, total_puntos_bajos_objetivo)):
		var idx_esl_hecho: int = clampi(max_idx - p_idx, 0, max_idx)
		var base_pb: Vector3 = eslabones[idx_esl_hecho]
		var tope_pb: Vector3 = base_pb + Vector3(0.0, 0.020, 0.0)
		tramos_base_pb.append([base_pb + Vector3(-0.006, 0.003, 0.0), tope_pb + Vector3(-0.004, 0.0, 0.002)])
		tramos_base_pb.append([base_pb + Vector3(0.006, 0.003, 0.0), tope_pb + Vector3(0.004, 0.0, -0.002)])
		tramos_base_pb.append(_crear_eslabon_v(tope_pb + Vector3(0.0, 0.004, 0.0), Vector3.RIGHT, Vector3.FORWARD, Vector3.UP, 0.010, 0.0052))
	ultimo_pb_base_renderizado = -1
	_ultimo_estado_resaltado_pb = -1

	if cantidad_puntos_bajos < total_puntos_bajos_objetivo:
		if lazada_en_ganchillo:
			if material_resaltado_pb:
				material_resaltado_pb.albedo_color = Color(1.0, 0.72, 0.08, 1.0)
		elif gancho_en_eslabon_pb:
			if material_resaltado_pb:
				material_resaltado_pb.albedo_color = Color(0.10, 0.86, 0.44, 1.0)
			tramos_resaltado_pb.append(_crear_ovalo_eslabon(eslabones[idx_objetivo], 0.015, 0.010))
		else:
			if material_resaltado_pb:
				material_resaltado_pb.albedo_color = Color(0.02, 0.58, 1.0, 1.0)
			tramos_resaltado_pb.append(_crear_ovalo_eslabon(eslabones[idx_objetivo], 0.015, 0.010))

	# Orificios/lazos bien legibles en el cuello metálico del gancho (1 o 2 lazos claros).
	var pos_fondo_lazo0: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, 0.032, 0.0))) + Vector3(0.0, -0.014, 0.0)
	var centros_orificios: Array[Vector3] = []
	for l_idx in range(lazos_en_ganchillo):
		var base_y: float = 0.032 + float(l_idx) * 0.017
		var y_lazo: float = lerpf(base_y, Y_PUNTA_GANCHO + 0.010, progreso_jalon_pb) if (lazada_en_ganchillo and lazos_en_ganchillo == 2) else base_y
		var alto_o: float = lerpf(0.0135, 0.0075, progreso_jalon_pb) if (lazada_en_ganchillo and lazos_en_ganchillo == 2) else 0.0135
		var ancho_o: float = lerpf(0.0095, 0.0055, progreso_jalon_pb) if (lazada_en_ganchillo and lazos_en_ganchillo == 2) else 0.0095
		var tope_gancho: Vector3 = to_local(ganchillo_objetivo.to_global(Vector3(0.0, y_lazo, 0.0)))
		var centro_o: Vector3 = tope_gancho + Vector3(0.0, -(alto_o - 0.003), 0.0)
		centros_orificios.append(centro_o)
		if l_idx == 0:
			pos_fondo_lazo0 = centro_o + Vector3(0.0, -alto_o, 0.0)

		var aro_lazo: Array[Vector3] = []
		for i in range(15):
			var ang_l: float = float(i) / 14.0 * TAU
			aro_lazo.append(centro_o + ancho_lazo * (cos(ang_l) * ancho_o) + Vector3(0.0, sin(ang_l) * alto_o, 0.0))
		if l_idx == 0:
			puntos = aro_lazo
		else:
			tramos_extra.append(aro_lazo)

	# Conexión corta y limpia de la cadena hacia el primer lazo (evita varillas largas cruzando toda la mesa).
	var ancla_tejido: Vector3 = eslabones[eslabones.size() - 1] + Vector3(0.014, 0.004, 0.0)
	if cantidad_puntos_bajos > 0:
		var idx_ultimo: int = clampi(max_idx - (cantidad_puntos_bajos - 1), 0, max_idx)
		ancla_tejido = eslabones[idx_ultimo] + Vector3(0.0, 0.024, 0.0)
	if ancla_tejido.distance_to(pos_fondo_lazo0) <= 0.14:
		var curva_conex: Vector3 = ancla_tejido.lerp(pos_fondo_lazo0, 0.5) + Vector3(0.0, -0.008, 0.0)
		tramos_extra.append([ancla_tejido, curva_conex, pos_fondo_lazo0])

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
	if material_hebra_activa:
		material_hebra_activa.albedo_color = color_hilo.lightened(0.62)
		material_hebra_activa.emission = color_hilo.lightened(0.50) * 0.30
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

	if malla_hebra_activa:
		if tramos_hebra_activa.is_empty():
			malla_hebra_activa.visible = false
			malla_hebra_activa.mesh = null
		else:
			var malla_act: Mesh = _construir_malla_desde_tramos(tramos_hebra_activa, grosor * 1.08)
			malla_hebra_activa.visible = malla_act != null
			malla_hebra_activa.mesh = malla_act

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
			# Aquí la lana no se toma por una punta: se sujeta con los dedos.
			punta_visual.visible = false
		else:
			punta_visual.position = puntos[puntos.size() - 1]


func _emitir_vertice_tubo(superficie: SurfaceTool, pos: Vector3, norm: Vector3, uv: Vector2) -> void:
	superficie.set_normal(norm)
	superficie.set_uv(uv)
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
	var dist_acum: float = 0.0

	for i in range(limpios.size()):
		var pos: Vector3 = limpios[i]
		if i > 0:
			dist_acum += pos.distance_to(limpios[i - 1])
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
		var v_coord: float = dist_acum * 18.0
		var anillo: Array = []
		for j in range(SEGMENTOS + 1):
			var u_coord: float = float(j) / float(SEGMENTOS)
			var ang: float = u_coord * TAU
			var dir: Vector3 = normal * cos(ang) + binormal * sin(ang)
			anillo.append([pos + dir * radio, dir, Vector2(u_coord, v_coord)])
		anillos.append(anillo)

	for i in range(anillos.size() - 1):
		var r0: Array = anillos[i]
		var r1: Array = anillos[i + 1]
		for j in range(SEGMENTOS):
			var a: Array = r0[j]
			var b: Array = r0[j + 1]
			var c: Array = r1[j + 1]
			var d: Array = r1[j]

			_emitir_vertice_tubo(superficie, a[0], a[1], a[2])
			_emitir_vertice_tubo(superficie, d[0], d[1], d[2])
			_emitir_vertice_tubo(superficie, c[0], c[1], c[2])

			_emitir_vertice_tubo(superficie, a[0], a[1], a[2])
			_emitir_vertice_tubo(superficie, c[0], c[1], c[2])
			_emitir_vertice_tubo(superficie, b[0], b[1], b[2])
	return true


func _suavizar_tramo(tramo: Array) -> Array:
	if tramo.size() < 3 or tramo.size() >= 15:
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

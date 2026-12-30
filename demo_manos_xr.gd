extends Node3D
# Manos de la demostración. Solo se ven en "Ver Demo": enseñan dónde va cada dedo mientras la lana se mueve.
# Todas las posiciones están en el espacio local de la estación (el mismo de hilo_xr).

const COLOR_IZQ := Color(0.93, 0.72, 0.60, 1.0)
const COLOR_DER := Color(0.86, 0.64, 0.52, 1.0)
const EJE_GANCHO := Vector3(-0.80, 0.20, -0.50)
const DEDOS: Array[String] = ["indice", "medio", "anular", "menique"]

var huesos: Dictionary = {}
var con_brazos: bool = true


func ocultar() -> void:
	visible = false


# ---------------------------------------------------------------- dibujo

func _hueso(nombre: String, a: Vector3, b: Vector3, radio: float, color: Color) -> void:
	if not huesos.has(nombre):
		var capsula := CapsuleMesh.new()
		capsula.radial_segments = 14
		capsula.rings = 5
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.85
		var nuevo := MeshInstance3D.new()
		nuevo.mesh = capsula
		nuevo.material_override = mat
		add_child(nuevo)
		huesos[nombre] = nuevo
	var hueso: MeshInstance3D = huesos[nombre]
	var malla := hueso.mesh as CapsuleMesh
	var alto: float = a.distance_to(b) + radio * 2.0
	# Cambiar la cápsula la vuelve a generar: solo se hace si de verdad cambió de tamaño.
	if absf(malla.radius - radio) > 0.0001 or absf(malla.height - alto) > 0.0005:
		malla.radius = radio
		malla.height = alto
	var y: Vector3 = (b - a).normalized() if a.distance_to(b) > 0.0005 else Vector3.UP
	var x: Vector3 = y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	hueso.visible = true
	var material := hueso.material_override as StandardMaterial3D
	if material.albedo_color != color:
		material.albedo_color = color
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if color.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	hueso.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)


func _dibujar_mano(lado: String, m: Dictionary, color: Color) -> void:
	for d in DEDOS:
		_hueso(lado + d + "1", m[d + "_prox"], m[d + "_inter"], 0.0085, color)
		_hueso(lado + d + "2", m[d + "_inter"], m[d + "_tip"], 0.0075, color)
		_hueso(lado + d + "0", m["muneca"], m[d + "_prox"], 0.0120, color)
	_hueso(lado + "pulgar1", m["muneca"], m["pulgar_base"], 0.0125, color)
	_hueso(lado + "pulgar2", m["pulgar_base"], m["pulgar_medio"], 0.0100, color)
	_hueso(lado + "pulgar3", m["pulgar_medio"], m["pulgar_tip"], 0.0085, color)
	if con_brazos:
		_hueso(lado + "brazo", m["muneca"], m["antebrazo"], 0.0200, color)


func _quitar_mano(lado: String) -> void:
	for nombre in huesos:
		if (nombre as String).begins_with(lado):
			(huesos[nombre] as MeshInstance3D).visible = false


# ---------------------------------------------------------------- posturas

func _mano_tejer(p: Vector3, puno: float, indice: float, pinza: float) -> Dictionary:
	# Mano izquierda que teje. p: donde se juntan pulgar y medio. puno, indice y pinza van de 0 a 1.
	var m: Dictionary = {}
	m["muneca"] = p + Vector3(-0.085, -0.055, 0.035)
	m["antebrazo"] = p + Vector3(-0.150, -0.135, 0.090)
	m["palma"] = p + Vector3(-0.062, -0.005, 0.015)
	m["indice_prox"] = p + Vector3(-0.042, 0.046, 0.0)
	m["indice_inter"] = m["indice_prox"] + Vector3(0.95, 0.05, -0.10).normalized().slerp(Vector3(0.60, 0.75, -0.10).normalized(), indice) * 0.040
	m["indice_tip"] = m["indice_inter"] + Vector3(0.70, -0.70, -0.10).normalized().slerp(Vector3(0.55, 0.82, -0.10).normalized(), indice) * 0.042
	m["medio_prox"] = p + Vector3(-0.048, 0.030, -0.014)
	m["medio_inter"] = p + Vector3(-0.012, 0.034, -0.026)
	m["medio_tip"] = (p + Vector3(0.022, 0.028, -0.034)).lerp(p + Vector3(0.0, 0.006, -0.008), pinza)
	m["pulgar_base"] = p + Vector3(-0.055, -0.022, 0.032)
	m["pulgar_medio"] = p + Vector3(-0.026, -0.016, 0.026)
	m["pulgar_tip"] = (p + Vector3(-0.004, -0.032, 0.036)).lerp(p + Vector3(0.0, -0.002, 0.009), pinza)
	var alto: float = 0.014
	for d in ["anular", "menique"]:
		m[d + "_prox"] = p + Vector3(-0.054, alto, -0.024 - (0.014 - alto) * 0.5)
		m[d + "_inter"] = m[d + "_prox"] + Vector3(0.032, 0.004, -0.006)
		m[d + "_tip"] = (m[d + "_inter"] + Vector3(0.032, 0.020, -0.008)).lerp(m["palma"] + Vector3(0.020, alto - 0.018, -0.012), puno)
		alto -= 0.017
	return m


func _punto_puno(m: Dictionary) -> Vector3:
	return (m["menique_inter"] as Vector3).lerp(m["anular_inter"], 0.5).lerp(m["palma"], 0.35)


func _lana_en_indice(m: Dictionary) -> Vector3:
	return (m["indice_prox"] as Vector3).lerp(m["indice_inter"], 0.70) + Vector3(-0.004, 0.008, 0.0)


func _mano_nudo(centro: Vector3, eje: Vector3, pinza: float) -> Dictionary:
	# Mano izquierda con el índice al frente; el pulgar baja sobre el cruce cuando pinza llega a 1.
	var m: Dictionary = {}
	m["indice_tip"] = centro + eje * 0.010
	m["indice_inter"] = centro - eje * 0.026
	m["indice_prox"] = m["indice_inter"] + Vector3(-0.030, -0.004, 0.022)
	m["muneca"] = m["indice_prox"] + Vector3(-0.045, -0.050, 0.040)
	m["antebrazo"] = m["muneca"] + Vector3(-0.060, -0.070, 0.050)
	var baja: float = 0.016
	for d in ["medio", "anular", "menique"]:
		m[d + "_prox"] = m["indice_prox"] + Vector3(-0.002, -baja, -0.003)
		m[d + "_inter"] = m[d + "_prox"] + Vector3(0.030, -0.006, -0.012)
		m[d + "_tip"] = m[d + "_prox"] + Vector3(0.008, -0.020, 0.012)
		baja += 0.016
	m["pulgar_base"] = m["indice_prox"] + Vector3(-0.010, -0.034, 0.030)
	m["pulgar_medio"] = m["indice_inter"] + Vector3(-0.010, -0.030, 0.026)
	m["pulgar_tip"] = (centro + Vector3(-0.012, -0.040, 0.026)).lerp(centro + Vector3(-0.002, -0.013, 0.008), pinza)
	return m


func _mano_derecha(p: Vector3, eje: Vector3, abierta: float = 0.0, medio: float = 1.0) -> Dictionary:
	# Agarre de lápiz: pulgar e índice en p, el medio debajo. eje: hacia dónde apunta lo que sostiene.
	# abierta separa pulgar e índice; medio lleva el dedo medio hasta apoyarlo debajo.
	var a: Vector3 = eje.normalized()
	var arriba: Vector3 = (Vector3.UP - a * a.y).normalized()
	var lado: Vector3 = a.cross(arriba).normalized()
	if lado.z < 0.0:
		lado = -lado
	var m: Dictionary = {}
	m["indice_tip"] = p + arriba * 0.009 - lado * 0.003
	m["indice_inter"] = p - a * 0.030 + arriba * 0.026
	m["indice_prox"] = p - a * 0.066 + arriba * 0.016
	m["pulgar_tip"] = p + lado * 0.011 - arriba * 0.002
	m["pulgar_medio"] = p - a * 0.030 + lado * 0.020 - arriba * 0.006
	m["pulgar_base"] = p - a * 0.062 + lado * 0.024 - arriba * 0.022
	m["muneca"] = p - a * 0.112 - arriba * 0.036
	m["antebrazo"] = m["muneca"] - a * 0.060 - arriba * 0.075 + lado * 0.040
	var baja: float = 0.0
	for d in ["medio", "anular", "menique"]:
		m[d + "_prox"] = p - a * 0.068 + arriba * (0.000 - baja)
		m[d + "_inter"] = p - a * (0.034 + baja * 0.4) - arriba * (0.008 + baja) - lado * 0.008
		m[d + "_tip"] = p - a * (0.006 + baja * 1.6) - arriba * (0.014 + baja) + lado * 0.002
		baja += 0.015
	m["indice_tip"] += arriba * 0.022 * abierta
	m["pulgar_tip"] += lado * 0.020 * abierta - arriba * 0.010 * abierta
	m["medio_tip"] += (-arriba * 0.040 - a * 0.022) * (1.0 - medio)
	m["medio_inter"] += -arriba * 0.014 * (1.0 - medio)
	return m


func _mano_palma(w: Vector3, doblados: float, indice: float) -> Dictionary:
	# Mano izquierda con la palma hacia quien mira y los dedos hacia arriba. w: muñeca.
	var m: Dictionary = {}
	m["muneca"] = w
	m["antebrazo"] = w + Vector3(-0.020, -0.075, 0.030)
	m["palma"] = w + Vector3(0.0, 0.050, 0.006)
	var datos := {"indice": [-0.032, 0.088, 1.0], "medio": [-0.011, 0.092, 1.08], "anular": [0.010, 0.088, 1.0], "menique": [0.030, 0.078, 0.82]}
	for d in DEDOS:
		var x: float = datos[d][0]
		var largo: float = datos[d][2]
		var dobla: float = 1.0 - indice if d == "indice" else doblados
		var base: Vector3 = w + Vector3(x, datos[d][1], 0.0)
		var recto_1: Vector3 = base + Vector3(x * 0.25, 0.040 * largo, 0.0)
		var recto_2: Vector3 = recto_1 + Vector3(x * 0.20, 0.036 * largo, 0.0)
		m[d + "_prox"] = base
		m[d + "_inter"] = recto_1.lerp(base + Vector3(0.0, 0.014, 0.032), dobla)
		m[d + "_tip"] = recto_2.lerp(base + Vector3(0.0, -0.022, 0.026), dobla)
	m["pulgar_base"] = w + Vector3(-0.034, 0.026, 0.008)
	m["pulgar_medio"] = w + Vector3(-0.060, 0.050, 0.012)
	m["pulgar_tip"] = w + Vector3(-0.080, 0.074, 0.014)
	return m


func _recorrer(puntos: Array[Vector3], u: float) -> Vector3:
	var f: float = clampf(u, 0.0, 1.0) * float(puntos.size() - 1)
	var i: int = mini(int(f), puntos.size() - 2)
	return puntos[i].lerp(puntos[i + 1], smoothstep(0.0, 1.0, f - float(i)))


func _poner_ganchillo(ganchillo: Node3D, hilo: Node3D, cuello: Vector3, eje: Vector3, giro: float = 0.0) -> void:
	var y: Vector3 = eje.normalized()
	var z: Vector3 = (Vector3.UP - y * y.y).normalized().rotated(y, giro)
	ganchillo.global_transform = hilo.global_transform * Transform3D(Basis(y.cross(z).normalized(), y, z), cuello - y * hilo.Y_CUELLO_GANCHO)


func _dibujar_derecha_en_ganchillo(ganchillo: Node3D, hilo: Node3D) -> void:
	var p: Vector3 = hilo.to_local(ganchillo.to_global(Vector3(0.0, -0.020, 0.0)))
	var punta: Vector3 = hilo.to_local(ganchillo.to_global(Vector3(0.0, 0.064, 0.0)))
	_dibujar_mano("d", _mano_derecha(p, punta - p), COLOR_DER)


# ---------------------------------------------------------------- lecciones

func cadeneta(fase: float, hilo: Node3D, ganchillo: Node3D) -> void:
	# 6 partes iguales: puño, índice, pellizco, lazada, jalón y repetición.
	visible = true
	var parte: int = mini(int(fase * 6.0), 5)
	var u: float = fase * 6.0 - float(parte)
	var cuello := Vector3(0.0, 0.99, -1.46)
	var eje: Vector3 = EJE_GANCHO.normalized()
	var nudo: Vector3 = cuello + Vector3(-0.004, -0.026, 0.0)
	var lejos: Vector3 = nudo + Vector3(-0.075, -0.012, 0.010)

	var puno: float = 1.0
	var indice: float = 1.0
	var pinza: float = 1.0
	var agarre: int = 3
	var p: Vector3 = nudo
	var lazada: float = 0.0
	var jalon: float = 0.0
	var hechas: int = 0
	match parte:
		0:
			p = (lejos + Vector3(-0.060, -0.060, 0.050)).lerp(lejos, smoothstep(0.0, 0.45, u))
			puno = smoothstep(0.50, 0.75, u)
			pinza = 0.0
			agarre = 1 if u >= 0.72 else 0
		1:
			p = lejos
			indice = 1.0 - smoothstep(0.05, 0.35, u) if u < 0.45 else smoothstep(0.50, 0.80, u)
			pinza = 0.0
			agarre = 2 if u >= 0.62 else 1
		2:
			p = lejos.lerp(nudo, smoothstep(0.10, 0.55, u))
			pinza = smoothstep(0.60, 0.80, u)
			agarre = 3 if u >= 0.78 else 2
		3:
			lazada = u
		4:
			lazada = 1.0
			jalon = u
		5:
			hechas = 1
			lazada = minf(u * 2.0, 1.0)
			jalon = maxf(0.0, u * 2.0 - 1.0)

	# Lazada: la punta baja, pasa por detrás de la hebra y sube. Jalón: el ganchillo vuelve y se aleja de la cadena.
	var abajo: Vector3 = Vector3(-0.85, -0.22, -0.48).normalized()
	var arriba: Vector3 = Vector3(-0.35, 0.88, -0.34).normalized()
	eje = eje.slerp(abajo, smoothstep(0.05, 0.30, lazada))
	eje = eje.slerp(arriba, smoothstep(0.35, 0.80, lazada))
	eje = eje.slerp(EJE_GANCHO.normalized(), smoothstep(0.05, 0.45, jalon))
	var retiro: float = smoothstep(0.25, 0.70, jalon) * (1.0 - smoothstep(0.84, 1.0, jalon))
	var giro: float = PI * 0.5 + smoothstep(0.60, 0.90, lazada) * 0.9 * (1.0 - smoothstep(0.84, 1.0, jalon))
	_poner_ganchillo(ganchillo, hilo, cuello - eje * 0.040 * retiro, eje, giro)

	var m: Dictionary = _mano_tejer(p, puno, indice, pinza)
	hilo.preparar_demo_cadeneta(ganchillo)
	hilo.cantidad_cadenetas = hechas + (1 if jalon >= 0.80 else 0)
	hilo.lazada_en_ganchillo = lazada >= 0.80 and jalon < 0.80
	hilo.progreso_lazada_cadeneta = smoothstep(0.35, 0.80, lazada) if jalon < 0.80 else 0.0
	hilo.progreso_jalon_cadeneta = smoothstep(0.20, 0.80, jalon) if jalon < 0.80 else 0.0
	hilo.actualizar_agarre_tejer(agarre, hilo.to_global(_punto_puno(m)), hilo.to_global(_lana_en_indice(m)), hilo.to_global(p))
	hilo.redibujar_cadeneta()
	_dibujar_mano("i", m, COLOR_IZQ)
	_dibujar_derecha_en_ganchillo(ganchillo, hilo)


func postura(fase: float, hilo: Node3D, ganchillo: Node3D) -> void:
	# 9 partes: 4 del ganchillo (tomar, dedo medio, punta a la izquierda, mantener) y 5 de la lana.
	visible = true
	var parte: int = mini(int(fase * 9.0), 8)
	var u: float = fase * 9.0 - float(parte)
	if hilo.estado_hilo != hilo.EstadoHilo.LIBRE or hilo.puntos.size() != hilo.CANTIDAD_PUNTOS or (parte < 4 and hilo.arrastrando):
		hilo.reiniciar()
	hilo.punta_visual.visible = false

	if parte < 4:
		_quitar_mano("i")
		var frente: Vector3 = Vector3(-0.30, 0.12, -0.94).normalized()
		var eje: Vector3 = frente
		var p := Vector3(0.02, 0.98, -1.44)
		var abierta: float = 0.0
		var medio: float = 0.0
		var mano: Vector3 = p
		if parte == 0:
			var mesa := Vector3(0.02, 0.865, -1.44)
			p = mesa.lerp(p, smoothstep(0.60, 0.95, u))
			mano = p + Vector3(0.030, 0.060, 0.050) * (1.0 - smoothstep(0.0, 0.35, u))
			abierta = 1.0 - smoothstep(0.38, 0.52, u)
		elif parte == 1:
			medio = smoothstep(0.25, 0.60, u)
		elif parte == 2:
			medio = 1.0
			eje = frente.slerp(EJE_GANCHO.normalized(), smoothstep(0.15, 0.70, u))
			mano = p
		else:
			medio = 1.0
			eje = EJE_GANCHO.normalized()
			p += Vector3(0.0, sin(u * TAU) * 0.006, 0.0)
			mano = p
		_poner_ganchillo(ganchillo, hilo, p + eje * (hilo.Y_CUELLO_GANCHO + 0.020), eje, PI * 0.5)
		_dibujar_mano("d", _mano_derecha(mano, eje, abierta, medio), COLOR_DER)
		return

	# El ganchillo descansa en la mesa mientras se aprende la lana.
	_poner_ganchillo(ganchillo, hilo, Vector3(0.15, 0.835, -1.56), Vector3(-0.35, 0.0, -0.94), PI * 0.5)
	var w := Vector3(-0.035, 0.905, -1.46)
	if parte == 4:
		var m0: Dictionary = _mano_palma(w - Vector3(0.0, 0.080, 0.0) * (1.0 - smoothstep(0.0, 0.40, u)), 0.0, smoothstep(0.40, 0.70, u))
		_dibujar_mano("i", m0, COLOR_IZQ)
		_quitar_mano("d")
		return

	var m: Dictionary = _mano_palma(w, smoothstep(0.15, 0.60, u) if parte == 8 else 0.0, 1.0)
	var entre := func(a: String, b: String) -> Vector3: return ((m[a + "_tip"] as Vector3) + (m[b + "_tip"] as Vector3)) * 0.5
	var hueco_1: Vector3 = entre.call("menique", "anular")
	var hueco_3: Vector3 = entre.call("medio", "indice")
	var frente_anular: Vector3 = (m["anular_inter"] as Vector3) + Vector3(0.010, 0.0, 0.040)
	var frente_medio: Vector3 = (m["medio_inter"] as Vector3) + Vector3(-0.004, 0.0, 0.040)
	var sobre_indice: Vector3 = (m["indice_tip"] as Vector3) + Vector3(-0.022, 0.012, 0.0)
	var lana: Vector3 = frente_anular
	match parte:
		5:
			lana = _recorrer([hueco_1 + Vector3(0.055, -0.040, -0.030), hueco_1 + Vector3(0.0, 0.016, -0.040), hueco_1 + Vector3(0.0, 0.018, 0.020), frente_anular], u * 1.15)
		6:
			lana = frente_anular.lerp(frente_medio, smoothstep(0.10, 0.75, u))
		7:
			lana = _recorrer([frente_medio, hueco_3 + Vector3(0.0, 0.016, 0.020), hueco_3 + Vector3(0.0, 0.010, -0.040), sobre_indice + Vector3(0.0, 0.0, -0.030), sobre_indice + Vector3(0.0, 0.010, 0.030)], u * 1.1)
	var paso_1: bool = parte > 5 or u >= 0.62
	var paso_2: bool = parte > 6 or (parte == 6 and u >= 0.72)
	var paso_3: bool = parte > 7 or (parte == 7 and u >= 0.88)
	if parte < 8:
		hilo.mover_punta_global(hilo.to_global(lana))
	else:
		hilo.arrastrando = false
	var medio_dedo := func(d: String) -> Vector3: return hilo.to_global((m[d + "_prox"] as Vector3).lerp(m[d + "_inter"], 0.5))
	hilo.actualizar_guia_enhebrado(
		paso_1, paso_2, paso_3,
		medio_dedo.call("menique"), medio_dedo.call("anular"), medio_dedo.call("indice"),
		hilo.to_global(m["palma"]), medio_dedo.call("medio"), hilo.to_global(m["medio_tip"]), hilo.to_global(m["pulgar_tip"])
	)
	hilo.punta_visual.visible = false
	_dibujar_mano("i", m, COLOR_IZQ)
	if parte < 8:
		# La derecha entra de lado y translúcida, para que se vea por dónde pasa la lana entre los dedos.
		_dibujar_mano("d", _mano_derecha(lana, Vector3(-0.90, -0.30, -0.30)), Color(COLOR_DER, 0.45))
	else:
		_quitar_mano("d")


func nudo(fase: float, hilo: Node3D, ganchillo: Node3D) -> void:
	visible = true
	if fase >= 0.75:
		_nudo_ajustar((fase - 0.75) / 0.25, hilo, ganchillo)
		return
	hilo.mostrar_demo_nudo(fase, ganchillo)
	_dibujar_mano("i", _mano_nudo(hilo.centro_dedo_local, hilo.eje_dedo_local, smoothstep(0.30, 0.36, fase)), COLOR_IZQ)
	if fase < 0.38:
		# La derecha lleva la punta de la lana alrededor de la yema y después la suelta.
		var punta: Vector3 = hilo.puntos[hilo.puntos.size() - 1]
		if fase >= 0.30:
			punta = hilo.centro_dedo_local + Vector3(0.055 + (fase - 0.30) * 0.9, 0.0, 0.03)
		_dibujar_mano("d", _mano_derecha(punta, Vector3(-0.80, 0.10, -0.55)), COLOR_DER)
	else:
		_dibujar_derecha_en_ganchillo(ganchillo, hilo)


func _nudo_ajustar(u: float, hilo: Node3D, ganchillo: Node3D) -> void:
	# La izquierda suelta el lazo, pellizca las dos hebras debajo del nudo y las jala.
	var cuello := Vector3(0.020, 1.045, -1.460)
	_poner_ganchillo(ganchillo, hilo, cuello, EJE_GANCHO, PI * 0.5)
	var cruce: Vector3 = Vector3(-0.05, 0.98, -1.50)
	var hebras: Vector3 = cuello + hilo.CAIDA_HEBRAS * 0.72
	var p: Vector3 = cruce.lerp(hebras, smoothstep(0.12, 0.36, u))
	p += Vector3(-0.012, -0.060, 0.0) * smoothstep(0.55, 0.88, u)
	var pinza: float = 1.0 - smoothstep(0.02, 0.12, u) * (1.0 - smoothstep(0.38, 0.48, u))
	hilo.mostrar_demo_ajuste(p, u < 0.46, smoothstep(0.55, 0.88, u), ganchillo)
	_dibujar_mano("i", _mano_nudo(p, Vector3(0.80, -0.10, -0.55).normalized(), pinza), COLOR_IZQ)
	_dibujar_derecha_en_ganchillo(ganchillo, hilo)


func punto_bajo(fase: float, hilo: Node3D, ganchillo: Node3D) -> void:
	# 6 partes: agarre, meter, lazada, sacar (2 lazos), otra lazada y pasar por los 2 lazos.
	visible = true
	var parte: int = mini(int(fase * 6.0), 5)
	var u: float = fase * 6.0 - float(parte)
	var reposo: Vector3 = EJE_GANCHO.normalized()
	var arriba: Vector3 = Vector3(-0.42, 0.80, -0.42).normalized()
	var p := Vector3(-0.045, 0.945, -1.46)
	var agujero: Vector3 = p + Vector3(hilo.SEPARACION_PELLIZCO_PB, 0.0, 0.0)
	var fuera: Vector3 = agujero + Vector3(0.022, 0.052, 0.010)       # cuello del ganchillo en reposo, sobre la cadena
	var dentro: Vector3 = agujero + reposo * 0.004
	var entrada: Vector3 = agujero - reposo * 0.050
	var cuello: Vector3 = fuera
	var eje: Vector3 = reposo
	var pinza: float = 1.0
	var estado := {"hechos": 0, "lazos": 1, "dentro": false, "lazada": false, "vuelta": 0.0, "jalon": 0.0}
	match parte:
		0:
			pinza = smoothstep(0.35, 0.65, u)
		1:
			cuello = _recorrer([fuera, entrada, dentro], minf(u * 1.25, 1.0))
			estado["dentro"] = u >= 0.70
		2:
			estado["dentro"] = true
			eje = reposo.slerp(arriba, smoothstep(0.25, 0.75, u))
			cuello = agujero + eje * 0.004
			estado["vuelta"] = smoothstep(0.25, 0.75, u)
			estado["lazada"] = u >= 0.78
		3:
			var sale: float = smoothstep(0.30, 0.80, u)
			eje = arriba.slerp(reposo, smoothstep(0.0, 0.30, u))
			cuello = (agujero + eje * 0.004) if u < 0.30 else _recorrer([dentro, entrada, fuera], sale)
			estado["dentro"] = u < 0.60
			estado["lazada"] = u < 0.60
			estado["jalon"] = sale if u < 0.60 else 0.0
			estado["lazos"] = 1 if u < 0.60 else 2
		4:
			estado["lazos"] = 2
			eje = reposo.slerp(arriba, smoothstep(0.25, 0.75, u))
			estado["vuelta"] = smoothstep(0.25, 0.75, u)
			estado["lazada"] = u >= 0.78
		5:
			eje = arriba.slerp(reposo, smoothstep(0.0, 0.30, u))
			cuello = fuera - reposo * 0.045 * smoothstep(0.30, 0.65, u) * (1.0 - smoothstep(0.80, 1.0, u))
			var listo: bool = u >= 0.68
			estado["lazos"] = 1 if listo else 2
			estado["lazada"] = not listo
			estado["jalon"] = 0.0 if listo else smoothstep(0.30, 0.65, u)
			estado["hechos"] = 1 if listo else 0
	_poner_ganchillo(ganchillo, hilo, cuello, eje, PI * 0.5)
	var m: Dictionary = _mano_tejer(p, 1.0, 1.0, pinza)
	hilo.mostrar_demo_punto_bajo(estado, ganchillo, _punto_puno(m), _lana_en_indice(m), p)
	_dibujar_mano("i", m, COLOR_IZQ)
	_dibujar_derecha_en_ganchillo(ganchillo, hilo)

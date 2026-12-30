extends Node3D
# Ventanita "Así se hace": repite con manos pequeñas SOLO el paso que toca, mientras el niño practica.
# Está al lado del cartel de Ovillín, lejos de la zona donde se teje, para no estorbar.

const DemoManosXR = preload("res://demo_manos_xr.gd")
const HiloXR = preload("res://hilo_xr.gd")
const MaterialesVisualesXR = preload("res://materiales_visuales_xr.gd")

const ESCALA: float = 0.70
const CENTRO_VENTANA := Vector3(0.44, 1.085, -1.42)
const CENTRO_ESCENA := Vector3(-0.005, 0.985, -1.46)
# Las partes sin movimiento se recortan: si las manitas se quedan quietas parece que se colgó.
const CUADROS_QUIETOS_MAX: int = 5
const CUADROS_PAUSA_FINAL: int = 8
const REFRESCO: float = 1.0 / 24.0

var escena: Node3D
var ancla_lana: Node3D
var hilo: Node3D
var gancho: Node3D
var manos: Node3D
var marco: MeshInstance3D
var clave_actual: String = ""
var espera: float = 0.0
# Cuadros ya dibujados de este paso: la primera vuelta los crea y las siguientes solo los repiten.
var cuadros: Array = []
var completo: bool = false
var indice: int = 0
var avance: float = 0.0
var quietos: int = 0


func preparar(ganchillo_real: Node3D, zona_plana: Node3D) -> void:
	position = CENTRO_VENTANA
	rotation = Vector3(-0.12, -0.42, 0.0)

	marco = _panel(Vector2(0.312, 0.256), Color(0.55, 0.42, 0.80), -0.077)
	_panel(Vector2(0.296, 0.240), Color(1.0, 0.98, 0.94), -0.075)
	var titulo := Label3D.new()
	titulo.text = "Así se hace"
	titulo.font_size = 40
	titulo.pixel_size = 0.00052
	titulo.outline_size = 0
	titulo.modulate = Color(0.36, 0.22, 0.58)
	titulo.position = Vector3(0.0, 0.099, -0.072)
	add_child(titulo)

	escena = Node3D.new()
	escena.scale = Vector3.ONE * ESCALA
	escena.position = -CENTRO_ESCENA * ESCALA + Vector3(0.0, 0.012, 0.0)
	add_child(escena)

	# De aquí sale la lana de la ventanita (hilo_xr lo busca por este nombre).
	ancla_lana = Node3D.new()
	ancla_lana.name = "OvilloLila"
	ancla_lana.position = Vector3(-0.225, 0.945, -1.545)
	escena.add_child(ancla_lana)

	hilo = Node3D.new()
	hilo.set_script(HiloXR)
	escena.add_child(hilo)
	hilo.set_process(false)

	gancho = ganchillo_real.duplicate()
	if zona_plana and zona_plana.get_parent() == ganchillo_real:
		# El brillo amarillo es solo para el ganchillo de verdad.
		gancho.get_child(zona_plana.get_index()).free()
	escena.add_child(gancho)
	manos = DemoManosXR.new()
	manos.con_brazos = false
	hilo.add_child(manos)
	visible = false


func _panel(tamano: Vector2, color: Color, fondo: float) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var panel := MeshInstance3D.new()
	panel.mesh = MaterialesVisualesXR.crear_panel_redondeado(Vector3(tamano.x, tamano.y, 0.002), 0.026)
	panel.material_override = mat
	panel.position = Vector3(0.0, 0.0, fondo)
	add_child(panel)
	return panel


func cambiar_color(color: Color) -> void:
	hilo.cambiar_color_lana(color)


func mostrar(clave: String, leccion: String, tramo: Vector2, duracion_total: float, va_bien: bool, delta: float) -> void:
	# tramo: parte de la demostración completa (de 0 a 1) que corresponde a este paso.
	if clave != clave_actual:
		clave_actual = clave
		espera = REFRESCO
		cuadros.clear()
		completo = false
		indice = 0
		avance = 0.0
		quietos = 0
	visible = true
	(marco.material_override as StandardMaterial3D).albedo_color = Color(0.22, 0.78, 0.42) if va_bien else Color(0.55, 0.42, 0.80)
	espera += delta
	if espera < REFRESCO:
		return
	espera = 0.0
	if completo:
		indice = (indice + 1) % (cuadros.size() + CUADROS_PAUSA_FINAL)
		_repetir(cuadros[mini(indice, cuadros.size() - 1)])
		return

	var paso: float = REFRESCO / maxf(2.4, (tramo.y - tramo.x) * duracion_total)
	manos.call(leccion, lerpf(tramo.x, tramo.y, minf(avance, 0.998)), hilo, gancho)
	# Solo se ve lo que se usa en este paso.
	var solo_ganchillo: bool = leccion == "postura" and tramo.x < 0.44
	gancho.visible = solo_ganchillo or not (leccion == "postura" or (leccion == "nudo" and tramo.y <= 0.41))
	for malla in _mallas_hilo():
		malla.visible = malla.mesh != null and not solo_ganchillo
	var cuadro: Dictionary = _guardar()
	quietos = 0 if cuadros.is_empty() or _se_mueve(cuadros[-1], cuadro) else quietos + 1
	if quietos <= CUADROS_QUIETOS_MAX:
		cuadros.append(cuadro)
		avance += paso
	else:
		avance += paso * 4.0
	if avance >= 1.0:
		completo = true
		indice = cuadros.size() - 1


func _se_mueve(antes: Dictionary, ahora: Dictionary) -> bool:
	if (antes["gancho"] as Transform3D).origin.distance_to((ahora["gancho"] as Transform3D).origin) > 0.0006:
		return true
	if (antes["gancho"] as Transform3D).basis.y.distance_to((ahora["gancho"] as Transform3D).basis.y) > 0.010:
		return true
	for i in range(mini(antes["dedos"].size(), ahora["dedos"].size())):
		if (antes["dedos"][i][1] as Transform3D).origin.distance_to((ahora["dedos"][i][1] as Transform3D).origin) > 0.0006:
			return true
	return false


func _mallas_hilo() -> Array:
	return [hilo.malla_hilo, hilo.malla_hebra_activa, hilo.malla_base_pb, hilo.malla_resaltado_pb]


func _guardar() -> Dictionary:
	var lana: Array = []
	for m in _mallas_hilo():
		lana.append([m.mesh, m.visible])
	var dedos: Array = []
	for nombre in manos.huesos:
		var h: MeshInstance3D = manos.huesos[nombre]
		dedos.append([h, h.transform, h.visible])
	return {"lana": lana, "dedos": dedos, "gancho": gancho.transform}


func _repetir(c: Dictionary) -> void:
	var mallas: Array = _mallas_hilo()
	for i in range(mallas.size()):
		mallas[i].mesh = c["lana"][i][0]
		mallas[i].visible = c["lana"][i][1]
	for d in c["dedos"]:
		d[0].transform = d[1]
		d[0].visible = d[2]
	gancho.transform = c["gancho"]


func ocultar() -> void:
	visible = false
	clave_actual = ""

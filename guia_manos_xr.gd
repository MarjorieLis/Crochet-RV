extends Node3D
# Ventanita "Así se hace": repite con manos pequeñas SOLO el paso que toca, mientras el niño practica.
# Está al lado del cartel de Ovillín, lejos de la zona donde se teje, para no estorbar.

const DemoManosXR = preload("res://demo_manos_xr.gd")
const HiloXR = preload("res://hilo_xr.gd")

const ESCALA: float = 0.70
const CENTRO_VENTANA := Vector3(0.50, 1.085, -1.40)
const CENTRO_ESCENA := Vector3(-0.005, 0.985, -1.46)
const PAUSA_FINAL: float = 0.9
const REFRESCO: float = 1.0 / 24.0

var escena: Node3D
var ovillito: MeshInstance3D
var hilo: Node3D
var gancho: Node3D
var manos: Node3D
var marco: MeshInstance3D
var clave_actual: String = ""
var reloj: float = 0.0
var espera: float = 0.0
# Cuadros ya dibujados de este paso: la primera vuelta los crea y las siguientes solo los repiten.
var cuadros: Dictionary = {}


func preparar(ganchillo_real: Node3D, zona_plana: Node3D) -> void:
	position = CENTRO_VENTANA
	rotation = Vector3(-0.12, -0.42, 0.0)

	marco = _panel(Vector2(0.300, 0.246), Color(0.20, 0.52, 0.86), -0.077)
	_panel(Vector2(0.286, 0.232), Color(0.93, 0.95, 0.99), -0.075)
	var titulo := Label3D.new()
	titulo.text = "Así se hace"
	titulo.font_size = 40
	titulo.pixel_size = 0.00052
	titulo.outline_size = 0
	titulo.modulate = Color(0.12, 0.22, 0.42)
	titulo.position = Vector3(0.0, 0.099, -0.072)
	add_child(titulo)

	escena = Node3D.new()
	escena.scale = Vector3.ONE * ESCALA
	escena.position = -CENTRO_ESCENA * ESCALA + Vector3(0.0, 0.012, 0.0)
	add_child(escena)

	# Un ovillo pequeño del que sale la lana de la ventanita (hilo_xr lo busca por este nombre).
	ovillito = MeshInstance3D.new()
	ovillito.name = "OvilloLila"
	ovillito.position = Vector3(-0.225, 0.945, -1.545)
	var bola := SphereMesh.new()
	bola.radius = 0.030
	bola.height = 0.060
	ovillito.mesh = bola
	ovillito.material_override = StandardMaterial3D.new()
	escena.add_child(ovillito)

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
	var malla := QuadMesh.new()
	malla.size = tamano
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var panel := MeshInstance3D.new()
	panel.mesh = malla
	panel.material_override = mat
	panel.position = Vector3(0.0, 0.0, fondo)
	add_child(panel)
	return panel


func cambiar_color(color: Color) -> void:
	hilo.cambiar_color_lana(color)
	(ovillito.material_override as StandardMaterial3D).albedo_color = color


func mostrar(clave: String, leccion: String, tramo: Vector2, duracion_total: float, va_bien: bool, delta: float) -> void:
	# tramo: parte de la demostración completa (de 0 a 1) que corresponde a este paso.
	if clave != clave_actual:
		clave_actual = clave
		reloj = 0.0
		espera = REFRESCO
		cuadros.clear()
	visible = true
	(marco.material_override as StandardMaterial3D).albedo_color = Color(0.22, 0.78, 0.42) if va_bien else Color(0.20, 0.52, 0.86)
	reloj += delta
	espera += delta
	if espera < REFRESCO:
		return
	espera = 0.0
	var duracion: float = maxf(2.4, (tramo.y - tramo.x) * duracion_total)
	var u: float = minf(fmod(reloj, duracion + PAUSA_FINAL) / duracion, 0.998)
	var total: int = maxi(1, int(duracion / REFRESCO))
	var cuadro: int = int(u * float(total))
	if cuadros.has(cuadro):
		_repetir(cuadros[cuadro])
		return
	manos.call(leccion, lerpf(tramo.x, tramo.y, u), hilo, gancho)
	cuadros[cuadro] = _guardar()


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

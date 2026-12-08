
extends Node3D

signal lazo_completado

signal hilo_pasado

signal nudo_terminado

signal hilo_arrastrado

@export var color_hilo: Color = Color("#B49AD8")
@export var grosor: float = 0.012

var puntos: Array[Vector3] = []
var malla_hilo: MeshInstance3D

var interaccion_habilitada: bool = false
var arrastrando: bool = false
var primer_arrastre: bool = false



func _ready() -> void:
	print("HILO FLEXIBLE ACTIVADO")

	var ovillo = get_parent().get_node("OvilloLila")
	global_position = ovillo.global_position

	malla_hilo = MeshInstance3D.new()
	add_child(malla_hilo)

	puntos = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.1, 0.0, 0.02),
		Vector3(0.2, 0.0, 0.04),
		Vector3(0.3, 0.0, 0.02),
		Vector3(0.4, 0.0, 0.0)
	]

	actualizar_hilo()


func actualizar_hilo() -> void:
	var superficie = SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)

	for i in range(puntos.size() - 1):
		var inicio = puntos[i]
		var fin = puntos[i + 1]
		var direccion = fin - inicio

		if direccion.length() < 0.0001:
			continue

		var cilindro = CylinderMesh.new()
		cilindro.top_radius = grosor
		cilindro.bottom_radius = grosor
		cilindro.height = direccion.length()
		cilindro.radial_segments = 8

		var transformacion = Transform3D()
		transformacion.origin = (inicio + fin) / 2.0

		var eje_y = direccion.normalized()
		var referencia = Vector3.UP

		if abs(eje_y.dot(referencia)) > 0.99:
			referencia = Vector3.FORWARD

		var eje_x = referencia.cross(eje_y).normalized()
		var eje_z = eje_x.cross(eje_y).normalized()

		transformacion.basis = Basis(
			eje_x,
			eje_y,
			eje_z
		)

		superficie.append_from(
			cilindro,
			0,
			transformacion
		)

	var material = StandardMaterial3D.new()
	material.albedo_color = color_hilo
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	malla_hilo.mesh = superficie.commit()
	malla_hilo.material_override = material


var lazo_formado: bool = false

var paso_hilo_completado: bool = false

var nudo_ajustado: bool = false



func mover_extremo(nueva_posicion: Vector3) -> void:
	if puntos.size() < 2:
		return

	var inicio = puntos[0]
	var cantidad = puntos.size()

	for i in range(1, cantidad):
		var t = float(i) / float(cantidad - 1)
		puntos[i] = inicio.lerp(nueva_posicion, t)

	actualizar_hilo()
	
	if not primer_arrastre:
		primer_arrastre = true
		hilo_arrastrado.emit()

	


func _input(event: InputEvent) -> void:
	if not interaccion_habilitada:
		return
		
		
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_L:
				formar_lazo()
				return
			
			if event.keycode == KEY_P:
				pasar_hilo_por_lazo()
				return
				
			if event.keycode == KEY_A:
				ajustar_nudo()
				return




	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not lazo_formado:
			arrastrando = event.pressed

			if arrastrando:
				print("INICIANDO ARRASTRE")
			else:
				print("ARRASTRE FINALIZADO")

	elif event is InputEventMouseMotion and arrastrando:
		var posicion = obtener_posicion_raton()

		if posicion != null:
			mover_extremo(to_local(posicion))


func obtener_posicion_raton():
	var camara = get_viewport().get_camera_3d()

	if camara == null:
		return null

	var raton = get_viewport().get_mouse_position()
	var origen = camara.project_ray_origin(raton)
	var direccion = camara.project_ray_normal(raton)

	var plano = Plane(
		Vector3.UP,
		global_position.y
	)

	return plano.intersects_ray(origen, direccion)


func formar_lazo() -> void:
	lazo_formado = true
	arrastrando = false

	var centro = puntos[puntos.size() - 1]
	var radio = 0.15
	var nuevos_puntos: Array[Vector3] = []

	nuevos_puntos.append(Vector3(0.0, 0.0, 0.0))
	nuevos_puntos.append(centro + Vector3(-radio, 0.0, 0.0))

	for i in range(25):
		var angulo = float(i) / 24.0 * TAU

		var x = centro.x + cos(angulo) * radio
		var z = centro.z + sin(angulo) * radio

		nuevos_puntos.append(Vector3(x, 0.0, z))

	puntos = nuevos_puntos
	actualizar_hilo()

	print("LAZO FORMADO")
	lazo_completado.emit()
	
func pasar_hilo_por_lazo() -> void:
	if not lazo_formado or paso_hilo_completado:
		return

	paso_hilo_completado = true

	var centro = puntos[puntos.size() - 1]
	var radio = 0.15
	var nuevos_puntos: Array[Vector3] = []

	nuevos_puntos.append(Vector3.ZERO)
	nuevos_puntos.append(centro + Vector3(-radio, 0.0, 0.0))

	for i in range(25):
		var angulo = float(i) / 24.0 * TAU

		var x = centro.x + cos(angulo) * radio
		var z = centro.z + sin(angulo) * radio

		nuevos_puntos.append(Vector3(x, 0.0, z))

	# Representación de una porción de hilo
	# que se eleva a través del lazo.
	nuevos_puntos.append(centro + Vector3(0.0, 0.0, 0.0))
	nuevos_puntos.append(centro + Vector3(0.0, 0.12, 0.0))
	nuevos_puntos.append(centro + Vector3(0.05, 0.16, 0.0))

	puntos = nuevos_puntos
	actualizar_hilo()

	print("HILO PASADO POR EL LAZO")
	hilo_pasado.emit()
	

func ajustar_nudo() -> void:
	if not paso_hilo_completado or nudo_ajustado:
		return

	nudo_ajustado = true
	arrastrando = false

	var ganchillo = get_parent().get_node("Ganchillo")

	# Centro del nudo cerca del ganchillo
	var centro = to_local(ganchillo.global_position)

	var nuevos_puntos: Array[Vector3] = []

	# Hebra procedente del ovillo
	nuevos_puntos.append(Vector3.ZERO)
	nuevos_puntos.append(
		centro + Vector3(-0.08, 0.0, 0.0)
	)

	# Pequeño lazo alrededor del centro
	var radio = 0.035

	for i in range(33):
		var angulo = float(i) / 32.0 * TAU

		var x = centro.x + cos(angulo) * radio
		var z = centro.z + sin(angulo) * radio

		nuevos_puntos.append(
			Vector3(x, centro.y, z)
		)

	# Extremo libre del hilo
	nuevos_puntos.append(
		centro + Vector3(0.08, 0.02, 0.0)
	)

	puntos = nuevos_puntos
	actualizar_hilo()

	print("NUDO DESLIZADO SIMULADO")
	nudo_terminado.emit()

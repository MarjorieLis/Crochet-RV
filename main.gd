
extends Node3D

@onready var mensaje = $CanvasLayer/Label

@onready var boton_continuar = $CanvasLayer/BotonContinuar


@onready var barra_progreso = $CanvasLayer/BarraProgreso

var paso_actual = 0

var ovillo_seleccionado = false
var ganchillo_seleccionado = false


var instrucciones = [
	"Bienvenido a Crochet RV",
	"Hoy aprenderemos a realizar un nudo deslizado.",
	"Paso 1: Observa el ovillo de lana.",
	"Paso 2: Toma el extremo del hilo.",
	"Paso 3: Forma un pequeño lazo.",
	"Paso 4: Pasa el hilo por el interior del lazo.",
	"Paso 5: Ajusta el nudo sobre el ganchillo.",
    "¡Excelente! Has terminado la primera lección."
]

func _ready():
	boton_continuar.hide()
	mostrar_instruccion()
	barra_progreso.value = 0

	
	$HiloFlexible.lazo_completado.connect(_on_lazo_completado)
	$HiloFlexible.hilo_pasado.connect(_on_hilo_pasado)
	$HiloFlexible.nudo_terminado.connect(_on_nudo_terminado)
	$HiloFlexible.hilo_arrastrado.connect(_on_hilo_arrastrado)


func _input(event):
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_SPACE:
				if paso_actual < instrucciones.size() - 1:
					paso_actual += 1
					mostrar_instruccion()

func mostrar_instruccion():
	mensaje.text = instrucciones[paso_actual]




func _on_static_body_3d_input_event(
	_camera: Node,
	event: InputEvent,
	_event_position: Vector3,
	_normal: Vector3,
	_shape_idx: int
) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			ovillo_seleccionado = true
			verificar_materiales()


func _on_ganchillo_input_event(
	_camera: Node,
	event: InputEvent,
	_event_position: Vector3,
	_normal: Vector3,
	_shape_idx: int
) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			ganchillo_seleccionado = true
			verificar_materiales()


func verificar_materiales():
	if ovillo_seleccionado and ganchillo_seleccionado:
		mensaje.text = "¡Excelente! Ya tienes los dos materiales. ¡Vamos a aprender crochet!"
		boton_continuar.show()
	elif ovillo_seleccionado:
		mensaje.text = "¡Muy bien! Ya tienes el ovillo. Ahora selecciona el ganchillo."
	elif ganchillo_seleccionado:
		mensaje.text = "¡Muy bien! Ya tienes el ganchillo. Ahora selecciona el ovillo."


func _on_boton_continuar_pressed() -> void:
	print("BOTÓN PRESIONADO")

	mensaje.text = "Lección 1: Arrastra el extremo del hilo para comenzar."
	boton_continuar.hide()
	paso_actual = 1

	$HiloFlexible.interaccion_habilitada = true

func _on_lazo_completado() -> void:
	barra_progreso.value = 50
	mensaje.text = "Paso 2: ¡Muy bien! Has formado un lazo. Presiona P para representar el paso del hilo."
	print("ETAPA DEL LAZO COMPLETADA")

func _on_hilo_pasado() -> void:
	barra_progreso.value = 75
	mensaje.text = "Paso 3: ¡Excelente! Ahora presiona A para ajustar el nudo sobre el ganchillo."
	print("ETAPA DEL PASO DEL HILO COMPLETADA")

func _on_nudo_terminado() -> void:
	barra_progreso.value = 100
	mensaje.text = "¡Felicitaciones! Has completado la simulación guiada del nudo deslizado."
	print("LECCIÓN 1 FINALIZADA")

func _on_boton_volver_pressed() -> void:
	get_tree().change_scene_to_file("res://menu_principal.tscn")

func _on_boton_reiniciar_pressed() -> void:
	get_tree().reload_current_scene()

func _on_hilo_arrastrado() -> void:
	barra_progreso.value = 25
	print("PRIMER ARRASTRE COMPLETADO")

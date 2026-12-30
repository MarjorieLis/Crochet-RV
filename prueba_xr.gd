extends Node3D

const MaterialesVisualesXR = preload("res://materiales_visuales_xr.gd")
const SonidoXR = preload("res://sonido_xr.gd")
const ProgresoXR = preload("res://progreso_xr.gd")

enum LeccionActiva {
	POSTURA,
	NUDO_DESLIZADO,
	CADENETA,
	PUNTO_BAJO,
}

enum PasoPostura {
	SOSTENER_HERRAMIENTAS,
	ENHEBRAR_DEDOS,
	COMPLETADO,
}

enum PasoLeccion {
	ESTIRAR_HILO,
	FORMAR_LAZO,
	SUJETAR_CRUCE,
	METER_GANCHILLO,
	ENGANCHAR_HEBRA,
	SACAR_LAZADA,
	TOMAR_HEBRAS,
	AJUSTAR_NUDO,
	COMPLETADO,
}

enum PasoCadeneta {
	ENHEBRAR_DEDOS,
	TOMAR_LAZADA,
	PASAR_LAZADA,
	COMPLETADO,
}

enum PasoPuntoBajo {
	ENHEBRAR_DEDOS,
	ENTRAR_ESLABON,
	PRIMERA_LAZADA,
	SACAR_PRIMER_LAZO,
	SEGUNDA_LAZADA,
	CERRAR_PUNTOS,
	COMPLETADO,
}

var xr_interface: XRInterface

@onready var xr_origin: XROrigin3D = $XROrigin3D
@onready var seguimiento_izquierdo: XRNode3D = $XROrigin3D/SeguimientoIzquierdo
@onready var seguimiento_derecho: XRNode3D = $XROrigin3D/SeguimientoDerecho
@onready var detector_mano_izq: Area3D = $XROrigin3D/SeguimientoIzquierdo/DetectorManoIzquierda
@onready var estacion: Node3D = $EstacionCrochet
@onready var ovillo: MeshInstance3D = $EstacionCrochet/OvilloLila
@onready var ganchillo: MeshInstance3D = $EstacionCrochet/Ganchillo
@onready var hilo_xr: Node3D = $EstacionCrochet/HiloXR
@onready var mensaje: Label3D = $EstacionCrochet/MensajeDeteccion

const DISTANCIA_DETECCION_OVILLO: float = 0.32
const DISTANCIA_DETECCION_GANCHILLO: float = 0.165
const DISTANCIA_DETECCION_HILO: float = 0.165
const SEMI_LONGITUD_GANCHILLO: float = 0.082
const Y_PUNTA_GANCHILLO: float = 0.064

const UMBRAL_PINZA_CERRAR: float = 0.052
const UMBRAL_PINZA_ABRIR: float = 0.078
const UMBRAL_PINZA_CERRAR_GANCHILLO: float = 0.055
const UMBRAL_PINZA_ABRIR_GANCHILLO: float = 0.088
const TIEMPO_GRACIA_AGARRE: float = 0.48
const TIEMPO_GRACIA_GANCHILLO: float = 0.65
const TIEMPO_GRACIA_MANO_VISIBLE: float = 0.65
const COOLDOWN_SOLTAR: float = 0.45

const ANCHO_BARRA_PROGRESO: float = 0.78
const RECORRIDO_TIRON_AJUSTE: float = 0.060
# Nudo deslizado: segundos que hay que mantener bien hecho cada uno de los 8 pasos.
const TIEMPOS_PASO_NUDO: Array[float] = [0.6, 0.4, 0.9, 0.5, 0.2, 0.4, 0.5, 0.5]
# Agarre para tejer (Cadeneta y Punto bajo), en 4 pasos.
const TIEMPOS_AGARRE_TEJER: Array[float] = [0.5, 0.6, 0.5, 1.0]
const TOLERANCIA_AGUJERO_CADENA: float = 0.014
const PASADA_AGUJERO_CADENA: float = 0.012
const DIST_HEBRA_PUNO: float = 0.060
const DIST_PELLIZCAR_TEJIDO: float = 0.055
const PELLIZCO_MEDIO_CERRADO: float = 0.034
const PELLIZCO_MEDIO_ABIERTO: float = 0.064
const GRACIA_SOLTAR_TEJIDO: float = 0.40
const DIST_LANA_SOBRE_INDICE: float = 0.050
const DIST_PULGAR_CRUCE: float = 0.034
const DIST_PULGAR_SUELTA_CRUCE: float = 0.062
const TOLERANCIA_DENTRO_LAZO: float = 0.035
const TOLERANCIA_HEBRA: float = 0.024
const DIST_SACAR_HEBRA: float = 0.050
# Pescar la hebra: pasar el gancho por detrás y jalar con la hebra apoyada en él. Si se aparta, se escapa.
const PASADA_TRAS_HEBRA: float = 0.028
const DIST_HEBRA_ESCAPA: float = 0.036
const JALON_ATRAPAR: float = 0.014
const DIST_TOMAR_HEBRAS: float = 0.032
const SEPARACION_DEDOS_ABIERTOS: float = 0.042
const TOTAL_ESLABONES_CADENETA: int = 3
const TOTAL_PUNTOS_BAJOS: int = 2
const RETO_ESLABONES_CADENETA: int = 8
const RETO_PUNTOS_BAJOS: int = 7
const DISTANCIA_JALON_CADENETA: float = 0.060
const LAZADA_LADO_DEBAJO: float = 0.010
const LAZADA_LADO_ENCIMA: float = 0.006
const LAZADA_SUBIDA: float = 0.012
const LAZADA_FONDO_MIN: float = -0.009
const COOLDOWN_PASO_CROCHET: float = 1.25
# Canasta y lámpara, quietas y al fondo.
const CON_DECORACION: bool = true
const SEGUNDOS_MENU_ABIERTO: float = 15.0
# Altura de Ovillín: deja aire sobre el ovillo de lana para que no se toquen.
const ALTURA_OVILLIN: float = 1.165
const ALTURA_GLOBO: float = 1.09
const COLOR_GLOBO := Color(1.0, 0.97, 0.90, 1.0)
const COLOR_GLOBO_BIEN := Color(0.82, 0.97, 0.84, 1.0)
const ANCHO_HEBRA_GLOBO: float = 0.50
const DURACION_CHISPAS: float = 0.8
const Contenidos = preload("res://contenidos_xr.gd")
const TIEMPO_AVISO_MANO: float = 2.0
const PASO_AJUSTE: float = 0.03
const AJUSTE_MAXIMO: float = 0.18
const COLOR_GLOBO_AVISO := Color(1.0, 0.88, 0.70, 1.0)
const DemoManosXR = preload("res://demo_manos_xr.gd")
const GuiaManosXR = preload("res://guia_manos_xr.gd")
const DURACION_CICLO_DEMO: float = 45.0
const DURACION_CICLO_DEMO_NUDO: float = 30.0
const DURACION_CICLO_DEMO_CADENETA: float = 36.0
const DURACION_CICLO_DEMO_PB: float = 36.0
const DURACION_POSTURA_ESTABLE: float = 1.35
const PAUSA_TRANSICION_CADENETA: float = 4.5
const COOLDOWN_BOTONES: float = 0.85

# Constantes de validación real del agarre de lana (mano izquierda, Postura Fase 2)
const PALMA_DOT_MIN: float = 0.45
const TIEMPO_PREPARA_MANO: float = 0.60
# Un dedo cuenta como doblado si la yema no queda mucho más lejos de la muñeca que su articulación media (extendido: cerca de 1.4).
const FACTOR_DEDO_DOBLADO: float = 1.10
const FACTOR_PULGAR_ABIERTO: float = 0.55
const TIEMPO_SUJETA_LANA: float = 0.80
const GRACIA_TRACKING_PERDIDO: float = 0.60
const TIEMPO_ERROR_CORRECCION: float = 1.50
const COOLDOWN_CORRECCION: float = 6.00
const FACTOR_RADIO_ARO_ANCHO_MANO: float = 0.24
const FACTOR_OFFSET_PALMA_ANCHO_MANO: float = 0.30
const FACTOR_OFFSET_DORSO_ANCHO_MANO: float = 0.32
const FACTOR_INDICE_EXTENDIDO_MIN: float = 0.015
const MARGEN_LADO_LANA: float = 0.006
# Cruces de la lana por el plano de la mano (se miden en separaciones entre dedos, valen para manos pequeñas y grandes)
const TOL_HUECO_DEDOS: float = 0.70
const ALTURA_EXTRA_CRUCE: float = 0.060
const ALCANCE_FRENTE_MANO: float = 0.90
const MOSTRAR_DEBUG_NORMAL_PALMA: bool = false

# Agarre real del ganchillo (mano derecha, Postura Fase 1)
const Y_ZONA_PLANA: float = -0.020
const DIST_TOMAR_ZONA_PLANA: float = 0.060
const DIST_PELLIZCO_CERRADO: float = 0.055
const DIST_DEDO_MEDIO_MANGO: float = 0.045
const PUNTA_IZQUIERDA_MIN: float = 0.35
const ALTURA_GANCHILLO_LEVANTADO: float = 0.850
# Pasos guiados: 1 parte plana, 2 dedo medio, 3 punta a la izquierda, 4 mantener. Cada uno espera a que termine la voz.
const TIEMPOS_PASO_AGARRE: Array[float] = [1.0, 1.5, 1.5, 3.0]
const ESPERA_MAXIMA_VOZ: float = 8.0
# Mientras acomoda los dedos puede abrir más la pinza sin que se le caiga.
const UMBRAL_ABRIR_APRENDIENDO: float = 0.110
const TIEMPO_VOLVER_A_MESA: float = 5.0
# Palma derecha hacia abajo = cuchillo. Dos umbrales para que no cambie de estilo por temblor.
const PALMA_ABAJO_CUCHILLO: float = 0.60
const PALMA_ABAJO_LAPIZ: float = 0.40

const COLOR_GANCHILLO_NORMAL: Color = Color(1.0, 1.0, 1.0, 1.0)
const COLOR_GANCHILLO_CERCA: Color = Color(1.0, 1.0, 1.0, 1.0)
const COLOR_AGARRADO: Color = Color(0.65, 1.0, 0.75, 1.0)
const PALETA_LANAS: Array = [
	{"nombre": "Lila", "color": Color(0.72156864, 0.6431373, 0.8627451, 1.0)},
	{"nombre": "Celeste", "color": Color(0.45, 0.82, 0.98, 1.0)},
	{"nombre": "Coral", "color": Color(0.98, 0.56, 0.58, 1.0)},
	{"nombre": "Menta", "color": Color(0.46, 0.88, 0.72, 1.0)},
]

var mano_izq: Dictionary = {}
var mano_der: Dictionary = {}
var material_ovillo: StandardMaterial3D
var material_ganchillo: StandardMaterial3D
var color_ovillo_actual: Color = Color(0.72156864, 0.6431373, 0.8627451, 1.0)

var leccion_activa: LeccionActiva = LeccionActiva.POSTURA
var paso_postura: PasoPostura = PasoPostura.ENHEBRAR_DEDOS
var paso_actual: PasoLeccion = PasoLeccion.ESTIRAR_HILO
var paso_cadeneta: PasoCadeneta = PasoCadeneta.TOMAR_LAZADA
var paso_punto_bajo: PasoPuntoBajo = PasoPuntoBajo.ENTRAR_ESLABON
var pos_inicio_jalon_cadeneta: Vector3 = Vector3.ZERO
var pos_inicio_jalon_pb: Vector3 = Vector3.ZERO
var dist_tiron_base: float = -1.0
var tiempo_anim: float = 0.0
var tiempo_demo: float = 0.0
var tiempo_postura_estable: float = 0.0
var tiempo_transicion_postura: float = -1.0
var tiempo_transicion_cadeneta: float = -1.0
var tiempo_transicion_pb: float = -1.0
var modo_demo: bool = false
var mostrando_resumen: bool = false
var mostrando_transicion: bool = false
var siguiente_leccion_transicion: LeccionActiva = LeccionActiva.NUDO_DESLIZADO
var estrellas_ultima_etapa: int = 3
var tiempo_auto_continuar: float = 0.0
var cooldown_boton: float = 0.0
var cooldown_paso_crochet: float = 0.0
var alerta_correccion: String = ""
var tiempo_alerta_correccion: float = 0.0
var cooldown_alerta_sonido: float = 0.0
var tiempo_celebracion: float = 0.0
var enhebrado_menique_ok: bool = false
var enhebrado_anular_ok: bool = false
var enhebrado_indice_ok: bool = false
var prepara_mano_ok: bool = false
var pinza_tejido_ok: bool = false
var paso_agarre: int = 0
var agarre_va_bien: bool = false
var tiempo_en_paso_agarre: float = 0.0
var tiempo_fallo_agarre: float = 0.0
var agarre_cuchillo: bool = false
var mezcla_cuchillo: float = 0.0
var zona_plana_visual: MeshInstance3D
var lista_agarre: Array[Label3D] = []
var puntos_dedo_medio: Array[MeshInstance3D] = []
var p1_visto_dorso: bool = false
var p2_visto_anular: bool = false
var p3_fase_dorso: bool = false
var p3_fase_detras: bool = false
var lana_lado: int = 0
var lana_pos_lado: Vector3 = Vector3.ZERO
var tiempo_tracking_perdido_izq: float = 0.0
var tiempo_tracking_perdido_der: float = 0.0
var pos_aro_1_compartida: Vector3 = Vector3.ZERO
var pos_aro_2_compartida: Vector3 = Vector3.ZERO
var pos_aro_3_compartida: Vector3 = Vector3.ZERO
var _debug_normal_linea: MeshInstance3D
var _debug_palma_label: Label3D
var tiempo_error_activo: float = 0.0
var error_actual_postura: String = ""
var cooldown_correccion_postura: float = 0.0
var fase_ganchillo_postura_ok: bool = false
var altura_enganche_izq: float = -1.0
var voz_es_id: String = ""
var ultimo_texto_hablado: String = ""
var tiempo_anim_ovillin: float = 0.0
var _tiempo_ui: float = 0.0

var tf_inicial_ovillo: Transform3D = Transform3D.IDENTITY
var tf_inicial_ganchillo: Transform3D = Transform3D.IDENTITY

var sonido_xr: AudioStreamPlayer
var progreso_xr
var titulo_ui: Label3D
var estado_progreso_ui: Label3D
var borde_tablero: MeshInstance3D
var panel_manos: Node3D
var borde_manos: MeshInstance3D
var mensaje_manos: Label3D
var panel_transicion: Node3D
var titulo_transicion: Label3D
var texto_transicion: Label3D
var boton_continuar_xr: MeshInstance3D
var barra_relleno: MeshInstance3D
var aro_guia: MeshInstance3D
var punto_guia_animado: MeshInstance3D
var trayectoria_nodos: Array[MeshInstance3D] = []
var anillo_guiahilo: Node3D
var material_anillo_guiahilo: StandardMaterial3D
var boton_demo_xr: MeshInstance3D
var etiqueta_demo_xr: Label3D
var boton_reiniciar_xr: MeshInstance3D
var boton_resumen_xr: MeshInstance3D
var boton_pausa_xr: MeshInstance3D
var etiqueta_pausa_xr: Label3D
var boton_repetir_voz_xr: MeshInstance3D
var en_pausa: bool = false
var boton_postura_xr: MeshInstance3D
var boton_nudo_xr: MeshInstance3D
var boton_cadeneta_xr: MeshInstance3D
var boton_pb_xr: MeshInstance3D
var boton_hilera_xr: MeshInstance3D
var modo_reto_hilera: bool = false
var siguiente_es_reto_hilera: bool = false
var botones_color_xr: Array[MeshInstance3D] = []
var pieza_recompensa: Node3D
var celebracion_raiz: Node3D
var datos_celebracion: Array = []
var ovillin_raiz: Node3D
var ovillin_brazo_izq: MeshInstance3D
var ovillin_brazo_der: MeshInstance3D
var ovillin_globo: Label3D
var aro_enhebrado_1: MeshInstance3D
var aro_enhebrado_2: MeshInstance3D
var aro_enhebrado_3: MeshInstance3D
var bandeja_recompensas: Node3D
var trofeos_etapa: Dictionary = {}
var etiqueta_objetivo_3d: Label3D
var pausa_post_enganche: float = 0.0
var reproductor_voz_ovillin: AudioStreamPlayer
var voces_ovillin: Dictionary = {}
var ultimo_clip_ovillin: String = ""
var aviso_repeticion_dicho: bool = false
var reproduciendo_bienvenida: bool = false
var tiempo_en_paso_nudo: float = 0.0
var tiempo_nudo_bien: float = 0.0
var tiempo_sin_ganchillo_nudo: float = 0.0
var nudo_va_bien: bool = false
var cruce_sujeto: bool = false
var salio_por_dentro: bool = false
var punta_nudo_previa: Vector3 = Vector3.ZERO
var en_inicio: bool = true
var panel_inicio: Node3D
var etiqueta_participante: Label3D
var botones_inicio: Dictionary = {}
var ajuste_vista: Vector3 = Vector3.ZERO
var pos_origen_inicial: Vector3 = Vector3.ZERO
var panel_botones: Node3D
var boton_inicio_xr: MeshInstance3D
var boton_salir_transicion_xr: MeshInstance3D
var boton_demo_atras_xr: MeshInstance3D
var boton_demo_siguiente_xr: MeshInstance3D
var demo_parte: int = -1
var aviso_mano: String = ""
var tiempo_mano_perdida: Dictionary = {"izq": 0.0, "der": 0.0}
var menu_abierto: bool = false
var tiempo_menu: float = 0.0
var boton_menu_xr: MeshInstance3D
var tablero_raiz: Node3D
var barra_raiz: Node3D
var esperando_soltar_boton: bool = false
var punto_toque_boton: Vector3 = Vector3.ZERO
const DISTANCIA_SOLTAR_BOTON: float = 0.11
var panel_lecciones: Node3D
var panel_colores: Node3D
var base_panel_botones: MeshInstance3D
var mallas_panel_botones: Array = []
var globo_raiz: Node3D
var fondo_globo: MeshInstance3D
var ovillin_titulo: Label3D
var globo_hebra: MeshInstance3D
var globo_bolita: MeshInstance3D
var avance_globo: float = 0.0
var tiempo_salto: float = 0.0
var tiempo_chispas: float = 0.0
var centro_chispas: Vector3 = Vector3.ZERO
var chispas: Array[MeshInstance3D] = []
var puntos_camino: Array[MeshInstance3D] = []
var zona_premios: Node3D
var demo_manos: Node3D
var guia_manos: Node3D
var clave_guia: String = ""
var tiempo_en_guia: float = 0.0
var paso_agarre_tejer: int = 0
var lazada_vista_debajo: bool = false
var lazada_lado_min: float = 0.0
var tiempo_punta_alta: float = 0.0
var tiempo_lazada_encima: float = 0.0
var progreso_vuelta: float = 0.0
var puno_visto_abierto: bool = false
var indice_visto_debajo: bool = false
var agarre_firme: bool = false
var tiempo_sin_agarre: float = 0.0
var fase_hebra: int = 0                     # 0: pasar el gancho por detrás, 1: jalar, 3: atrapada
var fase_hebra_texto: int = 0
var fondo_gancho: float = 0.0
var izq_se_abrio: bool = false
var hebras_tomadas: bool = false
var ajuste_guardado: float = 0.0
var puntos_guia_nudo: Array[MeshInstance3D] = []
var tiempo_confirmacion_paso: float = 0.0
var tiempo_enhebrado_dedo: float = 0.0
var cooldown_enhebrado_dedo: float = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if progreso_xr and (not progreso_xr.pasos_detalle.is_empty() or progreso_xr.tiempo_total_sesion >= 10.0):
			progreso_xr.guardar_sesion_en_historial(false)


func _ready() -> void:
	# Ejecutar después de XRNode3D y XRHandModifier3D para usar la pose más reciente.
	process_priority = 10

	xr_interface = XRServer.find_interface("OpenXR")

	if xr_interface and xr_interface.is_initialized():
		get_viewport().use_xr = true
		print("Crochet RV: OpenXR iniciado correctamente.")
	else:
		print("Crochet RV: OpenXR no está disponible.")

	if ovillo:
		tf_inicial_ovillo = ovillo.transform
	if ganchillo:
		tf_inicial_ganchillo = ganchillo.transform

	MaterialesVisualesXR.aplicar_apariencia_ovillo(ovillo)
	MaterialesVisualesXR.aplicar_apariencia_ganchillo(ganchillo)

	if ovillo and ovillo.material_override is StandardMaterial3D:
		material_ovillo = ovillo.material_override as StandardMaterial3D
	if ganchillo and ganchillo.material_override is StandardMaterial3D:
		material_ganchillo = ganchillo.material_override as StandardMaterial3D

	pos_origen_inicial = xr_origin.position
	mano_izq = _crear_estado_mano("izq", &"/user/hand_tracker/left", seguimiento_izquierdo, detector_mano_izq, "ovillo")
	mano_der = _crear_estado_mano("der", &"/user/hand_tracker/right", seguimiento_derecho, null, "ganchillo")

	sonido_xr = SonidoXR.new()
	add_child(sonido_xr)

	reproductor_voz_ovillin = AudioStreamPlayer.new()
	reproductor_voz_ovillin.volume_db = 2.0
	add_child(reproductor_voz_ovillin)
	_cargar_voces_ovillin()

	progreso_xr = ProgresoXR.new()

	var voces_es: PackedStringArray = DisplayServer.tts_get_voices_for_language("es")
	if not voces_es.is_empty():
		voz_es_id = voces_es[0]
	else:
		for voz in DisplayServer.tts_get_voices():
			if str(voz.get("language", "")).to_lower().begins_with("es"):
				voz_es_id = str(voz.get("id", ""))
				break

	_crear_elementos_ui_3d()
	_crear_guia_visual_postura()
	_actualizar_ui_paso()
	reproduciendo_bienvenida = true
	_reproducir_clip_ovillin(
		"bienvenida",
		"¡Hola! Bienvenido a Crochet RV. Soy Ovillín, tu guía virtual. Aprenderás postura, nudo deslizado, cadeneta, punto bajo y tu primera hilera completa."
	)


func _process(delta: float) -> void:
	if not (mensaje and xr_origin and ovillo and ganchillo):
		return

	tiempo_anim += delta
	if cooldown_boton > 0.0:
		cooldown_boton = maxf(0.0, cooldown_boton - delta)
	if cooldown_alerta_sonido > 0.0:
		cooldown_alerta_sonido = maxf(0.0, cooldown_alerta_sonido - delta)
	if tiempo_alerta_correccion > 0.0:
		tiempo_alerta_correccion = maxf(0.0, tiempo_alerta_correccion - delta)
		if tiempo_alerta_correccion <= 0.0:
			alerta_correccion = ""
			_actualizar_color_borde_tablero()

	_actualizar_mano(mano_izq, mano_der, delta)
	_actualizar_mano(mano_der, mano_izq, delta)
	_vigilar_manos(delta)
	_evaluar_botones_3d()
	if progreso_xr:
		progreso_xr.medir_fluidez(delta)

	if demo_manos and not modo_demo:
		demo_manos.ocultar()
	if en_pausa or en_inicio:
		pass
	elif modo_demo:
		_actualizar_modo_demo(delta)
	elif mostrando_transicion:
		if leccion_activa == LeccionActiva.POSTURA:
			_enhebrar_lana_en_mano()
		tiempo_auto_continuar -= delta
		if tiempo_auto_continuar <= 0.0:
			_confirmar_transicion_nivel()
	elif not mostrando_resumen:
		if hilo_xr:
			if leccion_activa in [LeccionActiva.CADENETA, LeccionActiva.PUNTO_BAJO]:
				if not _leccion_esta_completada():
					_llevar_lana_en_mano_izq(delta)
			else:
				hilo_xr.soltar_agarre_tejer()

		if progreso_xr and not _leccion_esta_completada():
			progreso_xr.acumular_tiempo(delta)
		_evaluar_paso_leccion(delta)
		_animar_guias_movimiento()
		_actualizar_colores()
		_actualizar_barra_progreso()

	if tiempo_celebracion > 0.0:
		_actualizar_celebracion(delta)
	if pieza_recompensa and pieza_recompensa.visible:
		pieza_recompensa.rotation.y += delta * 0.55
	_actualizar_anillo_guiahilo()
	_actualizar_ovillin(delta)
	_actualizar_guia_visual_postura()
	_actualizar_ventana_guia(delta)
	_actualizar_enfoque(delta)

	_tiempo_ui += delta
	if _tiempo_ui >= 0.20:
		_tiempo_ui = 0.0
		_actualizar_estado_progreso_ui()
		_actualizar_mensaje_general()


func _crear_estado_mano(
	lado: String,
	tracker_id: StringName,
	seguimiento: XRNode3D,
	respaldo: Node3D,
	objeto_principal: String
) -> Dictionary:
	return {
		"lado": lado,
		"tracker_id": tracker_id,
		"tracker": XRServer.get_tracker(tracker_id) as XRHandTracker,
		"seguimiento": seguimiento,
		"respaldo": respaldo,
		"objeto_principal": objeto_principal,
		"agarrando": "",
		"cerca_de": "",
		"ultimo_punto": Vector3.ZERO,
		"punta_indice": Vector3.ZERO,
		"indice_proximal": Vector3.ZERO,
		"indice_medio": Vector3.ZERO,
		"eje_indice": Vector3.FORWARD,
		"anular_punta": Vector3.ZERO,
		"palma": Vector3.ZERO,
		"muneca": Vector3.ZERO,
		"indice_prox": Vector3.ZERO,
		"indice_inter": Vector3.ZERO,
		"indice_tip": Vector3.ZERO,
		"medio_prox": Vector3.ZERO,
		"medio_inter": Vector3.ZERO,
		"medio_tip": Vector3.ZERO,
		"anular_prox": Vector3.ZERO,
		"anular_inter": Vector3.ZERO,
		"anular_tip": Vector3.ZERO,
		"menique_prox": Vector3.ZERO,
		"menique_inter": Vector3.ZERO,
		"menique_tip": Vector3.ZERO,
		"normal_palma": Vector3.BACK,
		"disponible": false,
		"tiempo_sin_pinza": 0.0,
		"tiempo_sin_tracking": 0.0,
		"cooldown_soltar": 0.0,
		"offset_pos": Vector3.ZERO,
		"offset_transform": Transform3D.IDENTITY,
	}


func _crear_elementos_ui_3d() -> void:
	if estacion == null:
		return

	_crear_ambientacion_taller()

	# Pizarra superior a altura ergonómica sin solaparse con el globo de Ovillín.
	tablero_raiz = Node3D.new()
	tablero_raiz.position = Vector3(0.0, 1.49, -1.72)
	estacion.add_child(tablero_raiz)

	var mat_tablero := StandardMaterial3D.new()
	mat_tablero.albedo_color = Color(0.30, 0.22, 0.44, 1.0)
	mat_tablero.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var malla_tablero := MaterialesVisualesXR.crear_panel_redondeado(Vector3(1.54, 0.62, 0.016), 0.05)
	var fondo_tablero := MeshInstance3D.new()
	fondo_tablero.mesh = malla_tablero
	fondo_tablero.material_override = mat_tablero
	tablero_raiz.add_child(fondo_tablero)

	var mat_borde := StandardMaterial3D.new()
	mat_borde.albedo_color = Color(0.55, 0.45, 0.85, 1.0)
	mat_borde.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var malla_borde := BoxMesh.new()
	malla_borde.size = Vector3(1.40, 0.010, 0.018)
	borde_tablero = MeshInstance3D.new()
	borde_tablero.mesh = malla_borde
	borde_tablero.material_override = mat_borde
	borde_tablero.position = Vector3(0.0, 0.200, 0.004)
	tablero_raiz.add_child(borde_tablero)

	var mat_div := StandardMaterial3D.new()
	mat_div.albedo_color = Color(0.24, 0.26, 0.36, 1.0)
	mat_div.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var malla_div := BoxMesh.new()
	malla_div.size = Vector3(1.40, 0.004, 0.004)
	var divisor := MeshInstance3D.new()
	divisor.mesh = malla_div
	divisor.material_override = mat_div
	divisor.position = Vector3(0.0, 0.200, 0.010)
	tablero_raiz.add_child(divisor)

	titulo_ui = Label3D.new()
	titulo_ui.text = "CROCHET RV  •  Etapa 0/3: Postura"
	titulo_ui.position = Vector3(0.0, 0.244, 0.014)
	titulo_ui.font_size = 26
	titulo_ui.pixel_size = 0.0017
	titulo_ui.modulate = Color(0.84, 0.78, 1.0, 1.0)
	titulo_ui.outline_size = 4
	tablero_raiz.add_child(titulo_ui)

	if mensaje:
		mensaje.position = Vector3(0.0, 1.485, -1.70)
		mensaje.font_size = 23
		mensaje.pixel_size = 0.00165
		mensaje.outline_size = 5
		mensaje.line_spacing = 4.0
		mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mensaje.width = 760.0

	barra_raiz = Node3D.new()
	barra_raiz.position = Vector3(0.0, 1.355, -1.68)
	estacion.add_child(barra_raiz)

	var mat_fondo := StandardMaterial3D.new()
	mat_fondo.albedo_color = Color(0.18, 0.19, 0.25, 1.0)
	mat_fondo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var malla_fondo := BoxMesh.new()
	malla_fondo.size = Vector3(ANCHO_BARRA_PROGRESO, 0.024, 0.010)

	var barra_fondo := MeshInstance3D.new()
	barra_fondo.mesh = malla_fondo
	barra_fondo.material_override = mat_fondo
	barra_raiz.add_child(barra_fondo)

	var mat_relleno := StandardMaterial3D.new()
	mat_relleno.albedo_color = Color(0.45, 0.88, 0.60, 1.0)
	mat_relleno.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var malla_relleno := BoxMesh.new()
	malla_relleno.size = Vector3(ANCHO_BARRA_PROGRESO, 0.020, 0.014)

	barra_relleno = MeshInstance3D.new()
	barra_relleno.mesh = malla_relleno
	barra_relleno.material_override = mat_relleno
	barra_raiz.add_child(barra_relleno)

	estado_progreso_ui = Label3D.new()
	estado_progreso_ui.text = "Estrellas: 0/15 ★   •   Sin errores   •   Tiempo: 0:00"
	estado_progreso_ui.position = Vector3(0.0, -0.040, 0.012)
	estado_progreso_ui.font_size = 22
	estado_progreso_ui.pixel_size = 0.0015
	estado_progreso_ui.modulate = Color(0.82, 0.90, 0.98, 1.0)
	estado_progreso_ui.outline_size = 4
	barra_raiz.add_child(estado_progreso_ui)

	# Panel compacto bajo la pizarra para leer el paso actual sin cruzarse con la zona de manos.
	panel_manos = Node3D.new()
	panel_manos.position = Vector3(0.0, 1.245, -1.68)
	panel_manos.rotation = Vector3(-0.10, 0.0, 0.0)
	panel_manos.visible = false
	estacion.add_child(panel_manos)

	var mat_manos_bg := StandardMaterial3D.new()
	mat_manos_bg.albedo_color = Color(0.09, 0.11, 0.17, 0.94)
	mat_manos_bg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_manos_bg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var malla_manos_bg := BoxMesh.new()
	malla_manos_bg.size = Vector3(0.56, 0.095, 0.012)
	var fondo_manos := MeshInstance3D.new()
	fondo_manos.mesh = malla_manos_bg
	fondo_manos.material_override = mat_manos_bg
	panel_manos.add_child(fondo_manos)

	var mat_borde_manos := StandardMaterial3D.new()
	mat_borde_manos.albedo_color = Color(0.32, 0.72, 0.98, 1.0)
	mat_borde_manos.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var malla_borde_manos := BoxMesh.new()
	malla_borde_manos.size = Vector3(0.56, 0.010, 0.014)
	borde_manos = MeshInstance3D.new()
	borde_manos.mesh = malla_borde_manos
	borde_manos.material_override = mat_borde_manos
	borde_manos.position = Vector3(0.0, 0.044, 0.002)
	panel_manos.add_child(borde_manos)

	mensaje_manos = Label3D.new()
	mensaje_manos.text = "Postura inicial"
	mensaje_manos.position = Vector3(0.0, -0.004, 0.012)
	mensaje_manos.font_size = 22
	mensaje_manos.pixel_size = 0.00145
	mensaje_manos.outline_size = 5
	mensaje_manos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mensaje_manos.width = 400.0
	panel_manos.add_child(mensaje_manos)

	# Tarjeta ilustrativa de transición entre niveles.
	panel_transicion = Node3D.new()
	panel_transicion.position = Vector3(0.0, 1.24, -1.48)
	panel_transicion.visible = false
	estacion.add_child(panel_transicion)

	var mat_trans := StandardMaterial3D.new()
	mat_trans.albedo_color = Color(0.36, 0.26, 0.54, 1.0)
	mat_trans.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var malla_trans := MaterialesVisualesXR.crear_panel_redondeado(Vector3(0.76, 0.42, 0.016), 0.04)
	var fondo_trans := MeshInstance3D.new()
	fondo_trans.mesh = malla_trans
	fondo_trans.material_override = mat_trans
	panel_transicion.add_child(fondo_trans)

	titulo_transicion = Label3D.new()
	titulo_transicion.text = "¡Etapa completada! ★★★"
	titulo_transicion.position = Vector3(0.0, 0.165, 0.014)
	titulo_transicion.font_size = 26
	titulo_transicion.pixel_size = 0.00155
	titulo_transicion.modulate = Color(1.0, 0.88, 0.38, 1.0)
	titulo_transicion.outline_size = 5
	panel_transicion.add_child(titulo_transicion)

	texto_transicion = Label3D.new()
	texto_transicion.text = ""
	texto_transicion.position = Vector3(0.0, 0.025, 0.014)
	texto_transicion.font_size = 20
	texto_transicion.pixel_size = 0.00138
	texto_transicion.outline_size = 4
	texto_transicion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_transicion.width = 490.0
	panel_transicion.add_child(texto_transicion)

	boton_continuar_xr = _crear_boton_3d(panel_transicion, "Continuar →", Vector3(0.11, -0.145, 0.014), Color(0.20, 0.72, 0.48, 1.0), 0.24, 0.064)
	boton_salir_transicion_xr = _crear_boton_3d(panel_transicion, "Inicio", Vector3(-0.16, -0.145, 0.014), Color(0.38, 0.42, 0.52, 1.0), 0.18, 0.064)

	# Aro guía fino y discreto que señala el bucle o la zona de lazada.
	var mat_aro := StandardMaterial3D.new()
	mat_aro.albedo_color = Color(0.08, 0.62, 1.0, 0.78)
	mat_aro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_aro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var torus_aro := TorusMesh.new()
	torus_aro.inner_radius = 0.024
	torus_aro.outer_radius = 0.030
	torus_aro.rings = 24
	torus_aro.ring_segments = 10

	aro_guia = MeshInstance3D.new()
	aro_guia.mesh = torus_aro
	aro_guia.material_override = mat_aro
	aro_guia.visible = false
	estacion.add_child(aro_guia)

	# Punto fantasma animado que demuestra hacia dónde mover la mano o el ganchillo.
	var mat_punto := StandardMaterial3D.new()
	mat_punto.albedo_color = Color(1.0, 0.88, 0.40, 0.75)
	mat_punto.emission_enabled = true
	mat_punto.emission = Color(1.0, 0.78, 0.25, 1.0)
	mat_punto.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var esfera_punto := SphereMesh.new()
	esfera_punto.radius = 0.016
	esfera_punto.height = 0.032

	punto_guia_animado = MeshInstance3D.new()
	punto_guia_animado.mesh = esfera_punto
	punto_guia_animado.material_override = mat_punto
	punto_guia_animado.visible = false
	estacion.add_child(punto_guia_animado)

	# Cinta direccional 3D (puntos progresivos que muestran el recorrido exacto y se iluminan al avanzar).
	trayectoria_nodos.clear()
	for idx_t in range(9):
		var mat_t := StandardMaterial3D.new()
		mat_t.albedo_color = Color(0.22, 0.78, 1.0, 0.85)
		mat_t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var esf_t := SphereMesh.new()
		var rad_t: float = 0.0085 if idx_t == 8 else 0.0052
		esf_t.radius = rad_t
		esf_t.height = rad_t * 2.0
		var nodo_t := MeshInstance3D.new()
		nodo_t.mesh = esf_t
		nodo_t.material_override = mat_t
		nodo_t.visible = false
		estacion.add_child(nodo_t)
		_poner_borde_blanco(nodo_t, rad_t)
		trayectoria_nodos.append(nodo_t)

	# Consola ergonómica en la esquina delantera derecha (más grande y cercana para niños).
	panel_botones = Node3D.new()
	panel_botones.position = Vector3(0.45, 0.87, -1.32)
	panel_botones.rotation = Vector3(-0.52, -0.24, 0.0)
	panel_botones.scale = Vector3(0.82, 0.82, 0.82)
	estacion.add_child(panel_botones)

	var mat_base_panel := StandardMaterial3D.new()
	mat_base_panel.albedo_color = Color(1.0, 0.96, 0.89, 1.0)
	mat_base_panel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var malla_base_panel := MaterialesVisualesXR.crear_panel_redondeado(Vector3(0.56, 0.195, 0.014), 0.03)
	var base_panel := MeshInstance3D.new()
	base_panel.mesh = malla_base_panel
	base_panel.material_override = mat_base_panel
	base_panel.position = Vector3(0.0, -0.036, -0.010)
	panel_botones.add_child(base_panel)
	base_panel_botones = base_panel
	mallas_panel_botones = [malla_base_panel, MaterialesVisualesXR.crear_panel_redondeado(Vector3(0.38, 0.098, 0.014), 0.030), MaterialesVisualesXR.crear_panel_redondeado(Vector3(0.38, 0.195, 0.014), 0.030)]

	boton_demo_xr = _crear_boton_3d(panel_botones, "Ver Demo", Vector3(-0.178, 0.008, 0.004), Color(0.82, 0.56, 0.18, 1.0), 0.158)
	boton_reiniciar_xr = _crear_boton_3d(panel_botones, "Reiniciar", Vector3(0.0, 0.008, 0.004), Color(0.25, 0.54, 0.82, 1.0), 0.158)
	boton_resumen_xr = _crear_boton_3d(panel_botones, "Resumen", Vector3(0.178, 0.008, 0.004), Color(0.58, 0.36, 0.78, 1.0), 0.158)
	etiqueta_demo_xr = boton_demo_xr.get_child(0) as Label3D
	boton_demo_atras_xr = _crear_boton_3d(panel_botones, "← Anterior", Vector3(-0.089, -0.078, 0.004), Color(0.25, 0.54, 0.82, 1.0), 0.158)
	boton_demo_siguiente_xr = _crear_boton_3d(panel_botones, "Siguiente →", Vector3(0.089, -0.078, 0.004), Color(0.25, 0.54, 0.82, 1.0), 0.158)

	boton_pausa_xr = _crear_boton_3d(panel_botones, "Pausa", Vector3(-0.178, -0.078, 0.004), Color(0.24, 0.62, 0.56, 1.0), 0.158)
	etiqueta_pausa_xr = boton_pausa_xr.get_child(0) as Label3D
	boton_repetir_voz_xr = _crear_boton_3d(panel_botones, "Repetir voz", Vector3(0.0, -0.078, 0.004), Color(0.76, 0.44, 0.24, 1.0), 0.158)
	boton_menu_xr = _crear_boton_3d(panel_botones, "Menú", Vector3(0.178, -0.078, 0.004), Color(0.38, 0.42, 0.52, 1.0), 0.158)

	# Selector de etapas en la esquina delantera izquierda (más grande y cercano para niños).
	panel_lecciones = Node3D.new()
	panel_lecciones.position = Vector3(-0.45, 0.87, -1.32)
	panel_lecciones.rotation = Vector3(-0.52, 0.24, 0.0)
	panel_lecciones.scale = Vector3(0.82, 0.82, 0.82)
	estacion.add_child(panel_lecciones)

	var malla_base_lecc := MaterialesVisualesXR.crear_panel_redondeado(Vector3(0.46, 0.255, 0.014), 0.03)
	var base_lecc := MeshInstance3D.new()
	base_lecc.mesh = malla_base_lecc
	base_lecc.material_override = mat_base_panel
	base_lecc.position = Vector3(0.0, -0.028, -0.010)
	panel_lecciones.add_child(base_lecc)

	boton_postura_xr = _crear_boton_3d(panel_lecciones, "0. Postura", Vector3(-0.11, 0.052, 0.004), Color(0.26, 0.44, 0.72, 1.0))
	boton_nudo_xr = _crear_boton_3d(panel_lecciones, "1. Nudo", Vector3(0.11, 0.052, 0.004), Color(0.26, 0.44, 0.72, 1.0))
	boton_cadeneta_xr = _crear_boton_3d(panel_lecciones, "2. Cadeneta", Vector3(-0.11, -0.028, 0.004), Color(0.26, 0.44, 0.72, 1.0))
	boton_pb_xr = _crear_boton_3d(panel_lecciones, "3. P. Bajo", Vector3(0.11, -0.028, 0.004), Color(0.26, 0.44, 0.72, 1.0))
	boton_hilera_xr = _crear_boton_3d(panel_lecciones, "4. Reto", Vector3(-0.11, -0.108, 0.004), Color(0.72, 0.44, 0.16, 1.0))
	boton_inicio_xr = _crear_boton_3d(panel_lecciones, "Inicio", Vector3(0.11, -0.108, 0.004), Color(0.38, 0.42, 0.52, 1.0))

	# Selector compacto de color de lana elevado sobre el lateral izquierdo, dentro del campo visual.
	panel_colores = Node3D.new()
	panel_colores.position = Vector3(-0.50, 1.03, -1.44)
	panel_colores.rotation = Vector3(-0.20, 0.26, 0.0)
	panel_colores.scale = Vector3(0.72, 0.72, 0.72)
	estacion.add_child(panel_colores)

	var malla_base_col := MaterialesVisualesXR.crear_panel_redondeado(Vector3(0.26, 0.165, 0.014), 0.026)
	var base_col := MeshInstance3D.new()
	base_col.mesh = malla_base_col
	base_col.material_override = mat_base_panel
	base_col.position = Vector3(0.0, 0.0, -0.010)
	panel_colores.add_child(base_col)

	var titulo_col := Label3D.new()
	titulo_col.text = "Color lana"
	titulo_col.position = Vector3(0.0, 0.062, 0.010)
	titulo_col.font_size = 20
	titulo_col.pixel_size = 0.0011
	titulo_col.modulate = Color(0.36, 0.22, 0.58, 1.0)
	titulo_col.outline_size = 0
	panel_colores.add_child(titulo_col)

	botones_color_xr.clear()
	var offsets_col: Array[Vector3] = [
		Vector3(-0.058, 0.014, 0.004),
		Vector3(0.058, 0.014, 0.004),
		Vector3(-0.058, -0.046, 0.004),
		Vector3(0.058, -0.046, 0.004),
	]
	for idx_c in range(PALETA_LANAS.size()):
		var entrada: Dictionary = PALETA_LANAS[idx_c]
		var btn_c: MeshInstance3D = _crear_boton_3d(
			panel_colores,
			entrada["nombre"],
			offsets_col[idx_c],
			entrada["color"],
			0.105,
			0.046
		)
		botones_color_xr.append(btn_c)

	# La repisa y la pieza tejida solo aparecen al terminar una etapa o al abrir el menú.
	zona_premios = Node3D.new()
	estacion.add_child(zona_premios)

	# Mini pieza tejida 3D de recompensa al completar todas las etapas.
	pieza_recompensa = MaterialesVisualesXR.crear_pieza_recompensa(color_ovillo_actual)
	pieza_recompensa.position = Vector3(0.56, 0.815, -1.72)
	pieza_recompensa.visible = false
	zona_premios.add_child(pieza_recompensa)

	# Aros guía de enhebrado sobre la mano izquierda (meñique, anular e índice).
	aro_enhebrado_1 = _crear_aro_enhebrado(Color(0.24, 0.78, 1.0, 0.88), "1")
	aro_enhebrado_2 = _crear_aro_enhebrado(Color(1.0, 0.80, 0.25, 0.88), "2")
	aro_enhebrado_3 = _crear_aro_enhebrado(Color(0.28, 0.92, 0.86, 0.88), "3")

	_crear_anillo_guiahilo()
	_crear_mascota_ovillin()
	_crear_panel_inicio()
	_crear_bandeja_recompensas()
	_crear_celebracion()


func _crear_anillo_guiahilo() -> void:
	anillo_guiahilo = Node3D.new()
	anillo_guiahilo.visible = false
	estacion.add_child(anillo_guiahilo)

	material_anillo_guiahilo = StandardMaterial3D.new()
	material_anillo_guiahilo.albedo_color = Color(0.98, 0.80, 0.24, 1.0)
	material_anillo_guiahilo.metallic = 0.72
	material_anillo_guiahilo.roughness = 0.28
	material_anillo_guiahilo.emission_enabled = true
	material_anillo_guiahilo.emission = Color(0.65, 0.48, 0.10, 1.0) * 0.35

	# Aro que rodea POR FUERA el dedo índice izquierdo sin hundirse en la piel.
	var banda := MeshInstance3D.new()
	var tor_b := TorusMesh.new()
	tor_b.inner_radius = 0.0115
	tor_b.outer_radius = 0.0148
	tor_b.rings = 22
	tor_b.ring_segments = 8
	banda.mesh = tor_b
	banda.material_override = material_anillo_guiahilo
	banda.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	anillo_guiahilo.add_child(banda)

	# Pequeño ojal superior por donde corre visiblemente la hebra de lana.
	var ojal := MeshInstance3D.new()
	var tor_o := TorusMesh.new()
	tor_o.inner_radius = 0.0048
	tor_o.outer_radius = 0.0072
	tor_o.rings = 16
	tor_o.ring_segments = 8
	ojal.mesh = tor_o
	ojal.material_override = material_anillo_guiahilo
	ojal.position = Vector3(0.0, 0.018, 0.0)
	ojal.rotation = Vector3(0.0, 0.0, PI * 0.5)
	anillo_guiahilo.add_child(ojal)


func _actualizar_anillo_guiahilo() -> void:
	if anillo_guiahilo:
		anillo_guiahilo.visible = false
	return
	var mostrar: bool = (
		not modo_demo
		and not mostrando_resumen
		and not mostrando_transicion
		and mano_izq.get("disponible", false)
		and leccion_activa in [LeccionActiva.POSTURA, LeccionActiva.CADENETA, LeccionActiva.PUNTO_BAJO]
		and not _leccion_esta_completada()
	)
	anillo_guiahilo.visible = mostrar
	if not mostrar:
		return

	var pos_ind: Vector3 = mano_izq.get("punta_indice", Vector3.ZERO)
	var eje_ind: Vector3 = mano_izq.get("eje_indice", Vector3.FORWARD).normalized()
	anillo_guiahilo.global_position = pos_ind - eje_ind * 0.018
	var ref_up: Vector3 = Vector3.UP if absf(eje_ind.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
	var eje_x: Vector3 = ref_up.cross(eje_ind).normalized()
	var eje_y: Vector3 = eje_ind.cross(eje_x).normalized()
	anillo_guiahilo.global_transform.basis = Basis(eje_x, eje_y, eje_ind)

	if material_anillo_guiahilo:
		var enganchado: bool = (
			leccion_activa == LeccionActiva.PUNTO_BAJO
			or (leccion_activa == LeccionActiva.CADENETA and (paso_cadeneta != PasoCadeneta.ENHEBRAR_DEDOS or enhebrado_menique_ok))
			or (leccion_activa == LeccionActiva.POSTURA and enhebrado_menique_ok)
		)
		if enganchado:
			material_anillo_guiahilo.albedo_color = Color(0.28, 0.88, 0.58, 1.0)
			material_anillo_guiahilo.emission = Color(0.14, 0.45, 0.25, 1.0) * 0.35
		else:
			material_anillo_guiahilo.albedo_color = Color(0.98, 0.80, 0.24, 1.0)
			material_anillo_guiahilo.emission = Color(0.75, 0.55, 0.12, 1.0) * (0.45 + sin(tiempo_anim * 5.0) * 0.25)


func _actualizar_feedback_aro_enhebrado(aro: MeshInstance3D, color_base: Color, progreso: float, escala_base: float = 1.0) -> void:
	if not aro:
		return
	var p: float = clampf(progreso, 0.0, 1.0)
	var esc: float = escala_base * lerpf(1.0, 1.38, p)
	aro.scale = Vector3.ONE * esc
	if aro.material_override is StandardMaterial3D:
		var mat := aro.material_override as StandardMaterial3D
		var col_ok := Color(0.20, 0.95, 0.42, 0.98)
		var col := color_base.lerp(col_ok, p)
		mat.albedo_color = col
		mat.emission = col
		mat.emission_energy_multiplier = lerpf(0.8, 2.2, p)


func _crear_aro_enhebrado(color: Color, numero: String = "") -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var torus := TorusMesh.new()
	torus.inner_radius = 0.017
	torus.outer_radius = 0.024
	torus.rings = 18
	torus.ring_segments = 8
	var aro := MeshInstance3D.new()
	aro.mesh = torus
	aro.material_override = mat
	aro.visible = false
	if not numero.is_empty():
		var lbl := Label3D.new()
		lbl.name = "LabelAro"
		lbl.text = numero
		lbl.position = Vector3(0.0, 0.010, 0.0)
		lbl.font_size = 34
		lbl.pixel_size = 0.0007
		lbl.no_depth_test = true
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.modulate = Color(1.0, 1.0, 1.0, 1.0)
		lbl.outline_size = 6
		lbl.outline_modulate = Color(0.05, 0.08, 0.14, 1.0)
		aro.add_child(lbl)
	estacion.add_child(aro)
	return aro


func _actualizar_estado_aro(aro: MeshInstance3D, numero: String, estado: String, color_base: Color, radio: float) -> void:
	if not aro:
		return
	aro.visible = true
	var escala_radio: float = clampf(radio / 0.024, 0.55, 1.35)
	aro.scale = Vector3.ONE * escala_radio
	var mat := aro.material_override as StandardMaterial3D
	var lbl := aro.get_node_or_null("LabelAro") as Label3D
	if estado == "completado":
		if mat:
			var col_ok := Color(0.18, 0.95, 0.42, 0.95)
			mat.albedo_color = col_ok
			mat.emission = col_ok
			mat.emission_energy_multiplier = 1.8
		if lbl:
			lbl.text = "✓"
			lbl.modulate = Color(0.35, 1.0, 0.55, 1.0)
	elif estado == "activo":
		if mat:
			mat.albedo_color = Color(color_base.r, color_base.g, color_base.b, 0.96)
			mat.emission = color_base
			mat.emission_energy_multiplier = 1.6
		if lbl:
			lbl.text = numero
			lbl.modulate = Color(1.0, 1.0, 1.0, 1.0)
	else:
		# tenue (siguientes)
		if mat:
			mat.albedo_color = Color(color_base.r, color_base.g, color_base.b, 0.30)
			mat.emission = color_base
			mat.emission_energy_multiplier = 0.25
		if lbl:
			lbl.text = numero
			lbl.modulate = Color(0.85, 0.90, 0.95, 0.55)


func _registrar_error_postura(texto_error: String, delta: float) -> void:
	if texto_error.is_empty():
		error_actual_postura = ""
		tiempo_error_activo = 0.0
		return
	if error_actual_postura == texto_error:
		tiempo_error_activo += delta
	else:
		error_actual_postura = texto_error
		tiempo_error_activo = delta
	if tiempo_error_activo >= TIEMPO_ERROR_CORRECCION and cooldown_correccion_postura <= 0.0:
		if progreso_xr:
			var clave_error: String = "nudo_paso_%d" % (paso_actual + 1) if leccion_activa == LeccionActiva.NUDO_DESLIZADO else _resolver_clave_voz_ovillin(texto_error)
			progreso_xr.registrar_error(_etapa_clave(), clave_error if not clave_error.is_empty() else "otra")
		alerta_correccion = texto_error
		tiempo_alerta_correccion = 3.2
		cooldown_correccion_postura = COOLDOWN_CORRECCION
		ultimo_texto_hablado = ""
		ultimo_clip_ovillin = ""
		_hablar_ovillin(texto_error)


func _crear_mascota_ovillin() -> void:
	ovillin_raiz = Node3D.new()
	ovillin_raiz.position = Vector3(-0.32, ALTURA_OVILLIN, -1.62)
	ovillin_raiz.rotation = Vector3(0.0, 0.08, 0.0)
	estacion.add_child(ovillin_raiz)

	var cuerpo := MeshInstance3D.new()
	MaterialesVisualesXR.aplicar_apariencia_ovillo(cuerpo)
	if cuerpo.material_override is StandardMaterial3D:
		(cuerpo.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.76, 0.38, 1.0)
	cuerpo.scale = Vector3(0.68, 0.68, 0.68)
	ovillin_raiz.add_child(cuerpo)

	# Ojitos amigables y sonrisa sobre el ovillo
	var mat_ojo := StandardMaterial3D.new()
	mat_ojo.albedo_color = Color(0.08, 0.09, 0.14, 1.0)
	var esf_ojo := SphereMesh.new()
	esf_ojo.radius = 0.011
	esf_ojo.height = 0.022
	for sx in [-0.025, 0.025]:
		var ojo := MeshInstance3D.new()
		ojo.mesh = esf_ojo
		ojo.material_override = mat_ojo
		ojo.position = Vector3(sx, 0.018, 0.076)
		ovillin_raiz.add_child(ojo)

	var sonrisa := MeshInstance3D.new()
	var torus_sonrisa := TorusMesh.new()
	torus_sonrisa.inner_radius = 0.014
	torus_sonrisa.outer_radius = 0.018
	torus_sonrisa.rings = 14
	torus_sonrisa.ring_segments = 6
	sonrisa.mesh = torus_sonrisa
	sonrisa.material_override = mat_ojo
	sonrisa.position = Vector3(0.0, -0.008, 0.075)
	sonrisa.rotation = Vector3(1.57, 0.0, 0.0)
	sonrisa.scale = Vector3(1.0, 1.0, 0.5)
	ovillin_raiz.add_child(sonrisa)

	var mat_gorro := StandardMaterial3D.new()
	mat_gorro.albedo_color = Color(0.38, 0.84, 0.98, 1.0)
	var pompon := MeshInstance3D.new()
	var esf_pom := SphereMesh.new()
	esf_pom.radius = 0.022
	esf_pom.height = 0.044
	pompon.mesh = esf_pom
	pompon.material_override = mat_gorro
	pompon.position = Vector3(0.0, 0.078, 0.0)
	ovillin_raiz.add_child(pompon)

	var mat_brazo := StandardMaterial3D.new()
	mat_brazo.albedo_color = Color(0.95, 0.86, 0.98, 1.0)
	var cyl_b := CapsuleMesh.new()
	cyl_b.radius = 0.012
	cyl_b.height = 0.055
	ovillin_brazo_izq = MeshInstance3D.new()
	ovillin_brazo_izq.mesh = cyl_b
	ovillin_brazo_izq.material_override = mat_brazo
	ovillin_brazo_izq.position = Vector3(-0.078, -0.005, 0.015)
	ovillin_brazo_izq.rotation = Vector3(0.0, 0.0, 0.6)
	ovillin_raiz.add_child(ovillin_brazo_izq)

	ovillin_brazo_der = MeshInstance3D.new()
	ovillin_brazo_der.mesh = cyl_b
	ovillin_brazo_der.material_override = mat_brazo
	ovillin_brazo_der.position = Vector3(0.078, -0.005, 0.015)
	ovillin_brazo_der.rotation = Vector3(0.0, 0.0, -0.6)
	ovillin_raiz.add_child(ovillin_brazo_der)

	# Globo de diálogo: claro, redondo y con su piquito hacia Ovillín.
	var mat_globo := StandardMaterial3D.new()
	mat_globo.albedo_color = COLOR_GLOBO
	mat_globo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	globo_raiz = Node3D.new()
	globo_raiz.position.y = ALTURA_GLOBO - ALTURA_OVILLIN
	ovillin_raiz.add_child(globo_raiz)
	fondo_globo = MeshInstance3D.new()
	fondo_globo.mesh = MaterialesVisualesXR.crear_panel_redondeado(Vector3(0.62, 0.23, 0.010), 0.042)
	fondo_globo.material_override = mat_globo
	fondo_globo.position = Vector3(0.42, 0.03, -0.008)
	globo_raiz.add_child(fondo_globo)
	var malla_pico := PrismMesh.new()
	malla_pico.size = Vector3(0.050, 0.040, 0.008)
	var pico := MeshInstance3D.new()
	pico.mesh = malla_pico
	pico.material_override = mat_globo
	pico.position = Vector3(-0.322, 0.045, 0.0)
	pico.rotation.z = PI * 0.5
	fondo_globo.add_child(pico)

	ovillin_titulo = Label3D.new()
	ovillin_titulo.position = Vector3(0.42, 0.112, 0.004)
	ovillin_titulo.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	ovillin_titulo.font_size = 40
	ovillin_titulo.pixel_size = 0.00062
	ovillin_titulo.modulate = Color(0.50, 0.28, 0.74, 1.0)
	ovillin_titulo.outline_size = 0
	ovillin_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ovillin_titulo.width = 870.0
	globo_raiz.add_child(ovillin_titulo)

	ovillin_globo = Label3D.new()
	ovillin_globo.font_size = 48
	ovillin_globo.pixel_size = 0.00062
	ovillin_globo.modulate = Color(0.20, 0.15, 0.28, 1.0)
	ovillin_globo.outline_size = 0
	ovillin_globo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ovillin_globo.width = 870.0
	globo_raiz.add_child(ovillin_globo)

	# El avance es una hebra que se va tejiendo con una bolita en la punta.
	var mat_pista := StandardMaterial3D.new()
	mat_pista.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_pista.albedo_color = Color(0.88, 0.83, 0.78, 1.0)
	var pista := MeshInstance3D.new()
	pista.mesh = MaterialesVisualesXR.crear_panel_redondeado(Vector3(ANCHO_HEBRA_GLOBO, 0.007, 0.002), 0.0035)
	pista.material_override = mat_pista
	pista.position = Vector3(0.42, -0.066, 0.000)
	globo_raiz.add_child(pista)
	var mat_hebra := StandardMaterial3D.new()
	mat_hebra.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_hebra.albedo_color = Color(0.98, 0.58, 0.20, 1.0)
	globo_hebra = MeshInstance3D.new()
	globo_hebra.mesh = MaterialesVisualesXR.crear_panel_redondeado(Vector3(ANCHO_HEBRA_GLOBO, 0.009, 0.003), 0.0045)
	globo_hebra.material_override = mat_hebra
	globo_raiz.add_child(globo_hebra)
	var malla_bolita := SphereMesh.new()
	malla_bolita.radius = 0.011
	malla_bolita.height = 0.022
	globo_bolita = MeshInstance3D.new()
	globo_bolita.mesh = malla_bolita
	globo_bolita.material_override = mat_hebra
	globo_raiz.add_child(globo_bolita)
	_poner_texto_globo("¡Vamos paso a paso!")


func _poner_texto_globo(texto: String) -> void:
	# La primera línea es el nombre del paso; lo grande es lo que hay que hacer.
	var corte: int = texto.find("\n")
	ovillin_titulo.text = texto.substr(0, corte) if corte > 0 else ""
	ovillin_globo.text = texto.substr(corte + 1) if corte > 0 else texto
	ovillin_globo.position = Vector3(0.42, 0.012 if corte > 0 else 0.035, 0.004)
	ovillin_titulo.font_size = 40 if ovillin_titulo.text.length() <= 42 else 30
	var largo: int = ovillin_globo.text.length()
	ovillin_globo.font_size = 48 if largo <= 70 else (41 if largo <= 115 else 34)


func _actualizar_globo(delta: float) -> void:
	if fondo_globo == null:
		return
	var bien: bool = ovillin_globo.text.begins_with("✓")
	var mat := fondo_globo.material_override as StandardMaterial3D
	mat.albedo_color = mat.albedo_color.lerp(COLOR_GLOBO_AVISO if not aviso_mano.is_empty() else (COLOR_GLOBO_BIEN if bien else COLOR_GLOBO), clampf(delta * 8.0, 0.0, 1.0))
	avance_globo = lerpf(avance_globo, 0.0 if modo_demo else _calcular_progreso_actual(), clampf(delta * 5.0, 0.0, 1.0))
	globo_hebra.visible = avance_globo > 0.02
	globo_hebra.scale.x = maxf(avance_globo, 0.02)
	globo_hebra.position = Vector3(0.42 - ANCHO_HEBRA_GLOBO * 0.5 * (1.0 - avance_globo), -0.066, 0.002)
	globo_bolita.position = Vector3(0.42 + ANCHO_HEBRA_GLOBO * (avance_globo - 0.5), -0.066, 0.004)


func _festejar_paso() -> void:
	# Respuesta inmediata a un paso logrado: sonido, chispitas donde está trabajando y un saltito de Ovillín.
	if sonido_xr:
		sonido_xr.reproducir_paso()
	tiempo_salto = 0.7
	tiempo_chispas = DURACION_CHISPAS
	if mano_der.get("agarrando", "") == "ganchillo":
		centro_chispas = ganchillo.to_global(Vector3(0.0, Y_PUNTA_GANCHILLO, 0.0))
	elif mano_izq.get("disponible", false):
		centro_chispas = mano_izq["punta_indice"]
	else:
		centro_chispas = hilo_xr.obtener_punta_global()


func _actualizar_chispas(delta: float) -> void:
	if tiempo_chispas <= 0.0:
		return
	if chispas.is_empty():
		for i in range(8):
			var esfera := SphereMesh.new()
			esfera.radius = 0.0045
			esfera.height = 0.009
			esfera.radial_segments = 10
			esfera.rings = 5
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = [Color(1.0, 0.84, 0.30), Color(0.48, 0.90, 0.60), Color(0.98, 0.60, 0.72), Color(0.62, 0.52, 0.95)][i % 4]
			var chispa := MeshInstance3D.new()
			chispa.mesh = esfera
			chispa.material_override = mat
			add_child(chispa)
			chispas.append(chispa)
	tiempo_chispas = maxf(0.0, tiempo_chispas - delta)
	var t: float = 1.0 - tiempo_chispas / DURACION_CHISPAS
	for i in range(chispas.size()):
		var ang: float = TAU * float(i) / float(chispas.size())
		chispas[i].visible = tiempo_chispas > 0.0
		chispas[i].global_position = centro_chispas + Vector3(cos(ang), sin(ang) + 0.25, 0.0) * (0.015 + 0.055 * sqrt(t))
		chispas[i].scale = Vector3.ONE * maxf(0.05, sin(PI * minf(1.0, t + 0.15)))


func _actualizar_ovillin(delta: float) -> void:
	if ovillin_raiz == null:
		return
	tiempo_anim_ovillin += delta
	var rebote: float = 0.0
	var hablando: bool = (
		(reproductor_voz_ovillin != null and reproductor_voz_ovillin.playing)
		or ((not voz_es_id.is_empty()) and DisplayServer.tts_is_speaking())
	)
	if hablando:
		rebote = absf(sin(tiempo_anim_ovillin * 8.0)) * 0.016
	if tiempo_salto > 0.0:
		tiempo_salto = maxf(0.0, tiempo_salto - delta)
		rebote += absf(sin((0.7 - tiempo_salto) / 0.7 * TAU)) * 0.030
	ovillin_raiz.position.y = ALTURA_OVILLIN + rebote
	# El globo se queda quieto aunque Ovillín salte: así se lee bien.
	globo_raiz.position.y = ALTURA_GLOBO - ovillin_raiz.position.y
	_actualizar_globo(delta)
	_actualizar_chispas(delta)
	if ovillin_brazo_izq and ovillin_brazo_der:
		# Solo se mueve cuando habla; si no, distrae.
		var saludo: float = sin(tiempo_anim_ovillin * 7.5) * 0.35 if hablando else 0.0
		ovillin_brazo_izq.rotation.z = 0.65 + saludo
		ovillin_brazo_der.rotation.z = -0.65 - saludo

	if cooldown_boton <= 0.0 and _mano_cerca_de(ovillin_raiz as MeshInstance3D if ovillin_raiz is MeshInstance3D else null, 0.12):
		pass
	var toca_ovillin: bool = false
	for m in [mano_izq, mano_der]:
		if m.get("disponible", false) and m["ultimo_punto"].distance_to(ovillin_raiz.global_position) <= 0.12:
			toca_ovillin = true
	if toca_ovillin and cooldown_boton <= 0.0:
		cooldown_boton = 1.6
		tiempo_salto = 0.7
		if not ultimo_texto_hablado.is_empty():
			var repetir: String = ultimo_texto_hablado
			ultimo_texto_hablado = ""
			ultimo_clip_ovillin = ""
			_hablar_ovillin(repetir)


func _cargar_voces_ovillin() -> void:
	voces_ovillin.clear()
	for k in Contenidos.CLAVES_VOZ:
		var ruta: String = "res://assets/voz/%s.wav" % k
		if ResourceLoader.exists(ruta):
			var stream := ResourceLoader.load(ruta) as AudioStream
			if stream:
				voces_ovillin[k] = stream


func _resolver_clave_voz_ovillin(limpio: String) -> String:
	var t: String = limpio.to_lower()
	if t.contains("hola") and t.contains("ovill"):
		return "bienvenida"
	if t.contains("no veo tu mano izquierda"):
		return "aviso_mano_izq"
	if t.contains("no veo tu mano derecha"):
		return "aviso_mano_der"
	if t.contains("no veo tus manos"):
		return "aviso_manos"
	if t.contains("ganaste una recompensa"):
		return "recompensa"
	if t.contains("mira tu pieza 3d"):
		return "completado"
	if t.begins_with("demostración - "):
		return "demo_%s%d" % [{"postura": "p", "nudo": "n", "cadeneta": "c", "punto_bajo": "b"}[_leccion_demo()], _parte_demo() + 1]
	if t.contains("nudo: lana sobre el índice"):
		return "nudo_indice"
	if t.contains("nudo: da una vuelta"):
		return "nudo_vuelta"
	if t.contains("nudo: sujeta el cruce"):
		return "nudo_cruce"
	if t.contains("nudo: mete el ganchillo"):
		return "nudo_meter_lazo"
	if t.contains("nudo: pesca la hebra"):
		return "nudo_pesca"
	if t.contains("nudo: jala la hebra"):
		return "nudo_jala_pesca"
	if t.contains("nudo: toma las dos hebras"):
		return "nudo_toma_hebras"
	if t.contains("nudo: saca la hebra"):
		return "nudo_sacar_hebra"
	if t.contains("nudo: ajusta el nudo"):
		return "nudo_cierra"
	if t.contains("acerca la lana a la yema"):
		return "corr_n_yema"
	if t.contains("vuelve a tomar la punta de la lana"):
		return "corr_n_retoma"
	if t.contains("sigue dando la vuelta"):
		return "corr_n_sigue"
	if t.contains("junta pulgar e índice sobre el cruce"):
		return "corr_n_junta"
	if t.contains("pasa la punta por dentro del lazo"):
		return "corr_n_dentro"
	if t.contains("se escapó la hebra"):
		return "corr_n_se_escapo"
	if t.contains("ahora jala el ganchillo"):
		return "corr_n_jala_gancho"
	if t.contains("abre los dedos y suelta el lazo"):
		return "corr_n_abre"
	if t.contains("pellizca las dos hebras debajo"):
		return "corr_n_pellizca"
	if t.contains("jala las dos hebras hacia abajo"):
		return "corr_n_jala_hebras"
	if t.contains("pasa el gancho detrás de la hebra brillante"):
		return "corr_n_tras"
	if t.contains("sácala por dentro del lazo"):
		return "corr_n_saca_dentro"
	if t.contains("trae el ganchillo hacia ti"):
		return "corr_n_hacia_ti"
	if t.contains("no sueltes el cruce"):
		return "corr_n_no_sueltes"
	if t.contains("baja primero la punta"):
		return "corr_t_baja_punta"
	if t.contains("por detrás de la hebra, no por delante"):
		return "corr_t_detras"
	if t.contains("no sueltes el tejido"):
		return "corr_t_no_sueltes"
	if t.contains("agarre para tejer: toma el ganchillo"):
		return "tejer_gancho"
	if t.contains("agarre para tejer: cierra meñique"):
		return "tejer_puno"
	if t.contains("agarre para tejer: índice por debajo"):
		return "tejer_indice"
	if t.contains("agarre para tejer: pellizca el nudo"):
		return "tejer_pellizca_nudo"
	if t.contains("vuelve a tu agarre"):
		return "tejer_vuelve"
	if t.contains("sujeta el tejido"):
		return "tejer_sujeta"
	if t.contains("acerca tu mano izquierda abierta"):
		return "corr_t_acerca"
	if t.contains("cierra meñique y anular sobre la hebra"):
		return "corr_t_cierra"
	if t.contains("baja el índice y mételo"):
		return "corr_t_baja_indice"
	if t.contains("ahora levanta el índice con la hebra"):
		return "corr_t_levanta"
	if t.contains("acerca tu mano izquierda al nudo"):
		return "corr_t_al_nudo"
	if t.contains("usa el dedo medio, no"):
		return "corr_t_dedo_medio"
	if t.contains("junta el pulgar y el dedo medio"):
		return "corr_t_junta"
	if t.contains("estira el índice para tensar la hebra"):
		return "corr_t_estira"
	if t.contains("sujeta la lana con tres dedos"):
		return "postura_sosten"
	if t.contains("fase 1: dedo medio"):
		return "postura_gancho_medio"
	if t.contains("postura - fase 1") and t.contains("vuelve a tomarlo"):
		return "postura_gancho_retoma"
	if t.contains("fase 1: punta a la izquierda"):
		return "postura_gancho_punta"
	if t.contains("postura - fase 1") and t.contains("mantén el agarre"):
		return "postura_gancho_manten"
	if t.contains("tómalo de la parte plana"):
		return "corr_parte_plana"
	if t.contains("junta pulgar e índice en la parte plana"):
		return "corr_junta_plana"
	if t.contains("levanta un poco el ganchillo"):
		return "corr_levanta_gancho"
	if t.contains("apoya el dedo medio debajo del mango"):
		return "corr_dedo_medio"
	if t.contains("apunta el ganchillo hacia la izquierda"):
		return "corr_punta_izquierda"
	if t.contains("gira la palma hacia ti"):
		return "corr_gira_palma"
	if t.contains("levanta el índice") or t.contains("levanta el indice"):
		return "corr_levanta_indice"
	if t.contains("por detrás del índice, no por delante"):
		return "corr_detras_indice"
	if t.contains("baja meñique, anular y medio"):
		return "corr_baja_dedos"
	if t.contains("abre el pulgar"):
		return "corr_abre_pulgar"
	if t.contains("desde atrás, entre meñique y anular"):
		return "corr_desde_atras"
	if t.contains("postura - fase 1"):
		return "postura_ganchillo"
	if t.contains("prepara tu mano"):
		return "postura_prepara"
	if t.contains("postura - fase 2") and t.contains("meñique"):
		return "postura_menique"
	if t.contains("postura - fase 2") and t.contains("anular y medio"):
		return "postura_anular"
	if t.contains("postura - fase 2") and t.contains("detrás del índice"):
		return "postura_tensar"
	if t.contains("toma el ganchillo") or t.contains("primero toma el ganchillo") or t.contains("ahora toma el ganchillo"):
		return "toma_ganchillo"
	if t.contains("anillo guía-hilo") and t.contains("acerca"):
		return "postura_anillo"
	if t.contains("levanta tu") or t.contains("tensa con tu índice"):
		return "postura_tensar"
	if t.contains("mantén la tensión") or t.contains("hebra lista en el anillo"):
		return "postura_mantener"
	if t.contains("haz una lazada"):
		return "cadeneta_lazada"
	if t.contains("pasa la hebra por el lazo"):
		return "cadeneta_pasar"
	if t.contains("mete por la cadena"):
		return "pb_entrar"
	if t.contains("toma lazada detrás"):
		return "pb_lazada1"
	if t.contains("jala por la cadena"):
		return "pb_sacar1"
	if t.contains("toma lazada de nuevo"):
		return "pb_lazada2"
	if t.contains("pasa por los 2 orificios"):
		return "pb_cerrar"
	return ""


func _reproducir_clip_ovillin(clave: String, texto_globo: String = "") -> void:
	if not texto_globo.is_empty():
		ultimo_texto_hablado = texto_globo
		if ovillin_globo:
			_poner_texto_globo(texto_globo)
	if voces_ovillin.has(clave) and reproductor_voz_ovillin:
		ultimo_clip_ovillin = clave
		reproductor_voz_ovillin.stop()
		reproductor_voz_ovillin.stream = voces_ovillin[clave]
		reproductor_voz_ovillin.play()


func _hablar_ovillin(texto: String) -> void:
	var limpio: String = _limpiar_texto_voz(texto)
	if limpio.is_empty() or limpio == ultimo_texto_hablado:
		return
	if reproduciendo_bienvenida:
		if reproductor_voz_ovillin and reproductor_voz_ovillin.playing and mano_der["agarrando"] == "":
			return
		reproduciendo_bienvenida = false
	ultimo_texto_hablado = limpio
	if ovillin_globo:
		_poner_texto_globo(limpio)

	if modo_reto_hilera:
		return

	var clave_clip: String = _resolver_clave_voz_ovillin(limpio)
	var en_repeticion: bool = (
		hilo_xr != null
		and clave_clip not in ["aviso_mano_izq", "aviso_mano_der", "aviso_manos", "bienvenida", "recompensa", "completado", ""]
		and (
			(leccion_activa == LeccionActiva.CADENETA and hilo_xr.cantidad_cadenetas >= 1 and paso_cadeneta != PasoCadeneta.COMPLETADO)
			or (leccion_activa == LeccionActiva.PUNTO_BAJO and hilo_xr.cantidad_puntos_bajos >= 1 and paso_punto_bajo != PasoPuntoBajo.COMPLETADO)
		)
	)
	if en_repeticion:
		if not aviso_repeticion_dicho and voces_ovillin.has("repite_pasos") and reproductor_voz_ovillin:
			aviso_repeticion_dicho = true
			ultimo_clip_ovillin = "repite_pasos"
			reproductor_voz_ovillin.stop()
			reproductor_voz_ovillin.stream = voces_ovillin["repite_pasos"]
			reproductor_voz_ovillin.play()
		return

	if not clave_clip.is_empty() and voces_ovillin.has(clave_clip):
		if clave_clip != ultimo_clip_ovillin and reproductor_voz_ovillin:
			ultimo_clip_ovillin = clave_clip
			reproductor_voz_ovillin.stop()
			reproductor_voz_ovillin.stream = voces_ovillin[clave_clip]
			reproductor_voz_ovillin.play()
		return

	if not voz_es_id.is_empty():
		DisplayServer.tts_stop()
		DisplayServer.tts_speak(limpio, voz_es_id, 55, 1.05, 0.92)
	elif sonido_xr:
		sonido_xr.reproducir_voz_ovillin()


func _limpiar_texto_voz(texto: String) -> String:
	var salida: String = texto.strip_edges()
	var ini_par: int = salida.find("(")
	while ini_par != -1:
		var fin_par: int = salida.find(")", ini_par)
		if fin_par == -1:
			break
		var contenido: String = salida.substr(ini_par, fin_par - ini_par + 1)
		if contenido.contains("%") or contenido.contains("/"):
			salida = (salida.substr(0, ini_par) + salida.substr(fin_par + 1)).strip_edges()
			ini_par = salida.find("(")
		else:
			ini_par = salida.find("(", fin_par + 1)
	salida = salida.replace("  ", " ").replace(" :", ":").replace("⚠ ", "Atención: ")
	return salida.strip_edges()


func _crear_panel_inicio() -> void:
	# Pantalla inicial: desde aquí se entra a las actividades y se acomoda la mesa antes de empezar.
	panel_inicio = Node3D.new()
	panel_inicio.position = Vector3(0.0, 1.17, -1.44)
	panel_inicio.rotation.x = -0.10
	estacion.add_child(panel_inicio)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = COLOR_GLOBO
	var fondo := MeshInstance3D.new()
	fondo.mesh = MaterialesVisualesXR.crear_panel_redondeado(Vector3(0.92, 0.62, 0.014), 0.05)
	fondo.material_override = mat
	panel_inicio.add_child(fondo)

	_crear_texto_inicio(Contenidos.INICIO_TITULO, 0.262, 64, Color(0.50, 0.28, 0.74, 1.0))
	_crear_texto_inicio(Contenidos.INICIO_INDICACION, 0.190, 34, Color(0.20, 0.15, 0.28, 1.0))
	_crear_texto_inicio("Acomoda la mesa a tu medida", -0.093, 28, Color(0.36, 0.22, 0.58, 1.0))
	_crear_texto_inicio(Contenidos.INICIO_SEGURIDAD, -0.250, 28, Color(0.55, 0.30, 0.12, 1.0))
	etiqueta_participante = _crear_texto_inicio("", 0.108, 26, Color(0.40, 0.36, 0.46, 1.0))
	etiqueta_participante.position.x = -0.30

	var verde := Color(0.20, 0.66, 0.44, 1.0)
	var azul := Color(0.26, 0.44, 0.72, 1.0)
	var gris := Color(0.38, 0.42, 0.52, 1.0)
	botones_inicio = {
		"empezar": _crear_boton_3d(panel_inicio, "Empezar →", Vector3(0.0, 0.108, 0.014), verde, 0.26, 0.072),
		"nuevo": _crear_boton_3d(panel_inicio, "Nuevo usuario", Vector3(0.31, 0.108, 0.014), gris, 0.225, 0.060),
		"postura": _crear_boton_3d(panel_inicio, "Postura", Vector3(-0.348, 0.012, 0.014), azul, 0.162),
		"nudo": _crear_boton_3d(panel_inicio, "Nudo", Vector3(-0.174, 0.012, 0.014), azul, 0.162),
		"cadeneta": _crear_boton_3d(panel_inicio, "Cadeneta", Vector3(0.0, 0.012, 0.014), azul, 0.162),
		"punto_bajo": _crear_boton_3d(panel_inicio, "P. Bajo", Vector3(0.174, 0.012, 0.014), azul, 0.162),
		"hilera": _crear_boton_3d(panel_inicio, "Reto", Vector3(0.348, 0.012, 0.014), Color(0.72, 0.44, 0.16, 1.0), 0.162),
		"cerca": _crear_boton_3d(panel_inicio, "Más cerca", Vector3(-0.261, -0.155, 0.014), gris, 0.162),
		"lejos": _crear_boton_3d(panel_inicio, "Más lejos", Vector3(-0.087, -0.155, 0.014), gris, 0.162),
		"subir": _crear_boton_3d(panel_inicio, "Más alta", Vector3(0.087, -0.155, 0.014), gris, 0.162),
		"bajar": _crear_boton_3d(panel_inicio, "Más baja", Vector3(0.261, -0.155, 0.014), gris, 0.162),
	}


func _crear_texto_inicio(texto: String, alto: float, letra: int, color: Color) -> Label3D:
	var etiqueta := Label3D.new()
	etiqueta.text = texto
	etiqueta.position = Vector3(0.0, alto, 0.012)
	etiqueta.font_size = letra
	etiqueta.pixel_size = 0.00072
	etiqueta.outline_size = 0
	etiqueta.modulate = color
	panel_inicio.add_child(etiqueta)
	return etiqueta


func _mostrar_inicio() -> void:
	mostrando_transicion = false
	siguiente_es_reto_hilera = false
	modo_reto_hilera = false
	en_pausa = false
	menu_abierto = false
	if panel_transicion:
		panel_transicion.visible = false
	_reiniciar_leccion()
	_ocultar_trayectoria_guia()
	_ocultar_aros_enhebrado()
	if aro_guia:
		aro_guia.visible = false
	if punto_guia_animado:
		punto_guia_animado.visible = false
	for punto in puntos_guia_nudo + puntos_camino:
		punto.visible = false
	en_inicio = true
	_actualizar_mensaje_general()
	if reproductor_voz_ovillin:
		reproductor_voz_ovillin.stop()
	_reproducir_clip_ovillin("inicio_elige")


func _salir_de_inicio() -> void:
	en_inicio = false
	if ovillin_raiz:
		ovillin_raiz.visible = true
	if reproduciendo_bienvenida:
		reproduciendo_bienvenida = false
		if reproductor_voz_ovillin:
			reproductor_voz_ovillin.stop()
	ultimo_texto_hablado = ""
	ultimo_clip_ovillin = ""


func _pulsar_inicio(clave: String) -> void:
	match clave:
		"cerca":
			_ajustar_vista(Vector3(0.0, 0.0, -PASO_AJUSTE))
		"lejos":
			_ajustar_vista(Vector3(0.0, 0.0, PASO_AJUSTE))
		"subir":
			_ajustar_vista(Vector3(0.0, -PASO_AJUSTE, 0.0))
		"bajar":
			_ajustar_vista(Vector3(0.0, PASO_AJUSTE, 0.0))
		"nuevo":
			_reiniciar_todo()
			en_inicio = true
			_actualizar_mensaje_general()
		"hilera":
			_iniciar_reto_hilera()
		"empezar":
			# Sigue por la primera etapa que todavía falta.
			var etapas: Array[String] = ["postura", "nudo", "cadeneta", "punto_bajo"]
			var destino: String = "hilera"
			for etapa in etapas:
				if progreso_xr == null or not progreso_xr.esta_completada(etapa):
					destino = etapa
					break
			_pulsar_inicio(destino)
		"postura":
			_seleccionar_leccion(LeccionActiva.POSTURA)
		"nudo":
			_seleccionar_leccion(LeccionActiva.NUDO_DESLIZADO)
		"cadeneta":
			_seleccionar_leccion(LeccionActiva.CADENETA)
		"punto_bajo":
			_seleccionar_leccion(LeccionActiva.PUNTO_BAJO)


func _ajustar_vista(cambio: Vector3) -> void:
	# Se mueve a la persona y no la mesa: así todas las medidas del tejido siguen siendo las mismas.
	ajuste_vista = (ajuste_vista + cambio).clamp(Vector3.ONE * -AJUSTE_MAXIMO, Vector3.ONE * AJUSTE_MAXIMO)
	xr_origin.position = pos_origen_inicial + ajuste_vista


func _manos_que_faltan() -> String:
	# Solo cuentan las manos que el paso actual necesita.
	if modo_demo or en_pausa or en_inicio or mostrando_resumen or mostrando_transicion or _leccion_esta_completada():
		return ""
	var usa_izq: bool = true
	var usa_der: bool = true
	match leccion_activa:
		LeccionActiva.POSTURA:
			usa_izq = fase_ganchillo_postura_ok
			usa_der = not fase_ganchillo_postura_ok or (prepara_mano_ok and not enhebrado_indice_ok)
		LeccionActiva.NUDO_DESLIZADO:
			usa_der = paso_actual != PasoLeccion.SUJETAR_CRUCE
		LeccionActiva.CADENETA:
			usa_izq = paso_cadeneta != PasoCadeneta.ENHEBRAR_DEDOS or paso_agarre_tejer > 0
		LeccionActiva.PUNTO_BAJO:
			usa_izq = paso_punto_bajo != PasoPuntoBajo.ENHEBRAR_DEDOS or paso_agarre_tejer > 0
	var falta_izq: bool = usa_izq and float(tiempo_mano_perdida["izq"]) >= TIEMPO_AVISO_MANO
	var falta_der: bool = usa_der and float(tiempo_mano_perdida["der"]) >= TIEMPO_AVISO_MANO
	if falta_izq and falta_der:
		return "ambas"
	return "izq" if falta_izq else ("der" if falta_der else "")


func _vigilar_manos(delta: float) -> void:
	var practicando: bool = not (en_inicio or modo_demo or en_pausa or mostrando_resumen or mostrando_transicion or _leccion_esta_completada())
	for mano in [mano_izq, mano_der]:
		var lado: String = mano["lado"]
		if mano["disponible"] or not practicando:
			tiempo_mano_perdida[lado] = 0.0
			continue
		tiempo_mano_perdida[lado] = float(tiempo_mano_perdida[lado]) + delta
	var falta: String = _manos_que_faltan()
	if aviso_mano.is_empty() and reproductor_voz_ovillin and reproductor_voz_ovillin.playing and maxf(tiempo_mano_perdida["izq"], tiempo_mano_perdida["der"]) < ESPERA_MAXIMA_VOZ:
		# Primero se deja terminar la instrucción que está sonando.
		return
	if falta == aviso_mano:
		if not falta.is_empty() and progreso_xr:
			progreso_xr.tiempo_sin_mano += delta
		return
	if aviso_mano.is_empty() and progreso_xr:
		progreso_xr.registrar_perdida_mano()
	aviso_mano = falta
	_limpiar_correccion()
	_actualizar_mensaje_general()


func _crear_bandeja_recompensas() -> void:
	bandeja_recompensas = Node3D.new()
	bandeja_recompensas.position = Vector3(0.54, 1.18, -1.62)
	bandeja_recompensas.rotation = Vector3(0.0, -0.22, 0.0)
	zona_premios.add_child(bandeja_recompensas)

	var mat_base := StandardMaterial3D.new()
	mat_base.albedo_color = Color(0.58, 0.41, 0.28, 1.0)
	var malla_b := BoxMesh.new()
	malla_b.size = Vector3(0.38, 0.016, 0.14)
	var base := MeshInstance3D.new()
	base.mesh = malla_b
	base.material_override = mat_base
	bandeja_recompensas.add_child(base)

	var tit := Label3D.new()
	tit.text = "Mis Recompensas"
	tit.position = Vector3(0.0, 0.088, -0.05)
	tit.font_size = 18
	tit.pixel_size = 0.00105
	tit.modulate = Color(1.0, 0.92, 0.62, 1.0)
	tit.outline_size = 4
	bandeja_recompensas.add_child(tit)

	var defs: Array = [
		{"clave": "postura", "x": -0.132, "color": Color(1.0, 0.84, 0.22, 1.0)},
		{"clave": "nudo", "x": -0.044, "color": Color(0.98, 0.52, 0.72, 1.0)},
		{"clave": "cadeneta", "x": 0.044, "color": Color(0.42, 0.84, 0.98, 1.0)},
		{"clave": "punto_bajo", "x": 0.132, "color": Color(0.52, 0.92, 0.62, 1.0)},
	]
	trofeos_etapa.clear()
	for d in defs:
		var trofeo: Node3D = _crear_trofeo_crochet(d["clave"], d["color"])
		trofeo.position = Vector3(d["x"], 0.042, 0.0)
		trofeo.scale = Vector3(1.45, 1.45, 1.45)
		trofeo.visible = false
		bandeja_recompensas.add_child(trofeo)
		trofeos_etapa[d["clave"]] = trofeo


func _crear_trofeo_crochet(clave: String, color: Color) -> Node3D:
	var raiz := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color * 0.28
	mat.roughness = 0.55

	match clave:
		"postura":
			# Mini ganchillo ergonómico inclinado.
			var mini_g := MeshInstance3D.new()
			MaterialesVisualesXR.aplicar_apariencia_ganchillo(mini_g)
			mini_g.scale = Vector3(0.42, 0.42, 0.42)
			mini_g.rotation = Vector3(0.15, 0.0, -0.55)
			mini_g.position = Vector3(0.0, 0.008, 0.0)
			raiz.add_child(mini_g)
		"nudo":
			# Separador / marcador de puntos tipo aro con broche.
			var aro := MeshInstance3D.new()
			var tor := TorusMesh.new()
			tor.inner_radius = 0.015
			tor.outer_radius = 0.022
			tor.rings = 18
			tor.ring_segments = 8
			aro.mesh = tor
			aro.material_override = mat
			aro.rotation = Vector3(1.25, 0.0, 0.0)
			aro.scale = Vector3(0.85, 1.0, 1.25)
			raiz.add_child(aro)

			var mat_broche := StandardMaterial3D.new()
			mat_broche.albedo_color = Color(0.95, 0.96, 1.0, 1.0)
			var broche := MeshInstance3D.new()
			var cyl_b := CylinderMesh.new()
			cyl_b.top_radius = 0.006
			cyl_b.bottom_radius = 0.006
			cyl_b.height = 0.014
			broche.mesh = cyl_b
			broche.material_override = mat_broche
			broche.position = Vector3(0.0, 0.022, -0.005)
			broche.rotation = Vector3(0.0, 0.0, 1.57)
			raiz.add_child(broche)
		"cadeneta":
			# Mini madeja de lana con faja central.
			var madeja := MeshInstance3D.new()
			var cap_m := CapsuleMesh.new()
			cap_m.radius = 0.016
			cap_m.height = 0.056
			madeja.mesh = cap_m
			madeja.material_override = mat
			madeja.rotation = Vector3(0.25, 0.0, 1.15)
			raiz.add_child(madeja)

			var mat_faja := StandardMaterial3D.new()
			mat_faja.albedo_color = Color(0.98, 0.94, 0.84, 1.0)
			var faja := MeshInstance3D.new()
			var cyl_f := CylinderMesh.new()
			cyl_f.top_radius = 0.0175
			cyl_f.bottom_radius = 0.0175
			cyl_f.height = 0.016
			faja.mesh = cyl_f
			faja.material_override = mat_faja
			faja.rotation = Vector3(0.25, 0.0, 1.15)
			raiz.add_child(faja)
		_:
			# Mini flor tejida (centro dorado + 5 pétalos).
			var flor := Node3D.new()
			flor.rotation = Vector3(0.95, 0.0, 0.0)
			raiz.add_child(flor)

			var mat_centro := StandardMaterial3D.new()
			mat_centro.albedo_color = Color(1.0, 0.84, 0.28, 1.0)
			var centro_f := MeshInstance3D.new()
			var esf_c := SphereMesh.new()
			esf_c.radius = 0.010
			esf_c.height = 0.014
			centro_f.mesh = esf_c
			centro_f.material_override = mat_centro
			flor.add_child(centro_f)

			var esf_p := SphereMesh.new()
			esf_p.radius = 0.010
			esf_p.height = 0.012
			for p in range(5):
				var ang: float = float(p) / 5.0 * TAU
				var pet := MeshInstance3D.new()
				pet.mesh = esf_p
				pet.material_override = mat
				pet.position = Vector3(cos(ang) * 0.016, 0.0, sin(ang) * 0.016)
				flor.add_child(pet)

	return raiz


func _crear_guia_visual_postura() -> void:
	etiqueta_objetivo_3d = Label3D.new()
	etiqueta_objetivo_3d.name = "EtiquetaObjetivo3D"
	etiqueta_objetivo_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta_objetivo_3d.no_depth_test = false
	etiqueta_objetivo_3d.font_size = 20
	etiqueta_objetivo_3d.pixel_size = 0.00056
	etiqueta_objetivo_3d.outline_size = 5
	etiqueta_objetivo_3d.visible = false
	add_child(etiqueta_objetivo_3d)


func _pos_etiqueta_mano_izq(respaldo: Vector3) -> Vector3:
	# Debajo de la muñeca: no tapa los dedos ni el texto de Ovillín.
	return mano_izq.get("muneca", respaldo) + Vector3(0.0, -0.045, 0.0)


func _actualizar_guia_visual_postura() -> void:
	_actualizar_guias_agarre_ganchillo()
	if etiqueta_objetivo_3d == null:
		return
	var mostrar_postura: bool = (
		leccion_activa == LeccionActiva.POSTURA
		and paso_postura != PasoPostura.COMPLETADO
		and not modo_demo
		and not en_inicio
		and not mostrando_resumen
		and not mostrando_transicion
	)
	etiqueta_objetivo_3d.visible = mostrar_postura
	if not mostrar_postura:
		return

	var bob: float = sin(tiempo_anim * 4.5) * 0.006
	etiqueta_objetivo_3d.pixel_size = 0.00056
	if not fase_ganchillo_postura_ok:
		if mano_der["agarrando"] != "ganchillo":
			etiqueta_objetivo_3d.pixel_size = 0.0010
			etiqueta_objetivo_3d.text = "Pellizca la parte plana ↓"
			etiqueta_objetivo_3d.modulate = Color(1.0, 0.90, 0.42, 1.0)
			etiqueta_objetivo_3d.global_position = ganchillo.to_global(Vector3(0.0, Y_ZONA_PLANA, 0.0)) + Vector3(0.0, 0.055 + bob, 0.0)
		else:
			etiqueta_objetivo_3d.visible = false
		return

	var subpaso: int = 1 if not enhebrado_menique_ok else (2 if not enhebrado_anular_ok else (3 if not enhebrado_indice_ok else 4))
	if not prepara_mano_ok:
		etiqueta_objetivo_3d.text = "Palma hacia ti, índice arriba ↑"
		etiqueta_objetivo_3d.modulate = Color(1.0, 0.90, 0.42, 1.0)
		etiqueta_objetivo_3d.global_position = mano_izq.get("palma", ovillo.global_position) + Vector3(0.0, 0.095 + bob, 0.0)
	elif subpaso == 1 and hilo_xr:
		if mano_der["agarrando"] != "hilo":
			etiqueta_objetivo_3d.text = "Fase 2: Toma la lana ↓"
			etiqueta_objetivo_3d.modulate = Color(1.0, 0.90, 0.42, 1.0)
			etiqueta_objetivo_3d.global_position = hilo_xr.obtener_punta_global() + Vector3(0.0, 0.055 + bob, 0.0)
		else:
			var p_aro1_e: Vector3 = pos_aro_1_compartida if pos_aro_1_compartida != Vector3.ZERO else mano_izq.get("menique", ovillo.global_position)
			etiqueta_objetivo_3d.text = "1. Desde atrás entre meñique y anular"
			etiqueta_objetivo_3d.modulate = Color(0.45, 0.94, 1.0, 1.0)
			etiqueta_objetivo_3d.global_position = _pos_etiqueta_mano_izq(p_aro1_e) + Vector3(0.0, bob, 0.0)
	elif subpaso == 2:
		var p_aro2_e: Vector3 = pos_aro_2_compartida if pos_aro_2_compartida != Vector3.ZERO else mano_izq.get("anular_punta", ovillo.global_position)
		etiqueta_objetivo_3d.text = "2. Por delante: anular → medio"
		etiqueta_objetivo_3d.modulate = Color(0.45, 0.94, 1.0, 1.0)
		etiqueta_objetivo_3d.global_position = _pos_etiqueta_mano_izq(p_aro2_e) + Vector3(0.0, bob, 0.0)
	elif subpaso == 3:
		var p_aro3_e: Vector3 = pos_aro_3_compartida if pos_aro_3_compartida != Vector3.ZERO else mano_izq.get("punta_indice", ovillo.global_position)
		etiqueta_objetivo_3d.text = "3. Detrás y encima del índice ↑"
		etiqueta_objetivo_3d.modulate = Color(0.52, 0.98, 0.68, 1.0)
		etiqueta_objetivo_3d.global_position = _pos_etiqueta_mano_izq(p_aro3_e) + Vector3(0.0, bob, 0.0)
	else:
		var p_pinza_e: Vector3 = mano_izq.get("punta_pulgar", ovillo.global_position).lerp(mano_izq.get("medio_tip", ovillo.global_position), 0.50)
		etiqueta_objetivo_3d.text = "4. Dobla tres dedos, índice y pulgar en L"
		etiqueta_objetivo_3d.modulate = Color(0.42, 1.0, 0.62, 1.0)
		etiqueta_objetivo_3d.global_position = _pos_etiqueta_mano_izq(p_pinza_e) + Vector3(0.0, bob, 0.0)


func _desbloquear_recompensa(clave_etapa: String) -> void:
	if trofeos_etapa.has(clave_etapa):
		var trofeo: Node3D = trofeos_etapa[clave_etapa]
		if trofeo:
			trofeo.visible = true


func _crear_ambientacion_taller() -> void:
	# Cielo diurno pastel amigable para niños y adolescentes.
	if get_node_or_null("EntornoTaller") == null:
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color(0.50, 0.78, 0.98, 1.0)
		sky_mat.sky_horizon_color = Color(0.94, 0.88, 0.96, 1.0)
		sky_mat.ground_bottom_color = Color(0.76, 0.71, 0.66, 1.0)
		sky_mat.ground_horizon_color = Color(0.90, 0.86, 0.92, 1.0)
		var cielo := Sky.new()
		cielo.sky_material = sky_mat
		var env := Environment.new()
		env.background_mode = Environment.BG_SKY
		env.sky = cielo
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = 0.30
		var world_env := WorldEnvironment.new()
		world_env.name = "EntornoTaller"
		world_env.environment = env
		add_child(world_env)

	var luz_dir := get_node_or_null("LuzPrueba") as DirectionalLight3D
	if luz_dir:
		luz_dir.light_energy = 0.72

	# Piso cálido + alfombra circular pastel.
	var mat_piso := StandardMaterial3D.new()
	mat_piso.albedo_color = Color(0.86, 0.81, 0.74, 1.0)
	mat_piso.roughness = 0.92
	var malla_piso := BoxMesh.new()
	malla_piso.size = Vector3(7.0, 0.04, 7.0)
	var piso := MeshInstance3D.new()
	piso.mesh = malla_piso
	piso.material_override = mat_piso
	piso.position = Vector3(0.0, 0.02, -1.8)
	estacion.add_child(piso)

	var mat_alfombra := StandardMaterial3D.new()
	mat_alfombra.albedo_color = Color(0.84, 0.78, 0.92, 1.0)
	mat_alfombra.roughness = 0.95
	var cyl_alfombra := CylinderMesh.new()
	cyl_alfombra.top_radius = 1.85
	cyl_alfombra.bottom_radius = 1.85
	cyl_alfombra.height = 0.012
	var alfombra := MeshInstance3D.new()
	alfombra.mesh = cyl_alfombra
	alfombra.material_override = mat_alfombra
	alfombra.position = Vector3(0.0, 0.046, -1.75)
	estacion.add_child(alfombra)

	# Pared lisa y zócalo: el cuarto deja de verse vacío sin añadir nada que mirar.
	for datos_pared in [
		[Vector3(7.0, 3.2, 0.05), Vector3(0.0, 1.62, -4.2), Color(0.93, 0.84, 0.86)],
		[Vector3(0.05, 3.2, 7.0), Vector3(-3.3, 1.62, -1.8), Color(0.90, 0.81, 0.84)],
		[Vector3(0.05, 3.2, 7.0), Vector3(3.3, 1.62, -1.8), Color(0.90, 0.81, 0.84)],
		[Vector3(7.0, 0.14, 0.08), Vector3(0.0, 0.11, -4.17), Color(0.98, 0.96, 0.94)],
	]:
		var mat_pared := StandardMaterial3D.new()
		mat_pared.albedo_color = datos_pared[2]
		mat_pared.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var malla_pared := BoxMesh.new()
		malla_pared.size = datos_pared[0]
		var pared := MeshInstance3D.new()
		pared.mesh = malla_pared
		pared.material_override = mat_pared
		pared.position = datos_pared[1]
		estacion.add_child(pared)

	# Tapete cálido arena-durazno mate sobre la mesa para evitar brillo quemado y dar máximo contraste a la lana.
	var mat_tapete := StandardMaterial3D.new()
	mat_tapete.albedo_color = Color(0.84, 0.76, 0.66, 1.0)
	mat_tapete.roughness = 0.96
	var malla_tapete := BoxMesh.new()
	malla_tapete.size = Vector3(1.36, 0.008, 0.72)
	var tapete := MeshInstance3D.new()
	tapete.mesh = malla_tapete
	tapete.material_override = mat_tapete
	tapete.position = Vector3(0.0, 0.804, -1.78)
	estacion.add_child(tapete)

	if not CON_DECORACION:
		return

	# Canastita decorativa de mini ovillos en la esquina trasera izquierda de la mesa (modelo Blender).
	var canasta := Node3D.new()
	canasta.name = "CanastaOvillos"
	canasta.position = Vector3(-0.74, 0.80, -2.04)
	estacion.add_child(canasta)

	var escena_canasta := load("res://assets/modelos/woven-basket-round.glb") as PackedScene
	if escena_canasta != null:
		var modelo_canasta := escena_canasta.instantiate()
		modelo_canasta.scale = Vector3(0.50, 0.42, 0.50)
		canasta.add_child(modelo_canasta)
	else:
		var mat_canasta := StandardMaterial3D.new()
		mat_canasta.albedo_color = Color(0.82, 0.64, 0.44, 1.0)
		var cyl_canasta := CylinderMesh.new()
		cyl_canasta.top_radius = 0.095
		cyl_canasta.bottom_radius = 0.075
		cyl_canasta.height = 0.065
		var malla_canasta := MeshInstance3D.new()
		malla_canasta.mesh = cyl_canasta
		malla_canasta.material_override = mat_canasta
		malla_canasta.position = Vector3(0.0, 0.035, 0.0)
		canasta.add_child(malla_canasta)

	var mini_colores: Array[Color] = [
		Color(0.98, 0.56, 0.58, 1.0),
		Color(0.45, 0.82, 0.98, 1.0),
		Color(1.0, 0.86, 0.42, 1.0),
	]
	var mini_pos: Array[Vector3] = [
		Vector3(-0.03, 0.045, 0.015),
		Vector3(0.03, 0.045, 0.015),
		Vector3(0.0, 0.068, -0.02),
	]
	for idx_m in range(3):
		var mat_m := StandardMaterial3D.new()
		mat_m.albedo_color = mini_colores[idx_m]
		var esf_m := SphereMesh.new()
		esf_m.radius = 0.032
		esf_m.height = 0.058
		var mini := MeshInstance3D.new()
		mini.mesh = esf_m
		mini.material_override = mat_m
		mini.position = mini_pos[idx_m]
		canasta.add_child(mini)

	# Lámpara cálida completa (base, poste y pantalla) en la esquina trasera derecha de la mesita.
	var mat_base_lamp := StandardMaterial3D.new()
	mat_base_lamp.albedo_color = Color(0.32, 0.26, 0.22, 1.0)
	mat_base_lamp.roughness = 0.55

	var base_lamp := MeshInstance3D.new()
	var cyl_base_l := CylinderMesh.new()
	cyl_base_l.top_radius = 0.055
	cyl_base_l.bottom_radius = 0.065
	cyl_base_l.height = 0.016
	base_lamp.mesh = cyl_base_l
	base_lamp.material_override = mat_base_lamp
	base_lamp.position = Vector3(0.68, 0.808, -2.06)
	estacion.add_child(base_lamp)

	var poste_lamp := MeshInstance3D.new()
	var cyl_poste_l := CylinderMesh.new()
	cyl_poste_l.top_radius = 0.010
	cyl_poste_l.bottom_radius = 0.012
	cyl_poste_l.height = 0.18
	poste_lamp.mesh = cyl_poste_l
	poste_lamp.material_override = mat_base_lamp
	poste_lamp.position = Vector3(0.68, 0.90, -2.06)
	estacion.add_child(poste_lamp)

	var mat_lamp := StandardMaterial3D.new()
	mat_lamp.albedo_color = Color(0.96, 0.86, 0.56, 1.0)
	mat_lamp.emission_enabled = true
	mat_lamp.emission = Color(1.0, 0.88, 0.58, 1.0) * 0.45
	var pantalla := MeshInstance3D.new()
	var cyl_l := CylinderMesh.new()
	cyl_l.top_radius = 0.055
	cyl_l.bottom_radius = 0.09
	cyl_l.height = 0.10
	pantalla.mesh = cyl_l
	pantalla.material_override = mat_lamp
	pantalla.position = Vector3(0.68, 1.02, -2.06)
	estacion.add_child(pantalla)


func _crear_celebracion() -> void:
	celebracion_raiz = Node3D.new()
	celebracion_raiz.visible = false
	estacion.add_child(celebracion_raiz)

	datos_celebracion.clear()
	var colores_fiesta: Array[Color] = [
		Color(1.0, 0.84, 0.30, 1.0),
		Color(0.42, 0.88, 0.98, 1.0),
		Color(0.98, 0.56, 0.62, 1.0),
		Color(0.48, 0.92, 0.62, 1.0),
	]
	for i in range(12):
		var mat_p := StandardMaterial3D.new()
		mat_p.albedo_color = colores_fiesta[i % colores_fiesta.size()]
		mat_p.emission_enabled = true
		mat_p.emission = colores_fiesta[i % colores_fiesta.size()] * 0.6
		var esf := SphereMesh.new()
		esf.radius = 0.016
		esf.height = 0.032
		var nodo := MeshInstance3D.new()
		nodo.mesh = esf
		nodo.material_override = mat_p
		celebracion_raiz.add_child(nodo)
		var ang: float = float(i) / 12.0 * TAU
		datos_celebracion.append({
			"nodo": nodo,
			"inicio": Vector3(cos(ang) * 0.22, 0.98 + float(i % 3) * 0.05, -1.60 + sin(ang) * 0.14),
			"vel": Vector3(cos(ang) * 0.14, 0.24 + float(i % 4) * 0.04, sin(ang) * 0.10),
		})


func _lanzar_celebracion() -> void:
	tiempo_celebracion = 2.4
	if celebracion_raiz:
		celebracion_raiz.visible = true
		_actualizar_celebracion(0.0)


func _actualizar_celebracion(delta: float) -> void:
	tiempo_celebracion = maxf(0.0, tiempo_celebracion - delta)
	var t: float = 2.4 - tiempo_celebracion
	for item in datos_celebracion:
		var nodo: MeshInstance3D = item["nodo"]
		var ini: Vector3 = item["inicio"]
		var vel: Vector3 = item["vel"]
		nodo.position = ini + vel * t
		var esc: float = clampf(tiempo_celebracion / 0.8, 0.0, 1.0)
		nodo.scale = Vector3(esc, esc, esc)
	if tiempo_celebracion <= 0.0 and celebracion_raiz:
		celebracion_raiz.visible = false


func _crear_boton_3d(
	padre: Node3D,
	titulo: String,
	pos_local: Vector3,
	color: Color,
	ancho: float = 0.195,
	alto: float = 0.062
) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var caja := MaterialesVisualesXR.crear_panel_redondeado(Vector3(ancho, alto, 0.020), 0.02)

	var boton := MeshInstance3D.new()
	boton.mesh = caja
	boton.material_override = mat
	boton.position = pos_local
	padre.add_child(boton)

	var etiqueta := Label3D.new()
	etiqueta.text = titulo
	etiqueta.position = Vector3(0.0, 0.0, 0.014)
	etiqueta.font_size = 22 if ancho < 0.17 else 24
	etiqueta.pixel_size = 0.0011 if ancho < 0.12 else 0.0012
	etiqueta.outline_size = 5
	boton.add_child(etiqueta)
	return boton


func _actualizar_mano(mano: Dictionary, otra_mano: Dictionary, delta: float) -> void:
	var seguimiento: XRNode3D = mano["seguimiento"]
	if seguimiento == null:
		return

	var datos_pinza: Dictionary = _obtener_datos_pinza(mano, seguimiento)
	var pinza_disponible: bool = datos_pinza["disponible"]
	if not pinza_disponible:
		mano["tiempo_sin_tracking"] = float(mano.get("tiempo_sin_tracking", 0.0)) + delta
		if mano["tiempo_sin_tracking"] >= TIEMPO_GRACIA_MANO_VISIBLE:
			seguimiento.visible = false
			mano["disponible"] = false
			if mano["agarrando"] != "":
				_soltar_de_mano(mano)
			mano["cerca_de"] = ""
		return

	seguimiento.visible = true
	mano["tiempo_sin_tracking"] = 0.0

	var punto_raw: Vector3 = datos_pinza["punto"]
	var suavizado: float = 0.58
	var punto_pinza: Vector3 = (
		mano["ultimo_punto"].lerp(punto_raw, suavizado)
		if mano["disponible"] and mano["ultimo_punto"] != Vector3.ZERO
		else punto_raw
	)
	var basis_mano: Basis = datos_pinza["basis"]
	var distancia_pinza: float = datos_pinza["distancia_dedos"]
	var agarre_palma: bool = datos_pinza["agarre_palma"]
	var prev_disp: bool = mano["disponible"]
	mano["disponible"] = true
	mano["ultimo_punto"] = punto_pinza
	mano["punta_indice"] = mano["punta_indice"].lerp(datos_pinza["punta_indice"], suavizado) if prev_disp and mano["punta_indice"] != Vector3.ZERO else datos_pinza["punta_indice"]
	mano["indice_proximal"] = datos_pinza["indice_proximal"]
	mano["indice_medio"] = mano["indice_medio"].lerp(datos_pinza["indice_medio"], suavizado) if prev_disp and mano["indice_medio"] != Vector3.ZERO else datos_pinza["indice_medio"]
	mano["eje_indice"] = datos_pinza["eje_indice"]
	mano["anular_punta"] = datos_pinza["anular_punta"]
	mano["medio"] = datos_pinza["medio"]
	mano["medio_punta"] = datos_pinza["medio_punta"]
	mano["menique"] = datos_pinza["menique"]
	mano["punta_pulgar"] = datos_pinza["punta_pulgar"]
	mano["palma"] = mano["palma"].lerp(datos_pinza["palma"], suavizado) if prev_disp and mano["palma"] != Vector3.ZERO else datos_pinza["palma"]
	# Copiar y suavizar articulaciones completas y normal de la palma
	var claves_art: Array[String] = [
		"muneca",
		"indice_prox", "indice_inter", "indice_tip",
		"medio_prox", "medio_inter", "medio_tip",
		"anular_prox", "anular_inter", "anular_tip",
		"menique_prox", "menique_inter", "menique_tip",
	]
	for k in claves_art:
		var val_nuevo: Vector3 = datos_pinza.get(k, Vector3.ZERO)
		var val_prev: Vector3 = mano.get(k, Vector3.ZERO)
		mano[k] = val_prev.lerp(val_nuevo, suavizado) if prev_disp and val_prev != Vector3.ZERO else val_nuevo
	var n_nueva: Vector3 = datos_pinza.get("normal_palma", Vector3.BACK)
	var n_prev: Vector3 = mano.get("normal_palma", Vector3.BACK)
	var n_suave: Vector3 = n_prev.lerp(n_nueva, suavizado) if prev_disp and n_prev.length_squared() >= 0.0001 else n_nueva
	mano["normal_palma"] = n_suave.normalized() if n_suave.length_squared() >= 0.0001 else Vector3.BACK

	if modo_demo:
		if mano["agarrando"] != "":
			_soltar_de_mano(mano)
		mano["cerca_de"] = ""
		return

	if mano["cooldown_soltar"] > 0.0:
		mano["cooldown_soltar"] = maxf(0.0, mano["cooldown_soltar"] - delta)

	if mano["agarrando"] != "":
		var umbral_abrir: float = (
			(UMBRAL_ABRIR_APRENDIENDO if leccion_activa == LeccionActiva.POSTURA else UMBRAL_PINZA_ABRIR_GANCHILLO)
			if mano["agarrando"] == "ganchillo"
			else UMBRAL_PINZA_ABRIR
		)
		var mantiene_agarre_ganchillo: bool = mano["agarrando"] == "ganchillo" and agarre_palma and distancia_pinza < 0.095
		var debe_soltar: bool = (not pinza_disponible or distancia_pinza >= umbral_abrir) and not mantiene_agarre_ganchillo
		if debe_soltar:
			var gracia: float = TIEMPO_GRACIA_GANCHILLO if mano["agarrando"] == "ganchillo" else TIEMPO_GRACIA_AGARRE
			mano["tiempo_sin_pinza"] += delta
			if mano["tiempo_sin_pinza"] >= gracia:
				_soltar_de_mano(mano)
				return
		else:
			mano["tiempo_sin_pinza"] = 0.0

		_mover_desde_mano(mano, seguimiento, punto_pinza, basis_mano)
		return

	mano["tiempo_sin_pinza"] = 0.0
	if mano["cooldown_soltar"] > 0.0:
		mano["cerca_de"] = ""
		return
	var objetivo: String = _detectar_objetivo_cercano(mano, otra_mano, punto_pinza)
	if objetivo != mano["cerca_de"]:
		mano["cerca_de"] = objetivo

	var umbral_cerrar: float = (
		UMBRAL_PINZA_CERRAR_GANCHILLO
		if objetivo == "ganchillo"
		else UMBRAL_PINZA_CERRAR
	)
	if objetivo != "" and pinza_disponible and distancia_pinza <= umbral_cerrar:
		_agarrar_con_mano(mano, seguimiento, objetivo, punto_pinza, basis_mano)


func _detectar_objetivo_cercano(mano: Dictionary, otra_mano: Dictionary, punto_pinza: Vector3) -> String:
	if leccion_activa == LeccionActiva.POSTURA:
		# La izquierda solo recibe la lana. La derecha toma el ganchillo en la Fase 1 y la lana en la Fase 2.
		if mano["lado"] != "der" or paso_postura == PasoPostura.COMPLETADO or enhebrado_indice_ok:
			return ""
		if not fase_ganchillo_postura_ok:
			var cerca_gancho: bool = punto_pinza.distance_to(ganchillo.to_global(Vector3(0.0, Y_ZONA_PLANA, 0.0))) <= DIST_TOMAR_ZONA_PLANA
			return "ganchillo" if cerca_gancho else ""
		if prepara_mano_ok and hilo_xr and hilo_xr.puede_agarrar_punta() and punto_pinza.distance_to(hilo_xr.obtener_punta_global()) <= DISTANCIA_DETECCION_HILO:
			return "hilo"
		return ""

	if leccion_activa == LeccionActiva.NUDO_DESLIZADO:
		# La izquierda solo sujeta la lana con los dedos. La derecha usa primero la lana y después el ganchillo.
		if mano["lado"] != "der" or hilo_xr == null or paso_actual == PasoLeccion.COMPLETADO:
			return ""
		if paso_actual < PasoLeccion.METER_GANCHILLO:
			return "hilo" if punto_pinza.distance_to(hilo_xr.obtener_punta_global()) <= DISTANCIA_DETECCION_HILO else ""
		return "ganchillo" if punto_pinza.distance_to(_punto_cercano_ganchillo(punto_pinza)) <= DISTANCIA_DETECCION_GANCHILLO else ""

	if mano["lado"] == "izq" and leccion_activa in [LeccionActiva.CADENETA, LeccionActiva.PUNTO_BAJO]:
		# Esos dedos sujetan la hebra y el tejido: no deben llevarse el ovillo.
		return ""

	var permitir_hilo: bool = not (
		mano["lado"] == "der"
		and leccion_activa in [LeccionActiva.CADENETA, LeccionActiva.PUNTO_BAJO]
	)
	var dist_hilo: float = 999.0
	if permitir_hilo and hilo_xr and hilo_xr.puede_agarrar_punta() and otra_mano["agarrando"] != "hilo":
		dist_hilo = punto_pinza.distance_to(hilo_xr.obtener_punta_global())

	var principal: String = mano["objeto_principal"]
	var dist_principal: float = 999.0
	var umbral_principal: float = DISTANCIA_DETECCION_OVILLO

	if principal == "ovillo":
		dist_principal = punto_pinza.distance_to(ovillo.global_position)
		umbral_principal = DISTANCIA_DETECCION_OVILLO
	elif principal == "ganchillo":
		dist_principal = punto_pinza.distance_to(_punto_cercano_ganchillo(punto_pinza))
		umbral_principal = DISTANCIA_DETECCION_GANCHILLO

	var hilo_en_rango: bool = dist_hilo <= DISTANCIA_DETECCION_HILO
	var principal_en_rango: bool = dist_principal <= umbral_principal

	if hilo_en_rango and (not principal_en_rango or dist_hilo <= 0.12 or dist_hilo < dist_principal):
		return "hilo"
	if principal_en_rango:
		return principal
	return ""


func _agarrar_con_mano(mano: Dictionary, seguimiento: XRNode3D, objetivo: String, punto_pinza: Vector3, basis_mano: Basis) -> void:
	mano["agarrando"] = objetivo
	mano["tiempo_sin_pinza"] = 0.0
	mano["tiempo_agarrado"] = 0.0
	match objetivo:
		"ovillo":
			mano["offset_pos"] = ovillo.global_position - punto_pinza
		"ganchillo":
			_actualizar_pose_ganchillo(mano, punto_pinza, basis_mano)
		"hilo":
			if hilo_xr:
				hilo_xr.mover_punta_global(punto_pinza)
	if sonido_xr:
		sonido_xr.reproducir_clic()


func _mover_desde_mano(mano: Dictionary, _seguimiento: XRNode3D, punto_pinza: Vector3, basis_mano: Basis) -> void:
	match mano["agarrando"]:
		"ovillo":
			ovillo.global_position = punto_pinza + mano["offset_pos"]
		"ganchillo":
			_actualizar_pose_ganchillo(mano, punto_pinza, basis_mano)
		"hilo":
			if hilo_xr:
				hilo_xr.mover_punta_global(punto_pinza)


func _palma_derecha_abajo(mano: Dictionary) -> float:
	# normal_palma se calcula con la fórmula de la mano izquierda: en la derecha sale hacia el dorso.
	return -(mano.get("normal_palma", Vector3.ZERO) as Vector3).dot(Vector3.DOWN)


func _actualizar_pose_ganchillo(mano: Dictionary, punto_pinza: Vector3, basis_mano: Basis) -> void:
	# La zona plana queda entre las yemas de pulgar e índice; la dirección sale de la mano real.
	# Lápiz: el mango descansa entre pulgar e índice. Cuchillo: el mango queda bajo la palma.
	var recien_tomado: bool = float(mano.get("tiempo_agarrado", 0.0)) <= 0.0
	if recien_tomado or leccion_activa == LeccionActiva.POSTURA:
		var abajo: float = _palma_derecha_abajo(mano)
		if recien_tomado:
			agarre_cuchillo = abajo >= (PALMA_ABAJO_CUCHILLO + PALMA_ABAJO_LAPIZ) * 0.5
			mezcla_cuchillo = 1.0 if agarre_cuchillo else 0.0
		elif abajo >= PALMA_ABAJO_CUCHILLO:
			agarre_cuchillo = true
		elif abajo <= PALMA_ABAJO_LAPIZ:
			agarre_cuchillo = false
	var dt: float = get_process_delta_time()
	mano["tiempo_agarrado"] = float(mano.get("tiempo_agarrado", 0.0)) + maxf(dt, 0.001)
	mezcla_cuchillo = move_toward(mezcla_cuchillo, 1.0 if agarre_cuchillo else 0.0, dt * 4.0)

	var dir_base: Vector3 = (-basis_mano.z).normalized()
	var base_lapiz: Vector3 = mano.get("indice_proximal", Vector3.ZERO)
	if base_lapiz == Vector3.ZERO:
		base_lapiz = mano.get("palma", punto_pinza + basis_mano.z * 0.08)
	var dir_lapiz: Vector3 = punto_pinza - base_lapiz
	dir_lapiz = dir_lapiz.normalized().lerp(dir_base, 0.40).normalized() if dir_lapiz.length_squared() >= 0.0002 else dir_base
	var dir_cuchillo: Vector3 = punto_pinza - (mano.get("palma", base_lapiz) as Vector3)
	dir_cuchillo = dir_cuchillo.normalized() if dir_cuchillo.length_squared() >= 0.0002 else dir_lapiz
	var eje_y: Vector3 = dir_lapiz.lerp(dir_cuchillo, mezcla_cuchillo).normalized()

	# Las caras planas (eje Z) quedan bajo las yemas; la boca del gancho (-Z) mira hacia el pulgar.
	var eje_z: Vector3 = (mano.get("punta_indice", Vector3.ZERO) as Vector3) - (mano.get("punta_pulgar", Vector3.ZERO) as Vector3)
	eje_z = eje_z - eje_y * eje_z.dot(eje_y)
	if eje_z.length_squared() < 0.00002:
		var ref: Vector3 = basis_mano.y if absf(eje_y.dot(basis_mano.y)) < 0.92 else Vector3.UP
		eje_z = eje_y.cross(ref.cross(eje_y))
	eje_z = eje_z.normalized()
	var eje_x: Vector3 = eje_y.cross(eje_z).normalized()

	var tf_objetivo := Transform3D(Basis(eje_x, eje_y, eje_z), punto_pinza - eje_y * Y_ZONA_PLANA)
	ganchillo.global_transform = tf_objetivo if recien_tomado else ganchillo.global_transform.interpolate_with(tf_objetivo, 0.42)


func _evaluar_agarre_ganchillo(delta: float) -> bool:
	# Fase 1 en 4 pasos. Un paso logrado nunca se pierde: si algo se mueve o se suelta, se sigue donde iba.
	if cooldown_correccion_postura > 0.0:
		cooldown_correccion_postura = maxf(0.0, cooldown_correccion_postura - delta)
	var voz_libre: bool = reproductor_voz_ovillin == null or not reproductor_voz_ovillin.playing

	if mano_der["agarrando"] != "ganchillo":
		tiempo_fallo_agarre += delta
		var pulgar: Vector3 = mano_der.get("punta_pulgar", Vector3.ZERO)
		var pellizca: bool = mano_der["disponible"] and pulgar.distance_to(mano_der.get("punta_indice", Vector3.ZERO)) <= DIST_PELLIZCO_CERRADO
		var cerca: bool = _punto_cercano_ganchillo(mano_der["ultimo_punto"]).distance_to(mano_der["ultimo_punto"]) <= DISTANCIA_DETECCION_GANCHILLO
		_registrar_error_postura("Tómalo de la parte plana" if pellizca and cerca and voz_libre else "", delta)
		if tiempo_fallo_agarre >= TIEMPO_VOLVER_A_MESA:
			ganchillo.transform = tf_inicial_ganchillo
		_actualizar_lista_agarre()
		_actualizar_puntos_dedo_medio(false)
		return false

	tiempo_fallo_agarre = 0.0
	tiempo_en_paso_agarre += delta
	var medio_ok: bool = _dedo_medio_apoyado()
	var cumple: bool = true
	var aviso: String = ""
	match paso_agarre:
		0:
			cumple = ganchillo.global_position.y >= ALTURA_GANCHILLO_LEVANTADO
			aviso = "Levanta un poco el ganchillo"
		1:
			cumple = medio_ok
			aviso = "Apoya el dedo medio debajo del mango"
		2:
			cumple = _punta_a_la_izquierda()
			aviso = "Apunta el ganchillo hacia la izquierda"
		# Paso 4: basta con no soltarlo.

	agarre_va_bien = cumple
	var voz_lista: bool = voz_libre or tiempo_en_paso_agarre >= ESPERA_MAXIMA_VOZ
	if cumple:
		_registrar_error_postura("", delta)
		# En el paso 4 la cuenta empieza cuando termina la instrucción.
		if paso_agarre < 3 or voz_lista:
			tiempo_postura_estable += delta
	else:
		tiempo_postura_estable = maxf(0.0, tiempo_postura_estable - delta * 0.5)
		if voz_libre:
			_registrar_error_postura(aviso, delta)
	_actualizar_lista_agarre()
	_actualizar_puntos_dedo_medio(medio_ok)

	if cumple and voz_lista and tiempo_postura_estable >= TIEMPOS_PASO_AGARRE[paso_agarre]:
		if paso_agarre == 3:
			_actualizar_puntos_dedo_medio(false)
			return true
		_ir_a_paso_agarre(paso_agarre + 1)
		if sonido_xr:
			_festejar_paso()
	return false


func _destino_dedo_medio() -> Vector3:
	# Justo debajo del mango, un poco detrás de la zona plana.
	return ganchillo.to_global(Vector3(0.0, Y_ZONA_PLANA - 0.018, 0.0)) + Vector3(0.0, -0.014, 0.0)


func _dedo_medio_apoyado() -> bool:
	var medio: Vector3 = mano_der.get("medio_tip", Vector3.ZERO)
	var mango: Vector3 = Geometry3D.get_closest_point_to_segment(
		medio, ganchillo.to_global(Vector3(0.0, -0.080, 0.0)), ganchillo.to_global(Vector3(0.0, 0.015, 0.0))
	)
	# La tolerancia se ajusta al tamaño de la mano: más corta en manos de niños.
	var ancho: float = (mano_der.get("indice_prox", Vector3.ZERO) as Vector3).distance_to(mano_der.get("menique_prox", Vector3.ZERO))
	var limite: float = clampf(ancho * 0.65, 0.036, DIST_DEDO_MEDIO_MANGO)
	return minf(medio.distance_to(mango), medio.distance_to(_destino_dedo_medio())) <= limite


func _punta_a_la_izquierda() -> bool:
	var izquierda: Vector3 = Vector3.LEFT
	var cam := get_viewport().get_camera_3d()
	if cam:
		izquierda = -cam.global_basis.x
		izquierda.y = 0.0
		izquierda = izquierda.normalized() if izquierda.length_squared() > 0.001 else Vector3.LEFT
	return ganchillo.global_basis.y.normalized().dot(izquierda) >= PUNTA_IZQUIERDA_MIN


func _actualizar_puntos_dedo_medio(apoyado: bool) -> void:
	# Paso 2: punto azul en la yema del dedo medio y amarillo donde debe apoyarse. Al lograrlo queda uno solo, verde, en la yema.
	if puntos_dedo_medio.is_empty():
		for radio in [0.0065, 0.0075]:
			var esfera := SphereMesh.new()
			esfera.radius = radio
			esfera.height = radio * 2.0
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.no_depth_test = true
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var punto := MeshInstance3D.new()
			punto.mesh = esfera
			punto.material_override = mat
			add_child(punto)
			puntos_dedo_medio.append(punto)
	var ver: bool = paso_agarre == 1 and mano_der["agarrando"] == "ganchillo" and not fase_ganchillo_postura_ok
	for punto in puntos_dedo_medio:
		punto.visible = ver
	if not ver:
		return
	puntos_dedo_medio[0].global_position = mano_der.get("medio_tip", Vector3.ZERO)
	puntos_dedo_medio[1].visible = not apoyado
	puntos_dedo_medio[1].global_position = _destino_dedo_medio()
	puntos_dedo_medio[1].scale = Vector3.ONE * (1.0 + sin(tiempo_anim * 5.0) * 0.20)
	var verde := Color(0.30, 1.0, 0.50, 0.95)
	(puntos_dedo_medio[0].material_override as StandardMaterial3D).albedo_color = verde if apoyado else Color(0.30, 0.80, 1.0, 0.95)
	(puntos_dedo_medio[1].material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.86, 0.20, 0.95)


func _ir_a_paso_agarre(nuevo: int) -> void:
	paso_agarre = nuevo
	agarre_va_bien = false
	_limpiar_correccion()
	tiempo_postura_estable = 0.0
	tiempo_en_paso_agarre = 0.0
	tiempo_fallo_agarre = 0.0


func _texto_paso_agarre() -> String:
	if paso_agarre > 0 and mano_der["agarrando"] != "ganchillo":
		return "Postura - Fase 1: Vuelve a tomarlo\nPellizca la parte plana y seguimos donde ibas"
	# Si ya está bien colocado, el texto lo confirma en vez de seguir pidiéndolo.
	var bien: String = "✓ ¡Así está bien! Quédate un momento"
	match paso_agarre:
		1:
			return "Postura - Fase 1 (2/4): Dedo medio\n" + (bien if agarre_va_bien else "Apóyalo debajo del mango")
		2:
			return "Postura - Fase 1 (3/4): Punta a la izquierda\n" + (bien if agarre_va_bien else "Gira la muñeca hasta que la punta mire a tu mano izquierda")
		3:
			return "Postura - Fase 1 (4/4): Mantén el agarre\nNo lo sueltes: %d" % maxi(1, ceili(TIEMPOS_PASO_AGARRE[3] - tiempo_postura_estable))
	return "Postura - Fase 1 (1/4): Toma el ganchillo\nPellizca la parte plana con pulgar e índice y levántalo"


func _actualizar_lista_agarre() -> void:
	var textos: Array[String] = ["1. Pulgar e índice en la parte plana", "2. Dedo medio debajo", "3. Punta a la izquierda", "4. Mantén el agarre"]
	if lista_agarre.is_empty():
		for i in range(4):
			var lbl := Label3D.new()
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.font_size = 22
			lbl.pixel_size = 0.0007
			lbl.outline_size = 6
			lbl.no_depth_test = true
			add_child(lbl)
			lista_agarre.append(lbl)
	# Debajo de la punta del ganchillo: ahí no tapa la mano ni el panel de botones.
	var base: Vector3 = ganchillo.to_global(Vector3(0.0, Y_PUNTA_GANCHILLO, 0.0))
	for i in range(4):
		# La ventanita ya enseña estos pasos; la lista flotante solo repetía lo mismo encima de los botones.
		lista_agarre[i].visible = false
		lista_agarre[i].global_position = base + Vector3(-0.030, -0.070 - 0.020 * float(i), 0.0)
		if i < paso_agarre:
			lista_agarre[i].text = "✓ " + textos[i]
			lista_agarre[i].modulate = Color(0.42, 1.0, 0.62, 1.0)
		elif i == paso_agarre:
			lista_agarre[i].text = "→ " + textos[i]
			lista_agarre[i].modulate = Color(1.0, 0.90, 0.42, 1.0)
		else:
			lista_agarre[i].text = textos[i]
			lista_agarre[i].modulate = Color(0.85, 0.90, 0.95, 0.45)


func _actualizar_guias_agarre_ganchillo() -> void:
	# La lista y el brillo solo existen en la Fase 1 de Postura.
	var en_fase_1: bool = (
		leccion_activa == LeccionActiva.POSTURA
		and not fase_ganchillo_postura_ok
		and not modo_demo
		and not mostrando_resumen
		and not mostrando_transicion
	)
	if not en_fase_1:
		for lbl in lista_agarre:
			lbl.visible = false
		for punto in puntos_dedo_medio:
			punto.visible = false
	if zona_plana_visual == null:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var cil := CylinderMesh.new()
		cil.top_radius = 0.0095
		cil.bottom_radius = 0.0095
		cil.height = 0.026
		zona_plana_visual = MeshInstance3D.new()
		zona_plana_visual.mesh = cil
		zona_plana_visual.material_override = mat
		zona_plana_visual.position = Vector3(0.0, Y_ZONA_PLANA, 0.0)
		ganchillo.add_child(zona_plana_visual)
	zona_plana_visual.visible = en_fase_1 and mano_der["agarrando"] != "ganchillo"
	if zona_plana_visual.visible:
		(zona_plana_visual.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.86, 0.20, 0.45 + sin(tiempo_anim * 5.0) * 0.20)


func _soltar_de_mano(mano: Dictionary) -> void:
	var objeto: String = mano["agarrando"]
	mano["agarrando"] = ""
	mano["tiempo_sin_pinza"] = 0.0
	mano["cooldown_soltar"] = COOLDOWN_SOLTAR
	if objeto == "hilo" and hilo_xr:
		hilo_xr.soltar_punta()


func _soltar_objeto_si_agarrado(nombre: String) -> void:
	for mano in [mano_izq, mano_der]:
		if mano["agarrando"] == nombre:
			_soltar_de_mano(mano)


func _evaluar_botones_3d() -> void:
	var puede_tocar: bool = _puede_tocar()
	if en_inicio:
		var tocado_inicio: MeshInstance3D = _boton_mas_cercano(botones_inicio.values(), 0.060)
		_animar_botones(botones_inicio.values(), tocado_inicio)
		if tocado_inicio and puede_tocar:
			_registrar_toque_boton()
			_pulsar_inicio(botones_inicio.find_key(tocado_inicio))
		return

	if mostrando_transicion and boton_continuar_xr:
		var de_transicion: Array = [boton_continuar_xr, boton_salir_transicion_xr]
		var tocado_t: MeshInstance3D = _boton_mas_cercano(de_transicion, 0.090)
		_animar_botones(de_transicion, tocado_t)
		if tocado_t and puede_tocar:
			_registrar_toque_boton()
			if tocado_t == boton_continuar_xr:
				_confirmar_transicion_nivel()
			else:
				_mostrar_inicio()
		return

	var botones_principales: Array = [
		boton_demo_xr,
		boton_reiniciar_xr,
		boton_resumen_xr,
		boton_pausa_xr,
		boton_repetir_voz_xr,
		boton_menu_xr,
		boton_demo_atras_xr,
		boton_demo_siguiente_xr,
		boton_inicio_xr,
		boton_postura_xr,
		boton_nudo_xr,
		boton_cadeneta_xr,
		boton_pb_xr,
		boton_hilera_xr,
	]
	for b in botones_principales:
		if b:
			var hover: bool = _mano_cerca_de(b, 0.105, true)
			var esc: float = 0.94 if cooldown_boton > 0.0 else (1.08 if hover else 1.0)
			b.scale = Vector3(esc, esc, esc)

	for idx_c in range(botones_color_xr.size()):
		var bc: MeshInstance3D = botones_color_xr[idx_c]
		if bc:
			var hover_c: bool = _mano_cerca_de(bc, 0.072, true)
			var elegido: bool = color_ovillo_actual.is_equal_approx(PALETA_LANAS[idx_c]["color"])
			var esc_c: float = 1.12 if (hover_c or elegido) else 0.96
			bc.scale = Vector3(esc_c, esc_c, esc_c)

	if not puede_tocar:
		return
	var tocado: MeshInstance3D = _boton_mas_cercano(botones_principales + botones_color_xr, 0.070)

	if tocado == null:
		return
	if tocado == boton_menu_xr:
		_registrar_toque_boton()
		if modo_demo:
			_reiniciar_leccion()
		menu_abierto = not _menu_visible()
		if not menu_abierto:
			mostrando_resumen = false
			if en_pausa:
				_alternar_pausa()
	elif tocado == boton_demo_atras_xr:
		_registrar_toque_boton()
		_mover_paso_demo(-1)
	elif tocado == boton_demo_siguiente_xr:
		_registrar_toque_boton()
		_mover_paso_demo(1)
	elif tocado == boton_inicio_xr:
		_registrar_toque_boton()
		_mostrar_inicio()
	elif tocado == boton_pausa_xr:
		_registrar_toque_boton()
		_alternar_pausa()
	elif tocado == boton_repetir_voz_xr:
		_registrar_toque_boton()
		_repetir_voz_ovillin()
	elif tocado == boton_demo_xr:
		_registrar_toque_boton()
		en_pausa = false
		mostrando_resumen = false
		_alternar_modo_demo()
	elif tocado == boton_reiniciar_xr:
		_registrar_toque_boton()
		en_pausa = false
		_reiniciar_actividad()
	elif tocado == boton_resumen_xr:
		_registrar_toque_boton()
		en_pausa = false
		_alternar_resumen()
	elif tocado == boton_postura_xr:
		_registrar_toque_boton()
		en_pausa = false
		_seleccionar_leccion(LeccionActiva.POSTURA)
	elif tocado == boton_nudo_xr:
		_registrar_toque_boton()
		en_pausa = false
		_seleccionar_leccion(LeccionActiva.NUDO_DESLIZADO)
	elif tocado == boton_cadeneta_xr:
		_registrar_toque_boton()
		en_pausa = false
		_seleccionar_leccion(LeccionActiva.CADENETA)
	elif tocado == boton_pb_xr:
		_registrar_toque_boton()
		en_pausa = false
		_seleccionar_leccion(LeccionActiva.PUNTO_BAJO)
	elif tocado == boton_hilera_xr:
		_registrar_toque_boton()
		en_pausa = false
		_iniciar_reto_hilera()
	else:
		for idx_c in range(botones_color_xr.size()):
			if tocado == botones_color_xr[idx_c]:
				_registrar_toque_boton()
				_aplicar_color_lana(PALETA_LANAS[idx_c]["color"])
				break


func _puede_tocar() -> bool:
	if cooldown_boton > 0.0:
		return false
	# Los botones cambian de sitio al abrir otro panel: hay que retirar la mano antes de tocar otro.
	if esperando_soltar_boton:
		if _hay_mano_en(punto_toque_boton, DISTANCIA_SOLTAR_BOTON):
			return false
		esperando_soltar_boton = false
	return true


func _boton_mas_cercano(botones: Array, radio: float) -> MeshInstance3D:
	var elegido: MeshInstance3D = null
	var menor: float = radio
	for boton in botones:
		if boton == null or not boton.is_visible_in_tree():
			continue
		for mano in [mano_izq, mano_der]:
			var seg: XRNode3D = mano["seguimiento"]
			if seg == null or not seg.visible:
				continue
			var distancia: float = minf(mano["punta_indice"].distance_to(boton.global_position), mano["ultimo_punto"].distance_to(boton.global_position))
			if distancia <= menor:
				menor = distancia
				elegido = boton
	return elegido


func _animar_botones(botones: Array, tocado: MeshInstance3D) -> void:
	for boton in botones:
		boton.scale = Vector3.ONE * (0.94 if cooldown_boton > 0.0 and boton == tocado else (1.08 if boton == tocado else 1.0))


func _reiniciar_actividad() -> void:
	# Vuelve a empezar solo lo que se está haciendo; lo ya ganado se conserva.
	if modo_reto_hilera:
		_iniciar_reto_hilera()
	else:
		_seleccionar_leccion(leccion_activa)


func _menu_visible() -> bool:
	return menu_abierto or en_pausa or mostrando_resumen or (_leccion_esta_completada() and not mostrando_transicion)


func _actualizar_enfoque(delta: float) -> void:
	# Mientras se teje solo quedan la lana, Ovillín, la ventanita y dos botones. Lo demás vive en el menú.
	if menu_abierto:
		tiempo_menu += delta
		if cooldown_boton > 0.0:
			tiempo_menu = 0.0
		if tiempo_menu >= SEGUNDOS_MENU_ABIERTO:
			menu_abierto = false
	else:
		tiempo_menu = 0.0
	var menu: bool = _menu_visible() and not mostrando_transicion and not en_inicio and not modo_demo
	if panel_inicio:
		panel_inicio.visible = en_inicio
		if en_inicio:
			var numero: String = progreso_xr.codigo_participante() if progreso_xr else ""
			if etiqueta_participante.text != numero:
				etiqueta_participante.text = numero
	if panel_botones:
		panel_botones.visible = not en_inicio and not mostrando_transicion
	if ovillin_raiz:
		ovillin_raiz.visible = not en_inicio and not mostrando_transicion
	for nodo_demo in [boton_demo_atras_xr, boton_demo_siguiente_xr]:
		if nodo_demo:
			nodo_demo.visible = modo_demo
	var premios: bool = (menu or mostrando_transicion) and not en_inicio
	for nodo in [panel_lecciones, panel_colores, boton_reiniciar_xr, boton_resumen_xr, boton_pausa_xr, boton_repetir_voz_xr]:
		if nodo:
			nodo.visible = menu
	if zona_premios:
		zona_premios.visible = premios
	if tablero_raiz:
		tablero_raiz.visible = premios
	if barra_raiz:
		barra_raiz.visible = premios
	if boton_demo_xr:
		boton_demo_xr.position = Vector3(-0.178, 0.008, 0.004) if menu else Vector3(-0.089, 0.008 if modo_demo else -0.036, 0.004)
	if boton_menu_xr:
		boton_menu_xr.position = Vector3(0.178, -0.078, 0.004) if menu else Vector3(0.089, 0.008 if modo_demo else -0.036, 0.004)
		(boton_menu_xr.get_child(0) as Label3D).text = "Cerrar" if menu else "Menú"
	if boton_menu_xr:
		# Con la etapa ya terminada el menú queda abierto solo; no hay nada que cerrar.
		boton_menu_xr.visible = not (_leccion_esta_completada() and not en_pausa and not mostrando_resumen)
	if base_panel_botones:
		base_panel_botones.mesh = mallas_panel_botones[0 if menu else (2 if modo_demo else 1)]


func _alternar_pausa() -> void:
	en_pausa = not en_pausa
	if en_pausa:
		modo_demo = false
		_ocultar_trayectoria_guia()
		if aro_guia:
			aro_guia.visible = false
		if punto_guia_animado:
			punto_guia_animado.visible = false
	_actualizar_ui_paso()


func _repetir_voz_ovillin() -> void:
	reproduciendo_bienvenida = false
	var repetir: String = ultimo_texto_hablado
	if repetir.is_empty():
		return
	ultimo_texto_hablado = ""
	ultimo_clip_ovillin = ""
	_hablar_ovillin(repetir)


func _alternar_resumen() -> void:
	mostrando_resumen = not mostrando_resumen
	if mostrando_resumen:
		modo_demo = false
	_actualizar_ui_paso()


func _reiniciar_todo() -> void:
	menu_abierto = false
	mostrando_transicion = false
	modo_reto_hilera = false
	siguiente_es_reto_hilera = false
	if panel_transicion:
		panel_transicion.visible = false
	if ovillin_raiz:
		ovillin_raiz.visible = true
	if progreso_xr:
		progreso_xr.reiniciar_niveles_activos()
	if pieza_recompensa:
		pieza_recompensa.visible = false
	for t_clave in trofeos_etapa.keys():
		if trofeos_etapa[t_clave]:
			trofeos_etapa[t_clave].visible = false
	tiempo_celebracion = 0.0
	if celebracion_raiz:
		celebracion_raiz.visible = false
	leccion_activa = LeccionActiva.POSTURA
	_reiniciar_leccion()


func _colocar_aro(aro: MeshInstance3D, pos: Vector3) -> void:
	# De frente a quien mira la palma: el eje del aro (Y) sigue la normal de la palma.
	var eje_y: Vector3 = mano_izq.get("normal_palma", Vector3.BACK)
	var eje_x: Vector3 = mano_izq.get("indice_prox", Vector3.LEFT) - mano_izq.get("menique_prox", Vector3.ZERO)
	eje_x = eje_x - eje_y * eje_x.dot(eje_y)
	if eje_x.length_squared() > 0.000001:
		eje_x = eje_x.normalized()
		aro.global_basis = Basis(eje_x, eje_y, eje_x.cross(eje_y))
	aro.global_position = pos


func _enhebrar_lana_en_mano() -> void:
	# Mantiene la lana en los dedos mientras se muestra el panel de etapa completada.
	if hilo_xr == null or not mano_izq["disponible"]:
		return
	var medio_dedo := func(dedo: String) -> Vector3: return mano_izq[dedo + "_prox"].lerp(mano_izq[dedo + "_inter"], 0.5)
	hilo_xr.actualizar_guia_enhebrado(
		true, true, true,
		medio_dedo.call("menique"), medio_dedo.call("anular"), medio_dedo.call("indice"),
		mano_izq["palma"], medio_dedo.call("medio"), mano_izq["medio_tip"], mano_izq["punta_pulgar"]
	)


func _ocultar_aros_enhebrado() -> void:
	for aro in [aro_enhebrado_1, aro_enhebrado_2, aro_enhebrado_3]:
		if aro:
			aro.visible = false


func _mostrar_transicion_nivel(siguiente: LeccionActiva, estrellas: int, logrado: String, siguiente_desc: String) -> void:
	_soltar_objeto_si_agarrado("hilo")
	_soltar_objeto_si_agarrado("ganchillo")
	mostrando_transicion = true
	_ocultar_aros_enhebrado()
	siguiente_leccion_transicion = siguiente
	estrellas_ultima_etapa = estrellas
	tiempo_auto_continuar = 32.0
	if ovillin_raiz:
		ovillin_raiz.visible = false
	if panel_transicion:
		panel_transicion.visible = true
	if titulo_transicion:
		var est_txt: String = "★".repeat(estrellas) + "☆".repeat(maxi(0, 3 - estrellas))
		titulo_transicion.text = "¡Etapa completada!  %s" % est_txt
	if texto_transicion:
		texto_transicion.text = "Aprendiste: %s\nSiguiente: %s\n(Toca Continuar →)" % [logrado, siguiente_desc]
	_hablar_ovillin("¡Muy bien! Ganaste una recompensa. Cuando termines de leer, toca Continuar.")


func _confirmar_transicion_nivel() -> void:
	mostrando_transicion = false
	if panel_transicion:
		panel_transicion.visible = false
	if ovillin_raiz:
		ovillin_raiz.visible = true
	if siguiente_es_reto_hilera:
		siguiente_es_reto_hilera = false
		_iniciar_reto_hilera()
		return
	match siguiente_leccion_transicion:
		LeccionActiva.NUDO_DESLIZADO:
			_continuar_a_nudo()
		LeccionActiva.CADENETA:
			_continuar_a_cadeneta()
		LeccionActiva.PUNTO_BAJO:
			_continuar_a_punto_bajo()
		_:
			_reiniciar_leccion()
	modo_demo = true
	_ocultar_aros_enhebrado()
	tiempo_demo = 0.0
	demo_parte = -1
	_actualizar_ui_paso()


func _obtener_total_cadenetas() -> int:
	return RETO_ESLABONES_CADENETA if modo_reto_hilera else TOTAL_ESLABONES_CADENETA


func _obtener_total_puntos_bajos() -> int:
	return RETO_PUNTOS_BAJOS if modo_reto_hilera else TOTAL_PUNTOS_BAJOS


func _iniciar_reto_hilera() -> void:
	menu_abierto = false
	_salir_de_inicio()
	modo_reto_hilera = true
	siguiente_es_reto_hilera = false
	mostrando_transicion = false
	mostrando_resumen = false
	modo_demo = false
	if panel_transicion:
		panel_transicion.visible = false
	if ovillin_raiz:
		ovillin_raiz.visible = true
	leccion_activa = LeccionActiva.NUDO_DESLIZADO
	_reiniciar_leccion()
	_reproducir_clip_ovillin(
		"reto_intro",
		"¡Reto final! Elabora una hilera completa: 1 nudo deslizado, 8 cadenetas y 7 puntos bajos."
	)


func _aplicar_color_lana(nuevo_color: Color) -> void:
	color_ovillo_actual = nuevo_color
	if material_ovillo:
		material_ovillo.albedo_color = color_ovillo_actual
	if hilo_xr:
		hilo_xr.cambiar_color_lana(color_ovillo_actual)
	if guia_manos:
		guia_manos.cambiar_color(color_ovillo_actual)
	MaterialesVisualesXR.actualizar_color_pieza_recompensa(pieza_recompensa, color_ovillo_actual)


func _seleccionar_leccion(nueva_leccion: LeccionActiva) -> void:
	modo_reto_hilera = false
	siguiente_es_reto_hilera = false
	menu_abierto = false
	_salir_de_inicio()
	leccion_activa = nueva_leccion
	_reiniciar_leccion()


func _etapa_clave() -> String:
	if modo_reto_hilera:
		return "hilera"
	match leccion_activa:
		LeccionActiva.POSTURA:
			return "postura"
		LeccionActiva.NUDO_DESLIZADO:
			return "nudo"
		LeccionActiva.CADENETA:
			return "cadeneta"
		LeccionActiva.PUNTO_BAJO:
			return "punto_bajo"
	return "postura"


func _leccion_esta_completada() -> bool:
	match leccion_activa:
		LeccionActiva.POSTURA:
			return paso_postura == PasoPostura.COMPLETADO
		LeccionActiva.NUDO_DESLIZADO:
			return paso_actual == PasoLeccion.COMPLETADO
		LeccionActiva.CADENETA:
			return paso_cadeneta == PasoCadeneta.COMPLETADO
		LeccionActiva.PUNTO_BAJO:
			return paso_punto_bajo == PasoPuntoBajo.COMPLETADO
	return false


func _disparar_correccion(clave_error: String, texto_aviso: String) -> void:
	alerta_correccion = texto_aviso
	tiempo_alerta_correccion = 2.6
	_actualizar_color_borde_tablero()
	if cooldown_alerta_sonido <= 0.0:
		cooldown_alerta_sonido = 2.2
		if progreso_xr:
			progreso_xr.registrar_error(_etapa_clave(), clave_error)
		if sonido_xr:
			sonido_xr.reproducir_alerta()


func _limpiar_correccion() -> void:
	alerta_correccion = ""
	tiempo_alerta_correccion = 0.0
	_actualizar_color_borde_tablero()


func _hay_mano_en(punto: Vector3, radio: float) -> bool:
	for mano in [mano_izq, mano_der]:
		var seg: XRNode3D = mano["seguimiento"]
		if seg and seg.visible and minf(mano["punta_indice"].distance_to(punto), mano["ultimo_punto"].distance_to(punto)) <= radio:
			return true
	return false


func _registrar_toque_boton() -> void:
	cooldown_boton = COOLDOWN_BOTONES
	# Se recuerda dónde está el dedo que tocó: el siguiente toque vale cuando se haya retirado.
	esperando_soltar_boton = false
	var visibles: Array = botones_inicio.values() + [boton_continuar_xr, boton_salir_transicion_xr, boton_menu_xr, boton_demo_xr, boton_pausa_xr, boton_postura_xr, boton_hilera_xr, boton_resumen_xr, boton_repetir_voz_xr] + botones_color_xr
	var menor: float = 0.45
	for mano in [mano_izq, mano_der]:
		var seg: XRNode3D = mano["seguimiento"]
		if seg == null or not seg.visible:
			continue
		for boton in visibles:
			if boton and boton.is_visible_in_tree() and mano["punta_indice"].distance_to(boton.global_position) < menor:
				menor = mano["punta_indice"].distance_to(boton.global_position)
				esperando_soltar_boton = true
				punto_toque_boton = mano["punta_indice"]
	if sonido_xr:
		sonido_xr.reproducir_clic()


func _alternar_modo_demo() -> void:
	menu_abierto = false
	if modo_demo:
		_reiniciar_leccion()
		return

	modo_demo = true
	_ocultar_aros_enhebrado()
	tiempo_demo = 0.0
	demo_parte = -1
	_limpiar_correccion()
	_soltar_objeto_si_agarrado("ovillo")
	_soltar_objeto_si_agarrado("ganchillo")
	_soltar_objeto_si_agarrado("hilo")
	ovillo.transform = tf_inicial_ovillo
	if aro_guia:
		aro_guia.visible = false
	if punto_guia_animado:
		punto_guia_animado.visible = false
	_ocultar_trayectoria_guia()
	_actualizar_ui_paso()


func _tramo_guia_paso() -> Array:
	# Qué trozo de qué demostración enseña el paso actual: [lección, inicio, fin]. Vacío si no hace falta.
	match leccion_activa:
		LeccionActiva.POSTURA:
			var parte: int = 8
			if not fase_ganchillo_postura_ok:
				if paso_agarre == 3:
					return []
				parte = paso_agarre
			elif not prepara_mano_ok:
				parte = 4
			elif not enhebrado_menique_ok:
				parte = 5
			elif not enhebrado_anular_ok:
				parte = 6
			elif not enhebrado_indice_ok:
				parte = 7
			return ["postura", float(parte) / 9.0, float(parte + 1) / 9.0]
		LeccionActiva.NUDO_DESLIZADO:
			var tramos: Array = [[0.0, 0.05], [0.0, 0.29], [0.28, 0.40], [0.40, 0.515], [0.45, 0.63], [0.55, 0.75], [0.75, 0.88], [0.87, 0.985]]
			return ["nudo", tramos[paso_actual][0], tramos[paso_actual][1]]
		LeccionActiva.CADENETA:
			if paso_cadeneta == PasoCadeneta.ENHEBRAR_DEDOS:
				if paso_agarre_tejer == 0:
					return []
				var parte_c: float = float(mini(paso_agarre_tejer, 3) - 1)
				return ["cadeneta", parte_c / 6.0, (parte_c + 1.0) / 6.0]
			return ["cadeneta", 3.0 / 6.0, 4.0 / 6.0] if paso_cadeneta == PasoCadeneta.TOMAR_LAZADA else ["cadeneta", 4.0 / 6.0, 5.0 / 6.0]
		LeccionActiva.PUNTO_BAJO:
			if paso_punto_bajo == PasoPuntoBajo.ENHEBRAR_DEDOS:
				match paso_agarre_tejer:
					0:
						return []
					1, 2:
						return ["cadeneta", float(paso_agarre_tejer - 1) / 6.0, float(paso_agarre_tejer) / 6.0]
				return ["punto_bajo", 0.0, 1.0 / 6.0]
			return ["punto_bajo", float(paso_punto_bajo) / 6.0, float(paso_punto_bajo + 1) / 6.0]
	return []


func _duracion_demo_de(leccion: String) -> float:
	match leccion:
		"nudo":
			return DURACION_CICLO_DEMO_NUDO
		"cadeneta":
			return DURACION_CICLO_DEMO_CADENETA
		"punto_bajo":
			return DURACION_CICLO_DEMO_PB
	return DURACION_CICLO_DEMO


func _actualizar_ventana_guia(delta: float) -> void:
	# Ventanita "Así se hace". En lo nuevo se ve desde el principio; en lo ya hecho y en el reto, solo si el paso cuesta.
	var practicando: bool = not (en_inicio or modo_demo or en_pausa or mostrando_resumen or mostrando_transicion or _leccion_esta_completada())
	var tramo: Array = _tramo_guia_paso() if practicando else []
	if tramo.is_empty():
		clave_guia = ""
		if guia_manos:
			guia_manos.ocultar()
		return
	var ya_hechos: int = hilo_xr.cantidad_cadenetas if leccion_activa == LeccionActiva.CADENETA else (hilo_xr.cantidad_puntos_bajos if leccion_activa == LeccionActiva.PUNTO_BAJO else 0)
	var clave: String = "%s_%.3f_%d" % [tramo[0], tramo[1], ya_hechos]
	if clave != clave_guia:
		clave_guia = clave
		tiempo_en_guia = 0.0
	tiempo_en_guia += delta
	var espera: float = 12.0 if modo_reto_hilera else (8.0 if ya_hechos >= 1 else 0.0)
	if tiempo_en_guia < espera:
		if guia_manos:
			guia_manos.ocultar()
		return
	if guia_manos == null:
		guia_manos = GuiaManosXR.new()
		estacion.add_child(guia_manos)
		guia_manos.preparar(ganchillo, zona_plana_visual)
		guia_manos.cambiar_color(color_ovillo_actual)
	var va_bien: bool = agarre_va_bien if (leccion_activa == LeccionActiva.POSTURA and not fase_ganchillo_postura_ok) else (nudo_va_bien and leccion_activa != LeccionActiva.POSTURA)
	guia_manos.mostrar(clave, tramo[0], Vector2(tramo[1], tramo[2]), _duracion_demo_de(tramo[0]), va_bien, delta)


func _obtener_duracion_demo() -> float:
	match leccion_activa:
		LeccionActiva.NUDO_DESLIZADO:
			return DURACION_CICLO_DEMO_NUDO
		LeccionActiva.CADENETA:
			return DURACION_CICLO_DEMO_CADENETA
		LeccionActiva.PUNTO_BAJO:
			return DURACION_CICLO_DEMO_PB
	return DURACION_CICLO_DEMO


func _leccion_demo() -> String:
	match leccion_activa:
		LeccionActiva.NUDO_DESLIZADO:
			return "nudo"
		LeccionActiva.CADENETA:
			return "cadeneta"
		LeccionActiva.PUNTO_BAJO:
			return "punto_bajo"
	return "postura"


func _fase_demo() -> float:
	if demo_parte < 0:
		return fmod(tiempo_demo / _obtener_duracion_demo(), 1.0)
	# Un solo paso repetido, con una pausa corta al final.
	var cortes: Array = Contenidos.CORTES_DEMO[_leccion_demo()]
	var dura: float = _obtener_duracion_demo() * (float(cortes[demo_parte + 1]) - float(cortes[demo_parte]))
	var t: float = fmod(tiempo_demo, dura + 0.6)
	return lerpf(cortes[demo_parte], float(cortes[demo_parte + 1]) - 0.002, clampf(t / dura, 0.0, 1.0))


func _parte_demo() -> int:
	if demo_parte >= 0:
		return demo_parte
	var cortes: Array = Contenidos.CORTES_DEMO[_leccion_demo()]
	var fase: float = _fase_demo()
	for i in range(cortes.size() - 2, 0, -1):
		if fase >= float(cortes[i]):
			return i
	return 0


func _mover_paso_demo(cambio: int) -> void:
	var total: int = Contenidos.DEMOS[_leccion_demo()].size()
	demo_parte = posmod(_parte_demo() + cambio, total)
	tiempo_demo = 0.0
	_actualizar_mensaje_general()


func _actualizar_modo_demo(delta: float) -> void:
	tiempo_demo += delta
	var fase: float = _fase_demo()
	if demo_manos == null:
		demo_manos = DemoManosXR.new()
		hilo_xr.add_child(demo_manos)
	if hilo_xr:
		if leccion_activa == LeccionActiva.POSTURA:
			demo_manos.postura(fase, hilo_xr, ganchillo)
		elif leccion_activa == LeccionActiva.PUNTO_BAJO:
			demo_manos.punto_bajo(fase, hilo_xr, ganchillo)
		elif leccion_activa == LeccionActiva.CADENETA:
			demo_manos.cadeneta(fase, hilo_xr, ganchillo)
		else:
			demo_manos.nudo(fase, hilo_xr, ganchillo)
	if barra_relleno:
		barra_relleno.visible = true
		barra_relleno.scale.x = clampf(fase, 0.02, 1.0)
		barra_relleno.position.x = -ANCHO_BARRA_PROGRESO * (1.0 - barra_relleno.scale.x) * 0.5


func _mano_cerca_de(boton: MeshInstance3D, radio: float, permitir_con_objeto: bool = false) -> bool:
	if boton == null or not boton.is_visible_in_tree():
		return false

	for mano in [mano_izq, mano_der]:
		var seg: XRNode3D = mano["seguimiento"]
		if seg and seg.visible and (permitir_con_objeto or mano["agarrando"] == ""):
			if mano["punta_indice"].distance_to(boton.global_position) <= radio:
				return true
			if mano["ultimo_punto"].distance_to(boton.global_position) <= radio:
				return true
	return false


func _evaluar_paso_leccion(delta: float) -> void:
	if hilo_xr == null:
		return

	if cooldown_paso_crochet > 0.0:
		cooldown_paso_crochet = maxf(0.0, cooldown_paso_crochet - delta)

	var punta_ganchillo: Vector3 = ganchillo.to_global(Vector3(0.0, Y_PUNTA_GANCHILLO, 0.0))

	if leccion_activa == LeccionActiva.POSTURA:
		_evaluar_paso_postura(delta)
		return

	if leccion_activa == LeccionActiva.PUNTO_BAJO:
		_evaluar_paso_punto_bajo(punta_ganchillo, delta)
		return

	if leccion_activa == LeccionActiva.CADENETA:
		_evaluar_paso_cadeneta(punta_ganchillo, delta)
		return

	_evaluar_paso_nudo(punta_ganchillo, delta)


func _evaluar_paso_nudo(punta_ganchillo: Vector3, delta: float) -> void:
	# 8 pasos, como con lana real. Un paso logrado no se pierde: si algo se suelta, se sigue donde iba.
	if paso_actual == PasoLeccion.COMPLETADO:
		if tiempo_transicion_cadeneta > 0.0:
			tiempo_transicion_cadeneta -= delta
			if tiempo_transicion_cadeneta <= 0.0:
				_continuar_a_cadeneta()
		return

	if cooldown_correccion_postura > 0.0:
		cooldown_correccion_postura = maxf(0.0, cooldown_correccion_postura - delta)
	tiempo_en_paso_nudo += delta
	_actualizar_cruce_sujeto()
	if paso_actual > PasoLeccion.SUJETAR_CRUCE:
		if mano_izq["disponible"] and cruce_sujeto and not hilo_xr.hebras_sueltas:
			hilo_xr.actualizar_cruce_nudo(_punto_cruce_izq(), delta)
		_devolver_ganchillo_a_mesa(delta)

	var con_lana: bool = mano_der["agarrando"] == "hilo"
	var con_gancho: bool = mano_der["agarrando"] == "ganchillo"
	var cumple: bool = false
	var aviso: String = ""
	match paso_actual:
		PasoLeccion.ESTIRAR_HILO:
			if con_lana and mano_izq["disponible"]:
				var punta_lana: Vector3 = hilo_xr.obtener_punta_global()
				cumple = punta_lana.distance_to(_punto_en_indice_izq(punta_lana)) <= DIST_LANA_SOBRE_INDICE
				aviso = "Acerca la lana a la yema de tu índice"

		PasoLeccion.FORMAR_LAZO:
			if mano_izq["disponible"]:
				hilo_xr.actualizar_vuelta_dedo(mano_izq["indice_inter"], mano_izq["indice_tip"], con_lana)
			cumple = hilo_xr.progreso_trazo_lazo >= 0.99
			aviso = "Sigue dando la vuelta hasta cruzar la lana" if con_lana else "Vuelve a tomar la punta de la lana"

		PasoLeccion.SUJETAR_CRUCE:
			if mano_izq["disponible"]:
				hilo_xr.actualizar_vuelta_dedo(mano_izq["indice_inter"], mano_izq["indice_tip"], false)
			cumple = cruce_sujeto
			aviso = "Junta pulgar e índice sobre el cruce"

		PasoLeccion.METER_GANCHILLO:
			cumple = con_gancho and cruce_sujeto and _ganchillo_dentro_del_lazo(punta_ganchillo, 0.012)
			if con_gancho:
				aviso = "Pasa la punta por dentro del lazo"

		PasoLeccion.ENGANCHAR_HEBRA:
			if con_gancho and cruce_sujeto:
				_evaluar_atrapar_hebra(punta_ganchillo, delta)
				aviso = "Pasa el gancho detrás de la hebra brillante" if fase_hebra == 0 else "Ahora jala el ganchillo hacia ti"
			cumple = fase_hebra == 3

		PasoLeccion.SACAR_LAZADA:
			if con_gancho and cruce_sujeto:
				_revisar_salida_por_lazo(punta_ganchillo)
				var fuera: float = hilo_xr.profundidad_en_lazo(punta_ganchillo)
				hilo_xr.actualizar_salida_nudo(clampf(fuera / DIST_SACAR_HEBRA, 0.0, 1.0))
				cumple = salio_por_dentro and fuera >= DIST_SACAR_HEBRA
				if fuera > 0.0 and not salio_por_dentro:
					aviso = "Sácala por dentro del lazo"
				else:
					aviso = "Trae el ganchillo hacia ti"

		PasoLeccion.TOMAR_HEBRAS:
			if mano_izq["disponible"]:
				var pulgar: Vector3 = mano_izq["punta_pulgar"]
				var abertura: float = pulgar.distance_to(_punto_en_indice_izq(pulgar))
				if abertura >= SEPARACION_DEDOS_ABIERTOS:
					# Suelta el cruce: las dos hebras quedan colgando del ganchillo.
					izq_se_abrio = true
					hilo_xr.hebras_sueltas = true
				var cerca: bool = hilo_xr.distancia_a_las_dos_hebras(_punto_cruce_izq()) <= DIST_TOMAR_HEBRAS
				cumple = con_gancho and izq_se_abrio and cerca and abertura <= DIST_PULGAR_CRUCE
				if not izq_se_abrio:
					aviso = "Abre los dedos y suelta el lazo"
				else:
					aviso = "Pellizca las dos hebras debajo del nudo"

		PasoLeccion.AJUSTAR_NUDO:
			aviso = _evaluar_jalar_hebras(con_gancho)
			cumple = hilo_xr.factor_ajuste >= 0.94

	if paso_actual > PasoLeccion.SUJETAR_CRUCE and paso_actual < PasoLeccion.TOMAR_HEBRAS and mano_izq["disponible"] and not cruce_sujeto and not cumple:
		aviso = "No sueltes el cruce"

	nudo_va_bien = cumple
	var voz_libre: bool = reproductor_voz_ovillin == null or not reproductor_voz_ovillin.playing
	# Los mensajes se refrescan cada 0,2 s: se espera un poco para saber si la voz del paso ya empezó.
	var voz_lista: bool = tiempo_en_paso_nudo >= 0.5 and (voz_libre or tiempo_en_paso_nudo >= ESPERA_MAXIMA_VOZ)
	if voz_libre:
		fase_hebra_texto = fase_hebra
	if cumple:
		_registrar_error_postura("", delta)
		tiempo_nudo_bien += delta
		if voz_lista and tiempo_nudo_bien >= TIEMPOS_PASO_NUDO[paso_actual]:
			_completar_paso_nudo()
		return

	tiempo_nudo_bien = maxf(0.0, tiempo_nudo_bien - delta * 0.5)
	# Primero se deja intentar con calma; después se corrige una sola cosa a la vez.
	if voz_libre and tiempo_en_paso_nudo >= 4.0:
		_registrar_error_postura(aviso, delta)


func _completar_paso_nudo() -> void:
	var nombres: Array[String] = ["acercar_indice", "enrollar_dedo", "sujetar_cruce", "meter_ganchillo", "enganchar_hebra", "sacar_lazada", "tomar_hebras", "ajustar_nudo"]
	if progreso_xr:
		progreso_xr.registrar_paso_completado(_etapa_clave(), nombres[paso_actual])
	_limpiar_correccion()
	match paso_actual:
		PasoLeccion.ESTIRAR_HILO:
			hilo_xr.iniciar_trazo_lazo()
		PasoLeccion.SUJETAR_CRUCE:
			hilo_xr.formar_lazo_en_cruce(_punto_cruce_izq(), _normal_lazo_hacia_derecha())
			_soltar_objeto_si_agarrado("hilo")
		PasoLeccion.SACAR_LAZADA:
			hilo_xr.iniciar_ajuste_en_ganchillo(ganchillo)
			izq_se_abrio = false
		PasoLeccion.TOMAR_HEBRAS:
			hilo_xr.hebras_sueltas = false
			hebras_tomadas = true
			ajuste_guardado = 0.0
			dist_tiron_base = -1.0
		PasoLeccion.AJUSTAR_NUDO:
			hilo_xr.actualizar_progreso_ajuste(1.0)
			_ocultar_trayectoria_guia()
			if modo_reto_hilera:
				_continuar_a_cadeneta()
				_reproducir_clip_ovillin("reto_cadeneta", "¡Excelente nudo! Ahora teje 8 cadenetas base.")
				return
			paso_actual = PasoLeccion.COMPLETADO
			var est_nudo: int = progreso_xr.registrar_etapa_completada("nudo") if progreso_xr else 3
			_desbloquear_recompensa("nudo")
			_lanzar_celebracion()
			if sonido_xr:
				sonido_xr.reproducir_exito()
			_actualizar_ui_paso()
			_mostrar_transicion_nivel(
				LeccionActiva.CADENETA,
				est_nudo,
				"Formar el lazo en tu dedo, sacar la hebra y ajustar el nudo deslizado",
				"2. Cadeneta (agarre para tejer + 3 cadenas)"
			)
			return
	paso_actual = (paso_actual + 1) as PasoLeccion
	_reiniciar_tiempos_paso_nudo()
	if sonido_xr:
		_festejar_paso()
	_actualizar_ui_paso()


func _evaluar_atrapar_hebra(punta_ganchillo: Vector3, delta: float) -> void:
	var fondo: float = hilo_xr.profundidad_en_lazo(punta_ganchillo)
	if fase_hebra == 3:
		# Ya va en el ganchillo: puede seguir jalando de corrido, sin esperar a la voz.
		_revisar_salida_por_lazo(punta_ganchillo)
		hilo_xr.actualizar_salida_nudo(clampf(fondo / DIST_SACAR_HEBRA, 0.0, 1.0))
		return

	var separacion: float = hilo_xr.distancia_a_hebra_trabajo(ganchillo.to_global(Vector3(0.0, 0.030, 0.0)), punta_ganchillo)
	if fase_hebra == 0:
		if separacion <= TOLERANCIA_HEBRA and _ganchillo_dentro_del_lazo(punta_ganchillo, PASADA_TRAS_HEBRA):
			fase_hebra = 1
			fondo_gancho = fondo
			if sonido_xr:
				sonido_xr.reproducir_clic()
	else:
		fondo_gancho = minf(fondo_gancho, fondo)
		if separacion > DIST_HEBRA_ESCAPA:
			fase_hebra = 0
			_corregir_nudo_ya("Se escapó la hebra. Vuelve a pasar el gancho por detrás", "hebra_escapada")
		elif fondo - fondo_gancho >= JALON_ATRAPAR:
			fase_hebra = 3
			hilo_xr.enganchar_con_ganchillo(ganchillo)
			salio_por_dentro = false
			punta_nudo_previa = Vector3.ZERO
			_revisar_salida_por_lazo(punta_ganchillo)
			if sonido_xr:
				sonido_xr.reproducir_clic()
			return
	# En cuanto el gancho pasa detrás, la hebra se mete en su boca: se ve que ya se puede jalar.
	hilo_xr.poner_abrazo_hebra(1.0 if fase_hebra == 1 else 0.0, ganchillo.to_global(Vector3(0.0, 0.054, 0.0)), delta)


func _evaluar_jalar_hebras(con_gancho: bool) -> String:
	# El nudo se cierra solo mientras los dedos sujetan las dos hebras y las alejan del ganchillo. Se puede jalar varias veces.
	if not mano_izq["disponible"]:
		dist_tiron_base = -1.0
		return ""
	if hebras_tomadas and not cruce_sujeto:
		hebras_tomadas = false
		hilo_xr.hebras_sueltas = true
	elif not hebras_tomadas and cruce_sujeto and hilo_xr.distancia_a_las_dos_hebras(_punto_cruce_izq()) <= DIST_TOMAR_HEBRAS:
		hebras_tomadas = true
		hilo_xr.hebras_sueltas = false
		dist_tiron_base = -1.0
	if not hebras_tomadas or not con_gancho:
		dist_tiron_base = -1.0
		return "Pellizca las dos hebras debajo del nudo" if not hebras_tomadas else ""
	var separacion: float = ganchillo.to_global(Vector3(0.0, 0.042, 0.0)).distance_to(_punto_cruce_izq())
	if dist_tiron_base < 0.0:
		dist_tiron_base = separacion
		ajuste_guardado = hilo_xr.factor_ajuste
	dist_tiron_base = minf(dist_tiron_base, separacion)
	# Se queda en 95 % hasta confirmar: el último tramo cierra el nudo.
	hilo_xr.actualizar_progreso_ajuste(minf(ajuste_guardado + (separacion - dist_tiron_base) / RECORRIDO_TIRON_AJUSTE, 0.95))
	return "Jala las dos hebras hacia abajo"


func _corregir_nudo_ya(texto: String, clave: String) -> void:
	# Corrección inmediata: solo sirve si se dice justo cuando ocurre.
	alerta_correccion = texto
	tiempo_alerta_correccion = 3.6
	cooldown_correccion_postura = COOLDOWN_CORRECCION
	ultimo_texto_hablado = ""
	ultimo_clip_ovillin = ""
	_hablar_ovillin(texto)
	if progreso_xr and not clave.is_empty():
		progreso_xr.registrar_error(_etapa_clave(), clave)


func _corregir_si_toca(texto: String, clave: String) -> void:
	# Con clave vacía avisa sin restar estrellas (por ejemplo, si el visor pierde la mano un momento).
	# Igual que _corregir_nudo_ya, pero sin repetirse mientras el aviso sigue en pantalla.
	if alerta_correccion != texto:
		_corregir_nudo_ya(texto, clave)


func _reiniciar_tiempos_paso_nudo() -> void:
	fase_hebra = 0
	fase_hebra_texto = 0
	tiempo_en_paso_nudo = 0.0
	tiempo_nudo_bien = 0.0
	tiempo_sin_ganchillo_nudo = 0.0
	nudo_va_bien = false


func _punto_en_indice_izq(desde: Vector3) -> Vector3:
	return Geometry3D.get_closest_point_to_segment(desde, mano_izq["indice_inter"], mano_izq["indice_tip"])


func _punto_cruce_izq() -> Vector3:
	return (mano_izq["punta_pulgar"] as Vector3).lerp(mano_izq["indice_tip"], 0.5)


func _actualizar_cruce_sujeto() -> void:
	if not mano_izq["disponible"]:
		return
	var pulgar: Vector3 = mano_izq["punta_pulgar"]
	var separacion: float = pulgar.distance_to(_punto_en_indice_izq(pulgar))
	cruce_sujeto = separacion <= (DIST_PULGAR_SUELTA_CRUCE if cruce_sujeto else DIST_PULGAR_CRUCE)


func _normal_lazo_hacia_derecha() -> Vector3:
	# El lazo se abre hacia la mano derecha y hacia los ojos: se ve bien y el ganchillo entra de forma natural.
	var cam := get_viewport().get_camera_3d()
	var derecha: Vector3 = cam.global_basis.x if cam else Vector3.RIGHT
	derecha.y = 0.0
	derecha = derecha.normalized() if derecha.length_squared() > 0.001 else Vector3.RIGHT
	return (derecha + derecha.cross(Vector3.UP)).normalized()


func _ganchillo_dentro_del_lazo(punta_ganchillo: Vector3, pasada: float) -> bool:
	# La cabeza del ganchillo atraviesa el hueco del lazo y la punta asoma por el otro lado.
	return (
		hilo_xr.profundidad_en_lazo(punta_ganchillo) <= -pasada
		and hilo_xr.distancia_cruce_plano(ganchillo.to_global(Vector3(0.0, -0.015, 0.0)), punta_ganchillo) <= TOLERANCIA_DENTRO_LAZO
	)


func _revisar_salida_por_lazo(punta_ganchillo: Vector3) -> void:
	# Mira por dónde cruza la punta el plano del lazo, medido respecto al lazo (la mano izquierda también se mueve).
	var relativa: Vector3 = punta_ganchillo - hilo_xr.obtener_centro_lazo_global()
	if punta_nudo_previa != Vector3.ZERO:
		var previa: Vector3 = hilo_xr.obtener_centro_lazo_global() + punta_nudo_previa
		var antes: float = hilo_xr.profundidad_en_lazo(previa)
		var ahora: float = hilo_xr.profundidad_en_lazo(punta_ganchillo)
		if ahora <= 0.0:
			salio_por_dentro = false
		elif antes <= 0.0:
			salio_por_dentro = hilo_xr.distancia_cruce_plano(previa, punta_ganchillo) <= TOLERANCIA_DENTRO_LAZO + 0.006
	punta_nudo_previa = relativa


func _devolver_ganchillo_a_mesa(delta: float) -> void:
	# Si se cae antes de atrapar la hebra, vuelve a la mesa para tomarlo con facilidad.
	if mano_der["agarrando"] == "ganchillo" or paso_actual > PasoLeccion.ENGANCHAR_HEBRA or fase_hebra == 3:
		tiempo_sin_ganchillo_nudo = 0.0
		return
	tiempo_sin_ganchillo_nudo += delta
	if tiempo_sin_ganchillo_nudo >= TIEMPO_VOLVER_A_MESA:
		ganchillo.transform = tf_inicial_ganchillo


func _texto_paso_nudo(pct: int) -> String:
	var titulo: String = Contenidos.NUDO_TITULOS[paso_actual]
	var ayuda: String = Contenidos.NUDO_AYUDAS[paso_actual]
	if paso_actual == PasoLeccion.ENGANCHAR_HEBRA and fase_hebra_texto == 1:
		titulo = "Jala la hebra"
		ayuda = "Trae el ganchillo hacia ti: la hebra brillante viene con él"
	if nudo_va_bien:
		ayuda = "✓ ¡Así está bien! Quédate un momento"
	elif paso_actual > PasoLeccion.METER_GANCHILLO and mano_der["agarrando"] != "ganchillo":
		ayuda = "Vuelve a tomar el ganchillo y seguimos donde ibas"
	elif paso_actual == PasoLeccion.AJUSTAR_NUDO and not hebras_tomadas:
		ayuda = "Vuelve a pellizcar las dos hebras y sigue jalando"
	return "Nudo (%d/8 - %d%%): %s\n%s" % [paso_actual + 1, pct, titulo, ayuda]


func _dedo_doblado(muneca: Vector3, inter: Vector3, tip: Vector3) -> bool:
	return tip.distance_to(muneca) <= inter.distance_to(muneca) * FACTOR_DEDO_DOBLADO


func _lateral_dedo(prox: Vector3, inter: Vector3, tip: Vector3, origen: Vector3, eje_lat: Vector3, eje_alto: Vector3, altura: float) -> float:
	# Un dedo doblado baja la yema: en ese caso su punto más alto es la articulación intermedia.
	var alto: Vector3 = tip if (tip - inter).dot(eje_alto) > 0.0 else inter
	var y0: float = (prox - origen).dot(eje_alto)
	var y1: float = (alto - origen).dot(eje_alto)
	var u: float = clampf((altura - y0) / maxf(0.005, y1 - y0), 0.0, 1.0)
	return lerpf((prox - origen).dot(eje_lat), (alto - origen).dot(eje_lat), u)


func _evaluar_enganche_mano_izquierda(delta: float, tiempo_req: float) -> bool:
	var ocultar_aros: bool = (
		not (leccion_activa == LeccionActiva.POSTURA and prepara_mano_ok)
		or not mano_izq.get("disponible", false)
		or modo_demo
		or mostrando_transicion
		or paso_postura == PasoPostura.COMPLETADO
	)
	if ocultar_aros:
		if aro_enhebrado_1:
			aro_enhebrado_1.visible = false
		if aro_enhebrado_2:
			aro_enhebrado_2.visible = false
		if aro_enhebrado_3:
			aro_enhebrado_3.visible = false

	# Fase 1: solo usa la mano derecha, así que avanza aunque la izquierda no esté a la vista.
	if leccion_activa == LeccionActiva.POSTURA and not fase_ganchillo_postura_ok:
		if _evaluar_agarre_ganchillo(delta):
			tiempo_postura_estable = 0.0
			fase_ganchillo_postura_ok = true
			cooldown_enhebrado_dedo = 0.55
			_soltar_objeto_si_agarrado("ganchillo")
			ganchillo.transform = tf_inicial_ganchillo
			if sonido_xr:
				_festejar_paso()
			_actualizar_ui_paso()
		return false

	if not mano_izq["disponible"]:
		tiempo_postura_estable = maxf(0.0, tiempo_postura_estable - delta)
		tiempo_enhebrado_dedo = 0.0
		return false

	var p_men: Vector3 = mano_izq.get("menique", mano_izq.get("palma", Vector3.ZERO))
	var p_anu: Vector3 = mano_izq.get("anular_punta", mano_izq.get("palma", Vector3.ZERO))
	var p_med: Vector3 = mano_izq.get("medio", p_anu)
	var p_med_p: Vector3 = mano_izq.get("medio_punta", p_med)
	var p_pul: Vector3 = mano_izq.get("punta_pulgar", mano_izq.get("palma", Vector3.ZERO))
	var p_ind: Vector3 = mano_izq.get("punta_indice", Vector3.ZERO)
	var p_pal: Vector3 = mano_izq.get("palma", Vector3.ZERO)

	# Puntos medios PROXIMAL-INTERMEDIATE reales (calculados antes del cooldown para Punto 3 y 4)
	var c_muneca: Vector3 = mano_izq.get("muneca", p_pal)
	var c_ind_prox: Vector3 = mano_izq.get("indice_prox", p_ind)
	var c_ind_inter: Vector3 = mano_izq.get("indice_inter", p_ind)
	var c_med_prox: Vector3 = mano_izq.get("medio_prox", p_med)
	var c_med_inter: Vector3 = mano_izq.get("medio_inter", p_med)
	var c_med_tip: Vector3 = mano_izq.get("medio_tip", p_med_p)
	var c_anu_prox: Vector3 = mano_izq.get("anular_prox", p_anu)
	var c_anu_inter: Vector3 = mano_izq.get("anular_inter", p_anu)
	var c_men_prox: Vector3 = mano_izq.get("menique_prox", p_men)
	var c_men_inter: Vector3 = mano_izq.get("menique_inter", p_men)
	var c_n_palma: Vector3 = mano_izq.get("normal_palma", (c_men_prox - c_muneca).cross(c_ind_prox - c_muneca).normalized())
	if c_n_palma.length_squared() < 0.0001:
		c_n_palma = Vector3.BACK
	var c_mid_men: Vector3 = c_men_prox.lerp(c_men_inter, 0.5)
	var c_mid_anu: Vector3 = c_anu_prox.lerp(c_anu_inter, 0.5)
	var c_mid_med: Vector3 = c_med_prox.lerp(c_med_inter, 0.5)
	var c_mid_ind: Vector3 = c_ind_prox.lerp(c_ind_inter, 0.5)
	var c_ancho: float = maxf(0.050, c_ind_prox.distance_to(c_men_prox))
	var c_pos_1: Vector3 = c_mid_men.lerp(c_mid_anu, 0.5)
	var c_pos_2: Vector3 = c_mid_med + c_n_palma * (c_ancho * FACTOR_OFFSET_PALMA_ANCHO_MANO)
	var c_pos_3: Vector3 = c_mid_ind - c_n_palma * (c_ancho * FACTOR_OFFSET_DORSO_ANCHO_MANO)
	var c_radio: float = minf(c_ancho * FACTOR_RADIO_ARO_ANCHO_MANO, minf(c_pos_1.distance_to(c_pos_2), c_pos_2.distance_to(c_pos_3)) * 0.44)

	if cooldown_enhebrado_dedo > 0.0:
		cooldown_enhebrado_dedo = maxf(0.0, cooldown_enhebrado_dedo - delta)
		if leccion_activa == LeccionActiva.POSTURA and prepara_mano_ok and not ocultar_aros:
			pos_aro_1_compartida = c_pos_1
			pos_aro_2_compartida = c_pos_2
			pos_aro_3_compartida = c_pos_3
			if aro_enhebrado_1:
				_colocar_aro(aro_enhebrado_1, c_pos_1)
				_actualizar_estado_aro(aro_enhebrado_1, "1", "completado" if enhebrado_menique_ok else "activo", Color(0.24, 0.78, 1.0, 0.90), c_radio)
			if aro_enhebrado_2:
				_colocar_aro(aro_enhebrado_2, c_pos_2)
				_actualizar_estado_aro(aro_enhebrado_2, "2", "completado" if enhebrado_anular_ok else ("activo" if enhebrado_menique_ok else "tenue"), Color(1.0, 0.80, 0.25, 0.90), c_radio)
			if aro_enhebrado_3:
				_colocar_aro(aro_enhebrado_3, c_pos_3)
				_actualizar_estado_aro(aro_enhebrado_3, "3", "completado" if enhebrado_indice_ok else ("activo" if enhebrado_anular_ok else "tenue"), Color(0.28, 0.92, 0.86, 0.90), c_radio)
		if leccion_activa == LeccionActiva.POSTURA and enhebrado_menique_ok:
			hilo_xr.actualizar_guia_enhebrado(enhebrado_menique_ok, enhebrado_anular_ok, enhebrado_indice_ok, c_mid_men, c_mid_anu, c_mid_ind, p_pal, c_mid_med, c_med_tip, p_pul)
		return false

	# En Etapa 0 (Postura) en 2 FASES claras:
	# Fase 1: practicar solo el agarre del ganchillo (mano derecha) y soltarlo sobre la mesa.
	# Fase 2: con la mano derecha libre, tomar la lana y enhebrar la mano izquierda (meñique/anular -> anular/medio -> detrás índice).
	if leccion_activa == LeccionActiva.POSTURA:
		# Articulaciones completas y normal de la palma izquierda
		var m_muneca: Vector3 = mano_izq.get("muneca", p_pal)
		var m_ind_prox: Vector3 = mano_izq.get("indice_prox", p_ind)
		var m_ind_inter: Vector3 = mano_izq.get("indice_inter", p_ind)
		var m_ind_tip: Vector3 = mano_izq.get("indice_tip", p_ind)
		var m_med_prox: Vector3 = mano_izq.get("medio_prox", p_med)
		var m_med_inter: Vector3 = mano_izq.get("medio_inter", p_med)
		var m_med_tip: Vector3 = mano_izq.get("medio_tip", p_med_p)
		var m_anu_prox: Vector3 = mano_izq.get("anular_prox", p_anu)
		var m_anu_inter: Vector3 = mano_izq.get("anular_inter", p_anu)
		var m_men_prox: Vector3 = mano_izq.get("menique_prox", p_men)
		var m_men_inter: Vector3 = mano_izq.get("menique_inter", p_men)
		var n_palma: Vector3 = mano_izq.get("normal_palma", (m_men_prox - m_muneca).cross(m_ind_prox - m_muneca).normalized())
		if n_palma.length_squared() < 0.0001:
			n_palma = Vector3.BACK

		var ancho_mano: float = maxf(0.050, m_ind_prox.distance_to(m_men_prox))
		var radio_aro: float = ancho_mano * FACTOR_RADIO_ARO_ANCHO_MANO
		# Puntos medios PROXIMAL-INTERMEDIATE reales de cada dedo (compartidos por aros, guías e hilo)
		var mid_men: Vector3 = m_men_prox.lerp(m_men_inter, 0.5)
		var mid_anu: Vector3 = m_anu_prox.lerp(m_anu_inter, 0.5)
		var mid_med: Vector3 = m_med_prox.lerp(m_med_inter, 0.5)
		var mid_ind: Vector3 = m_ind_prox.lerp(m_ind_inter, 0.5)

		var pos_aro_1: Vector3 = mid_men.lerp(mid_anu, 0.5)
		var pos_aro_2: Vector3 = mid_med + n_palma * (ancho_mano * FACTOR_OFFSET_PALMA_ANCHO_MANO)
		var pos_aro_3: Vector3 = mid_ind - n_palma * (ancho_mano * FACTOR_OFFSET_DORSO_ANCHO_MANO)
		pos_aro_1_compartida = pos_aro_1
		pos_aro_2_compartida = pos_aro_2
		pos_aro_3_compartida = pos_aro_3
		var dist_12: float = pos_aro_1.distance_to(pos_aro_2)
		var dist_23: float = pos_aro_2.distance_to(pos_aro_3)
		radio_aro = minf(radio_aro, minf(dist_12, dist_23) * 0.44)

		if cooldown_correccion_postura > 0.0:
			cooldown_correccion_postura = maxf(0.0, cooldown_correccion_postura - delta)

		# Tolerancia de tracking para mano izquierda y derecha (0.6 s)
		if not mano_izq.get("disponible", false):
			tiempo_tracking_perdido_izq += delta
			return false
		else:
			tiempo_tracking_perdido_izq = 0.0

		if not mano_der.get("disponible", false):
			tiempo_tracking_perdido_der += delta
			if tiempo_tracking_perdido_der <= GRACIA_TRACKING_PERDIDO:
				return false
		else:
			tiempo_tracking_perdido_der = 0.0

		var dir_cam: Vector3 = Vector3.BACK
		var cam_xr := get_viewport().get_camera_3d()
		if cam_xr:
			dir_cam = (cam_xr.global_position - p_pal).normalized()
		var palma_hacia_cara: bool = n_palma.dot(dir_cam) >= PALMA_DOT_MIN
		# Punto 6: índice recto (ángulo entre PROX->INTER e INTER->TIP) y apuntando hacia arriba
		var seg_ind_1: Vector3 = (m_ind_inter - m_ind_prox).normalized()
		var seg_ind_2: Vector3 = (m_ind_tip - m_ind_inter).normalized()
		var indice_recto: bool = seg_ind_1.dot(seg_ind_2) >= 0.72
		var indice_arriba: bool = seg_ind_1.y >= 0.35 and m_ind_tip.y >= p_pal.y + FACTOR_INDICE_EXTENDIDO_MIN
		var indice_extendido: bool = indice_recto and indice_arriba

		# Punto 12: ayuda visual de depuración desactivable (normal + etiqueta lado dorso/palma)
		if MOSTRAR_DEBUG_NORMAL_PALMA:
			if not _debug_normal_linea:
				_debug_normal_linea = MeshInstance3D.new()
				var cyl_dbg := CylinderMesh.new()
				cyl_dbg.top_radius = 0.002
				cyl_dbg.bottom_radius = 0.004
				cyl_dbg.height = 0.08
				var mat_dbg := StandardMaterial3D.new()
				mat_dbg.albedo_color = Color(1.0, 0.2, 0.9, 1.0)
				mat_dbg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				_debug_normal_linea.mesh = cyl_dbg
				_debug_normal_linea.material_override = mat_dbg
				estacion.add_child(_debug_normal_linea)
			if not _debug_palma_label:
				_debug_palma_label = Label3D.new()
				_debug_palma_label.font_size = 20
				_debug_palma_label.pixel_size = 0.0011
				_debug_palma_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				estacion.add_child(_debug_palma_label)
			_debug_normal_linea.visible = true
			_debug_normal_linea.global_position = p_pal + n_palma * 0.04
			_debug_normal_linea.look_at(_debug_normal_linea.global_position + n_palma, Vector3.UP)
			_debug_normal_linea.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			var p_dbg_hilo: Vector3 = hilo_xr.obtener_punta_global()
			var lado_dbg: float = (p_dbg_hilo - p_pal).dot(n_palma)
			_debug_palma_label.visible = true
			_debug_palma_label.global_position = p_pal + Vector3(0.0, 0.12, 0.0)
			_debug_palma_label.text = "n·cam=%.2f | %s" % [n_palma.dot(dir_cam), "PALMA" if lado_dbg > 0.0 else "DORSO"]

		# Paso 0: Prepara tu mano (palma hacia la cámara + índice extendido durante 0.6 s)
		if not prepara_mano_ok:
			if aro_enhebrado_1:
				aro_enhebrado_1.visible = false
			if aro_enhebrado_2:
				aro_enhebrado_2.visible = false
			if aro_enhebrado_3:
				aro_enhebrado_3.visible = false
			if palma_hacia_cara and indice_extendido:
				_registrar_error_postura("", delta)
				tiempo_enhebrado_dedo += delta
				if tiempo_enhebrado_dedo >= TIEMPO_PREPARA_MANO:
					tiempo_enhebrado_dedo = 0.0
					prepara_mano_ok = true
					if sonido_xr:
						_festejar_paso()
					_actualizar_ui_paso()
			else:
				tiempo_enhebrado_dedo = maxf(0.0, tiempo_enhebrado_dedo - delta)
				if not palma_hacia_cara:
					_registrar_error_postura("Gira la palma hacia ti", delta)
				elif not indice_extendido:
					_registrar_error_postura("Levanta el índice", delta)
			return false

		# Si la palma gira después, pausar progreso sin borrar pasos logrados y mantener aros tenues siguiendo la mano
		if not palma_hacia_cara and not enhebrado_indice_ok:
			if aro_enhebrado_1:
				_colocar_aro(aro_enhebrado_1, pos_aro_1)
				_actualizar_estado_aro(aro_enhebrado_1, "1", "completado" if enhebrado_menique_ok else "tenue", Color(0.24, 0.78, 1.0, 0.90), radio_aro)
			if aro_enhebrado_2:
				_colocar_aro(aro_enhebrado_2, pos_aro_2)
				_actualizar_estado_aro(aro_enhebrado_2, "2", "completado" if enhebrado_anular_ok else "tenue", Color(1.0, 0.80, 0.25, 0.90), radio_aro)
			if aro_enhebrado_3:
				_colocar_aro(aro_enhebrado_3, pos_aro_3)
				_actualizar_estado_aro(aro_enhebrado_3, "3", "completado" if enhebrado_indice_ok else "tenue", Color(0.28, 0.92, 0.86, 0.90), radio_aro)
			_registrar_error_postura("Gira la palma hacia ti", delta)
			return false

		var escala_aro_base: float = clampf(radio_aro / 0.024, 0.55, 1.35)

		# Mostrar los 3 aros a la vez: activo brillante, siguientes tenues, completados verdes con ✓
		if aro_enhebrado_1:
			_colocar_aro(aro_enhebrado_1, pos_aro_1)
			_actualizar_estado_aro(aro_enhebrado_1, "1", "completado" if enhebrado_menique_ok else "activo", Color(0.24, 0.78, 1.0, 0.90), radio_aro)
		if aro_enhebrado_2:
			_colocar_aro(aro_enhebrado_2, pos_aro_2)
			var est2: String = "completado" if enhebrado_anular_ok else ("activo" if enhebrado_menique_ok else "tenue")
			_actualizar_estado_aro(aro_enhebrado_2, "2", est2, Color(1.0, 0.80, 0.25, 0.90), radio_aro)
		if aro_enhebrado_3:
			_colocar_aro(aro_enhebrado_3, pos_aro_3)
			var est3: String = "completado" if enhebrado_indice_ok else ("activo" if enhebrado_anular_ok else "tenue")
			_actualizar_estado_aro(aro_enhebrado_3, "3", est3, Color(0.28, 0.92, 0.86, 0.90), radio_aro)

		var hilo_en_der: bool = mano_der["agarrando"] == "hilo"
		var punta_hilo: Vector3 = hilo_xr.obtener_punta_global()

		# Ejes de la mano izquierda con origen en la muñeca: X = meñique -> índice, Y = muñeca -> dedos, Z = dorso (-) -> palma (+).
		# La punta de la lana es el centro de la pinza derecha y no cabe entre dos dedos reales: por eso se valida
		# por qué hueco CRUZA el plano de la mano (a cualquier altura hasta algo por encima de las yemas), no la cercanía a un punto.
		var eje_alto: Vector3 = m_med_prox.lerp(m_anu_prox, 0.5) - m_muneca
		eje_alto = (eje_alto - n_palma * eje_alto.dot(n_palma)).normalized()
		var eje_lat: Vector3 = eje_alto.cross(n_palma).normalized()
		if eje_lat.dot(m_ind_prox - m_men_prox) < 0.0:
			eje_lat = -eje_lat
		var plano: Vector3 = mid_anu.lerp(mid_med, 0.5)
		var y_min: float = (m_med_prox - m_muneca).dot(eje_alto) - 0.020
		var y_max: float = maxf((m_med_tip - m_muneca).dot(eje_alto), (m_ind_tip - m_muneca).dot(eje_alto)) + ALTURA_EXTRA_CRUCE
		var lana: Vector3 = Vector3(
			(punta_hilo - m_muneca).dot(eje_lat),
			(punta_hilo - m_muneca).dot(eje_alto),
			(punta_hilo - plano).dot(n_palma)
		)
		# Posición lateral de cada dedo a la altura de la lana (sigue a los dedos aunque estén abiertos o inclinados).
		var x_men: float = _lateral_dedo(m_men_prox, m_men_inter, mano_izq.get("menique_tip", m_men_inter), m_muneca, eje_lat, eje_alto, lana.y)
		var x_anu: float = _lateral_dedo(m_anu_prox, m_anu_inter, mano_izq.get("anular_tip", m_anu_inter), m_muneca, eje_lat, eje_alto, lana.y)
		var x_med: float = _lateral_dedo(m_med_prox, m_med_inter, m_med_tip, m_muneca, eje_lat, eje_alto, lana.y)
		var x_ind: float = _lateral_dedo(m_ind_prox, m_ind_inter, m_ind_tip, m_muneca, eje_lat, eje_alto, lana.y)
		var sep: float = maxf(0.010, (x_ind - x_men) / 3.0)
		var a_la_altura: bool = lana.y >= y_min and lana.y <= y_max
		var frente_mano: bool = a_la_altura and lana.z > MARGEN_LADO_LANA and lana.z <= ancho_mano * ALCANCE_FRENTE_MANO

		# Detecta el cruce con margen (sin rebotes por temblor) e interpola el punto por donde pasó.
		var cruce: int = 0
		var p_cruce: Vector3 = lana
		if not hilo_en_der:
			lana_lado = 0
		else:
			var lado_ahora: int = 1 if lana.z > MARGEN_LADO_LANA else (-1 if lana.z < -MARGEN_LADO_LANA else 0)
			if lado_ahora != 0:
				if lana_lado != 0 and lado_ahora != lana_lado:
					cruce = lado_ahora
					p_cruce = lana_pos_lado.lerp(lana, clampf(lana_pos_lado.z / (lana_pos_lado.z - lana.z), 0.0, 1.0))
				lana_lado = lado_ahora
				lana_pos_lado = lana
		var cruce_a_la_altura: bool = p_cruce.y >= y_min and p_cruce.y <= y_max

		# Paso 1: la lana cruza del dorso a la palma por el hueco meñique/anular.
		if not enhebrado_menique_ok:
			var en_hueco_1: bool = absf(lana.x - (x_men + x_anu) * 0.5) <= sep * TOL_HUECO_DEDOS
			var cruzo_hueco_1: bool = cruce == 1 and cruce_a_la_altura and absf(p_cruce.x - (x_men + x_anu) * 0.5) <= sep * TOL_HUECO_DEDOS
			p1_visto_dorso = lana_lado == -1 and en_hueco_1 and a_la_altura
			if cruzo_hueco_1:
				_registrar_error_postura("", delta)
				enhebrado_menique_ok = true
				p1_visto_dorso = false
				p2_visto_anular = false
				hilo_xr.actualizar_guia_enhebrado(true, false, false, mid_men, mid_anu, mid_ind, p_pal, mid_med, m_med_tip, p_pul)
				if sonido_xr:
					_festejar_paso()
				_actualizar_ui_paso()
			elif p1_visto_dorso:
				_actualizar_feedback_aro_enhebrado(aro_enhebrado_1, Color(0.24, 0.78, 1.0, 0.90), 0.55, escala_aro_base)
				_registrar_error_postura("", delta)
			elif hilo_en_der and frente_mano:
				_registrar_error_postura("Pasa la lana desde atrás, entre meñique y anular", delta)
			else:
				_registrar_error_postura("", delta)
			return false

		# Paso 2: por delante de la palma, primero frente al anular y en un fotograma posterior frente al medio.
		if not enhebrado_anular_ok:
			hilo_xr.actualizar_guia_enhebrado(true, false, false, mid_men, mid_anu, mid_ind, p_pal, mid_med, m_med_tip, p_pul)
			_registrar_error_postura("", delta)
			var frente_dedos: bool = hilo_en_der and frente_mano
			if not p2_visto_anular:
				p2_visto_anular = frente_dedos and absf(lana.x - x_anu) <= sep * 0.45
			else:
				var avance_2: float = clampf((lana.x - x_anu) / maxf(0.001, x_med - x_anu), 0.0, 1.0)
				_actualizar_feedback_aro_enhebrado(aro_enhebrado_2, Color(1.0, 0.80, 0.25, 0.90), lerpf(0.35, 0.90, avance_2), escala_aro_base)
				if frente_dedos and avance_2 >= 0.75:
					enhebrado_anular_ok = true
					p3_fase_dorso = false
					p3_fase_detras = false
					hilo_xr.actualizar_guia_enhebrado(true, true, false, mid_men, mid_anu, mid_ind, p_pal, mid_med, m_med_tip, p_pul)
					if sonido_xr:
						_festejar_paso()
					_actualizar_ui_paso()
			return false

		# Paso 3: palma -> dorso por el hueco medio/índice, por detrás del índice y vuelta a la palma por encima de él.
		if not enhebrado_indice_ok:
			hilo_xr.actualizar_guia_enhebrado(true, true, false, mid_men, mid_anu, mid_ind, p_pal, mid_med, m_med_tip, p_pul)
			var hueco_3: float = (x_med + x_ind) * 0.5
			if cruce == -1:
				# Solo vale entrar por el hueco; rodear el índice por fuera no cuenta.
				p3_fase_dorso = cruce_a_la_altura and absf(p_cruce.x - hueco_3) <= sep * TOL_HUECO_DEDOS
				p3_fase_detras = false
			if p3_fase_dorso and hilo_en_der and lana_lado == -1 and a_la_altura and lana.x >= x_ind - sep * 0.20:
				p3_fase_detras = true
			var y_ind_medio: float = (mid_ind - m_muneca).dot(eje_alto)
			if cruce == 1:
				if p3_fase_detras and p_cruce.y >= y_ind_medio and p_cruce.y <= y_max and p_cruce.x >= x_ind - sep * 0.50 and p_cruce.x <= x_ind + sep * 2.0:
					_registrar_error_postura("", delta)
					enhebrado_indice_ok = true
					cooldown_enhebrado_dedo = 0.40
					_soltar_objeto_si_agarrado("hilo")
					hilo_xr.actualizar_guia_enhebrado(true, true, true, mid_men, mid_anu, mid_ind, p_pal, mid_med, m_med_tip, p_pul)
					if sonido_xr:
						_festejar_paso()
					_actualizar_ui_paso()
					return false
				p3_fase_dorso = false
				p3_fase_detras = false
			if p3_fase_dorso:
				_actualizar_feedback_aro_enhebrado(aro_enhebrado_3, Color(0.28, 0.92, 0.86, 0.90), 0.80 if p3_fase_detras else 0.45, escala_aro_base)
				_registrar_error_postura("", delta)
			elif hilo_en_der and frente_mano and lana.x >= x_ind - sep * 0.30:
				_registrar_error_postura("Pasa la lana por detrás del índice, no por delante", delta)
			else:
				_registrar_error_postura("", delta)
			return false

		# Paso 4: Sujeta la lana — meñique, anular y medio doblados sobre ella; índice levantado y pulgar abierto (forma de L).
		hilo_xr.actualizar_guia_enhebrado(true, true, true, mid_men, mid_anu, mid_ind, p_pal, mid_med, m_med_tip, p_pul)
		var tres_doblados: bool = (
			_dedo_doblado(m_muneca, m_men_inter, mano_izq.get("menique_tip", m_men_inter))
			and _dedo_doblado(m_muneca, m_anu_inter, mano_izq.get("anular_tip", m_anu_inter))
			and _dedo_doblado(m_muneca, m_med_inter, m_med_tip)
		)
		var pulgar_abierto: bool = p_pul.distance_to(m_med_inter) >= ancho_mano * FACTOR_PULGAR_ABIERTO
		if indice_extendido and tres_doblados and pulgar_abierto:
			_registrar_error_postura("", delta)
			tiempo_postura_estable += delta
			if tiempo_postura_estable >= TIEMPO_SUJETA_LANA:
				tiempo_postura_estable = 0.0
				pinza_tejido_ok = true
				return true
		else:
			tiempo_postura_estable = maxf(0.0, tiempo_postura_estable - delta)
			if not tres_doblados:
				_registrar_error_postura("Baja meñique, anular y medio", delta)
			elif not indice_extendido:
				_registrar_error_postura("Levanta el índice", delta)
			else:
				_registrar_error_postura("Abre el pulgar", delta)
		return false

	return false


func _punto_puno_izq() -> Vector3:
	# Hueco donde meñique y anular aprietan la hebra contra la palma.
	var dedos: Vector3 = (mano_izq["menique_inter"] as Vector3).lerp(mano_izq["anular_inter"], 0.5)
	return dedos.lerp(mano_izq["palma"], 0.35)


func _punto_lana_en_indice() -> Vector3:
	# La lana corre por encima del índice, cerca de su base (no por la yema).
	return (mano_izq["indice_prox"] as Vector3).lerp(mano_izq["indice_inter"], 0.70) - (mano_izq["normal_palma"] as Vector3) * 0.010


func _punto_pellizco_medio() -> Vector3:
	return (mano_izq["punta_pulgar"] as Vector3).lerp(mano_izq["medio_tip"], 0.5)


func _separacion_pulgar_medio() -> float:
	# Cuenta la yema del medio o su costado: con lana real el pulgar apoya en cualquiera de los dos.
	var pulgar: Vector3 = mano_izq["punta_pulgar"]
	return pulgar.distance_to(Geometry3D.get_closest_point_to_segment(pulgar, mano_izq["medio_inter"], mano_izq["medio_tip"]))


func _distancia_dedos_al_tejido() -> float:
	var base: Vector3 = hilo_xr.obtener_base_tejido_global()
	return minf(_punto_pellizco_medio().distance_to(base), (mano_izq["punta_pulgar"] as Vector3).distance_to(base))


func _indice_izq_estirado() -> bool:
	var a: Vector3 = (mano_izq["indice_inter"] - mano_izq["indice_prox"]).normalized()
	var b: Vector3 = (mano_izq["indice_tip"] - mano_izq["indice_inter"]).normalized()
	# Recto y sin caer por debajo de su nudillo.
	return a.dot(b) >= 0.65 and (mano_izq["indice_tip"] as Vector3).y >= (mano_izq["indice_prox"] as Vector3).y


func _llevar_lana_en_mano_izq(delta: float) -> void:
	# La lana y el tejido siguen a los dedos. Si el visor pierde la mano un momento, todo se queda donde estaba.
	if not mano_izq["disponible"]:
		return
	var separacion: float = _separacion_pulgar_medio()
	var cierra: bool = separacion <= (PELLIZCO_MEDIO_ABIERTO if agarre_firme else PELLIZCO_MEDIO_CERRADO) and _indice_izq_estirado()
	tiempo_sin_agarre = 0.0 if cierra else tiempo_sin_agarre + delta
	if cierra:
		agarre_firme = true
	elif tiempo_sin_agarre >= GRACIA_SOLTAR_TEJIDO:
		agarre_firme = false
	hilo_xr.actualizar_agarre_tejer(hilo_xr.fase_agarre_tejer, _punto_puno_izq(), _punto_lana_en_indice(), _punto_pellizco_medio())


func _tejido_sujeto() -> bool:
	return agarre_firme and hilo_xr.fase_agarre_tejer >= 3 and hilo_xr.tension_cadeneta_activa()


func _iniciar_agarre_tejer() -> void:
	paso_agarre_tejer = 0
	puno_visto_abierto = false
	indice_visto_debajo = false
	agarre_firme = false
	tiempo_sin_agarre = 0.0
	cooldown_correccion_postura = 0.0
	_registrar_error_postura("", 0.0)
	_reiniciar_tiempos_paso_nudo()
	if hilo_xr:
		hilo_xr.soltar_agarre_tejer()


func _punto_cercano_hebra(pos: Vector3) -> Vector3:
	var hebra: Array[Vector3] = hilo_xr.obtener_hebra_para_agarrar_global()
	var mejor: Vector3 = hebra[0]
	for i in range(hebra.size() - 1):
		var q: Vector3 = Geometry3D.get_closest_point_to_segment(pos, hebra[i], hebra[i + 1])
		if q.distance_to(pos) < mejor.distance_to(pos):
			mejor = q
	return mejor


func _evaluar_agarre_tejer(delta: float) -> bool:
	# Orden real: ganchillo, hebra dentro del puño, índice por debajo y arriba, y pellizco con pulgar y medio.
	if cooldown_correccion_postura > 0.0:
		cooldown_correccion_postura = maxf(0.0, cooldown_correccion_postura - delta)
	tiempo_en_paso_nudo += delta
	var con_gancho: bool = mano_der["agarrando"] == "ganchillo"
	var con_izq: bool = mano_izq["disponible"]
	var cumple: bool = false
	var aviso: String = ""

	if paso_agarre_tejer == 0:
		cumple = con_gancho
	elif con_izq and con_gancho:
		var muneca: Vector3 = mano_izq["muneca"]
		var dos_doblados: bool = (
			_dedo_doblado(muneca, mano_izq["menique_inter"], mano_izq["menique_tip"])
			and _dedo_doblado(muneca, mano_izq["anular_inter"], mano_izq["anular_tip"])
		)
		match paso_agarre_tejer:
			1:
				var puno: Vector3 = _punto_puno_izq()
				var cerca: bool = puno.distance_to(_punto_cercano_hebra(puno)) <= DIST_HEBRA_PUNO
				# Hay que llegar con los dedos abiertos y cerrarlos sobre la hebra.
				if hilo_xr.fase_agarre_tejer == 0:
					if not dos_doblados and cerca:
						puno_visto_abierto = true
					if puno_visto_abierto and dos_doblados and cerca:
						hilo_xr.fase_agarre_tejer = 1
				elif not dos_doblados:
					hilo_xr.fase_agarre_tejer = 0
				cumple = hilo_xr.fase_agarre_tejer == 1
				if not puno_visto_abierto:
					aviso = "Acerca tu mano izquierda abierta a la hebra"
				else:
					aviso = "Cierra meñique y anular sobre la hebra"
			2:
				var yema: Vector3 = mano_izq["indice_tip"]
				var cuello: Vector3 = ganchillo.to_global(Vector3(0.0, 0.042, 0.0))
				var linea: Vector3 = Geometry3D.get_closest_point_to_segment(yema, _punto_puno_izq(), cuello)
				if yema.y <= linea.y - 0.003 and yema.distance_to(linea) <= 0.095:
					indice_visto_debajo = true
				cumple = indice_visto_debajo and _indice_izq_estirado() and yema.y >= linea.y + 0.022
				hilo_xr.fase_agarre_tejer = 2 if cumple else 1
				if not indice_visto_debajo:
					aviso = "Baja el índice y mételo debajo de la hebra"
				else:
					aviso = "Ahora levanta el índice con la hebra encima"
			3:
				var separacion: float = _separacion_pulgar_medio()
				if hilo_xr.fase_agarre_tejer < 3:
					var junto: bool = _distancia_dedos_al_tejido() <= DIST_PELLIZCAR_TEJIDO
					if junto and separacion <= PELLIZCO_MEDIO_CERRADO:
						hilo_xr.fase_agarre_tejer = 3
				elif separacion >= PELLIZCO_MEDIO_ABIERTO:
					hilo_xr.fase_agarre_tejer = 2
				cumple = hilo_xr.fase_agarre_tejer == 3 and _tejido_sujeto() and _indice_izq_estirado()
				if hilo_xr.fase_agarre_tejer < 3:
					var pulgar_izq: Vector3 = mano_izq["punta_pulgar"]
					if _distancia_dedos_al_tejido() > DIST_PELLIZCAR_TEJIDO:
						aviso = "Acerca tu mano izquierda al nudo, hasta el punto amarillo"
					elif pulgar_izq.distance_to(_punto_en_indice_izq(pulgar_izq)) < separacion:
						aviso = "Usa el dedo medio, no el índice"
					else:
						aviso = "Junta el pulgar y el dedo medio sobre el nudo"
				else:
					aviso = "Estira el índice para tensar la hebra"

	nudo_va_bien = cumple
	var voz_libre: bool = reproductor_voz_ovillin == null or not reproductor_voz_ovillin.playing
	var voz_lista: bool = tiempo_en_paso_nudo >= 0.5 and (voz_libre or tiempo_en_paso_nudo >= ESPERA_MAXIMA_VOZ)
	if not cumple:
		tiempo_nudo_bien = maxf(0.0, tiempo_nudo_bien - delta * 0.5)
		if voz_libre and tiempo_en_paso_nudo >= 4.0:
			_registrar_error_postura(aviso, delta)
		return false
	_registrar_error_postura("", delta)
	tiempo_nudo_bien += delta
	if not voz_lista or tiempo_nudo_bien < TIEMPOS_AGARRE_TEJER[paso_agarre_tejer]:
		return false

	_limpiar_correccion()
	if progreso_xr:
		progreso_xr.registrar_paso_completado(_etapa_clave(), "agarre_%d" % (paso_agarre_tejer + 1))
	paso_agarre_tejer += 1
	_reiniciar_tiempos_paso_nudo()
	return paso_agarre_tejer >= 4


func _texto_agarre_tejer() -> String:
	var paso: int = mini(paso_agarre_tejer, 3)
	var ayuda: String = Contenidos.TEJER_AYUDAS[paso]
	if paso == 3 and mano_izq["disponible"] and _distancia_dedos_al_tejido() <= DIST_PELLIZCAR_TEJIDO:
		ayuda = "Ahora junta el pulgar y el dedo medio. El índice queda estirado"
	if nudo_va_bien:
		ayuda = "✓ ¡Así está bien! Quédate un momento"
	elif paso > 0 and mano_der["agarrando"] != "ganchillo":
		ayuda = "Vuelve a tomar el ganchillo y seguimos donde ibas"
	return "Agarre para tejer (%d/4): %s\n%s" % [paso + 1, Contenidos.TEJER_TITULOS[paso], ayuda]


func _evaluar_paso_postura(delta: float) -> void:
	match paso_postura:
		PasoPostura.ENHEBRAR_DEDOS, PasoPostura.SOSTENER_HERRAMIENTAS:
			if _evaluar_enganche_mano_izquierda(delta, 1.10):
				paso_postura = PasoPostura.COMPLETADO
				var est_post: int = progreso_xr.registrar_etapa_completada("postura") if progreso_xr else 3
				_desbloquear_recompensa("postura")
				_lanzar_celebracion()
				if sonido_xr:
					sonido_xr.reproducir_exito()
				_actualizar_ui_paso()
				_mostrar_transicion_nivel(
					LeccionActiva.NUDO_DESLIZADO,
					est_post,
					"Sujetar el ganchillo y colocar la lana entre tus dedos izquierdos",
					"1. Nudo deslizado (formar el lazo inicial y ajustarlo)"
				)

		PasoPostura.COMPLETADO:
			if tiempo_transicion_postura > 0.0:
				tiempo_transicion_postura -= delta
				if tiempo_transicion_postura <= 0.0:
					_continuar_a_nudo()


func _evaluar_paso_cadeneta(punta_ganchillo: Vector3, delta: float) -> void:
	if cooldown_paso_crochet > 0.0:
		return

	var tension_ok: bool = _tejido_sujeto()
	var gancho_ok: bool = mano_der["agarrando"] == "ganchillo"

	match paso_cadeneta:
		PasoCadeneta.ENHEBRAR_DEDOS:
			if _evaluar_agarre_tejer(delta):
				paso_cadeneta = PasoCadeneta.TOMAR_LAZADA
				cooldown_paso_crochet = 0.45
				if sonido_xr:
					_festejar_paso()
				_actualizar_ui_paso()

		PasoCadeneta.TOMAR_LAZADA:
			if not (tension_ok and gancho_ok):
				# Se pausa sin borrar lo que ya se rodeó.
				return

			var lazada_lista: bool = _evaluar_vuelta_lazada(punta_ganchillo)
			var prog_laz: float = progreso_vuelta
			hilo_xr.actualizar_progreso_lazada_cadeneta(1.0 if lazada_lista else prog_laz)
			if lazada_lista:
				_limpiar_correccion()
				hilo_xr.activar_lazada_cadeneta()
				pos_inicio_jalon_cadeneta = punta_ganchillo
				paso_cadeneta = PasoCadeneta.PASAR_LAZADA
				cooldown_paso_crochet = 0.25
				if sonido_xr:
					sonido_xr.reproducir_clic()
				_actualizar_ui_paso()

		PasoCadeneta.PASAR_LAZADA:
			if not gancho_ok:
				_disparar_correccion("sin_ganchillo", "Sujeta el ganchillo mientras pasas la lazada")
				return
			if not agarre_firme:
				_corregir_si_toca("No sueltes el tejido mientras jalas", "")
				return
			var dist_jalon: float = _medir_jalon_atras(punta_ganchillo, pos_inicio_jalon_cadeneta)
			var prog_jalon: float = clampf(dist_jalon / DISTANCIA_JALON_CADENETA, 0.0, 1.0)
			hilo_xr.actualizar_jalon_cadeneta(prog_jalon)
			if dist_jalon >= DISTANCIA_JALON_CADENETA:
				_limpiar_correccion()
				hilo_xr.completar_eslabon_cadeneta()
				if progreso_xr:
					progreso_xr.registrar_paso_completado("cadeneta", "eslabon_%d" % hilo_xr.cantidad_cadenetas)
				cooldown_paso_crochet = 0.85
				if hilo_xr.cantidad_cadenetas >= _obtener_total_cadenetas():
					if modo_reto_hilera:
						_continuar_a_punto_bajo()
						_reproducir_clip_ovillin("reto_pb", "¡Muy bien! Ahora teje 7 puntos bajos para completar tu hilera.")
						return
					paso_cadeneta = PasoCadeneta.COMPLETADO
					var est_cad: int = progreso_xr.registrar_etapa_completada("cadeneta") if progreso_xr else 3
					_desbloquear_recompensa("cadeneta")
					_lanzar_celebracion()
					if sonido_xr:
						sonido_xr.reproducir_exito()
					_actualizar_ui_paso()
					_mostrar_transicion_nivel(
						LeccionActiva.PUNTO_BAJO,
						est_cad,
						"Sostener la lana entre índice y anular y tejer 3 cadenetas",
						"3. Punto Bajo (meter por la cadena y cerrar los 2 orificios)"
					)
				else:
					paso_cadeneta = PasoCadeneta.TOMAR_LAZADA
					if sonido_xr:
						_festejar_paso()
				_actualizar_ui_paso()

		PasoCadeneta.COMPLETADO:
			if tiempo_transicion_pb > 0.0:
				tiempo_transicion_pb -= delta
				if tiempo_transicion_pb <= 0.0:
					_continuar_a_punto_bajo()


func _evaluar_paso_punto_bajo(punta_ganchillo: Vector3, delta: float) -> void:
	if cooldown_paso_crochet > 0.0:
		return

	var tension_ok: bool = _tejido_sujeto()
	var gancho_ok: bool = mano_der["agarrando"] == "ganchillo"
	var pos_esl: Vector3 = hilo_xr.obtener_posicion_eslabon_pb_global()

	match paso_punto_bajo:
		PasoPuntoBajo.ENHEBRAR_DEDOS:
			if _evaluar_agarre_tejer(delta):
				paso_punto_bajo = PasoPuntoBajo.ENTRAR_ESLABON
				cooldown_paso_crochet = 0.45
				if sonido_xr:
					_festejar_paso()
				_actualizar_ui_paso()

		PasoPuntoBajo.ENTRAR_ESLABON:
			_reiniciar_vuelta_lazada()
			if gancho_ok and tension_ok:
				if _ganchillo_atraviesa_eslabon(punta_ganchillo, pos_esl):
					tiempo_confirmacion_paso += get_process_delta_time()
					if tiempo_confirmacion_paso >= 0.30:
						tiempo_confirmacion_paso = 0.0
						_limpiar_correccion()
						if progreso_xr:
							progreso_xr.registrar_paso_completado("punto_bajo", "entrar_eslabon")
						hilo_xr.entrar_eslabon_pb()
						paso_punto_bajo = PasoPuntoBajo.PRIMERA_LAZADA
						cooldown_paso_crochet = 0.35
						if sonido_xr:
							_festejar_paso()
						_actualizar_ui_paso()
				else:
					tiempo_confirmacion_paso = maxf(0.0, tiempo_confirmacion_paso - get_process_delta_time() * 2.0)

		PasoPuntoBajo.PRIMERA_LAZADA:
			if not (tension_ok and gancho_ok):
				return
			var laz1_ok: bool = _evaluar_vuelta_lazada(punta_ganchillo)
			var prog_laz1: float = progreso_vuelta
			hilo_xr.actualizar_progreso_lazada_pb(1.0 if laz1_ok else prog_laz1)
			if laz1_ok:
				_limpiar_correccion()
				if progreso_xr:
					progreso_xr.registrar_paso_completado("punto_bajo", "primera_lazada")
				hilo_xr.activar_lazada_pb()
				pos_inicio_jalon_pb = punta_ganchillo
				paso_punto_bajo = PasoPuntoBajo.SACAR_PRIMER_LAZO
				cooldown_paso_crochet = 0.25
				if sonido_xr:
					sonido_xr.reproducir_clic()
				_actualizar_ui_paso()

		PasoPuntoBajo.SACAR_PRIMER_LAZO:
			if not gancho_ok:
				_disparar_correccion("sin_ganchillo", "Sujeta el ganchillo mientras sacas el primer lazo")
				return
			if not agarre_firme:
				_corregir_si_toca("No sueltes el tejido mientras jalas", "")
				return
			var dist_sal: float = _medir_jalon_atras(punta_ganchillo, pos_inicio_jalon_pb)
			hilo_xr.actualizar_jalon_pb(dist_sal / DISTANCIA_JALON_CADENETA)
			if dist_sal >= DISTANCIA_JALON_CADENETA:
				_limpiar_correccion()
				if progreso_xr:
					progreso_xr.registrar_paso_completado("punto_bajo", "sacar_lazo")
				hilo_xr.completar_primer_lazo_pb()
				paso_punto_bajo = PasoPuntoBajo.SEGUNDA_LAZADA
				cooldown_paso_crochet = 0.45
				if sonido_xr:
					_festejar_paso()
				_actualizar_ui_paso()

		PasoPuntoBajo.SEGUNDA_LAZADA:
			if not (tension_ok and gancho_ok):
				return
			var laz2_ok: bool = _evaluar_vuelta_lazada(punta_ganchillo)
			var prog_laz2: float = progreso_vuelta
			hilo_xr.actualizar_progreso_lazada_pb(1.0 if laz2_ok else prog_laz2)
			if laz2_ok:
				_limpiar_correccion()
				if progreso_xr:
					progreso_xr.registrar_paso_completado("punto_bajo", "segunda_lazada")
				hilo_xr.activar_lazada_pb()
				pos_inicio_jalon_pb = punta_ganchillo
				paso_punto_bajo = PasoPuntoBajo.CERRAR_PUNTOS
				cooldown_paso_crochet = 0.25
				if sonido_xr:
					sonido_xr.reproducir_clic()
				_actualizar_ui_paso()

		PasoPuntoBajo.CERRAR_PUNTOS:
			if not gancho_ok:
				return
			if not agarre_firme:
				_corregir_si_toca("No sueltes el tejido mientras jalas", "")
				return
			var dist_cierre: float = _medir_jalon_atras(punta_ganchillo, pos_inicio_jalon_pb)
			hilo_xr.actualizar_jalon_pb(dist_cierre / DISTANCIA_JALON_CADENETA)
			if dist_cierre >= DISTANCIA_JALON_CADENETA:
				_limpiar_correccion()
				hilo_xr.completar_punto_bajo()
				if progreso_xr:
					progreso_xr.registrar_paso_completado("punto_bajo", "punto_%d" % hilo_xr.cantidad_puntos_bajos)
				cooldown_paso_crochet = 0.85
				if hilo_xr.cantidad_puntos_bajos >= _obtener_total_puntos_bajos():
					paso_punto_bajo = PasoPuntoBajo.COMPLETADO
					_soltar_objeto_si_agarrado("hilo")
					_soltar_objeto_si_agarrado("ganchillo")
					if hilo_xr:
						hilo_xr.soltar_trabajo_en_mesa()
					if modo_reto_hilera:
						if progreso_xr:
							progreso_xr.registrar_etapa_completada("hilera")
						if pieza_recompensa:
							pieza_recompensa.visible = true
						_lanzar_celebracion()
						if sonido_xr:
							sonido_xr.reproducir_exito()
						_reproducir_clip_ovillin("reto_completado", "¡Felicidades! Completaste tu primera hilera de crochet. Mira tu pieza tejida sobre la mesa.")
					else:
						var est_pb: int = progreso_xr.registrar_etapa_completada("punto_bajo") if progreso_xr else 3
						_desbloquear_recompensa("punto_bajo")
						if pieza_recompensa:
							pieza_recompensa.visible = true
						_lanzar_celebracion()
						if sonido_xr:
							sonido_xr.reproducir_exito()
						siguiente_es_reto_hilera = true
						_mostrar_transicion_nivel(
							LeccionActiva.NUDO_DESLIZADO,
							est_pb,
							"Dominar los puntos básicos de crochet (postura, nudo, cadeneta y punto bajo)",
							"4. RETO FINAL: Elabora una hilera completa (1 nudo + 8 cadenetas + 7 puntos bajos)"
						)
						_reproducir_clip_ovillin(
							"reto_intro",
							"¡Perfecto! Ya sabes desarrollar los puntos básicos. Es momento de ponerlo a prueba: vamos a elaborar una hilera completa."
						)
				else:
					paso_punto_bajo = PasoPuntoBajo.ENTRAR_ESLABON
					if sonido_xr:
						_festejar_paso()
				_actualizar_ui_paso()


func _ganchillo_atraviesa_eslabon(punta_ganchillo: Vector3, centro: Vector3) -> bool:
	# El metal pasa por el agujero y la punta asoma por detrás de la cadena; estar cerca no cuenta.
	var mango: Vector3 = ganchillo.to_global(Vector3(0.0, -0.010, 0.0))
	var eje: Vector3 = (punta_ganchillo - mango).normalized()
	var cerca: Vector3 = Geometry3D.get_closest_point_to_segment(centro, mango, punta_ganchillo)
	return (
		cerca.distance_to(centro) <= TOLERANCIA_AGUJERO_CADENA
		and (punta_ganchillo - centro).dot(eje) >= PASADA_AGUJERO_CADENA
		and punta_ganchillo.z < centro.z
	)


func _medir_jalon_atras(punta_ganchillo: Vector3, pos_inicio: Vector3) -> float:
	var vec_jalon: Vector3 = punta_ganchillo - pos_inicio
	var dir_atras: Vector3 = -ganchillo.global_transform.basis.y.normalized()
	return maxf(0.0, maxf(vec_jalon.dot(dir_atras), vec_jalon.z))


func _reiniciar_vuelta_lazada() -> void:
	lazada_vista_debajo = false
	tiempo_lazada_encima = 0.0
	progreso_vuelta = 0.0


func _marco_lazada() -> Dictionary:
	# Vista de quien teje: hacia dónde va la hebra desde el ganchillo, qué lado es "encima" de ella y qué es "detrás".
	var seg: Array[Vector3] = hilo_xr.obtener_segmento_hebra_cadeneta_global()
	var hebra: Vector3 = (seg[0] - seg[1]).normalized()
	var cam := get_viewport().get_camera_3d()
	var detras: Vector3 = seg[1] - cam.global_position if cam else Vector3.FORWARD
	detras = (detras - hebra * detras.dot(hebra)).normalized()
	var encima: Vector3 = hebra.cross(detras).normalized()
	if encima.y < 0.0:
		encima = -encima
	return {"origen": seg[1], "hebra": hebra, "detras": detras, "encima": encima}


func _evaluar_vuelta_lazada(punta_ganchillo: Vector3) -> bool:
	# Lazada real: la punta empieza por debajo de la hebra, pasa por detrás y sale por encima.
	# Así la hebra queda montada sobre el ganchillo, lista para jalarla.
	var m: Dictionary = _marco_lazada()
	var rel: Vector3 = punta_ganchillo - (m["origen"] as Vector3)
	var lado: float = rel.dot(m["encima"])
	var fondo: float = rel.dot(m["detras"])
	if lado <= LAZADA_LADO_DEBAJO:
		lazada_lado_min = minf(lazada_lado_min, lado) if lazada_vista_debajo else lado
		lazada_vista_debajo = true
	if not lazada_vista_debajo:
		progreso_vuelta = 0.0
		tiempo_punta_alta += get_process_delta_time()
		if tiempo_punta_alta >= 2.0:
			tiempo_punta_alta = 0.0
			_corregir_nudo_ya("Baja primero la punta, por debajo de la hebra", "lazada_desde_arriba")
		return false
	tiempo_punta_alta = 0.0
	# Se mide cuánto subió la punta desde su punto más bajo: así vale para manos grandes y pequeñas.
	var meta: float = maxf(LAZADA_LADO_ENCIMA, lazada_lado_min + LAZADA_SUBIDA)
	progreso_vuelta = clampf(inverse_lerp(lazada_lado_min, meta, lado), 0.0, 1.0)
	if lado < meta:
		tiempo_lazada_encima = 0.0
		return false
	if fondo < LAZADA_FONDO_MIN:
		# Cruzó por delante: la hebra queda detrás del ganchillo y no se engancha.
		lazada_vista_debajo = false
		progreso_vuelta = 0.0
		_corregir_nudo_ya("Pasa la punta por detrás de la hebra, no por delante", "lazada_por_delante")
		return false
	tiempo_lazada_encima += get_process_delta_time()
	if tiempo_lazada_encima < 0.10:
		return false
	_reiniciar_vuelta_lazada()
	return true


func _continuar_a_nudo() -> void:
	_soltar_objeto_si_agarrado("hilo")
	_soltar_objeto_si_agarrado("ganchillo")
	modo_demo = false
	mostrando_resumen = false
	tiempo_transicion_postura = -1.0
	leccion_activa = LeccionActiva.NUDO_DESLIZADO
	_reiniciar_leccion()


func _continuar_a_cadeneta() -> void:
	# Continúa automáticamente desde el nudo deslizado montado en el ganchillo sin moverlo de tu mano.
	_soltar_objeto_si_agarrado("hilo")
	modo_demo = false
	tiempo_transicion_cadeneta = -1.0
	cooldown_paso_crochet = 0.0
	_limpiar_correccion()
	leccion_activa = LeccionActiva.CADENETA
	paso_cadeneta = PasoCadeneta.ENHEBRAR_DEDOS
	enhebrado_menique_ok = false
	enhebrado_anular_ok = false
	enhebrado_indice_ok = false
	altura_enganche_izq = -1.0
	pausa_post_enganche = 0.0
	_iniciar_agarre_tejer()
	aviso_repeticion_dicho = false
	tiempo_postura_estable = 0.0
	_reiniciar_vuelta_lazada()
	if progreso_xr:
		# El reto es una sola etapa: su tiempo cuenta desde el nudo hasta el último punto bajo.
		if not modo_reto_hilera:
			progreso_xr.iniciar_etapa()
	if hilo_xr:
		hilo_xr.iniciar_modo_cadeneta(ganchillo)
	if sonido_xr:
		_festejar_paso()
	_actualizar_ui_paso()
	print("Crochet RV: Transición automática a Cadeneta")


func _continuar_a_punto_bajo() -> void:
	_soltar_objeto_si_agarrado("hilo")
	modo_demo = false
	tiempo_transicion_pb = -1.0
	cooldown_paso_crochet = 0.0
	_limpiar_correccion()
	leccion_activa = LeccionActiva.PUNTO_BAJO
	paso_punto_bajo = PasoPuntoBajo.ENTRAR_ESLABON if modo_reto_hilera else PasoPuntoBajo.ENHEBRAR_DEDOS
	if not modo_reto_hilera:
		enhebrado_menique_ok = false
		enhebrado_anular_ok = false
		enhebrado_indice_ok = false
		altura_enganche_izq = -1.0
		cooldown_enhebrado_dedo = 0.0
		_iniciar_agarre_tejer()
	aviso_repeticion_dicho = false
	_reiniciar_vuelta_lazada()
	if progreso_xr:
		# El reto es una sola etapa: su tiempo cuenta desde el nudo hasta el último punto bajo.
		if not modo_reto_hilera:
			progreso_xr.iniciar_etapa()
	if hilo_xr:
		hilo_xr.iniciar_modo_punto_bajo(ganchillo, _obtener_total_puntos_bajos())
	if sonido_xr:
		_festejar_paso()
	_actualizar_ui_paso()
	print("Crochet RV: Transición automática a Punto Bajo")


func _reiniciar_leccion() -> void:
	_soltar_objeto_si_agarrado("ovillo")
	_soltar_objeto_si_agarrado("ganchillo")
	_soltar_objeto_si_agarrado("hilo")

	modo_demo = false
	mostrando_resumen = false
	tiempo_transicion_postura = -1.0
	tiempo_transicion_cadeneta = -1.0
	tiempo_transicion_pb = -1.0
	tiempo_postura_estable = 0.0
	cooldown_paso_crochet = 0.0
	aviso_repeticion_dicho = false
	_limpiar_correccion()
	ovillo.transform = tf_inicial_ovillo
	ganchillo.transform = tf_inicial_ganchillo
	dist_tiron_base = -1.0
	_reiniciar_vuelta_lazada()
	if progreso_xr:
		progreso_xr.iniciar_etapa()

	if aro_enhebrado_1:
		aro_enhebrado_1.visible = false
	if aro_enhebrado_2:
		aro_enhebrado_2.visible = false
	if aro_enhebrado_3:
		aro_enhebrado_3.visible = false

	if leccion_activa == LeccionActiva.POSTURA:
		paso_postura = PasoPostura.ENHEBRAR_DEDOS
		fase_ganchillo_postura_ok = false
		paso_agarre = 0
		tiempo_en_paso_agarre = 0.0
		tiempo_fallo_agarre = 0.0
		prepara_mano_ok = false
		enhebrado_menique_ok = false
		enhebrado_anular_ok = false
		enhebrado_indice_ok = false
		pinza_tejido_ok = false
		p1_visto_dorso = false
		p2_visto_anular = false
		p3_fase_dorso = false
		p3_fase_detras = false
		lana_lado = 0
		lana_pos_lado = Vector3.ZERO
		tiempo_enhebrado_dedo = 0.0
		cooldown_enhebrado_dedo = 0.0
		tiempo_tracking_perdido_izq = 0.0
		tiempo_tracking_perdido_der = 0.0
		pos_aro_1_compartida = Vector3.ZERO
		pos_aro_2_compartida = Vector3.ZERO
		pos_aro_3_compartida = Vector3.ZERO
		tiempo_error_activo = 0.0
		error_actual_postura = ""
		cooldown_correccion_postura = 0.0
		altura_enganche_izq = -1.0
		pausa_post_enganche = 0.0
		if hilo_xr:
			hilo_xr.reiniciar()
	elif leccion_activa == LeccionActiva.PUNTO_BAJO:
		paso_punto_bajo = PasoPuntoBajo.ENHEBRAR_DEDOS
		_iniciar_agarre_tejer()
		enhebrado_menique_ok = false
		enhebrado_anular_ok = false
		enhebrado_indice_ok = false
		altura_enganche_izq = -1.0
		pausa_post_enganche = 0.0
		cooldown_enhebrado_dedo = 0.0
		if hilo_xr:
			hilo_xr.iniciar_modo_punto_bajo(ganchillo, _obtener_total_puntos_bajos())
	elif leccion_activa == LeccionActiva.CADENETA:
		paso_cadeneta = PasoCadeneta.ENHEBRAR_DEDOS
		_iniciar_agarre_tejer()
		enhebrado_menique_ok = false
		enhebrado_anular_ok = false
		enhebrado_indice_ok = false
		altura_enganche_izq = -1.0
		pausa_post_enganche = 0.0
		if hilo_xr:
			hilo_xr.iniciar_modo_cadeneta(ganchillo)
	else:
		paso_actual = PasoLeccion.ESTIRAR_HILO
		cruce_sujeto = false
		salio_por_dentro = false
		punta_nudo_previa = Vector3.ZERO
		cooldown_correccion_postura = 0.0
		_registrar_error_postura("", 0.0)
		_reiniciar_tiempos_paso_nudo()
		if hilo_xr:
			hilo_xr.reiniciar()

	_actualizar_ui_paso()
	print("Crochet RV: Lección reiniciada")


func _actualizar_ui_paso() -> void:
	_actualizar_color_boton(boton_demo_xr, modo_demo, Color(0.82, 0.56, 0.18))
	_actualizar_color_boton(boton_resumen_xr, mostrando_resumen, Color(0.58, 0.36, 0.78))
	_actualizar_color_boton(boton_pausa_xr, en_pausa, Color(0.24, 0.62, 0.56))
	if etiqueta_demo_xr:
		etiqueta_demo_xr.text = "Practicar" if modo_demo else "Ver Demo"
	if etiqueta_pausa_xr:
		etiqueta_pausa_xr.text = "Reanudar" if en_pausa else "Pausa"

	_actualizar_boton_leccion(boton_postura_xr, "0. Postura", "postura", (not modo_reto_hilera) and leccion_activa == LeccionActiva.POSTURA)
	_actualizar_boton_leccion(boton_nudo_xr, "1. Nudo", "nudo", (not modo_reto_hilera) and leccion_activa == LeccionActiva.NUDO_DESLIZADO)
	_actualizar_boton_leccion(boton_cadeneta_xr, "2. Cadeneta", "cadeneta", (not modo_reto_hilera) and leccion_activa == LeccionActiva.CADENETA)
	_actualizar_boton_leccion(boton_pb_xr, "3. P. Bajo", "punto_bajo", (not modo_reto_hilera) and leccion_activa == LeccionActiva.PUNTO_BAJO)
	_actualizar_boton_leccion(boton_hilera_xr, "4. Reto", "hilera", modo_reto_hilera)

	if titulo_ui:
		if en_pausa:
			titulo_ui.text = "CROCHET RV  •  ⏸ En pausa (descanso)"
		elif mostrando_resumen:
			titulo_ui.text = "CROCHET RV  •  Resumen de progreso y métricas"
		elif modo_reto_hilera:
			titulo_ui.text = "CROCHET RV  •  RETO FINAL: Hilera completa (Nudo + 8 cad. + 7 p. bajos)"
		elif leccion_activa == LeccionActiva.POSTURA:
			titulo_ui.text = "CROCHET RV  •  Etapa 0/3: Postura y agarre"
		elif leccion_activa == LeccionActiva.PUNTO_BAJO:
			titulo_ui.text = "CROCHET RV  •  Etapa 3/3: Punto bajo"
		elif leccion_activa == LeccionActiva.CADENETA:
			titulo_ui.text = "CROCHET RV  •  Etapa 2/3: Cadeneta"
		else:
			titulo_ui.text = "CROCHET RV  •  Etapa 1/3: Nudo deslizado"

	_actualizar_color_borde_tablero()


func _actualizar_boton_leccion(boton: MeshInstance3D, nombre: String, clave: String, activa: bool) -> void:
	if boton == null:
		return
	var completada: bool = progreso_xr != null and progreso_xr.esta_completada(clave)
	var etiqueta := boton.get_child(0) as Label3D
	if etiqueta:
		etiqueta.text = ("%s ✓" % nombre) if completada else nombre
	var color_inactivo: Color = Color(0.22, 0.48, 0.42, 1.0) if completada else Color(0.26, 0.44, 0.72, 1.0)
	_actualizar_color_boton(boton, activa, color_inactivo)


func _actualizar_color_borde_tablero() -> void:
	if borde_tablero == null or not (borde_tablero.material_override is StandardMaterial3D):
		return
	var mat := borde_tablero.material_override as StandardMaterial3D
	if tiempo_alerta_correccion > 0.0:
		mat.albedo_color = Color(0.96, 0.50, 0.22, 1.0)
	elif _leccion_esta_completada():
		mat.albedo_color = Color(0.32, 0.90, 0.56, 1.0)
	else:
		mat.albedo_color = Color(0.55, 0.45, 0.85, 1.0)


func _actualizar_estado_progreso_ui() -> void:
	if estado_progreso_ui == null or progreso_xr == null:
		return
	var linea: String = progreso_xr.obtener_linea_estado(_etapa_clave())
	if estado_progreso_ui.text != linea:
		estado_progreso_ui.text = linea


func _actualizar_color_boton(boton: MeshInstance3D, activo: bool, color_base: Color) -> void:
	if boton == null or not (boton.material_override is StandardMaterial3D):
		return
	var mat := boton.material_override as StandardMaterial3D
	if activo:
		mat.albedo_color = Color(0.24, 0.68, 0.44, 1.0)
	else:
		mat.albedo_color = color_base


func _animar_guias_nudo() -> void:
	# Azul: lo que hay que mover. Amarillo: a dónde llevarlo. Cuando está bien queda un solo punto verde.
	_ocultar_trayectoria_guia()
	punto_guia_animado.visible = false
	if paso_actual == PasoLeccion.COMPLETADO or not mano_izq["disponible"]:
		return
	var punta: Vector3 = ganchillo.to_global(Vector3(0.0, Y_PUNTA_GANCHILLO, 0.0))
	var centro: Vector3 = hilo_xr.obtener_centro_lazo_global()
	var normal: Vector3 = (hilo_xr.global_transform.basis * hilo_xr.normal_lazo_local).normalized()
	match paso_actual:
		PasoLeccion.ESTIRAR_HILO:
			_poner_puntos_guia_nudo(hilo_xr.obtener_punta_global(), mano_izq["indice_tip"])

		PasoLeccion.FORMAR_LAZO:
			# Camino circular alrededor de la yema: lo hecho en verde y lo que falta en azul.
			var c: Vector3 = hilo_xr.to_global(hilo_xr.centro_dedo_local)
			var eje: Vector3 = (hilo_xr.global_transform.basis * hilo_xr.eje_dedo_local).normalized()
			var rel: Vector3 = hilo_xr.obtener_punta_global() - c
			var lado: Vector3 = rel - eje * rel.dot(eje)
			if lado.length() < 0.004:
				return
			lado = lado.normalized() * 0.048
			var signo: float = 1.0 if hilo_xr.angulo_dedo_acumulado >= 0.0 else -1.0
			var hecho: float = absf(hilo_xr.angulo_dedo_acumulado)
			var ruta: Array[Vector3] = []
			for k in range(17):
				ruta.append(c + lado.rotated(eje, signo * (float(k) / 16.0 * hilo_xr.ANGULO_VUELTA_NUDO - hecho)))
			_actualizar_trayectoria_guia(ruta, hilo_xr.progreso_trazo_lazo)

		PasoLeccion.SUJETAR_CRUCE:
			_poner_puntos_guia_nudo(mano_izq["punta_pulgar"], _punto_en_indice_izq(mano_izq["punta_pulgar"]))

		PasoLeccion.METER_GANCHILLO:
			if mano_der["agarrando"] == "ganchillo":
				_poner_puntos_guia_nudo(punta, centro)

		PasoLeccion.ENGANCHAR_HEBRA:
			if fase_hebra == 0:
				_poner_puntos_guia_nudo(punta, hilo_xr.obtener_punto_hebra_trabajo_global() - normal * 0.012)

		PasoLeccion.SACAR_LAZADA:
			# Si salió por fuera, primero hay que volver a entrar por el lazo.
			var por_fuera: bool = hilo_xr.profundidad_en_lazo(punta) > 0.0 and not salio_por_dentro
			_poner_puntos_guia_nudo(punta, centro - normal * 0.015 if por_fuera else centro + normal * (DIST_SACAR_HEBRA + 0.010))

		PasoLeccion.TOMAR_HEBRAS:
			if izq_se_abrio:
				_poner_puntos_guia_nudo(_punto_cruce_izq(), hilo_xr.to_global(hilo_xr.to_local(ganchillo.to_global(Vector3(0.0, 0.042, 0.0))) + hilo_xr.CAIDA_HEBRAS * 0.8))


func _poner_puntos_guia_nudo(mueve: Vector3, destino: Vector3) -> void:
	if puntos_guia_nudo.is_empty():
		for i in range(3):
			var esfera := SphereMesh.new()
			esfera.radius = 0.0055
			esfera.height = 0.011
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.no_depth_test = true
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var punto := MeshInstance3D.new()
			punto.mesh = esfera
			punto.material_override = mat
			add_child(punto)
			_poner_borde_blanco(punto, 0.0055)
			puntos_guia_nudo.append(punto)
	puntos_guia_nudo[0].visible = true
	puntos_guia_nudo[0].global_position = mueve
	puntos_guia_nudo[1].visible = not nudo_va_bien
	puntos_guia_nudo[1].global_position = destino
	puntos_guia_nudo[1].scale = Vector3.ONE * (1.0 + sin(tiempo_anim * 5.0) * 0.20)
	(puntos_guia_nudo[0].material_override as StandardMaterial3D).albedo_color = Color(0.30, 1.0, 0.50, 0.95) if nudo_va_bien else _color_punto_mueve()
	(puntos_guia_nudo[1].material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.86, 0.20, 0.95)
	puntos_guia_nudo[0].scale = Vector3.ONE * (1.35 if nudo_va_bien else 1.0)
	# Caminito que corre desde lo que se mueve hasta su lugar.
	if puntos_camino.is_empty():
		for i in range(5):
			var paso_camino := MeshInstance3D.new()
			var bola := SphereMesh.new()
			bola.radius = 0.0030
			bola.height = 0.0060
			var mat_c := StandardMaterial3D.new()
			mat_c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat_c.albedo_color = Color(1.0, 0.93, 0.62, 1.0)
			paso_camino.mesh = bola
			paso_camino.material_override = mat_c
			add_child(paso_camino)
			puntos_camino.append(paso_camino)
	var con_camino: bool = not nudo_va_bien and mueve.distance_to(destino) > 0.035
	for i in range(puntos_camino.size()):
		var u: float = fmod(tiempo_anim * 0.55 + float(i) / float(puntos_camino.size()), 1.0)
		puntos_camino[i].visible = con_camino
		puntos_camino[i].global_position = mueve.lerp(destino, u)
		puntos_camino[i].scale = Vector3.ONE * clampf(sin(PI * u) * 1.5, 0.05, 1.0)


func _color_punto_mueve() -> Color:
	# El azul se pierde sobre la lana celeste o menta: ahí se usa fucsia.
	return Color(1.0, 0.32, 0.72, 1.0) if color_ovillo_actual.b > color_ovillo_actual.r + 0.10 and color_ovillo_actual.g > color_ovillo_actual.r + 0.10 else Color(0.20, 0.72, 1.0, 1.0)


func _poner_borde_blanco(punto: MeshInstance3D, radio: float) -> void:
	var borde := SphereMesh.new()
	borde.radius = radio * 1.38
	borde.height = radio * 2.76
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_FRONT
	mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	var aro := MeshInstance3D.new()
	aro.mesh = borde
	aro.material_override = mat
	punto.add_child(aro)


func _ocultar_trayectoria_guia() -> void:
	for punto in puntos_guia_nudo + puntos_camino:
		punto.visible = false
	for nodo_t in trayectoria_nodos:
		if nodo_t:
			nodo_t.visible = false


func _actualizar_trayectoria_guia(puntos_ruta: Array[Vector3], progreso: float, tamano: float = 1.0) -> void:
	if trayectoria_nodos.is_empty() or puntos_ruta.size() < 2:
		_ocultar_trayectoria_guia()
		return
	var total_n: int = trayectoria_nodos.size()
	var segs: int = puntos_ruta.size() - 1
	var prog_c: float = clampf(progreso, 0.0, 1.0)
	var idx_hecho: int = int(floor(prog_c * float(total_n)))
	var restantes: int = maxi(1, total_n - idx_hecho)
	var idx_onda: int = mini(total_n - 1, idx_hecho + int(floor(fmod(tiempo_anim * 1.35, 1.0) * float(restantes))))
	var pulso: float = 1.0 + sin(tiempo_anim * 7.5) * 0.30
	for i in range(total_n):
		var nodo_t: MeshInstance3D = trayectoria_nodos[i]
		if nodo_t == null:
			continue
		var u: float = float(i) / float(total_n - 1)
		var pf: float = u * float(segs)
		var s_idx: int = mini(int(pf), segs - 1)
		var s_frac: float = pf - float(s_idx)
		nodo_t.visible = true
		nodo_t.global_position = puntos_ruta[s_idx].lerp(puntos_ruta[s_idx + 1], s_frac)
		var mat_t := nodo_t.material_override as StandardMaterial3D
		if i < idx_hecho:
			if mat_t:
				mat_t.albedo_color = Color(0.24, 0.92, 0.52, 0.92)
			nodo_t.scale = Vector3(0.88, 0.88, 0.88) * tamano
		elif i == idx_onda:
			if mat_t:
				mat_t.albedo_color = Color(1.0, 0.86, 0.18, 1.0)
			nodo_t.scale = Vector3(1.50 * pulso, 1.50 * pulso, 1.50 * pulso) * tamano
		else:
			if mat_t:
				mat_t.albedo_color = _color_punto_mueve()
			nodo_t.scale = Vector3.ONE * tamano


func _animar_guia_enganche_izq() -> void:
	aro_guia.visible = false
	if leccion_activa == LeccionActiva.POSTURA:
		var pulso_p: float = 1.0 + sin(tiempo_anim * 5.0) * 0.25
		if not fase_ganchillo_postura_ok:
			_ocultar_trayectoria_guia()
			if mano_der["agarrando"] != "ganchillo":
				punto_guia_animado.visible = true
				punto_guia_animado.global_position = ganchillo.to_global(Vector3(0.0, Y_ZONA_PLANA, 0.0)) + Vector3(0.0, 0.032, 0.0)
				punto_guia_animado.scale = Vector3.ONE * pulso_p * 0.5
			else:
				punto_guia_animado.visible = false
			return
		if not enhebrado_indice_ok:
			if not prepara_mano_ok:
				_ocultar_trayectoria_guia()
				punto_guia_animado.visible = false
				return
			if mano_der["agarrando"] != "hilo":
				_ocultar_trayectoria_guia()
				punto_guia_animado.visible = true
				punto_guia_animado.global_position = hilo_xr.obtener_punta_global()
				punto_guia_animado.scale = Vector3(pulso_p, pulso_p, pulso_p)
				return
			punto_guia_animado.visible = false
			var p_g1: Vector3 = pos_aro_1_compartida if pos_aro_1_compartida != Vector3.ZERO else mano_izq.get("menique", ovillo.global_position)
			var p_g2: Vector3 = pos_aro_2_compartida if pos_aro_2_compartida != Vector3.ZERO else mano_izq.get("medio", p_g1)
			var p_g3: Vector3 = pos_aro_3_compartida if pos_aro_3_compartida != Vector3.ZERO else mano_izq.get("punta_indice", p_g2)
			# El recorrido pasa por encima de las yemas: es el camino que la mano derecha sí puede hacer.
			var n_g: Vector3 = mano_izq.get("normal_palma", Vector3.BACK)
			var alto_g: Vector3 = (mano_izq.get("medio_prox", p_g2) - mano_izq.get("muneca", p_g1)).normalized()
			var t_men: Vector3 = mano_izq.get("menique_tip", p_g1)
			var t_anu: Vector3 = mano_izq.get("anular_tip", p_g1)
			var t_med: Vector3 = mano_izq.get("medio_tip", p_g2)
			var t_ind: Vector3 = mano_izq.get("indice_tip", p_g3)
			if not enhebrado_menique_ok:
				var sobre_1: Vector3 = t_men.lerp(t_anu, 0.5) + alto_g * 0.015
				_actualizar_trayectoria_guia([p_g1 - n_g * 0.030, sobre_1, p_g1 + n_g * 0.020], 0.0)
			elif not enhebrado_anular_ok:
				_actualizar_trayectoria_guia([p_g1 + n_g * 0.020, p_g2], 0.0)
			else:
				var sobre_3: Vector3 = t_med.lerp(t_ind, 0.5) + alto_g * 0.015
				_actualizar_trayectoria_guia([p_g2, sobre_3, p_g3, t_ind + alto_g * 0.015, t_ind + n_g * 0.025], 0.0)
			return
		_ocultar_trayectoria_guia()
		punto_guia_animado.visible = false
		return

	# Agarre para tejer. Azul: lo que se mueve. Amarillo: a dónde va. Verde: así está bien.
	_ocultar_trayectoria_guia()
	punto_guia_animado.visible = false
	if paso_agarre_tejer == 0:
		if mano_der["agarrando"] != "ganchillo":
			punto_guia_animado.visible = true
			punto_guia_animado.global_position = ganchillo.to_global(Vector3(0.0, Y_ZONA_PLANA, 0.0)) + Vector3(0.0, 0.032, 0.0)
			punto_guia_animado.scale = Vector3.ONE * (0.5 + sin(tiempo_anim * 5.0) * 0.12)
		return
	if not mano_izq["disponible"]:
		return
	match paso_agarre_tejer:
		1:
			_poner_puntos_guia_nudo(_punto_puno_izq(), _punto_cercano_hebra(_punto_puno_izq()))
		2:
			var yema: Vector3 = mano_izq["indice_tip"]
			var linea: Vector3 = Geometry3D.get_closest_point_to_segment(yema, _punto_puno_izq(), ganchillo.to_global(Vector3(0.0, 0.042, 0.0)))
			_poner_puntos_guia_nudo(yema, linea + Vector3(0.0, 0.045 if indice_visto_debajo else -0.018, 0.0))
		3:
			# Un punto azul en cada dedo que pellizca y el amarillo en el nudo.
			_poner_puntos_guia_nudo(mano_izq["punta_pulgar"], hilo_xr.obtener_base_tejido_global())
			puntos_guia_nudo[2].visible = true
			puntos_guia_nudo[2].global_position = mano_izq["medio_tip"]
			(puntos_guia_nudo[2].material_override as StandardMaterial3D).albedo_color = (puntos_guia_nudo[0].material_override as StandardMaterial3D).albedo_color


func _animar_guias_movimiento() -> void:
	if aro_guia == null or punto_guia_animado == null or hilo_xr == null:
		return

	var fase: float = fmod(tiempo_anim * 0.65, 1.0)
	for punto in puntos_guia_nudo + puntos_camino:
		punto.visible = false
	if leccion_activa == LeccionActiva.PUNTO_BAJO:
		_animar_guias_punto_bajo(fase)
		return
	aro_guia.rotation = Vector3.ZERO
	if leccion_activa == LeccionActiva.POSTURA:
		if paso_postura == PasoPostura.COMPLETADO:
			_ocultar_trayectoria_guia()
			aro_guia.visible = false
			punto_guia_animado.visible = false
			return
		_animar_guia_enganche_izq()
		return
	if leccion_activa == LeccionActiva.CADENETA:
		_animar_guias_cadeneta(fase)
		return

	aro_guia.visible = false
	_animar_guias_nudo()
	punto_guia_animado.scale = Vector3.ONE


func _mostrar_guia_postura_o_lazada(fase: float, tension_ok: bool, gancho_ok: bool) -> void:
	punto_guia_animado.visible = true
	if not tension_ok:
		aro_guia.visible = false
		var pulso_h: float = 1.0 + sin(tiempo_anim * 5.0) * 0.25
		punto_guia_animado.global_position = _punto_pellizco_medio()
		punto_guia_animado.scale = Vector3(pulso_h, pulso_h, pulso_h) * 0.5
	elif not gancho_ok:
		aro_guia.visible = false
		var pulso_g: float = 1.0 + sin(tiempo_anim * 5.0) * 0.25
		punto_guia_animado.global_position = ganchillo.to_global(Vector3(0.0, -0.035, 0.0))
		punto_guia_animado.scale = Vector3(pulso_g, pulso_g, pulso_g)
	else:
		var seg: Array[Vector3] = hilo_xr.obtener_segmento_hebra_cadeneta_global()
		var puente: Vector3 = seg[0].lerp(seg[1], 0.50)
		aro_guia.visible = true
		aro_guia.global_position = puente
		aro_guia.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		aro_guia.scale = Vector3(0.82, 0.82, 0.82)
		var ang: float = fase * TAU
		punto_guia_animado.global_position = puente + Vector3(0.0, cos(ang) * 0.040, sin(ang) * 0.040)
		punto_guia_animado.scale = Vector3(0.55, 0.55, 0.55)


func _guiar_lazada(avance: float) -> void:
	# Recorrido de la punta: por debajo de la hebra, por detrás y arriba.
	var m: Dictionary = _marco_lazada()
	var base: Vector3 = (m["origen"] as Vector3) + (m["hebra"] as Vector3) * 0.028
	var ruta: Array[Vector3] = [
		base - (m["encima"] as Vector3) * 0.022,
		base - (m["encima"] as Vector3) * 0.010 + (m["detras"] as Vector3) * 0.014,
		base + (m["encima"] as Vector3) * 0.010 + (m["detras"] as Vector3) * 0.014,
		base + (m["encima"] as Vector3) * 0.024,
	]
	_actualizar_trayectoria_guia(ruta, avance, 0.45)


func _mostrar_guia_jalon(pos_origen: Vector3, fase: float, distancia: float) -> void:
	punto_guia_animado.visible = true
	var dir_atras: Vector3 = -ganchillo.global_transform.basis.y.normalized() * distancia
	punto_guia_animado.global_position = pos_origen + dir_atras * fase
	punto_guia_animado.scale = Vector3(0.55, 0.55, 0.55)


func _animar_guias_cadeneta(fase: float) -> void:
	aro_guia.visible = false
	var tension_ok: bool = _tejido_sujeto()
	var gancho_ok: bool = mano_der["agarrando"] == "ganchillo"

	match paso_cadeneta:
		PasoCadeneta.ENHEBRAR_DEDOS:
			_animar_guia_enganche_izq()
		PasoCadeneta.TOMAR_LAZADA:
			if not (tension_ok and gancho_ok):
				_ocultar_trayectoria_guia()
				_mostrar_guia_postura_o_lazada(fase, tension_ok, gancho_ok)
			else:
				punto_guia_animado.visible = false
				_guiar_lazada(hilo_xr.progreso_lazada_cadeneta)
		PasoCadeneta.PASAR_LAZADA:
			punto_guia_animado.visible = false
			var dir_atras: Vector3 = -ganchillo.global_transform.basis.y.normalized() * DISTANCIA_JALON_CADENETA
			_actualizar_trayectoria_guia([pos_inicio_jalon_cadeneta, pos_inicio_jalon_cadeneta + dir_atras], hilo_xr.progreso_jalon_cadeneta, 0.6)
		PasoCadeneta.COMPLETADO:
			_ocultar_trayectoria_guia()
			punto_guia_animado.visible = false


func _animar_guias_punto_bajo(fase: float) -> void:
	aro_guia.visible = false
	var tension_ok: bool = _tejido_sujeto()
	var gancho_ok: bool = mano_der["agarrando"] == "ganchillo"

	match paso_punto_bajo:
		PasoPuntoBajo.ENHEBRAR_DEDOS:
			_animar_guia_enganche_izq()

		PasoPuntoBajo.ENTRAR_ESLABON:
			var pos_esl: Vector3 = hilo_xr.obtener_posicion_eslabon_pb_global()
			if not gancho_ok:
				_ocultar_trayectoria_guia()
				punto_guia_animado.visible = true
				var pulso_g: float = 1.0 + sin(tiempo_anim * 5.0) * 0.25
				punto_guia_animado.global_position = ganchillo.to_global(Vector3(0.0, -0.035, 0.0))
				punto_guia_animado.scale = Vector3(pulso_g, pulso_g, pulso_g)
			else:
				punto_guia_animado.visible = false
				_actualizar_trayectoria_guia([
					pos_esl + Vector3(0.0, 0.004, 0.068),
					pos_esl + Vector3(0.0, 0.004, -0.025),
				], 0.0, 0.5)
		PasoPuntoBajo.PRIMERA_LAZADA, PasoPuntoBajo.SEGUNDA_LAZADA:
			if not (tension_ok and gancho_ok):
				_ocultar_trayectoria_guia()
				_mostrar_guia_postura_o_lazada(fase, tension_ok, gancho_ok)
			else:
				punto_guia_animado.visible = false
				_guiar_lazada(hilo_xr.progreso_lazada_pb)
		PasoPuntoBajo.SACAR_PRIMER_LAZO, PasoPuntoBajo.CERRAR_PUNTOS:
			punto_guia_animado.visible = false
			var origen_jal: Vector3 = pos_inicio_jalon_pb
			if origen_jal == Vector3.ZERO or origen_jal.y < 0.84:
				origen_jal = ganchillo.to_global(Vector3(0.0, Y_PUNTA_GANCHILLO, 0.0))
			var dir_atras: Vector3 = -ganchillo.global_transform.basis.y.normalized() * DISTANCIA_JALON_CADENETA
			_actualizar_trayectoria_guia([origen_jal, origen_jal + dir_atras], hilo_xr.progreso_jalon_pb, 0.6)
		PasoPuntoBajo.COMPLETADO:
			_ocultar_trayectoria_guia()
			punto_guia_animado.visible = false


func _actualizar_barra_progreso() -> void:
	if barra_relleno == null:
		return

	var progreso: float = _calcular_progreso_actual()
	if progreso <= 0.001:
		barra_relleno.visible = false
	else:
		barra_relleno.visible = true
		barra_relleno.scale.x = progreso
		barra_relleno.position.x = -ANCHO_BARRA_PROGRESO * (1.0 - progreso) * 0.5


func _calcular_progreso_actual() -> float:
	if leccion_activa == LeccionActiva.POSTURA:
		if paso_postura == PasoPostura.COMPLETADO:
			return 1.0
		var base_p: float = 0.0
		if fase_ganchillo_postura_ok:
			base_p += 0.20
		else:
			base_p += 0.05 * float(paso_agarre)
		if prepara_mano_ok:
			base_p += 0.15
		if enhebrado_menique_ok:
			base_p += 0.20
		if enhebrado_anular_ok:
			base_p += 0.15
		if enhebrado_indice_ok:
			base_p += 0.15
		if pinza_tejido_ok:
			base_p += 0.15
		elif enhebrado_indice_ok:
			base_p += clampf(tiempo_postura_estable / TIEMPO_SUJETA_LANA, 0.0, 1.0) * 0.15
		return clampf(base_p, 0.0, 1.0)

	if leccion_activa == LeccionActiva.PUNTO_BAJO:
		if paso_punto_bajo == PasoPuntoBajo.COMPLETADO:
			return 1.0
		var pesos_pb: Dictionary = {
			PasoPuntoBajo.ENTRAR_ESLABON: 0.0,
			PasoPuntoBajo.PRIMERA_LAZADA: 0.2,
			PasoPuntoBajo.SACAR_PRIMER_LAZO: 0.4,
			PasoPuntoBajo.SEGUNDA_LAZADA: 0.6,
			PasoPuntoBajo.CERRAR_PUNTOS: 0.8,
		}
		var base_pb: float = float(hilo_xr.cantidad_puntos_bajos if hilo_xr else 0)
		var sub_pb: float = float(pesos_pb.get(paso_punto_bajo, 0.0))
		if paso_punto_bajo == PasoPuntoBajo.ENHEBRAR_DEDOS:
			return float(paso_agarre_tejer) * 0.05
		return 0.20 + 0.80 * clampf((base_pb + sub_pb) / float(_obtener_total_puntos_bajos()), 0.0, 1.0)

	if leccion_activa == LeccionActiva.CADENETA:
		if paso_cadeneta == PasoCadeneta.COMPLETADO:
			return 1.0
		var base_cad: float = float(hilo_xr.cantidad_cadenetas if hilo_xr else 0)
		var sub_paso: float = 0.5 if paso_cadeneta == PasoCadeneta.PASAR_LAZADA else 0.0
		if paso_cadeneta == PasoCadeneta.ENHEBRAR_DEDOS:
			return float(paso_agarre_tejer) * 0.05
		return 0.20 + 0.80 * clampf((base_cad + sub_paso) / float(_obtener_total_cadenetas()), 0.0, 1.0)

	if paso_actual == PasoLeccion.COMPLETADO:
		return 1.0
	var parte: float = 0.0
	if hilo_xr and paso_actual == PasoLeccion.FORMAR_LAZO:
		parte = hilo_xr.progreso_trazo_lazo
	elif hilo_xr and paso_actual == PasoLeccion.AJUSTAR_NUDO:
		parte = hilo_xr.factor_ajuste
	return (float(paso_actual) + parte * 0.95) / 8.0


func _leer_articulacion_mundo(tracker: XRHandTracker, joint_id: int, respaldo: Vector3) -> Vector3:
	var flags: int = tracker.get_hand_joint_flags(joint_id)
	if (flags & XRHandTracker.HAND_JOINT_FLAG_POSITION_VALID) != 0:
		return xr_origin.to_global(tracker.get_hand_joint_transform(joint_id).origin)
	return respaldo


func _obtener_datos_pinza(mano: Dictionary, seguimiento: XRNode3D) -> Dictionary:
	var tracker: XRHandTracker = mano["tracker"]
	if tracker == null:
		tracker = XRServer.get_tracker(mano["tracker_id"]) as XRHandTracker
		mano["tracker"] = tracker

	var respaldo: Node3D = mano["respaldo"]
	var respaldo_pos: Vector3 = respaldo.global_position if respaldo else seguimiento.global_position
	var basis_mano: Basis = seguimiento.global_transform.basis.orthonormalized()

	if tracker and tracker.has_tracking_data:
		var flags_pulgar: int = tracker.get_hand_joint_flags(XRHandTracker.HAND_JOINT_THUMB_TIP)
		var flags_indice: int = tracker.get_hand_joint_flags(XRHandTracker.HAND_JOINT_INDEX_FINGER_TIP)
		var pos_valida: int = XRHandTracker.HAND_JOINT_FLAG_POSITION_VALID

		if (flags_pulgar & pos_valida) != 0 and (flags_indice & pos_valida) != 0:
			var pos_pulgar: Vector3 = xr_origin.to_global(
				tracker.get_hand_joint_transform(XRHandTracker.HAND_JOINT_THUMB_TIP).origin
			)
			var pos_indice: Vector3 = xr_origin.to_global(
				tracker.get_hand_joint_transform(XRHandTracker.HAND_JOINT_INDEX_FINGER_TIP).origin
			)
			var pos_prox: Vector3 = _leer_articulacion_mundo(
				tracker,
				XRHandTracker.HAND_JOINT_INDEX_FINGER_PHALANX_PROXIMAL,
				pos_indice + basis_mano.z * 0.05
			)
			var pos_ind_medio: Vector3 = _leer_articulacion_mundo(
				tracker,
				XRHandTracker.HAND_JOINT_INDEX_FINGER_PHALANX_INTERMEDIATE,
				pos_prox.lerp(pos_indice, 0.5)
			)
			var pos_palma: Vector3 = _leer_articulacion_mundo(
				tracker,
				XRHandTracker.HAND_JOINT_PALM,
				seguimiento.global_position
			)
			var pos_medio_punta: Vector3 = _leer_articulacion_mundo(
				tracker,
				XRHandTracker.HAND_JOINT_MIDDLE_FINGER_TIP,
				pos_indice
			)
			var pos_medio: Vector3 = _leer_articulacion_mundo(
				tracker,
				XRHandTracker.HAND_JOINT_MIDDLE_FINGER_PHALANX_INTERMEDIATE,
				pos_palma.lerp(pos_medio_punta, 0.55)
			)
			var pos_anular: Vector3 = _leer_articulacion_mundo(
				tracker,
				XRHandTracker.HAND_JOINT_RING_FINGER_PHALANX_INTERMEDIATE,
				pos_palma
			)
			var pos_menique: Vector3 = _leer_articulacion_mundo(
				tracker,
				XRHandTracker.HAND_JOINT_PINKY_FINGER_PHALANX_PROXIMAL,
				pos_anular
			)
			# Nuevas articulaciones completas (sin alterar las claves existentes)
			var pos_muneca: Vector3 = _leer_articulacion_mundo(
				tracker,
				XRHandTracker.HAND_JOINT_WRIST,
				pos_palma
			)
			var pos_medio_prox: Vector3 = _leer_articulacion_mundo(
				tracker,
				XRHandTracker.HAND_JOINT_MIDDLE_FINGER_PHALANX_PROXIMAL,
				pos_palma.lerp(pos_medio, 0.5)
			)
			var pos_anular_prox: Vector3 = _leer_articulacion_mundo(
				tracker,
				XRHandTracker.HAND_JOINT_RING_FINGER_PHALANX_PROXIMAL,
				pos_palma.lerp(pos_anular, 0.5)
			)
			var pos_anular_tip: Vector3 = _leer_articulacion_mundo(
				tracker,
				XRHandTracker.HAND_JOINT_RING_FINGER_TIP,
				pos_anular
			)
			var pos_menique_inter: Vector3 = _leer_articulacion_mundo(
				tracker,
				XRHandTracker.HAND_JOINT_PINKY_FINGER_PHALANX_INTERMEDIATE,
				pos_menique
			)
			var pos_menique_tip: Vector3 = _leer_articulacion_mundo(
				tracker,
				XRHandTracker.HAND_JOINT_PINKY_FINGER_TIP,
				pos_menique_inter
			)
			var normal_palma: Vector3 = (pos_menique - pos_muneca).cross(pos_prox - pos_muneca)
			if normal_palma.length_squared() >= 0.00001:
				normal_palma = normal_palma.normalized()
			else:
				normal_palma = basis_mano.y.normalized()
			var agarre_palma: bool = pos_medio_punta.distance_to(pos_palma) <= 0.052
			var dir_ind: Vector3 = pos_indice - pos_prox
			var eje_indice: Vector3 = dir_ind.normalized() if dir_ind.length_squared() >= 0.0001 else (-basis_mano.z).normalized()

			return {
				"disponible": true,
				"punto": (pos_pulgar + pos_indice) * 0.5,
				"punta_pulgar": pos_pulgar,
				"punta_indice": pos_indice,
				"indice_proximal": pos_prox,
				"indice_medio": pos_ind_medio,
				"eje_indice": eje_indice,
				"medio": pos_medio,
				"medio_punta": pos_medio_punta,
				"anular_punta": pos_anular,
				"menique": pos_menique,
				"palma": pos_palma,
				"basis": basis_mano,
				"distancia_dedos": pos_pulgar.distance_to(pos_indice),
				"agarre_palma": agarre_palma,
				# Claves nuevas para validación anatómica real del agarre de lana
				"muneca": pos_muneca,
				"indice_prox": pos_prox,
				"indice_inter": pos_ind_medio,
				"indice_tip": pos_indice,
				"medio_prox": pos_medio_prox,
				"medio_inter": pos_medio,
				"medio_tip": pos_medio_punta,
				"anular_prox": pos_anular_prox,
				"anular_inter": pos_anular,
				"anular_tip": pos_anular_tip,
				"menique_prox": pos_menique,
				"menique_inter": pos_menique_inter,
				"menique_tip": pos_menique_tip,
				"normal_palma": normal_palma,
			}

	return {
		"disponible": false,
		"punto": respaldo_pos,
		"punta_pulgar": respaldo_pos,
		"punta_indice": respaldo_pos,
		"indice_proximal": respaldo_pos,
		"indice_medio": respaldo_pos,
		"eje_indice": -basis_mano.z.normalized(),
		"medio": respaldo_pos,
		"medio_punta": respaldo_pos,
		"anular_punta": respaldo_pos,
		"menique": respaldo_pos,
		"palma": respaldo_pos,
		"basis": basis_mano,
		"distancia_dedos": 999.0,
		"agarre_palma": false,
	}


func _punto_cercano_ganchillo(punto_pinza: Vector3) -> Vector3:
	var eje: Vector3 = ganchillo.global_transform.basis.y.normalized()
	var extremo_a: Vector3 = ganchillo.global_position - eje * SEMI_LONGITUD_GANCHILLO
	var extremo_b: Vector3 = ganchillo.global_position + eje * SEMI_LONGITUD_GANCHILLO
	return Geometry3D.get_closest_point_to_segment(punto_pinza, extremo_a, extremo_b)


func _actualizar_colores() -> void:
	_aplicar_color_material(
		material_ovillo,
		_modo_objeto("ovillo"),
		color_ovillo_actual,
		color_ovillo_actual.lightened(0.22),
		color_ovillo_actual * 0.28
	)
	if material_ganchillo:
		var modo_g: String = _modo_objeto("ganchillo")
		material_ganchillo.albedo_color = COLOR_GANCHILLO_NORMAL
		if modo_g == "cerca":
			material_ganchillo.emission_enabled = true
			material_ganchillo.emission = Color(0.10, 0.16, 0.12, 1.0)
		else:
			material_ganchillo.emission_enabled = false
	if hilo_xr:
		hilo_xr.aplicar_estado_visual(_modo_objeto("hilo"))


func _modo_objeto(nombre: String) -> String:
	if mano_izq["agarrando"] == nombre or mano_der["agarrando"] == nombre:
		return "agarrado"
	if (mano_izq["agarrando"] == "" and mano_izq["cerca_de"] == nombre) or (
		mano_der["agarrando"] == "" and mano_der["cerca_de"] == nombre
	):
		return "cerca"
	return "normal"


func _aplicar_color_material(
	mat: StandardMaterial3D,
	modo: String,
	color_normal: Color,
	color_cerca: Color,
	emision_cerca: Color
) -> void:
	if mat == null:
		return

	match modo:
		"agarrado":
			mat.albedo_color = COLOR_AGARRADO
			mat.emission_enabled = true
			mat.emission = Color(0.15, 0.35, 0.20, 1.0)
		"cerca":
			mat.albedo_color = color_cerca
			mat.emission_enabled = true
			mat.emission = emision_cerca
		_:
			mat.albedo_color = color_normal
			mat.emission_enabled = false


func _mensaje_faltante_postura(prefijo: String, tension_ok: bool, gancho_ok: bool) -> String:
	if not tension_ok and not gancho_ok:
		return "%s: Vuelve a tu agarre\nToma el ganchillo y pellizca el tejido con pulgar y medio" % prefijo
	if not tension_ok:
		return "%s: Sujeta el tejido\nPellízcalo con pulgar y medio, y estira el índice para tensar" % prefijo
	if not gancho_ok:
		return "%s: Toma el ganchillo\nSujeta el mango por la parte plana con tu mano derecha" % prefijo
	return ""


func _aplicar_mensaje_tablero(texto_base: String) -> void:
	var salida: String = texto_base
	var hay_alerta: bool = not modo_demo and not mostrando_resumen and tiempo_alerta_correccion > 0.0 and not alerta_correccion.is_empty()
	if hay_alerta:
		var primera_linea: String = texto_base.split("\n")[0]
		salida = "%s\n⚠ Corrección: %s" % [primera_linea, alerta_correccion]

	var mostrar_en_pizarra: bool = mostrando_resumen or _leccion_esta_completada()
	if mensaje:
		mensaje.visible = mostrar_en_pizarra
		if mostrar_en_pizarra:
			var es_largo: bool = mostrando_resumen or salida.count("\n") >= 2 or salida.length() > 115
			var tamano_objetivo: int = 16 if es_largo else 22
			if mensaje.font_size != tamano_objetivo:
				mensaje.font_size = tamano_objetivo
			mensaje.position = Vector3(0.0, 1.565, -1.70) if es_largo else Vector3(0.0, 1.535, -1.70)
			if mensaje.text != salida:
				mensaje.text = salida
	if estado_progreso_ui:
		estado_progreso_ui.visible = not mostrar_en_pizarra
	if barra_relleno and mostrar_en_pizarra:
		barra_relleno.visible = false

	if panel_manos:
		panel_manos.visible = false

	if not mostrando_resumen and not mostrando_transicion:
		if not hay_alerta:
			# Al terminar, Ovillín dice solo la felicitación; los números quedan en la pizarra y en Resumen.
			_hablar_ovillin(salida.split("\n")[0] if _leccion_esta_completada() else salida)
		if borde_manos and borde_manos.material_override is StandardMaterial3D:
			var mat_bm := borde_manos.material_override as StandardMaterial3D
			if hay_alerta:
				mat_bm.albedo_color = Color(0.96, 0.50, 0.22, 1.0)
			elif _leccion_esta_completada():
				mat_bm.albedo_color = Color(0.32, 0.90, 0.56, 1.0)
			else:
				mat_bm.albedo_color = Color(0.32, 0.72, 0.98, 1.0)


func _actualizar_mensaje_general() -> void:
	if en_inicio:
		if mensaje:
			mensaje.visible = false
		return
	if not aviso_mano.is_empty():
		_aplicar_mensaje_tablero(Contenidos.AVISO_MANOS[aviso_mano])
		return
	var texto: String = ""
	var pct: int = int(round(_calcular_progreso_actual() * 100.0))

	if en_pausa:
		_aplicar_mensaje_tablero("⏸ Pausa / Descanso\nRelaja tus ojos y brazos. Toca 'Reanudar' cuando estés listo.")
		return

	if mostrando_resumen:
		texto = progreso_xr.obtener_resumen_sesion_detallado() if progreso_xr else "Sin datos de progreso."
		_aplicar_mensaje_tablero(texto)
		return

	if modo_demo:
		var clave_d: String = _leccion_demo()
		var parte_d: int = _parte_demo()
		texto = "Demostración - %s: paso %d de %d\n%s" % [Contenidos.NOMBRES_DEMO[clave_d], parte_d + 1, Contenidos.DEMOS[clave_d].size(), Contenidos.DEMOS[clave_d][parte_d]]
		_aplicar_mensaje_tablero(texto)
		return

	if leccion_activa == LeccionActiva.POSTURA:
		if paso_postura == PasoPostura.COMPLETADO:
			texto = "¡Excelente postura! (100%)\nGanaste tu primera recompensa en la bandeja"
		else:
			if not fase_ganchillo_postura_ok:
				texto = _texto_paso_agarre()
			elif not prepara_mano_ok:
				texto = "Postura - Fase 2: Prepara tu mano\nGira tu palma izquierda hacia ti y levanta el dedo índice"
			elif not enhebrado_menique_ok:
				texto = "Postura - Fase 2 (1/3): Entre meñique y anular\nCon tu mano derecha, toma la lana y pásala entre meñique y anular izquierdo"
			elif not enhebrado_anular_ok:
				texto = "Postura - Fase 2 (2/3): Sobre anular y medio\nSin soltar la lana, crúzala por la palma sobre anular y dedo medio"
			elif not enhebrado_indice_ok:
				texto = "Postura - Fase 2 (3/3): Detrás del índice levantado\nLleva la lana por detrás de tu dedo índice izquierdo levantado"
			else:
				texto = "Postura - Fase 2: Sujeta la lana con tres dedos (%d%%)\nDobla meñique, anular y medio. Deja índice y pulgar abiertos, en forma de L" % pct
		_aplicar_mensaje_tablero(texto)
		return

	if leccion_activa == LeccionActiva.PUNTO_BAJO:
		var total_pb_act: int = _obtener_total_puntos_bajos()
		var num_pb: int = mini((hilo_xr.cantidad_puntos_bajos if hilo_xr else 0) + 1, total_pb_act)
		var prefijo_pb: String = ("Reto Hilera - P. Bajo (%d/%d - %d%%)" if modo_reto_hilera else "Punto Bajo (%d/%d - %d%%)") % [num_pb, total_pb_act, pct]
		var tension_ok: bool = _tejido_sujeto()
		var gancho_ok: bool = mano_der["agarrando"] == "ganchillo"
		match paso_punto_bajo:
			PasoPuntoBajo.ENHEBRAR_DEDOS:
				texto = _texto_agarre_tejer()
			PasoPuntoBajo.ENTRAR_ESLABON:
				if not gancho_ok:
					texto = "%s [1 orificio]: Toma el ganchillo\nSujeta el mango del ganchillo con tu mano derecha" % prefijo_pb
				elif not tension_ok:
					texto = _mensaje_faltante_postura(prefijo_pb, tension_ok, gancho_ok)
				else:
					texto = "%s [Paso 1/5]: Mete por la cadena\nIntroduce la punta del gancho de frente por el aro celeste" % prefijo_pb
			PasoPuntoBajo.PRIMERA_LAZADA:
				texto = _mensaje_faltante_postura(prefijo_pb, tension_ok, gancho_ok)
				if texto.is_empty():
					texto = "%s [Paso 2/5]: Toma lazada detrás ✓\nPasa la punta por debajo de la hebra y súbela por detrás" % prefijo_pb
			PasoPuntoBajo.SACAR_PRIMER_LAZO:
				texto = "%s [Paso 3/5]: Jala por la cadena\nSaca el hilo hacia adelante (quedarán 2 orificios en gancho)" % prefijo_pb
			PasoPuntoBajo.SEGUNDA_LAZADA:
				texto = _mensaje_faltante_postura(prefijo_pb, tension_ok, gancho_ok)
				if texto.is_empty():
					texto = "%s [Paso 4/5 - 2 orificios]: Toma lazada de nuevo\nOtra vez: por debajo de la hebra y arriba por detrás" % prefijo_pb
			PasoPuntoBajo.CERRAR_PUNTOS:
				texto = "%s [Paso 5/5 - 2 orificios]: Pasa por los 2 orificios\nJala hacia atrás atravesando los 2 orificios que quedan" % prefijo_pb
			PasoPuntoBajo.COMPLETADO:
				var resumen_pb: String = progreso_xr.obtener_resumen_sesion_detallado() if progreso_xr else "¡Buen trabajo!"
				texto = "¡Completado! Mira tu pieza 3D en la mesa\n%s" % resumen_pb
		_aplicar_mensaje_tablero(texto)
		return

	if leccion_activa == LeccionActiva.CADENETA:
		var total_cad_act: int = _obtener_total_cadenetas()
		var num_punto: int = mini((hilo_xr.cantidad_cadenetas if hilo_xr else 0) + 1, total_cad_act)
		var prefijo_cad: String = ("Reto Hilera - Cadeneta (%d/%d - %d%%)" if modo_reto_hilera else "Cadeneta (%d/%d - %d%%)") % [num_punto, total_cad_act, pct]
		var tension_ok: bool = _tejido_sujeto()
		var gancho_ok: bool = mano_der["agarrando"] == "ganchillo"
		match paso_cadeneta:
			PasoCadeneta.ENHEBRAR_DEDOS:
				texto = _texto_agarre_tejer()
			PasoCadeneta.TOMAR_LAZADA:
				texto = _mensaje_faltante_postura(prefijo_cad, tension_ok, gancho_ok)
				if texto.is_empty():
					texto = "%s: Haz una lazada\nPasa el gancho por debajo de la hebra brillante y súbelo por detrás" % prefijo_cad
			PasoCadeneta.PASAR_LAZADA:
				texto = "%s: Pasa la hebra por el lazo\nJala el ganchillo hacia atrás: la hebra brillante sale por dentro del lazo" % prefijo_cad
			PasoCadeneta.COMPLETADO:
				texto = "¡Cadeneta completada! (100%)\nContinuando automáticamente con el punto bajo..."
		_aplicar_mensaje_tablero(texto)
		return

	if paso_actual == PasoLeccion.COMPLETADO:
		texto = "¡Nudo deslizado completado! (100%)\nContinuando automáticamente con la cadeneta..."
	else:
		texto = _texto_paso_nudo(pct)
	_aplicar_mensaje_tablero(texto)


func _on_zona_deteccion_ovillo_area_entered(area: Area3D) -> void:
	print("Crochet RV: Area3D entró en zona del ovillo -> ", area.name)


func _on_zona_deteccion_ovillo_area_exited(area: Area3D) -> void:
	print("Crochet RV: Area3D salió de zona del ovillo -> ", area.name)

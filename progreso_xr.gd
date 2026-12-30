extends RefCounted

const Contenidos = preload("res://contenidos_xr.gd")

const RUTA_PROGRESO: String = "user://progreso_crochet_rv.json"
const RUTA_HISTORIAL_JSON: String = "user://historial_sesiones_crochet.json"
const RUTA_CSV: String = "user://resultados_crochet_rv_v2.csv"
const ETAPAS: Array[String] = ["postura", "nudo", "cadeneta", "punto_bajo", "hilera"]

var datos: Dictionary = {}
var errores_sesion_etapa: Dictionary = {}
var tiempos_sesion_etapa: Dictionary = {}
var errores_tipo: Dictionary = {}
var pasos_detalle: Array = []
var tiempo_etapa_actual: float = 0.0
var tiempo_paso_actual: float = 0.0
var tiempo_total_sesion: float = 0.0
var inicio_sesion: String = ""
var perdidas_mano: int = 0
var tiempo_sin_mano: float = 0.0
var fps_suma: float = 0.0
var fps_muestras: int = 0
var fps_minimo: float = 0.0
var reloj_fps: float = 0.0


func _init() -> void:
	cargar()
	# Cada vez que se abre la app empieza un participante nuevo, si el anterior ya tiene datos guardados.
	if _ya_registrado(codigo_participante()):
		datos["siguiente_participante"] = int(datos["siguiente_participante"]) + 1
	_empezar_participante()


func reiniciar_metricas_sesion() -> void:
	errores_sesion_etapa.clear()
	tiempos_sesion_etapa.clear()
	for k in ETAPAS:
		errores_sesion_etapa[k] = 0
		tiempos_sesion_etapa[k] = 0.0
	errores_tipo.clear()
	pasos_detalle.clear()
	tiempo_etapa_actual = 0.0
	tiempo_paso_actual = 0.0
	tiempo_total_sesion = 0.0
	inicio_sesion = Time.get_datetime_string_from_system(false, true)
	perdidas_mano = 0
	tiempo_sin_mano = 0.0
	fps_suma = 0.0
	fps_muestras = 0
	fps_minimo = 0.0
	reloj_fps = 0.0


func reiniciar_niveles_activos() -> void:
	# Nuevo participante: se cierra el registro anterior y se empieza en blanco.
	if tiene_datos():
		guardar_sesion_en_historial()
		datos["siguiente_participante"] = int(datos.get("siguiente_participante", 1)) + 1
	_empezar_participante()


func tiene_datos() -> bool:
	return not pasos_detalle.is_empty() or tiempo_total_sesion >= 10.0


func codigo_participante() -> String:
	return "Participante_%03d" % int(datos.get("siguiente_participante", 1))


func registrar_perdida_mano() -> void:
	perdidas_mano += 1


func medir_fluidez(delta: float) -> void:
	# Una muestra por segundo, sin contar los primeros segundos de carga.
	reloj_fps += delta
	if reloj_fps < 6.0:
		return
	reloj_fps = 5.0
	var fps: float = Engine.get_frames_per_second()
	fps_suma += fps
	fps_muestras += 1
	fps_minimo = fps if fps_muestras == 1 else minf(fps_minimo, fps)


func _empezar_participante() -> void:
	reiniciar_metricas_sesion()
	if not datos.has("completadas"):
		datos["completadas"] = {}
	if not datos.has("estrellas"):
		datos["estrellas"] = {}
	for k in ETAPAS:
		datos["completadas"][k] = false
		datos["estrellas"][k] = 0
	guardar()


func iniciar_etapa() -> void:
	tiempo_etapa_actual = 0.0
	tiempo_paso_actual = 0.0


func acumular_tiempo(delta: float) -> void:
	tiempo_etapa_actual += delta
	tiempo_paso_actual += delta
	tiempo_total_sesion += delta


func registrar_paso_completado(etapa: String, paso_nombre: String) -> void:
	pasos_detalle.append({
		"etapa": etapa,
		"paso": paso_nombre,
		"tiempo_s": snappedf(tiempo_paso_actual, 0.1),
	})
	tiempo_paso_actual = 0.0


func registrar_error(etapa: String, tipo_error: String) -> void:
	errores_sesion_etapa[etapa] = int(errores_sesion_etapa.get(etapa, 0)) + 1
	errores_tipo[tipo_error] = int(errores_tipo.get(tipo_error, 0)) + 1


func registrar_etapa_completada(etapa: String) -> int:
	var err_etapa: int = int(errores_sesion_etapa.get(etapa, 0))
	var estrellas_nuevas: int = 3 if err_etapa <= 2 else (2 if err_etapa <= 5 else 1)

	var completadas: Dictionary = datos["completadas"]
	completadas[etapa] = true

	var estrellas: Dictionary = datos["estrellas"]
	estrellas[etapa] = maxi(int(estrellas.get(etapa, 0)), estrellas_nuevas)

	var tiempos: Dictionary = datos["mejor_tiempo"]
	var mejor_prev: float = float(tiempos.get(etapa, 0.0))
	if mejor_prev <= 0.0 or tiempo_etapa_actual < mejor_prev:
		tiempos[etapa] = snappedf(tiempo_etapa_actual, 0.1)
	tiempos_sesion_etapa[etapa] = snappedf(tiempo_etapa_actual, 0.1)

	if etapa == "punto_bajo":
		datos["sesiones_completadas"] = int(datos.get("sesiones_completadas", 0)) + 1
		datos["ultimo_resumen"] = {
			"tiempo_total": snappedf(tiempo_total_sesion, 0.1),
			"errores_totales": obtener_total_errores_sesion(),
		}

	guardar()
	# Se guarda al terminar cada etapa; el mismo participante se actualiza, no se repite.
	guardar_sesion_en_historial()
	return estrellas_nuevas


func esta_completada(etapa: String) -> bool:
	var completadas: Dictionary = datos.get("completadas", {})
	return bool(completadas.get(etapa, false))


func obtener_estrellas_totales() -> int:
	var total: int = 0
	var estrellas: Dictionary = datos.get("estrellas", {})
	for k in ETAPAS:
		total += int(estrellas.get(k, 0))
	return total


func obtener_total_errores_sesion() -> int:
	var total: int = 0
	for k in ETAPAS:
		total += int(errores_sesion_etapa.get(k, 0))
	return total


func obtener_linea_estado(etapa: String) -> String:
	var est_totales: int = obtener_estrellas_totales()
	var err_act: int = int(errores_sesion_etapa.get(etapa, 0))
	var segs: int = int(tiempo_total_sesion)
	@warning_ignore("integer_division")
	var mins: int = segs / 60
	var resto: int = segs % 60
	var avisos_txt: String = "Sin errores" if err_act == 0 else "Correcciones: %d" % err_act
	return "Estrellas: %d/%d ★   •   %s   •   Tiempo: %d:%02d" % [est_totales, ETAPAS.size() * 3, avisos_txt, mins, resto]


func _formato_etapa_resumen(clave: String, titulo: String) -> String:
	var est_dict: Dictionary = datos.get("estrellas", {})
	var est: int = int(est_dict.get(clave, 0))
	var t_seg: float = float(tiempos_sesion_etapa.get(clave, 0.0))
	if t_seg <= 0.0:
		var mejor_dict: Dictionary = datos.get("mejor_tiempo", {})
		t_seg = float(mejor_dict.get(clave, 0.0))
	var err: int = int(errores_sesion_etapa.get(clave, 0))
	var estado_txt: String = ("%d★ (%ds, %d err)" % [est, int(round(t_seg)), err]) if esta_completada(clave) else "Pendiente"
	return "%s: %s" % [titulo, estado_txt]


func obtener_resumen_sesion_detallado() -> String:
	var l1: String = "%s   |   %s" % [
		_formato_etapa_resumen("postura", "0.Postura"),
		_formato_etapa_resumen("nudo", "1.Nudo"),
	]
	var l2: String = "%s   |   %s   |   %s" % [
		_formato_etapa_resumen("cadeneta", "2.Cadeneta"),
		_formato_etapa_resumen("punto_bajo", "3.P.Bajo"),
		_formato_etapa_resumen("hilera", "4.Hilera"),
	]
	var sesiones: int = int(datos.get("sesiones_completadas", 0))
	var num_part: int = int(datos.get("siguiente_participante", 1))
	var l3: String = "Participante #%d  •  Completaron todo: %d  •  %s" % [num_part, sesiones, obtener_consejo_coordinacion()]
	return "%s\n%s\n%s" % [l1, l2, l3]


func obtener_consejo_coordinacion() -> String:
	var mayor_tipo: String = ""
	var mayor_cnt: int = 0
	for k in errores_tipo.keys():
		var cnt: int = int(errores_tipo[k])
		if cnt > mayor_cnt:
			mayor_cnt = cnt
			mayor_tipo = str(k)

	if mayor_tipo.is_empty():
		return Contenidos.CONSEJO_LISTO if sesion_completa() else Contenidos.CONSEJO_SIN_ERRORES
	# Gana la coincidencia más específica.
	var mejor: String = ""
	for clave in Contenidos.CONSEJOS:
		if mayor_tipo.begins_with(clave) and clave.length() > mejor.length():
			mejor = clave
	return Contenidos.CONSEJOS[mejor] if not mejor.is_empty() else Contenidos.CONSEJO_GENERAL


func sesion_completa() -> bool:
	return esta_completada("postura") and esta_completada("nudo") and esta_completada("cadeneta") and esta_completada("punto_bajo")


func cargar() -> void:
	datos = {
		"completadas": {},
		"estrellas": {},
		"mejor_tiempo": {},
		"sesiones_completadas": 0,
		"siguiente_participante": 1,
	}
	for k in ETAPAS:
		datos["completadas"][k] = false
		datos["estrellas"][k] = 0
		datos["mejor_tiempo"][k] = 0.0

	if not FileAccess.file_exists(RUTA_PROGRESO):
		return

	var archivo := FileAccess.open(RUTA_PROGRESO, FileAccess.READ)
	if archivo == null:
		return
	var json_ok: Variant = JSON.parse_string(archivo.get_as_text())
	if typeof(json_ok) == TYPE_DICTIONARY:
		var leido: Dictionary = json_ok
		for clave in ["completadas", "estrellas", "mejor_tiempo"]:
			if leido.has(clave) and typeof(leido[clave]) == TYPE_DICTIONARY:
				for etapa in ETAPAS:
					if leido[clave].has(etapa):
						datos[clave][etapa] = leido[clave][etapa]
		datos["sesiones_completadas"] = int(leido.get("sesiones_completadas", 0))
		datos["siguiente_participante"] = maxi(1, int(leido.get("siguiente_participante", 1)))


func guardar() -> void:
	var archivo := FileAccess.open(RUTA_PROGRESO, FileAccess.WRITE)
	if archivo == null:
		return
	archivo.store_string(JSON.stringify(datos, "\t"))


func _leer_historial() -> Array:
	if not FileAccess.file_exists(RUTA_HISTORIAL_JSON):
		return []
	var leido: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA_HISTORIAL_JSON))
	return leido if typeof(leido) == TYPE_ARRAY else []


func _ya_registrado(codigo: String) -> bool:
	for registro in _leer_historial():
		if registro.get("participante", "") == codigo:
			return true
	return false


func guardar_sesion_en_historial(_completa: bool = false) -> void:
	if not tiene_datos():
		return
	var registro: Dictionary = {
		"participante": codigo_participante(),
		"fecha_hora": inicio_sesion,
		"version_app": Contenidos.VERSION_APP,
		"visor": OS.get_model_name(),
		"completa": sesion_completa(),
		"reto_completo": esta_completada("hilera"),
		"estrellas_totales": obtener_estrellas_totales(),
		"tiempo_total_s": snappedf(tiempo_total_sesion, 0.1),
		"errores_totales": obtener_total_errores_sesion(),
		"perdidas_mano": perdidas_mano,
		"tiempo_sin_mano_s": snappedf(tiempo_sin_mano, 0.1),
		"fps_promedio": snappedf(fps_suma / float(maxi(1, fps_muestras)), 0.1),
		"fps_minimo": snappedf(fps_minimo, 0.1),
		"tiempos_etapa_s": tiempos_sesion_etapa.duplicate(),
		"errores_etapa": errores_sesion_etapa.duplicate(),
		"estrellas_etapa": (datos.get("estrellas", {}) as Dictionary).duplicate(),
		"errores_por_tipo": errores_tipo.duplicate(),
		"pasos_detalle": pasos_detalle.duplicate(true),
	}

	var historial: Array = _leer_historial()
	if not historial.is_empty() and historial[-1].get("participante", "") == registro["participante"] and historial[-1].get("fecha_hora", "") == registro["fecha_hora"]:
		historial[-1] = registro
	else:
		historial.append(registro)
	var f_json := FileAccess.open(RUTA_HISTORIAL_JSON, FileAccess.WRITE)
	if f_json:
		f_json.store_string(JSON.stringify(historial, "\t"))
	_escribir_csv(historial)


func _escribir_csv(historial: Array) -> void:
	var archivo := FileAccess.open(RUTA_CSV, FileAccess.WRITE)
	if archivo == null:
		return
	var columnas: Array[String] = ["participante", "fecha_hora", "version_app", "visor", "completa", "reto_completo", "estrellas_totales", "tiempo_total_s", "errores_totales", "perdidas_mano", "tiempo_sin_mano_s", "fps_promedio", "fps_minimo"]
	var encabezado: PackedStringArray = PackedStringArray(columnas)
	for etapa in ETAPAS:
		encabezado.append("t_%s_s" % etapa)
	for etapa in ETAPAS:
		encabezado.append("err_%s" % etapa)
	encabezado.append("errores_por_tipo")
	encabezado.append("pasos_detalle")
	archivo.store_csv_line(encabezado)
	for r in historial:
		var fila: PackedStringArray = PackedStringArray()
		for columna in columnas:
			var valor: Variant = r.get(columna, "")
			fila.append(("SI" if valor else "NO") if typeof(valor) == TYPE_BOOL else str(valor))
		for etapa in ETAPAS:
			fila.append(str(r.get("tiempos_etapa_s", {}).get(etapa, 0.0)))
		for etapa in ETAPAS:
			fila.append(str(int(r.get("errores_etapa", {}).get(etapa, 0))))
		var tipos: PackedStringArray = PackedStringArray()
		for tipo in r.get("errores_por_tipo", {}):
			tipos.append("%s=%d" % [tipo, int(r["errores_por_tipo"][tipo])])
		fila.append("; ".join(tipos))
		var pasos: PackedStringArray = PackedStringArray()
		for p in r.get("pasos_detalle", []):
			pasos.append("%s:%s=%.1fs" % [p["etapa"], p["paso"], float(p["tiempo_s"])])
		fila.append("; ".join(pasos))
		archivo.store_csv_line(fila)

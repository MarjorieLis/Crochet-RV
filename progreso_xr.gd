extends RefCounted

const RUTA_PROGRESO: String = "user://progreso_crochet_rv.json"
const RUTA_HISTORIAL_JSON: String = "user://historial_sesiones_crochet.json"
const RUTA_CSV: String = "user://resultados_crochet_rv.csv"
const ETAPAS: Array[String] = ["postura", "nudo", "cadeneta", "punto_bajo", "hilera"]

var datos: Dictionary = {}
var errores_sesion_etapa: Dictionary = {}
var tiempos_sesion_etapa: Dictionary = {}
var errores_tipo: Dictionary = {}
var pasos_detalle: Array = []
var tiempo_etapa_actual: float = 0.0
var tiempo_paso_actual: float = 0.0
var tiempo_total_sesion: float = 0.0
var sesion_guardada_en_historial: bool = false


func _init() -> void:
	cargar()
	reiniciar_niveles_activos()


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
	sesion_guardada_en_historial = false


func reiniciar_niveles_activos() -> void:
	if not sesion_guardada_en_historial and (not pasos_detalle.is_empty() or tiempo_total_sesion >= 10.0):
		guardar_sesion_en_historial(false)
		datos["siguiente_participante"] = int(datos.get("siguiente_participante", 1)) + 1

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
	var estrellas_nuevas: int = 3 if err_etapa <= 1 else (2 if err_etapa <= 3 else 1)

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
		guardar_sesion_en_historial(true)
		datos["siguiente_participante"] = int(datos.get("siguiente_participante", 1)) + 1

	guardar()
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
	return "Estrellas: %d/12 ★   •   %s   •   Tiempo: %d:%02d" % [est_totales, avisos_txt, mins, resto]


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
	var l3: String = "Participante #%d  •  Guardados: %d  •  %s" % [num_part, sesiones, obtener_consejo_coordinacion()]
	return "%s\n%s\n%s" % [l1, l2, l3]


func obtener_consejo_coordinacion() -> String:
	var mayor_tipo: String = ""
	var mayor_cnt: int = 0
	for k in errores_tipo.keys():
		var cnt: int = int(errores_tipo[k])
		if cnt > mayor_cnt:
			mayor_cnt = cnt
			mayor_tipo = str(k)

	match mayor_tipo:
		"fuera_aro":
			return "Consejo: alinea primero la punta con el centro del aro antes de empujar."
		"sin_lazada":
			return "Consejo: rodea por completo la hebra tensa antes de jalar el ganchillo."
		"sin_tension":
			return "Consejo: mantén firme y elevada la hebra con tu mano izquierda."
		"direccion_inversa":
			return "Consejo: al sacar una lazada, jala suavemente hacia ti y no hacia adelante."
		"sin_ganchillo":
			return "Consejo: mantén sujeto el mango ergonómico con la mano derecha."
		_:
			return "¡Excelente coordinación ojo-mano! Ya estás listo para probar con lana real."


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


func guardar_sesion_en_historial(completa: bool) -> void:
	if sesion_guardada_en_historial:
		return
	sesion_guardada_en_historial = true

	var num_part: int = int(datos.get("siguiente_participante", 1))
	var participante_id: String = "Participante_%03d" % num_part
	var fecha: String = Time.get_datetime_string_from_system(false, true)
	var est_dict: Dictionary = datos.get("estrellas", {})

	var registro: Dictionary = {
		"participante": participante_id,
		"fecha_hora": fecha,
		"completa": completa,
		"estrellas_totales": obtener_estrellas_totales(),
		"tiempo_total_s": snappedf(tiempo_total_sesion, 0.1),
		"errores_totales": obtener_total_errores_sesion(),
		"tiempos_etapa_s": tiempos_sesion_etapa.duplicate(),
		"errores_etapa": errores_sesion_etapa.duplicate(),
		"estrellas_etapa": est_dict.duplicate(),
		"errores_por_tipo": errores_tipo.duplicate(),
		"pasos_detalle": pasos_detalle.duplicate(true),
	}

	var historial: Array = []
	if FileAccess.file_exists(RUTA_HISTORIAL_JSON):
		var f_read := FileAccess.open(RUTA_HISTORIAL_JSON, FileAccess.READ)
		if f_read:
			var parsed: Variant = JSON.parse_string(f_read.get_as_text())
			if typeof(parsed) == TYPE_ARRAY:
				historial = parsed
	historial.append(registro)

	var f_json := FileAccess.open(RUTA_HISTORIAL_JSON, FileAccess.WRITE)
	if f_json:
		f_json.store_string(JSON.stringify(historial, "\t"))

	var necesita_encabezado: bool = not FileAccess.file_exists(RUTA_CSV)
	var f_csv := FileAccess.open(RUTA_CSV, FileAccess.READ_WRITE if not necesita_encabezado else FileAccess.WRITE)
	if f_csv:
		if necesita_encabezado:
			f_csv.store_line("participante,fecha_hora,completa,estrellas_totales,tiempo_total_s,t_postura_s,t_nudo_s,t_cadeneta_s,t_punto_bajo_s,t_hilera_s,err_postura,err_nudo,err_cadeneta,err_punto_bajo,err_hilera,pasos_detalle")
		else:
			f_csv.seek_end()

		var pasos_resumen: PackedStringArray = PackedStringArray()
		for p in pasos_detalle:
			pasos_resumen.append("%s:%s=%.1fs" % [p["etapa"], p["paso"], float(p["tiempo_s"])])

		var fila: Array = [
			participante_id,
			fecha,
			"SI" if completa else "PARCIAL",
			str(obtener_estrellas_totales()),
			"%.1f" % tiempo_total_sesion,
			"%.1f" % float(tiempos_sesion_etapa.get("postura", 0.0)),
			"%.1f" % float(tiempos_sesion_etapa.get("nudo", 0.0)),
			"%.1f" % float(tiempos_sesion_etapa.get("cadeneta", 0.0)),
			"%.1f" % float(tiempos_sesion_etapa.get("punto_bajo", 0.0)),
			"%.1f" % float(tiempos_sesion_etapa.get("hilera", 0.0)),
			str(int(errores_sesion_etapa.get("postura", 0))),
			str(int(errores_sesion_etapa.get("nudo", 0))),
			str(int(errores_sesion_etapa.get("cadeneta", 0))),
			str(int(errores_sesion_etapa.get("punto_bajo", 0))),
			str(int(errores_sesion_etapa.get("hilera", 0))),
			'"' + "; ".join(pasos_resumen) + '"',
		]
		f_csv.store_line(",".join(fila))

extends AudioStreamPlayer

const FRECUENCIA_MUESTREO: float = 22050.0

var playback: AudioStreamGeneratorPlayback


func _ready() -> void:
	var generador := AudioStreamGenerator.new()
	generador.mix_rate = FRECUENCIA_MUESTREO
	generador.buffer_length = 0.4
	stream = generador
	volume_db = -10.0
	play()
	playback = get_stream_playback() as AudioStreamGeneratorPlayback


func reproducir_clic() -> void:
	_generar_notas([[680.0, 0.045]], 0.25)


func reproducir_paso() -> void:
	_generar_notas([[523.25, 0.075], [659.25, 0.095]], 0.30)


func reproducir_exito() -> void:
	_generar_notas([[523.25, 0.09], [659.25, 0.09], [783.99, 0.16]], 0.35)


func reproducir_alerta() -> void:
	_generar_notas([[349.23, 0.08], [277.18, 0.11]], 0.24)


func reproducir_voz_ovillin() -> void:
	_generar_notas([[587.33, 0.045], [739.99, 0.045], [880.0, 0.065]], 0.20)


func _generar_notas(notas: Array, amplitud: float) -> void:
	if not playing:
		play()
	if playback == null:
		playback = get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return

	var disponibles: int = playback.get_frames_available()
	if disponibles <= 0:
		return

	var fase: float = 0.0
	for nota in notas:
		var freq: float = nota[0]
		var duracion: float = nota[1]
		var muestras: int = mini(int(duracion * FRECUENCIA_MUESTREO), disponibles)
		var incremento: float = freq / FRECUENCIA_MUESTREO

		for i in range(muestras):
			var progreso: float = float(i) / float(maxi(1, muestras - 1))
			var envolvente: float = sin(progreso * PI)
			var muestra: float = sin(fase * TAU) * envolvente * amplitud
			playback.push_frame(Vector2(muestra, muestra))
			fase = fmod(fase + incremento, 1.0)

		disponibles -= muestras
		if disponibles <= 0:
			break

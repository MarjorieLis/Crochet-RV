extends RefCounted


static func aplicar_apariencia_ovillo(ovillo: MeshInstance3D) -> void:
	if ovillo == null:
		return

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var nucleo := SphereMesh.new()
	nucleo.radius = 0.112
	nucleo.height = 0.205
	nucleo.radial_segments = 24
	nucleo.rings = 16
	st.append_from(nucleo, 0, Transform3D.IDENTITY)

	# Hebras enrolladas en distintos ángulos para dar volumen real de ovillo.
	var angulos: Array[Vector3] = [
		Vector3(0.25, 0.00, 0.15),
		Vector3(-0.35, 0.55, 0.40),
		Vector3(0.65, 1.10, -0.30),
		Vector3(-0.75, 1.65, 0.55),
		Vector3(1.10, 0.30, -0.70),
		Vector3(-1.05, 2.20, 0.25),
		Vector3(0.45, 2.60, 0.85),
		Vector3(-0.20, 1.35, -1.05),
		Vector3(0.95, 2.05, 0.45),
		Vector3(-0.60, 0.85, 1.15),
		Vector3(1.35, 1.50, -0.15),
		Vector3(-1.25, 2.85, -0.50),
	]

	for i in range(angulos.size()):
		var hebra := TorusMesh.new()
		var radio_interno: float = 0.104 + float(i % 3) * 0.002
		hebra.inner_radius = radio_interno
		hebra.outer_radius = radio_interno + 0.017
		hebra.rings = 24
		hebra.ring_segments = 8

		var rot := Basis.from_euler(angulos[i])
		var tf := Transform3D(rot.scaled(Vector3(1.0, 0.92, 1.0)), Vector3.ZERO)
		st.append_from(hebra, 0, tf)

	st.generate_tangents()
	ovillo.mesh = st.commit()

	var texturas: Dictionary = _crear_textura_lana(256)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72156864, 0.6431373, 0.8627451, 1.0)
	mat.albedo_texture = texturas["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = texturas["normal"]
	mat.normal_scale = 1.2
	mat.roughness = 0.92
	mat.metallic = 0.0
	ovillo.material_override = mat


static func aplicar_apariencia_ganchillo(ganchillo: MeshInstance3D) -> void:
	if ganchillo == null:
		return

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Ganchillo ergonómico a escala real (~15.5 cm): mango siliconado verde pastel + vástago metálico fino.
	var color_mango := Color(0.56, 0.78, 0.44, 1.0)
	var color_plano := Color(0.74, 0.90, 0.62, 1.0)
	var color_virola := Color(0.76, 0.86, 0.66, 1.0)
	var color_metal := Color(0.86, 0.89, 0.93, 1.0)

	# 1. Mango ergonómico (y: -0.085 a +0.008) con zona plana anatómica para el pulgar.
	var perfil_mango: Array = [
		[Vector3(0.0, -0.085, 0.0), 0.0018, color_mango],
		[Vector3(0.0, -0.081, 0.0), 0.0052, color_mango],
		[Vector3(0.0, -0.062, 0.0), 0.0062, color_mango],
		[Vector3(0.0, -0.036, 0.0), 0.0064, color_mango],
		[Vector3(0.0, -0.031, 0.0), 0.0066, color_plano],
		[Vector3(0.0, -0.020, 0.0), 0.0066, color_plano],
		[Vector3(0.0, -0.009, 0.0), 0.0062, color_plano],
		[Vector3(0.0, -0.005, 0.0), 0.0050, color_mango],
		[Vector3(0.0, 0.002, 0.0), 0.0044, color_virola],
		[Vector3(0.0, 0.008, 0.0), 0.0036, color_virola],
	]
	_agregar_tubo_curvo(st, perfil_mango, 24, Vector2(-0.032, -0.008))

	# 2. Vástago metálico fino (y: +0.008 a +0.052)
	var perfil_vastago: Array = [
		[Vector3(0.0, 0.008, 0.0), 0.0027, color_metal],
		[Vector3(0.0, 0.030, 0.0), 0.0025, color_metal],
		[Vector3(0.0, 0.052, 0.0), 0.0024, color_metal],
	]
	_agregar_tubo_curvo(st, perfil_vastago, 14)

	# 3. Garganta y punta curva delicada del ganchillo (y: +0.052 a +0.070)
	var perfil_cabeza: Array = [
		[Vector3(0.0, 0.052, 0.0), 0.0024, color_metal],
		[Vector3(0.0, 0.057, 0.0008), 0.0018, color_metal],
		[Vector3(0.0, 0.062, 0.0020), 0.0023, color_metal],
		[Vector3(0.0, 0.067, 0.0005), 0.0023, color_metal],
		[Vector3(0.0, 0.070, -0.0028), 0.0018, color_metal],
		[Vector3(0.0, 0.068, -0.0060), 0.0013, color_metal],
		[Vector3(0.0, 0.064, -0.0066), 0.0008, color_metal],
	]
	_agregar_tubo_curvo(st, perfil_cabeza, 12)

	st.generate_normals()
	st.generate_tangents()
	ganchillo.mesh = st.commit()

	var texturas: Dictionary = _crear_textura_ganchillo(128)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.albedo_texture = texturas["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = texturas["normal"]
	mat.normal_scale = 0.5
	mat.metallic = 0.30
	mat.roughness = 0.38
	ganchillo.material_override = mat


static func crear_textura_hebra() -> Dictionary:
	return _crear_textura_lana(128)


# "plano" (y mínima, y máxima): tramo con dos caras planas en ±Z, donde apoyan pulgar e índice.
static func _agregar_tubo_curvo(st: SurfaceTool, perfil: Array, segmentos: int, plano: Vector2 = Vector2.ZERO) -> void:
	if perfil.size() < 2:
		return

	var anillos: Array = []
	var anterior_normal := Vector3.RIGHT

	for i in range(perfil.size()):
		var pos: Vector3 = perfil[i][0]
		var tangente: Vector3
		if i == 0:
			tangente = (perfil[1][0] - pos).normalized()
		elif i == perfil.size() - 1:
			tangente = (pos - perfil[i - 1][0]).normalized()
		else:
			tangente = (perfil[i + 1][0] - perfil[i - 1][0]).normalized()

		if tangente.length_squared() < 0.0001:
			tangente = Vector3.UP

		var normal: Vector3 = (anterior_normal - tangente * anterior_normal.dot(tangente))
		if normal.length_squared() < 0.0001:
			var ref: Vector3 = Vector3.RIGHT if absf(tangente.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
			normal = ref.cross(tangente)
		normal = normal.normalized()
		anterior_normal = normal

		var binormal: Vector3 = tangente.cross(normal).normalized()
		var radio: float = perfil[i][1]
		var color: Color = perfil[i][2]
		var v: float = float(i) / float(perfil.size() - 1)

		var anillo: Array = []
		for j in range(segmentos + 1):
			var u: float = float(j) / float(segmentos)
			var ang: float = u * TAU
			var dir: Vector3 = normal * cos(ang) + binormal * sin(ang)
			if plano != Vector2.ZERO and pos.y >= plano.x and pos.y <= plano.y:
				dir.z = clampf(dir.z, -0.55, 0.55)
			anillo.append([pos + dir * radio, Vector2(u, v), color])
		anillos.append(anillo)

	for i in range(anillos.size() - 1):
		var r0: Array = anillos[i]
		var r1: Array = anillos[i + 1]
		for j in range(segmentos):
			var a: Array = r0[j]
			var b: Array = r0[j + 1]
			var c: Array = r1[j + 1]
			var d: Array = r1[j]

			# Orden horario en Godot 4 para caras frontales hacia afuera.
			_emitir_vertice(st, a)
			_emitir_vertice(st, d)
			_emitir_vertice(st, c)

			_emitir_vertice(st, a)
			_emitir_vertice(st, c)
			_emitir_vertice(st, b)


static func _emitir_vertice(st: SurfaceTool, dato: Array) -> void:
	st.set_uv(dato[1])
	st.set_color(dato[2])
	st.add_vertex(dato[0])


static func _crear_textura_lana(tamano: int) -> Dictionary:
	var img_albedo := Image.create(tamano, tamano, false, Image.FORMAT_RGBA8)
	var img_altura := Image.create(tamano, tamano, false, Image.FORMAT_RGBA8)

	var ruido := FastNoiseLite.new()
	ruido.seed = 42
	ruido.frequency = 0.08
	ruido.fractal_octaves = 3

	for y in range(tamano):
		for x in range(tamano):
			var u: float = float(x) / float(tamano)
			var v: float = float(y) / float(tamano)

			# Surcos diagonales simulando hebras trenzadas de lana.
			var trenza1: float = sin((u * 18.0 + v * 6.0) * TAU) * 0.5 + 0.5
			var trenza2: float = sin((u * 6.0 - v * 14.0) * TAU) * 0.5 + 0.5
			var fibra: float = ruido.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var altura: float = clampf(trenza1 * 0.55 + trenza2 * 0.25 + fibra * 0.20, 0.0, 1.0)

			var brillo: float = 0.78 + altura * 0.22
			img_albedo.set_pixel(x, y, Color(brillo, brillo, brillo, 1.0))
			img_altura.set_pixel(x, y, Color(altura, altura, altura, 1.0))

	img_albedo.generate_mipmaps()
	var img_normal: Image = img_altura.duplicate() as Image
	img_normal.bump_map_to_normal_map(1.6)
	img_normal.generate_mipmaps()

	return {
		"albedo": ImageTexture.create_from_image(img_albedo),
		"normal": ImageTexture.create_from_image(img_normal),
	}


static func _crear_textura_ganchillo(tamano: int) -> Dictionary:
	var img_albedo := Image.create(tamano, tamano, false, Image.FORMAT_RGBA8)
	var img_altura := Image.create(tamano, tamano, false, Image.FORMAT_RGBA8)

	var ruido := FastNoiseLite.new()
	ruido.seed = 77
	ruido.frequency = 0.12

	for y in range(tamano):
		for x in range(tamano):
			# Vetas sutiles longitudinales para mango y aluminio cepillado.
			var grano: float = ruido.get_noise_2d(float(x) * 2.5, float(y) * 0.35) * 0.5 + 0.5
			var brillo: float = 0.88 + grano * 0.12
			img_albedo.set_pixel(x, y, Color(brillo, brillo, brillo, 1.0))
			img_altura.set_pixel(x, y, Color(grano, grano, grano, 1.0))

	img_albedo.generate_mipmaps()
	var img_normal: Image = img_altura.duplicate() as Image
	img_normal.bump_map_to_normal_map(0.7)
	img_normal.generate_mipmaps()

	return {
		"albedo": ImageTexture.create_from_image(img_albedo),
		"normal": ImageTexture.create_from_image(img_normal),
	}


static func crear_pieza_recompensa(color_lana: Color) -> Node3D:
	var raiz := Node3D.new()

	# Base circular de madera clara para exhibir la mini pieza tejida.
	var mat_base := StandardMaterial3D.new()
	mat_base.albedo_color = Color(0.84, 0.70, 0.54, 1.0)
	mat_base.roughness = 0.7
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.088
	cyl.bottom_radius = 0.094
	cyl.height = 0.014
	var base := MeshInstance3D.new()
	base.mesh = cyl
	base.material_override = mat_base
	raiz.add_child(base)

	# Espiral tejida en 3 vueltas concéntricas + borde en pétalos (mini posavasos / tapete crochet).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var radios_vueltas: Array[float] = [0.016, 0.036, 0.056, 0.074]
	for idx in range(radios_vueltas.size()):
		var aro := TorusMesh.new()
		aro.inner_radius = radios_vueltas[idx] - 0.0085
		aro.outer_radius = radios_vueltas[idx] + 0.0085
		aro.rings = 24
		aro.ring_segments = 10
		st.append_from(aro, 0, Transform3D(Basis(), Vector3(0.0, 0.014, 0.0)))

	# Borde festoneado de 10 puntos bajos decorativos alrededor.
	for p in range(10):
		var ang: float = float(p) / 10.0 * TAU
		var petalo := SphereMesh.new()
		petalo.radius = 0.013
		petalo.height = 0.014
		petalo.radial_segments = 10
		petalo.rings = 6
		var pos_p := Vector3(cos(ang) * 0.082, 0.014, sin(ang) * 0.082)
		st.append_from(petalo, 0, Transform3D(Basis(), pos_p))

	var texturas: Dictionary = _crear_textura_lana(128)
	var mat_tejido := StandardMaterial3D.new()
	mat_tejido.albedo_color = color_lana
	mat_tejido.albedo_texture = texturas["albedo"]
	mat_tejido.normal_enabled = true
	mat_tejido.normal_texture = texturas["normal"]
	mat_tejido.roughness = 0.9

	var pieza := MeshInstance3D.new()
	pieza.name = "MallaTejida"
	pieza.mesh = st.commit()
	pieza.material_override = mat_tejido
	raiz.add_child(pieza)

	# Pequeña estrella dorada decorativa en el centro.
	var mat_centro := StandardMaterial3D.new()
	mat_centro.albedo_color = Color(1.0, 0.86, 0.35, 1.0)
	mat_centro.emission_enabled = true
	mat_centro.emission = Color(0.55, 0.42, 0.10, 1.0)
	var esfera_c := SphereMesh.new()
	esfera_c.radius = 0.012
	esfera_c.height = 0.016
	var centro := MeshInstance3D.new()
	centro.mesh = esfera_c
	centro.material_override = mat_centro
	centro.position = Vector3(0.0, 0.022, 0.0)
	raiz.add_child(centro)

	var etiqueta := Label3D.new()
	etiqueta.text = "¡Tu 1.ª pieza tejida! ★"
	etiqueta.position = Vector3(0.0, 0.095, 0.0)
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.font_size = 24
	etiqueta.pixel_size = 0.0014
	etiqueta.modulate = Color(1.0, 0.94, 0.72, 1.0)
	etiqueta.outline_size = 6
	raiz.add_child(etiqueta)

	return raiz


static func actualizar_color_pieza_recompensa(raiz: Node3D, color_lana: Color) -> void:
	if raiz == null:
		return
	var pieza := raiz.get_node_or_null("MallaTejida") as MeshInstance3D
	if pieza and pieza.material_override is StandardMaterial3D:
		(pieza.material_override as StandardMaterial3D).albedo_color = color_lana


# Rectángulo de esquinas redondas mirando hacia +Z, con un poco de grosor.
static func crear_panel_redondeado(tamano: Vector3, radio: float) -> ArrayMesh:
	var r: float = minf(radio, minf(tamano.x, tamano.y) * 0.5)
	var borde := PackedVector2Array()
	for esquina in range(4):
		var centro := Vector2(tamano.x * 0.5 - r, tamano.y * 0.5 - r)
		centro *= [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][esquina]
		for k in range(7):
			var ang: float = PI * 0.5 * (float(esquina) + float(k) / 6.0)
			borde.append(centro + Vector2(cos(ang), sin(ang)) * r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z: float = tamano.z * 0.5
	for i in range(borde.size()):
		var a: Vector2 = borde[i]
		var b: Vector2 = borde[(i + 1) % borde.size()]
		st.set_normal(Vector3.BACK)
		for v in [Vector3(0, 0, z), Vector3(b.x, b.y, z), Vector3(a.x, a.y, z)]:
			st.add_vertex(v)
		var lado: Vector2 = (a + b).normalized()
		st.set_normal(Vector3(lado.x, lado.y, 0.0))
		for v in [Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(b.x, b.y, -z), Vector3(a.x, a.y, z), Vector3(b.x, b.y, -z), Vector3(a.x, a.y, -z)]:
			st.add_vertex(v)
	return st.commit()

class_name AspectoTanque
extends RefCounted
# Monta el aspecto de un Tanque: los módulos voxel que elige ModulosTanque,
# sus alturas y un material propio por malla (para el destello al recibir
# daño), con el contorno del color de la tripulación. Solo es aspecto.

const MATERIAL_VOXEL: ShaderMaterial = preload("res://shaders/voxel.tres")


## Pone las mallas y devuelve los materiales (casco, orugas, torreta, cañón).
static func montar(tanque: Tanque) -> Array[ShaderMaterial]:
	var cualidades := tanque.cualidades
	var modulos := ModulosTanque.elegir(cualidades, tanque.pintura, tanque.equipo)
	tanque.malla_orugas.mesh = load(modulos["orugas"])
	tanque.malla_casco.mesh = load(modulos["casco"])
	tanque.malla_torreta.mesh = load(modulos["torreta"])
	tanque.malla_canon.mesh = load(modulos["canon"])
	var tamano := ModulosTanque.tamano_casco(cualidades.blindaje)
	var grosor := ModulosTanque.grosor_canon(cualidades.dano_por_disparo)
	tanque.torreta.position.y = ModulosTanque.altura_casco(tamano)
	tanque.malla_canon.position.y = ModulosTanque.altura_canon(grosor)
	tanque.canon_punta.position = Vector3(0.0, (ModulosTanque.CANON_LADO[grosor] / 2.0) / 8.0, -1.3)
	var materiales: Array[ShaderMaterial] = []
	var color_contorno: Color = Paleta.AZUL_MEDIO if tanque.equipo == 0 else Paleta.ROJO_MEDIO
	for malla: MeshInstance3D in [tanque.malla_orugas, tanque.malla_casco, tanque.malla_torreta, tanque.malla_canon]:
		var material: ShaderMaterial = MATERIAL_VOXEL.duplicate()
		var contorno: ShaderMaterial = material.next_pass.duplicate()
		contorno.set_shader_parameter("color", color_contorno)
		material.next_pass = contorno
		malla.material_override = material
		materiales.append(material)
	return materiales


## Colores de los cubitos al explotar: el de la tripulación y los de la pintura.
static func colores_de_explosion(equipo: int, pintura: String) -> Array[Color]:
	var colores: Array[Color] = [Paleta.AZUL_MEDIO if equipo == 0 else Paleta.ROJO_MEDIO]
	match pintura:
		"arena":
			colores.append_array([Paleta.ARENA_MEDIO, Paleta.ARENA_LUZ])
		"acero":
			colores.append_array([Paleta.ACERO_MEDIO, Paleta.ACERO_LUZ])
		_:
			colores.append_array([Paleta.OLIVA_MEDIO, Paleta.OLIVA_LUZ])
	return colores


## Destello al recibir un impacto: la burbuja del escudo si lo ha parado
## todo; si no, el tanque entero en blanco y un temblor del casco.
static func destello(tanque: Tanque, solo_escudo: bool) -> void:
	if solo_escudo:
		var material := tanque.burbuja_escudo.material_override as ShaderMaterial
		var tween_escudo := tanque.create_tween()
		tween_escudo.tween_method(
			func(v: float) -> void: material.set_shader_parameter("golpe", v), 1.0, 0.0, 0.25
		)
		return
	var materiales := tanque.materiales()
	var tween := tanque.create_tween()
	tween.tween_method(
		func(v: float) -> void:
			for material in materiales:
				material.set_shader_parameter("destello", v),
		1.0, 0.0, 0.15
	)
	var sacudida := tanque.create_tween()
	sacudida.tween_property(tanque.modelo, "rotation:z", 0.08, 0.04)
	sacudida.tween_property(tanque.modelo, "rotation:z", -0.05, 0.05)
	sacudida.tween_property(tanque.modelo, "rotation:z", 0.0, 0.05)

class_name Tanque
extends CharacterBody3D
# Tanque de la guerra. Todo sale de las cualidades de sus 4 piezas
# (CalculoTanque): vida = Blindaje, dispersión = Puntería, daño y velocidad =
# Peso, y los acoples (Escudo, Refrigeración, Turbo). El aspecto lo eligen
# los módulos voxel (ModulosTanque).
# El tanque no lee el teclado: obedece a su MandoTanque, que rellena quien lo
# pilota (ControlJugador o BotCombate).

signal impactado(tanque: Tanque, perdida: int, absorbido: int)
signal destruido(tanque: Tanque, tirador: Node)
signal sobrecalentado(tanque: Tanque)
signal disparo_hecho(tanque: Tanque)
## Una bala de este tanque ha dado a un rival.
signal acierto(objetivo: Tanque)
## Ha recuperado vida (la Soldadura del compañero).
signal reparado(tanque: Tanque, cantidad: int)
## Una aleación rival le ha hecho efecto ("hielo", "voltio", "excavadora"...).
signal afectado(tanque: Tanque, aleacion: String)

enum Piloto { NINGUNO, JUGADOR_1, JUGADOR_2, BOT }

const ESCENA_BALA: PackedScene = preload("res://scenes/guerra/bala.tscn")
const GIRO_CASCO_RAPIDEZ: float = 10.0
const GIRO_TORRETA_RAPIDEZ: float = 14.0
const VIDA_CON_HUMO_NEGRO: float = 0.35  ## por debajo de esta fracción, echa humo negro.
const RADIO: float = 0.75  ## para los bots y la navegación.

@export var piloto: Piloto = Piloto.JUGADOR_1

var nombre: String = "TÚ"
var equipo: int = 0
var pintura: String = "oliva"
var cualidades: CalculoTanque.Cualidades
var integridad: Integridad
var calor: Calor = Calor.new()
var mando: MandoTanque = MandoTanque.new()
var activo: bool = true  ## false antes de empezar y al acabar la guerra.

var _cadencia_restante: float = 0.0
var _turbo_espera: float = 0.0
var _turbo_restante: float = 0.0
var _materiales: Array[ShaderMaterial] = []
var _dispersion_grados: float = 0.0
var _rng := RandomNumberGenerator.new()
var _canon_z_base: float = 0.0
var _humo_negro: CPUParticles3D
var _rastro: RastroOrugas
var _aleaciones: AleacionesTanque
var _efectos_aleacion: EfectosAleacionTanque
var _frenado: float = 0.0  ## fracción de velocidad que quita el Hielo rival.
var _frenado_restante: float = 0.0

@onready var modelo: Node3D = $Modelo
@onready var malla_orugas: MeshInstance3D = $Modelo/Orugas
@onready var malla_casco: MeshInstance3D = $Modelo/Casco
@onready var torreta: Node3D = $Modelo/Torreta
@onready var malla_torreta: MeshInstance3D = $Modelo/Torreta/Malla
@onready var malla_canon: MeshInstance3D = $Modelo/Torreta/Canon
@onready var canon_punta: Marker3D = $Modelo/Torreta/Canon/Punta
@onready var burbuja_escudo: MeshInstance3D = $Escudo
@onready var humo: Node3D = $Humo


func configurar(
	p_nombre: String, p_equipo: int, p_pintura: String, p_cualidades: CalculoTanque.Cualidades
) -> void:
	nombre = p_nombre
	equipo = p_equipo
	pintura = p_pintura
	cualidades = p_cualidades
	if is_inside_tree():
		_aplicar_cualidades()


func _ready() -> void:
	add_to_group("tanques")
	collision_layer = Capas.TANQUES
	collision_mask = Capas.SUELO | Capas.MUROS | Capas.TANQUES | Capas.BAJOS
	_rng.randomize()
	_canon_z_base = malla_canon.position.z
	if cualidades == null:
		# Escena suelta (para probar): un tanque de ejemplo.
		var piezas: Array[Pieza] = [
			Pieza.new(8, 10), Pieza.new(7, 10), Pieza.new(4, 6), Pieza.new(3, 5)
		]
		cualidades = CalculoTanque.calcular(piezas)
	humo.add_child(Efectos.crear_humo())
	_humo_negro = Efectos.crear_humo(true)
	humo.add_child(_humo_negro)
	_rastro = RastroOrugas.new()
	add_child(_rastro)
	calor.sobrecalentado.connect(_al_sobrecalentar)
	calor.enfriado.connect(_al_enfriar)
	_aplicar_cualidades()


func _aplicar_cualidades() -> void:
	integridad = Integridad.new(cualidades.vida, cualidades.acoples.escudo_cantidad)
	integridad.escudo_roto.connect(_al_romperse_escudo)
	calor.factor_enfriamiento = (
		Constantes.REFRIGERACION_FACTOR_ENFRIAMIENTO if cualidades.acoples.tiene_refrigeracion else 1.0
	)
	_dispersion_grados = CalculoTanque.dispersion_grados(cualidades.punteria)
	burbuja_escudo.visible = cualidades.acoples.tiene_escudo
	_materiales = AspectoTanque.montar(self)
	if _aleaciones != null:
		_aleaciones.queue_free()
	_aleaciones = AleacionesTanque.new(self)
	add_child(_aleaciones)
	if _efectos_aleacion != null:
		_efectos_aleacion.queue_free()
	_efectos_aleacion = EfectosAleacionTanque.new(self)
	add_child(_efectos_aleacion)


func _physics_process(delta: float) -> void:
	calor.procesar(delta)
	_cadencia_restante = maxf(0.0, _cadencia_restante - delta)
	_turbo_espera = maxf(0.0, _turbo_espera - delta)
	_turbo_restante = maxf(0.0, _turbo_restante - delta)
	_frenado_restante = maxf(0.0, _frenado_restante - delta)
	if _frenado_restante <= 0.0:
		_frenado = 0.0
	if not activo:
		velocity = Vector3.ZERO
		return

	var direccion := mando.direccion.limit_length(1.0)
	direccion.y = 0.0
	var disparando := mando.disparar and not calor.bloqueado
	var factor := Constantes.VELOCIDAD_AL_DISPARAR_FACTOR if disparando else 1.0
	if _turbo_restante > 0.0:
		factor *= Constantes.TURBO_FACTOR_VELOCIDAD
	factor *= 1.0 - _frenado
	var deseada := direccion * cualidades.velocidad * factor
	var plana := Vector3(velocity.x, 0.0, velocity.z)
	var ritmo := Constantes.TANQUE_ACELERACION if deseada.length() > 0.01 else Constantes.TANQUE_FRENADA
	plana = plana.move_toward(deseada, ritmo * delta)
	velocity = Vector3(plana.x, 0.0, plana.z)
	if direccion.length() > 0.1:
		# -Z es "adelante" en Godot.
		var objetivo := atan2(-direccion.x, -direccion.z)
		modelo.rotation.y = lerp_angle(modelo.rotation.y, objetivo, GIRO_CASCO_RAPIDEZ * delta)
	move_and_slide()
	for i in get_slide_collision_count():
		_aleaciones.al_chocar(get_slide_collision(i))
	_rastro.actualizar(modelo)

	_apuntar(delta)
	if mando.turbo:
		_usar_turbo()
	if disparando and _cadencia_restante <= 0.0 and calor.disparar():
		_cadencia_restante = Constantes.CADENCIA_DISPARO_SEGUNDOS
		_disparar()


func _apuntar(delta: float) -> void:
	var objetivo_y: float = modelo.rotation.y
	if mando.apuntando:
		var hacia: Vector3 = mando.apuntar_a - global_position
		if Vector2(hacia.x, hacia.z).length() > 0.3:
			objetivo_y = atan2(-hacia.x, -hacia.z)
	var actual: float = torreta.global_rotation.y
	torreta.global_rotation.y = lerp_angle(actual, objetivo_y, GIRO_TORRETA_RAPIDEZ * delta)


## Hacia dónde mira el cañón ahora mismo (en el suelo, normalizado).
func direccion_canon() -> Vector3:
	var hacia := -torreta.global_transform.basis.z
	hacia.y = 0.0
	return hacia.normalized()


## Hacia dónde saldría la bala sin dispersión: a la mirilla si apuntas, si
## no, hacia donde mira el cañón.
func direccion_disparo() -> Vector3:
	if mando.apuntando:
		var hacia: Vector3 = mando.apuntar_a - global_position
		hacia.y = 0.0
		if hacia.length() > 0.3:
			return hacia.normalized()
	return direccion_canon()


## Medio ángulo del cono de dispersión (para la mirilla y los bots).
func dispersion_grados() -> float:
	return _dispersion_grados


# --- combate ---------------------------------------------------------------

func _disparar() -> void:
	var desvio: float = deg_to_rad(_rng.randf_range(-_dispersion_grados, _dispersion_grados))
	var salida := canon_punta.global_transform.rotated_local(Vector3.UP, desvio)
	lanzar_bala(salida, cualidades.dano_por_disparo)
	_aleaciones.disparos_extra(salida)
	Efectos.fogonazo(get_parent(), canon_punta.global_position, direccion_canon())
	Sonido.tocar_en("disparo", global_position, -2.0, 1.15 - cualidades.dano_por_disparo / 100.0)
	# retroceso: el cañón entra y el casco cabecea hacia atrás
	var tween := create_tween()
	tween.tween_property(malla_canon, "position:z", _canon_z_base + 0.16, 0.04)
	tween.tween_property(malla_canon, "position:z", _canon_z_base, 0.14)
	var atras := -direccion_canon() * 0.07
	var golpe := create_tween()
	golpe.tween_property(modelo, "position", Vector3(atras.x, 0.0, atras.z), 0.04)
	golpe.tween_property(modelo, "position", Vector3.ZERO, 0.12)
	disparo_hecho.emit(self)


## Crea una bala de este tanque (también las de Metralla y las que refleja
## el Espejo).
func lanzar_bala(salida: Transform3D, dano: int) -> Bala:
	var bala: Bala = ESCENA_BALA.instantiate()
	get_parent().add_child(bala)
	bala.global_transform = salida.orthonormalized()
	bala.configurar(self, equipo, dano)
	_aleaciones.preparar_bala(bala)
	return bala


## Hielo del rival: te quita una fracción de velocidad durante un rato (con
## tope en Constantes.HIELO_FRENADO_MAXIMO: frena, nunca paraliza).
func frenar(fraccion: float, segundos: float) -> void:
	_frenado = clampf(maxf(_frenado, fraccion), 0.0, Constantes.HIELO_FRENADO_MAXIMO)
	_frenado_restante = maxf(_frenado_restante, segundos)
	afectar("hielo")


func esta_frenado() -> bool:
	return _frenado > 0.0


## Segundos que le quedan al frenazo del Hielo rival.
func frenado_restante() -> float:
	return _frenado_restante


## Avisa de que una aleación rival le ha hecho efecto (para los avisos).
func afectar(aleacion: String) -> void:
	afectado.emit(self, aleacion)


func materiales() -> Array[ShaderMaterial]:
	return _materiales


func reparar(cantidad: int) -> void:
	var recuperada: int = integridad.reparar(cantidad)
	if recuperada > 0:
		_humo_negro.emitting = integridad.fraccion() < VIDA_CON_HUMO_NEGRO
		reparado.emit(self, recuperada)


func aleaciones() -> AleacionesTanque:
	return _aleaciones


func _usar_turbo() -> void:
	if not cualidades.acoples.tiene_turbo or _turbo_espera > 0.0:
		return
	_turbo_restante = Constantes.TURBO_DURACION_SEGUNDOS
	_turbo_espera = Constantes.TURBO_INTERVALO_SEGUNDOS
	Sonido.tocar_en("turbo", global_position)
	Efectos.cubitos(get_parent(), global_position + modelo.global_transform.basis.z * 0.8, [Paleta.ORO_LUZ, Paleta.BRASA, Paleta.BLANCO] as Array[Color], 12, 2.0)


func turbo_listo() -> bool:
	return cualidades.acoples.tiene_turbo and _turbo_espera <= 0.0


## direccion: hacia dónde iba la bala (para el empujón).
func recibir_impacto(dano: int, tirador: Node, direccion: Vector3 = Vector3.ZERO) -> void:
	if integridad.esta_destruido():
		return
	if _aleaciones.reflejar(dano, tirador):
		return
	direccion.y = 0.0
	if direccion.length() > 0.01:
		velocity += direccion.normalized() * dano * Constantes.EMPUJE_IMPACTO_POR_DANO
	var escudo_antes: int = integridad.escudo
	var perdida: int = integridad.recibir(dano)
	var absorbido: int = escudo_antes - integridad.escudo
	impactado.emit(self, perdida, absorbido)
	if tirador is Tanque and is_instance_valid(tirador):
		(tirador as Tanque).acierto.emit(self)
	AspectoTanque.destello(self, absorbido > 0 and perdida == 0)
	Sonido.tocar_en("impacto_escudo" if perdida == 0 else "impacto", global_position)
	_humo_negro.emitting = integridad.fraccion() < VIDA_CON_HUMO_NEGRO
	if integridad.esta_destruido():
		_destruir(tirador)


func _al_romperse_escudo() -> void:
	burbuja_escudo.visible = false
	Efectos.cubitos(get_parent(), global_position + Vector3.UP * 0.5, [Paleta.AZUL_LUZ, Paleta.BLANCO] as Array[Color], 24, 4.0)


func _destruir(tirador: Node) -> void:
	activo = false
	Efectos.explosion_tanque(get_parent(), global_position, AspectoTanque.colores_de_explosion(equipo, pintura))
	Efectos.chatarra(get_parent(), modelo.global_transform, [malla_orugas, malla_casco] as Array[MeshInstance3D])
	Sonido.tocar_en("explosion", global_position, 2.0)
	destruido.emit(self, tirador)
	queue_free()


func _al_sobrecalentar() -> void:
	(humo.get_child(0) as CPUParticles3D).emitting = true
	Sonido.tocar_en("sobrecalentado", global_position, -3.0)
	sobrecalentado.emit(self)


func _al_enfriar() -> void:
	(humo.get_child(0) as CPUParticles3D).emitting = false

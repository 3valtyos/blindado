class_name ControlJugador
extends Node
# Pilota un tanque con teclado y ratón (docs/reglamento.md: "mover con WASD,
# apuntar con el ratón, disparar con clic"). Movimiento relativo a la cámara:
# arriba es siempre "hacia el fondo de la pantalla".
#   Jugador 1: WASD, ratón (clic o ESPACIO dispara), SHIFT turbo.
#   Jugador 2: flechas, ENTER dispara, CTRL turbo (la torreta sigue al casco).
#   Con mando (jugador 1): stick izquierdo mueve, stick derecho apunta (lleva
#   la mirilla), RT o A dispara, LT turbo.
#   En móvil (ControlesTactiles): joystick izquierdo mueve, el derecho apunta
#   y, empujado a fondo, dispara; botón T turbo.
# Se cuelga del tanque y rellena su MandoTanque antes de que el tanque se mueva.

const DISTANCIA_MIRA: float = 7.0  ## a cuánto del tanque pone la mirilla el stick derecho

var tanque: Tanque
var piloto: Tanque.Piloto = Tanque.Piloto.JUGADOR_1
var _mira_mando: Vector3 = Vector3.ZERO  ## hacia dónde apunta el stick derecho (ZERO: manda el ratón)
var _donde_puse: Vector2 = Vector2(-1, -1)  ## dónde dejé el puntero (para notar el ratón de verdad)
var _tactil: bool = false  ## con los dedos: no hay ratón que apunte
var _mira_tactil: Vector3 = Vector3.ZERO  ## última dirección del joystick derecho


func _init(p_tanque: Tanque, p_piloto: Tanque.Piloto) -> void:
	tanque = p_tanque
	piloto = p_piloto
	name = "ControlJugador"
	# antes que el _physics_process del tanque
	process_physics_priority = -10
	if piloto == Tanque.Piloto.JUGADOR_1:
		add_to_group("pilotando")
		_tactil = ControlesTactiles.activo()


func _physics_process(_delta: float) -> void:
	var mando := tanque.mando
	mando.direccion = _direccion_relativa_a_camara()
	mando.disparar = _quiere_disparar()
	mando.turbo = _tecla(KEY_SHIFT, KEY_CTRL) or (_con_mando() and MandoConsola.gatillo(JOY_AXIS_TRIGGER_LEFT))
	if _tactil:
		_apuntar_tactil()
		return
	if _con_mando():
		_apuntar_con_stick()
	var punto: Variant = _punto_del_raton() if piloto == Tanque.Piloto.JUGADOR_1 else null
	mando.apuntando = punto != null
	if punto != null:
		mando.apuntar_a = punto


func _tecla(jugador_1: Key, jugador_2: Key) -> bool:
	return Input.is_physical_key_pressed(jugador_1 if piloto == Tanque.Piloto.JUGADOR_1 else jugador_2)


func _con_mando() -> bool:
	return piloto == Tanque.Piloto.JUGADOR_1 and not Input.get_connected_joypads().is_empty()


func _quiere_disparar() -> bool:
	if _tactil and ControlesTactiles.disparando:
		return true
	if piloto == Tanque.Piloto.JUGADOR_1 and not _tactil and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return true
	if _con_mando() and (MandoConsola.gatillo(JOY_AXIS_TRIGGER_RIGHT) or MandoConsola.boton(JOY_BUTTON_A)):
		return true
	return _tecla(KEY_SPACE, KEY_ENTER)


func _direccion_relativa_a_camara() -> Vector3:
	var entrada := Vector2.ZERO
	if _tecla(KEY_W, KEY_UP):
		entrada.y -= 1.0
	if _tecla(KEY_S, KEY_DOWN):
		entrada.y += 1.0
	if _tecla(KEY_A, KEY_LEFT):
		entrada.x -= 1.0
	if _tecla(KEY_D, KEY_RIGHT):
		entrada.x += 1.0
	if entrada != Vector2.ZERO:
		entrada = entrada.normalized()
	elif _con_mando():
		entrada = MandoConsola.stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	if entrada == Vector2.ZERO and _tactil:
		entrada = ControlesTactiles.mover
	if entrada == Vector2.ZERO:
		return Vector3.ZERO
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return Vector3(entrada.x, 0.0, entrada.y)
	var adelante := -camara.global_transform.basis.z
	adelante.y = 0.0
	var derecha := camara.global_transform.basis.x
	derecha.y = 0.0
	return (adelante.normalized() * -entrada.y + derecha.normalized() * entrada.x).normalized()


## El stick derecho elige una dirección (relativa a la cámara) y la mirilla
## se queda a DISTANCIA_MIRA del tanque hacia allí: se lleva el puntero
## (escondido) a ese punto de la pantalla y el resto funciona como con ratón.
## Si se mueve el ratón de verdad, vuelve a mandar el ratón.
func _apuntar_con_stick() -> void:
	var vista := get_viewport()
	var camara := vista.get_camera_3d()
	if camara == null:
		return
	if _donde_puse.x >= 0.0 and vista.get_mouse_position().distance_to(_donde_puse) > 2.0:
		_mira_mando = Vector3.ZERO
	var stick := MandoConsola.stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	if stick != Vector2.ZERO:
		var adelante := -camara.global_transform.basis.z
		adelante.y = 0.0
		var derecha := camara.global_transform.basis.x
		derecha.y = 0.0
		_mira_mando = (adelante.normalized() * -stick.y + derecha.normalized() * stick.x).normalized()
	if _mira_mando == Vector3.ZERO:
		_donde_puse = Vector2(-1, -1)
		return
	var punto := tanque.canon_punta.global_position
	punto += _mira_mando * DISTANCIA_MIRA
	_donde_puse = camara.unproject_position(punto).round()
	vista.warp_mouse(_donde_puse)


## Con los dedos la mirilla no va al ratón: se queda a DISTANCIA_MIRA del
## tanque hacia donde empujó el joystick derecho por última vez.
func _apuntar_tactil() -> void:
	var camara := get_viewport().get_camera_3d()
	var stick := ControlesTactiles.apuntar
	if camara != null and stick != Vector2.ZERO:
		var adelante := -camara.global_transform.basis.z
		adelante.y = 0.0
		var derecha := camara.global_transform.basis.x
		derecha.y = 0.0
		_mira_tactil = (adelante.normalized() * -stick.y + derecha.normalized() * stick.x).normalized()
	tanque.mando.apuntando = _mira_tactil != Vector3.ZERO
	if tanque.mando.apuntando:
		tanque.mando.apuntar_a = tanque.canon_punta.global_position + _mira_tactil * DISTANCIA_MIRA


## Punto del suelo (a la altura del cañón) bajo el ratón, o null.
func _punto_del_raton() -> Variant:
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return null
	var raton := get_viewport().get_mouse_position()
	var origen := camara.project_ray_origin(raton)
	var rayo := camara.project_ray_normal(raton)
	var plano := Plane(Vector3.UP, tanque.canon_punta.global_position.y)
	return plano.intersects_ray(origen, rayo)

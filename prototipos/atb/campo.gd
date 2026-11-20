extends Node2D
## Dibuja el campo (papel cuadriculado, como el boceto: tinta negra = mi equipo, roja = enemigos) y
## avisa de los clics. No decide nada: eso lo hace principal.gd con Batalla.
## PROTOTIPO DESECHABLE: no forma parte del port.

const Batalla := preload("res://batalla.gd")
const Unidad := preload("res://unidad.gd")
const N := preload("res://numeros.gd")

signal clic(punto: Vector2, unidad_id: int)
signal clic_derecho

const TINTA := Color("1f1f1f")
const TINTA_ROJA := Color("c62828")
const AZUL := Color("1e88e5")
const VERDE := Color("43a047")
const PAPEL := Color("f7f5ee")
const CUADRICULA := Color("d9dee7")
const DURACION_TEXTO := 1.2

var batalla: Batalla
var rect := Rect2()
var seleccionado_id := -1
var eligiendo_objetivo := false
var textos: Array = []  ## {pos, texto, color, edad}
var reloj := 0.0


static func color_vida(fraccion: float) -> Color:
	if fraccion > 0.5:
		return Color("43a047")
	if fraccion > 0.25:
		return Color("fb8c00")
	return Color("e53935")


func anadir_texto(posicion: Vector2, texto: String, color: Color) -> void:
	textos.append({"pos": posicion, "texto": texto, "color": color, "edad": 0.0})


func limpiar_textos() -> void:
	textos.clear()


func _process(delta: float) -> void:
	reloj += delta
	var vivos: Array = []
	for t in textos:
		t["edad"] += delta
		if t["edad"] < DURACION_TEXTO:
			vivos.append(t)
	textos = vivos


func _unhandled_input(event: InputEvent) -> void:
	var boton := event as InputEventMouseButton
	if boton == null or not boton.pressed:
		return
	var punto := get_global_mouse_position()
	if not rect.has_point(punto):
		return
	if boton.button_index == MOUSE_BUTTON_LEFT:
		clic.emit(punto, unidad_en(punto))
		get_viewport().set_input_as_handled()
	elif boton.button_index == MOUSE_BUTTON_RIGHT:
		clic_derecho.emit()
		get_viewport().set_input_as_handled()


## La unidad viva más cercana bajo el punto, o -1.
func unidad_en(punto: Vector2) -> int:
	var mejor := -1
	var mejor_distancia := Unidad.RADIO + 8.0
	for u in batalla.unidades:
		if not u.vivo():
			continue
		var distancia := punto.distance_to(u.posicion)
		if distancia <= mejor_distancia:
			mejor = u.id
			mejor_distancia = distancia
	return mejor


func _draw() -> void:
	if batalla == null:
		return
	var fuente := ThemeDB.fallback_font
	_dibujar_papel(fuente)
	var sel := batalla.unidad(seleccionado_id)
	if sel != null and sel.vivo():
		_dibujar_alcances(sel)
	# Odio: a quién va cada enemigo.
	for e in batalla.unidades:
		if e.vivo() and not e.es_jugador():
			var objetivo := batalla.unidad(e.objetivo_id)
			if objetivo != null and objetivo.vivo():
				draw_dashed_line(e.posicion, objetivo.posicion, Color(TINTA_ROJA, 0.35), 1.5, 6.0)
	for u in batalla.unidades:
		if u.vivo() and u.moviendose:
			draw_dashed_line(u.posicion, u.destino, Color(TINTA, 0.3), 1.0, 4.0)
	for u in batalla.unidades:
		if not u.vivo():
			_dibujar_unidad(u, fuente, sel)
	for u in batalla.unidades:
		if u.vivo():
			_dibujar_unidad(u, fuente, sel)
	for t in textos:
		var edad: float = t["edad"]
		var color: Color = t["color"]
		color.a = clampf((DURACION_TEXTO - edad) / 0.4, 0.0, 1.0)
		var posicion: Vector2 = t["pos"] + Vector2(-70, -Unidad.RADIO - 30 - 34 * edad)
		draw_string_outline(fuente, posicion, t["texto"], HORIZONTAL_ALIGNMENT_CENTER, 140, 18, 5, Color(PAPEL, color.a))
		draw_string(fuente, posicion, t["texto"], HORIZONTAL_ALIGNMENT_CENTER, 140, 18, color)


func _dibujar_papel(fuente: Font) -> void:
	draw_rect(rect, PAPEL)
	var x := rect.position.x
	while x <= rect.end.x + 0.5:
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), CUADRICULA, 1.0)
		x += Batalla.PIXELES_POR_PASO
	var y := rect.position.y
	while y <= rect.end.y + 0.5:
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), CUADRICULA, 1.0)
		y += Batalla.PIXELES_POR_PASO
	draw_rect(rect, TINTA, false, 2.0)
	draw_string(fuente, rect.position + Vector2(8, 18),
			"黑 = 我方　红 = 敌人　红虚线 = 敌人盯着谁（仇恨）　蓝圈 = 攻击距离　1 格 = 1 个方格",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(TINTA, 0.55))


## Del seleccionado: su distancia de ataque y, si puede andar, hasta dónde y adónde iría.
func _dibujar_alcances(sel: Unidad) -> void:
	draw_circle(sel.posicion, batalla.alcance_px(), Color(AZUL, 0.08))
	draw_arc(sel.posicion, batalla.alcance_px(), 0.0, TAU, 48, Color(AZUL, 0.55), 1.5)
	if not sel.listo() or eligiendo_objetivo or batalla.puede_actuar(sel) != "":
		return
	draw_arc(sel.posicion, batalla.paso_max_px(), 0.0, TAU, 72, Color(AZUL, 0.25), 1.0)
	var raton := get_global_mouse_position()
	if rect.has_point(raton) and unidad_en(raton) == -1:
		var destino := batalla.destino_de_movimiento(sel, raton)
		draw_dashed_line(sel.posicion, destino, Color(AZUL, 0.6), 1.5, 6.0)
		draw_arc(destino, Unidad.RADIO, 0.0, TAU, 32, Color(AZUL, 0.6), 1.5)


func _dibujar_unidad(u: Unidad, fuente: Font, sel: Unidad) -> void:
	var p := u.posicion
	var tinta := TINTA if u.es_jugador() else TINTA_ROJA
	if not u.vivo():
		draw_circle(p, Unidad.RADIO, Color(0.8, 0.8, 0.78, 0.6))
		draw_line(p + Vector2(-9, -9), p + Vector2(9, 9), Color(tinta, 0.5), 2.0)
		draw_line(p + Vector2(-9, 9), p + Vector2(9, -9), Color(tinta, 0.5), 2.0)
		return
	var alfa := 1.0
	var apuntable := false
	if eligiendo_objetivo and not u.es_jugador() and sel != null:
		apuntable = batalla.en_alcance(sel, u)
		alfa = 1.0 if apuntable else 0.35
	if u.es_jugador() and u.listo() and batalla.cuenta_atras <= 0.0 and not batalla.terminado:
		draw_circle(p, Unidad.RADIO + 6.0 + 2.0 * sin(reloj * 6.0), Color(1.0, 0.8, 0.2, 0.55))
	if u.id == seleccionado_id:
		draw_arc(p, Unidad.RADIO + 8.0, 0.0, TAU, 40, AZUL, 3.0)
	if apuntable:
		draw_arc(p, Unidad.RADIO + 6.0, 0.0, TAU, 40, VERDE, 3.0)
	draw_circle(p, Unidad.RADIO, Color(1, 1, 1, alfa))
	draw_arc(p, Unidad.RADIO, 0.0, TAU, 40, Color(tinta, alfa), 3.0)
	draw_string(fuente, p + Vector2(-Unidad.RADIO, 7), u.nombre.right(1), HORIZONTAL_ALIGNMENT_CENTER,
			Unidad.RADIO * 2.0, 18, Color(tinta, alfa))
	# Vida (y energía en los guerreros) encima.
	var ancho := 46.0
	var arriba := p + Vector2(-ancho / 2.0, -Unidad.RADIO - 16)
	var fraccion := clampf(u.vida / u.vida_max, 0.0, 1.0)
	draw_rect(Rect2(arriba, Vector2(ancho, 6)), Color(0, 0, 0, 0.15 * alfa))
	draw_rect(Rect2(arriba, Vector2(ancho * fraccion, 6)), Color(color_vida(fraccion), alfa))
	if u.es_jugador():
		draw_rect(Rect2(arriba + Vector2(0, 7), Vector2(ancho * u.energia / N.ENERGIA_MAX, 3)), Color("fb8c00"))
	# Enfriamiento debajo: la barra se llena hasta que puede volver a actuar.
	var abajo := p + Vector2(-ancho / 2.0, Unidad.RADIO + 5)
	if u.estado == Unidad.Estado.ENFRIANDO and u.enfriamiento_total > 0.0:
		draw_rect(Rect2(abajo, Vector2(ancho, 4)), Color(0, 0, 0, 0.15 * alfa))
		var hecho := 1.0 - u.enfriamiento / u.enfriamiento_total
		draw_rect(Rect2(abajo, Vector2(ancho * hecho, 4)), Color(AZUL, alfa))
	if u.es_jugador():
		for k in N.CAPAS_MAX:
			var centro := p + Vector2(-10 + k * 10, Unidad.RADIO + 15)
			if k < u.capas:
				draw_circle(centro, 3.5, AZUL)
			else:
				draw_arc(centro, 3.5, 0.0, TAU, 12, Color(TINTA, 0.4), 1.0)

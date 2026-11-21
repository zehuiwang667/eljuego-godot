extends Control
## Escena de prueba (fea a propósito) del combate en tiempo real: un 战士 contra los enemigos de un
## encuentro del original, en la rejilla de 8 × 6 dibujada. Aquí no hay ninguna regla del juego: todo
## sale de CombateATB (por señales y preguntándole) y de Encuentros.
##
## Cómo se juega (DISENO_ATB.md, «Cómo se juega»):
##   · Antes de empezar, clic en una casilla de la columna de la izquierda para poner al personaje;
##     luego «Empezar» (cuenta atrás de 3 s).
##   · Clic en el personaje para ver sus botones. Una habilidad sobre sí mismo sale en el acto; una
##     contra un enemigo espera a que se haga clic en un enemigo (los que están al alcance salen
##     marcados). «Mover» espera a que se haga clic en una casilla marcada. Clic derecho: cancelar.
##   · El tiempo corre mientras se elige; el multiplicador cambia lo deprisa que corre.
##
## Para revisarla sin abrirla a mano:
##     Godot --path . -- --captura=C:/ruta/imagen.png [--segundos=12] [--semilla=7] [--idioma=zh]
##             [--capitulo=第一章] [--piso=3] [--tipo=2] [--fila=2] [--nivel=1] [--multiplicador=1]
##     Godot --headless --path . -- --auto [lo mismo]
## --captura juega sola (el jugador automático de las pruebas, PilotoATB) los segundos de juego que
## diga --segundos, guarda la imagen, escribe el registro por la salida (líneas REGISTRO) y se cierra.
## --auto juega sola hasta el final: sin pantalla, de golpe; con pantalla, a la velocidad del reloj.
## --tipo: 0 normal, 1 élite, 2 jefe, 3 jefe improvisado (Encuentros.Tipo).

const TAM_CASILLA := 64
const MARGEN_TABLERO := 8
const COLOR_CASILLA := Color(0.16, 0.17, 0.2)
const COLOR_BORDE := Color(0.32, 0.34, 0.4)
const COLOR_PERSONAJE := Color(0.2, 0.45, 0.85)
const COLOR_ENEMIGO := Color(0.75, 0.25, 0.25)
const COLOR_MARCA := Color(1.0, 0.85, 0.2, 0.35)
const COLOR_ALCANCE := Color(1.0, 0.6, 0.1)
const COLOR_ELEGIDO := Color(1, 1, 1)
const COLOR_NOTA := "#888888"
## Lo más que se deja correr un combate automático (s de juego).
const LIMITE_AUTO := 1200.0
## Lo más que se deja pasar de una vez (s reales, por fotograma). Si la ventana se atasca (se arrastra,
## se minimiza…), el combate no se juega solo esos segundos sin que se pueda mandar nada (lo pide
## CombateATB.avanzar()). Es técnico, no de balance: por debajo de 10 fotogramas por segundo, el
## reloj va más despacio que el real.
const MAX_DELTA := 0.1
## La acción pendiente «moverse» (las demás son Duelo.Accion).
const MOVER := -1
const NINGUNA := 0

const NOMBRE_IDIOMA := {"zh": "中文", "es": "Español", "en": "English"}
## Textos propios de esta escena (no son textos del juego).
const TEXTOS := {
	"capitulo": {"zh": "章节", "es": "Capítulo", "en": "Chapter"},
	"piso": {"zh": "层数（游戏里）", "es": "Piso (del juego)", "en": "Floor (in-game)"},
	"tipo": {"zh": "战斗", "es": "Combate", "en": "Fight"},
	"tipos": [
		{"zh": "普通", "es": "normal", "en": "normal"},
		{"zh": "精英", "es": "élite", "en": "elite"},
		{"zh": "头目", "es": "jefe", "en": "boss"},
		{"zh": "临时头目", "es": "jefe improvisado", "en": "surprise boss"},
	],
	"nivel": {"zh": "技能等级", "es": "Nivel de las habilidades", "en": "Skill level"},
	"nuevo": {"zh": "新的战斗", "es": "Nuevo combate", "en": "New fight"},
	"empezar": {"zh": "开始", "es": "Empezar", "en": "Start"},
	"multiplicador": {"zh": "时间倍率", "es": "Velocidad del tiempo", "en": "Time speed"},
	"mover": {"zh": "移动", "es": "Mover", "en": "Move"},
	"colocar": {"zh": "点左边一列的格子放你的角色，然后按「开始」。", "es": "Haz clic en una casilla de la columna de la izquierda para poner a tu personaje y pulsa «Empezar».", "en": "Click a square in the leftmost column to place your character, then press «Start»."},
	"cuenta_atras": {"zh": "倒计时：%d", "es": "Cuenta atrás: %d", "en": "Countdown: %d"},
	"reloj": {"zh": "时间：%.1f 秒", "es": "Tiempo: %.1f s", "en": "Time: %.1f s"},
	"elige_enemigo": {"zh": "点一个敌人（标出来的在攻击距离内）", "es": "Haz clic en un enemigo (los marcados están a tu alcance)", "en": "Click an enemy (the marked ones are in range)"},
	"elige_casilla": {"zh": "点一个标出来的格子", "es": "Haz clic en una casilla marcada", "en": "Click a marked square"},
	"listo": {"zh": "可以行动", "es": "listo", "en": "ready"},
	"enfriamiento": {"zh": "冷却 %.1f 秒", "es": "enfriamiento %.1f s", "en": "cooldown %.1f s"},
	"vida": {"zh": "生命", "es": "vida", "en": "HP"},
	"energia": {"zh": "能量", "es": "energía", "en": "energy"},
	"velocidad": {"zh": "速度", "es": "velocidad", "en": "speed"},
	"movimiento": {"zh": "移动距离", "es": "movimiento", "en": "movement"},
	"victoria": {"zh": "—— 赢了 ——", "es": "—— Victoria ——", "en": "—— Victory ——"},
	"derrota": {"zh": "—— 输了 ——", "es": "—— Derrota ——", "en": "—— Defeat ——"},
}

var _azar: Azar
var _semilla: int = -1
var _combate: CombateATB
var _jugador: Jugador
var _personaje: Unidad
var _piloto: PilotoATB
var _registro: Array[Dictionary] = []
## Cuántas líneas del registro y en qué idioma hay ya en pantalla: así no se rehace cada fotograma.
var _lineas_mostradas: int = -1
var _idioma_mostrado: String = ""
## El personaje elegido con un clic (null = ninguno) y lo que espera un segundo clic.
var _elegido: Unidad
var _pendiente: int = NINGUNA

# Lo que piden los argumentos.
var _ruta_captura: String = ""
var _auto: bool = false
var _segundos_captura: float = 12.0
var _capitulo_inicial: String = ""
var _piso_inicial: int = -1
var _tipo_inicial: int = Encuentros.Tipo.NORMAL
var _fila_inicial: int = -1
var _nivel_inicial: int = 0
var _multiplicador_inicial: float = -1.0

var _capitulos: Array[String] = []
var _multiplicadores: Array = []
var _etiqueta_capitulo: Label
var _capitulo: OptionButton
var _etiqueta_piso: Label
var _piso: SpinBox
var _etiqueta_tipo: Label
var _tipo: OptionButton
var _etiqueta_nivel: Label
var _nivel: SpinBox
var _boton_nuevo: Button
var _boton_empezar: Button
var _etiqueta_multiplicador: Label
var _multiplicador: OptionButton
var _reloj: Label
var _aviso: Label
var _tablero: Control
var _botones: Array[Button] = []  ## Las cuatro acciones (Duelo.Accion) y «Mover», en ese orden.
var _fila_botones: HBoxContainer
var _vista_registro: RichTextLabel
var _estado: RichTextLabel


func _ready() -> void:
	Idioma.actual = Idioma.ES
	_leer_argumentos()
	_azar = Azar.new(_semilla)
	_construir_interfaz()
	Idioma.idioma_cambiado.connect(_refrescar.unbind(1))
	_nuevo_combate()
	if not _ruta_captura.is_empty():
		_capturar.call_deferred()
	elif _auto:
		_jugar_solo.call_deferred()


func _process(delta: float) -> void:
	if _combate == null or (_auto and DisplayServer.get_name() == "headless") or not _ruta_captura.is_empty():
		return
	_combate.avanzar(acotar_delta(delta))
	_refrescar()


static func acotar_delta(delta: float) -> float:
	return minf(delta, MAX_DELTA)


# ---------------------------------------------------------------------------------------------
# El combate
# ---------------------------------------------------------------------------------------------

func _nuevo_combate() -> void:
	_combate = CombateATB.new(_azar)
	_combate.mensaje.connect(_al_mensaje)
	_combate.combate_terminado.connect(_al_terminar)
	_combate.unidad_caida.connect(_al_caer)
	_registro.clear()
	_lineas_mostradas = -1
	_elegido = null
	_pendiente = NINGUNA
	_jugador = Jugador.crear(Jugador.CLASE_GUERRERO)
	for ranura in _jugador.niveles.size():
		_jugador.niveles[ranura] = roundi(_nivel.value)
	_jugador.actualizar_habilidades()
	_jugador.actualizar_stats_finales()
	_personaje = _combate.anadir_personaje(_jugador)
	var capitulo := _capitulos[_capitulo.selected]
	var piso := roundi(_piso.value)
	var encuentro := Encuentros.generar(_azar, capitulo, piso, _tipo.selected)
	_combate.anadir_enemigos(encuentro.enemigos, piso)
	_combate.multiplicador = float(_multiplicadores[_multiplicador.selected])
	_piloto = PilotoATB.new(_combate, maxi(_semilla, 0)) if _auto or not _ruta_captura.is_empty() else null
	_refrescar()


func _empezar() -> void:
	if _combate.fase != CombateATB.Fase.COLOCACION:
		return
	if not _personaje.esta_en_el_campo():
		var sitios := _combate.casillas_de_colocacion(_personaje)
		var fila := _fila_inicial if _fila_inicial >= 0 else 2
		_combate.colocar(_personaje, sitios[clampi(fila, 0, sitios.size() - 1)])
	_combate.empezar()
	_refrescar()


## --auto sin pantalla: de golpe hasta el final.
func _jugar_solo() -> void:
	_empezar()
	if DisplayServer.get_name() != "headless":
		return
	_combate.avanzar(Datos.num_atb(Datos.A_TIEMPO, "开场倒计时"))
	while _combate.fase == CombateATB.Fase.EN_CURSO and _combate.tiempo < LIMITE_AUTO:
		_combate.avanzar(1.0)
	_imprimir_registro()
	print("RESULTADO  %s a los %.2f s" % ["victoria" if _combate.victoria else "derrota", _combate.tiempo])
	get_tree().quit(0 if _combate.fase == CombateATB.Fase.TERMINADO else 1)


func _al_mensaje(texto: Dictionary, _personaje: Unidad) -> void:
	_registro.append(texto)


func _al_terminar(victoria: bool) -> void:
	_registro.append(TEXTOS["victoria"] if victoria else TEXTOS["derrota"])
	_elegido = null
	_pendiente = NINGUNA


func _al_caer(unidad: Unidad) -> void:
	if unidad == _elegido:
		_elegido = null
		_pendiente = NINGUNA


func _al_pulsar_accion(posicion: int) -> void:
	if _elegido == null or not _combate.puede_actuar(_elegido):
		return
	if posicion == _botones.size() - 1:
		_pendiente = MOVER
	else:
		var accion: int = Duelo.Accion.values()[posicion]
		if _combate.necesita_objetivo(_elegido, accion):
			_pendiente = accion
		elif _combate.ordenar(_elegido, accion):
			_elegido = null
			_pendiente = NINGUNA
	_refrescar()


func _al_tocar_tablero(evento: InputEvent) -> void:
	var clic := evento as InputEventMouseButton
	if clic == null or not clic.pressed:
		return
	if clic.button_index == MOUSE_BUTTON_RIGHT:
		_elegido = null
		_pendiente = NINGUNA
		_refrescar()
		return
	if clic.button_index != MOUSE_BUTTON_LEFT:
		return
	var casilla := Vector2i(floori((clic.position.x - MARGEN_TABLERO) / TAM_CASILLA), floori((clic.position.y - MARGEN_TABLERO) / TAM_CASILLA))
	if not _combate.campo.dentro(casilla):
		return
	var ocupante := _combate.campo.ocupante(casilla)
	match _combate.fase:
		CombateATB.Fase.COLOCACION:
			_combate.colocar(_personaje, casilla)
		CombateATB.Fase.EN_CURSO:
			if _pendiente == MOVER:
				if _combate.mover_personaje(_elegido, casilla):
					_elegido = null
					_pendiente = NINGUNA
			elif _pendiente != NINGUNA and ocupante != null and not ocupante.es_personaje():
				if _combate.ordenar(_elegido, _pendiente, ocupante):
					_elegido = null
					_pendiente = NINGUNA
			elif ocupante != null and ocupante.es_personaje():
				_elegido = ocupante
				_pendiente = NINGUNA
	_refrescar()


# ---------------------------------------------------------------------------------------------
# Lo que se ve
# ---------------------------------------------------------------------------------------------

func _refrescar() -> void:
	if _combate == null:
		return
	_etiqueta_capitulo.text = _t("capitulo")
	for i in _capitulos.size():
		_capitulo.set_item_text(i, Idioma.nombre(_capitulos[i]))
	_etiqueta_piso.text = _t("piso")
	_etiqueta_tipo.text = _t("tipo")
	for i in TEXTOS["tipos"].size():
		_tipo.set_item_text(i, TEXTOS["tipos"][i][Idioma.actual])
	_etiqueta_nivel.text = _t("nivel")
	_boton_nuevo.text = _t("nuevo")
	_boton_empezar.text = _t("empezar")
	_boton_empezar.disabled = _combate.fase != CombateATB.Fase.COLOCACION
	_etiqueta_multiplicador.text = _t("multiplicador")
	match _combate.fase:
		CombateATB.Fase.COLOCACION:
			_reloj.text = ""
			_aviso.text = _t("colocar")
		CombateATB.Fase.CUENTA_ATRAS:
			_reloj.text = _t("cuenta_atras") % ceili(_combate.cuenta_atras)
			_aviso.text = ""
		_:
			_reloj.text = _t("reloj") % _combate.tiempo
			_aviso.text = _t("elige_casilla") if _pendiente == MOVER else (_t("elige_enemigo") if _pendiente != NINGUNA else "")
	# Los botones del personaje: ocultos si no hay ninguno elegido.
	_fila_botones.visible = _elegido != null
	if _elegido != null:
		var listo := _combate.puede_actuar(_elegido)
		for i in Duelo.Accion.values().size():
			_botones[i].text = "[%d] %s" % [i + 1, Idioma.nombre(_elegido.jugador.nombre_habilidad(i))]
			_botones[i].disabled = not listo or (Duelo.Accion.values()[i] == Duelo.Accion.DEFINITIVA and not _combate.definitiva_disponible(_elegido))
		_botones[-1].text = _t("mover")
		_botones[-1].disabled = not listo
	_estado.text = _texto_estado()
	if _registro.size() != _lineas_mostradas or Idioma.actual != _idioma_mostrado:
		var lineas := PackedStringArray()
		for texto in _registro:
			lineas.append(Idioma.elegir(texto))
		_vista_registro.text = "\n".join(lineas)
		_lineas_mostradas = _registro.size()
		_idioma_mostrado = Idioma.actual
	_tablero.queue_redraw()


func _texto_estado() -> String:
	var lineas := PackedStringArray()
	for unidad in _combate.personajes + _combate.enemigos:
		var vida := "%s %s" % [_t("vida"), Idioma.texto_vida_y_escudo(unidad.vida(), _escudo(unidad), unidad.vida_maxima())]
		var energia := unidad.jugador.energia if unidad.es_personaje() else unidad.enemigo.energia
		var cuando := _t("listo") if unidad.lista() else _t("enfriamiento") % unidad.enfriamiento
		if not unidad.viva():
			cuando = "✝"
		var linea := "[b]%s[/b]  %s  |  %s %d  |  %s %d  |  %s %d  |  %s" % [unidad.nombre_mostrado(), vida, _t("energia"), roundi(energia),
				_t("velocidad"), roundi(unidad.velocidad), _t("movimiento"), roundi(unidad.movimiento), cuando]
		var efectos: Array[Dictionary] = []
		if unidad.es_personaje():
			efectos = unidad.clase.textos_estado(_combate.duelo_propio(unidad))
		else:
			efectos = TextoEstado.estados_enemigo(unidad.enemigo)
			var habilidades := PackedStringArray()
			for habilidad in unidad.enemigo.habilidades:
				habilidades.append(Idioma.nombre(habilidad))
			linea += "\n    [color=%s]%s · IA %d[/color]" % [COLOR_NOTA, ", ".join(habilidades), unidad.enemigo.nivel_ia]
		if not efectos.is_empty():
			linea += "\n    " + Idioma.elegir(Idioma.unir(efectos, TextoEstado.SEPARADOR_ESTADOS))
		lineas.append(linea)
	return "\n".join(lineas)


func _escudo(unidad: Unidad) -> float:
	return unidad.jugador.escudo if unidad.es_personaje() else unidad.enemigo.escudo


func _dibujar_tablero() -> void:
	var campo := _combate.campo
	var fuente := get_theme_default_font()
	var marcadas: Array[Vector2i] = []
	if _combate.fase == CombateATB.Fase.COLOCACION:
		marcadas = _combate.casillas_de_colocacion(_personaje)
	elif _pendiente == MOVER and _elegido != null:
		marcadas = _combate.destinos(_elegido)
	for x in campo.columnas:
		for y in campo.filas:
			var rect := _rect_de(Vector2i(x, y), Vector2i.ONE)
			_tablero.draw_rect(rect, COLOR_CASILLA)
			if marcadas.has(Vector2i(x, y)):
				_tablero.draw_rect(rect, COLOR_MARCA)
			_tablero.draw_rect(rect, COLOR_BORDE, false, 1.0)
	var al_alcance: Array[Unidad] = []
	if _pendiente != NINGUNA and _pendiente != MOVER and _elegido != null:
		al_alcance = _combate.objetivos_al_alcance(_elegido)
	for unidad in _combate.personajes + _combate.enemigos:
		if not unidad.esta_en_el_campo():
			continue
		var rect := _rect_de(unidad.esquina, unidad.tamano).grow(-5)
		_tablero.draw_rect(rect, COLOR_PERSONAJE if unidad.es_personaje() else COLOR_ENEMIGO)
		if unidad == _elegido:
			_tablero.draw_rect(rect.grow(3), COLOR_ELEGIDO, false, 2.0)
		elif al_alcance.has(unidad):
			_tablero.draw_rect(rect.grow(3), COLOR_ALCANCE, false, 3.0)
		# Vida (abajo) y enfriamiento (arriba: lleno = listo).
		var ancho := rect.size.x
		var vida := clampf(unidad.vida() / unidad.vida_maxima(), 0.0, 1.0)
		_tablero.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 6), Vector2(ancho, 6)), Color(0.1, 0.1, 0.1))
		_tablero.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 6), Vector2(ancho * vida, 6)), Color(0.3, 0.85, 0.35))
		var completo := unidad.enfriamiento_completo()
		var carga := 1.0 if completo <= 0.0 else clampf(1.0 - unidad.enfriamiento / completo, 0.0, 1.0)
		_tablero.draw_rect(Rect2(rect.position, Vector2(ancho * carga, 4)), Color(0.95, 0.95, 0.95) if unidad.lista() else Color(0.55, 0.55, 0.6))
		_tablero.draw_string(fuente, rect.position + Vector2(3, rect.size.y * 0.5 + 5), unidad.nombre_mostrado(), HORIZONTAL_ALIGNMENT_LEFT, ancho - 6, 11)


func _rect_de(esquina: Vector2i, tamano: Vector2i) -> Rect2:
	return Rect2(Vector2(MARGEN_TABLERO + esquina.x * TAM_CASILLA, MARGEN_TABLERO + esquina.y * TAM_CASILLA), Vector2(tamano * TAM_CASILLA))


func _t(clave: String) -> String:
	return TEXTOS[clave][Idioma.actual]


# ---------------------------------------------------------------------------------------------
# Construcción de la interfaz (todo por código: la escena solo tiene este nodo)
#
#   ajustes (idioma, capítulo, piso, combate, nivel, nuevo combate, empezar, velocidad del tiempo)
#   reloj · aviso
#   tablero | estado de las unidades
#   botones del personaje elegido
#   registro
# ---------------------------------------------------------------------------------------------

func _construir_interfaz() -> void:
	var margen := MarginContainer.new()
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado: String in ["left", "top", "right", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 10)
	add_child(margen)
	var columna := VBoxContainer.new()
	margen.add_child(columna)

	var ajustes := HFlowContainer.new()
	columna.add_child(ajustes)
	for codigo in Idioma.CODIGOS:
		var boton_idioma := Button.new()
		boton_idioma.text = NOMBRE_IDIOMA[codigo]
		boton_idioma.pressed.connect(func() -> void: Idioma.actual = codigo)
		ajustes.add_child(boton_idioma)
	ajustes.add_child(VSeparator.new())
	_etiqueta_capitulo = Label.new()
	ajustes.add_child(_etiqueta_capitulo)
	_capitulo = OptionButton.new()
	_capitulos.assign(Datos.lista(Datos.S_CAPITULOS, "章节列表"))
	for capitulo in _capitulos:
		_capitulo.add_item(capitulo)
	_capitulo.select(maxi(_capitulos.find(_capitulo_inicial), 0))
	_capitulo.item_selected.connect(_al_cambiar_capitulo.unbind(1))
	ajustes.add_child(_capitulo)
	_etiqueta_piso = Label.new()
	ajustes.add_child(_etiqueta_piso)
	_piso = SpinBox.new()
	ajustes.add_child(_piso)
	_al_cambiar_capitulo()
	if _piso_inicial >= 0:
		_piso.value = _piso_inicial
	_etiqueta_tipo = Label.new()
	ajustes.add_child(_etiqueta_tipo)
	_tipo = OptionButton.new()
	for i in TEXTOS["tipos"].size():
		_tipo.add_item(str(i))
	_tipo.select(clampi(_tipo_inicial, 0, TEXTOS["tipos"].size() - 1))
	ajustes.add_child(_tipo)
	_etiqueta_nivel = Label.new()
	ajustes.add_child(_etiqueta_nivel)
	_nivel = SpinBox.new()
	_nivel.max_value = Datos.lista(Datos.S_GENERAL, "等级表_" + Jugador.CLASE_GUERRERO).size() - 1
	_nivel.value = _nivel_inicial
	ajustes.add_child(_nivel)
	_boton_nuevo = Button.new()
	_boton_nuevo.pressed.connect(_nuevo_combate)
	ajustes.add_child(_boton_nuevo)
	_boton_empezar = Button.new()
	_boton_empezar.pressed.connect(_empezar)
	ajustes.add_child(_boton_empezar)
	_etiqueta_multiplicador = Label.new()
	ajustes.add_child(_etiqueta_multiplicador)
	_multiplicador = OptionButton.new()
	_multiplicadores = Datos.lista_atb(Datos.A_TIEMPO, "时间倍率")
	for valor: float in _multiplicadores:
		_multiplicador.add_item("%s×" % Idioma.texto_valor(valor))
	var de_entrada := _multiplicador_inicial if _multiplicador_inicial > 0.0 else Datos.num_atb(Datos.A_TIEMPO, "默认时间倍率")
	_multiplicador.select(maxi(_multiplicadores.find(de_entrada), 0))
	_multiplicador.item_selected.connect(func(posicion: int) -> void: _combate.multiplicador = float(_multiplicadores[posicion]))
	ajustes.add_child(_multiplicador)

	var fila_reloj := HBoxContainer.new()
	columna.add_child(fila_reloj)
	_reloj = Label.new()
	_reloj.custom_minimum_size.x = 160
	fila_reloj.add_child(_reloj)
	_aviso = Label.new()
	fila_reloj.add_child(_aviso)

	var cuerpo := HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.add_child(cuerpo)
	var izquierda := VBoxContainer.new()
	cuerpo.add_child(izquierda)
	_tablero = Control.new()
	_tablero.custom_minimum_size = Vector2(MARGEN_TABLERO * 2 + 8 * TAM_CASILLA, MARGEN_TABLERO * 2 + 6 * TAM_CASILLA)
	_tablero.draw.connect(_dibujar_tablero)
	_tablero.gui_input.connect(_al_tocar_tablero)
	izquierda.add_child(_tablero)
	_fila_botones = HBoxContainer.new()
	_fila_botones.custom_minimum_size.x = _tablero.custom_minimum_size.x
	izquierda.add_child(_fila_botones)
	for posicion in Duelo.Accion.values().size() + 1:
		var boton := Button.new()
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boton.clip_text = true
		boton.pressed.connect(_al_pulsar_accion.bind(posicion))
		_fila_botones.add_child(boton)
		_botones.append(boton)
	cuerpo.add_child(VSeparator.new())
	var derecha := VBoxContainer.new()
	derecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(derecha)
	_estado = _crear_texto(derecha)
	_estado.fit_content = true
	derecha.add_child(HSeparator.new())
	_vista_registro = _crear_texto(derecha)
	_vista_registro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vista_registro.scroll_following = true


func _al_cambiar_capitulo() -> void:
	var capitulo := _capitulos[maxi(_capitulo.selected, 0)]
	_piso.min_value = Encuentros.primer_piso(capitulo)
	_piso.max_value = Encuentros.ultimo_piso(capitulo)
	_piso.value = clampf(_piso.value, _piso.min_value, _piso.max_value)


func _crear_texto(padre: Control) -> RichTextLabel:
	var texto := RichTextLabel.new()
	texto.bbcode_enabled = true
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.selection_enabled = true
	padre.add_child(texto)
	return texto


# ---------------------------------------------------------------------------------------------
# Revisión sin manos
# ---------------------------------------------------------------------------------------------

func _leer_argumentos() -> void:
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--captura="):
			_ruta_captura = argumento.trim_prefix("--captura=")
		elif argumento == "--auto":
			_auto = true
		elif argumento.begins_with("--segundos="):
			_segundos_captura = argumento.trim_prefix("--segundos=").to_float()
		elif argumento.begins_with("--semilla="):
			_semilla = argumento.trim_prefix("--semilla=").to_int()
		elif argumento.begins_with("--idioma="):
			Idioma.actual = argumento.trim_prefix("--idioma=")
		elif argumento.begins_with("--capitulo="):
			_capitulo_inicial = argumento.trim_prefix("--capitulo=")
		elif argumento.begins_with("--piso="):
			_piso_inicial = argumento.trim_prefix("--piso=").to_int()
		elif argumento.begins_with("--tipo="):
			_tipo_inicial = argumento.trim_prefix("--tipo=").to_int()
		elif argumento.begins_with("--fila="):
			_fila_inicial = argumento.trim_prefix("--fila=").to_int()
		elif argumento.begins_with("--nivel="):
			_nivel_inicial = argumento.trim_prefix("--nivel=").to_int()
		elif argumento.begins_with("--multiplicador="):
			_multiplicador_inicial = argumento.trim_prefix("--multiplicador=").to_float()


## Juega sola los segundos de juego de --segundos, deja elegido al personaje (para que se vean sus
## botones), guarda la imagen y escribe el registro.
func _capturar() -> void:
	_empezar()
	_combate.avanzar(Datos.num_atb(Datos.A_TIEMPO, "开场倒计时"))
	var multiplicador := _combate.multiplicador
	_combate.multiplicador = 1.0
	while _combate.fase == CombateATB.Fase.EN_CURSO and _combate.tiempo < _segundos_captura - CombateATB.MARGEN:
		_combate.avanzar(CombateATB.PASO)
	_combate.multiplicador = multiplicador
	if _personaje.viva():
		_elegido = _personaje
		_pendiente = Duelo.Accion.BASICO
	_refrescar()
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var error := get_viewport().get_texture().get_image().save_png(_ruta_captura)
	_imprimir_registro()
	print("Captura guardada en %s (%s), a los %.2f s de juego" % [_ruta_captura, error_string(error), _combate.tiempo])
	get_tree().quit(0 if error == OK else 1)


func _imprimir_registro() -> void:
	for texto in _registro:
		print("REGISTRO  " + Idioma.elegir(texto))

extends Node
## Pantalla del prototipo ATB, siguiendo el boceto del usuario (2026-11-15): arriba los retratos y la
## vida de los dos bandos; en medio el campo; abajo las 4 habilidades, 设置 / 背包 y los retratos del
## equipo. PROTOTIPO DESECHABLE: no forma parte del port. Solo en chino.
##
## Opciones (después de «--»): --captura=RUTA.png --segundos=N --auto --semilla=N --abrir=ajustes|mochila
## y cualquier clave de Batalla.AJUSTES_INICIALES (--guerreros=3 --tiempo=0.5 …).

const Batalla := preload("res://batalla.gd")
const Unidad := preload("res://unidad.gd")
const N := preload("res://numeros.gd")
const Campo := preload("res://campo.gd")
const Piloto := preload("res://piloto.gd")

enum Modo { NORMAL, ELEGIR_OBJETIVO }
enum Accion { BASICO, HABILIDAD_1, HABILIDAD_2, DEFINITIVA }

const RECT_CAMPO := Rect2(40, 104, 1200, 450)
const ANCHO := 1280.0
const ALTO := 720.0
const ARRIBA_BARRA := 558.0
const TINTA := Color("1f1f1f")
const TINTA_ROJA := Color("c62828")
const PAPEL := Color("f7f5ee")
const PAPEL_OSCURO := Color("ece9df")
const GRIS_MUERTO := Color("d6d4cc")
const AZUL := Color("1e88e5")
const AMARILLO := Color("ffe082")
const LINEAS_REGISTRO := 5
const TEXTOS_ACCIONES := [
	"[1] 普攻\n选敌人 · 攻击力 50%",
	"[2] 技能1 自我鼓励\n自己 · 增益 +1 层",
	"[3] 技能2 自信一击\n选敌人 · 要有增益",
	"[4] 大招 无畏\n自己 · 能量要满",
]
## [clave de Batalla.ajustes, texto, mínimo, máximo, paso, solo al reiniciar]
const FILAS_AJUSTES := [
	["tiempo", "时间倍数（调低 = 变简单）", 0.25, 2.0, 0.05, false],
	["enfriamiento_jugador", "我方：行动后冷却（秒）", 1.0, 10.0, 0.5, false],
	["enfriamiento_enemigo", "敌人：行动后冷却（秒）", 1.0, 10.0, 0.5, false],
	["enfriamiento_mover", "移动后冷却（秒，双方）", 0.0, 10.0, 0.5, false],
	["velocidad", "走路速度（格/秒）", 1.0, 12.0, 0.5, false],
	["paso_max", "每次最多走（格）", 1.0, 20.0, 0.5, false],
	["alcance", "近战攻击距离（格）", 1.0, 4.0, 0.1, false],
	["cuenta_atras", "开场倒计时（秒）", 0.0, 10.0, 1.0, true],
	["guerreros", "我方战士人数", 1.0, 4.0, 1.0, true],
	["enemigos", "敌人数量", 1.0, 6.0, 1.0, true],
	["piso", "楼层（越高敌人越强）", 0.0, 10.0, 1.0, true],
	["pociones", "背包里的恢复药水", 0.0, 10.0, 1.0, true],
]

var batalla: Batalla
var campo: Campo
var raiz: Control
var seleccionado_id := -1
var modo := Modo.NORMAL
var accion_pendiente := Accion.BASICO
var pausado := false
var registro: Array[String] = []
var registro_completo: Array[String] = []
var estilos_equipo := {}
var estilos_acciones := {}

var hud: Control
var etiqueta_registro: Label
var botones_accion: Array[Button] = []
var boton_mochila: Button
var etiqueta_info: Label
var botones_equipo: Array[Button] = []
var panel_mochila: PanelContainer
var boton_pocion: Button
var capa_ajustes: ColorRect
var deslizadores := {}  ## clave -> [HSlider, Label]
var capa_final: ColorRect
var etiqueta_final: Label
var etiqueta_cuenta: Label
var aviso: Label
var aviso_restante := 0.0

var ruta_captura := ""
var segundos_captura := 8.0
var abrir_al_capturar := ""
var piloto_automatico := false
var semilla := -1
var ajustes_de_argumentos := {}
var tiempo_real := 0.0


func _ready() -> void:
	_leer_argumentos()
	batalla = Batalla.new()
	for clave in ajustes_de_argumentos:
		batalla.ajustes[clave] = ajustes_de_argumentos[clave]
	batalla.mensaje.connect(_al_mensaje)
	batalla.texto_flotante.connect(_al_texto_flotante)
	batalla.terminada.connect(_al_terminar)
	campo = Campo.new()
	campo.batalla = batalla
	campo.rect = RECT_CAMPO
	campo.clic.connect(_al_clic_en_campo)
	campo.clic_derecho.connect(_cancelar)
	add_child(campo)
	var capa := CanvasLayer.new()
	add_child(capa)
	raiz = Control.new()
	raiz.size = Vector2(ANCHO, ALTO)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = _tema()
	capa.add_child(raiz)
	_crear_interfaz()
	_empezar()


func _leer_argumentos() -> void:
	for argumento in OS.get_cmdline_user_args():
		var partes := argumento.trim_prefix("--").split("=", true, 1)
		var clave := partes[0]
		var valor := partes[1] if partes.size() > 1 else ""
		match clave:
			"captura":
				ruta_captura = valor
			"segundos":
				segundos_captura = valor.to_float()
			"auto":
				piloto_automatico = true
			"semilla":
				semilla = valor.to_int()
			"abrir":
				abrir_al_capturar = valor
			_:
				if Batalla.AJUSTES_INICIALES.has(clave):
					if typeof(Batalla.AJUSTES_INICIALES[clave]) == TYPE_INT:
						ajustes_de_argumentos[clave] = valor.to_int()
					else:
						ajustes_de_argumentos[clave] = valor.to_float()


func _empezar() -> void:
	batalla.empezar(RECT_CAMPO, semilla)
	seleccionado_id = -1
	modo = Modo.NORMAL
	registro.clear()
	estilos_equipo.clear()
	campo.limpiar_textos()
	capa_final.visible = false
	panel_mochila.visible = false
	_al_mensaje("开打：%d 名战士 对 %d 个敌人（楼层 %d）" % [
		batalla.ajustes["guerreros"], batalla.ajustes["enemigos"], batalla.ajustes["piso"]])


func _process(delta: float) -> void:
	tiempo_real += delta
	if not pausado:
		if piloto_automatico:
			for u in batalla.unidades:
				if u.es_jugador():
					Piloto.jugar(batalla, u)
		batalla.avanzar(delta)
	_seleccion_automatica()
	if modo == Modo.ELEGIR_OBJETIVO and batalla.puede_actuar(_unidad(seleccionado_id)) != "":
		modo = Modo.NORMAL
	campo.seleccionado_id = seleccionado_id
	campo.eligiendo_objetivo = modo == Modo.ELEGIR_OBJETIVO
	campo.queue_redraw()
	hud.queue_redraw()
	_actualizar_botones()
	_actualizar_info()
	_actualizar_cuenta_atras()
	_actualizar_aviso(delta)
	if ruta_captura != "" and tiempo_real >= segundos_captura:
		_capturar()


# ---------------------------------------------------------------------------------------------
# Selección y órdenes
# ---------------------------------------------------------------------------------------------

## Si lo elegido no puede actuar y otro guerrero sí, pasa a ese (para no perder tiempo buscando).
func _seleccion_automatica() -> void:
	var actual := _unidad(seleccionado_id)
	var listo := _primer_guerrero_listo()
	if actual != null and actual.vivo() and (actual.listo() or listo == null):
		return
	if listo != null:
		_seleccionar(listo.id)
	elif actual == null or not actual.vivo():
		var vivo := _primer_guerrero_vivo()
		_seleccionar(vivo.id if vivo != null else -1)


func _seleccionar(id: int) -> void:
	if id != seleccionado_id:
		seleccionado_id = id
		modo = Modo.NORMAL


func _al_clic_en_campo(punto: Vector2, unidad_id: int) -> void:
	if pausado or batalla.terminado:
		return
	var tocada := _unidad(unidad_id)
	var sel := _unidad(seleccionado_id)
	if modo == Modo.ELEGIR_OBJETIVO:
		if tocada != null and not tocada.es_jugador():
			var no := ""
			if accion_pendiente == Accion.BASICO:
				no = batalla.ordenar_basico(sel, tocada)
			else:
				no = batalla.ordenar_habilidad_2(sel, tocada)
			if no != "":
				_avisar(no)
			else:
				_tras_orden()
			return
		modo = Modo.NORMAL
		if tocada != null:
			_seleccionar(tocada.id)
		return
	if tocada != null:
		if tocada.es_jugador():
			_seleccionar(tocada.id)
		elif batalla.puede_actuar(sel) == "":
			_avisar("先点技能（1–4），再点敌人", false)
		return
	if sel == null:
		return
	var no_mover := batalla.ordenar_mover(sel, punto)
	if no_mover != "":
		_avisar(no_mover)
	else:
		_tras_orden()


func _pulsar_accion(accion: int) -> void:
	if pausado or batalla.terminado:
		return
	if modo == Modo.ELEGIR_OBJETIVO and accion_pendiente == accion:
		modo = Modo.NORMAL
		return
	var sel := _unidad(seleccionado_id)
	var no := batalla.puede_actuar(sel)
	if no != "":
		_avisar(no)
		return
	match accion:
		Accion.BASICO:
			_elegir_objetivo(accion)
		Accion.HABILIDAD_2:
			if sel.capas > 0:
				_elegir_objetivo(accion)
		Accion.HABILIDAD_1:
			_resultado(batalla.ordenar_habilidad_1(sel))
		Accion.DEFINITIVA:
			_resultado(batalla.ordenar_definitiva(sel))


func _elegir_objetivo(accion: int) -> void:
	modo = Modo.ELEGIR_OBJETIVO
	accion_pendiente = accion
	panel_mochila.visible = false
	var sel := _unidad(seleccionado_id)
	for u in batalla.unidades:
		if u.vivo() and not u.es_jugador() and batalla.en_alcance(sel, u):
			return
	_avisar("没有够得着的敌人：先走过去（右键取消，再点地面）")


func _resultado(no: String) -> void:
	if no != "":
		_avisar(no)
	else:
		_tras_orden()


## Tras una orden: ese guerrero ya se está enfriando; si otro está listo, se elige ese.
func _tras_orden() -> void:
	modo = Modo.NORMAL
	panel_mochila.visible = false
	var siguiente := _primer_guerrero_listo()
	if siguiente != null:
		_seleccionar(siguiente.id)


func _pulsar_mochila() -> void:
	if pausado or batalla.terminado:
		return
	panel_mochila.visible = not panel_mochila.visible
	if panel_mochila.visible:
		modo = Modo.NORMAL


func _usar_pocion() -> void:
	_resultado(batalla.ordenar_pocion(_unidad(seleccionado_id)))


func _pulsar_equipo(indice: int) -> void:
	var guerreros := _guerreros()
	if indice < guerreros.size() and guerreros[indice].vivo():
		_seleccionar(guerreros[indice].id)


func _siguiente_guerrero() -> void:
	var guerreros := _guerreros()
	for paso in range(1, guerreros.size() + 1):
		var actual := 0
		for i in guerreros.size():
			if guerreros[i].id == seleccionado_id:
				actual = i
		var candidato := guerreros[(actual + paso) % guerreros.size()]
		if candidato.vivo():
			_seleccionar(candidato.id)
			return


func _cancelar() -> void:
	if capa_ajustes.visible:
		_cerrar_ajustes()
	elif panel_mochila.visible:
		panel_mochila.visible = false
	else:
		modo = Modo.NORMAL


func _unhandled_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	match tecla.keycode:
		KEY_1:
			_pulsar_accion(Accion.BASICO)
		KEY_2:
			_pulsar_accion(Accion.HABILIDAD_1)
		KEY_3:
			_pulsar_accion(Accion.HABILIDAD_2)
		KEY_4:
			_pulsar_accion(Accion.DEFINITIVA)
		KEY_B:
			_pulsar_mochila()
		KEY_TAB:
			_siguiente_guerrero()
		KEY_ESCAPE:
			_cancelar()
		_:
			return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------------------------
# Lo que dice la batalla
# ---------------------------------------------------------------------------------------------

func _al_mensaje(texto: String) -> void:
	registro.append(texto)
	registro_completo.append(texto)
	while registro.size() > LINEAS_REGISTRO:
		registro.pop_front()
	etiqueta_registro.text = "\n".join(PackedStringArray(registro))


func _al_texto_flotante(posicion: Vector2, texto: String, color: Color) -> void:
	campo.anadir_texto(posicion, texto, color)


func _al_terminar(victoria: bool) -> void:
	etiqueta_final.text = ("胜利！" if victoria else "失败……") + "\n战斗时间 %.1f 秒" % batalla.tiempo_de_juego
	capa_final.visible = true
	modo = Modo.NORMAL
	panel_mochila.visible = false


# ---------------------------------------------------------------------------------------------
# Ajustes
# ---------------------------------------------------------------------------------------------

func _abrir_ajustes() -> void:
	for clave in deslizadores:
		var deslizador: HSlider = deslizadores[clave][0]
		deslizador.set_value_no_signal(float(batalla.ajustes[clave]))
		_poner_valor(clave)
	capa_ajustes.visible = true
	pausado = true


func _cerrar_ajustes() -> void:
	capa_ajustes.visible = false
	pausado = false


func _al_cambiar_ajuste(valor: float, clave: String) -> void:
	if typeof(Batalla.AJUSTES_INICIALES[clave]) == TYPE_INT:
		batalla.ajustes[clave] = roundi(valor)
	else:
		batalla.ajustes[clave] = valor
	_poner_valor(clave)


func _poner_valor(clave: String) -> void:
	var etiqueta: Label = deslizadores[clave][1]
	var valor = batalla.ajustes[clave]
	if clave == "tiempo":
		etiqueta.text = "×%.2f" % valor
	elif typeof(valor) == TYPE_INT:
		etiqueta.text = str(valor)
	else:
		etiqueta.text = "%.1f" % valor


func _ajustes_por_defecto() -> void:
	batalla.ajustes = Batalla.AJUSTES_INICIALES.duplicate()
	_abrir_ajustes()


func _reiniciar() -> void:
	capa_ajustes.visible = false
	pausado = false
	_empezar()


# ---------------------------------------------------------------------------------------------
# Lo que se ve cada fotograma
# ---------------------------------------------------------------------------------------------

func _actualizar_botones() -> void:
	var sel := _unidad(seleccionado_id)
	var puede := not pausado and batalla.puede_actuar(sel) == ""
	botones_accion[Accion.BASICO].disabled = not puede
	botones_accion[Accion.HABILIDAD_1].disabled = not puede or sel.capas >= N.CAPAS_MAX
	botones_accion[Accion.HABILIDAD_2].disabled = not puede or sel.capas == 0
	botones_accion[Accion.DEFINITIVA].disabled = not puede or sel.energia < N.ENERGIA_MAX
	var resaltado := accion_pendiente if modo == Modo.ELEGIR_OBJETIVO else -1
	for i in botones_accion.size():
		var tipo := "pendiente" if i == resaltado else "normal"
		if estilos_acciones.get(i, "") != tipo:
			estilos_acciones[i] = tipo
			botones_accion[i].add_theme_stylebox_override("normal",
					_caja(AMARILLO if i == resaltado else PAPEL, TINTA, 3 if i == resaltado else 2))
	boton_mochila.text = "背包\n药水 × %d" % batalla.pociones
	boton_pocion.text = "中级恢复药水（生命 +%d）× %d" % [roundi(N.POCION_CURA), batalla.pociones]
	boton_pocion.disabled = not puede or batalla.pociones <= 0 or sel.vida >= sel.vida_max - 0.5
	_actualizar_equipo()


func _actualizar_equipo() -> void:
	var guerreros := _guerreros()
	for i in botones_equipo.size():
		var boton := botones_equipo[i]
		if i >= guerreros.size():
			boton.visible = false
			continue
		boton.visible = true
		var g: Unidad = guerreros[i]
		boton.text = "%s　%d/%d\n%s" % [g.nombre, roundi(g.vida), roundi(g.vida_max), _texto_estado(g)]
		var listo := g.vivo() and g.listo() and batalla.cuenta_atras <= 0.0 and not batalla.terminado
		var elegido := g.id == seleccionado_id
		var tipo := "%s|%s|%s" % [g.vivo(), listo, elegido]
		if estilos_equipo.get(i, "") == tipo:
			continue
		estilos_equipo[i] = tipo
		var fondo := GRIS_MUERTO
		if g.vivo():
			fondo = AMARILLO if listo else PAPEL
		var borde := AZUL if elegido else TINTA
		var grosor := 4 if elegido else 2
		boton.add_theme_stylebox_override("normal", _caja(fondo, borde, grosor))
		boton.add_theme_stylebox_override("hover", _caja(fondo.lightened(0.3), borde, grosor))
		boton.add_theme_stylebox_override("pressed", _caja(fondo, borde, grosor))


func _actualizar_info() -> void:
	var lineas := PackedStringArray()
	var sel := _unidad(seleccionado_id)
	if sel != null:
		lineas.append("【%s】 生命 %d/%d　能量 %d/%d" % [
			sel.nombre, roundi(sel.vida), roundi(sel.vida_max), roundi(sel.energia), roundi(N.ENERGIA_MAX)])
		lineas.append("【增益】%d/%d 层（每层攻击 +%.1f，防御 +%.1f）　无畏 +%d" % [
			sel.capas, N.CAPAS_MAX, sel.ataque_por_capa(), sel.defensa_por_capa(), roundi(sel.bono_definitiva)])
		lineas.append("状态：%s" % _texto_estado(sel))
	else:
		lineas.append("点一个自己的角色")
	lineas.append("时间倍数 ×%.2f　战斗时间 %.1f 秒" % [float(batalla.ajustes["tiempo"]), batalla.tiempo_de_juego])
	lineas.append("点地面 = 移动（也算一次行动）　右键 / Esc = 取消")
	lineas.append("快捷键：1–4 技能　B 背包　Tab 换人")
	etiqueta_info.text = "\n".join(lineas)


func _actualizar_cuenta_atras() -> void:
	if batalla.terminado:
		etiqueta_cuenta.visible = false
	elif batalla.cuenta_atras > 0.0:
		etiqueta_cuenta.visible = true
		etiqueta_cuenta.text = str(ceili(batalla.cuenta_atras))
	else:
		var desde_el_inicio := batalla.tiempo_de_juego / maxf(float(batalla.ajustes["tiempo"]), 0.01)
		etiqueta_cuenta.visible = desde_el_inicio < 0.7
		etiqueta_cuenta.text = "开始！"


func _avisar(texto: String, es_error := true) -> void:
	aviso.text = texto
	aviso.add_theme_color_override("font_color", TINTA_ROJA if es_error else TINTA)
	aviso_restante = 1.8


func _actualizar_aviso(delta: float) -> void:
	if batalla.cuenta_atras > 0.0 and not batalla.terminado:
		aviso.text = "倒计时：先观察战场（可以点自己的角色，看攻击距离和能走多远）"
		aviso.add_theme_color_override("font_color", TINTA)
		aviso.modulate.a = 1.0
		aviso.visible = true
		return
	aviso_restante -= delta
	aviso.visible = aviso_restante > 0.0
	aviso.modulate.a = clampf(aviso_restante / 0.4, 0.0, 1.0)


## `corto`: para las fichas de arriba, donde no cabe más.
func _texto_estado(u: Unidad, corto := false) -> String:
	if not u.vivo():
		return "倒下了"
	if batalla.terminado:
		return ""
	if batalla.cuenta_atras > 0.0:
		return "准备……"
	var texto := ""
	if u.listo():
		texto = "可以行动！" if u.es_jugador() else "出手"
	else:
		texto = ("冷却 %.1f" if corto else "冷却 %.1f 秒") % u.enfriamiento
	if u.moviendose:
		texto += "·走" if corto else " · 走路中"
	if not u.es_jugador():
		var objetivo := _unidad(u.objetivo_id)
		if objetivo != null and objetivo.vivo():
			texto += " →" + objetivo.nombre
	return texto


func _dibujar_hud() -> void:
	var fuente := ThemeDB.fallback_font
	hud.draw_rect(Rect2(0, 0, ANCHO, 100), PAPEL_OSCURO)
	hud.draw_line(Vector2(0, 100), Vector2(ANCHO, 100), TINTA, 2.0)
	var guerreros := _guerreros()
	for i in guerreros.size():
		_dibujar_ficha(guerreros[i], Vector2(8 + (i % 2) * 188, 4 + (i >> 1) * 48), false, fuente)
	var enemigos := _enemigos()
	for i in enemigos.size():
		_dibujar_ficha(enemigos[i], Vector2(ANCHO - 192 - (i % 3) * 188, 4 + floori(i / 3.0) * 48), true, fuente)


## Retrato redondo + nombre + vida + estado. Los enemigos, en espejo (como en el boceto).
func _dibujar_ficha(u: Unidad, origen: Vector2, espejo: bool, fuente: Font) -> void:
	var tinta := TINTA if u.es_jugador() else TINTA_ROJA
	var ancho := 184.0
	if u.id == seleccionado_id:
		hud.draw_rect(Rect2(origen - Vector2(2, 2), Vector2(ancho + 4, 48)), AZUL, false, 2.0)
	var centro := origen + Vector2(ancho - 20.0 if espejo else 20.0, 22)
	hud.draw_circle(centro, 17, Color.WHITE if u.vivo() else GRIS_MUERTO)
	hud.draw_arc(centro, 17, 0.0, TAU, 36, tinta, 2.5)
	hud.draw_string(fuente, centro + Vector2(-17, 7), u.nombre.right(1), HORIZONTAL_ALIGNMENT_CENTER, 34, 18, tinta)
	var x_texto := origen.x + (8.0 if espejo else 44.0)
	var alineacion := HORIZONTAL_ALIGNMENT_RIGHT if espejo else HORIZONTAL_ALIGNMENT_LEFT
	hud.draw_string(fuente, Vector2(x_texto, origen.y + 14),
			"%s  %d/%d" % [u.nombre, roundi(u.vida), roundi(u.vida_max)], alineacion, 132, 13, tinta)
	var barra := Rect2(Vector2(x_texto, origen.y + 19), Vector2(132, 8))
	hud.draw_rect(barra, Color(0, 0, 0, 0.12))
	var fraccion := clampf(u.vida / u.vida_max, 0.0, 1.0)
	var lleno := barra.size.x * fraccion
	var inicio := barra.position + (Vector2(barra.size.x - lleno, 0) if espejo else Vector2.ZERO)
	hud.draw_rect(Rect2(inicio, Vector2(lleno, 8)), Campo.color_vida(fraccion))
	hud.draw_string(fuente, Vector2(x_texto, origen.y + 42), _texto_estado(u, true), alineacion, 132, 12, Color(tinta, 0.8))


func _dibujar_barra(barra: Control) -> void:
	barra.draw_rect(Rect2(Vector2.ZERO, barra.size), PAPEL_OSCURO)
	barra.draw_line(Vector2(0, 1), Vector2(ANCHO, 1), TINTA, 2.0)
	for x in [403.0, 547.0, 945.0]:
		barra.draw_line(Vector2(x, 8), Vector2(x, barra.size.y - 8), Color(TINTA, 0.5), 2.0)


func _capturar() -> void:
	var ruta := ruta_captura
	ruta_captura = ""
	if abrir_al_capturar == "ajustes":
		_abrir_ajustes()
	elif abrir_al_capturar == "mochila":
		panel_mochila.visible = true
	elif abrir_al_capturar == "objetivo":
		_pulsar_accion(Accion.BASICO)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ruta)
	print("CAPTURA ", ruta)
	for linea in registro_completo:
		print("REGISTRO ", linea)
	get_tree().quit()


# ---------------------------------------------------------------------------------------------
# Construir la interfaz
# ---------------------------------------------------------------------------------------------

func _crear_interfaz() -> void:
	hud = Control.new()
	hud.size = Vector2(ANCHO, 100)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_dibujar_hud)
	raiz.add_child(hud)
	etiqueta_registro = _etiqueta(Vector2(388, 4), Vector2(340, 94), 12)
	etiqueta_registro.clip_text = true

	var barra := Control.new()
	barra.position = Vector2(0, ARRIBA_BARRA)
	barra.size = Vector2(ANCHO, ALTO - ARRIBA_BARRA)
	barra.draw.connect(_dibujar_barra.bind(barra))
	raiz.add_child(barra)
	for i in TEXTOS_ACCIONES.size():
		var boton := _boton(TEXTOS_ACCIONES[i], Vector2(14 + (i % 2) * 194, 566 + (i >> 1) * 76), Vector2(186, 68))
		boton.pressed.connect(_pulsar_accion.bind(i))
		botones_accion.append(boton)
	var boton_ajustes := _boton("设置", Vector2(412, 566), Vector2(126, 68))
	boton_ajustes.pressed.connect(_abrir_ajustes)
	boton_mochila = _boton("背包", Vector2(412, 642), Vector2(126, 68))
	boton_mochila.pressed.connect(_pulsar_mochila)
	etiqueta_info = _etiqueta(Vector2(556, 564), Vector2(384, 152), 14)
	for i in 4:
		var boton := _boton("", Vector2(954 + (i % 2) * 161, 566 + (i >> 1) * 76), Vector2(154, 68))
		boton.add_theme_font_size_override("font_size", 14)
		boton.pressed.connect(_pulsar_equipo.bind(i))
		botones_equipo.append(boton)

	panel_mochila = PanelContainer.new()
	panel_mochila.position = Vector2(412, 452)
	var caja_mochila := VBoxContainer.new()
	panel_mochila.add_child(caja_mochila)
	caja_mochila.add_child(_etiqueta_simple("背包（喝药也算一次行动；冷却中的角色不能喝）", 14))
	boton_pocion = _boton_simple("")
	boton_pocion.pressed.connect(_usar_pocion)
	caja_mochila.add_child(boton_pocion)
	panel_mochila.visible = false
	raiz.add_child(panel_mochila)

	etiqueta_cuenta = _etiqueta(RECT_CAMPO.position, RECT_CAMPO.size, 120)
	etiqueta_cuenta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta_cuenta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta_cuenta.add_theme_color_override("font_color", Color(TINTA, 0.85))
	etiqueta_cuenta.add_theme_color_override("font_outline_color", PAPEL)
	etiqueta_cuenta.add_theme_constant_override("outline_size", 14)

	aviso = _etiqueta(Vector2(RECT_CAMPO.position.x, RECT_CAMPO.end.y - 46), Vector2(RECT_CAMPO.size.x, 36), 18)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_color_override("font_outline_color", PAPEL)
	aviso.add_theme_constant_override("outline_size", 8)
	aviso.visible = false

	_crear_ajustes()
	_crear_final()


func _crear_ajustes() -> void:
	capa_ajustes = _velo()
	var panel := PanelContainer.new()
	panel.position = Vector2(300, 22)
	capa_ajustes.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 4)
	panel.add_child(caja)
	caja.add_child(_etiqueta_simple("设置（数字都是临时的，随便调；打开时战斗暂停）", 18))
	caja.add_child(_etiqueta_simple("1 格 = 战场上 1 个方格，战场 24 格宽。伤害、生命、药水用的是游戏现在的数值。", 13))
	var aviso_puesto := false
	for fila in FILAS_AJUSTES:
		var clave: String = fila[0]
		if fila[5] and not aviso_puesto:
			caja.add_child(_etiqueta_simple("—— 下面这些点「重新开始」才生效 ——", 13))
			aviso_puesto = true
		var linea := HBoxContainer.new()
		var nombre := _etiqueta_simple(fila[1], 15)
		nombre.custom_minimum_size = Vector2(270, 0)
		var valor := _etiqueta_simple("", 15)
		valor.custom_minimum_size = Vector2(64, 0)
		var deslizador := HSlider.new()
		deslizador.min_value = fila[2]
		deslizador.max_value = fila[3]
		deslizador.step = fila[4]
		deslizador.custom_minimum_size = Vector2(320, 26)
		deslizador.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		deslizador.focus_mode = Control.FOCUS_NONE
		deslizador.value_changed.connect(_al_cambiar_ajuste.bind(clave))
		linea.add_child(nombre)
		linea.add_child(valor)
		linea.add_child(deslizador)
		caja.add_child(linea)
		deslizadores[clave] = [deslizador, valor]
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 12)
	for datos in [["继续", _cerrar_ajustes], ["重新开始", _reiniciar], ["恢复默认数值", _ajustes_por_defecto]]:
		var boton := _boton_simple(datos[0])
		boton.custom_minimum_size = Vector2(160, 44)
		boton.pressed.connect(datos[1])
		botones.add_child(boton)
	caja.add_child(botones)
	capa_ajustes.visible = false
	raiz.add_child(capa_ajustes)


func _crear_final() -> void:
	capa_final = _velo()
	var panel := PanelContainer.new()
	panel.position = Vector2(470, 240)
	capa_final.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 14)
	panel.add_child(caja)
	etiqueta_final = _etiqueta_simple("", 30)
	etiqueta_final.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta_final.custom_minimum_size = Vector2(300, 0)
	caja.add_child(etiqueta_final)
	var otra := _boton_simple("再来一局")
	otra.custom_minimum_size = Vector2(300, 48)
	otra.pressed.connect(_reiniciar)
	caja.add_child(otra)
	var ajustar := _boton_simple("设置")
	ajustar.custom_minimum_size = Vector2(300, 48)
	ajustar.pressed.connect(_abrir_ajustes)
	caja.add_child(ajustar)
	capa_final.visible = false
	raiz.add_child(capa_final)


# ---------------------------------------------------------------------------------------------
# Piezas
# ---------------------------------------------------------------------------------------------

func _tema() -> Theme:
	var tema := Theme.new()
	tema.set_color("font_color", "Label", TINTA)
	tema.set_font_size("font_size", "Label", 15)
	for nombre in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		tema.set_color(nombre, "Button", TINTA)
	tema.set_color("font_disabled_color", "Button", Color("a3a19b"))
	tema.set_font_size("font_size", "Button", 16)
	tema.set_stylebox("normal", "Button", _caja(PAPEL, TINTA))
	tema.set_stylebox("hover", "Button", _caja(Color("fff8e1"), TINTA))
	tema.set_stylebox("pressed", "Button", _caja(AMARILLO, TINTA))
	tema.set_stylebox("disabled", "Button", _caja(Color("e4e2da"), Color("b5b3ad")))
	tema.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	tema.set_stylebox("panel", "PanelContainer", _caja(PAPEL, TINTA, 2, 16))
	return tema


func _caja(fondo: Color, borde: Color, grosor := 2, margen := 6) -> StyleBoxFlat:
	var caja := StyleBoxFlat.new()
	caja.bg_color = fondo
	caja.border_color = borde
	caja.set_border_width_all(grosor)
	caja.set_corner_radius_all(6)
	caja.set_content_margin_all(margen)
	return caja


func _boton(texto: String, posicion: Vector2, tamano: Vector2) -> Button:
	var boton := _boton_simple(texto)
	boton.position = posicion
	boton.size = tamano
	raiz.add_child(boton)
	return boton


func _boton_simple(texto: String) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.focus_mode = Control.FOCUS_NONE
	return boton


func _etiqueta(posicion: Vector2, tamano: Vector2, tamano_letra: int) -> Label:
	var etiqueta := _etiqueta_simple("", tamano_letra)
	etiqueta.position = posicion
	etiqueta.size = tamano
	raiz.add_child(etiqueta)
	return etiqueta


func _etiqueta_simple(texto: String, tamano_letra: int) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.add_theme_font_size_override("font_size", tamano_letra)
	return etiqueta


func _velo() -> ColorRect:
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.45)
	velo.size = Vector2(ANCHO, ALTO)
	velo.mouse_filter = Control.MOUSE_FILTER_STOP
	return velo


func _unidad(id: int) -> Unidad:
	return batalla.unidad(id)


func _guerreros() -> Array[Unidad]:
	var lista: Array[Unidad] = []
	for u in batalla.unidades:
		if u.es_jugador():
			lista.append(u)
	return lista


func _enemigos() -> Array[Unidad]:
	var lista: Array[Unidad] = []
	for u in batalla.unidades:
		if not u.es_jugador():
			lista.append(u)
	return lista


func _primer_guerrero_listo() -> Unidad:
	for u in batalla.unidades:
		if u.es_jugador() and u.vivo() and u.listo():
			return u
	return null


func _primer_guerrero_vivo() -> Unidad:
	for u in batalla.unidades:
		if u.es_jugador() and u.vivo():
			return u
	return null

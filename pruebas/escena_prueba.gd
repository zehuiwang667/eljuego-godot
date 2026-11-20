extends Control
## Escena de prueba (fea a propósito): un combate de una de las clases ya portadas contra enemigos
## generados con las reglas del original, para comprobar a mano que la lógica funciona.
## Aquí no hay ninguna regla del juego: todo lo que se ve sale de Combate por señales.
##
## Lo único «de juego» que hace esta escena es montar el encuentro como lo hacen los eventos del
## original (普通战斗(), 精英怪(), 头目…), que se portarán en una fase posterior.
##
## La clase se elige arriba (cambiarla empieza con un jugador nuevo). El nivel de IA del enemigo,
## también: «automática» hace lo que los eventos del original (sorteo según el piso; el jefe final,
## siempre 最终头目智能等级) y un nivel fijo vale también para el enemigo que ya está en pantalla,
## como /iq en la consola del original.
##
## Para revisarla sin abrirla a mano (juega unas acciones, guarda una imagen, escribe el registro
## por la salida y se cierra):
##     Godot --path . -- --captura=C:/ruta/imagen.png [--semilla=7] [--idioma=zh] [--acciones=2,2,1,3]
##             [--piso=8] [--nivel-ia=5] [--contramedidas] [--clase=1]
## (--clase: la posición en CLASES_PORTADAS, 0 Guerrero, 1 Tanque, 2 Asesino, 3 荆棘盾兵, o el nombre
## original de la clase.) Una clase avanzada empieza como su clase original tras el 转职 (Jugador.crear()).

const CAPITULO := 0  ## Los enemigos de prueba salen del primer capítulo.
## Posición de la pasiva pre-avanzada (en las avanzadas, la avanzada) en las descripciones.
const POSICION_PRE_AVANZADA := 6
const COLOR_NOTA := "#888888"
## Las clases que ya tienen su ClaseJugador (dadas de alta en el Registro).
const CLASES_PORTADAS: Array[String] = [Jugador.CLASE_GUERRERO, Jugador.CLASE_TANQUE, Jugador.CLASE_ASESINO,
		Jugador.CLASE_ESCUDERO_ESPINAS]

const NOMBRE_IDIOMA := {"zh": "中文", "es": "Español", "en": "English"}
## Textos propios de esta escena (no son textos del juego).
const TEXTOS := {
	"clase": {"zh": "职业", "es": "Clase", "en": "Class"},
	"piso": {"zh": "层数", "es": "Piso", "en": "Floor"},
	"tipo": {"zh": "敌人", "es": "Enemigo", "en": "Enemy"},
	"nuevo_combate": {"zh": "新的战斗", "es": "Nuevo combate", "en": "New fight"},
	"nuevo_jugador": {"zh": "重置玩家", "es": "Reiniciar jugador", "en": "Reset player"},
	"nivel": {"zh": "所有技能的等级", "es": "Nivel de todas las habilidades", "en": "Level of every skill"},
	"nivel_corto": {"zh": "等级%d", "es": "nivel %d", "en": "level %d"},
	"ronda": {"zh": "—— 第%d回合 ——", "es": "—— Ronda %d ——", "en": "—— Round %d ——"},
	"ia": {"zh": "敌人智能", "es": "IA enemiga", "en": "Enemy AI"},
	"ia_automatica": {"zh": "自动", "es": "automática", "en": "auto"},
	"ver_contramedidas": {"zh": "显示对策（等级5）", "es": "Ver contramedidas (nivel 5)", "en": "Show counters (level 5)"},
	"aviso_descripciones": {
		"zh": "技能说明来自 descripciones_habilidades.json（按被动已解锁、等级相同来写的）。",
		"es": "Descripciones de descripciones_habilidades.json (escritas suponiendo las pasivas desbloqueadas y al mismo nivel).",
		"en": "Descriptions from descripciones_habilidades.json (written assuming passives unlocked and at the same level).",
	},
}

var _azar := Azar.new()
var _jugador: Jugador
var _combate: Combate
var _registro: Array[Dictionary] = []
var _tipos: Array[String] = []
var _refresco_pendiente: bool = false
var _ruta_captura: String = ""
var _acciones_captura: Array[int] = [Combate.Accion.HABILIDAD_1, Combate.Accion.HABILIDAD_1, Combate.Accion.BASICO, Combate.Accion.HABILIDAD_2]
## Lo que piden los argumentos --piso, --nivel-ia (0 = IA automática), --contramedidas y --clase.
var _piso_inicial: int = 0
var _nivel_ia_inicial: int = 0
var _contramedidas_inicial: bool = false
var _clase_inicial: int = 0

var _etiqueta_clase: Label
var _clase: OptionButton  ## Posiciones de CLASES_PORTADAS.
var _etiqueta_piso: Label
var _piso: SpinBox
var _etiqueta_tipo: Label
var _tipo: OptionButton
var _etiqueta_ia: Label
var _nivel_ia: OptionButton  ## Posición 0 = automática; posiciones 1–5 = ese nivel.
var _ver_contramedidas: CheckBox
var _boton_combate: Button
var _boton_jugador: Button
var _etiqueta_nivel: Label
var _nivel: SpinBox
var _pasiva_1: CheckBox
var _pasiva_2: CheckBox
var _pre_avanzada: CheckBox
var _botones_accion: Array[Button] = []
var _vista_registro: RichTextLabel
var _estado_jugador: RichTextLabel
var _estado_enemigo: RichTextLabel
var _descripciones: RichTextLabel


func _ready() -> void:
	Idioma.actual = Idioma.ES
	_leer_argumentos()
	_construir_interfaz()
	Idioma.idioma_cambiado.connect(_al_cambiar_idioma)
	_nuevo_jugador()
	if not _ruta_captura.is_empty():
		_capturar.call_deferred()


# ---------------------------------------------------------------------------------------------
# Partida de prueba
# ---------------------------------------------------------------------------------------------

func _nuevo_jugador() -> void:
	_jugador = Jugador.crear(_clase_elegida())
	_aplicar_ajustes()
	_nuevo_combate()


func _clase_elegida() -> String:
	return CLASES_PORTADAS[maxi(_clase.selected, 0)]


func _nuevo_combate() -> void:
	if _jugador.vida <= 0.0:
		_jugador = Jugador.crear(_clase_elegida())
		_aplicar_ajustes()
	# Un Combate nuevo cada vez: así se puede abandonar a medias el anterior.
	_combate = Combate.new(_jugador, _azar)
	_combate.mensaje.connect(_al_mensaje)
	_combate.turno_jugador_iniciado.connect(_al_empezar_ronda)
	_combate.vida_cambiada.connect(_al_cambiar_algo.unbind(3))
	_combate.escudo_cambiado.connect(_al_cambiar_algo.unbind(2))
	_combate.energia_cambiada.connect(_al_cambiar_algo.unbind(3))
	_combate.estado_cambiado.connect(_al_cambiar_algo)
	_combate.combate_terminado.connect(_al_cambiar_algo.unbind(1))
	_combate.contramedida_ia.connect(_al_avisar_contramedida)
	_registro.clear()
	var enemigo := _crear_enemigo()
	_combate.empezar(enemigo, _nivel_ia_para(enemigo))
	_refrescar_todo()


## Nivel de IA que se le fija al enemigo (el parámetro 智能等级 de 战斗事件()); 0 = el que le tocó
## en el sorteo. En «automática» el jefe final piensa siempre con 最终头目智能等级, como en
## 最终头目事件().
func _nivel_ia_para(enemigo: Enemigo) -> int:
	if _nivel_ia.selected > 0:
		return _nivel_ia.selected
	if enemigo.tipo == Enemigo.TIPO_JEFE_FINAL:
		return Datos.entero(Datos.S_RUTAS, "最终头目智能等级")
	return 0


## Monta el enemigo como los eventos del original: nombre, % de mejora y tipo.
func _crear_enemigo() -> Enemigo:
	var piso := roundi(_piso.value)
	var tipo := _tipos[_tipo.selected]
	var monstruos: Array = Datos.lista(Datos.S_CAPITULOS, "章节小怪")[CAPITULO]
	var jefes: Array = Datos.lista(Datos.S_CAPITULOS, "章节头目")[CAPITULO]
	var mejora_jefe_min := Datos.entero(Datos.S_EVENTOS, "头目数值提升最少")
	var mejora_jefe_max := Datos.entero(Datos.S_EVENTOS, "头目数值提升最多")
	var nombre: String = ""
	var mejora := 0
	match tipo:
		Enemigo.TIPO_NORMAL:  # 普通战斗()
			nombre = _azar.elegir(monstruos)
		Enemigo.TIPO_ELITE:  # 精英怪()
			mejora = _azar.entero(Datos.entero(Datos.S_EVENTOS, "精英数值提升最少"), Datos.entero(Datos.S_EVENTOS, "精英数值提升最多"))
			nombre = Enemigo.PREFIJO_ELITE + str(_azar.elegir(monstruos))
		Enemigo.TIPO_JEFE:  # 头目: los jefes del capítulo se turnan según el piso (本层头目名字())
			mejora = _azar.entero(mejora_jefe_min, mejora_jefe_max)
			nombre = jefes[(piso - Datos.entero(Datos.S_EVENTOS, "第一层")) % jefes.size()]
		Enemigo.TIPO_JEFE_FINAL:  # 终章头目
			mejora = _azar.entero(mejora_jefe_min, mejora_jefe_max) + roundi(Datos.lista(Datos.S_CAPITULOS, "章节最终头目额外提升")[CAPITULO])
			nombre = Datos.lista(Datos.S_CAPITULOS, "章节最终头目")[CAPITULO]
	return Enemigo.generar(_azar, piso, nombre, mejora, tipo)


## Pasa al jugador los ajustes de prueba (nivel de las habilidades y pasivas).
func _aplicar_ajustes() -> void:
	if _jugador == null:
		return
	for ranura in _jugador.niveles.size():
		_jugador.niveles[ranura] = roundi(_nivel.value)
	_jugador.pasiva_1_desbloqueada = _pasiva_1.button_pressed
	_jugador.pasiva_2_desbloqueada = _pasiva_2.button_pressed
	_jugador.pre_avanzada_desbloqueada = _pre_avanzada.button_pressed
	_jugador.actualizar_habilidades()
	_jugador.actualizar_stats_finales()
	_al_cambiar_algo()


# ---------------------------------------------------------------------------------------------
# Señales del combate
# ---------------------------------------------------------------------------------------------

func _al_mensaje(texto: Dictionary) -> void:
	_registro.append(texto)
	_al_cambiar_algo()


func _al_empezar_ronda(numero: int) -> void:
	var plantilla: Dictionary = TEXTOS["ronda"]
	_registro.append(Idioma.tres(plantilla["zh"] % numero, plantilla["es"] % numero, plantilla["en"] % numero))
	_al_cambiar_algo()


## Cualquier cambio pide un refresco; se hace una sola vez al final del fotograma.
func _al_cambiar_algo() -> void:
	if _refresco_pendiente:
		return
	_refresco_pendiente = true
	_refrescar_todo.call_deferred()


func _al_cambiar_idioma(_codigo: String) -> void:
	_refrescar_todo()


func _al_pulsar_accion(accion: int) -> void:
	if _combate != null:
		_combate.accion_jugador(accion)


## Como /iq en la consola del original: un nivel fijo vale también para el enemigo de ahora;
## «automática» solo cuenta para los siguientes.
func _al_elegir_nivel_ia(posicion: int) -> void:
	if posicion > 0 and _combate != null and _combate.enemigo != null:
		_combate.enemigo.nivel_ia = posicion
	_al_cambiar_algo()


## Aviso de depuración de la IA de nivel 5 (por qué cambió su jugada). No es del registro del
## jugador: solo se enseña, en gris, con la casilla marcada.
func _al_avisar_contramedida(texto: Dictionary) -> void:
	if not _ver_contramedidas.button_pressed:
		return
	var nota := {}
	for codigo in Idioma.CODIGOS:
		nota[codigo] = "[color=%s]%s[/color]" % [COLOR_NOTA, texto[codigo]]
	_registro.append(nota)
	_al_cambiar_algo()


# ---------------------------------------------------------------------------------------------
# Lo que se ve
# ---------------------------------------------------------------------------------------------

func _refrescar_todo() -> void:
	_refresco_pendiente = false
	_etiqueta_clase.text = _t("clase")
	for i in CLASES_PORTADAS.size():
		_clase.set_item_text(i, Idioma.nombre(CLASES_PORTADAS[i]))
	_etiqueta_piso.text = _t("piso")
	_etiqueta_tipo.text = _t("tipo")
	_boton_combate.text = _t("nuevo_combate")
	_boton_jugador.text = _t("nuevo_jugador")
	_etiqueta_nivel.text = _t("nivel")
	_etiqueta_ia.text = _t("ia")
	_nivel_ia.set_item_text(0, _t("ia_automatica"))
	_ver_contramedidas.text = _t("ver_contramedidas")
	for i in _tipos.size():
		_tipo.set_item_text(i, Idioma.nombre(_tipos[i]))
	if _jugador == null or _combate == null or _combate.enemigo == null:
		return
	_pasiva_1.text = _nombre_ranura(Jugador.Ranura.PASIVA_1)
	_pasiva_2.text = _nombre_ranura(Jugador.Ranura.PASIVA_2)
	_pre_avanzada.text = Idioma.nombre("准进阶被动")
	_estado_jugador.text = Idioma.elegir(TextoEstado.jugador(_combate.duelo)).strip_edges()
	_estado_enemigo.text = Idioma.elegir(TextoEstado.enemigo(_combate.duelo)).strip_edges()
	var es_su_turno := _combate.fase == Combate.Fase.TURNO_JUGADOR
	for i in _botones_accion.size():
		# 行动文字(): «[tecla] nombre de la habilidad».
		_botones_accion[i].text = "[%d] %s" % [i + 1, Idioma.nombre(_jugador.nombre_habilidad(i))]
		_botones_accion[i].disabled = not es_su_turno
	_descripciones.text = _texto_descripciones()
	var lineas := PackedStringArray()
	for texto in _registro:
		lineas.append(Idioma.elegir(texto))
	_vista_registro.text = "\n".join(lineas)


## 技能槽文字(): «ranura【nombre】».
func _nombre_ranura(ranura: int) -> String:
	var de_la_ranura: String = Datos.lista(Datos.S_GENERAL, "技能槽名字")[ranura]
	return "%s【%s】" % [Idioma.nombre(de_la_ranura), Idioma.nombre(_jugador.nombre_habilidad(ranura))]


func _texto_descripciones() -> String:
	var lineas := PackedStringArray()
	for posicion in POSICION_PRE_AVANZADA + 1:
		var titulo := ""
		var nivel := 0
		if posicion <= Jugador.Ranura.DEFINITIVA:
			titulo = "[lb]%d] %s" % [posicion + 1, Idioma.nombre(_jugador.nombre_habilidad(posicion))]
			nivel = _jugador.niveles[posicion]
		elif posicion == Jugador.Ranura.PASIVA_1 or posicion == Jugador.Ranura.PASIVA_2:
			var desbloqueada := _jugador.pasiva_1_desbloqueada if posicion == Jugador.Ranura.PASIVA_1 else _jugador.pasiva_2_desbloqueada
			if not desbloqueada:
				continue
			titulo = _nombre_ranura(posicion)
			nivel = _jugador.niveles[posicion]
		elif Jugador.clase_original(_jugador.clase) != _jugador.clase:
			# En una avanzada es la pasiva avanzada, que siempre está activa.
			titulo = Idioma.nombre("进阶被动")
		else:
			if not _jugador.pre_avanzada_desbloqueada:
				continue
			titulo = Idioma.nombre("准进阶被动")
		var descripcion := Idioma.elegir(Idioma.descripcion_habilidad(_jugador.clase, nivel, posicion))
		if posicion == POSICION_PRE_AVANZADA:
			lineas.append("%s: %s" % [titulo, descripcion])
		else:
			lineas.append("%s (%s): %s" % [titulo, _t("nivel_corto") % nivel, descripcion])
	lineas.append("[color=%s]%s[/color]" % [COLOR_NOTA, _t("aviso_descripciones")])
	return "\n".join(lineas)


func _t(clave: String) -> String:
	return TEXTOS[clave][Idioma.actual]


# ---------------------------------------------------------------------------------------------
# Construcción de la interfaz (todo por código: la escena solo tiene este nodo)
#
#   ajustes (idioma, clase, piso, enemigo, IA enemiga, nuevo combate, reiniciar)
#   ajustes de prueba (nivel, pasivas)
#   [1] [2] [3] [4]
#   registro del combate  |  estado del jugador, estado del enemigo, descripciones (con scroll)
# ---------------------------------------------------------------------------------------------

func _construir_interfaz() -> void:
	var margen := MarginContainer.new()
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado: String in ["left", "top", "right", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 10)
	add_child(margen)
	var columna := VBoxContainer.new()
	margen.add_child(columna)

	var fila_ajustes := HFlowContainer.new()
	columna.add_child(fila_ajustes)
	for codigo in Idioma.CODIGOS:
		var boton_idioma := Button.new()
		boton_idioma.text = NOMBRE_IDIOMA[codigo]
		boton_idioma.pressed.connect(func() -> void: Idioma.actual = codigo)
		fila_ajustes.add_child(boton_idioma)
	fila_ajustes.add_child(VSeparator.new())
	_etiqueta_clase = Label.new()
	fila_ajustes.add_child(_etiqueta_clase)
	_clase = OptionButton.new()
	for clase in CLASES_PORTADAS:
		_clase.add_item(clase)
	_clase.select(_clase_inicial)
	_clase.item_selected.connect(_nuevo_jugador.unbind(1))
	fila_ajustes.add_child(_clase)
	_etiqueta_piso = Label.new()
	fila_ajustes.add_child(_etiqueta_piso)
	_piso = SpinBox.new()
	_piso.min_value = Datos.num(Datos.S_EVENTOS, "第一层")
	_piso.max_value = Datos.num(Datos.S_EVENTOS, "最后一层")
	_piso.value = _piso_inicial
	fila_ajustes.add_child(_piso)
	_etiqueta_tipo = Label.new()
	fila_ajustes.add_child(_etiqueta_tipo)
	_tipo = OptionButton.new()
	_tipos.assign(Datos.lista(Datos.S_HABILIDADES_ENEMIGO, "敌人种类列表"))
	for tipo in _tipos:
		_tipo.add_item(tipo)
	fila_ajustes.add_child(_tipo)
	_etiqueta_ia = Label.new()
	fila_ajustes.add_child(_etiqueta_ia)
	_nivel_ia = OptionButton.new()
	_nivel_ia.add_item("")
	for nivel in range(Enemigo.NIVEL_IA_MINIMO, Enemigo.NIVEL_IA_MAXIMO + 1):
		_nivel_ia.add_item(str(nivel))
	_nivel_ia.select(_nivel_ia_inicial)
	_nivel_ia.item_selected.connect(_al_elegir_nivel_ia)
	fila_ajustes.add_child(_nivel_ia)
	_ver_contramedidas = CheckBox.new()
	# De entrada, como el interruptor del original (敌人智能_显示对策: apagado).
	_ver_contramedidas.button_pressed = _contramedidas_inicial or Datos.booleano(Datos.S_IA, "敌人智能_显示对策")
	fila_ajustes.add_child(_ver_contramedidas)
	_boton_combate = Button.new()
	_boton_combate.pressed.connect(_nuevo_combate)
	fila_ajustes.add_child(_boton_combate)
	_boton_jugador = Button.new()
	_boton_jugador.pressed.connect(_nuevo_jugador)
	fila_ajustes.add_child(_boton_jugador)

	var fila_pasivas := HFlowContainer.new()
	columna.add_child(fila_pasivas)
	_etiqueta_nivel = Label.new()
	fila_pasivas.add_child(_etiqueta_nivel)
	_nivel = SpinBox.new()
	# Todas las clases tienen los mismos niveles (等级表_X con las mismas filas).
	_nivel.max_value = Datos.lista(Datos.S_GENERAL, "等级表_" + Jugador.CLASE_GUERRERO).size() - 1
	_nivel.value_changed.connect(_aplicar_ajustes.unbind(1))
	fila_pasivas.add_child(_nivel)
	_pasiva_1 = _crear_casilla(fila_pasivas)
	_pasiva_2 = _crear_casilla(fila_pasivas)
	_pre_avanzada = _crear_casilla(fila_pasivas)

	var fila_acciones := HBoxContainer.new()
	columna.add_child(fila_acciones)
	for accion: int in [Combate.Accion.BASICO, Combate.Accion.HABILIDAD_1, Combate.Accion.HABILIDAD_2, Combate.Accion.DEFINITIVA]:
		var boton_accion := Button.new()
		boton_accion.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boton_accion.clip_text = true
		boton_accion.pressed.connect(_al_pulsar_accion.bind(accion))
		fila_acciones.add_child(boton_accion)
		_botones_accion.append(boton_accion)
	columna.add_child(HSeparator.new())

	var cuerpo := HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.add_child(cuerpo)
	_vista_registro = _crear_texto(cuerpo, false)
	_vista_registro.scroll_following = true
	cuerpo.add_child(VSeparator.new())
	var panel := ScrollContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.25
	panel.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cuerpo.add_child(panel)
	var columna_panel := VBoxContainer.new()
	columna_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(columna_panel)
	_estado_jugador = _crear_texto(columna_panel, true)
	columna_panel.add_child(HSeparator.new())
	_estado_enemigo = _crear_texto(columna_panel, true)
	columna_panel.add_child(HSeparator.new())
	_descripciones = _crear_texto(columna_panel, true)


func _crear_casilla(padre: Control) -> CheckBox:
	var casilla := CheckBox.new()
	casilla.toggled.connect(_aplicar_ajustes.unbind(1))
	padre.add_child(casilla)
	return casilla


func _crear_texto(padre: Control, ajustar_al_contenido: bool) -> RichTextLabel:
	var texto := RichTextLabel.new()
	texto.bbcode_enabled = true
	texto.fit_content = ajustar_al_contenido
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.selection_enabled = true
	padre.add_child(texto)
	return texto


# ---------------------------------------------------------------------------------------------
# Captura automática
# ---------------------------------------------------------------------------------------------

func _leer_argumentos() -> void:
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--captura="):
			_ruta_captura = argumento.trim_prefix("--captura=")
		elif argumento.begins_with("--semilla="):
			_azar = Azar.new(argumento.trim_prefix("--semilla=").to_int())
		elif argumento.begins_with("--idioma="):
			Idioma.actual = argumento.trim_prefix("--idioma=")
		elif argumento.begins_with("--piso="):
			_piso_inicial = argumento.trim_prefix("--piso=").to_int()
		elif argumento.begins_with("--nivel-ia="):
			_nivel_ia_inicial = clampi(argumento.trim_prefix("--nivel-ia=").to_int(), 0, Enemigo.NIVEL_IA_MAXIMO)
		elif argumento == "--contramedidas":
			_contramedidas_inicial = true
		elif argumento.begins_with("--clase="):
			var clase := argumento.trim_prefix("--clase=")
			_clase_inicial = CLASES_PORTADAS.find(clase)
			if _clase_inicial == -1:
				_clase_inicial = clampi(clase.to_int(), 0, CLASES_PORTADAS.size() - 1)
		elif argumento.begins_with("--acciones="):
			_acciones_captura.clear()
			for accion in argumento.trim_prefix("--acciones=").split(",", false):
				_acciones_captura.append(accion.to_int())


func _capturar() -> void:
	_pasiva_1.button_pressed = true
	_nivel.value = 1
	for accion in _acciones_captura:
		_combate.accion_jugador(accion)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var error := get_viewport().get_texture().get_image().save_png(_ruta_captura)
	for texto in _registro:
		print("REGISTRO  " + Idioma.elegir(texto))
	print("Captura guardada en %s (%s)" % [_ruta_captura, error_string(error)])
	get_tree().quit(0 if error == OK else 1)

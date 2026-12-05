extends Control
## Escena de prueba (fea a propósito) del combate en tiempo real: un equipo de 1 a 4 personajes de las
## clases portadas (las diez del Registro) contra los enemigos de un encuentro del
## original, en la rejilla de 8 × 6 dibujada. Aquí se puede repetir clase para probar; en el juego irá uno
## por linaje (respuesta E2; se aplicará al elegir el equipo, fase 13). No hay ninguna regla del juego: todo
## sale de CombateATB (por señales y preguntándole) y de Encuentros.
##
## Cómo se juega (DISENO_ATB.md, «Cómo se juega»):
##   · Antes de empezar: la clase de cada uno de los 4 puestos (el primero, siempre; los demás, o nadie), cuál
##     es el líder y si tiene el efecto de líder desbloqueado (en el juego aún no se puede desbloquear); se
##     aplica con «Nuevo combate». Clic en una casilla de la
##     columna de la izquierda para poner al siguiente personaje; clic en uno ya puesto para elegirlo y
##     otro en una casilla libre para cambiarlo de sitio. «Empezar» pone donde haya hueco a los que falten
##     y empieza la cuenta atrás de 3 s.
##   · Clic en un personaje para ver sus botones. Una habilidad sobre sí mismo sale en el acto; una
##     contra un enemigo espera a que se haga clic en un enemigo (los que están al alcance salen
##     marcados); una que va a un compañero (el 技能1 del 商人), a que se haga clic en un compañero o en él
##     mismo (también marcados). «Mover» espera a que se haga clic en una casilla marcada. Clic derecho: cancelar.
##   · La bolsa de oro del equipo sale arriba del estado; cuando cae un compañero y el líder lo puede revivir (el
##     efecto de líder del 商人), sale un botón con lo que cuesta y los segundos que quedan.
##   · El tiempo corre mientras se elige; el multiplicador cambia lo deprisa que corre.
##   · El líder lleva ★. Cada enemigo tiene una raya hasta el personaje al que va; en su estado, el % de
##     odio de cada personaje (lo probable que sea que lo elija la próxima vez que actúe). Con equipo, cada
##     línea del registro dice de qué personaje habla.
##   · Modo desarrollador («Ver depuración» o --depuracion): el registro enseña también los avisos de depuración
##     (CombateATB.depuracion: hoy, lo que cura el robo de vida del 狂战士), marcados. El juego no los enseña nunca
##     (decisión del usuario del 2026-11-23).
##
## Para revisarla sin abrirla a mano:
##     Godot --path . -- --captura=C:/ruta/imagen.png [--segundos=12] [--semilla=7] [--idioma=zh]
##             [--capitulo=第一章] [--piso=3] [--tipo=2] [--nivel=1] [--multiplicador=1]
##             [--clases=坦克,刺客,荆棘盾兵,战士] [--equipo=3] [--lider=1] [--efecto-lider] [--filas=1,2,4]
##             [--depuracion] [--energia=100] [--monedas=200] [--pasivas]
##     Godot --headless --path . -- --auto [lo mismo]
## --captura juega sola (el jugador automático de las pruebas, PilotoATB, que juega cualquier clase) los
## segundos de juego que diga --segundos, guarda la imagen, escribe el registro por la salida (líneas
## REGISTRO) y se cierra. --auto juega sola hasta el final: sin pantalla, de golpe; con pantalla, a la
## velocidad del reloj. --tipo: 0 normal, 1 élite, 2 jefe, 3 jefe improvisado (Encuentros.Tipo). --clases:
## la clase de cada puesto, por su nombre original o su posición en el Registro (0 战士, 1 坦克, 2 刺客,
## 3 荆棘盾兵, 4 前线装甲, 5 狂战士, 6 重装骑士, 7 虎杖悠仁 = gagagugu, 8 拳脚武师, 9 商人). --equipo=N: N 战士 (lo de la fase 8;
## --clases manda). --lider: cuál es el líder
## (1–4; 0 = ninguno; de entrada, el 1). --efecto-lider: el líder tiene su efecto desbloqueado. --filas: la fila de
## cada personaje en la columna de la izquierda (--fila, la del primero); si no, las del medio. --depuracion: el
## modo desarrollador (los avisos de depuración en el registro, también en las líneas REGISTRO). --energia: la
## energía con la que empieza cada personaje (de entrada, 0; sirve para probar las definitivas). --monedas: la bolsa del
## equipo al empezar (de entrada, la suma de las monedas de los personajes). --pasivas: todos con las pasivas 1 y 2
## desbloqueadas y, el 商人, con su 进阶 comprado.

const TAM_CASILLA := 64
const MARGEN_TABLERO := 8
const COLOR_CASILLA := Color(0.16, 0.17, 0.2)
const COLOR_BORDE := Color(0.32, 0.34, 0.4)
const COLOR_PERSONAJE := Color(0.2, 0.45, 0.85)
const COLOR_ENEMIGO := Color(0.75, 0.25, 0.25)
const COLOR_MARCA := Color(1.0, 0.85, 0.2, 0.35)
const COLOR_ALCANCE := Color(1.0, 0.6, 0.1)
const COLOR_ELEGIDO := Color(1, 1, 1)
const COLOR_LIDER := Color(1.0, 0.82, 0.25)
const COLOR_OBJETIVO := Color(1.0, 0.35, 0.35, 0.55)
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
## Dónde se pone a cada personaje si no se dice otra cosa: las filas del medio primero.
const FILAS_POR_DEFECTO: Array[int] = [2, 3, 1, 4, 0, 5]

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
	"equipo": {"zh": "队伍", "es": "Equipo", "en": "Team"},
	"lider": {"zh": "队长", "es": "Líder", "en": "Leader"},
	"ninguno": {"zh": "无", "es": "ninguno", "en": "none"},
	"efecto_lider": {"zh": "队长效果已解锁", "es": "Efecto de líder desbloqueado", "en": "Leader effect unlocked"},
	"ver_depuracion": {"zh": "显示调试信息", "es": "Ver depuración", "en": "Show debug info"},
	"marca_depuracion": {"zh": "[调试]", "es": "[depuración]", "en": "[debug]"},
	"nuevo": {"zh": "新的战斗", "es": "Nuevo combate", "en": "New fight"},
	"empezar": {"zh": "开始", "es": "Empezar", "en": "Start"},
	"multiplicador": {"zh": "时间倍率", "es": "Velocidad del tiempo", "en": "Time speed"},
	"mover": {"zh": "移动", "es": "Mover", "en": "Move"},
	"colocar": {"zh": "点左边一列的格子放下一个角色（点已经放好的角色可以换位置），然后按「开始」。", "es": "Haz clic en una casilla de la columna de la izquierda para poner al siguiente personaje (clic en uno ya puesto para cambiarlo de sitio) y pulsa «Empezar».", "en": "Click a square in the leftmost column to place the next character (click a placed one to move it), then press «Start»."},
	"cuenta_atras": {"zh": "倒计时：%d", "es": "Cuenta atrás: %d", "en": "Countdown: %d"},
	"reloj": {"zh": "时间：%.1f 秒", "es": "Tiempo: %.1f s", "en": "Time: %.1f s"},
	"reloj_lento": {"zh": "（时间变慢 ×%s）", "es": " (tiempo lento ×%s)", "en": " (slow time ×%s)"},
	"elige_enemigo": {"zh": "点一个敌人（标出来的在攻击距离内）", "es": "Haz clic en un enemigo (los marcados están a tu alcance)", "en": "Click an enemy (the marked ones are in range)"},
	"elige_casilla": {"zh": "点一个标出来的格子", "es": "Haz clic en una casilla marcada", "en": "Click a marked square"},
	"elige_companero": {"zh": "点一个队友或者自己（标出来的在攻击距离内）", "es": "Haz clic en un compañero o en ti (los marcados están a tu alcance)", "en": "Click an ally or yourself (the marked ones are in range)"},
	"bolsa": {"zh": "金币：%dG", "es": "Bolsa: %d G", "en": "Purse: %d G"},
	"revivir": {"zh": "复活%s（%dG，还剩%s秒）", "es": "Revivir a %s (%d G, quedan %s s)", "en": "Revive %s (%d G, %s s left)"},
	"aturdido": {"zh": "眩晕 %.1f 秒", "es": "aturdido %.1f s", "en": "stunned %.1f s"},
	"listo": {"zh": "可以行动", "es": "listo", "en": "ready"},
	"enfriamiento": {"zh": "冷却 %.1f 秒", "es": "enfriamiento %.1f s", "en": "cooldown %.1f s"},
	"vida": {"zh": "生命", "es": "vida", "en": "HP"},
	"energia": {"zh": "能量", "es": "energía", "en": "energy"},
	"velocidad": {"zh": "速度", "es": "velocidad", "en": "speed"},
	"movimiento": {"zh": "移动距离", "es": "movimiento", "en": "movement"},
	"va_a_por": {"zh": "目标", "es": "va a por", "en": "target"},
	"odio": {"zh": "嘲讽", "es": "odio", "en": "aggro"},
	"victoria": {"zh": "—— 赢了 ——", "es": "—— Victoria ——", "en": "—— Victory ——"},
	"derrota": {"zh": "—— 输了 ——", "es": "—— Derrota ——", "en": "—— Defeat ——"},
}

var _azar: Azar
var _semilla: int = -1
var _combate: CombateATB
var _piloto: PilotoATB
## Las líneas del registro: {texto: {zh, es, en}, personaje: Unidad o null}; las de depuración llevan además
## depuracion: true (solo se enseñan en modo desarrollador).
var _registro: Array[Dictionary] = []
## Cuántas líneas del registro y en qué idioma hay ya en pantalla: así no se rehace cada fotograma.
var _lineas_mostradas: int = -1
var _idioma_mostrado: String = ""
## El personaje elegido con un clic (null = ninguno) y lo que espera un segundo clic. En la colocación,
## el que se va a cambiar de sitio.
var _elegido: Unidad
var _pendiente: int = NINGUNA

# Lo que piden los argumentos.
var _ruta_captura: String = ""
var _auto: bool = false
var _segundos_captura: float = 12.0
var _capitulo_inicial: String = ""
var _piso_inicial: int = -1
var _tipo_inicial: int = Encuentros.Tipo.NORMAL
var _filas_iniciales: Array[int] = []
var _nivel_inicial: int = 0
var _multiplicador_inicial: float = -1.0
## La clase de cada puesto que piden --clases o --equipo (de entrada, un 战士).
var _clases_iniciales: Array[String] = [Jugador.CLASE_GUERRERO]
var _lider_inicial: int = 1
var _efecto_lider_inicial: bool = false
var _depuracion_inicial: bool = false
## La energía con la que empieza cada personaje (--energia).
var _energia_inicial: float = 0.0
## --monedas (−1 = la suma de las monedas de los personajes) y --pasivas.
var _monedas_inicial: int = -1
var _pasivas_inicial: bool = false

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
var _etiqueta_equipo: Label
## La clase de cada puesto del equipo: el primero, una de las del Registro; los demás, «—» (nadie) o una.
var _puestos: Array[OptionButton] = []
var _etiqueta_lider: Label
var _lider: OptionButton
var _efecto_lider: CheckBox
## El modo desarrollador: si el registro enseña también los avisos de depuración.
var _ver_depuracion: CheckBox
var _boton_nuevo: Button
var _boton_empezar: Button
var _etiqueta_multiplicador: Label
var _multiplicador: OptionButton
var _reloj: Label
var _aviso: Label
var _tablero: Control
var _botones: Array[Button] = []  ## Las cuatro acciones (Duelo.Accion) y «Mover», en ese orden.
var _fila_botones: HBoxContainer
## Un botón por cada compañero caído al que se puede revivir (CombateATB.revivibles()).
var _fila_revivir: HFlowContainer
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
	_combate.depuracion.connect(_al_depurar)
	_combate.combate_terminado.connect(_al_terminar)
	_combate.unidad_caida.connect(_al_caer)
	_registro.clear()
	_lineas_mostradas = -1
	_elegido = null
	_pendiente = NINGUNA
	for puesto in _puestos.size():
		var clase := _clase_del_puesto(puesto)
		if clase.is_empty():
			continue
		var jugador := Jugador.crear(clase)
		for ranura in jugador.niveles.size():
			jugador.niveles[ranura] = roundi(_nivel.value)
		jugador.actualizar_habilidades()
		jugador.actualizar_stats_finales()
		jugador.energia = _energia_inicial
		if _pasivas_inicial:
			jugador.pasiva_1_desbloqueada = true
			jugador.pasiva_2_desbloqueada = true
			jugador.pasiva_avanzada_comprada = true
		_combate.anadir_personaje(jugador)
	var cuantos := _combate.personajes.size()
	# La bolsa del equipo (hasta la partida, fase 13): la de --monedas o la suma de las de los personajes.
	var bolsa := 0
	for personaje in _combate.personajes:
		bolsa += personaje.jugador.monedas
	_combate.monedas = _monedas_inicial if _monedas_inicial >= 0 else bolsa
	if _lider.selected >= 1 and _lider.selected <= cuantos:
		_combate.elegir_lider(_combate.personajes[_lider.selected - 1])
		_combate.lider.jugador.efecto_de_lider_desbloqueado = _efecto_lider.button_pressed
	var capitulo := _capitulos[_capitulo.selected]
	var piso := roundi(_piso.value)
	var encuentro := Encuentros.generar(_azar, capitulo, piso, _tipo.selected)
	_combate.anadir_enemigos(encuentro.enemigos, piso)
	_combate.multiplicador = float(_multiplicadores[_multiplicador.selected])
	_piloto = PilotoATB.new(_combate, maxi(_semilla, 0)) if _auto or not _ruta_captura.is_empty() else null
	_refrescar()


## La clase elegida en el puesto `puesto` ("" = nadie). El primero no tiene «nadie».
func _clase_del_puesto(puesto: int) -> String:
	var posicion := _puestos[puesto].selected - (0 if puesto == 0 else 1)
	var clases := Registro.clases()
	return clases[posicion] if posicion >= 0 and posicion < clases.size() else ""


## Pone donde haya hueco a los que falten (en su fila de --filas o en las del medio) y empieza.
func _empezar() -> void:
	if _combate.fase != CombateATB.Fase.COLOCACION:
		return
	for i in _combate.personajes.size():
		var personaje := _combate.personajes[i]
		if personaje.esta_en_el_campo():
			continue
		var sitios := _combate.casillas_de_colocacion(personaje)
		if sitios.is_empty():
			continue
		var fila := _filas_iniciales[i] if i < _filas_iniciales.size() else FILAS_POR_DEFECTO[i]
		var deseada := Vector2i(0, fila)
		_combate.colocar(personaje, deseada if sitios.has(deseada) else sitios[0])
	_combate.empezar()
	_elegido = null
	_pendiente = NINGUNA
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


func _al_mensaje(texto: Dictionary, personaje: Unidad) -> void:
	_registro.append({"texto": texto, "personaje": personaje})


## Un aviso de depuración: se apunta siempre y se enseña solo en modo desarrollador (_lineas_del_registro()).
func _al_depurar(texto: Dictionary, personaje: Unidad) -> void:
	_registro.append({"texto": texto, "personaje": personaje, "depuracion": true})


func _al_terminar(victoria: bool) -> void:
	_registro.append({"texto": TEXTOS["victoria"] if victoria else TEXTOS["derrota"], "personaje": null})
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
		var obligado := _enemigo_obligado(_elegido)
		if _combate.necesita_companero(_elegido, accion):
			# A un compañero (el 技能1 del 商人): espera a que se haga clic en uno (o en él mismo).
			_pendiente = accion
		elif _combate.necesita_objetivo(_elegido, accion) and obligado != null:
			# Una acción de varios toques (la definitiva del gagagugu): cada pulsación pega al mismo enemigo.
			if _combate.ordenar(_elegido, accion, obligado):
				_pendiente = NINGUNA
				if not _combate.puede_actuar(_elegido):
					_elegido = null
		elif _combate.necesita_objetivo(_elegido, accion):
			_pendiente = accion
		elif _combate.ordenar(_elegido, accion):
			_pendiente = NINGUNA
			# Sigue elegido si sigue listo (la definitiva del 前线装甲 no entra en enfriamiento).
			if not _combate.puede_actuar(_elegido):
				_elegido = null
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
			if ocupante != null and ocupante.es_personaje():
				_elegido = ocupante
			else:
				var quien := _elegido if _elegido != null else _siguiente_sin_colocar()
				if quien != null and _combate.colocar(quien, casilla):
					_elegido = null
		CombateATB.Fase.EN_CURSO:
			if _pendiente == MOVER:
				if _combate.mover_personaje(_elegido, casilla):
					_elegido = null
					_pendiente = NINGUNA
			elif _pendiente != NINGUNA and ocupante != null and ocupante.es_personaje() and _combate.necesita_companero(_elegido, _pendiente):
				if _combate.ordenar(_elegido, _pendiente, ocupante):
					_pendiente = NINGUNA
					if not _combate.puede_actuar(_elegido):
						_elegido = null
			elif _pendiente != NINGUNA and ocupante != null and not ocupante.es_personaje():
				if _combate.ordenar(_elegido, _pendiente, ocupante):
					_pendiente = NINGUNA
					if not _combate.puede_actuar(_elegido):
						_elegido = null
			elif ocupante != null and ocupante.es_personaje():
				_elegido = ocupante
				_pendiente = NINGUNA
	_refrescar()


## La unidad del enemigo contra el que tiene que ir la acción de `personaje` (ClaseJugador.enemigo_obligado(): la
## definitiva del gagagugu, golpe a golpe), si está al alcance; null si no hay ninguno obligado.
func _enemigo_obligado(personaje: Unidad) -> Unidad:
	if personaje.clase.enemigo_obligado(_combate.duelo_propio(personaje)) == null:
		return null
	var al_alcance := _combate.objetivos_al_alcance(personaje)
	return al_alcance[0] if not al_alcance.is_empty() else null


## El primer personaje del equipo que aún no está en el campo (null si están todos).
func _siguiente_sin_colocar() -> Unidad:
	for personaje in _combate.personajes:
		if not personaje.esta_en_el_campo():
			return personaje
	return null


# ---------------------------------------------------------------------------------------------
# Lo que se ve
# ---------------------------------------------------------------------------------------------

func _refrescar() -> void:
	if _combate == null:
		return
	# Una acción que esperaba su enemigo y ya no va contra nadie (la habilidad 1 del 前线装甲 cuando se acaban los
	# 7 s de su definitiva): se olvida, hay que volver a pulsarla.
	if _pendiente != NINGUNA and _pendiente != MOVER and (_elegido == null or not (_combate.necesita_objetivo(_elegido, _pendiente)
			or _combate.necesita_companero(_elegido, _pendiente))):
		_pendiente = NINGUNA
	_etiqueta_capitulo.text = _t("capitulo")
	for i in _capitulos.size():
		_capitulo.set_item_text(i, Idioma.nombre(_capitulos[i]))
	_etiqueta_piso.text = _t("piso")
	_etiqueta_tipo.text = _t("tipo")
	for i in TEXTOS["tipos"].size():
		_tipo.set_item_text(i, TEXTOS["tipos"][i][Idioma.actual])
	_etiqueta_nivel.text = _t("nivel")
	_etiqueta_equipo.text = _t("equipo")
	var clases := Registro.clases()
	for puesto in _puestos.size():
		var desde := 0 if puesto == 0 else 1
		if puesto > 0:
			_puestos[puesto].set_item_text(0, "—")
		for i in clases.size():
			_puestos[puesto].set_item_text(desde + i, Idioma.nombre(clases[i]))
	_etiqueta_lider.text = _t("lider")
	_lider.set_item_text(0, _t("ninguno"))
	_efecto_lider.text = _t("efecto_lider")
	_ver_depuracion.text = _t("ver_depuracion")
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
			var ritmo := _combate.ritmo_del_tiempo()
			if ritmo < 1.0:
				_reloj.text += _t("reloj_lento") % Idioma.texto_valor(ritmo)
			_aviso.text = _t("elige_casilla") if _pendiente == MOVER else (_t("elige_enemigo") if _pendiente != NINGUNA else "")
			if _pendiente != NINGUNA and _pendiente != MOVER and _elegido != null and _combate.necesita_companero(_elegido, _pendiente):
				_aviso.text = _t("elige_companero")
	# Los botones del personaje: ocultos si no hay ninguno elegido (en la colocación no hay botones).
	_fila_botones.visible = _elegido != null and _combate.fase != CombateATB.Fase.COLOCACION
	if _fila_botones.visible:
		var listo := _combate.puede_actuar(_elegido)
		for i in Duelo.Accion.values().size():
			# Con el nombre de la forma de ahora (las del 重装骑士).
			_botones[i].text = "[%d] %s" % [i + 1, Idioma.nombre(_elegido.jugador.nombre_habilidad(i, _elegido.clase.forma()))]
			_botones[i].disabled = not listo or not _combate.accion_disponible(_elegido, Duelo.Accion.values()[i])
		_botones[-1].text = _t("mover")
		_botones[-1].disabled = not listo or _combate.destinos(_elegido).is_empty()
	_refrescar_revivir()
	_estado.text = _texto_estado()
	if _registro.size() != _lineas_mostradas or Idioma.actual != _idioma_mostrado:
		_vista_registro.text = "\n".join(_lineas_del_registro())
		_lineas_mostradas = _registro.size()
		_idioma_mostrado = Idioma.actual
	_tablero.queue_redraw()



## Los botones de revivir: uno por cada compañero caído al que aún se puede revivir (efecto de líder del 商人), con lo que
## cuesta y los segundos que quedan; sin oro bastante, apagado.
func _refrescar_revivir() -> void:
	var caidas: Array[CombateATB.Caida] = []
	if _combate.fase == CombateATB.Fase.EN_CURSO:
		caidas = _combate.revivibles()
	while _fila_revivir.get_child_count() > caidas.size():
		var sobra := _fila_revivir.get_child(_fila_revivir.get_child_count() - 1)
		_fila_revivir.remove_child(sobra)
		sobra.queue_free()
	while _fila_revivir.get_child_count() < caidas.size():
		var boton := Button.new()
		boton.pressed.connect(_al_pulsar_revivir.bind(_fila_revivir.get_child_count()))
		_fila_revivir.add_child(boton)
	for i in caidas.size():
		var boton := _fila_revivir.get_child(i) as Button
		boton.text = _t("revivir") % [_nombre(caidas[i].personaje), caidas[i].precio,
				Idioma.texto_valor(TextoEstado.decimas_que_quedan(caidas[i].segundos))]
		boton.disabled = _combate.monedas < caidas[i].precio


func _al_pulsar_revivir(posicion: int) -> void:
	var caidas := _combate.revivibles()
	if posicion < caidas.size():
		_combate.revivir(caidas[posicion].personaje)
	_refrescar()

## El registro en el idioma de ahora; con equipo, cada línea de un personaje lleva su nombre delante. Los avisos
## de depuración, solo en modo desarrollador y marcados.
func _lineas_del_registro() -> PackedStringArray:
	var lineas := PackedStringArray()
	var con_nombres := _combate.personajes.size() > 1
	for entrada in _registro:
		var de_depuracion: bool = entrada.get("depuracion", false)
		if de_depuracion and not _ver_depuracion.button_pressed:
			continue
		var linea := Idioma.elegir(entrada["texto"])
		var personaje: Unidad = entrada["personaje"]
		if con_nombres and personaje != null:
			linea = "[%s] %s" % [_nombre(personaje), linea]
		if de_depuracion:
			linea = "%s %s" % [_t("marca_depuracion"), linea]
		lineas.append(linea)
	return lineas


## El nombre de una unidad para enseñar; con equipo, los personajes llevan su número (puede haber dos de
## la misma clase).
func _nombre(unidad: Unidad) -> String:
	if unidad == null:
		return "—"
	if unidad.es_personaje() and _combate.personajes.size() > 1:
		return "%s %d" % [unidad.nombre_mostrado(), _combate.personajes.find(unidad) + 1]
	return unidad.nombre_mostrado()


func _texto_estado() -> String:
	var lineas := PackedStringArray()
	lineas.append(_t("bolsa") % _combate.monedas)
	for unidad in _combate.personajes + _combate.enemigos:
		var nombre := _nombre(unidad)
		if unidad == _combate.lider:
			nombre = "★ " + nombre
		var vida := "%s %s" % [_t("vida"), Idioma.texto_vida_y_escudo(unidad.vida(), _escudo(unidad), unidad.vida_maxima())]
		var energia := str(roundi(unidad.jugador.energia if unidad.es_personaje() else unidad.enemigo.energia))
		if unidad.es_personaje() and not unidad.clase.usa_energia():
			energia = "—"  # 有能量条(): el 拳脚武师 no la usa
		var cuando := _t("listo") if unidad.lista() else _t("enfriamiento") % unidad.enfriamiento
		if unidad.aturdida():
			cuando = _t("aturdido") % unidad.segundos_aturdida
		if not unidad.viva():
			cuando = "✝"
		var linea := "[b]%s[/b]  %s  |  %s %s  |  %s %d  |  %s %d  |  %s" % [nombre, vida, _t("energia"), energia,
				_t("velocidad"), roundi(unidad.velocidad_actual()), _t("movimiento"), roundi(unidad.movimiento), cuando]
		var efectos: Array[Dictionary] = []
		if unidad.es_personaje():
			efectos = _combate.textos_estado(unidad)
		else:
			efectos = _combate.textos_estado_enemigo(unidad)
			var habilidades := PackedStringArray()
			for habilidad in unidad.enemigo.habilidades:
				habilidades.append(Idioma.nombre(habilidad))
			linea += "\n    [color=%s]%s · IA %d[/color]" % [COLOR_NOTA, ", ".join(habilidades), unidad.enemigo.nivel_ia]
			if unidad.esta_en_el_campo():
				linea += "\n    [color=%s]%s[/color]" % [COLOR_NOTA, _texto_odio(unidad)]
		if not efectos.is_empty():
			linea += "\n    " + Idioma.elegir(Idioma.unir(efectos, TextoEstado.SEPARADOR_ESTADOS))
		lineas.append(linea)
	return "\n".join(lineas)


## A quién va un enemigo y el % de odio de cada personaje en pie para él.
func _texto_odio(enemigo: Unidad) -> String:
	var en_pie := _combate.personajes_en_pie()
	var porcentajes := Odio.porcentajes_enteros(_combate.probabilidades_de_objetivo(enemigo))
	var partes := PackedStringArray()
	for i in en_pie.size():
		partes.append("%s %d%%" % [_nombre(en_pie[i]), porcentajes[i]])
	return "%s: %s · %s: %s" % [_t("va_a_por"), _nombre(_combate.objetivo_de(enemigo)), _t("odio"), " · ".join(partes) if not partes.is_empty() else "—"]


func _escudo(unidad: Unidad) -> float:
	return unidad.jugador.escudo if unidad.es_personaje() else unidad.enemigo.escudo


func _dibujar_tablero() -> void:
	var campo := _combate.campo
	var fuente := get_theme_default_font()
	var marcadas: Array[Vector2i] = []
	if _combate.fase == CombateATB.Fase.COLOCACION:
		var quien := _elegido if _elegido != null else _siguiente_sin_colocar()
		if quien != null:
			marcadas = _combate.casillas_de_colocacion(quien)
	elif _pendiente == MOVER and _elegido != null:
		marcadas = _combate.destinos(_elegido)
	for x in campo.columnas:
		for y in campo.filas:
			var rect := _rect_de(Vector2i(x, y), Vector2i.ONE)
			_tablero.draw_rect(rect, COLOR_CASILLA)
			if marcadas.has(Vector2i(x, y)):
				_tablero.draw_rect(rect, COLOR_MARCA)
			_tablero.draw_rect(rect, COLOR_BORDE, false, 1.0)
	# A quién va cada enemigo: una raya hasta su objetivo.
	for unidad in _combate.enemigos:
		var objetivo := _combate.objetivo_de(unidad) if unidad.esta_en_el_campo() else null
		if objetivo != null:
			_tablero.draw_line(_rect_de(unidad.esquina, unidad.tamano).get_center(), _rect_de(objetivo.esquina, objetivo.tamano).get_center(),
					COLOR_OBJETIVO, 2.0)
	var al_alcance: Array[Unidad] = []
	if _pendiente != NINGUNA and _pendiente != MOVER and _elegido != null:
		if _combate.necesita_companero(_elegido, _pendiente):
			al_alcance = _combate.companeros_al_alcance(_elegido)
		else:
			al_alcance = _combate.objetivos_al_alcance(_elegido)
	for unidad in _combate.personajes + _combate.enemigos:
		if not unidad.esta_en_el_campo():
			continue
		var rect := _rect_de(unidad.esquina, unidad.tamano).grow(-5)
		_tablero.draw_rect(rect, COLOR_PERSONAJE if unidad.es_personaje() else COLOR_ENEMIGO)
		if unidad == _combate.lider:
			_tablero.draw_rect(rect.grow(1), COLOR_LIDER, false, 2.0)
		if unidad == _elegido:
			_tablero.draw_rect(rect.grow(3), COLOR_ELEGIDO, false, 2.0)
		elif al_alcance.has(unidad):
			_tablero.draw_rect(rect.grow(3), COLOR_ALCANCE, false, 3.0)
		# Vida (abajo) y enfriamiento (arriba: lleno = listo).
		var ancho := rect.size.x
		var vida := clampf(unidad.vida() / unidad.vida_maxima(), 0.0, 1.0)
		_tablero.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 6), Vector2(ancho, 6)), Color(0.1, 0.1, 0.1))
		_tablero.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 6), Vector2(ancho * vida, 6)), Color(0.3, 0.85, 0.35))
		var completo := unidad.enfriamiento_total()
		var carga := 1.0 if completo <= 0.0 else clampf(1.0 - unidad.enfriamiento / completo, 0.0, 1.0)
		_tablero.draw_rect(Rect2(rect.position, Vector2(ancho * carga, 4)), Color(0.95, 0.95, 0.95) if unidad.lista() else Color(0.55, 0.55, 0.6))
		# Con equipo, el número de cada personaje (y ★ el líder) encima del nombre.
		if unidad.es_personaje() and _combate.personajes.size() > 1:
			var marca := "%d%s" % [_combate.personajes.find(unidad) + 1, " ★" if unidad == _combate.lider else ""]
			_tablero.draw_string(fuente, rect.position + Vector2(3, 18), marca, HORIZONTAL_ALIGNMENT_LEFT, ancho - 6, 13)
		_tablero.draw_string(fuente, rect.position + Vector2(3, rect.size.y * 0.5 + 9), unidad.nombre_mostrado(), HORIZONTAL_ALIGNMENT_LEFT, ancho - 6, 11)


func _rect_de(esquina: Vector2i, tamano: Vector2i) -> Rect2:
	return Rect2(Vector2(MARGEN_TABLERO + esquina.x * TAM_CASILLA, MARGEN_TABLERO + esquina.y * TAM_CASILLA), Vector2(tamano * TAM_CASILLA))


func _t(clave: String) -> String:
	return TEXTOS[clave][Idioma.actual]


# ---------------------------------------------------------------------------------------------
# Construcción de la interfaz (todo por código: la escena solo tiene este nodo)
#
#   ajustes (idioma, capítulo, piso, combate, nivel, equipo, líder, efecto de líder, nuevo combate,
#            empezar, velocidad del tiempo)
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
	_etiqueta_equipo = Label.new()
	ajustes.add_child(_etiqueta_equipo)
	var maximo := Datos.entero_atb(Datos.A_EQUIPO, "最多人数")
	var clases := Registro.clases()
	for puesto in maximo:
		var opciones := OptionButton.new()
		if puesto > 0:
			opciones.add_item("—")
		for clase in clases:
			opciones.add_item(clase)
		var pedida := _clases_iniciales[puesto] if puesto < _clases_iniciales.size() else ""
		var posicion := clases.find(pedida)
		if puesto == 0:
			opciones.select(maxi(posicion, 0))
		else:
			opciones.select(posicion + 1 if posicion >= 0 else 0)
		ajustes.add_child(opciones)
		_puestos.append(opciones)
	_etiqueta_lider = Label.new()
	ajustes.add_child(_etiqueta_lider)
	_lider = OptionButton.new()
	_lider.add_item("—")
	for i in maximo:
		_lider.add_item(str(i + 1))
	_lider.select(clampi(_lider_inicial, 0, _lider.item_count - 1))
	ajustes.add_child(_lider)
	_efecto_lider = CheckBox.new()
	_efecto_lider.button_pressed = _efecto_lider_inicial
	ajustes.add_child(_efecto_lider)
	_ver_depuracion = CheckBox.new()
	_ver_depuracion.button_pressed = _depuracion_inicial
	# Cambia lo que se enseña del registro, no el combate: rehacer el registro en pantalla.
	_ver_depuracion.toggled.connect(func(_encendido: bool) -> void: _lineas_mostradas = -1)
	ajustes.add_child(_ver_depuracion)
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
	_fila_revivir = HFlowContainer.new()
	_fila_revivir.custom_minimum_size.x = _tablero.custom_minimum_size.x
	izquierda.add_child(_fila_revivir)
	cuerpo.add_child(VSeparator.new())
	var derecha := VBoxContainer.new()
	derecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(derecha)
	# Con un equipo, el estado es largo: el estado y el registro se reparten el alto, cada uno con su barra.
	_estado = _crear_texto(derecha)
	_estado.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_estado.size_flags_stretch_ratio = 1.5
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
		elif argumento.begins_with("--filas="):
			_filas_iniciales.clear()
			for fila in argumento.trim_prefix("--filas=").split(",", false):
				_filas_iniciales.append(fila.to_int())
		elif argumento.begins_with("--fila="):
			_filas_iniciales.clear()
			_filas_iniciales.append(argumento.trim_prefix("--fila=").to_int())
		elif argumento.begins_with("--nivel="):
			_nivel_inicial = argumento.trim_prefix("--nivel=").to_int()
		elif argumento.begins_with("--multiplicador="):
			_multiplicador_inicial = argumento.trim_prefix("--multiplicador=").to_float()
		elif argumento.begins_with("--equipo=") and not _hay_argumento("--clases="):
			_clases_iniciales.clear()
			for i in clampi(argumento.trim_prefix("--equipo=").to_int(), 1, Datos.entero_atb(Datos.A_EQUIPO, "最多人数")):
				_clases_iniciales.append(Jugador.CLASE_GUERRERO)
		elif argumento.begins_with("--clases="):
			_clases_iniciales.clear()
			var registradas := Registro.clases()
			for pedida in argumento.trim_prefix("--clases=").split(",", false):
				var clase := pedida.strip_edges()
				if clase.is_valid_int() and clase.to_int() >= 0 and clase.to_int() < registradas.size():
					clase = registradas[clase.to_int()]
				if registradas.has(clase):
					_clases_iniciales.append(clase)
				else:
					push_error("escena_atb: --clases: no conozco la clase «%s»" % clase)
		elif argumento.begins_with("--lider="):
			_lider_inicial = argumento.trim_prefix("--lider=").to_int()
		elif argumento == "--efecto-lider":
			_efecto_lider_inicial = true
		elif argumento == "--depuracion":
			_depuracion_inicial = true
		elif argumento.begins_with("--energia="):
			_energia_inicial = argumento.trim_prefix("--energia=").to_float()
		elif argumento.begins_with("--monedas="):
			_monedas_inicial = maxi(0, argumento.trim_prefix("--monedas=").to_int())
		elif argumento == "--pasivas":
			_pasivas_inicial = true


## Si entre los argumentos hay uno que empieza por `prefijo`.
static func _hay_argumento(prefijo: String) -> bool:
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with(prefijo):
			return true
	return false


## Juega sola los segundos de juego de --segundos, deja elegido al primer personaje en pie (para que se
## vean sus botones), guarda la imagen y escribe el registro.
func _capturar() -> void:
	_empezar()
	_combate.avanzar(Datos.num_atb(Datos.A_TIEMPO, "开场倒计时"))
	var multiplicador := _combate.multiplicador
	_combate.multiplicador = 1.0
	while _combate.fase == CombateATB.Fase.EN_CURSO and _combate.tiempo < _segundos_captura - CombateATB.MARGEN:
		_combate.avanzar(CombateATB.PASO)
	_combate.multiplicador = multiplicador
	var en_pie := _combate.personajes_en_pie()
	if not en_pie.is_empty() and _combate.fase == CombateATB.Fase.EN_CURSO:
		_elegido = en_pie[0]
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
	for linea in _lineas_del_registro():
		print("REGISTRO  " + linea)

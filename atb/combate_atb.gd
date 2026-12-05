class_name CombateATB
extends RefCounted
## El combate en tiempo real (ATB) sobre la rejilla (DISENO_ATB.md): los personajes del jugador y los
## enemigos en un Campo, cada uno con su enfriamiento; nadie espera a nadie. No toca nodos: la
## interfaz llama a avanzar() cada fotograma y a ordenar() / mover_personaje() cuando el jugador manda
## algo, y se entera de lo que pasa por las señales.
##
## Lo de cada golpe es del Duelo de cada pareja personaje–enemigo (los mismos golpes, textos y
## ganchos de clase que el combate por turnos); lo que un personaje se hace a sí mismo va por su duelo
## propio, sin enemigo. Los enemigos actúan con IAATB.
##
## Uso:
##     var combate := CombateATB.new(azar)
##     var guerrero := combate.anadir_personaje(jugador)    # hasta 4 (队伍 / 最多人数)
##     combate.elegir_lider(guerrero)                        # opcional
##     combate.anadir_enemigos(encuentro.enemigos, piso)   # al azar en las 2 últimas columnas
##     combate.colocar(guerrero, Vector2i(0, 2))            # el jugador elige la casilla de cada uno
##     combate.empezar()                                     # cuenta atrás de 3 s
##     combate.avanzar(delta)                                # cada fotograma
##     combate.ordenar(guerrero, Duelo.Accion.BASICO, enemigo)
##
## EL EQUIPO (fase 8). Hasta 4 personajes, todos colocados en la columna de la izquierda antes de
## empezar. Uno por linaje (respuesta E2) no se mira aquí: lo asegurará la elección del equipo (fase 13);
## las pruebas usan varios 战士. Cada enemigo sortea a quién va por odio cada vez que actúa (Odio, IAATB).
## El líder (elegir_lider()) da su efecto de líder a los compañeros mientras siga en pie y lo tenga
## desbloqueado; se reparte tras cada acción. Cuando cae un personaje sale del campo y el combate sigue:
## se pierde cuando caen todos.
##
## EL TIEMPO. avanzar(segundos_reales) suma segundos_reales × multiplicador al reloj de juego y lo
## gasta en pasos fijos de PASO segundos: con la misma semilla y las mismas órdenes en los mismos
## pasos sale el mismo combate, vaya el reloj a la velocidad que vaya. La cuenta atrás del principio
## es en tiempo real: sirve para mirar el campo y el multiplicador no la acorta (decisión mía). Al
## acabar, todos empiezan con el enfriamiento lleno: enfriamiento = 5 s / (velocidad / 100), y lo mismo
## tras cada acción (usar una habilidad o moverse), con la velocidad de ahora (Unidad.velocidad_actual(): la pasiva
## avanzada del 狂战士, lo que da el líder); si cambia mientras se enfría, lo que le queda se ajusta en el paso
## siguiente («cambia al momento», respuesta del usuario del 2026-11-23). Lo que en el original dura turnos dura 5 s por
## turno (嗜血, el enfriamiento de 变硬); el 剧情杀 de una derrota de guion llega a los 30 s. Un personaje puede pedir que el
## tiempo vaya más lento (ritmo_del_tiempo(): la definitiva del gagagugu, a ¼): el reloj de juego corre a multiplicador ×
## ritmo; lo que dura (también esos 2 s de la definitiva) se sigue contando en segundos de juego.
##
## En cada paso: corren los efectos con duración (los de los enemigos y los de las clases de los
## personajes, ClaseJugador.avanzar_tiempo(): lo que por turnos cuenta fin_de_turno(), que aquí no se
## llama) y los enfriamientos (quien acaba el suyo avisa con unidad_lista); llega el 剧情杀 si toca;
## actúan, por orden, los enemigos que estén listos; y se avisa con reloj_avanzado. Un personaje listo
## espera órdenes (el tiempo sigue corriendo).
##
## PENDIENTE: la IA nueva (fase 11), las pociones (fase 12).

## Una línea del registro del combate, en los tres idiomas: {zh, es, en}. `personaje` es el del duelo del
## que sale la línea, para que la pantalla diga de quién es con un equipo: lo que hace él, lo que le hace
## un enemigo y lo que hace con una habilidad un enemigo que va a por él, aunque sea sobre sí mismo (嗜血,
## 吃草…). null en las líneas generales y en las que solo hablan de un enemigo (se mueve, se le acaba el
## 嗜血, cae…).
signal mensaje(texto: Dictionary, personaje: Unidad)
## Depuración: ver Duelo.contramedida_ia.
signal contramedida_ia(texto: Dictionary)
## Depuración: un aviso para quien prueba el juego, que no es del registro del jugador (ver Duelo.depuracion; hoy, lo
## que cura el robo de vida del 狂战士). `personaje` es el del duelo del que sale, como en `mensaje`.
signal depuracion(texto: Dictionary, personaje: Unidad)
## Segundos enteros que quedan de la cuenta atrás (3, 2, 1), cada vez que cambian.
signal cuenta_atras_cambiada(segundos: int)
## Acabó la cuenta atrás: empieza a correr el reloj de juego.
signal batalla_empezada
## A `unidad` se le acabó el enfriamiento: un personaje espera órdenes; un enemigo va a actuar.
signal unidad_lista(unidad: Unidad)
## `unidad` gastó su acción (empieza su enfriamiento).
signal unidad_actuo(unidad: Unidad)
signal unidad_movida(unidad: Unidad, desde: Vector2i, hasta: Vector2i)
## `unidad` cayó y salió del campo.
signal unidad_caida(unidad: Unidad)
signal vida_cambiada(unidad: Unidad, vida: float, vida_max: float)
signal escudo_cambiado(unidad: Unidad, escudo: float)
signal energia_cambiada(unidad: Unidad, energia: float, energia_max: float)
## Cambió algo que no tiene señal propia (capas, efectos, stats de combate…).
signal estado_cambiado
## Al final de cada paso del reloj, con el tiempo de juego.
signal reloj_avanzado(tiempo_de_juego: float)
signal combate_terminado(victoria: bool)
## Cambió la bolsa de oro del equipo (`monedas`).
signal monedas_cambiadas(monedas: int)
## `unidad`, un personaje caído, ha vuelto al campo (revivir()).
signal unidad_revivida(unidad: Unidad)


## Un compañero del líder que ha caído y al que aún se puede revivir pagando (el efecto de líder del 商人): para la pantalla
## (revivibles()) y para revivir().
class Caida extends RefCounted:
	var personaje: Unidad
	## Donde estaba al caer (su esquina): allí vuelve, o a la casilla libre más cercana.
	var casilla: Vector2i
	## Los segundos de juego que quedan para pagar.
	var segundos: float
	## Lo que cuesta, fijado al caer.
	var precio: int

	func _init(quien: Unidad, donde: Vector2i, cuanto_dura: float, cuanto_cuesta: int) -> void:
		personaje = quien
		casilla = donde
		segundos = cuanto_dura
		precio = cuanto_cuesta

enum Fase { COLOCACION, CUENTA_ATRAS, EN_CURSO, TERMINADO }

## Segundos de juego de cada paso del reloj. Es técnico (lo fino que va la simulación), no un número
## de balance: con él, un enfriamiento acaba en el primer paso en que llega a 0.
const PASO := 0.05
## Margen para comparar tiempos (los pasos se suman con decimales).
const MARGEN := 0.000001

var campo := Campo.new()
var azar: Azar
var personajes: Array[Unidad] = []
## Todos los enemigos del combate, también los caídos (fuera del campo).
var enemigos: Array[Unidad] = []
var fase: Fase = Fase.COLOCACION
## Segundos de juego desde que acabó la cuenta atrás.
var tiempo: float = 0.0
## Segundos reales que le quedan a la cuenta atrás.
var cuenta_atras: float = 0.0
## Cuánto corre el reloj de juego por cada segundo real (时间倍率: 0.25×–3×).
var multiplicador: float = 1.0
## Solo tiene sentido cuando fase == TERMINADO.
var victoria: bool = false
## Derrota de guion (一定输): este jefe no baja de 1 de vida y a los 剧情杀秒数 acaba con el combate.
var jefe_invencible: Unidad = null
## Lo que vale un turno del original en segundos (每回合秒数).
var segundos_por_turno: float
## El líder del equipo (null = sin líder). Su efecto de líder (ClaseJugador.ataque_para_companeros()…)
## funciona si lo tiene desbloqueado (Jugador.efecto_de_lider_desbloqueado) y mientras siga en pie.
var lider: Unidad = null
## Los golpes seguidos de cada personaje a cada enemigo y el odio que dan.
var odio := Odio.new()
## La bolsa de oro del equipo, una para todos (respuesta N14 del 2026-12-05). La pone quien crea el combate antes de empezar
## (hasta la partida, fase 13: las pruebas y la escena) y la lee al acabar. La sube el oro que se gana en el combate
## (ganar_monedas(): el 悬赏 del 商人).
var monedas: int = 0

var _pasos: int = 0
var _acumulado: float = 0.0
var _derrota_forzada_lanzada: bool = false
## Revivir (el efecto de líder del 商人): las caídas del equipo en este combate (全队阵亡次数), los compañeros caídos a los que
## aún se puede revivir y cuántas veces se ha revivido ya a cada personaje (Unidad → int).
var _caidas_del_equipo: int = 0
var _por_revivir: Array[Caida] = []
var _revividas: Dictionary = {}
## Los críticos de los compañeros del líder en la acción de ahora, [posición del personaje, posición del
## enemigo], para que el líder responda cuando acabe (ClaseJugador.tras_critico_de_companero()).
var _criticos_de_companeros: Array[Array] = []
var _duelos: Dictionary = {}  # Unidad personaje → {Unidad enemigo → Duelo}
var _duelos_propios: Dictionary = {}  # Unidad personaje → Duelo sin enemigo
var _conexiones: Array[Array] = []  # [Signal, Callable] que se sueltan al acabar


func _init(azar_del_combate: Azar = null) -> void:
	azar = azar_del_combate if azar_del_combate != null else Azar.new()
	multiplicador = Datos.num_atb(Datos.A_TIEMPO, "默认时间倍率")
	segundos_por_turno = Datos.num_atb(Datos.A_TIEMPO, "每回合秒数")


# ---------------------------------------------------------------------------------------------
# Preparación
# ---------------------------------------------------------------------------------------------

## Añade un personaje del jugador, aún sin casilla (se pone con colocar()). Su clase sale del
## Registro; empieza sin nada de combate (清空战斗状态). Como mucho 最多人数 (4), y no el mismo dos veces.
func anadir_personaje(jugador: Jugador) -> Unidad:
	if fase != Fase.COLOCACION:
		push_error("CombateATB.anadir_personaje(): el combate ya ha empezado")
		return null
	var maximo := Datos.entero_atb(Datos.A_EQUIPO, "最多人数")
	if personajes.size() >= maximo:
		push_error("CombateATB.anadir_personaje(): el equipo ya tiene %d personajes (como mucho %d)" % [personajes.size(), maximo])
		return null
	for personaje in personajes:
		if personaje.jugador == jugador:
			push_error("CombateATB.anadir_personaje(): ese personaje ya está en el equipo")
			return null
	var unidad := Unidad.de_personaje(jugador, Registro.crear_clase(jugador.clase))
	personajes.append(unidad)
	_conectar_personaje(personajes.size() - 1)
	# Como 战斗事件(): lo que su clase cambia al entrar en un combate nuevo (虎杖悠仁新的战斗()) y luego 清空战斗状态().
	unidad.clase.al_empezar_el_combate(duelo_propio(unidad))
	Duelo.limpiar_estado(jugador, unidad.clase)
	return unidad


## Añade un enemigo del piso (del juego) `piso`. Con `esquina`, en esa casilla (lo usan las pruebas);
## sin ella, en una casilla libre al azar de las 2 últimas columnas.
func anadir_enemigo(enemigo: Enemigo, piso: int, esquina: Vector2i = Unidad.FUERA) -> Unidad:
	if fase != Fase.COLOCACION:
		push_error("CombateATB.anadir_enemigo(): el combate ya ha empezado")
		return null
	var unidad := Unidad.de_enemigo(enemigo, piso, azar)
	if esquina != Unidad.FUERA:
		if not campo.poner(unidad, esquina):
			push_error("CombateATB.anadir_enemigo(): «%s» no cabe en %s" % [enemigo.nombre, esquina])
			return null
	elif not _poner_al_azar(unidad):
		return null
	enemigos.append(unidad)
	_conectar_enemigo(enemigos.size() - 1)
	return unidad


## Añade los enemigos de un encuentro (Encuentros) y los pone al azar en casillas libres de las 2
## últimas columnas, primero los que ocupan más de una casilla (para que quepan). Devuelve sus
## unidades en el mismo orden que `nuevos`.
func anadir_enemigos(nuevos: Array[Enemigo], piso: int) -> Array[Unidad]:
	var unidades: Array[Unidad] = []
	if fase != Fase.COLOCACION:
		push_error("CombateATB.anadir_enemigos(): el combate ya ha empezado")
		return unidades
	for enemigo in nuevos:
		var unidad := Unidad.de_enemigo(enemigo, piso, azar)
		unidades.append(unidad)
	for grandes_primero: bool in [true, false]:
		for unidad in unidades:
			if (unidad.tamano != Vector2i.ONE) == grandes_primero:
				_poner_al_azar(unidad)
	var puestas: Array[Unidad] = []
	for unidad in unidades:
		if not unidad.esta_en_el_campo():
			continue
		enemigos.append(unidad)
		puestas.append(unidad)
		_conectar_enemigo(enemigos.size() - 1)
	return puestas


func _poner_al_azar(unidad: Unidad) -> bool:
	var sitios := campo.esquinas_libres(unidad, _columnas_enemigas())
	if sitios.is_empty():
		push_error("CombateATB: «%s» no cabe en las columnas de los enemigos" % unidad.nombre_original())
		return false
	return campo.poner(unidad, sitios[azar.entero(0, sitios.size() - 1)])


## Las casillas donde se puede poner a `personaje` antes de empezar (la columna de la izquierda).
func casillas_de_colocacion(personaje: Unidad) -> Array[Vector2i]:
	return campo.esquinas_libres(personaje, _columnas_del_jugador())


## El jugador pone a un personaje antes de empezar; se puede cambiar de casilla las veces que quiera.
func colocar(personaje: Unidad, esquina: Vector2i) -> bool:
	if fase != Fase.COLOCACION or not personajes.has(personaje) or not casillas_de_colocacion(personaje).has(esquina):
		return false
	return campo.poner(personaje, esquina)


## Antes de empezar, el jugador elige el líder de entre sus personajes (null = sin líder). Se puede
## cambiar las veces que quiera. false si no se puede (ya ha empezado, o no es de este combate).
func elegir_lider(personaje: Unidad) -> bool:
	if fase != Fase.COLOCACION or (personaje != null and not personajes.has(personaje)):
		return false
	lider = personaje
	return true


## Con todos los personajes colocados, empieza la cuenta atrás. false si falta alguno.
func empezar() -> bool:
	if fase != Fase.COLOCACION or personajes.is_empty() or enemigos.is_empty():
		return false
	for personaje in personajes:
		if not personaje.esta_en_el_campo():
			return false
	fase = Fase.CUENTA_ATRAS
	cuenta_atras = Datos.num_atb(Datos.A_TIEMPO, "开场倒计时")
	cuenta_atras_cambiada.emit(_segundos_enteros(cuenta_atras))
	return true


## Derrota de guion (一定输, el parámetro del mismo nombre de 战斗事件()): `jefe` no baja de 1 de vida y
## a los 剧情杀秒数 lanza el 剧情杀. Antes de empezar(). (Quién la tiene lo decide la sala: fase 13.)
func forzar_derrota(jefe: Unidad) -> void:
	if fase != Fase.COLOCACION or not enemigos.has(jefe):
		push_error("CombateATB.forzar_derrota(): solo antes de empezar y con un enemigo de este combate")
		return
	jefe_invencible = jefe


func _columnas_del_jugador() -> Array[int]:
	var columnas: Array[int] = []
	columnas.assign(range(Datos.entero_atb(Datos.A_CAMPO, "玩家出生列数")))
	return columnas


func _columnas_enemigas() -> Array[int]:
	var columnas: Array[int] = []
	columnas.assign(range(campo.columnas - Datos.entero_atb(Datos.A_CAMPO, "敌人出生列数"), campo.columnas))
	return columnas


# ---------------------------------------------------------------------------------------------
# El reloj
# ---------------------------------------------------------------------------------------------

## Deja pasar `segundos_reales`: en la cuenta atrás, tal cual; en la batalla, por el multiplicador.
## Juega de una vez todo lo que quepa en ese tiempo, sin parar a esperar órdenes: la interfaz tiene que
## recortar el delta de cada fotograma (escena_atb.gd: acotar_delta()), o un tirón de la ventana de
## varios segundos haría pasar esos segundos de batalla sin que el jugador pudiera mandar nada.
func avanzar(segundos_reales: float) -> void:
	if segundos_reales <= 0.0:
		return
	if fase == Fase.CUENTA_ATRAS:
		var antes := _segundos_enteros(cuenta_atras)
		cuenta_atras -= segundos_reales
		if cuenta_atras <= MARGEN:
			cuenta_atras = 0.0
			_empezar_batalla()
			return
		for segundos in range(antes - 1, _segundos_enteros(cuenta_atras) - 1, -1):
			cuenta_atras_cambiada.emit(segundos)
	elif fase == Fase.EN_CURSO:
		# El ritmo que pida alguien (la definitiva del gagagugu) vale para todo este trozo: en la pantalla, un fotograma.
		_acumulado += segundos_reales * multiplicador * ritmo_del_tiempo()
		while _acumulado >= PASO - MARGEN and fase == Fase.EN_CURSO:
			_acumulado -= PASO
			_paso()


static func _segundos_enteros(segundos: float) -> int:
	return ceili(segundos - MARGEN)


## El ritmo al que tiene que ir ahora el tiempo del combate por lo que piden los personajes en pie
## (ClaseJugador.ritmo_del_tiempo(): la definitiva del gagagugu lo pone a ¼ mientras se puede pulsar): el menor, sin
## multiplicarse entre ellos; 1 si nadie pide nada. avanzar() lo aplica sobre el multiplicador; la pantalla lo puede
## enseñar.
func ritmo_del_tiempo() -> float:
	var ritmo := 1.0
	for personaje in personajes_en_pie():
		ritmo = minf(ritmo, personaje.clase.ritmo_del_tiempo(duelo_propio(personaje)))
	return ritmo


func _empezar_batalla() -> void:
	fase = Fase.EN_CURSO
	tiempo = 0.0
	_pasos = 0
	_acumulado = 0.0
	# Lo que da el líder, ya antes de los primeros enfriamientos: puede cambiar una velocidad (el 狂战士 líder).
	_repartir_efecto_de_lider()
	for unidad in _vivas(personajes) + _vivas(enemigos):
		unidad.empezar_enfriamiento()
	mensaje.emit(Idioma.formatear("战斗开始！"), null)
	batalla_empezada.emit()
	# Como el bucle del original, solo sigue si hay alguien vivo en cada lado.
	_tras_accion(null)


func _paso() -> void:
	_pasos += 1
	tiempo = _pasos * PASO
	# Lo que dura segundos: los golpes seguidos del odio (bajan 1 cada 7,5 s), 嗜血, el enfriamiento de 变硬,
	# lo que un enemigo hace de menos por la pasiva 2 de un 刺客 (se acaba sin aviso, como en el original) y las capas de
	# defensa rota del efecto de líder del 拳脚武师 (se van todas a la vez, sin aviso).
	odio.avanzar(PASO)
	for unidad in _vivas(enemigos):
		var enemigo := unidad.enemigo
		if enemigo.segundos_endurecerse > 0.0:
			enemigo.segundos_endurecerse = _menos_un_paso(enemigo.segundos_endurecerse)
		if enemigo.segundos_sed_de_sangre > 0.0:
			enemigo.segundos_sed_de_sangre = _menos_un_paso(enemigo.segundos_sed_de_sangre)
			if enemigo.segundos_sed_de_sangre == 0.0:
				_decir_del_enemigo(unidad, ">> {敌人名字}冷静下来了（嗜血结束了）。")
		if enemigo.segundos_reduccion_de_su_dano > 0.0:
			enemigo.segundos_reduccion_de_su_dano = _menos_un_paso(enemigo.segundos_reduccion_de_su_dano)
			if enemigo.segundos_reduccion_de_su_dano == 0.0:
				enemigo.reduccion_de_su_dano = 0.0
		if enemigo.segundos_defensa_rota > 0.0:
			enemigo.segundos_defensa_rota = _menos_un_paso(enemigo.segundos_defensa_rota)
			if enemigo.segundos_defensa_rota == 0.0:
				enemigo.quitar_defensa_rota()
	# Los segundos que quedan para revivir a cada compañero caído (efecto de líder del 商人); se acaban sin aviso.
	for caida in _por_revivir.duplicate():
		caida.segundos = _menos_un_paso(caida.segundos)
		if caida.segundos == 0.0:
			_por_revivir.erase(caida)
	# Lo que dura segundos en las clases de los personajes (escudos, habilidades, enfriamientos de pasivas). Una acción de
	# varios toques que se acaba sola (la definitiva del gagagugu) puede acabar aquí el combate (Duelo.gastar_la_accion):
	# entonces ya no se le cuenta tiempo a nadie más.
	for personaje in _vivas(personajes):
		if fase != Fase.EN_CURSO:
			return
		personaje.clase.avanzar_tiempo(duelo_propio(personaje), PASO)
	if fase != Fase.EN_CURSO:
		return
	# Lo que pasa con el tiempo puede cambiar una vida fuera de una acción (la pasiva 2 del gagagugu cura cada 5 s): el efecto
	# de líder que depende de las vidas (el 狂战士) se pone al día. Mientras las vidas no cambien, da lo mismo que antes.
	_repartir_efecto_de_lider()
	# Lo que pasa con el tiempo puede tumbar a alguien (el escudo del 荆棘盾兵 estalla al acabarse), o dejar por
	# debajo de 1 al jefe de una derrota de guion: se mira como tras una acción.
	if _hay_caidos_en_el_campo() or (jefe_invencible != null and jefe_invencible.enemigo.vida < 1.0):
		_tras_accion(null)
		if fase != Fase.EN_CURSO:
			return
	# Los enfriamientos, con la velocidad de ahora: a quien le ha cambiado (la vida del 狂战士, lo que le da el líder) se
	# le ajusta antes lo que le queda («cambia al momento», respuesta del usuario del 2026-11-23). Todo lo que la cambia
	# pasa antes que esto o en el paso anterior, así que es como ajustarlo en el acto.
	for unidad in _vivas(personajes) + _vivas(enemigos):
		unidad.ajustar_enfriamiento_a_la_velocidad()
	for unidad in _vivas(personajes) + _vivas(enemigos):
		if fase != Fase.EN_CURSO:
			return
		if unidad.segundos_aturdida > 0.0:
			# Aturdida: su enfriamiento se para («冷却暂停»); si al acabarse ya no tenía enfriamiento, está lista.
			unidad.segundos_aturdida = _menos_un_paso(unidad.segundos_aturdida)
			if unidad.segundos_aturdida == 0.0 and unidad.enfriamiento == 0.0:
				unidad_lista.emit(unidad)
		elif unidad.enfriamiento > 0.0:
			unidad.enfriamiento = _menos_un_paso(unidad.enfriamiento)
			if unidad.enfriamiento == 0.0:
				unidad_lista.emit(unidad)
	if fase != Fase.EN_CURSO:
		return
	if jefe_invencible != null and not _derrota_forzada_lanzada \
			and tiempo >= Datos.num_atb(Datos.A_TIEMPO, "剧情杀秒数") - MARGEN:
		_lanzar_derrota_forzada()
		if fase != Fase.EN_CURSO:
			return
	# Los enemigos listos actúan, por orden.
	for unidad in enemigos:
		if fase != Fase.EN_CURSO:
			return
		if unidad.viva() and unidad.esta_en_el_campo() and unidad.lista() and IAATB.actuar(self, unidad):
			_gastar_accion(unidad)
	if fase == Fase.EN_CURSO:
		reloj_avanzado.emit(tiempo)


static func _menos_un_paso(segundos: float) -> float:
	var quedan := segundos - PASO
	return 0.0 if quedan <= MARGEN else quedan


## Si hay en el campo alguien sin vida (aún sin contar como caído: eso lo hace _tras_accion()).
func _hay_caidos_en_el_campo() -> bool:
	for unidad in personajes + enemigos:
		if unidad.esta_en_el_campo() and not unidad.viva():
			return true
	return false


# ---------------------------------------------------------------------------------------------
# Órdenes del jugador
# ---------------------------------------------------------------------------------------------

## Si `personaje` puede recibir una orden ahora: batalla en curso, vivo y sin enfriamiento.
func puede_actuar(personaje: Unidad) -> bool:
	return fase == Fase.EN_CURSO and personajes.has(personaje) and personaje.viva() and personaje.lista()


## Si la acción (Duelo.Accion) de `personaje` va contra un enemigo o es sobre sí mismo.
func necesita_objetivo(personaje: Unidad, accion: int) -> bool:
	return personaje.clase.accion_con_objetivo(accion)


## 大招能用() de `personaje`: para que la interfaz sepa si ofrecer la definitiva.
func definitiva_disponible(personaje: Unidad) -> bool:
	return duelo_propio(personaje).definitiva_disponible()


## Si `personaje` puede usar ahora la acción (Duelo.Accion), por su clase (更新可选行动(): el 前线装甲 cargando
## no tiene básico…) y, la definitiva, si está disponible. Para que la interfaz sepa qué ofrecer; no mira si
## está listo ni si tiene a alguien al alcance.
func accion_disponible(personaje: Unidad, accion: int) -> bool:
	var propio := duelo_propio(personaje)
	if not personaje.clase.accion_disponible(propio, accion):
		return false
	return accion != Duelo.Accion.DEFINITIVA or propio.definitiva_disponible()


## Si la acción (Duelo.Accion) de `personaje` va a un compañero (ClaseJugador.accion_con_companero(): el 技能1 del 商人).
func necesita_companero(personaje: Unidad, accion: int) -> bool:
	return personaje.clase.accion_con_companero(accion)


## Los personajes en pie a los que llega una acción de `personaje` que va a un compañero (a su alcance), él incluido, en el
## orden del equipo.
func companeros_al_alcance(personaje: Unidad) -> Array[Unidad]:
	var al_alcance: Array[Unidad] = []
	for otro in personajes_en_pie():
		if otro == personaje or campo.alcanza(personaje, otro):
			al_alcance.append(otro)
	return al_alcance


## Los enemigos vivos a los que llega un golpe de `personaje`. Si su clase tiene ahora un enemigo obligado
## (ClaseJugador.enemigo_obligado(): la definitiva del gagagugu, golpe a golpe), solo ese.
func objetivos_al_alcance(personaje: Unidad) -> Array[Unidad]:
	var obligado := personaje.clase.enemigo_obligado(duelo_propio(personaje))
	var al_alcance: Array[Unidad] = []
	for enemigo in _vivas(enemigos):
		if (obligado == null or enemigo.enemigo == obligado) and campo.alcanza(personaje, enemigo):
			al_alcance.append(enemigo)
	return al_alcance


## Las casillas a las que puede moverse `personaje` en una acción (ninguna si su clase no le deja moverse
## ahora: ClaseJugador.puede_moverse()).
func destinos(personaje: Unidad) -> Array[Vector2i]:
	var lista: Array[Vector2i] = []
	if personaje.clase.puede_moverse(duelo_propio(personaje)):
		lista.assign(campo.destinos(personaje).keys())
	return lista


## El jugador manda a `personaje` usar una acción (Duelo.Accion). Si va contra un enemigo
## (necesita_objetivo()), hay que dárselo en `objetivo`, vivo y a su alcance; si es sobre sí mismo,
## `objetivo` tiene que ser null. true si se hizo (y empieza el enfriamiento); false si no se pudo (no
## está listo, no llega, falta energía, capas al máximo…): no gasta nada y puede mandar otra cosa.
## Una orden contra un enemigo para una acción que ya no va contra nadie no se cumple: la habilidad 1 del
## 前线装甲 deja de pegar si mientras se elige el enemigo se acaban los 7 s de su definitiva, y entonces
## haría otra cosa (gastar energía y empezar a cargar) que no es lo que se pidió.
func ordenar(personaje: Unidad, accion: int, objetivo: Unidad = null) -> bool:
	if not puede_actuar(personaje) or not Duelo.Accion.values().has(accion):
		return false
	var hecha := false
	if necesita_companero(personaje, accion):
		# A un compañero en pie a su alcance, él incluido (el 技能1 del 商人).
		if objetivo == null or not companeros_al_alcance(personaje).has(objetivo):
			return false
		hecha = duelo_propio(personaje).usar_con_companero(accion, duelo_propio(objetivo))
	else:
		var duelo: Duelo
		if necesita_objetivo(personaje, accion):
			if objetivo == null or not enemigos.has(objetivo) or not objetivo.viva() or not campo.alcanza(personaje, objetivo):
				return false
			var obligado := personaje.clase.enemigo_obligado(duelo_propio(personaje))
			if obligado != null and objetivo.enemigo != obligado:
				return false
			duelo = duelo_entre(personaje, objetivo)
		elif objetivo != null:
			return false
		else:
			duelo = duelo_propio(personaje)
		hecha = duelo.usar(accion)
	if hecha:
		personaje.clase.al_gastar_la_accion(duelo_propio(personaje), accion)
		if personaje.clase.sigue_lista_tras(duelo_propio(personaje), accion):
			# Sin enfriamiento (la definitiva del 前线装甲): lo demás se mira como tras cualquier acción.
			_responder_a_los_criticos()
			_tras_accion(personaje)
		else:
			_gastar_accion(personaje)
	# Lo que se iba a quitar del enfriamiento que empieza (el 被动1 del 商人 sobre sí mismo) no pasa a otra acción.
	personaje.recorte_del_proximo_enfriamiento = 0.0
	estado_cambiado.emit()
	return hecha


## El jugador manda a `personaje` moverse a `destino` (una de destinos()). Moverse gasta la acción.
func mover_personaje(personaje: Unidad, destino: Vector2i) -> bool:
	if not puede_actuar(personaje) or not destinos(personaje).has(destino):
		return false
	mover_unidad(personaje, destino)
	personaje.clase.al_gastar_la_accion(duelo_propio(personaje), ClaseJugador.MOVERSE)
	_gastar_accion(personaje)
	estado_cambiado.emit()
	return true


## Mueve una unidad y lo cuenta (lo usan mover_personaje() y la IA de los enemigos). No gasta la
## acción: eso lo hace quien la mueve.
func mover_unidad(unidad: Unidad, destino: Vector2i) -> void:
	var desde := unidad.esquina
	if not campo.mover(unidad, destino):
		push_error("CombateATB.mover_unidad(): «%s» no cabe en %s" % [unidad.nombre_original(), destino])
		return
	var lugar := {"列": destino.x + 1, "行": destino.y + 1}
	if unidad.es_personaje():
		duelo_propio(unidad).decir("你走到了第{列}列第{行}行。", lugar)
	else:
		_decir_del_enemigo(unidad, "{敌人名字}走到了第{列}列第{行}行。", lugar)
	unidad_movida.emit(unidad, desde, destino)


func _gastar_accion(unidad: Unidad) -> void:
	unidad.empezar_enfriamiento()
	if unidad.recorte_del_proximo_enfriamiento > 0.0:
		# Lo que se quitó a sí mismo durante la acción (el 被动1 del 商人 al curarse): del enfriamiento que empieza ahora.
		unidad.enfriamiento *= 1.0 - unidad.recorte_del_proximo_enfriamiento / 100.0
		unidad.recorte_del_proximo_enfriamiento = 0.0
	unidad_actuo.emit(unidad)
	_responder_a_los_criticos()
	_tras_accion(unidad)


## El efecto de líder que reacciona a los críticos (el del 刺客): acabada la acción de un compañero, el líder
## responde a cada crítico que hizo, si ese enemigo sigue en pie. No es una acción suya: no gasta la suya. Si
## el combate ya ha acabado (una orden dada desde una señal en medio), nada.
func _responder_a_los_criticos() -> void:
	var criticos := _criticos_de_companeros
	_criticos_de_companeros = []
	for critico in criticos:
		if fase != Fase.EN_CURSO or not _lider_activo():
			return
		var quien: Unidad = personajes[critico[0]]
		var enemigo: Unidad = enemigos[critico[1]]
		if quien != lider and enemigo.viva() and enemigo.esta_en_el_campo():
			lider.clase.tras_critico_de_companero(duelo_entre(lider, enemigo), quien.jugador)


# ---------------------------------------------------------------------------------------------
# Quién cae y cuándo se acaba
# ---------------------------------------------------------------------------------------------

## Lo que se mira tras cada acción (`actor` = quien actuó; null al empezar): la vida del jefe de una
## derrota de guion, lo que da el líder, quién ha caído (sale del campo y se olvida su odio) y si el
## combate se ha acabado. Un personaje que cae dice «你倒下了……» y los demás siguen; se pierde cuando
## caen todos. Como en el original, si caen los dos lados a la vez (自爆), pierde el jugador (y de los
## enemigos caídos no se dice nada).
func _tras_accion(actor: Unidad) -> void:
	if fase != Fase.EN_CURSO:
		return
	# 一定输: el jefe no baja de 1. Tras una acción de un personaje, con su aviso (como tras el turno del
	# jugador en 战斗事件()); tras una del enemigo, sin él.
	if jefe_invencible != null and jefe_invencible.enemigo.vida < 1.0:
		jefe_invencible.enemigo.vida = 1.0
		if actor != null and actor.es_personaje():
			_decir_del_enemigo(jefe_invencible, ">> {敌人名字}只剩{上色(1, '生命')}点生命值了，可是怎么打都打不倒……")
	# Lo que da el líder, al día tras la acción y antes de avisar de ninguna caída: si es él quien ha caído,
	# sus compañeros lo pierden ya, también para lo que se mande al enterarse.
	_repartir_efecto_de_lider()
	# Cada caída se dice en el acto, antes de unidad_caida: quien se entera puede dar una orden que acabe el
	# combate (con sus propios mensajes), y la caída ya está contada.
	var derrota := _vivas(personajes).is_empty()
	var quedan := not _vivas(enemigos).is_empty()
	var ultimo_enemigo: Unidad = null
	for unidad in enemigos:
		if unidad.esta_en_el_campo() and not unidad.viva():
			ultimo_enemigo = unidad
	for unidad in personajes + enemigos:
		if not unidad.esta_en_el_campo() or unidad.viva():
			continue
		var donde := unidad.esquina
		campo.quitar(unidad)
		odio.quitar(unidad)
		unidad.enfriamiento = 0.0
		unidad.segundos_aturdida = 0.0
		unidad.jugada_pendiente = Unidad.SIN_JUGADA
		unidad.objetivo = null
		if unidad.es_personaje():
			mensaje.emit(Idioma.formatear("你倒下了……"), unidad)
			if not derrota:
				_apuntar_caida(unidad, donde, quedan)
		elif not derrota:
			if not quedan and unidad == ultimo_enemigo:
				_decir_del_enemigo(unidad, "{敌人名字}倒下了！你赢下了这场战斗！")
			else:
				_decir_del_enemigo(unidad, "{敌人名字}倒下了！")
			# El 悬赏 de un 商人: al caer paga su oro, lo mate quien lo mate y aunque ya no esté en pie el 商人.
			if unidad.enemigo.tiene_recompensa():
				_cobrar_recompensa(unidad)
		if not unidad.es_personaje():
			# En una derrota no paga nada (de los enemigos caídos entonces no se dice nada).
			unidad.enemigo.quitar_recompensa()
		unidad_caida.emit(unidad)
		# Esa orden ha acabado el combate: ya está todo dicho (los demás caídos los ha contado ella).
		if fase != Fase.EN_CURSO:
			return
	if _vivas(personajes).is_empty():
		_terminar(false)
	elif _vivas(enemigos).is_empty():
		_terminar(true)


## El efecto de líder, al día (si el líder sigue en pie y lo tiene desbloqueado): lo que da a cada compañero en
## pie (ataque, defensa, odio y daño de más o de menos) y lo que gana él por cómo están sus compañeros (ataque y
## velocidad: el 狂战士); a los caídos, nada. Se llama tras cada acción (también al empezar la batalla, antes de los
## primeros enfriamientos) y cuando cambian los stats de alguien (Jugador.stats_cambiados: el cambio de forma del
## 重装骑士, en el acto, aunque sea en mitad del golpe de un enemigo). Las vidas solo cambian dentro de una acción, así
## que tras cada una está al día. (El reparto de los golpes del 坦克 y la respuesta a los críticos del 刺客 se miran en
## el momento: _lider_que_reparte(), _responder_a_los_criticos().)
func _repartir_efecto_de_lider() -> void:
	var ataque := 0.0
	var defensa := 0.0
	var cambio_de_odio := 0.0
	var bono_dano := 0.0
	var reduccion_dano := 0.0
	var ataque_propio := 0.0
	var velocidad_propia := 0.0
	var critico_propio := 0.0
	var dano_critico_propio := 0.0
	if _lider_activo():
		ataque = lider.clase.ataque_para_companeros(lider.jugador)
		defensa = lider.clase.defensa_para_companeros(lider.jugador)
		cambio_de_odio = lider.clase.odio_para_companeros(lider.jugador)
		bono_dano = lider.clase.bono_dano_para_companeros(lider.jugador)
		reduccion_dano = lider.clase.reduccion_dano_para_companeros(lider.jugador)
		var companeros := companeros_del_lider()
		ataque_propio = lider.clase.ataque_del_propio_lider(lider.jugador, companeros)
		velocidad_propia = lider.clase.velocidad_del_propio_lider(lider.jugador, companeros)
		critico_propio = lider.clase.critico_del_propio_lider(lider.jugador, companeros)
		dano_critico_propio = lider.clase.dano_critico_del_propio_lider(lider.jugador, companeros)
	for personaje in personajes:
		if personaje == lider:
			personaje.clase.ataque_de_equipo = ataque_propio
			personaje.clase.defensa_de_equipo = 0.0
			personaje.clase.bono_dano_de_equipo = 0.0
			personaje.clase.reduccion_dano_de_equipo = 0.0
			personaje.clase.critico_de_equipo = critico_propio
			personaje.clase.dano_critico_de_equipo = dano_critico_propio
			personaje.odio_de_equipo = 0.0
			personaje.velocidad_de_equipo = velocidad_propia
			continue
		var recibe := personaje.viva()
		personaje.clase.ataque_de_equipo = ataque if recibe else 0.0
		personaje.clase.defensa_de_equipo = defensa if recibe else 0.0
		personaje.clase.bono_dano_de_equipo = bono_dano if recibe else 0.0
		personaje.clase.reduccion_dano_de_equipo = reduccion_dano if recibe else 0.0
		personaje.clase.critico_de_equipo = 0.0
		personaje.clase.dano_critico_de_equipo = 0.0
		personaje.odio_de_equipo = cambio_de_odio if recibe else 0.0
		personaje.velocidad_de_equipo = 0.0


## Si el efecto de líder vale ahora: hay líder, sigue en pie y lo tiene desbloqueado.
func _lider_activo() -> bool:
	return lider != null and lider.viva() and lider.jugador.efecto_de_lider_desbloqueado


## Los Jugador de los compañeros del líder (todos los demás del equipo, en pie o caídos), en el orden del equipo: lo que
## miran ClaseJugador.ataque_del_propio_lider() y velocidad_del_propio_lider(). Sin líder, todos.
func companeros_del_lider() -> Array[Jugador]:
	var companeros: Array[Jugador] = []
	for personaje in personajes:
		if personaje != lider:
			companeros.append(personaje.jugador)
	return companeros


## Duelo.lider_que_reparte: el duelo del líder con el enemigo de `posicion_enemigo` si el líder se queda ahora
## una parte de los golpes al personaje de `posicion_personaje` (el efecto está activo, no es él y su clase
## reparte: ClaseJugador.parte_de_dano_de_companeros()); null si no.
func _lider_que_reparte(posicion_personaje: int, posicion_enemigo: int) -> Duelo:
	if _parte_que_se_queda_el_lider(personajes[posicion_personaje]) <= 0.0:
		return null
	return duelo_entre(lider, enemigos[posicion_enemigo])


## El % de los golpes a `personaje` que se queda ahora el líder (0 si ninguno).
func _parte_que_se_queda_el_lider(personaje: Unidad) -> float:
	if not _lider_activo() or personaje == lider or not personaje.viva():
		return 0.0
	return lider.clase.parte_de_dano_de_companeros(lider.jugador)


## 放剧情杀(): el jefe de una derrota de guion deja a los personajes a 0 sin mirar acierto, defensa,
## reducciones ni escudo.
func _lanzar_derrota_forzada() -> void:
	_derrota_forzada_lanzada = true
	for personaje in _vivas(personajes):
		var duelo := duelo_entre(personaje, jefe_invencible)
		duelo.decir("{敌人名字}使用了【{剧情杀招式名字}】！", {"剧情杀招式名字": Datos.cadena(Datos.S_RUTAS, "剧情杀招式名字")})
		var dano := personaje.jugador.vida + personaje.jugador.escudo
		personaje.jugador.escudo = 0.0
		personaje.jugador.vida = 0.0
		duelo.decir("你受到了{上色(round(伤害), '伤害')}点伤害！", {"伤害": dano})
	_tras_accion(jefe_invencible)


## 清空战斗状态() de cada personaje (capas, escudo…; la energía se queda) y fin. Una sola vez.
func _terminar(ha_ganado: bool) -> void:
	if fase == Fase.TERMINADO:
		return
	victoria = ha_ganado
	fase = Fase.TERMINADO
	# Con el combate acabado ya no se revive a nadie (efecto de líder del 商人), y lo que dura «hasta que muere o acaba el combate»
	# se acaba: el 悬赏 y los aturdimientos.
	_por_revivir.clear()
	for unidad in personajes + enemigos:
		unidad.segundos_aturdida = 0.0
		if not unidad.es_personaje():
			unidad.enemigo.quitar_recompensa()
	for personaje in personajes:
		Duelo.limpiar_estado(personaje.jugador, personaje.clase)
		# Lo que el líder le daba a la velocidad (el del propio 狂战士 líder) se acaba con el combate, como su
		# ataque_de_equipo, que quita limpiar_estado().
		personaje.velocidad_de_equipo = 0.0
	_desconectar()
	estado_cambiado.emit()
	combate_terminado.emit(victoria)


# ---------------------------------------------------------------------------------------------
# Duelos y objetivos
# ---------------------------------------------------------------------------------------------

## A quién va ahora `enemigo`: el que sorteó la última vez que fue a actuar, si sigue en pie (null si no
## o si aún no ha actuado). No tira dados: el sorteo es elegir_objetivo().
func objetivo_de(enemigo: Unidad) -> Unidad:
	var objetivo := enemigo.objetivo
	if objetivo != null and objetivo.viva() and objetivo.esta_en_el_campo():
		return objetivo
	return null


## A quién va `enemigo` en esta acción: sorteo por odio entre los personajes en pie (Odio.elegir(): una
## tirada; con uno solo, ninguna). Lo llama IAATB cada vez que el enemigo va a actuar (respuesta T4).
func elegir_objetivo(enemigo: Unidad) -> Unidad:
	return odio.elegir(enemigo, personajes_en_pie(), azar)


## Los personajes vivos y en el campo, en el orden en que se añadieron.
func personajes_en_pie() -> Array[Unidad]:
	var en_pie: Array[Unidad] = []
	for personaje in personajes:
		if personaje.viva() and personaje.esta_en_el_campo():
			en_pie.append(personaje)
	return en_pie


## El odio de `personaje` para `enemigo` ahora (los dos en el campo; ver Odio).
func odio_de(personaje: Unidad, enemigo: Unidad) -> float:
	return odio.odio(personaje, enemigo)


## Para la pantalla: la probabilidad de cada personaje en pie de ser el elegido de `enemigo` la próxima
## vez que actúe, en el orden de personajes_en_pie().
func probabilidades_de_objetivo(enemigo: Unidad) -> Array[float]:
	return odio.probabilidades(enemigo, personajes_en_pie())


## Para la pantalla: la línea de estado de un personaje, {zh, es, en} por efecto: los de su clase, lo que
## le queda a su escudo si se acaba con el tiempo y el efecto de líder: a un compañero, si el líder le da algo; al
## líder, si gana algo él (el 狂战士, el gagagugu).
func textos_estado(personaje: Unidad) -> Array[Dictionary]:
	var textos := personaje.clase.textos_estado(duelo_propio(personaje))
	var clase := personaje.clase
	if clase.segundos_escudo > 0.0 and personaje.jugador.escudo > 0.0:
		textos.append(Idioma.formatear("护盾:还剩{剩余秒数}秒", {"剩余秒数": TextoEstado.segundos_que_quedan(clase.segundos_escudo)}))
	if personaje == lider:
		if clase.ataque_de_equipo > 0.0 or personaje.velocidad_de_equipo > 0.0:
			textos.append(Idioma.formatear("队长效果:攻击力+{上色(数值文字(队长攻击力), '伤害')},速度+{数值文字(队长速度)}", {
				"队长攻击力": clase.ataque_de_equipo,
				"队长速度": personaje.velocidad_de_equipo,
			}))
		if clase.critico_de_equipo > 0.0 or clase.dano_critico_de_equipo > 0.0:
			# Lo que gana de verdad (el gagagugu, con el tope de su pasiva: lo que pasa va al daño crítico).
			textos.append(Idioma.formatear("队长效果:暴击率+{上色(数值文字(队长暴击率), '暴击率')},暴击伤害+{上色(数值文字(队长暴击伤害), '暴击伤害')}", {
				"队长暴击率": clase.critico_del_lider_en_combate(personaje.jugador),
				"队长暴击伤害": clase.dano_critico_del_lider_en_combate(personaje.jugador),
			}))
	elif clase.ataque_de_equipo <= 0.0 and clase.defensa_de_equipo > 0.0:
		textos.append(Idioma.formatear("队长效果:防御力+{上色(数值文字(队长防御力), '防御')}", {"队长防御力": clase.defensa_de_equipo}))
	elif clase.ataque_de_equipo > 0.0 or clase.defensa_de_equipo > 0.0:
		textos.append(Idioma.formatear("队长效果:攻击力+{上色(round(队长攻击力, 1), '伤害')},防御力+{上色(round(队长防御力, 1), '防御')}", {
			"队长攻击力": clase.ataque_de_equipo,
			"队长防御力": clase.defensa_de_equipo,
		}))
	if personaje.odio_de_equipo != 0.0:
		textos.append(Idioma.formatear("队长效果:嘲讽值{数值文字(队长嘲讽)}%", {"队长嘲讽": personaje.odio_de_equipo}))
	if clase.bono_dano_de_equipo > 0.0:
		textos.append(Idioma.formatear("队长效果:造成的伤害+{上色(数值文字(队长伤害加成), '伤害')}%", {"队长伤害加成": clase.bono_dano_de_equipo}))
	if clase.reduccion_dano_de_equipo > 0.0:
		textos.append(Idioma.formatear("队长效果:受到的伤害-{上色(数值文字(队长伤害减免), '伤害')}%", {"队长伤害减免": clase.reduccion_dano_de_equipo}))
	var parte_del_lider := _parte_que_se_queda_el_lider(personaje)
	if parte_del_lider > 0.0:
		textos.append(Idioma.formatear("队长效果:{队长}替你承受{数值文字(承受比例)}%的伤害", {
			"队长": Idioma.nombre_tres(lider.jugador.clase),
			"承受比例": parte_del_lider,
		}))
	if personaje.aturdida():
		textos.append(_texto_aturdida(personaje))
	return textos


## Para la pantalla: la línea de estado de un enemigo, {zh, es, en} por efecto: los suyos (TextoEstado.estados_enemigo(): 嗜血,
## la defensa rota, el 悬赏…) y lo que le queda aturdido.
func textos_estado_enemigo(unidad: Unidad) -> Array[Dictionary]:
	var textos := TextoEstado.estados_enemigo(unidad.enemigo)
	if unidad.aturdida():
		textos.append(_texto_aturdida(unidad))
	return textos


## «眩晕(还剩X秒)»: lo que le queda aturdida, en décimas hacia arriba (los aturdimientos son cortos).
static func _texto_aturdida(unidad: Unidad) -> Dictionary:
	return Idioma.formatear("眩晕(还剩{数值文字(剩余秒数)}秒)", {"剩余秒数": TextoEstado.decimas_que_quedan(unidad.segundos_aturdida)})


## El oro extra que se aplica al oro que gana el equipo, en % (获得金币()): el del líder, los de los demás no cuentan (regla del
## usuario del 2026-12-05), aunque haya caído; sin líder (solo en las pruebas), el del primero del equipo.
func oro_extra_del_equipo() -> float:
	var quien := lider if lider != null else (personajes[0] if not personajes.is_empty() else null)
	return quien.jugador.extra_monedas if quien != null else 0.0


## 获得金币(数量): el equipo gana oro (lo de `personaje`, para el registro): con el oro extra del equipo, redondeado como el
## round() de Python, entra en la bolsa y se avisa con la línea del original. Devuelve lo ganado. (Los talentos que suben el
## oro, 天赋加成("额外获得金币"), irán con ellos: fase 13.)
func ganar_monedas(cantidad: float, personaje: Unidad) -> int:
	var ganadas := Idioma.redondear(cantidad * (1.0 + oro_extra_del_equipo() / 100.0))
	monedas += ganadas
	monedas_cambiadas.emit(monedas)
	mensaje.emit(Idioma.formatear(">> 获得了{上色(数量, '金币')}枚金币！（当前持有金币: {上色(当前持有金币, '金币')}G）",
			{"数量": ganadas, "当前持有金币": monedas}), personaje)
	return ganadas


## El enemigo de `unidad` cae con un 悬赏: el equipo cobra su oro (en el registro, del 商人 que lo puso) y se le quita.
func _cobrar_recompensa(unidad: Unidad) -> void:
	var enemigo := unidad.enemigo
	var de := _personaje_de(enemigo.recompensa_de)
	var oro := enemigo.recompensa_oro
	enemigo.quitar_recompensa()
	mensaje.emit(Idioma.formatear(">> 悬赏完成！"), de)
	ganar_monedas(oro, de)


## Para la pantalla: los compañeros caídos a los que aún se puede revivir pagando (el efecto de líder del 商人), en el orden en
## que cayeron, con lo que cuesta cada uno y los segundos que quedan.
func revivibles() -> Array[Caida]:
	var ofrecidas: Array[Caida] = []
	if fase != Fase.EN_CURSO or not _lider_activo():
		return ofrecidas
	for caida in _por_revivir:
		# Sin oro bastante no se ofrece (N16); si la bolsa sube antes de que se acaben sus segundos, sí.
		if monedas >= caida.precio:
			ofrecidas.append(caida)
	return ofrecidas


## Revive a `personaje` pagando de la bolsa (efecto de líder: ClaseJugador.segundos_para_revivir()…). false, sin cambiar nada, si
## no se puede (no está entre los revivibles, no hay oro bastante, el líder ya no está en pie…). Vuelve a la casilla donde cayó
## o a la libre más cercana, con el % de su vida máxima que dé el líder, la energía que tenía, su estado de clase limpio (como
## al empezar un combate, pero sin lo que cambia de un combate a otro: ClaseJugador.al_empezar_el_combate()) y el enfriamiento
## entero. No gasta la acción del líder.
func revivir(personaje: Unidad) -> bool:
	if fase != Fase.EN_CURSO or not _lider_activo():
		return false
	var caida: Caida = null
	for una in _por_revivir:
		if una.personaje == personaje:
			caida = una
	if caida == null or monedas < caida.precio:
		return false
	var esquina := campo.esquina_libre_cercana(personaje, caida.casilla)
	if esquina == Unidad.FUERA:
		return false
	_por_revivir.erase(caida)
	_revividas[personaje] = int(_revividas.get(personaje, 0)) + 1
	# Primero, todo en su sitio (en el campo, con el enfriamiento entero y el estado limpio); luego la vida, el oro y los avisos:
	# quien se entere de algo (y dé una orden) ya lo ve como debe.
	var jugador := personaje.jugador
	campo.poner(personaje, esquina)
	personaje.empezar_enfriamiento()
	Duelo.limpiar_estado(jugador, personaje.clase)
	jugador.vida = jugador.vida_maxima() * lider.clase.vida_al_revivir(lider.jugador) / 100.0
	monedas -= caida.precio
	monedas_cambiadas.emit(monedas)
	mensaje.emit(Idioma.formatear(">> 队长效果：花了{上色(花费, '金币')}G，{队友}复活了！（当前持有金币: {上色(当前持有金币, '金币')}G）", {
		"花费": caida.precio,
		"队友": Idioma.nombre_tres(jugador.clase),
		"当前持有金币": monedas,
	}), lider)
	unidad_revivida.emit(personaje)
	_repartir_efecto_de_lider()
	estado_cambiado.emit()
	return true


## Ha caído `personaje` (estaba en `casilla`): una caída más del equipo y, si el líder revive (ClaseJugador.segundos_para_revivir():
## el 商人) y puede con él (no es el propio líder ni lo ha revivido ya las veces que puede), se apunta para revivirlo, con el
## precio fijado ya, con las caídas del equipo de antes. Si es el líder, se acaban todas (su efecto se acaba al caer).
func _apuntar_caida(personaje: Unidad, casilla: Vector2i, quedan_enemigos: bool) -> void:
	var caidas_de_antes := _caidas_del_equipo
	_caidas_del_equipo += 1
	if personaje == lider:
		_por_revivir.clear()
		return
	# Con la misma acción se acaba el combate (ya no queda ningún enemigo en pie): ya no hay a quién revivir.
	if not quedan_enemigos or not _lider_activo():
		return
	var segundos := lider.clase.segundos_para_revivir(lider.jugador)
	if segundos <= 0.0 or int(_revividas.get(personaje, 0)) >= lider.clase.veces_que_revive_a_cada_uno(lider.jugador):
		return
	var precio := lider.clase.precio_de_revivir(lider.jugador, caidas_de_antes)
	_por_revivir.append(Caida.new(personaje, casilla, segundos, precio))
	if monedas < precio:
		return
	mensaje.emit(Idioma.formatear(">> 队长效果：{数值文字(秒数)}秒内花{上色(花费, '金币')}G可以复活{队友}。", {
		"秒数": segundos,
		"花费": precio,
		"队友": Idioma.nombre_tres(personaje.jugador.clase),
	}), lider)


## La unidad del equipo de `jugador` (null si no es de este combate).
func _personaje_de(jugador: Jugador) -> Unidad:
	for personaje in personajes:
		if personaje.jugador == jugador:
			return personaje
	return null


## El duelo de `personaje` contra `enemigo` (el mismo durante todo el combate).
func duelo_entre(personaje: Unidad, enemigo: Unidad) -> Duelo:
	var de_este: Dictionary = _duelos.get(personaje, {})
	if not de_este.has(enemigo):
		de_este[enemigo] = _nuevo_duelo(personaje, enemigo)
		_duelos[personaje] = de_este
	return de_este[enemigo]


## Lo que el personaje se hace a sí mismo (sin enemigo).
func duelo_propio(personaje: Unidad) -> Duelo:
	if not _duelos_propios.has(personaje):
		_duelos_propios[personaje] = _nuevo_duelo(personaje, null)
	return _duelos_propios[personaje]


## Una línea de lo que hace un enemigo sin pegar a nadie (se mueve, se calma, cae…): no es de ningún
## duelo, así que sale sin personaje. Lleva lo que esos textos usan del duelo: el nombre del enemigo.
func _decir_del_enemigo(unidad: Unidad, clave: String, locales: Dictionary = {}) -> void:
	var enemigo := unidad.enemigo
	var entorno := {
		"敌人名字": enemigo.nombre,
		"敌人名字文字": func(_argumentos: Array, codigo: String) -> String: return enemigo.nombre_mostrado(codigo),
	}
	entorno.merge(locales, true)
	mensaje.emit(Idioma.formatear(clave, entorno), null)


## Un duelo nuevo (`enemigo` = null: el del personaje consigo mismo). Sus líneas salen por `mensaje`
## con el personaje, y sus golpes que aciertan suben el odio. Se atan las posiciones en `personajes` y
## `enemigos` (como en _conectar_personaje()), que no cambian en todo el combate.
func _nuevo_duelo(personaje: Unidad, enemigo: Unidad) -> Duelo:
	var duelo := Duelo.new(personaje.jugador, personaje.clase, enemigo.enemigo if enemigo != null else null, azar)
	duelo.segundos_por_turno = segundos_por_turno
	var posicion := personajes.find(personaje)
	duelo.mensaje.connect(_al_decir_en_un_duelo.bind(posicion))
	duelo.depuracion.connect(_al_depurar_en_un_duelo.bind(posicion))
	duelo.contramedida_ia.connect(contramedida_ia.emit)
	# Un Callable a un método de este objeto no lo ata (solo guarda quién es): el duelo puede tenerlo.
	duelo.alrededor = _duelos_alrededor.bind(posicion)
	duelo.gastar_la_accion = _gastar_la_accion_de.bind(posicion)
	duelo.al_alcance = _duelos_al_alcance.bind(posicion)
	duelo.acortar_enfriamiento = _acortar_enfriamiento_de.bind(posicion)
	if enemigo != null:
		var posicion_enemigo := enemigos.find(enemigo)
		duelo.golpe_acertado.connect(_al_acertar.bind(posicion, posicion_enemigo))
		duelo.dano_extra_hecho.connect(_al_danar_sin_golpe.bind(posicion_enemigo))
		duelo.lider_que_reparte = _lider_que_reparte.bind(posicion, posicion_enemigo)
		duelo.aturdir = _aturdir_enemigo.bind(posicion_enemigo)
		duelo.poner_recompensa = _poner_recompensa.bind(posicion, posicion_enemigo)
	return duelo


## Duelo.aturdir: aturde al enemigo de `posicion_enemigo` (Unidad.aturdir()), si sigue en pie. true si le cambia el aturdimiento.
func _aturdir_enemigo(segundos: float, posicion_enemigo: int) -> bool:
	var unidad := enemigos[posicion_enemigo]
	return unidad.viva() and unidad.aturdir(segundos)


## Duelo.acortar_enfriamiento: le quita al personaje de `posicion` el `porcentaje` % de lo que le queda de enfriamiento (listo,
## nada); con `del_que_empieza` (el que está actuando: el 被动1 del 商人 sobre sí mismo), del enfriamiento que empieza al acabar su
## acción (Unidad.recorte_del_proximo_enfriamiento). true si le quita algo.
func _acortar_enfriamiento_de(porcentaje: float, del_que_empieza: bool, posicion: int) -> bool:
	var personaje := personajes[posicion]
	if del_que_empieza:
		personaje.recorte_del_proximo_enfriamiento = porcentaje
		return true
	if personaje.enfriamiento <= 0.0:
		return false
	personaje.enfriamiento *= 1.0 - porcentaje / 100.0
	return true


## Duelo.poner_recompensa: el 悬赏 del personaje de `posicion` pasa al enemigo de `posicion_enemigo` (con `dano_de_mas` %,
## `aturdimiento` s y `oro`); se lo quita antes al que lo tuviera de él. Devuelve ese enemigo (null si no había otro).
func _poner_recompensa(dano_de_mas: float, aturdimiento: float, oro: float, posicion: int, posicion_enemigo: int) -> Enemigo:
	var quien := personajes[posicion].jugador
	var nuevo := enemigos[posicion_enemigo].enemigo
	var anterior: Enemigo = null
	for unidad in enemigos:
		if unidad.enemigo != nuevo and unidad.enemigo.recompensa_de == quien:
			unidad.enemigo.quitar_recompensa()
			anterior = unidad.enemigo
	nuevo.poner_recompensa(quien, dano_de_mas, aturdimiento, oro)
	return anterior


## El enemigo de `posicion_enemigo` ha recibido daño de un personaje (un golpe que acierta o daño extra): si tiene un 悬赏 que
## aturde (la pasiva 2 de su 商人), se aturde (se queda el más largo), con un aviso de depuración si le cambia.
func _aturdir_por_recompensa(posicion_enemigo: int) -> void:
	var unidad := enemigos[posicion_enemigo]
	var enemigo := unidad.enemigo
	if not enemigo.tiene_recompensa() or enemigo.recompensa_aturdimiento <= 0.0 or not unidad.viva():
		return
	if unidad.aturdir(enemigo.recompensa_aturdimiento):
		var entorno := {
			"敌人名字": enemigo.nombre,
			"敌人名字文字": func(_argumentos: Array, codigo: String) -> String: return enemigo.nombre_mostrado(codigo),
			"技能": Idioma.nombre_tres(enemigo.recompensa_de.nombre_habilidad(Jugador.Ranura.PASIVA_2)),
			"秒数": enemigo.recompensa_aturdimiento,
		}
		depuracion.emit(Idioma.formatear(">> {技能}：{敌人名字}眩晕了{数值文字(秒数)}秒。", entorno), _personaje_de(enemigo.recompensa_de))


func _al_danar_sin_golpe(_dano: float, posicion_enemigo: int) -> void:
	_aturdir_por_recompensa(posicion_enemigo)


func _al_decir_en_un_duelo(texto: Dictionary, posicion: int) -> void:
	mensaje.emit(texto, personajes[posicion])


func _al_depurar_en_un_duelo(texto: Dictionary, posicion: int) -> void:
	depuracion.emit(texto, personajes[posicion])


## Duelo.gastar_la_accion: la acción de varios toques del personaje de `posicion` se ha acabado sola (la definitiva del
## gagagugu): empieza su enfriamiento y se mira lo de siempre, como tras cualquier acción. Si el combate ya no sigue, si ha
## caído o si ya se está enfriando, nada.
func _gastar_la_accion_de(posicion: int) -> void:
	var personaje := personajes[posicion]
	if fase != Fase.EN_CURSO or not personaje.viva() or personaje.enfriamiento > 0.0:
		return
	_gastar_accion(personaje)
	estado_cambiado.emit()


## Duelo.duelos_alrededor(): los duelos del personaje de `posicion` con los enemigos en pie del cuadrado de
## `lado` × `lado` casillas centrado en él, en el orden de `enemigos`.
func _duelos_alrededor(lado: int, posicion: int) -> Array[Duelo]:
	var personaje := personajes[posicion]
	var duelos: Array[Duelo] = []
	for enemigo in enemigos:
		if enemigo.viva() and enemigo.esta_en_el_campo() and Campo.en_area(personaje, enemigo, lado):
			duelos.append(duelo_entre(personaje, enemigo))
	return duelos


## Un golpe de un personaje acertó a un enemigo: un golpe seguido más para el odio de esa pareja; con el efecto de líder
## activo, el líder hace en el acto lo suyo con cada golpe del equipo, también con los suyos
## (ClaseJugador.tras_golpe_del_equipo(): el 拳脚武师 le rompe la defensa); y si fue crítico de un compañero del líder, se
## apunta para que el líder responda al acabar la acción.
func _al_acertar(_dano: float, critico: bool, posicion_personaje: int, posicion_enemigo: int) -> void:
	odio.registrar_golpe(personajes[posicion_personaje], enemigos[posicion_enemigo])
	_aturdir_por_recompensa(posicion_enemigo)
	if _lider_activo():
		lider.clase.tras_golpe_del_equipo(duelo_entre(lider, enemigos[posicion_enemigo]), personajes[posicion_personaje].jugador)
	if critico and personajes[posicion_personaje] != lider:
		_criticos_de_companeros.append([posicion_personaje, posicion_enemigo])


## Duelo.al_alcance: los duelos del personaje de `posicion` con los enemigos vivos a su alcance, el más cercano primero
## (Campo.distancia(); a igualdad, el que salió antes, por su orden en `enemigos`).
func _duelos_al_alcance(posicion: int) -> Array[Duelo]:
	var personaje := personajes[posicion]
	var al_alcance: Array[Unidad] = []
	for enemigo in _vivas(enemigos):
		if enemigo.esta_en_el_campo() and campo.alcanza(personaje, enemigo):
			al_alcance.append(enemigo)
	al_alcance.sort_custom(func(a: Unidad, b: Unidad) -> bool:
		var hasta_a := Campo.distancia(personaje, a)
		var hasta_b := Campo.distancia(personaje, b)
		return hasta_a < hasta_b or (hasta_a == hasta_b and enemigos.find(a) < enemigos.find(b)))
	var duelos: Array[Duelo] = []
	for enemigo in al_alcance:
		duelos.append(duelo_entre(personaje, enemigo))
	return duelos


static func _vivas(unidades: Array[Unidad]) -> Array[Unidad]:
	var vivas: Array[Unidad] = []
	for unidad in unidades:
		if unidad.viva():
			vivas.append(unidad)
	return vivas


# ---------------------------------------------------------------------------------------------
# Reenvío de señales
# ---------------------------------------------------------------------------------------------

## Las señales de un personaje (por su posición en `personajes`) y de un enemigo (en `enemigos`) se
## reenvían con la unidad. Se ata la posición y no la unidad: atada, la unidad (que guarda su Jugador
## o su Enemigo) quedaría dentro de las señales de este, y ninguno de los dos se liberaría nunca.
func _conectar_personaje(posicion: int) -> void:
	var jugador := personajes[posicion].jugador
	_conectar(jugador.vida_cambiada, _al_cambiar_vida.bind(true, posicion))
	_conectar(jugador.escudo_cambiado, _al_cambiar_escudo.bind(true, posicion))
	_conectar(jugador.energia_cambiada, _al_cambiar_energia.bind(true, posicion))
	_conectar(jugador.stats_cambiados, _al_cambiar_stats)


func _conectar_enemigo(posicion: int) -> void:
	var enemigo := enemigos[posicion].enemigo
	_conectar(enemigo.vida_cambiada, _al_cambiar_vida.bind(false, posicion))
	_conectar(enemigo.escudo_cambiado, _al_cambiar_escudo.bind(false, posicion))
	_conectar(enemigo.energia_cambiada, _al_cambiar_energia.bind(false, posicion))


## Siempre con métodos de este objeto: si el combate se deja a medias (sin llegar a _desconectar()),
## Godot suelta solo esas conexiones al liberarlo; las de otro tipo (p. ej. `estado_cambiado.emit`) se
## quedarían colgadas en el Jugador.
func _conectar(senal: Signal, llamada: Callable) -> void:
	senal.connect(llamada)
	_conexiones.append([senal, llamada])


## Al acabar se sueltan: Jugador y Enemigo duran más que el combate, que ya no tiene nada que contar.
func _desconectar() -> void:
	for conexion in _conexiones:
		var senal: Signal = conexion[0]
		if senal.is_connected(conexion[1]):
			senal.disconnect(conexion[1])
	_conexiones.clear()


func _unidad(de_personaje: bool, posicion: int) -> Unidad:
	return personajes[posicion] if de_personaje else enemigos[posicion]


func _al_cambiar_vida(vida: float, vida_max: float, de_personaje: bool, posicion: int) -> void:
	vida_cambiada.emit(_unidad(de_personaje, posicion), vida, vida_max)


func _al_cambiar_escudo(escudo: float, de_personaje: bool, posicion: int) -> void:
	escudo_cambiado.emit(_unidad(de_personaje, posicion), escudo)


func _al_cambiar_energia(energia: float, energia_max: float, de_personaje: bool, posicion: int) -> void:
	energia_cambiada.emit(_unidad(de_personaje, posicion), energia, energia_max)


## Cambiaron los stats de un personaje: si es el líder, lo que da cambia con ellos.
func _al_cambiar_stats() -> void:
	if fase == Fase.EN_CURSO:
		_repartir_efecto_de_lider()
	estado_cambiado.emit()

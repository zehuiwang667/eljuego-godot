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
##     var guerrero := combate.anadir_personaje(jugador)
##     combate.anadir_enemigos(encuentro.enemigos, piso)   # al azar en las 2 últimas columnas
##     combate.colocar(guerrero, Vector2i(0, 2))            # el jugador elige su casilla
##     combate.empezar()                                     # cuenta atrás de 3 s
##     combate.avanzar(delta)                                # cada fotograma
##     combate.ordenar(guerrero, Duelo.Accion.BASICO, enemigo)
##
## EL TIEMPO. avanzar(segundos_reales) suma segundos_reales × multiplicador al reloj de juego y lo
## gasta en pasos fijos de PASO segundos: con la misma semilla y las mismas órdenes en los mismos
## pasos sale el mismo combate, vaya el reloj a la velocidad que vaya. La cuenta atrás del principio
## es en tiempo real: sirve para mirar el campo y el multiplicador no la acorta (decisión mía). Al
## acabar, todos empiezan con el enfriamiento lleno: enfriamiento = 5 s / (velocidad / 100), y lo mismo
## tras cada acción (usar una habilidad o moverse). Lo que en el original dura turnos dura 5 s por
## turno (嗜血, el enfriamiento de 变硬); el 剧情杀 de una derrota de guion llega a los 30 s.
##
## En cada paso: corren los efectos con duración y los enfriamientos (quien acaba el suyo avisa con
## unidad_lista); llega el 剧情杀 si toca; actúan, por orden, los enemigos que estén listos; y se avisa
## con reloj_avanzado. Un personaje listo espera órdenes (el tiempo sigue corriendo).
##
## En la fase 7 hay un solo personaje (战士). PENDIENTE: equipo y odio (fase 8), las cuentas atrás de
## las otras clases (fase 9: su fin_de_turno() no se llama aquí), IA nueva (fase 11), pociones (fase 12).

## Una línea del registro del combate, en los tres idiomas: {zh, es, en}.
signal mensaje(texto: Dictionary)
## Depuración: ver Duelo.contramedida_ia.
signal contramedida_ia(texto: Dictionary)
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

var _pasos: int = 0
var _acumulado: float = 0.0
var _derrota_forzada_lanzada: bool = false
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
## Registro; empieza sin nada de combate (清空战斗状态).
func anadir_personaje(jugador: Jugador) -> Unidad:
	if fase != Fase.COLOCACION:
		push_error("CombateATB.anadir_personaje(): el combate ya ha empezado")
		return null
	var unidad := Unidad.de_personaje(jugador, Registro.crear_clase(jugador.clase))
	personajes.append(unidad)
	_conectar_personaje(personajes.size() - 1)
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
		_acumulado += segundos_reales * multiplicador
		while _acumulado >= PASO - MARGEN and fase == Fase.EN_CURSO:
			_acumulado -= PASO
			_paso()


static func _segundos_enteros(segundos: float) -> int:
	return ceili(segundos - MARGEN)


func _empezar_batalla() -> void:
	fase = Fase.EN_CURSO
	tiempo = 0.0
	_pasos = 0
	_acumulado = 0.0
	for unidad in _vivas(personajes) + _vivas(enemigos):
		unidad.enfriamiento = unidad.enfriamiento_completo()
	mensaje.emit(Idioma.formatear("战斗开始！"))
	batalla_empezada.emit()
	# Como el bucle del original, solo sigue si hay alguien vivo en cada lado.
	_tras_accion(null)


func _paso() -> void:
	_pasos += 1
	tiempo = _pasos * PASO
	# Lo que dura segundos: 嗜血 y el enfriamiento de 变硬.
	for unidad in _vivas(enemigos):
		var enemigo := unidad.enemigo
		if enemigo.segundos_endurecerse > 0.0:
			enemigo.segundos_endurecerse = _menos_un_paso(enemigo.segundos_endurecerse)
		if enemigo.segundos_sed_de_sangre > 0.0:
			enemigo.segundos_sed_de_sangre = _menos_un_paso(enemigo.segundos_sed_de_sangre)
			if enemigo.segundos_sed_de_sangre == 0.0:
				_duelo_del_enemigo(unidad).decir(">> {敌人名字}冷静下来了（嗜血结束了）。")
	# Los enfriamientos.
	for unidad in _vivas(personajes) + _vivas(enemigos):
		if fase != Fase.EN_CURSO:
			return
		if unidad.enfriamiento > 0.0:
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


## Los enemigos vivos a los que llega un golpe de `personaje`.
func objetivos_al_alcance(personaje: Unidad) -> Array[Unidad]:
	var al_alcance: Array[Unidad] = []
	for enemigo in _vivas(enemigos):
		if campo.alcanza(personaje, enemigo):
			al_alcance.append(enemigo)
	return al_alcance


## Las casillas a las que puede moverse `personaje` en una acción.
func destinos(personaje: Unidad) -> Array[Vector2i]:
	var lista: Array[Vector2i] = []
	lista.assign(campo.destinos(personaje).keys())
	return lista


## El jugador manda a `personaje` usar una acción (Duelo.Accion). Si va contra un enemigo
## (necesita_objetivo()), hay que dárselo en `objetivo`, vivo y a su alcance; si es sobre sí mismo,
## `objetivo` no se mira. true si se hizo (y empieza el enfriamiento); false si no se pudo (no está
## listo, no llega, falta energía, capas al máximo…): no gasta nada y puede mandar otra cosa.
func ordenar(personaje: Unidad, accion: int, objetivo: Unidad = null) -> bool:
	if not puede_actuar(personaje) or not Duelo.Accion.values().has(accion):
		return false
	var duelo: Duelo
	if necesita_objetivo(personaje, accion):
		if objetivo == null or not enemigos.has(objetivo) or not objetivo.viva() or not campo.alcanza(personaje, objetivo):
			return false
		duelo = duelo_entre(personaje, objetivo)
	else:
		duelo = duelo_propio(personaje)
	var hecha := duelo.usar(accion)
	if hecha:
		_gastar_accion(personaje)
	estado_cambiado.emit()
	return hecha


## El jugador manda a `personaje` moverse a `destino` (una de destinos()). Moverse gasta la acción.
func mover_personaje(personaje: Unidad, destino: Vector2i) -> bool:
	if not puede_actuar(personaje) or not campo.destinos(personaje).has(destino):
		return false
	mover_unidad(personaje, destino)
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
		_duelo_del_enemigo(unidad).decir("{敌人名字}走到了第{列}列第{行}行。", lugar)
	unidad_movida.emit(unidad, desde, destino)


func _gastar_accion(unidad: Unidad) -> void:
	unidad.enfriamiento = unidad.enfriamiento_completo()
	unidad_actuo.emit(unidad)
	_tras_accion(unidad)


# ---------------------------------------------------------------------------------------------
# Quién cae y cuándo se acaba
# ---------------------------------------------------------------------------------------------

## Lo que se mira tras cada acción (`actor` = quien actuó; null al empezar): la vida del jefe de una
## derrota de guion, quién ha caído (sale del campo) y si el combate se ha acabado. Como en el
## original, si caen los dos lados a la vez (自爆), pierde el jugador.
func _tras_accion(actor: Unidad) -> void:
	if fase != Fase.EN_CURSO:
		return
	# 一定输: el jefe no baja de 1. Tras una acción del personaje, con su aviso (como tras el turno del
	# jugador en 战斗事件()); tras una del enemigo, sin él.
	if jefe_invencible != null and jefe_invencible.enemigo.vida < 1.0:
		jefe_invencible.enemigo.vida = 1.0
		if actor != null and actor.es_personaje():
			_duelo_del_enemigo(jefe_invencible).decir(">> {敌人名字}只剩{上色(1, '生命')}点生命值了，可是怎么打都打不倒……")
	var enemigos_caidos: Array[Unidad] = []
	for unidad in personajes + enemigos:
		if unidad.esta_en_el_campo() and not unidad.viva():
			campo.quitar(unidad)
			unidad.enfriamiento = 0.0
			unidad.jugada_pendiente = Unidad.SIN_JUGADA
			if not unidad.es_personaje():
				enemigos_caidos.append(unidad)
			unidad_caida.emit(unidad)
	# Quien se entera de una caída puede dar una orden en el acto, y esa orden puede acabar el combate
	# (con sus mensajes): entonces ya está todo dicho.
	if fase != Fase.EN_CURSO:
		return
	if _vivas(personajes).is_empty():
		mensaje.emit(Idioma.formatear("你倒下了……"))
		_terminar(false)
		return
	var quedan := not _vivas(enemigos).is_empty()
	for i in enemigos_caidos.size():
		var duelo := _duelo_del_enemigo(enemigos_caidos[i])
		if not quedan and i == enemigos_caidos.size() - 1:
			duelo.decir("{敌人名字}倒下了！你赢下了这场战斗！")
		else:
			duelo.decir("{敌人名字}倒下了！")
	if not quedan:
		_terminar(true)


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
	for personaje in personajes:
		Duelo.limpiar_estado(personaje.jugador, personaje.clase)
	_desconectar()
	estado_cambiado.emit()
	combate_terminado.emit(victoria)


# ---------------------------------------------------------------------------------------------
# Duelos y objetivos
# ---------------------------------------------------------------------------------------------

## A quién va un enemigo. En la fase 7, al único personaje (el primero que siga en pie); en la 8,
## por odio.
func objetivo_de(_enemigo: Unidad) -> Unidad:
	for personaje in personajes:
		if personaje.viva() and personaje.esta_en_el_campo():
			return personaje
	return null


## El duelo de `personaje` contra `enemigo` (el mismo durante todo el combate).
func duelo_entre(personaje: Unidad, enemigo: Unidad) -> Duelo:
	var de_este: Dictionary = _duelos.get(personaje, {})
	if not de_este.has(enemigo):
		de_este[enemigo] = _nuevo_duelo(personaje, enemigo.enemigo)
		_duelos[personaje] = de_este
	return de_este[enemigo]


## Lo que el personaje se hace a sí mismo (sin enemigo).
func duelo_propio(personaje: Unidad) -> Duelo:
	if not _duelos_propios.has(personaje):
		_duelos_propios[personaje] = _nuevo_duelo(personaje, null)
	return _duelos_propios[personaje]


## Para lo que cuenta un enemigo sin pegar a nadie (se mueve, se calma, cae…): su duelo con el
## personaje al que va (o con el primero, si ya no queda ninguno).
func _duelo_del_enemigo(enemigo: Unidad) -> Duelo:
	var personaje := objetivo_de(enemigo)
	return duelo_entre(personaje if personaje != null else personajes[0], enemigo)


func _nuevo_duelo(personaje: Unidad, enemigo: Enemigo) -> Duelo:
	var duelo := Duelo.new(personaje.jugador, personaje.clase, enemigo, azar)
	duelo.segundos_por_turno = segundos_por_turno
	duelo.mensaje.connect(mensaje.emit)
	duelo.contramedida_ia.connect(contramedida_ia.emit)
	return duelo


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


func _al_cambiar_stats() -> void:
	estado_cambiado.emit()

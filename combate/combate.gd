class_name Combate
extends RefCounted
## Un combate por turnos entre el jugador y un enemigo: 战斗事件() del original convertido en
## máquina de estados. No toca ningún nodo: la interfaz llama a accion_jugador() y se entera de
## lo que pasa por las señales.
##
## Uso:
##     var combate := Combate.new(jugador)
##     combate.mensaje.connect(...)            # textos {zh, es, en} del registro
##     combate.empezar(Enemigo.generar(combate.azar, piso, nombre))
##     combate.accion_jugador(Combate.Accion.BASICO)
## El mismo objeto sirve para varios combates seguidos: basta volver a llamar a empezar().
##
## Una ronda, como en el original: acción del jugador → fin de su turno → ¿ganó? → turno del
## enemigo → fin de su turno → ¿perdió? → ¿ganó? → siguiente ronda.
##
## Lo que pasa en cada golpe (acierto, crítico, defensa, escudos, textos) no está aquí: es del Duelo
## de este combate (`duelo`), que comparte con el combate en tiempo real. Aquí solo van los turnos.
##
## PENDIENTE de 战斗事件() (fases siguientes): mochila/pociones, derrota de guion (一定输 y
## 剧情杀), jefes «instantánea» (快照), talentos (打赢以后(), 每回合恢复()) y recompensas.

signal combate_iniciado
## Le toca elegir al jugador. `numero_ronda` empieza en 1.
signal turno_jugador_iniciado(numero_ronda: int)
## El jugador ya actuó y va a actuar el enemigo.
signal turno_enemigo_iniciado(numero_ronda: int)
## Terminó el turno del enemigo (donde el original dibuja la línea separadora).
signal ronda_terminada(numero_ronda: int)
## `quien` es Combate.JUGADOR o Combate.ENEMIGO.
signal vida_cambiada(quien: StringName, vida: float, vida_max: float)
signal escudo_cambiado(quien: StringName, escudo: float)
signal energia_cambiada(quien: StringName, energia: float, energia_max: float)
## Cambió algo que no tiene señal propia: capas, enfriamientos, stats de combate…
signal estado_cambiado
## Una línea del registro del combate, en los tres idiomas: {zh, es, en}.
signal mensaje(texto: Dictionary)
## Depuración: ver Duelo.contramedida_ia.
signal contramedida_ia(texto: Dictionary)
signal combate_terminado(victoria: bool)

enum Fase { SIN_EMPEZAR, TURNO_JUGADOR, TURNO_ENEMIGO, TERMINADO }
## Las acciones del jugador: las del Duelo (los valores son las teclas [1]–[4] del original).
const Accion = Duelo.Accion

const JUGADOR := &"jugador"
const ENEMIGO := &"enemigo"

var jugador: Jugador
var enemigo: Enemigo
var clase: ClaseJugador
var azar: Azar
## El jugador contra el enemigo de este combate. Se crea en empezar().
var duelo: Duelo
var fase: Fase = Fase.SIN_EMPEZAR
## Ronda actual (1 = la primera). El turno del enemigo de la ronda N es su N-ésimo turno.
var ronda: int = 0
## Solo tiene sentido cuando fase == TERMINADO.
var victoria: bool = false
## Con false, tras turno_enemigo_iniciado el combate espera a que la interfaz llame a
## resolver_turno_enemigo() (para meter una pausa o una animación entre los dos turnos).
var turno_enemigo_automatico: bool = true


func _init(jugador_inicial: Jugador, azar_inicial: Azar = null) -> void:
	jugador = jugador_inicial
	azar = azar_inicial if azar_inicial != null else Azar.new()
	clase = _crear_clase(jugador.clase)
	jugador.vida_cambiada.connect(_al_cambiar_vida_jugador)
	jugador.escudo_cambiado.connect(_al_cambiar_escudo_jugador)
	jugador.energia_cambiada.connect(_al_cambiar_energia_jugador)
	jugador.stats_cambiados.connect(_al_cambiar_stats)


static func _crear_clase(clase_zh: String) -> ClaseJugador:
	match clase_zh:
		Jugador.CLASE_GUERRERO:
			return Guerrero.new()
		Jugador.CLASE_TANQUE:
			return Tanque.new()
		Jugador.CLASE_ASESINO:
			return Asesino.new()
		Jugador.CLASE_ESCUDERO_ESPINAS:
			return EscuderoDeEspinas.new()
	push_error("Combate: la clase «%s» todavía no está portada; se usa una clase sin habilidades" % clase_zh)
	return ClaseJugador.new()


# ---------------------------------------------------------------------------------------------
# Flujo del combate
# ---------------------------------------------------------------------------------------------

## Empieza un combate contra `nuevo_enemigo`. `nivel_ia_forzado` > 0 sustituye al nivel de IA
## que le tocó (el parámetro 智能等级 de 战斗事件()).
func empezar(nuevo_enemigo: Enemigo, nivel_ia_forzado: int = 0) -> void:
	if en_curso():
		push_error("Combate.empezar(): ya hay un combate en curso")
		return
	_soltar_enemigo()
	enemigo = nuevo_enemigo
	if nivel_ia_forzado > 0:
		enemigo.nivel_ia = nivel_ia_forzado
	enemigo.vida_cambiada.connect(_al_cambiar_vida_enemigo)
	enemigo.escudo_cambiado.connect(_al_cambiar_escudo_enemigo)
	enemigo.energia_cambiada.connect(_al_cambiar_energia_enemigo)
	duelo = Duelo.new(jugador, clase, enemigo, azar)
	duelo.mensaje.connect(mensaje.emit)
	duelo.contramedida_ia.connect(contramedida_ia.emit)
	limpiar_estado()
	ronda = 0
	victoria = false
	fase = Fase.SIN_EMPEZAR
	combate_iniciado.emit()
	# El bucle del original solo arranca si los dos están vivos.
	if jugador.vida <= 0.0:
		_terminar(false)
	elif enemigo.vida <= 0.0:
		_terminar(true)
	else:
		_empezar_turno_jugador()


func en_curso() -> bool:
	return fase == Fase.TURNO_JUGADOR or fase == Fase.TURNO_ENEMIGO


## El jugador elige una Accion. Devuelve true si la acción se hizo y consumió el turno; false si
## no se pudo (no es su turno, falta energía, capas al máximo…): en ese caso puede elegir otra.
func accion_jugador(accion: int) -> bool:
	if fase != Fase.TURNO_JUGADOR:
		return false
	if not Accion.values().has(accion):
		push_error("Combate.accion_jugador(): acción desconocida %d" % accion)
		return false
	var termina_turno := duelo.usar(accion)
	estado_cambiado.emit()
	if termina_turno:
		_terminar_turno_jugador()
	return termina_turno


## 大招能用(): para que la interfaz sepa si ofrecer la definitiva.
func definitiva_disponible() -> bool:
	return duelo.definitiva_disponible()


## Juega el turno del enemigo. Solo hay que llamarla a mano si turno_enemigo_automatico es false.
func resolver_turno_enemigo() -> void:
	if fase != Fase.TURNO_ENEMIGO:
		return
	# 敌人回合(): decide una casilla y usa la habilidad que tiene en ella.
	duelo.ejecutar_jugada_enemigo(duelo.decidir_jugada_enemigo())
	_fin_de_turno(ENEMIGO)
	estado_cambiado.emit()
	ronda_terminada.emit(ronda)
	if jugador.vida <= 0.0:
		# Si los dos caen a la vez (自爆), pierde el jugador.
		duelo.decir("你倒下了……")
		_terminar(false)
	elif enemigo.vida <= 0.0:
		_ganar()
	else:
		_empezar_turno_jugador()


func _empezar_turno_jugador() -> void:
	# Los recortes que hace 战斗事件() al principio de cada vuelta del bucle.
	enemigo.vida = clampf(enemigo.vida, 0.0, enemigo.vida_max)
	enemigo.precision_base = clampf(enemigo.precision_base, 0.0, 100.0)
	enemigo.prob_critico_base = clampf(enemigo.prob_critico_base, 0.0, 100.0)
	jugador.vida = clampf(jugador.vida, 0.0, jugador.vida_maxima())
	jugador.precision_base = clampf(jugador.precision_base, 0.0, 100.0)
	jugador.prob_critico_base = clampf(jugador.prob_critico_base, 0.0, 100.0)
	ronda += 1
	fase = Fase.TURNO_JUGADOR
	turno_jugador_iniciado.emit(ronda)


func _terminar_turno_jugador() -> void:
	_fin_de_turno(JUGADOR)
	if enemigo.vida <= 0.0:
		_ganar()
		return
	fase = Fase.TURNO_ENEMIGO
	turno_enemigo_iniciado.emit(ronda)
	if turno_enemigo_automatico:
		resolver_turno_enemigo()


func _ganar() -> void:
	duelo.decir("{敌人名字}倒下了！你赢下了这场战斗！")
	_terminar(true)


func _terminar(ha_ganado: bool) -> void:
	limpiar_estado()
	victoria = ha_ganado
	fase = Fase.TERMINADO
	combate_terminado.emit(victoria)


## 清空战斗状态(): ver Duelo.limpiar_estado().
func limpiar_estado() -> void:
	Duelo.limpiar_estado(jugador, clase)
	estado_cambiado.emit()


## 回合结束(): cuentas atrás de los efectos al acabar el turno de `quien`. Primero lo de la clase
## del jugador y después lo del enemigo, en el orden del original (los mensajes salen así).
func _fin_de_turno(quien: StringName) -> void:
	clase.fin_de_turno(duelo, quien)
	if quien == ENEMIGO:
		# El turno en que el enemigo usa «变硬» o «嗜血» ya cuenta como el primero.
		if enemigo.enfriamiento_endurecerse > 0:
			enemigo.enfriamiento_endurecerse -= 1
		if enemigo.turnos_sed_de_sangre > 0:
			enemigo.turnos_sed_de_sangre -= 1
			if enemigo.turnos_sed_de_sangre == 0:
				duelo.decir(">> {敌人名字}冷静下来了（嗜血结束了）。")


# ---------------------------------------------------------------------------------------------
# Reenvío de señales
# ---------------------------------------------------------------------------------------------

func _soltar_enemigo() -> void:
	if enemigo == null:
		return
	enemigo.vida_cambiada.disconnect(_al_cambiar_vida_enemigo)
	enemigo.escudo_cambiado.disconnect(_al_cambiar_escudo_enemigo)
	enemigo.energia_cambiada.disconnect(_al_cambiar_energia_enemigo)
	enemigo = null
	duelo = null


func _al_cambiar_vida_jugador(vida: float, vida_max: float) -> void:
	vida_cambiada.emit(JUGADOR, vida, vida_max)


func _al_cambiar_escudo_jugador(escudo: float) -> void:
	escudo_cambiado.emit(JUGADOR, escudo)


func _al_cambiar_energia_jugador(energia: float, energia_max: float) -> void:
	energia_cambiada.emit(JUGADOR, energia, energia_max)


func _al_cambiar_stats() -> void:
	estado_cambiado.emit()


func _al_cambiar_vida_enemigo(vida: float, vida_max: float) -> void:
	vida_cambiada.emit(ENEMIGO, vida, vida_max)


func _al_cambiar_escudo_enemigo(escudo: float) -> void:
	escudo_cambiado.emit(ENEMIGO, escudo)


func _al_cambiar_energia_enemigo(energia: float, energia_max: float) -> void:
	energia_cambiada.emit(ENEMIGO, energia, energia_max)

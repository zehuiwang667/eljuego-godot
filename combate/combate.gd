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
## Depuración: la IA de nivel 5 cambió su jugada por la clase del jugador y `texto` ({zh, es, en})
## dice por qué. No es parte del registro: el juego no se lo enseña al jugador (en el original
## solo se imprime con 敌人智能_显示对策, que está apagado). Cada frase sale una vez por combate.
signal contramedida_ia(texto: Dictionary)
signal combate_terminado(victoria: bool)

enum Fase { SIN_EMPEZAR, TURNO_JUGADOR, TURNO_ENEMIGO, TERMINADO }
## Los valores son las teclas [1]–[4] del original.
enum Accion { BASICO = 1, HABILIDAD_1 = 2, HABILIDAD_2 = 3, DEFINITIVA = 4 }

const JUGADOR := &"jugador"
const ENEMIGO := &"enemigo"

var jugador: Jugador
var enemigo: Enemigo
var clase: ClaseJugador
var azar: Azar
var fase: Fase = Fase.SIN_EMPEZAR
## Ronda actual (1 = la primera). El turno del enemigo de la ronda N es su N-ésimo turno.
var ronda: int = 0
## Solo tiene sentido cuando fase == TERMINADO.
var victoria: bool = false
## Con false, tras turno_enemigo_iniciado el combate espera a que la interfaz llame a
## resolver_turno_enemigo() (para meter una pausa o una animación entre los dos turnos).
var turno_enemigo_automatico: bool = true
## 玩家刚才暴击了: si el último ataque del jugador fue crítico.
var ultimo_golpe_critico: bool = false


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
	limpiar_estado()
	ronda = 0
	victoria = false
	ultimo_golpe_critico = false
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
	var termina_turno := false
	match accion:
		Accion.BASICO:
			_ataque_basico()
			termina_turno = true
		Accion.HABILIDAD_1, Accion.HABILIDAD_2, Accion.DEFINITIVA:
			termina_turno = _usar_habilidad(accion)
		_:
			push_error("Combate.accion_jugador(): acción desconocida %d" % accion)
			return false
	estado_cambiado.emit()
	if termina_turno:
		_terminar_turno_jugador()
	return termina_turno


## 大招能用(): para que la interfaz sepa si ofrecer la definitiva.
func definitiva_disponible() -> bool:
	return clase.definitiva_disponible(self)


## Juega el turno del enemigo. Solo hay que llamarla a mano si turno_enemigo_automatico es false.
func resolver_turno_enemigo() -> void:
	if fase != Fase.TURNO_ENEMIGO:
		return
	_turno_enemigo()
	_fin_de_turno(ENEMIGO)
	estado_cambiado.emit()
	ronda_terminada.emit(ronda)
	if jugador.vida <= 0.0:
		# Si los dos caen a la vez (自爆), pierde el jugador.
		decir("你倒下了……")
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
	decir("{敌人名字}倒下了！你赢下了这场战斗！")
	_terminar(true)


func _terminar(ha_ganado: bool) -> void:
	limpiar_estado()
	victoria = ha_ganado
	fase = Fase.TERMINADO
	combate_terminado.emit(victoria)


## 清空战斗状态(): al empezar y al acabar un combate se pierden capas, escudo y efectos.
## (La energía del jugador no se toca: pasa de un combate al siguiente.)
func limpiar_estado() -> void:
	clase.limpiar_estado()
	jugador.escudo = 0.0
	jugador.actualizar_stats_finales()
	estado_cambiado.emit()


## 回合结束(): cuentas atrás de los efectos al acabar el turno de `quien`. Primero lo de la clase
## del jugador y después lo del enemigo, en el orden del original (los mensajes salen así).
func _fin_de_turno(quien: StringName) -> void:
	clase.fin_de_turno(self, quien)
	if quien == ENEMIGO:
		# El turno en que el enemigo usa «变硬» o «嗜血» ya cuenta como el primero.
		if enemigo.enfriamiento_endurecerse > 0:
			enemigo.enfriamiento_endurecerse -= 1
		if enemigo.turnos_sed_de_sangre > 0:
			enemigo.turnos_sed_de_sangre -= 1
			if enemigo.turnos_sed_de_sangre == 0:
				decir(">> {敌人名字}冷静下来了（嗜血结束了）。")


# ---------------------------------------------------------------------------------------------
# Turno del jugador
# ---------------------------------------------------------------------------------------------

## 玩家普攻(): golpe que puede ser crítico; si acierta da energía.
func _ataque_basico() -> void:
	decir("你使用了【{技能名(0)}】！")
	var dano := atacar_enemigo(jugador.valores_habilidad[0], clase.dano_extra_basico(self), clase.basico_puede_criticar())
	if dano > 0.0:
		jugador.energia += jugador.energia_por_basico


## 玩家用技能()
func _usar_habilidad(accion: int) -> bool:
	if accion == Accion.DEFINITIVA and not clase.definitiva_disponible(self):
		decir(">> 能量不够，不能放【{技能名(3)}】!（需要{上色(大招要多少能量(), '能量')}点）", {
			"大招要多少能量()": clase.coste_definitiva(jugador),
		})
		return false
	return clase.usar_habilidad(self, accion)


## 玩家攻击(): todo golpe del jugador pasa por aquí.
## Daño = ataque en combate × multiplicador % + dano_extra → acierto → crítico → defensa del
## enemigo → bonos/reducciones → escudo del enemigo → vida. Devuelve el daño final (0 si falla),
## contando lo que paró el escudo. Si el golpe podía ser crítico, al final (acierte o no) se lo
## cuenta a la clase (暴击判定以后(), ClaseJugador.tras_decidir_critico()).
func atacar_enemigo(multiplicador: float, dano_extra: float = 0.0, puede_criticar: bool = false,
		critico_seguro: bool = false, dano_verdadero: bool = false) -> float:
	var dano_base := clase.ataque_en_combate(jugador) * multiplicador / 100.0 + dano_extra
	var prob_critico := clase.prob_critico_en_combate(jugador) if puede_criticar else 0.0
	var precision := jugador.precision
	if critico_seguro:
		prob_critico = 100.0
		precision = 100.0
	var defensa := 0.0 if dano_verdadero else enemigo.defensa

	# 伤害计算公式(): primero el acierto; si falla, ni se tira el crítico.
	ultimo_golpe_critico = false
	var dano := 0.0
	if Formulas.acierta(azar, precision):
		var factor_critico := 1.0
		if Formulas.es_critico(azar, prob_critico):
			ultimo_golpe_critico = true
			decir("暴击！")
			factor_critico = clase.dano_critico_en_combate(jugador) / 100.0
		dano = dano_base * factor_critico * Formulas.resto_tras_defensa(defensa)

	if dano == 0.0:
		decir("……但是落空了！")
	else:
		dano *= Formulas.factor_bono_reduccion(bono_dano_hecho(), reduccion_dano_hecho())
		var a_la_vida := dano
		if enemigo.escudo > 0.0:
			var parado := minf(enemigo.escudo, dano)
			enemigo.escudo -= parado
			a_la_vida -= parado
			decir("{敌人名字}的护盾挡住了{上色(round(护盾抵消), '护盾')}点伤害！", {"护盾抵消": parado})
		enemigo.vida -= a_la_vida
		decir("对{敌人名字}造成了{上色(round(扣生命值), '伤害')}点伤害！", {"扣生命值": a_la_vida})
	# (Al portar 狂战士: su 狂战士攻击了一次() va aquí, antes de lo del crítico.)
	if puede_criticar or critico_seguro:
		clase.tras_decidir_critico(self, ultimo_golpe_critico)
	return dano


## 玩家额外伤害(): daño al enemigo que no es un golpe del jugador (devolverle el daño, el escudo que
## estalla…). Siempre acierta y nunca es crítico; no le suman los bonos de daño hecho (las
## reducciones sí le restan). La defensa del enemigo lo reduce salvo si es daño verdadero, y antes
## que la vida gasta su escudo. `origen` ({zh, es, en}) es lo que se enseña delante («反击之盾·回敬»).
## Devuelve el daño hecho, contando lo que paró el escudo; 0 si no había nada que hacer.
func dano_extra_al_enemigo(dano_base: float, dano_verdadero: bool, origen: Dictionary) -> float:
	if dano_base <= 0.0 or enemigo.vida <= 0.0:
		return 0.0
	var dano := dano_base
	if not dano_verdadero:
		dano *= Formulas.resto_tras_defensa(enemigo.defensa)
	dano *= Formulas.factor_bono_reduccion(0.0, reduccion_dano_hecho())
	var a_la_vida := dano
	if enemigo.escudo > 0.0:
		var parado := minf(enemigo.escudo, dano)
		enemigo.escudo -= parado
		a_la_vida -= parado
		decir("{敌人名字}的护盾挡住了{上色(round(护盾抵消), '护盾')}点伤害！", {"护盾抵消": parado})
	enemigo.vida -= a_la_vida
	var nota_verdadero := Idioma.formatear("（真实伤害）") if dano_verdadero else Idioma.igual("")
	# Lo devuelto a menudo no llega a 1 punto: entonces se enseña con un decimal (si no, saldría «0»).
	var mostrado: Variant = Idioma.redondear(a_la_vida)
	if a_la_vida > 0.0 and a_la_vida < 1.0:
		mostrado = Idioma.texto_valor(Idioma.redondear_decimales(a_la_vida, 1))
	decir(">> {来源}：对{敌人名字}造成了{上色(显示, '伤害')}点伤害！{真实说明}", {
		"来源": origen,
		"显示": mostrado,
		"真实说明": nota_verdadero,
	})
	return dano


## 玩家造成伤害加成(), en %.
func bono_dano_hecho() -> float:
	return jugador.bono_dano_hecho + clase.bono_dano_hecho(self)


## 玩家造成伤害减免(), en %.
func reduccion_dano_hecho() -> float:
	return jugador.reduccion_dano_hecho


## 玩家受到伤害加成(), en %.
func bono_dano_recibido() -> float:
	return jugador.bono_dano_recibido


## 玩家受到伤害减免(), en %.
func reduccion_dano_recibido() -> float:
	return minf(jugador.reduccion_dano_recibido + clase.reduccion_dano_recibido(self), Formulas.reduccion_maxima())


# ---------------------------------------------------------------------------------------------
# Turno del enemigo
# ---------------------------------------------------------------------------------------------

## 敌人回合(): decide una casilla y usa la habilidad que tiene en ella.
func _turno_enemigo() -> void:
	var definitiva_lista := enemigo.puede_usar(enemigo.habilidad_de(Enemigo.Casilla.DEFINITIVA))
	var casilla := IAEnemigo.decidir(self)
	if definitiva_lista and casilla != Enemigo.Casilla.DEFINITIVA:
		enemigo.definitiva_aguantada += 1
	else:
		enemigo.definitiva_aguantada = 0
	_avisar_contramedida()
	HabilidadesEnemigo.ejecutar(self, enemigo.habilidad_de(casilla))


## La parte de 敌人回合() que imprime «>> frase» cuando la IA de nivel 5 usó una contramedida de
## clase. Aquí sale por la señal contramedida_ia (ver su nota), una sola vez por frase y combate.
func _avisar_contramedida() -> void:
	var explicacion := enemigo.explicacion_contramedida
	if explicacion.is_empty():
		return
	var clave: String = explicacion[Idioma.ZH]
	if enemigo.contramedidas_dichas.has(clave):
		return
	enemigo.contramedidas_dichas.append(clave)
	contramedida_ia.emit(Idioma.unir([Idioma.igual(">> "), explicacion]))


## 敌人攻击玩家(): todo golpe del enemigo pasa por aquí.
## Acierto → crítico → defensa del jugador → _danar_jugador(). Devuelve el daño final (0 si falla).
func atacar_jugador(dano_base: float, puede_criticar: bool = false, acierto_seguro: bool = false) -> float:
	var precision := 100.0 if acierto_seguro else enemigo.precision
	var prob_critico := enemigo.prob_critico if puede_criticar else 0.0
	if not Formulas.acierta(azar, precision):
		decir("……但是落空了！")
		return 0.0
	var factor_critico := 1.0
	if Formulas.es_critico(azar, prob_critico):
		decir("暴击！")
		factor_critico = enemigo.dano_critico / 100.0
	return _danar_jugador(dano_base * factor_critico * Formulas.resto_tras_defensa(clase.defensa_en_combate(jugador)))


## 敌人对玩家造成伤害(): bonos/reducciones del jugador → escudo → vida → lo que hace su clase al
## recibir daño (ClaseJugador.al_recibir_dano()). Devuelve el daño tras las reducciones, contando
## lo que paró el escudo («汲取» cura según este número).
func _danar_jugador(dano: float) -> float:
	var vida_antes := jugador.vida
	dano *= Formulas.factor_bono_reduccion(bono_dano_recibido(), reduccion_dano_recibido())
	var dano_final := dano
	# Solo cuenta como «recibir daño» si queda algo tras las reducciones (aunque lo pare el escudo).
	var recibe_dano := dano > 0.0
	var tenia_escudo := jugador.escudo > 0.0
	var parado := 0.0
	if jugador.escudo > 0.0 and dano > 0.0:
		parado = minf(jugador.escudo, dano)
		jugador.escudo -= parado
		dano -= parado
		decir("护盾抵消了{上色(round(护盾抵消), '护盾')}点伤害！", {"护盾抵消": parado})
	jugador.vida -= dano
	decir("你受到了{上色(round(造成的伤害), '伤害')}点伤害！", {"造成的伤害": dano})
	if recibe_dano:
		var escudo_roto := tenia_escudo and jugador.escudo <= 0.0
		clase.al_recibir_dano(self, ClaseJugador.DanoRecibido.new(dano, parado, escudo_roto, vida_antes))
	return dano_final


# ---------------------------------------------------------------------------------------------
# Textos
# ---------------------------------------------------------------------------------------------

## Emite una línea del registro. `clave` es la plantilla en chino del texto (ver Idioma) y
## `locales` sus variables.
func decir(clave: String, locales: Dictionary = {}) -> void:
	mensaje.emit(Idioma.formatear(clave, entorno_texto(locales)))


## Entorno para Idioma.formatear() con lo que casi todos los textos de combate usan.
func entorno_texto(locales: Dictionary = {}) -> Dictionary:
	var entorno := {
		"敌人名字": enemigo.nombre,
		"敌人名字文字": _texto_nombre_enemigo,
		"技能名": _texto_nombre_habilidad,
	}
	entorno.merge(locales, true)
	return entorno


## 敌人名字文字()
func _texto_nombre_enemigo(_argumentos: Array, codigo: String) -> String:
	return enemigo.nombre_mostrado(codigo)


## 技能名(ranura)
func _texto_nombre_habilidad(argumentos: Array, codigo: String) -> String:
	return Idioma.nombre(jugador.nombre_habilidad(int(argumentos[0])), codigo)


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

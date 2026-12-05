class_name Duelo
extends RefCounted
## Lo que resuelve cada golpe entre un personaje (su Jugador y su ClaseJugador) y un enemigo:
## acierto, crítico, defensa, escudos, energía y los textos que salen. Es la parte de la sección
## 玩家战斗 del original que no depende de que haya turnos: el combate por turnos (Combate) y el de
## tiempo real (CombateATB) se montan encima y deciden cuándo actúa cada uno.
##
## Los ganchos de ClaseJugador, HabilidadesEnemigo.ejecutar() e IAEnemigo.decidir() reciben el duelo.
## Lo que un personaje se hace a sí mismo (la habilidad 1 del Guerrero…) no necesita enemigo: en el
## combate en tiempo real va por un duelo con `enemigo` = null.
##
## No toca nodos: lo que dice sale por la señal `mensaje`.

## Una línea del registro del combate, en los tres idiomas: {zh, es, en}.
signal mensaje(texto: Dictionary)
## Depuración: la IA de nivel 5 cambió su jugada por la clase del personaje y `texto` ({zh, es, en})
## dice por qué. No es parte del registro: el juego no se lo enseña al jugador (en el original solo
## se imprime con 敌人智能_显示对策, que está apagado). Cada frase sale una vez por enemigo y combate.
signal contramedida_ia(texto: Dictionary)
## Un golpe del personaje (atacar_enemigo()) acertó: le hizo `dano` al enemigo, aunque se lo parase su
## escudo, y `critico` dice si fue crítico. Lo usa el combate en tiempo real para el odio (solo cuentan los
## golpes que aciertan) y para el efecto de líder del 刺客; el daño sin golpe (dano_extra_al_enemigo()) no
## lo avisa.
signal golpe_acertado(dano: float, critico: bool)
## Depuración: un aviso para quien prueba el juego, {zh, es, en}, que no es del registro del jugador: el juego no lo
## enseña (decisión del usuario del 2026-11-23: el aviso del robo de vida «nunca saltará en la interfaz de usuario»;
## solo en modo de prueba, para ver que ha robado bien). Hoy, lo que cura el robo de vida de la definitiva del 狂战士.
signal depuracion(texto: Dictionary)
## Un daño al enemigo que no es un golpe (dano_extra_al_enemigo(): devolverle el daño, el escudo que estalla…) le hizo `dano`,
## aunque se lo parase su escudo. Con golpe_acertado, lo usa el combate en tiempo real para el 悬赏 del 商人 (cada daño aturde).
signal dano_extra_hecho(dano: float)

## Lo que puede hacer el personaje con sus habilidades. Los valores son las teclas [1]–[4] del original.
enum Accion { BASICO = 1, HABILIDAD_1 = 2, HABILIDAD_2 = 3, DEFINITIVA = 4 }

var jugador: Jugador
var clase: ClaseJugador
## null en un duelo de lo que el personaje se hace a sí mismo.
var enemigo: Enemigo
var azar: Azar
## Cómo cuentan las duraciones que en el original son turnos (嗜血, el enfriamiento de 变硬…):
## 0 = turnos (el combate por turnos); > 0 = segundos por cada turno del original (el combate en
## tiempo real; regla del usuario: 5).
var segundos_por_turno: float = 0.0
## 玩家刚才暴击了: si el último ataque del personaje fue crítico.
var ultimo_golpe_critico: bool = false
## Tiempo real: con qué pedirle a CombateATB los duelos de este personaje con los enemigos de un área
## alrededor de él (lado en casillas → Array[Duelo]). Por turnos, vacío: no hay campo.
var alrededor: Callable
## Tiempo real: con qué pedirle a CombateATB el duelo del líder con este enemigo cuando el líder se queda
## una parte de cada golpe a este personaje (el efecto de líder del 坦克; → Duelo, o null si ahora no hay
## reparto). Por turnos, vacío.
var lider_que_reparte: Callable
## Tiempo real: con qué pedirle a CombateATB que empiece ya el enfriamiento de este personaje, como tras cualquier acción.
## Lo usa una acción de varios toques que se acaba sola (la definitiva del gagagugu, al acabarse sus 2 s o al caer su
## enemigo; ver ClaseJugador.enemigo_obligado()). Por turnos, vacío.
var gastar_la_accion: Callable
## Tiempo real: con qué pedirle a CombateATB los duelos de este personaje con los enemigos vivos a su alcance, el más cercano
## primero (→ Array[Duelo]; ver duelos_al_alcance()). Lo usa el remate automático del 拳脚武师. Por turnos, vacío.
var al_alcance: Callable
## Tiempo real: con qué pedirle a CombateATB que aturda al enemigo de este duelo (segundos → true si le cambia el aturdimiento;
## ver Unidad.aturdir()). Lo usa el 技能2 del 商人. Por turnos, vacío.
var aturdir: Callable
## Tiempo real: con qué pedirle a CombateATB que acorte el enfriamiento del personaje de este duelo un % de lo que le queda
## (porcentaje, del_que_empieza → true si le quita algo; con del_que_empieza, el del enfriamiento que empieza al acabar su acción:
## el que está actuando). Lo usa el 被动1 del 商人, en el duelo propio del compañero al que cura (a él mismo, del que empieza). Por
## turnos, vacío.
var acortar_enfriamiento: Callable
## Tiempo real: con qué pedirle a CombateATB que ponga el 悬赏 del personaje de este duelo en su enemigo (% de daño de más,
## segundos de aturdimiento por daño, oro), quitándoselo antes al enemigo que lo tuviera de este personaje (→ ese Enemigo, o
## null). Lo usa la definitiva del 商人. Por turnos, vacío.
var poner_recompensa: Callable


func _init(jugador_del_duelo: Jugador, clase_del_duelo: ClaseJugador, enemigo_del_duelo: Enemigo, azar_del_duelo: Azar) -> void:
	jugador = jugador_del_duelo
	clase = clase_del_duelo
	enemigo = enemigo_del_duelo
	azar = azar_del_duelo


func en_tiempo_real() -> bool:
	return segundos_por_turno > 0.0


## 清空战斗状态(): al empezar y al acabar un combate se pierden capas, escudo y efectos, también lo que
## daba el líder del equipo. (La energía del jugador no se toca: pasa de un combate al siguiente.)
static func limpiar_estado(jugador_a_limpiar: Jugador, su_clase: ClaseJugador) -> void:
	su_clase.limpiar_estado()
	su_clase.ataque_de_equipo = 0.0
	su_clase.defensa_de_equipo = 0.0
	su_clase.bono_dano_de_equipo = 0.0
	su_clase.reduccion_dano_de_equipo = 0.0
	su_clase.critico_de_equipo = 0.0
	su_clase.dano_critico_de_equipo = 0.0
	su_clase.segundos_escudo = 0.0
	jugador_a_limpiar.escudo = 0.0
	jugador_a_limpiar.actualizar_stats_finales()


# ---------------------------------------------------------------------------------------------
# Lo que hace el personaje
# ---------------------------------------------------------------------------------------------

## El personaje usa una Accion. Devuelve true si la hizo; false si no se pudo (falta energía, capas
## al máximo…): en el original eso no gasta el turno y se elige otra cosa.
func usar(accion: int) -> bool:
	if Duelo.Accion.values().has(accion) and not clase.accion_disponible(self, accion):
		return false
	match accion:
		Accion.BASICO:
			_ataque_basico()
			return true
		Accion.HABILIDAD_1, Accion.HABILIDAD_2, Accion.DEFINITIVA:
			return _usar_habilidad(accion)
	push_error("Duelo.usar(): acción desconocida %d" % accion)
	return false


## Tiempo real: el personaje usa sobre un compañero de su equipo (`companero`: el duelo propio de ese compañero; puede ser él
## mismo) una acción de las que van a un compañero (ClaseJugador.accion_con_companero(): el 技能1 del 商人). Devuelve true si
## la hizo; false si no se pudo (como usar()).
func usar_con_companero(accion: int, companero: Duelo) -> bool:
	if not clase.accion_con_companero(accion) or not clase.accion_disponible(self, accion):
		return false
	return clase.usar_habilidad_con_companero(self, accion, companero)


## 大招能用()
func definitiva_disponible() -> bool:
	return clase.definitiva_disponible(self)


## Los duelos de este personaje con los enemigos en pie del área de `lado` × `lado` casillas alrededor de
## él (tiempo real; Campo.en_area()), en el orden en que salieron. Por turnos, este mismo, si su enemigo
## sigue vivo: es el único que hay.
func duelos_alrededor(lado: int) -> Array[Duelo]:
	var duelos: Array[Duelo] = []
	if alrededor.is_valid():
		duelos.assign(alrededor.call(lado))
	elif enemigo != null and enemigo.vida > 0.0:
		duelos.append(self)
	return duelos


## Los duelos de este personaje con los enemigos vivos a su alcance (tiempo real; Campo.alcanza()), el más cercano primero
## (Campo.distancia(); a igualdad, el que salió antes). Por turnos, este mismo, si su enemigo sigue vivo: es el único que hay.
func duelos_al_alcance() -> Array[Duelo]:
	var duelos: Array[Duelo] = []
	if al_alcance.is_valid():
		duelos.assign(al_alcance.call())
	elif enemigo != null and enemigo.vida > 0.0:
		duelos.append(self)
	return duelos


## 玩家普攻(): golpe que puede ser crítico; si acierta da energía (la de más de su clase incluida: la pasiva 2 del
## 重装骑士).
func _ataque_basico() -> void:
	decir("你使用了【{技能名(0)}】！")
	var dano := atacar_enemigo(jugador.valores_habilidad[0], clase.dano_extra_basico(self), clase.basico_puede_criticar())
	if dano > 0.0:
		jugador.energia += jugador.energia_por_basico + clase.energia_extra_basico(self)


## 玩家用技能()
func _usar_habilidad(accion: int) -> bool:
	if accion == Accion.DEFINITIVA and not clase.definitiva_disponible(self):
		decir(">> 能量不够，不能放【{技能名(3)}】!（需要{上色(大招要多少能量(), '能量')}点）", {
			"大招要多少能量()": clase.coste_definitiva(jugador),
		})
		return false
	return clase.usar_habilidad(self, accion)


## 玩家攻击(): todo golpe del personaje pasa por aquí.
## Daño = ataque en combate × multiplicador % + dano_extra → acierto → crítico → defensa del
## enemigo → bonos/reducciones → escudo del enemigo → vida. Devuelve el daño final (0 si falla),
## contando lo que paró el escudo. Si el golpe podía ser crítico, al final (acierte o no) se lo
## cuenta a la clase (暴击判定以后(), ClaseJugador.tras_decidir_critico()).
## `acierto_seguro` (solo tiempo real: los golpes que «no fallan» de la fase 9) acierta sin tirar el dado
## del acierto y no toca el crítico; `critico_seguro` es el del original (acierto y crítico al 100 %,
## tirando los dados como él), y también lo es el golpe que la clase dice (ClaseJugador.critico_seguro_del_golpe(): el
## 赝拳 del gagagugu). La clase puede volverlo daño verdadero (ClaseJugador.golpe_verdadero(), con su tirada antes de la
## del acierto y su aviso si acierta: la pasiva 1 del gagagugu, 虎杖悠仁真实伤害()).
func atacar_enemigo(multiplicador: float, dano_extra: float = 0.0, puede_criticar: bool = false,
		critico_seguro: bool = false, dano_verdadero: bool = false, acierto_seguro: bool = false) -> float:
	if (puede_criticar or critico_seguro) and clase.critico_seguro_del_golpe(self):
		critico_seguro = true
	var dano_base := clase.ataque_en_combate(jugador) * multiplicador / 100.0 + dano_extra
	var prob_critico := clase.prob_critico_en_combate(jugador) if puede_criticar else 0.0
	var precision := jugador.precision
	if critico_seguro:
		prob_critico = 100.0
		precision = 100.0
	var verdadero_por_la_clase := clase.golpe_verdadero(self)
	var defensa := 0.0 if dano_verdadero or verdadero_por_la_clase else enemigo.defensa_en_combate()

	# 伤害计算公式(): primero el acierto; si falla, ni se tira el crítico.
	ultimo_golpe_critico = false
	var dano := 0.0
	if acierto_seguro or Formulas.acierta(azar, precision):
		var factor_critico := 1.0
		if Formulas.es_critico(azar, prob_critico):
			ultimo_golpe_critico = true
			decir("暴击！")
			factor_critico = clase.dano_critico_en_combate(jugador) / 100.0
		dano = dano_base * factor_critico * Formulas.resto_tras_defensa(defensa)

	if dano == 0.0:
		decir("……但是落空了！")
	else:
		if verdadero_por_la_clase:
			decir("{技能名(4)}：这一下变成了真实伤害！（无视敌人的防御力）")
		dano *= Formulas.factor_bono_reduccion(bono_dano_al_enemigo(), reduccion_dano_hecho())
		var a_la_vida := dano
		if enemigo.escudo > 0.0:
			var parado := minf(enemigo.escudo, dano)
			enemigo.escudo -= parado
			a_la_vida -= parado
			decir("{敌人名字}的护盾挡住了{上色(round(护盾抵消), '护盾')}点伤害！", {"护盾抵消": parado})
		enemigo.vida -= a_la_vida
		decir("对{敌人名字}造成了{上色(round(扣生命值), '伤害')}点伤害！", {"扣生命值": a_la_vida})
		golpe_acertado.emit(dano, ultimo_golpe_critico)
	if puede_criticar or critico_seguro:
		clase.tras_decidir_critico(self, ultimo_golpe_critico)
	return dano


## 玩家额外伤害(): daño al enemigo que no es un golpe del personaje (devolverle el daño, el escudo que
## estalla…). Siempre acierta y nunca es crítico; no le suman los bonos de daño hecho (las
## reducciones sí le restan), pero sí lo que el enemigo recibe de más (el 悬赏 del 商人). La defensa del enemigo lo reduce
## salvo si es daño verdadero, y antes que la vida gasta su escudo. `origen` ({zh, es, en}) es lo que se enseña delante
## («反击之盾·回敬»). Avisa con dano_extra_hecho. Devuelve el daño hecho, contando lo que paró el escudo; 0 si no había nada
## que hacer.
func dano_extra_al_enemigo(dano_base: float, dano_verdadero: bool, origen: Dictionary) -> float:
	if dano_base <= 0.0 or enemigo.vida <= 0.0:
		return 0.0
	var dano := dano_base
	if not dano_verdadero:
		dano *= Formulas.resto_tras_defensa(enemigo.defensa_en_combate())
	dano *= Formulas.factor_bono_reduccion(bono_del_enemigo(), reduccion_dano_hecho())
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
	dano_extra_hecho.emit(dano)
	return dano


## 玩家造成伤害加成(), en %. En tiempo real suma lo que le da el líder del equipo (el 重装骑士 en 防御形态); por turnos
## eso es siempre 0.
func bono_dano_hecho() -> float:
	return jugador.bono_dano_hecho + clase.bono_dano_hecho(self) + clase.bono_dano_de_equipo


## El bono de daño de un golpe del personaje a este enemigo, en %: el suyo (bono_dano_hecho()) más lo que el enemigo recibe de
## más (bono_del_enemigo(): el 悬赏 del 商人). Es el que usan el golpe y lo que calcula la IA. Por turnos, el suyo.
func bono_dano_al_enemigo() -> float:
	return bono_dano_hecho() + bono_del_enemigo()


## Lo que el enemigo de este duelo recibe de más de todo el daño de los personajes, en % (Enemigo.dano_recibido_de_mas(): el
## 悬赏 del 商人): también en el daño extra, que no lleva los bonos del personaje. 0 sin enemigo y por turnos.
func bono_del_enemigo() -> float:
	return enemigo.dano_recibido_de_mas() if enemigo != null else 0.0


## 玩家造成伤害减免(), en %.
func reduccion_dano_hecho() -> float:
	return jugador.reduccion_dano_hecho


## 玩家受到伤害加成(), en %.
func bono_dano_recibido() -> float:
	return jugador.bono_dano_recibido


## 玩家受到伤害减免(), en %. En tiempo real suma lo que el enemigo de este duelo hace de menos a
## cualquiera (reduccion_del_enemigo()) y lo que le da el líder del equipo (el 重装骑士 en 攻击形态); por turnos
## eso es siempre 0.
func reduccion_dano_recibido() -> float:
	return minf(jugador.reduccion_dano_recibido + clase.reduccion_dano_recibido(self) + reduccion_del_enemigo()
			+ clase.reduccion_dano_de_equipo, Formulas.reduccion_maxima())


## Tiempo real: el % de daño que hace de menos el enemigo de este duelo (Enemigo.reduccion_de_su_dano, la
## pasiva 2 del 刺客). 0 sin enemigo y siempre por turnos.
func reduccion_del_enemigo() -> float:
	return enemigo.reduccion_de_su_dano if enemigo != null else 0.0


# ---------------------------------------------------------------------------------------------
# Lo que hace el enemigo
# ---------------------------------------------------------------------------------------------

## La parte de 敌人回合() que decide: la IA elige la casilla cuya habilidad va a usar, se apunta si se
## está aguantando la definitiva (敌人_忍住大招: cuenta las decisiones del enemigo) y, si la IA de
## nivel 5 aplicó una contramedida de clase, se avisa por contramedida_ia.
func decidir_jugada_enemigo() -> Enemigo.Casilla:
	var definitiva_lista := enemigo.puede_usar(enemigo.habilidad_de(Enemigo.Casilla.DEFINITIVA))
	var casilla := IAEnemigo.decidir(self)
	if definitiva_lista and casilla != Enemigo.Casilla.DEFINITIVA:
		enemigo.definitiva_aguantada += 1
	else:
		enemigo.definitiva_aguantada = 0
	_avisar_contramedida()
	return casilla


## La parte de 敌人回合() que actúa: el enemigo usa la habilidad de `casilla`.
func ejecutar_jugada_enemigo(casilla: Enemigo.Casilla) -> void:
	HabilidadesEnemigo.ejecutar(self, enemigo.habilidad_de(casilla))


## La parte de 敌人回合() que imprime «>> frase» cuando la IA de nivel 5 usó una contramedida de
## clase. Aquí sale por la señal contramedida_ia (ver su nota), una sola vez por frase y enemigo.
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
## Acierto → crítico → defensa del personaje → _danar_jugador(). Devuelve el daño final (0 si falla).
## En tiempo real, si el líder del equipo se queda una parte de los golpes a este personaje (efecto de líder
## del 坦克), el golpe se parte tras el acierto y el crítico: este personaje recibe lo suyo como siempre y el
## líder lo suyo (recibir_parte_de_un_golpe()); devuelve lo de los dos (lo que el enemigo ha hecho en total).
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
	var golpe := dano_base * factor_critico
	var del_lider: Duelo = lider_que_reparte.call() if lider_que_reparte.is_valid() else null
	if del_lider == null:
		return _danar_jugador(golpe * Formulas.resto_tras_defensa(clase.defensa_en_combate(jugador)))
	var parte := golpe * del_lider.clase.parte_de_dano_de_companeros(del_lider.jugador) / 100.0
	var dano := _danar_jugador((golpe - parte) * Formulas.resto_tras_defensa(clase.defensa_en_combate(jugador)))
	return dano + del_lider.recibir_parte_de_un_golpe(parte, jugador)


## 敌人对玩家造成伤害(): bonos/reducciones del personaje → lo que para su clase (格挡, ClaseJugador.bloqueo())
## → escudo → vida → lo que hace su clase al recibir daño (ClaseJugador.al_recibir_dano()). Devuelve el daño
## tras las reducciones y el bloqueo, contando lo que paró el escudo («汲取» cura según este número).
func _danar_jugador(dano: float) -> float:
	var vida_antes := jugador.vida
	dano *= Formulas.factor_bono_reduccion(bono_dano_recibido(), reduccion_dano_recibido())
	var bloqueo := clase.bloqueo(self)
	if bloqueo > 0.0 and dano > 0.0:
		var parado_al_bloquear := minf(bloqueo, dano)
		dano -= parado_al_bloquear
		decir("格挡了{上色(round(挡住), '伤害')}点伤害！", {"挡住": parado_al_bloquear})
	var dano_final := dano
	# Solo cuenta como «recibir daño» si queda algo tras las reducciones y el bloqueo (aunque lo pare el escudo).
	var recibe_dano := dano > 0.0
	var tenia_escudo := jugador.escudo > 0.0
	var parado := _quitar_escudo_y_vida(dano)
	if recibe_dano:
		var escudo_roto := tenia_escudo and jugador.escudo <= 0.0
		clase.al_recibir_dano(self, ClaseJugador.DanoRecibido.new(dano - parado, parado, escudo_roto, vida_antes))
	return dano_final


## Tiempo real: el líder de este duelo recibe `parte` de un golpe del enemigo a `companero` (efecto de líder
## del 坦克, respuestas L1 del 2026-11-21). Pasa por su defensa, sus reducciones generales (no las de su
## clase: su habilidad 2 ni la reduce ni se gasta) y su escudo, y es solo daño: no es un golpe que recibe él
## (no llama a ClaseJugador.al_recibir_dano()). Si lo deja a 0, cae como con cualquier golpe. Devuelve lo que
## le hizo tras las reducciones, contando lo que paró el escudo.
func recibir_parte_de_un_golpe(parte: float, companero: Jugador) -> float:
	decir(">> 队长效果：你替{队友}挡下了这一下的{上色(数值文字(承受比例), '伤害')}%！", {
		"队友": Idioma.nombre_tres(companero.clase),
		"承受比例": clase.parte_de_dano_de_companeros(jugador),
	})
	var dano := parte * Formulas.resto_tras_defensa(clase.defensa_en_combate(jugador))
	dano *= Formulas.factor_bono_reduccion(bono_dano_recibido(), _reduccion_sin_la_de_la_clase())
	_quitar_escudo_y_vida(dano)
	return dano


## Lo que queda de un golpe al personaje tras las reducciones: primero lo para su escudo y luego le quita
## vida, con sus avisos. Devuelve lo que paró el escudo.
func _quitar_escudo_y_vida(dano: float) -> float:
	var parado := 0.0
	if jugador.escudo > 0.0 and dano > 0.0:
		parado = minf(jugador.escudo, dano)
		jugador.escudo -= parado
		dano -= parado
		decir("护盾抵消了{上色(round(护盾抵消), '护盾')}点伤害！", {"护盾抵消": parado})
	jugador.vida -= dano
	decir("你受到了{上色(round(造成的伤害), '伤害')}点伤害！", {"造成的伤害": dano})
	return parado


## La reducción del daño recibido sin la de la clase (la de los golpes que recibe él, como la habilidad 2
## del 坦克): las generales del personaje, lo que el enemigo hace de menos y lo que le da su líder (al propio líder,
## nunca nada), con el tope de siempre.
func _reduccion_sin_la_de_la_clase() -> float:
	return minf(jugador.reduccion_dano_recibido + reduccion_del_enemigo() + clase.reduccion_dano_de_equipo,
			Formulas.reduccion_maxima())


# ---------------------------------------------------------------------------------------------
# Textos
# ---------------------------------------------------------------------------------------------

## Emite una línea del registro. `clave` es la plantilla en chino del texto (ver Idioma) y
## `locales` sus variables.
func decir(clave: String, locales: Dictionary = {}) -> void:
	mensaje.emit(Idioma.formatear(clave, entorno_texto(locales)))


## Como decir(), pero por la señal `depuracion`: un aviso solo para quien prueba el juego (ver la señal).
func depurar(clave: String, locales: Dictionary = {}) -> void:
	depuracion.emit(Idioma.formatear(clave, entorno_texto(locales)))


## Entorno para Idioma.formatear() con lo que casi todos los textos de combate usan. Sin enemigo
## (lo que el personaje se hace a sí mismo) no lleva su nombre.
func entorno_texto(locales: Dictionary = {}) -> Dictionary:
	var entorno := {"技能名": _texto_nombre_habilidad}
	if enemigo != null:
		entorno["敌人名字"] = enemigo.nombre
		entorno["敌人名字文字"] = _texto_nombre_enemigo
	entorno.merge(locales, true)
	return entorno


## 敌人名字文字()
func _texto_nombre_enemigo(_argumentos: Array, codigo: String) -> String:
	return enemigo.nombre_mostrado(codigo)


## 技能名(ranura): con la forma de ahora (la de las clases que tienen formas; ClaseJugador.forma()). Un texto que nombra la
## habilidad de otra forma (技能名(2, 形态='防御形态') del original) lleva esa expresión entera en sus variables.
func _texto_nombre_habilidad(argumentos: Array, codigo: String) -> String:
	return Idioma.nombre(jugador.nombre_habilidad(int(argumentos[0]), clase.forma()), codigo)

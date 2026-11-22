class_name BlindadoDeVanguardia
extends ClaseJugador
## 前线装甲, la avanzada «de carga» del Tanque (se llega con el 转职: Jugador.evolucionar(), con los stats fijos
## de 转职固定数值 de datos_atb.json). Carga golpes y aguanta mientras carga:
##   · Habilidad 1 (蓄力冲击), según cómo esté:
##       - sin nada: gana 前线装甲_技能1护盾 % de la defensa de combate de escudo, gasta 前线装甲_技能1消耗能量 y
##         empieza a cargar; el turno siguiente suelta el golpe (前线装甲技能1出手()): defensa × % × (1 + escudo ×
##         前线装甲_每点护盾提升 %), con el escudo que le quede entonces. No puede ser crítico; si falla, se pierde;
##       - con cargas de la habilidad 2: las suelta (前线装甲放蓄力()): defensa × (% + 前线装甲_每次蓄力伤害 % por
##         carga). No gasta energía; si falla, las cargas se quedan;
##       - tras la definitiva: el escudo de siempre y el golpe al momento, sin gastar energía.
##   · Habilidad 2 (勾践式): una carga más (2 de golpe tras la definitiva, 前线装甲_大招蓄力次数). No gasta energía.
##     Con cargas solo puede usar la 1 o la 2.
##   · Definitiva (憋坨大的): escudo = un % de la defensa y deja la energía a 0; prepara la 1 y la 2.
##   · Pasiva 1 (受): cada golpe que le hace daño le da una capa de defensa +% (hasta 前线装甲_被动1最多层数),
##     todo el combate.
##   · Pasiva 2 (你打不动我你信吗?): mientras carga (el golpe de la 1 pendiente o cargas de la 2) para unos puntos
##     de cada golpe (格挡, bloqueo()).
##   · Pasiva avanzada: los stats del 转职 y +% de daño hecho por la defensa de combate que pasa de un umbral.
##
## SOLO EN TIEMPO REAL (respuestas del usuario del 2026-11-22, DISENO_ATB.md «前线装甲 en tiempo real»; números en
## 技能 y 队长效果 de datos_atb.json): «等冷却好了就算一回合». Por turnos no está preparada (no hay en el combate por
## turnos quien suelte el golpe pendiente). Lo que cambia respecto a eljuego.py:
##   · el golpe pendiente de la habilidad 1 no sale solo: al acabar el enfriamiento queda listo y se suelta
##     eligiendo un enemigo al alcance; mientras, puede esperar o moverse, y moverse pierde la carga;
##   · con cargas de la habilidad 2 no puede moverse;
##   · la definitiva no entra en enfriamiento (sigue_lista_tras()): durante 大招选择秒数 la 1 y la 2 tienen su efecto;
##     cualquier otra cosa, o dejar pasar ese tiempo, lo pierde;
##   · el escudo de la definitiva sustituye al que tuviera (el de la habilidad 1 se suma), y todo escudo dura
##     护盾持续秒数 desde la última vez que gana escudo;
##   · la pasiva avanzada, con los números del PDF (进阶防御力起点, 进阶每多少防御力).
## Efecto de líder: los compañeros ganan defensa por las decenas completas de su defensa de combate por encima de
## un umbral.

# Posiciones de Jugador.valores_habilidad para el 前线装甲 (技能位置_前线装甲 = [0, 1, 2, 3, 4, 5]).
const V_BASICO := 0  ## % del ataque básico
const V_GOLPE := 1  ## Habilidad 1: golpe, en % de la defensa
const V_SOLTAR := 2  ## Habilidad 2: lo que hacen las cargas al soltarlas (sin contar las cargas), en % de la defensa
const V_DEFINITIVA_ESCUDO := 3  ## Definitiva: escudo, en % de la defensa
const V_PASIVA_1 := 4  ## Pasiva 1: defensa por capa, en %
const V_PASIVA_2 := 5  ## Pasiva 2: puntos que para de cada golpe

## Frase con la que la IA de nivel 5 explica su contramedida (rama 前线装甲 de 主动对策()). El original la escribe
## a mano en cada idioma (no pasa por 文()). Es un aviso de depuración: el jugador no lo ve.
const FRASE_CARGANDO := {
	"zh": "{敌人名字}发现你在蓄力……",
	"es": "{敌人名字文字()} se da cuenta de que estás cargando...",
	"en": "{敌人名字文字()} notices you're charging...",
}

## 前线装甲_技能1蓄力: usó la habilidad 1 y el golpe está por soltar.
var golpe_pendiente: bool = false
## 前线装甲_蓄力次数: cargas de la habilidad 2 (0 = no está cargando).
var cargas: int = 0
## 前线装甲_大招剩余, en segundos: lo que le queda a la definitiva para la 1 y la 2 (0 = nada).
var segundos_definitiva: float = 0.0
## 前线装甲_被动1层数
var capas_pasiva_1: int = 0


func limpiar_estado() -> void:
	golpe_pendiente = false
	cargas = 0
	segundos_definitiva = 0.0
	capas_pasiva_1 = 0


## 前线装甲蓄力中(): con cargas de la habilidad 2.
func cargando() -> bool:
	return cargas > 0


## Si la definitiva tiene preparadas la habilidad 1 y la 2.
func definitiva_preparada() -> bool:
	return segundos_definitiva > 0.0


## El escudo dura 护盾持续秒数 (15 s).
func duracion_escudo() -> float:
	return _dato(&"护盾持续秒数")


# ---------------------------------------------------------------------------------------------
# Qué puede hacer ahora
# ---------------------------------------------------------------------------------------------

## 更新可选行动(), rama 前线装甲: con el golpe de la 1 pendiente, solo soltarlo; con cargas, la 1 o la 2.
func accion_disponible(_duelo: Duelo, accion: int) -> bool:
	if golpe_pendiente:
		return accion == Duelo.Accion.HABILIDAD_1
	if cargando():
		return accion == Duelo.Accion.HABILIDAD_1 or accion == Duelo.Accion.HABILIDAD_2
	return true


## 大招能用(): con cargas, no.
func definitiva_disponible(duelo: Duelo) -> bool:
	return not cargando() and super(duelo)


## Contra un enemigo van el básico y la habilidad 1 cuando pega (soltar el golpe pendiente o las cargas, o tras
## la definitiva); la habilidad 1 sin nada (escudo y empezar a cargar), la 2 y la definitiva son sobre sí mismo.
func accion_con_objetivo(accion: int) -> bool:
	if accion == Duelo.Accion.HABILIDAD_1:
		return golpe_pendiente or cargando() or definitiva_preparada()
	return accion == Duelo.Accion.BASICO


## Con cargas de la habilidad 2 no se mueve (con el golpe de la 1 pendiente sí, y lo pierde).
func puede_moverse(_duelo: Duelo) -> bool:
	return not cargando()


## La definitiva no entra en enfriamiento.
func sigue_lista_tras(duelo: Duelo, accion: int) -> bool:
	return accion == Duelo.Accion.DEFINITIVA and duelo.en_tiempo_real()


## Moverse con el golpe de la 1 pendiente lo pierde; cualquier cosa que no sea la 1 o la 2 tras la definitiva
## pierde su efecto (la 1 y la 2 lo gastan ellas).
func al_gastar_la_accion(duelo: Duelo, accion: int) -> void:
	if accion == MOVERSE and golpe_pendiente:
		golpe_pendiente = false
		duelo.decir(">> 你移动了，【{技能名(1)}】蓄的力没了。")
	if definitiva_preparada() and accion != Duelo.Accion.DEFINITIVA:
		segundos_definitiva = 0.0
		duelo.decir(">> 你没有用【{技能名(1)}】或【{技能名(2)}】，【{技能名(3)}】的效果没了。")


# ---------------------------------------------------------------------------------------------
# Números de combate
# ---------------------------------------------------------------------------------------------

## Rama 前线装甲 de 计算防御力(): defensa × (1 + capas de la pasiva 1 × %).
func defensa_de_la_clase(jugador: Jugador) -> float:
	return jugador.defensa * (1.0 + capas_pasiva_1 * jugador.valores_habilidad[V_PASIVA_1] / 100.0)


## Rama 前线装甲 de 玩家造成伤害加成(): la pasiva avanzada (前线装甲进阶伤害加成()).
func bono_dano_hecho(duelo: Duelo) -> float:
	return bono_de_la_pasiva_avanzada(duelo.jugador)


## 前线装甲进阶伤害加成(): por cada 进阶每多少防御力 completos de defensa de combate por encima de
## 进阶防御力起点, 前线装甲_进阶每次加成 % (con 150 / 15: defensa 183 → 33 de más → 2 × 1 % = +2 %).
func bono_de_la_pasiva_avanzada(jugador: Jugador) -> float:
	var de_mas := defensa_en_combate(jugador) - _dato(&"进阶防御力起点")
	if de_mas <= 0.0:
		return 0.0
	return floorf(de_mas / _dato(&"进阶每多少防御力")) * Datos.num(Datos.S_CLASES, "前线装甲_进阶每次加成")


## 前线装甲格挡(): con la pasiva 2, mientras carga (el golpe de la 1 pendiente o cargas de la 2).
func bloqueo(duelo: Duelo) -> float:
	var jugador := duelo.jugador
	if jugador.pasiva_2_desbloqueada and (golpe_pendiente or cargando()):
		return jugador.valores_habilidad[V_PASIVA_2]
	return 0.0


## 前线装甲技能1伤害(护盾): defensa × % × (1 + escudo × 前线装甲_每点护盾提升 %).
func dano_del_golpe(jugador: Jugador, escudo: float) -> float:
	return defensa_en_combate(jugador) * jugador.valores_habilidad[V_GOLPE] / 100.0 \
			* (1.0 + escudo * Datos.num(Datos.S_CLASES, "前线装甲_每点护盾提升") / 100.0)


## 前线装甲放蓄力伤害(): defensa × (% + 前线装甲_每次蓄力伤害 % × cargas).
func dano_de_las_cargas(jugador: Jugador) -> float:
	return defensa_en_combate(jugador) \
			* (jugador.valores_habilidad[V_SOLTAR] + Datos.num(Datos.S_CLASES, "前线装甲_每次蓄力伤害") * cargas) / 100.0


## El escudo que da la habilidad 1: 前线装甲_技能1护盾 % de la defensa de combate.
func escudo_de_la_habilidad_1(jugador: Jugador) -> float:
	return defensa_en_combate(jugador) * Datos.num(Datos.S_CLASES, "前线装甲_技能1护盾") / 100.0


# ---------------------------------------------------------------------------------------------
# Habilidades
# ---------------------------------------------------------------------------------------------

func usar_habilidad(duelo: Duelo, accion: int) -> bool:
	match accion:
		Duelo.Accion.HABILIDAD_1:
			return _impacto_cargado(duelo)
		Duelo.Accion.HABILIDAD_2:
			return _paciencia(duelo)
		Duelo.Accion.DEFINITIVA:
			return _definitiva(duelo)
	return false


## 前线装甲技能1(): con cargas, las suelta; con el golpe pendiente, lo suelta; si no, escudo y, tras la definitiva,
## el golpe al momento sin energía, o, sin ella, gastar energía y empezar a cargar.
func _impacto_cargado(duelo: Duelo) -> bool:
	if cargando():
		return _soltar_las_cargas(duelo)
	if golpe_pendiente:
		_soltar_el_golpe(duelo)
		return true
	var jugador := duelo.jugador
	var con_la_definitiva := definitiva_preparada()
	var coste := Datos.num(Datos.S_CLASES, "前线装甲_技能1消耗能量")
	if not con_la_definitiva and jugador.energia < coste:
		duelo.decir(">> 能量不足!（需要{上色(前线装甲_技能1消耗能量, '能量')}点）", {"前线装甲_技能1消耗能量": coste})
		return false
	var ganado := escudo_de_la_habilidad_1(jugador)
	jugador.escudo += ganado
	escudo_ganado(duelo)
	if con_la_definitiva:
		segundos_definitiva = 0.0
		duelo.decir("你使用了【{技能名(1)}】！获得了{上色(round(获得), '护盾')}点护盾。{技能名(3)}：不用蓄力，直接出手！", {"获得": ganado})
		_soltar_el_golpe(duelo)
	else:
		jugador.energia -= coste
		golpe_pendiente = true
		duelo.decir("你使用了【{技能名(1)}】！获得了{上色(round(获得), '护盾')}点护盾，开始蓄力（下个回合由你选一个敌人出手）", {"获得": ganado})
	return true


## 前线装甲技能1出手(): el golpe de la habilidad 1, con el escudo que tenga ahora. Si falla, se pierde.
func _soltar_el_golpe(duelo: Duelo) -> void:
	golpe_pendiente = false
	var jugador := duelo.jugador
	var nota_del_escudo := Idioma.igual("")
	if jugador.escudo > 0.0:
		nota_del_escudo = Idioma.formatear("（护盾还有{上色(round(当前护盾), '护盾')}点，伤害+{上色(数值文字(round(当前护盾 * 前线装甲_每点护盾提升, 1)), '伤害')}%）", {
			"当前护盾": jugador.escudo,
			"当前护盾 * 前线装甲_每点护盾提升": jugador.escudo * Datos.num(Datos.S_CLASES, "前线装甲_每点护盾提升"),
		})
	duelo.decir("【{技能名(1)}】出手！{护盾说明}", {"护盾说明": nota_del_escudo})
	duelo.atacar_enemigo(0.0, dano_del_golpe(jugador, jugador.escudo))


## 前线装甲放蓄力(): suelta las cargas. Si acierta se gastan; si falla, se quedan.
func _soltar_las_cargas(duelo: Duelo) -> bool:
	duelo.decir("你使用了【{技能名(1)}】！把蓄了{前线装甲_蓄力次数}次的力放出去！", {"前线装甲_蓄力次数": cargas})
	var dano := duelo.atacar_enemigo(0.0, dano_de_las_cargas(duelo.jugador))
	if dano > 0.0:
		cargas = 0
	else:
		duelo.decir(">> 没打中，蓄的力还在（下个回合还是只能用【{技能名(1)}】、【{技能名(2)}】）。")
	return true


## 前线装甲技能2(): una carga más; tras la definitiva, 前线装甲_大招蓄力次数 de golpe.
func _paciencia(duelo: Duelo) -> bool:
	var veces := 1
	if definitiva_preparada() and cargas == 0:
		veces = Datos.entero(Datos.S_CLASES, "前线装甲_大招蓄力次数")
	segundos_definitiva = 0.0
	cargas += veces
	if veces > 1:
		duelo.decir("你使用了【{技能名(2)}】！{技能名(3)}：一次蓄了{次数}次力（现在蓄了{前线装甲_蓄力次数}次）",
				{"次数": veces, "前线装甲_蓄力次数": cargas})
	else:
		duelo.decir("你使用了【{技能名(2)}】！蓄力（现在蓄了{前线装甲_蓄力次数}次）。下个回合只能用【{技能名(1)}】（放出去）或者【{技能名(2)}】（继续蓄力）",
				{"前线装甲_蓄力次数": cargas})
	return true


## 前线装甲大招(): escudo = un % de la defensa (sustituye al que tuviera), la energía a 0 y, durante 大招选择秒数, la
## habilidad 1 golpea al momento sin energía y la 2 carga de golpe. Que haya energía ya lo comprobó el Duelo.
func _definitiva(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	var antes := jugador.escudo
	var ganado := defensa_en_combate(jugador) * jugador.valores_habilidad[V_DEFINITIVA_ESCUDO] / 100.0
	jugador.escudo = ganado
	escudo_ganado(duelo)
	jugador.energia = 0.0
	segundos_definitiva = _dato(&"大招选择秒数")
	duelo.decir("你使用了【{技能名(3)}】！获得了{上色(round(获得), '护盾')}点护盾。接下来{持续秒数}秒内：【{技能名(1)}】不用蓄力直接出手（不耗能量），【{技能名(2)}】一次蓄{前线装甲_大招蓄力次数}次力",
			_entorno_definitiva({"获得": ganado}))
	if antes > 0.0:
		duelo.decir(">> 原来的{上色(round(护盾), '护盾')}点护盾被新的护盾替换了。", {"护盾": antes})
	return true


## Rama 前线装甲 de 坦克系受伤以后(): con la pasiva 1, una capa más (si no está en el tope). Solo si sigue vivo.
func al_recibir_dano(duelo: Duelo, _golpe: ClaseJugador.DanoRecibido) -> void:
	var jugador := duelo.jugador
	if jugador.vida <= 0.0 or not jugador.pasiva_1_desbloqueada:
		return
	var tope := Datos.entero(Datos.S_CLASES, "前线装甲_被动1最多层数")
	if capas_pasiva_1 >= tope:
		return
	capas_pasiva_1 += 1
	duelo.decir(">> {技能名(4)}：防御力+{上色(数值文字(当前技能等级[4]), '防御')}%（{前线装甲_被动1层数}/{前线装甲_被动1最多层数}层）",
			_entorno_pasiva_1(jugador))


## El escudo (en la base) y lo que le queda a la definitiva: si se acaba sin usar la 1 ni la 2, se pierde, con aviso.
func avanzar_tiempo(duelo: Duelo, segundos: float) -> void:
	super(duelo, segundos)
	if segundos_definitiva <= 0.0:
		return
	segundos_definitiva = segundos_tras(segundos_definitiva, segundos)
	if segundos_definitiva == 0.0:
		duelo.decir(">> {持续秒数}秒内没有用【{技能名(1)}】或【{技能名(2)}】，【{技能名(3)}】的效果没了。", _entorno_definitiva())


# ---------------------------------------------------------------------------------------------
# Efecto de líder
# ---------------------------------------------------------------------------------------------

## DISENO_ATB.md y respuesta del 2026-11-22: por cada 每多少防御力 completos de su defensa de combate por encima de
## 防御力起点, cada compañero gana 每次加成 de defensa (defensa 168 → 18 de más → +1).
func defensa_para_companeros(jugador: Jugador) -> float:
	var de_mas := defensa_en_combate(jugador) - dato_de_lider(Jugador.CLASE_BLINDADO, "防御力起点")
	if de_mas <= 0.0:
		return 0.0
	return floorf(de_mas / dato_de_lider(Jugador.CLASE_BLINDADO, "每多少防御力")) * dato_de_lider(Jugador.CLASE_BLINDADO, "每次加成")


# ---------------------------------------------------------------------------------------------
# Estado
# ---------------------------------------------------------------------------------------------

## Rama 前线装甲 de 战斗状态文字().
func textos_estado(duelo: Duelo) -> Array[Dictionary]:
	var jugador := duelo.jugador
	var textos: Array[Dictionary] = []
	if golpe_pendiente:
		textos.append(Idioma.formatear("【{技能名(1)}】蓄力中(下个回合由你选一个敌人出手;移动会失去蓄力)", duelo.entorno_texto()))
	if cargando():
		textos.append(Idioma.formatear("蓄力×{前线装甲_蓄力次数}(只能用【{技能名(1)}】放出去、【{技能名(2)}】继续蓄力)",
				duelo.entorno_texto({"前线装甲_蓄力次数": cargas})))
	var bloquea := bloqueo(duelo)
	if bloquea > 0.0:
		textos.append(Idioma.formatear("{技能名(5)}:格挡{上色(数值文字(前线装甲格挡()), '伤害')}点",
				duelo.entorno_texto({"前线装甲格挡()": bloquea})))
	if definitiva_preparada():
		textos.append(Idioma.formatear("{技能名(3)}:还剩{剩余秒数}秒,【{技能名(1)}】直接出手、【{技能名(2)}】蓄{前线装甲_大招蓄力次数}次",
				duelo.entorno_texto(_entorno_definitiva({"剩余秒数": TextoEstado.segundos_que_quedan(segundos_definitiva)}))))
	if capas_pasiva_1 > 0:
		var entorno := _entorno_pasiva_1(jugador)
		entorno["前线装甲_被动1层数 * 当前技能等级[4]"] = capas_pasiva_1 * jugador.valores_habilidad[V_PASIVA_1]
		textos.append(Idioma.formatear("{技能名(4)}:防御力+{上色(数值文字(前线装甲_被动1层数 * 当前技能等级[4]), '防御')}%({前线装甲_被动1层数}/{前线装甲_被动1最多层数}层)",
				duelo.entorno_texto(entorno)))
	var bono := bono_de_la_pasiva_avanzada(jugador)
	if bono > 0.0:
		textos.append(Idioma.formatear("进阶被动:造成的伤害+{上色(前线装甲进阶伤害加成(), '伤害')}%", {"前线装甲进阶伤害加成()": bono}))
	return textos


func _entorno_definitiva(locales: Dictionary = {}) -> Dictionary:
	var entorno := {
		"持续秒数": Idioma.texto_valor(_dato(&"大招选择秒数")),
		"前线装甲_大招蓄力次数": Datos.entero(Datos.S_CLASES, "前线装甲_大招蓄力次数"),
	}
	entorno.merge(locales, true)
	return entorno


func _entorno_pasiva_1(jugador: Jugador) -> Dictionary:
	return {
		"当前技能等级[4]": jugador.valores_habilidad[V_PASIVA_1],
		"前线装甲_被动1层数": capas_pasiva_1,
		"前线装甲_被动1最多层数": Datos.entero(Datos.S_CLASES, "前线装甲_被动1最多层数"),
	}


static func _dato(clave: StringName) -> float:
	return dato_de_tiempo_real(Jugador.CLASE_BLINDADO, clave)


# ---------------------------------------------------------------------------------------------
# Lo que sabe de él la IA de nivel 5
# ---------------------------------------------------------------------------------------------

## Rama 前线装甲 de 玩家最强一击(): con el golpe de la 1 pendiente, solo ese (con el escudo de ahora); con cargas,
## soltarlas (sin básico); tras la definitiva, además del básico, el golpe al momento con el escudo que ganaría.
func golpes_previstos(ia: IAEnemigo) -> Array[float]:
	var jugador := ia.jugador
	if golpe_pendiente:
		var solo_ese: Array[float] = [ia.dano_de_golpe_del_jugador(dano_del_golpe(jugador, jugador.escudo))]
		return solo_ese
	var golpes: Array[float] = []
	if not cargando():
		golpes = super(ia)
	if cargando():
		golpes.append(ia.dano_de_golpe_del_jugador(dano_de_las_cargas(jugador)))
	elif definitiva_preparada():
		golpes.append(ia.dano_de_golpe_del_jugador(dano_del_golpe(jugador, jugador.escudo + escudo_de_la_habilidad_1(jugador))))
	return golpes


## Rama 前线装甲 de 主动对策(): si está cargando (el golpe de la 1 pendiente o cargas de la 2), le pegará fuerte y
## además bloquea: 变硬 si conviene parar; si no, su ataque más doloroso, y si ese es el golpe normal, espera si puede.
func contramedida_activa(ia: IAEnemigo, amenaza: float) -> IAEnemigo.Contramedida:
	if not golpe_pendiente and not cargando():
		return null
	var casilla: int
	if ia.conviene_parar(amenaza):
		casilla = Enemigo.Casilla.RECUPERACION
	else:
		casilla = ia.ataque_mas_doloroso(amenaza)
		if casilla == Enemigo.Casilla.GOLPE and ia.esperar_un_turno() != IAEnemigo.NINGUNA:
			casilla = ia.esperar_un_turno()
	var explicacion := Idioma.formatear_tres(FRASE_CARGANDO["zh"], FRASE_CARGANDO["es"], FRASE_CARGANDO["en"], ia.duelo.entorno_texto())
	return IAEnemigo.Contramedida.new(casilla as Enemigo.Casilla, explicacion)

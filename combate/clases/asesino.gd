class_name Asesino
extends ClaseJugador
## 刺客. Juega con el crítico:
##   · Habilidad 1 (特攻): golpe de un % del ataque que puede ser crítico. Cuesta
##     刺客_技能1消耗能量, que solo se gasta si acierta.
##   · Habilidad 2 (专注): sube el daño crítico hasta el próximo crítico. No falla; mientras la
##     subida no se gaste no se puede volver a usar. Cuesta 刺客_技能2消耗能量.
##   · Definitiva (超攻): golpe de un % del ataque que puede ser crítico. Se puede lanzar con
##     刺客_大招消耗能量 (sin la energía llena) y solo la gasta si acierta; la que sobra se queda.
##   · Pasiva 1 (下次一定): cada golpe sin crítico (fallar también cuenta) sube la prob. de
##     crítico, hasta 刺客_被动1最多层数 capas. Un crítico las quita.
##   · Pasiva 2 (扰乱): un crítico le quita al enemigo un % del daño que hace en su próximo turno.
##     Va como reducción del daño recibido; no se acumula (otro crítico la vuelve a poner igual).
##   · Pasiva pre-avanzada: prob. de crítico + 准进阶被动_暴击率提升 puntos; no es de combate, está
##     en Jugador.actualizar_stats_finales().
## Lo que pasa tras cada golpe que podía ser crítico (el básico, la habilidad 1 y la definitiva)
## es 刺客攻击以后() = tras_decidir_critico(); ahí se lleva también la cuenta del 突破 del Asesino
## (Jugador.asesino_criticos_seguidos / asesino_evolucion), que dura toda la partida.
## La subida de la habilidad 2 y las capas de la pasiva 1 se pierden al acabar el combate.
##
## En tiempo real la pasiva 2 no es suya: se la pone al enemigo del crítico (Enemigo.reduccion_de_su_dano),
## que durante 被动2持续秒数 (技能 de datos_atb.json) hace ese % menos de daño a cualquier personaje
## (respuesta del usuario del 2026-11-21). Lo baja CombateATB, como el 嗜血.

# Posiciones de Jugador.valores_habilidad para el Asesino (技能位置_刺客 = [0, 1, 2, 3, 4, 5]).
const V_BASICO := 0  ## % del ataque básico
const V_GOLPE := 1  ## Habilidad 1: % del ataque
const V_DANO_CRITICO := 2  ## Habilidad 2: puntos de daño crítico que sube
const V_DEFINITIVA := 3  ## Definitiva: % del ataque
const V_PASIVA_1 := 4  ## Pasiva 1: puntos de prob. de crítico por capa
const V_PASIVA_2 := 5  ## Pasiva 2: % que le quita al daño del enemigo en su próximo turno

## 对策检查(), rama 刺客: la frase con la que la IA de nivel 5 explica que se guarda los golpes
## pesados mientras dura la pasiva 2. El original la escribe a mano en cada idioma (no pasa por
## 文(), así que no está en textos.json). Es un aviso de depuración: el jugador no la ve.
const FRASE_RITMO_ROTO := {
	"zh": "{敌人名字}被你打乱了节奏，先稳一稳……",
	"es": "Le has roto el ritmo a {敌人名字文字()}, que se lo toma con calma...",
	"en": "You've broken {敌人名字文字()}'s rhythm, so it takes it easy...",
}

var capas_pasiva_1: int = 0  ## 刺客_被动1层数
var bono_dano_critico: float = 0.0  ## 刺客_技能2暴击伤害: lo que sube la habilidad 2 (0 = no está subido)
var reduccion_pasiva_2: float = 0.0  ## 刺客_被动2减伤: % que quita al próximo turno del enemigo (0 = nada)


func limpiar_estado() -> void:
	capas_pasiva_1 = 0
	bono_dano_critico = 0.0
	reduccion_pasiva_2 = 0.0


static func capas_maximas() -> int:
	return Datos.entero(Datos.S_CLASES, "刺客_被动1最多层数")


## 战斗暴击率(), rama 刺客: cada capa de la pasiva 1 suma sus puntos.
func prob_critico_en_combate(jugador: Jugador) -> float:
	var prob := jugador.prob_critico
	if capas_pasiva_1 > 0:
		prob += capas_pasiva_1 * jugador.valores_habilidad[V_PASIVA_1]
	return prob


## 战斗暴击伤害(), rama 刺客: la subida de la habilidad 2.
func dano_critico_en_combate(jugador: Jugador) -> float:
	return jugador.dano_critico + bono_dano_critico


## Rama 刺客 de 玩家受到伤害减免(): la pasiva 2.
func reduccion_dano_recibido(_duelo: Duelo) -> float:
	return reduccion_pasiva_2


## 大招要多少能量(), rama 刺客: no hace falta la energía llena.
func coste_definitiva(_jugador: Jugador) -> float:
	return Datos.num(Datos.S_CLASES, "刺客_大招消耗能量")


## Contra un enemigo van el básico y la habilidad 1 (特攻) y la definitiva (超攻); lo demás es sobre sí mismo.
func accion_con_objetivo(accion: int) -> bool:
	return accion == Duelo.Accion.BASICO or accion == Duelo.Accion.HABILIDAD_1 or accion == Duelo.Accion.DEFINITIVA


func usar_habilidad(duelo: Duelo, accion: int) -> bool:
	match accion:
		Duelo.Accion.HABILIDAD_1:
			return _ataque_especial(duelo)
		Duelo.Accion.HABILIDAD_2:
			return _concentracion(duelo)
		Duelo.Accion.DEFINITIVA:
			return _superataque(duelo)
	return false


## 刺客技能1(): golpe que puede ser crítico; como los demás golpes con coste, solo gasta la
## energía si acierta.
func _ataque_especial(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	var coste := Datos.num(Datos.S_CLASES, "刺客_技能1消耗能量")
	if jugador.energia < coste:
		duelo.decir(">> 能量不足!（需要{上色(刺客_技能1消耗能量, '能量')}点）", {"刺客_技能1消耗能量": coste})
		return false
	duelo.decir("你使用了【{技能名(1)}】！")
	var dano := duelo.atacar_enemigo(jugador.valores_habilidad[V_GOLPE], 0.0, true)
	if dano > 0.0:
		jugador.energia -= coste
	return true


## 刺客技能2(): sube el daño crítico hasta el próximo crítico (lo gasta tras_decidir_critico()).
## No falla y no se acumula: con la subida puesta se rechaza (el aviso va antes que el de energía).
func _concentracion(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	if bono_dano_critico > 0.0:
		duelo.decir(">> 暴击伤害已经提升了（+{上色(刺客_技能2暴击伤害, '暴击伤害')}），先暴击一次才能再用!",
				{"刺客_技能2暴击伤害": bono_dano_critico})
		return false
	var coste := Datos.num(Datos.S_CLASES, "刺客_技能2消耗能量")
	if jugador.energia < coste:
		duelo.decir(">> 能量不足!（需要{上色(刺客_技能2消耗能量, '能量')}点）", {"刺客_技能2消耗能量": coste})
		return false
	bono_dano_critico = jugador.valores_habilidad[V_DANO_CRITICO]
	jugador.energia -= coste
	duelo.decir("你使用了【{技能名(2)}】！暴击伤害+{上色(刺客_技能2暴击伤害, '暴击伤害')}（现在{上色(数值文字(战斗暴击伤害()), '暴击伤害')}），下一次暴击的时候用掉", {
		"刺客_技能2暴击伤害": bono_dano_critico,
		"战斗暴击伤害()": dano_critico_en_combate(jugador),
	})
	return true


## 刺客大招(): golpe que puede ser crítico. Que haya 刺客_大招消耗能量 ya lo comprobó el Duelo; solo
## se gasta esa energía si acierta (la que sobra se queda).
func _superataque(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	duelo.decir("你使用了【{技能名(3)}】！")
	var dano := duelo.atacar_enemigo(jugador.valores_habilidad[V_DEFINITIVA], 0.0, true)
	if dano > 0.0:
		jugador.energia -= coste_definitiva(jugador)
	return true


## 刺客攻击以后(): tras el básico, la habilidad 1 y la definitiva, acierten o no.
##   · Crítico: un crítico seguido más; gasta la subida de la habilidad 2 y quita las capas de la
##     pasiva 1 (cada cosa con su aviso, si la había); con la pasiva 2, pone su reducción (y avisa).
##   · Sin crítico (fallar también cuenta): los críticos seguidos vuelven a 0 y, con la pasiva 1,
##     gana una capa si no está en el tope.
## Al final mira el 突破 (检查刺客突破()), con el crítico de combate de después de todo eso.
func tras_decidir_critico(duelo: Duelo, fue_critico: bool) -> void:
	var jugador := duelo.jugador
	if fue_critico:
		jugador.asesino_criticos_seguidos += 1
		if bono_dano_critico > 0.0:
			bono_dano_critico = 0.0
			duelo.decir(">> 【{技能名(2)}】的暴击伤害提升用掉了。")
		if capas_pasiva_1 > 0:
			capas_pasiva_1 = 0
			duelo.decir(">> 【{技能名(4)}】的暴击率提升清掉了。")
		if jugador.pasiva_2_desbloqueada and duelo.en_tiempo_real():
			_romper_el_ritmo(duelo)
		elif jugador.pasiva_2_desbloqueada:
			reduccion_pasiva_2 = jugador.valores_habilidad[V_PASIVA_2]
			duelo.decir(">> {技能名(5)}：这一下打乱了敌人的节奏！敌人下一回合造成的伤害-{上色(数值文字(刺客_被动2减伤), '伤害')}%",
					{"刺客_被动2减伤": reduccion_pasiva_2})
	else:
		jugador.asesino_criticos_seguidos = 0
		if jugador.pasiva_1_desbloqueada and capas_pasiva_1 < capas_maximas():
			capas_pasiva_1 += 1
			duelo.decir(">> {技能名(4)}：没暴击，暴击率+{上色(数值文字(当前技能等级[4]), '暴击率')}（{刺客_被动1层数}/{刺客_被动1最多层数}层，现在{上色(数值文字(战斗暴击率()), '暴击率')}）", {
				"当前技能等级[4]": jugador.valores_habilidad[V_PASIVA_1],
				"刺客_被动1层数": capas_pasiva_1,
				"刺客_被动1最多层数": capas_maximas(),
				"战斗暴击率()": prob_critico_en_combate(jugador),
			})
	jugador.comprobar_evolucion_asesino(prob_critico_en_combate(jugador))


## La pasiva 2 en tiempo real: el enemigo de este duelo hace ese % menos de daño a cualquiera durante
## 被动2持续秒数. Como por turnos, no se acumula: otro crítico al mismo enemigo la vuelve a poner igual (y
## vuelve a empezar la cuenta).
func _romper_el_ritmo(duelo: Duelo) -> void:
	var enemigo := duelo.enemigo
	var segundos := dato_de_tiempo_real(Jugador.CLASE_ASESINO, "被动2持续秒数")
	enemigo.reduccion_de_su_dano = duelo.jugador.valores_habilidad[V_PASIVA_2]
	enemigo.segundos_reduccion_de_su_dano = segundos
	enemigo.origen_reduccion_de_su_dano = Idioma.nombre_tres(duelo.jugador.nombre_habilidad(5))
	duelo.decir(">> {技能名(5)}：这一下打乱了{敌人名字}的节奏！它{持续秒数}秒内造成的伤害-{上色(数值文字(刺客_被动2减伤), '伤害')}%", {
		"刺客_被动2减伤": enemigo.reduccion_de_su_dano,
		"持续秒数": Idioma.texto_valor(segundos),
	})


## Efecto de líder (DISENO_ATB.md y respuestas L3 del 2026-11-21): cuando un compañero hace un crítico, le
## hace a ese enemigo un 攻击力比例 % (30) de su ataque, esté donde esté y esté listo o no (no gasta su
## acción). No falla y puede ser crítico; es un golpe suyo: sube su odio y cuenta para sus pasivas y su 突破
## (tras_decidir_critico()). No da energía (no es el básico).
func tras_critico_de_companero(duelo: Duelo, companero: Jugador) -> void:
	duelo.decir(">> 队长效果：{队友}打出了暴击，你跟上一击！", {"队友": Idioma.nombre_tres(companero.clase)})
	duelo.atacar_enemigo(dato_de_lider(Jugador.CLASE_ASESINO, "攻击力比例"), 0.0, true, false, false, true)


## Rama 刺客 de 回合结束(): la pasiva 2 solo vale para el próximo turno del enemigo; al acabar ese
## turno se pierde, le haya dado o no. Sin aviso, como en el original.
func fin_de_turno(_duelo: Duelo, quien: StringName) -> void:
	if quien == Combate.ENEMIGO and reduccion_pasiva_2 > 0.0:
		reduccion_pasiva_2 = 0.0


func textos_estado(duelo: Duelo) -> Array[Dictionary]:
	var jugador := duelo.jugador
	var textos: Array[Dictionary] = []
	if capas_pasiva_1 > 0:
		textos.append(Idioma.formatear("{技能名(4)}:暴击率+{上色(数值文字(刺客_被动1层数 * 当前技能等级[4]), '暴击率')}({刺客_被动1层数}/{刺客_被动1最多层数}层)",
				duelo.entorno_texto({
					"刺客_被动1层数 * 当前技能等级[4]": capas_pasiva_1 * jugador.valores_habilidad[V_PASIVA_1],
					"刺客_被动1层数": capas_pasiva_1,
					"刺客_被动1最多层数": capas_maximas(),
				})))
	if bono_dano_critico > 0.0:
		textos.append(Idioma.formatear("{技能名(2)}:暴击伤害+{上色(刺客_技能2暴击伤害, '暴击伤害')}(下次暴击用掉)",
				duelo.entorno_texto({"刺客_技能2暴击伤害": bono_dano_critico})))
	if reduccion_pasiva_2 > 0.0:
		textos.append(Idioma.formatear("{技能名(5)}:敌人下一回合造成的伤害-{上色(数值文字(刺客_被动2减伤), '伤害')}%",
				duelo.entorno_texto({"刺客_被动2减伤": reduccion_pasiva_2})))
	return textos


## Rama 刺客 de 玩家最强一击(): además del básico, la habilidad 1 si hay energía para ella y la
## definitiva si está disponible; las dos pueden ser críticas (con el crítico medio).
func golpes_previstos(ia: IAEnemigo) -> Array[float]:
	var jugador := ia.jugador
	var golpes := super(ia)
	var ataque := ataque_en_combate(jugador)
	if jugador.energia >= Datos.num(Datos.S_CLASES, "刺客_技能1消耗能量"):
		golpes.append(ia.dano_de_golpe_del_jugador(ataque * jugador.valores_habilidad[V_GOLPE] / 100.0, true))
	if definitiva_disponible(ia.duelo):
		golpes.append(ia.dano_de_golpe_del_jugador(ataque * jugador.valores_habilidad[V_DEFINITIVA] / 100.0, true))
	return golpes


## Rama 刺客 de 对策检查(): mientras dura la pasiva 2 (el jugador acaba de hacer un crítico y este
## turno le quita daño), la IA se guarda los golpes pesados: espera con algo útil o da el golpe normal.
## En tiempo real la pasiva 2 la lleva el enemigo: cuenta si es el que decide.
func contramedida_al_revisar(ia: IAEnemigo, casilla: Enemigo.Casilla, _amenaza: float) -> IAEnemigo.Contramedida:
	var ritmo_roto := reduccion_pasiva_2 > 0.0 or ia.enemigo.reduccion_de_su_dano > 0.0
	if not ritmo_roto or not ia.es_golpe_pesado(ia.enemigo.habilidad_de(casilla)):
		return null
	var explicacion := Idioma.formatear_tres(FRASE_RITMO_ROTO["zh"], FRASE_RITMO_ROTO["es"], FRASE_RITMO_ROTO["en"],
			ia.duelo.entorno_texto())
	return IAEnemigo.Contramedida.new(ia.esperar_o_golpear(), explicacion)

class_name Tanque
extends ClaseJugador
## 坦克. Escudo y devolver el daño:
##   · Habilidad 1 (举盾): gana escudo = un % de la defensa de combate, sin pasar de un tope (otro %
##     de la defensa). Cuesta 坦克_技能1消耗能量. No falla.
##   · Habilidad 2 (反击之盾): el próximo golpe que le haga daño en el turno del enemigo le quita
##     坦克_技能2减伤 % y le devuelve al enemigo un % del daño sufrido. Si en ese turno no le hacen
##     daño, se pierde. Cuesta 坦克_技能2消耗能量.
##   · Definitiva (护盾冲击): pega escudo × %. Solo si acierta gasta el escudo (y la energía).
##   · Pasiva 1 (强力体魄): el ataque básico suma un % de la defensa de combate.
##   · Pasiva 2 (人性刺猬): devuelve un % del daño sufrido, salvo en el golpe que para la habilidad 2.
##   · Pasiva pre-avanzada: defensa base +%; no es de combate, está en Jugador.actualizar_stats_finales().
## El daño devuelto va por Duelo.dano_extra_al_enemigo() (玩家额外伤害()): no falla, no es crítico
## y la defensa del enemigo lo reduce. «Daño sufrido» = ClaseJugador.DanoRecibido.dano_sufrido().
##
## En tiempo real (descripciones_habilidades.json; números en 技能 de datos_atb.json): el escudo dura
## 护盾持续秒数 desde la última vez que gana escudo (ClaseJugador.escudo_ganado()), la habilidad 2 vale
## 技能2持续秒数 (la gasta el primer daño de cualquier enemigo y, si no llega, se pierde) y la definitiva
## pega en el área de 大招范围 × 大招范围 casillas alrededor de él.

# Posiciones de Jugador.valores_habilidad para el Tanque (技能位置_坦克 = [0, 1, 1, 2, 3, 4, 5]).
const V_BASICO := 0  ## % del ataque básico
const V_ESCUDO := 1  ## Habilidad 1: escudo que da, en % de la defensa
const V_ESCUDO_TOPE := 2  ## Habilidad 1: tope del escudo, en % de la defensa
const V_DEVOLVER := 3  ## Habilidad 2: % del daño sufrido que devuelve
const V_DEFINITIVA := 4  ## Definitiva: % del escudo que pega
const V_PASIVA_1 := 5  ## Pasiva 1: % de la defensa que suma el básico
const V_PASIVA_2 := 6  ## Pasiva 2: % del daño sufrido que devuelve

## Frases con las que la IA de nivel 5 explica sus contramedidas contra el Tanque. El original las
## escribe a mano en cada idioma (no pasan por 文(), así que no están en textos.json). Son avisos de
## depuración: el jugador no las ve.
## 主动对策(), rama 坦克: le rompe el escudo antes de que lance la definitiva.
const FRASE_ROMPER_ESCUDO := {
	"zh": "{敌人名字}想在你放【{技能名(3)}】之前把护盾打掉！",
	"es": "¡{敌人名字文字()} quiere romperte el escudo antes de tu【{技能名(3)}】!",
	"en": "{敌人名字文字()} wants to break your shield before your【{技能名(3)}】!",
}
## 对策检查(), rama 重装骑士 / 坦克: no le pega mientras tiene la habilidad 2 preparada.
const FRASE_HABILIDAD_2_VISTA := {
	"zh": "{敌人名字}看穿了你的【{技能2名字}】……",
	"es": "{敌人名字文字()} ve venir tu【{技能2名字}】...",
	"en": "{敌人名字文字()} sees your【{技能2名字}】coming...",
}

var reduccion_proximo_golpe: float = 0.0  ## 坦克_下次受伤减免: % que quita la habilidad 2 (0 = no está preparada)
## Tiempo real: los segundos que le quedan a la habilidad 2 preparada (0 = no está, o es por turnos).
var segundos_habilidad_2: float = 0.0


func limpiar_estado() -> void:
	reduccion_proximo_golpe = 0.0
	segundos_habilidad_2 = 0.0


## Tiempo real: el escudo dura 护盾持续秒数 (15 s).
func duracion_escudo() -> float:
	return dato_de_tiempo_real(Jugador.CLASE_TANQUE, "护盾持续秒数")


## Efecto de líder (DISENO_ATB.md y respuestas L1 del 2026-11-21): se queda el 承受比例 % (25) de cada golpe a
## un compañero, esté donde esté. Su parte es solo daño (Duelo.recibir_parte_de_un_golpe()).
func parte_de_dano_de_companeros(_jugador: Jugador) -> float:
	return dato_de_lider(Jugador.CLASE_TANQUE, "承受比例")


## 坦克普攻额外伤害(): con la pasiva 1, el básico suma un % de la defensa de combate.
func dano_extra_basico(duelo: Duelo) -> float:
	var jugador := duelo.jugador
	if jugador.pasiva_1_desbloqueada:
		return defensa_en_combate(jugador) * jugador.valores_habilidad[V_PASIVA_1] / 100.0
	return 0.0


## Rama 坦克 de 玩家受到伤害减免(): la habilidad 2 preparada.
func reduccion_dano_recibido(_duelo: Duelo) -> float:
	return reduccion_proximo_golpe


## Contra un enemigo va el básico; lo demás es sobre sí mismo, también la definitiva (护盾冲击), que en
## tiempo real pega en el área alrededor de él. (Por turnos esto no se usa: allí pega al único enemigo.)
func accion_con_objetivo(accion: int) -> bool:
	return accion == Duelo.Accion.BASICO


func usar_habilidad(duelo: Duelo, accion: int) -> bool:
	match accion:
		Duelo.Accion.HABILIDAD_1:
			return _alzar_el_escudo(duelo)
		Duelo.Accion.HABILIDAD_2:
			return _escudo_de_contraataque(duelo)
		Duelo.Accion.DEFINITIVA:
			return _embestida_de_escudo(duelo)
	return false


## 坦克系加护盾(): la habilidad 1 del Tanque (y, cuando se porte, la de 荆棘盾兵). Gana de escudo la
## defensa de combate × `porcentaje` %, sin pasar de la defensa × `porcentaje_tope` %. No falla.
## Devuelve false, sin gastar nada, si falta energía o el escudo ya está en el tope.
static func ganar_escudo(duelo: Duelo, porcentaje: float, porcentaje_tope: float, coste: float) -> bool:
	var jugador := duelo.jugador
	if jugador.energia < coste:
		duelo.decir(">> 能量不足!（需要{上色(消耗能量, '能量')}点）", {"消耗能量": coste})
		return false
	var defensa := duelo.clase.defensa_en_combate(jugador)
	var tope := defensa * porcentaje_tope / 100.0
	if jugador.escudo >= tope:
		duelo.decir(">> 护盾已经满了!（上限{上色(round(护盾上限), '护盾')}点）", {"护盾上限": tope})
		return false
	var ganado := minf(defensa * porcentaje / 100.0, tope - jugador.escudo)
	jugador.escudo += ganado
	duelo.clase.escudo_ganado(duelo)
	jugador.energia -= coste
	duelo.decir("你使用了【{技能名(1)}】！获得了{上色(round(获得), '护盾')}点护盾（{上色(round(当前护盾), '护盾')}/{上色(round(护盾上限), '护盾')}）", {
		"获得": ganado,
		"当前护盾": jugador.escudo,
		"护盾上限": tope,
	})
	return true


## 坦克技能1()
func _alzar_el_escudo(duelo: Duelo) -> bool:
	var valores := duelo.jugador.valores_habilidad
	return ganar_escudo(duelo, valores[V_ESCUDO], valores[V_ESCUDO_TOPE], Datos.num(Datos.S_CLASES, "坦克_技能1消耗能量"))


## 坦克技能2(): prepara la reducción; gastarla y devolver el daño van en al_recibir_dano(), y
## perderla si no le hacen daño, en fin_de_turno().
func _escudo_de_contraataque(duelo: Duelo) -> bool:
	if reduccion_proximo_golpe > 0.0:
		duelo.decir(">> 已经准备好了，下次受到的伤害会减少!")
		return false
	var coste := Datos.num(Datos.S_CLASES, "坦克_技能2消耗能量")
	if duelo.jugador.energia < coste:
		duelo.decir(">> 能量不足!（需要{上色(坦克_技能2消耗能量, '能量')}点）", {"坦克_技能2消耗能量": coste})
		return false
	reduccion_proximo_golpe = Datos.num(Datos.S_CLASES, "坦克_技能2减伤")
	duelo.jugador.energia -= coste
	if duelo.en_tiempo_real():
		segundos_habilidad_2 = dato_de_tiempo_real(Jugador.CLASE_TANQUE, "技能2持续秒数")
		duelo.decir("你使用了【{技能名(2)}】！{持续秒数}秒内敌人下一次对你造成的伤害减少{上色(坦克_下次受伤减免, '伤害')}%，受到伤害以后把{上色(当前技能等级[3], '伤害')}%回敬给它（没受到伤害就取消）",
				_entorno_habilidad_2(duelo.jugador))
	else:
		duelo.decir("你使用了【{技能名(2)}】！敌人下一回合的伤害减少{上色(坦克_下次受伤减免, '伤害')}%，受到伤害以后把{上色(当前技能等级[3], '伤害')}%回敬给它（没受到伤害就取消）",
				_entorno_habilidad_2(duelo.jugador))
	return true


## 坦克大招(): pega escudo × %. Como las demás definitivas, solo si acierta gasta lo que usa (aquí el
## escudo y la energía). Que haya energía suficiente ya lo comprobó el Duelo.
func _embestida_de_escudo(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	if jugador.escudo <= 0.0:
		duelo.decir(">> 没有护盾，放【{技能名(3)}】也没有伤害!（先用【{技能名(1)}】攒点护盾）")
		return false
	if duelo.en_tiempo_real():
		return _embestida_en_area(duelo)
	duelo.decir("你使用了【{技能名(3)}】！")
	var escudo := jugador.escudo
	var dano := duelo.atacar_enemigo(0.0, escudo * jugador.valores_habilidad[V_DEFINITIVA] / 100.0)
	if dano > 0.0:
		jugador.escudo = 0.0
		jugador.energia = 0.0
		duelo.decir(">> 用掉了{上色(round(护盾), '护盾')}点护盾。", {"护盾": escudo})
	else:
		duelo.decir(">> 没打中，护盾还在。")
	return true


## La definitiva en tiempo real (descripción: «以自身为中心的3x3范围伤害»; respuestas del 2026-11-21): pega
## escudo × % a cada enemigo de las 大招范围 × 大招范围 casillas alrededor de él; no falla ni es crítica; cada
## golpe es suyo (sube su odio con ese enemigo). Siempre gasta el escudo y la energía, también si no hay
## nadie en el área.
func _embestida_en_area(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	duelo.decir("你使用了【{技能名(3)}】！")
	var escudo := jugador.escudo
	var lado := roundi(dato_de_tiempo_real(Jugador.CLASE_TANQUE, "大招范围"))
	var en_el_area := duelo.duelos_alrededor(lado)
	if en_el_area.is_empty():
		duelo.decir(">> 周围{范围}×{范围}格内没有敌人。", {"范围": lado})
	for con_uno in en_el_area:
		con_uno.atacar_enemigo(0.0, escudo * jugador.valores_habilidad[V_DEFINITIVA] / 100.0, false, false, false, true)
	jugador.escudo = 0.0
	jugador.energia = 0.0
	duelo.decir(">> 用掉了{上色(round(护盾), '护盾')}点护盾。", {"护盾": escudo})
	return true


## Rama 坦克 de 敌人对玩家造成伤害() y de 坦克系受伤以后(). Si la habilidad 2 estaba preparada, este
## es el golpe que para: se gasta (aunque el golpe lo mate) y, si sigue vivo, devuelve su % del daño
## sufrido. Si no estaba preparada, devuelve el suyo la pasiva 2. Nunca las dos en el mismo golpe.
func al_recibir_dano(duelo: Duelo, golpe: ClaseJugador.DanoRecibido) -> void:
	var lo_paro_la_habilidad_2 := reduccion_proximo_golpe > 0.0
	reduccion_proximo_golpe = 0.0
	segundos_habilidad_2 = 0.0
	var jugador := duelo.jugador
	if jugador.vida <= 0.0:
		return
	if lo_paro_la_habilidad_2:
		duelo.dano_extra_al_enemigo(golpe.dano_sufrido() * jugador.valores_habilidad[V_DEVOLVER] / 100.0, false,
				Idioma.formatear("{技能名(2)}·回敬", duelo.entorno_texto()))
	elif jugador.pasiva_2_desbloqueada:
		duelo.dano_extra_al_enemigo(golpe.dano_sufrido() * jugador.valores_habilidad[V_PASIVA_2] / 100.0, false,
				Idioma.formatear("{技能名(5)}·回敬", duelo.entorno_texto()))


## Rama 坦克 de 回合结束(): si el turno del enemigo acaba y la habilidad 2 sigue preparada (no le
## hicieron daño: falló, pastó…), se pierde.
func fin_de_turno(duelo: Duelo, quien: StringName) -> void:
	if quien == Combate.ENEMIGO and reduccion_proximo_golpe > 0.0:
		reduccion_proximo_golpe = 0.0
		duelo.decir(">> 这回合没有受到伤害，【{技能名(2)}】的效果取消了。")


## Tiempo real: el escudo (en la base) y la habilidad 2, que si en sus 技能2持续秒数 no le hacen daño
## se pierde (es la rama 坦克 de 回合结束() en segundos).
func avanzar_tiempo(duelo: Duelo, segundos: float) -> void:
	super(duelo, segundos)
	if segundos_habilidad_2 <= 0.0:
		return
	segundos_habilidad_2 = segundos_tras(segundos_habilidad_2, segundos)
	if segundos_habilidad_2 == 0.0 and reduccion_proximo_golpe > 0.0:
		reduccion_proximo_golpe = 0.0
		duelo.decir(">> {持续秒数}秒内没有受到伤害，【{技能名(2)}】的效果取消了。", _entorno_habilidad_2(duelo.jugador))


func textos_estado(duelo: Duelo) -> Array[Dictionary]:
	var textos: Array[Dictionary] = []
	if reduccion_proximo_golpe > 0.0 and segundos_habilidad_2 > 0.0:
		var entorno := _entorno_habilidad_2(duelo.jugador)
		entorno["剩余秒数"] = TextoEstado.segundos_que_quedan(segundos_habilidad_2)
		textos.append(Idioma.formatear("{技能名(2)}:下次受到的伤害-{上色(坦克_下次受伤减免, '伤害')}%,回敬{上色(当前技能等级[3], '伤害')}%(还剩{剩余秒数}秒)",
				duelo.entorno_texto(entorno)))
	elif reduccion_proximo_golpe > 0.0:
		textos.append(Idioma.formatear("{技能名(2)}:下次受到的伤害-{上色(坦克_下次受伤减免, '伤害')}%,回敬{上色(当前技能等级[3], '伤害')}%",
				duelo.entorno_texto(_entorno_habilidad_2(duelo.jugador))))
	return textos


## Rama 坦克 de 玩家最强一击(): además del básico (que con la pasiva 1 suma defensa), la definitiva
## si está lista y hay escudo. No puede ser crítica.
func golpes_previstos(ia: IAEnemigo) -> Array[float]:
	var jugador := ia.jugador
	var golpes := super(ia)
	if definitiva_disponible(ia.duelo) and jugador.escudo > 0.0:
		golpes.append(ia.dano_de_golpe_del_jugador(jugador.escudo * jugador.valores_habilidad[V_DEFINITIVA] / 100.0))
	return golpes


## Rama 坦克 de 主动对策(): con la energía para la definitiva, escudo y sin la habilidad 2 preparada,
## la IA usa su ataque más doloroso para romperle el escudo antes de que lo lance.
func contramedida_activa(ia: IAEnemigo, amenaza: float) -> IAEnemigo.Contramedida:
	if reduccion_proximo_golpe > 0.0 or not definitiva_disponible(ia.duelo) or ia.jugador.escudo <= 0.0:
		return null
	var explicacion := Idioma.formatear_tres(FRASE_ROMPER_ESCUDO["zh"], FRASE_ROMPER_ESCUDO["es"], FRASE_ROMPER_ESCUDO["en"],
			ia.duelo.entorno_texto())
	return IAEnemigo.Contramedida.new(ia.ataque_mas_doloroso(amenaza), explicacion)


## Rama 坦克 de 对策检查(): con la habilidad 2 preparada, si la IA pensaba pegarle (y que le
## devolviera el daño), espera con algo útil o da el golpe normal, el más flojo.
func contramedida_al_revisar(ia: IAEnemigo, casilla: Enemigo.Casilla, _amenaza: float) -> IAEnemigo.Contramedida:
	if reduccion_proximo_golpe <= 0.0 or not ia.es_ataque(ia.enemigo.habilidad_de(casilla)):
		return null
	# 技能名(2, 形态="防御形态") en el original: el 形态 solo cambia algo con 重装骑士.
	var explicacion := Idioma.formatear_tres(FRASE_HABILIDAD_2_VISTA["zh"], FRASE_HABILIDAD_2_VISTA["es"], FRASE_HABILIDAD_2_VISTA["en"],
			ia.duelo.entorno_texto({"技能2名字": Idioma.nombre_tres(ia.jugador.nombre_habilidad(2))}))
	return IAEnemigo.Contramedida.new(ia.esperar_o_golpear(), explicacion)


func _entorno_habilidad_2(jugador: Jugador) -> Dictionary:
	return {
		"坦克_下次受伤减免": reduccion_proximo_golpe,
		"当前技能等级[3]": jugador.valores_habilidad[V_DEVOLVER],
		"持续秒数": Idioma.texto_valor(dato_de_tiempo_real(Jugador.CLASE_TANQUE, "技能2持续秒数")),
	}

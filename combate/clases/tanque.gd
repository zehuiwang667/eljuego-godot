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
## El daño devuelto va por Combate.dano_extra_al_enemigo() (玩家额外伤害()): no falla, no es crítico
## y la defensa del enemigo lo reduce. «Daño sufrido» = ClaseJugador.DanoRecibido.dano_sufrido().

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


func limpiar_estado() -> void:
	reduccion_proximo_golpe = 0.0


## 坦克普攻额外伤害(): con la pasiva 1, el básico suma un % de la defensa de combate.
func dano_extra_basico(combate: Combate) -> float:
	var jugador := combate.jugador
	if jugador.pasiva_1_desbloqueada:
		return defensa_en_combate(jugador) * jugador.valores_habilidad[V_PASIVA_1] / 100.0
	return 0.0


## Rama 坦克 de 玩家受到伤害减免(): la habilidad 2 preparada.
func reduccion_dano_recibido(_combate: Combate) -> float:
	return reduccion_proximo_golpe


func usar_habilidad(combate: Combate, accion: int) -> bool:
	match accion:
		Combate.Accion.HABILIDAD_1:
			return _alzar_el_escudo(combate)
		Combate.Accion.HABILIDAD_2:
			return _escudo_de_contraataque(combate)
		Combate.Accion.DEFINITIVA:
			return _embestida_de_escudo(combate)
	return false


## 坦克系加护盾(): la habilidad 1 del Tanque (y, cuando se porte, la de 荆棘盾兵). Gana de escudo la
## defensa de combate × `porcentaje` %, sin pasar de la defensa × `porcentaje_tope` %. No falla.
## Devuelve false, sin gastar nada, si falta energía o el escudo ya está en el tope.
static func ganar_escudo(combate: Combate, porcentaje: float, porcentaje_tope: float, coste: float) -> bool:
	var jugador := combate.jugador
	if jugador.energia < coste:
		combate.decir(">> 能量不足!（需要{上色(消耗能量, '能量')}点）", {"消耗能量": coste})
		return false
	var defensa := combate.clase.defensa_en_combate(jugador)
	var tope := defensa * porcentaje_tope / 100.0
	if jugador.escudo >= tope:
		combate.decir(">> 护盾已经满了!（上限{上色(round(护盾上限), '护盾')}点）", {"护盾上限": tope})
		return false
	var ganado := minf(defensa * porcentaje / 100.0, tope - jugador.escudo)
	jugador.escudo += ganado
	jugador.energia -= coste
	combate.decir("你使用了【{技能名(1)}】！获得了{上色(round(获得), '护盾')}点护盾（{上色(round(当前护盾), '护盾')}/{上色(round(护盾上限), '护盾')}）", {
		"获得": ganado,
		"当前护盾": jugador.escudo,
		"护盾上限": tope,
	})
	return true


## 坦克技能1()
func _alzar_el_escudo(combate: Combate) -> bool:
	var valores := combate.jugador.valores_habilidad
	return ganar_escudo(combate, valores[V_ESCUDO], valores[V_ESCUDO_TOPE], Datos.num(Datos.S_CLASES, "坦克_技能1消耗能量"))


## 坦克技能2(): prepara la reducción; gastarla y devolver el daño van en al_recibir_dano(), y
## perderla si no le hacen daño, en fin_de_turno().
func _escudo_de_contraataque(combate: Combate) -> bool:
	if reduccion_proximo_golpe > 0.0:
		combate.decir(">> 已经准备好了，下次受到的伤害会减少!")
		return false
	var coste := Datos.num(Datos.S_CLASES, "坦克_技能2消耗能量")
	if combate.jugador.energia < coste:
		combate.decir(">> 能量不足!（需要{上色(坦克_技能2消耗能量, '能量')}点）", {"坦克_技能2消耗能量": coste})
		return false
	reduccion_proximo_golpe = Datos.num(Datos.S_CLASES, "坦克_技能2减伤")
	combate.jugador.energia -= coste
	combate.decir("你使用了【{技能名(2)}】！敌人下一回合的伤害减少{上色(坦克_下次受伤减免, '伤害')}%，受到伤害以后把{上色(当前技能等级[3], '伤害')}%回敬给它（没受到伤害就取消）",
			_entorno_habilidad_2(combate.jugador))
	return true


## 坦克大招(): pega escudo × %. Como las demás definitivas, solo si acierta gasta lo que usa (aquí el
## escudo y la energía). Que haya energía suficiente ya lo comprobó Combate.
func _embestida_de_escudo(combate: Combate) -> bool:
	var jugador := combate.jugador
	if jugador.escudo <= 0.0:
		combate.decir(">> 没有护盾，放【{技能名(3)}】也没有伤害!（先用【{技能名(1)}】攒点护盾）")
		return false
	combate.decir("你使用了【{技能名(3)}】！")
	var escudo := jugador.escudo
	var dano := combate.atacar_enemigo(0.0, escudo * jugador.valores_habilidad[V_DEFINITIVA] / 100.0)
	if dano > 0.0:
		jugador.escudo = 0.0
		jugador.energia = 0.0
		combate.decir(">> 用掉了{上色(round(护盾), '护盾')}点护盾。", {"护盾": escudo})
	else:
		combate.decir(">> 没打中，护盾还在。")
	return true


## Rama 坦克 de 敌人对玩家造成伤害() y de 坦克系受伤以后(). Si la habilidad 2 estaba preparada, este
## es el golpe que para: se gasta (aunque el golpe lo mate) y, si sigue vivo, devuelve su % del daño
## sufrido. Si no estaba preparada, devuelve el suyo la pasiva 2. Nunca las dos en el mismo golpe.
func al_recibir_dano(combate: Combate, golpe: ClaseJugador.DanoRecibido) -> void:
	var lo_paro_la_habilidad_2 := reduccion_proximo_golpe > 0.0
	reduccion_proximo_golpe = 0.0
	var jugador := combate.jugador
	if jugador.vida <= 0.0:
		return
	if lo_paro_la_habilidad_2:
		combate.dano_extra_al_enemigo(golpe.dano_sufrido() * jugador.valores_habilidad[V_DEVOLVER] / 100.0, false,
				Idioma.formatear("{技能名(2)}·回敬", combate.entorno_texto()))
	elif jugador.pasiva_2_desbloqueada:
		combate.dano_extra_al_enemigo(golpe.dano_sufrido() * jugador.valores_habilidad[V_PASIVA_2] / 100.0, false,
				Idioma.formatear("{技能名(5)}·回敬", combate.entorno_texto()))


## Rama 坦克 de 回合结束(): si el turno del enemigo acaba y la habilidad 2 sigue preparada (no le
## hicieron daño: falló, pastó…), se pierde.
func fin_de_turno(combate: Combate, quien: StringName) -> void:
	if quien == Combate.ENEMIGO and reduccion_proximo_golpe > 0.0:
		reduccion_proximo_golpe = 0.0
		combate.decir(">> 这回合没有受到伤害，【{技能名(2)}】的效果取消了。")


func textos_estado(combate: Combate) -> Array[Dictionary]:
	var textos: Array[Dictionary] = []
	if reduccion_proximo_golpe > 0.0:
		textos.append(Idioma.formatear("{技能名(2)}:下次受到的伤害-{上色(坦克_下次受伤减免, '伤害')}%,回敬{上色(当前技能等级[3], '伤害')}%",
				combate.entorno_texto(_entorno_habilidad_2(combate.jugador))))
	return textos


## Rama 坦克 de 玩家最强一击(): además del básico (que con la pasiva 1 suma defensa), la definitiva
## si está lista y hay escudo. No puede ser crítica.
func golpes_previstos(ia: IAEnemigo) -> Array[float]:
	var jugador := ia.jugador
	var golpes := super(ia)
	if definitiva_disponible(ia.combate) and jugador.escudo > 0.0:
		golpes.append(ia.dano_de_golpe_del_jugador(jugador.escudo * jugador.valores_habilidad[V_DEFINITIVA] / 100.0))
	return golpes


## Rama 坦克 de 主动对策(): con la energía para la definitiva, escudo y sin la habilidad 2 preparada,
## la IA usa su ataque más doloroso para romperle el escudo antes de que lo lance.
func contramedida_activa(ia: IAEnemigo, amenaza: float) -> IAEnemigo.Contramedida:
	if reduccion_proximo_golpe > 0.0 or not definitiva_disponible(ia.combate) or ia.jugador.escudo <= 0.0:
		return null
	var explicacion := Idioma.formatear_tres(FRASE_ROMPER_ESCUDO["zh"], FRASE_ROMPER_ESCUDO["es"], FRASE_ROMPER_ESCUDO["en"],
			ia.combate.entorno_texto())
	return IAEnemigo.Contramedida.new(ia.ataque_mas_doloroso(amenaza), explicacion)


## Rama 坦克 de 对策检查(): con la habilidad 2 preparada, si la IA pensaba pegarle (y que le
## devolviera el daño), espera con algo útil o da el golpe normal, el más flojo.
func contramedida_al_revisar(ia: IAEnemigo, casilla: Enemigo.Casilla, _amenaza: float) -> IAEnemigo.Contramedida:
	if reduccion_proximo_golpe <= 0.0 or not ia.es_ataque(ia.enemigo.habilidad_de(casilla)):
		return null
	# 技能名(2, 形态="防御形态") en el original: el 形态 solo cambia algo con 重装骑士.
	var explicacion := Idioma.formatear_tres(FRASE_HABILIDAD_2_VISTA["zh"], FRASE_HABILIDAD_2_VISTA["es"], FRASE_HABILIDAD_2_VISTA["en"],
			ia.combate.entorno_texto({"技能2名字": Idioma.nombre_tres(ia.jugador.nombre_habilidad(2))}))
	return IAEnemigo.Contramedida.new(ia.esperar_o_golpear(), explicacion)


func _entorno_habilidad_2(jugador: Jugador) -> Dictionary:
	return {
		"坦克_下次受伤减免": reduccion_proximo_golpe,
		"当前技能等级[3]": jugador.valores_habilidad[V_DEVOLVER],
	}

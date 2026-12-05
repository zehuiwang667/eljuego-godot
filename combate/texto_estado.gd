class_name TextoEstado
extends RefCounted
## La barra de estado de un combate en texto, como la escribe 状态栏() con «显示详情» activado:
## un bloque para el jugador y otro para el enemigo, cada uno como texto {zh, es, en}.
## No es lógica de combate (no cambia nada): solo lee el estado. La usa la escena de prueba; la
## interfaz definitiva podrá reutilizar las piezas sueltas (estados, descripciones de habilidades).
##
## PENDIENTE de 状态栏(): las descripciones de las habilidades del jugador con sus números
## actuales (更新行动详情()), talentos, mochila y ajustes.

# Plantillas largas de 状态栏() (claves de textos.json).
const _JUGADOR := "\n[玩家]\n    生命值:【{生命值护盾文字(当前生命值, 当前护盾, 生命值上限())}】{能量文字}|攻击力:【{上色(round(战斗攻击力()), '伤害')}】|防御力:【{上色(round(战斗防御力()), '防御')}】\n    命中率:【{上色(round(当前命中率), '命中')}】|暴击率:【{上色(数值文字(round(战斗暴击率(), 1)), '暴击率')}】|暴击伤害:【{上色(round(战斗暴击伤害()), '暴击伤害')}】|金币数量:【{上色(round(当前持有金币), '金币')}】"
const _ENERGIA := "|能量:【{上色(round(当前能量), '能量')}】"
const _ESTADO_JUGADOR := "\n    状态: {战斗状态文字()}"
const _ENEMIGO := "\n[{敌人名字}]\n    生命值:【{生命值护盾文字(敌人_当前生命值, 敌人_当前护盾, 敌人_最大生命值)}】|能量:【{上色(round(敌人_当前能量), '能量')}】|攻击力:【{上色(round(敌人战斗攻击力()), '伤害')}】|防御力:【{上色(round(敌人_当前防御力), '防御')}】\n    命中率:【{上色(round(min(max(敌人_当前命中率, 0), 100)), '命中')}】|暴击率:【{上色(round(敌人_当前暴击率), '暴击率')}】|暴击伤害:【{上色(round(敌人_当前暴击伤害), '暴击伤害')}】|智能等级:【{敌人_智能等级}】"
const _ESTADO_ENEMIGO := "\n    状态: {敌人状态文字()}"
const _HABILIDAD_ENEMIGO := "\n    {技能}: {敌人技能说明(技能)}"

## Como une el original los efectos activos de una misma línea.
const SEPARADOR_ESTADOS := " | "


## Bloque del jugador: stats de combate y efectos activos.
static func jugador(duelo: Duelo) -> Dictionary:
	var j := duelo.jugador
	var energia := Idioma.igual("")
	if duelo.clase.usa_energia():
		energia = Idioma.formatear(_ENERGIA, {"当前能量": j.energia})
	var bloques: Array = [Idioma.formatear(_JUGADOR, {
		"当前生命值": j.vida,
		"当前护盾": j.escudo,
		"生命值上限()": j.vida_maxima(),
		"能量文字": energia,
		"战斗攻击力()": duelo.clase.ataque_en_combate(j),
		"战斗防御力()": duelo.clase.defensa_en_combate(j),
		"当前命中率": j.precision,
		"战斗暴击率()": duelo.clase.prob_critico_en_combate(j),
		"战斗暴击伤害()": duelo.clase.dano_critico_en_combate(j),
		"当前持有金币": j.monedas,
	})]
	var estados := duelo.clase.textos_estado(duelo)
	if not estados.is_empty():
		bloques.append(Idioma.formatear(_ESTADO_JUGADOR, {"战斗状态文字()": Idioma.unir(estados, SEPARADOR_ESTADOS)}))
	return Idioma.unir(bloques)


## Bloque del enemigo: stats, efectos activos y sus cuatro habilidades explicadas.
static func enemigo(duelo: Duelo) -> Dictionary:
	var e := duelo.enemigo
	var bloques: Array = [Idioma.formatear(_ENEMIGO, duelo.entorno_texto({
		"敌人_当前生命值": e.vida,
		"敌人_当前护盾": e.escudo,
		"敌人_最大生命值": e.vida_max,
		"敌人_当前能量": e.energia,
		"敌人战斗攻击力()": e.ataque_en_combate(),
		"敌人_当前防御力": e.defensa_en_combate(),
		"敌人_当前命中率": e.precision,
		"敌人_当前暴击率": e.prob_critico,
		"敌人_当前暴击伤害": e.dano_critico,
		"敌人_智能等级": e.nivel_ia,
	}))]
	var estados := estados_enemigo(e)
	if not estados.is_empty():
		bloques.append(Idioma.formatear(_ESTADO_ENEMIGO, {"敌人状态文字()": Idioma.unir(estados, SEPARADOR_ESTADOS)}))
	for habilidad in e.habilidades:
		bloques.append(Idioma.formatear(_HABILIDAD_ENEMIGO, {
			"技能": habilidad,
			"敌人技能说明(技能)": descripcion_habilidad_enemigo(e, habilidad),
		}))
	return Idioma.unir(bloques)


## 敌人状态文字(): efectos activos del enemigo (el escudo no: va junto a la vida). En el combate en
## tiempo real lo que queda va en segundos enteros, redondeados hacia arriba (como una cuenta atrás).
static func estados_enemigo(e: Enemigo) -> Array[Dictionary]:
	var estados: Array[Dictionary] = []
	if e.turnos_sed_de_sangre > 0:
		estados.append(Idioma.formatear("嗜血:攻击力+{上色(加了, '伤害')}(还剩{敌人_嗜血剩余回合}回合)", {
			"加了": Idioma.redondear(e.ataque_en_combate() - e.ataque),
			"敌人_嗜血剩余回合": e.turnos_sed_de_sangre,
		}))
	elif e.segundos_sed_de_sangre > 0.0:
		estados.append(Idioma.formatear("嗜血:攻击力+{上色(加了, '伤害')}(还剩{剩余秒数}秒)", {
			"加了": Idioma.redondear(e.ataque_en_combate() - e.ataque),
			"剩余秒数": segundos_que_quedan(e.segundos_sed_de_sangre),
		}))
	if e.enfriamiento_endurecerse > 0:
		estados.append(Idioma.formatear("变硬冷却中(还要等{敌人_变硬冷却}回合)", {"敌人_变硬冷却": e.enfriamiento_endurecerse}))
	elif e.segundos_endurecerse > 0.0:
		estados.append(Idioma.formatear("变硬冷却中(还要等{剩余秒数}秒)", {"剩余秒数": segundos_que_quedan(e.segundos_endurecerse)}))
	# Tiempo real: lo que hace de menos por la pasiva 2 de un 刺客 (扰乱).
	if e.reduccion_de_su_dano > 0.0 and e.segundos_reduccion_de_su_dano > 0.0:
		estados.append(Idioma.formatear("{来源}:造成的伤害-{上色(数值文字(减少), '伤害')}%(还剩{剩余秒数}秒)", {
			"来源": e.origen_reduccion_de_su_dano,
			"减少": e.reduccion_de_su_dano,
			"剩余秒数": segundos_que_quedan(e.segundos_reduccion_de_su_dano),
		}))
	# Tiempo real: las capas de defensa rota del efecto de líder del 拳脚武师.
	if e.capas_defensa_rota > 0 and e.segundos_defensa_rota > 0.0:
		estados.append(Idioma.formatear("队长效果:防御力-{上色(数值文字(降低), '防御')}%({层数}/{最多层数}层,还剩{剩余秒数}秒)", {
			"降低": e.capas_defensa_rota * e.defensa_rota_por_capa,
			"层数": e.capas_defensa_rota,
			"最多层数": e.tope_defensa_rota,
			"剩余秒数": segundos_que_quedan(e.segundos_defensa_rota),
		}))
	# Tiempo real: el 悬赏 de un 商人 (lo que recibe de más y el oro que paga al caer, sin el oro extra del líder).
	if e.tiene_recompensa():
		estados.append(Idioma.formatear("悬赏:受到的伤害+{上色(数值文字(悬赏加成), '伤害')}%,赏金{上色(数值文字(悬赏金币), '金币')}G", {
			"悬赏加成": e.recompensa_dano_de_mas,
			"悬赏金币": e.recompensa_oro,
		}))
	return estados


## Los segundos que quedan de una cuenta atrás, para enseñarlos: enteros, redondeados hacia arriba
## (con 0,05 s se enseña 1).
static func segundos_que_quedan(segundos: float) -> int:
	return ceili(segundos - 0.000001)


## Lo mismo en décimas, para las cuentas cortas (un aturdimiento de 0,3 s): redondeado hacia arriba (con 0,45 s, 0,5).
static func decimas_que_quedan(segundos: float) -> float:
	return ceilf(segundos * 10.0 - 0.000001) / 10.0


## 敌人技能说明(): qué hace una habilidad enemiga, con sus números actuales (sin contar todavía
## la defensa del jugador).
static func descripcion_habilidad_enemigo(e: Enemigo, habilidad: String) -> Dictionary:
	var seccion := Datos.S_HABILIDADES_ENEMIGO
	var dano := Idioma.redondear(e.ataque_en_combate() * HabilidadesEnemigo.multiplicador(habilidad) / 100.0)
	var coste := HabilidadesEnemigo.coste_energia(habilidad, e)
	match habilidad:
		HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.GOLPE_SUPREMO:
			return Idioma.formatear("造成{上色(伤害, '伤害')}点伤害(可以暴击),打中获得{上色(敌人技能获得能量(技能), '能量')}点能量", {
				"伤害": dano,
				"敌人技能获得能量(技能)": HabilidadesEnemigo.energia_ganada(habilidad),
			})
		HabilidadesEnemigo.GOLPE_FUERTE, HabilidadesEnemigo.GOLPE_BESTIAL:
			return Idioma.formatear("造成{上色(伤害, '伤害')}点伤害,打中消耗{上色(敌人技能消耗能量(技能), '能量')}点能量", {
				"伤害": dano,
				"敌人技能消耗能量(技能)": coste,
			})
		HabilidadesEnemigo.DEFINITIVA, HabilidadesEnemigo.ULTRADEFINITIVA:
			return Idioma.formatear("要满能量,造成{上色(伤害, '伤害')}点伤害,打中能量清零", {"伤害": dano})
		HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.PASTAR_CON_ESTILO:
			var rango := HabilidadesEnemigo.rango_pastar(habilidad)
			return Idioma.formatear("恢复{上色(round(敌人_最大生命值 * 最少 / 100), '生命')}~{上色(round(敌人_最大生命值 * 最多 / 100), '生命')}点生命值,消耗{上色(敌人技能消耗能量(技能), '能量')}点能量", {
				"敌人_最大生命值 * 最少 / 100": e.vida_max * rango.x / 100.0,
				"敌人_最大生命值 * 最多 / 100": e.vida_max * rango.y / 100.0,
				"敌人技能消耗能量(技能)": coste,
			})
		HabilidadesEnemigo.ENDURECERSE:
			# La coletilla del enfriamiento la escribe el original a mano, fuera de 文().
			var enfriamiento := Idioma.igual("")
			if e.enfriamiento_endurecerse > 0:
				enfriamiento = Idioma.tres(
						",冷却中(还要等%d回合)" % e.enfriamiento_endurecerse,
						"; en enfriamiento (faltan %d turnos)" % e.enfriamiento_endurecerse,
						"; on cooldown (%d turns left)" % e.enfriamiento_endurecerse)
			return Idioma.formatear("获得{上色(round(敌人_当前防御力 * 敌人_变硬 / 100), '护盾')}点护盾(最多叠到{上色(round(敌人护盾上限()), '护盾')}点),消耗{上色(敌人_变硬消耗能量, '能量')}点能量,冷却{敌人_变硬冷却回合}回合(用的那回合算第1回合){冷却说明[0]}", {
				"敌人_当前防御力 * 敌人_变硬 / 100": e.defensa_en_combate() * Datos.num(seccion, "敌人_变硬") / 100.0,
				"敌人护盾上限()": e.escudo_maximo(),
				"敌人_变硬消耗能量": coste,
				"敌人_变硬冷却回合": Datos.num(seccion, "敌人_变硬冷却回合"),
				"冷却说明[0]": enfriamiento,
				"冷却说明[1]": enfriamiento,
				"冷却说明[2]": enfriamiento,
			})
		HabilidadesEnemigo.SED_DE_SANGRE:
			return Idioma.formatear("攻击力+{上色(round(敌人_当前攻击力 * 敌人_嗜血攻击力增加 / 100), '伤害')},持续{敌人_嗜血持续回合}回合(用的那回合算第1回合),消耗{上色(敌人_嗜血消耗能量, '能量')}点能量", {
				"敌人_当前攻击力 * 敌人_嗜血攻击力增加 / 100": e.ataque * Datos.num(seccion, "敌人_嗜血攻击力增加") / 100.0,
				"敌人_嗜血持续回合": Datos.num(seccion, "敌人_嗜血持续回合"),
				"敌人_嗜血消耗能量": coste,
			})
		HabilidadesEnemigo.ABSORBER:
			return Idioma.formatear("造成{上色(伤害, '伤害')}点伤害,回打出来的伤害的{上色(敌人_汲取恢复, '生命')}%生命值,打中消耗{上色(敌人_汲取消耗能量, '能量')}点能量", {
				"伤害": dano,
				"敌人_汲取恢复": Datos.num(seccion, "敌人_汲取恢复"),
				"敌人_汲取消耗能量": coste,
			})
		HabilidadesEnemigo.AUTODESTRUCCION:
			return Idioma.formatear("要满能量,一定打中,造成{上色(自爆伤害, '伤害')}点伤害(它的生命值越多越痛),然后它自己也炸没了", {
				"自爆伤害": Idioma.redondear(e.vida * Datos.num(seccion, "敌人_自爆倍率") / 100.0),
			})
		HabilidadesEnemigo.ARDER_JUNTOS:
			var quemado := e.vida * Datos.num(seccion, "敌人_俱焚消耗生命值") / 100.0
			return Idioma.formatear("要满能量,烧掉自己{上色(round(消耗), '生命')}点生命值,一定打中,造成{上色(round(消耗 * 敌人_俱焚倍率 / 100), '伤害')}点伤害", {
				"消耗": quemado,
				"消耗 * 敌人_俱焚倍率 / 100": quemado * Datos.num(seccion, "敌人_俱焚倍率") / 100.0,
			})
	return Idioma.igual("")

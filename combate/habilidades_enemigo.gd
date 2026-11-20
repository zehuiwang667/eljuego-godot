class_name HabilidadesEnemigo
extends RefCounted
## Las 13 habilidades enemigas: sus números (que salen de Datos) y lo que hacen (敌人用技能()).
## Sin estado: solo funciones estáticas.

# Nombres originales (敌人技能列表).
const GOLPE := "平A"
const GOLPE_FUERTE := "重击"
const PASTAR := "吃草"
const DEFINITIVA := "大招"
const GOLPE_SUPREMO := "至尊平A"
const GOLPE_BESTIAL := "蛮横重击"
const PASTAR_CON_ESTILO := "霸气吃草"
const ULTRADEFINITIVA := "究极大招"
const ENDURECERSE := "变硬"
const SED_DE_SANGRE := "嗜血"
const ABSORBER := "汲取"
const AUTODESTRUCCION := "自爆"
const ARDER_JUNTOS := "俱焚"

const CASILLA_GOLPE := "平A格"
const CASILLA_DEFINITIVA := "大招格"

## Las que hacen daño según el ataque del enemigo (敌人技能倍率() devuelve 0 para el resto).
const _CON_MULTIPLICADOR: Array[String] = [GOLPE, GOLPE_SUPREMO, GOLPE_FUERTE, GOLPE_BESTIAL, DEFINITIVA, ULTRADEFINITIVA, ABSORBER]
## Las que gastan una cantidad fija de energía.
const _CON_COSTE: Array[String] = [GOLPE_FUERTE, GOLPE_BESTIAL, PASTAR, PASTAR_CON_ESTILO, SED_DE_SANGRE, ABSORBER, ENDURECERSE]
## Las que dan energía al acertar.
const _DAN_ENERGIA: Array[String] = [GOLPE, GOLPE_SUPREMO]


static func _dato(clave: String) -> float:
	return Datos.num(Datos.S_HABILIDADES_ENEMIGO, clave)


## 敌人技能倍率(): % del ataque que hace de daño (0 si no pega con el ataque).
static func multiplicador(habilidad: String) -> float:
	if _CON_MULTIPLICADOR.has(habilidad):
		return _dato("敌人_%s倍率" % habilidad)
	return 0.0


## 敌人技能消耗能量(): energía necesaria; las de la casilla de definitiva piden la energía llena.
static func coste_energia(habilidad: String, enemigo: Enemigo) -> float:
	if _CON_COSTE.has(habilidad):
		return _dato("敌人_%s消耗能量" % habilidad)
	if casilla_de(habilidad) == CASILLA_DEFINITIVA:
		return enemigo.energia_max
	return 0.0


## 敌人技能获得能量(): energía que gana al acertar (solo los golpes normales).
static func energia_ganada(habilidad: String) -> float:
	if _DAN_ENERGIA.has(habilidad):
		return _dato("敌人_%s获得能量" % habilidad)
	return 0.0


## 敌人吃草范围(): [mínimo, máximo] del % de vida máxima que recupera al pastar.
static func rango_pastar(habilidad: String) -> Vector2i:
	var nombre := PASTAR_CON_ESTILO if habilidad == PASTAR_CON_ESTILO else PASTAR
	return Vector2i(roundi(_dato("敌人_%s最少" % nombre)), roundi(_dato("敌人_%s最多" % nombre)))


static func casilla_de(habilidad: String) -> String:
	var posicion := Datos.lista(Datos.S_HABILIDADES_ENEMIGO, "敌人技能列表").find(habilidad)
	if posicion == -1:
		push_error("HabilidadesEnemigo: habilidad desconocida «%s»" % habilidad)
		return ""
	return Datos.lista(Datos.S_HABILIDADES_ENEMIGO, "敌人技能所在格")[posicion]


## 敌人用技能(): el enemigo usa la habilidad. Que pueda usarla ya lo comprobó la IA.
static func ejecutar(combate: Combate, habilidad: String) -> void:
	var enemigo := combate.enemigo
	combate.decir("{敌人名字}使用了【{技能}】！", {"技能": habilidad})
	var golpe := enemigo.ataque_en_combate() * multiplicador(habilidad) / 100.0
	match habilidad:
		GOLPE, GOLPE_SUPREMO:
			# Puede ser crítico; solo gana energía si acierta.
			if combate.atacar_jugador(golpe, true) > 0.0:
				enemigo.energia += energia_ganada(habilidad)
		GOLPE_FUERTE, GOLPE_BESTIAL:
			# Sin crítico; solo gasta energía si acierta.
			if combate.atacar_jugador(golpe) > 0.0:
				enemigo.energia -= coste_energia(habilidad, enemigo)
		DEFINITIVA, ULTRADEFINITIVA:
			# Sin crítico; si acierta se queda sin energía (si falla la conserva).
			if combate.atacar_jugador(golpe) > 0.0:
				enemigo.energia = 0.0
		PASTAR, PASTAR_CON_ESTILO:
			var rango := rango_pastar(habilidad)
			var recuperado := enemigo.vida_max * combate.azar.entero(rango.x, rango.y) / 100.0
			recuperado = minf(recuperado, enemigo.vida_max - enemigo.vida)
			enemigo.vida += recuperado
			enemigo.energia -= coste_energia(habilidad, enemigo)
			combate.decir(">> {敌人名字}恢复了{上色(round(恢复量), '生命')}点生命值！", {"恢复量": recuperado})
		ENDURECERSE:
			var ganado := maxf(0.0, minf(enemigo.defensa * _dato("敌人_变硬") / 100.0, enemigo.escudo_maximo() - enemigo.escudo))
			enemigo.escudo += ganado
			enemigo.energia -= _dato("敌人_变硬消耗能量")
			enemigo.enfriamiento_endurecerse = roundi(_dato("敌人_变硬冷却回合"))
			combate.decir(">> {敌人名字}全身变硬了，获得了{上色(round(获得), '护盾')}点护盾！（护盾: {上色(round(敌人_当前护盾), '护盾')}/{上色(round(敌人护盾上限()), '护盾')}）", {
				"获得": ganado,
				"敌人_当前护盾": enemigo.escudo,
				"敌人护盾上限()": enemigo.escudo_maximo(),
			})
		SED_DE_SANGRE:
			# El turno en que la usa cuenta como el primero: en la práctica dura los 2 siguientes.
			var duracion := roundi(_dato("敌人_嗜血持续回合"))
			enemigo.turnos_sed_de_sangre = duracion
			enemigo.energia -= _dato("敌人_嗜血消耗能量")
			combate.decir(">> {敌人名字}的眼睛红了！攻击力+{上色(敌人_嗜血攻击力增加, '伤害')}%（接下来{敌人_嗜血持续回合 - 1}回合）", {
				"敌人_嗜血攻击力增加": _dato("敌人_嗜血攻击力增加"),
				"敌人_嗜血持续回合 - 1": duracion - 1,
			})
		ABSORBER:
			# Sin crítico; si acierta gasta energía y se cura parte del daño hecho.
			var dano := combate.atacar_jugador(golpe)
			if dano > 0.0 and enemigo.vida > 0.0:
				enemigo.energia -= _dato("敌人_汲取消耗能量")
				var recuperado := minf(dano * _dato("敌人_汲取恢复") / 100.0, enemigo.vida_max - enemigo.vida)
				enemigo.vida += recuperado
				combate.decir(">> {敌人名字}吸走了你的生命，恢复了{上色(round(恢复量), '生命')}点生命值！", {"恢复量": recuperado})
		AUTODESTRUCCION:
			# Nunca falla: daño según la vida que le queda, y muere.
			combate.atacar_jugador(enemigo.vida * _dato("敌人_自爆倍率") / 100.0, false, true)
			enemigo.vida = 0.0
			combate.decir(">> {敌人名字}把自己炸没了……")
		ARDER_JUNTOS:
			# Nunca falla: quema parte de su vida y hace daño según lo quemado.
			var quemado := enemigo.vida * _dato("敌人_俱焚消耗生命值") / 100.0
			enemigo.vida -= quemado
			enemigo.energia = 0.0
			combate.decir(">> {敌人名字}烧掉了自己{上色(round(消耗), '生命')}点生命值！", {"消耗": quemado})
			combate.atacar_jugador(quemado * _dato("敌人_俱焚倍率") / 100.0, false, true)
		_:
			push_error("HabilidadesEnemigo: no sé ejecutar «%s»" % habilidad)

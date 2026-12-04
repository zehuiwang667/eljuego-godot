class_name HabilidadesEnemigo
extends RefCounted
## Las 13 habilidades enemigas: sus números (que salen de Datos) y lo que hacen (敌人用技能()).
## Sin estado: solo funciones estáticas.
##
## Cada habilidad está dada de alta en el Registro con lo que hace y qué números tiene
## (registrar_las_del_juego()): lo que el original decide con listas de nombres (las que pegan con
## el ataque, las que cuestan energía, las que la dan) sale de ahí, así que una habilidad nueva de
## un mod funciona igual sin tocar este archivo.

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


## Da de alta las 13 del original. Lo que en eljuego.py son listas de nombres va en las banderas:
## pegan con el ataque (敌人技能倍率()) 平A, 至尊平A, 重击, 蛮横重击, 大招, 究极大招 y 汲取; cuestan una
## cantidad fija de energía (敌人技能消耗能量()) 重击, 蛮横重击, 吃草, 霸气吃草, 嗜血, 汲取 y 变硬; dan
## energía al acertar (敌人技能获得能量()) 平A y 至尊平A.
## Argumentos: nombre, lo que hace, con_multiplicador (倍率), con_coste (消耗能量), da_energia (获得能量).
static func registrar_las_del_juego(registro: Node) -> void:
	registro.registrar_habilidad_enemigo(GOLPE, _golpe_normal, true, false, true)
	registro.registrar_habilidad_enemigo(GOLPE_FUERTE, _golpe_fuerte, true, true, false)
	registro.registrar_habilidad_enemigo(PASTAR, _pastar, false, true, false)
	registro.registrar_habilidad_enemigo(DEFINITIVA, _definitiva, true, false, false)
	registro.registrar_habilidad_enemigo(GOLPE_SUPREMO, _golpe_normal, true, false, true)
	registro.registrar_habilidad_enemigo(GOLPE_BESTIAL, _golpe_fuerte, true, true, false)
	registro.registrar_habilidad_enemigo(PASTAR_CON_ESTILO, _pastar, false, true, false)
	registro.registrar_habilidad_enemigo(ULTRADEFINITIVA, _definitiva, true, false, false)
	registro.registrar_habilidad_enemigo(ENDURECERSE, _endurecerse, false, true, false)
	registro.registrar_habilidad_enemigo(SED_DE_SANGRE, _sed_de_sangre, false, true, false)
	registro.registrar_habilidad_enemigo(ABSORBER, _absorber, true, true, false)
	registro.registrar_habilidad_enemigo(AUTODESTRUCCION, _autodestruccion, false, false, false)
	registro.registrar_habilidad_enemigo(ARDER_JUNTOS, _arder_juntos, false, false, false)


static func _dato(clave: String) -> float:
	return Datos.num(Datos.S_HABILIDADES_ENEMIGO, clave)


static func _tiene(habilidad: String, bandera: String) -> bool:
	return Registro.habilidad_enemigo(habilidad).get(bandera, false)


## 敌人技能倍率(): % del ataque que hace de daño (0 si no pega con el ataque).
static func multiplicador(habilidad: String) -> float:
	if _tiene(habilidad, "con_multiplicador"):
		return _dato("敌人_%s倍率" % habilidad)
	return 0.0


## 敌人技能消耗能量(): energía necesaria; las de la casilla de definitiva piden la energía llena.
static func coste_energia(habilidad: String, enemigo: Enemigo) -> float:
	if _tiene(habilidad, "con_coste"):
		return _dato("敌人_%s消耗能量" % habilidad)
	if casilla_de(habilidad) == CASILLA_DEFINITIVA:
		return enemigo.energia_max
	return 0.0


## 敌人技能获得能量(): energía que gana al acertar (solo los golpes normales).
static func energia_ganada(habilidad: String) -> float:
	if _tiene(habilidad, "da_energia"):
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
static func ejecutar(duelo: Duelo, habilidad: String) -> void:
	var enemigo := duelo.enemigo
	duelo.decir("{敌人名字}使用了【{技能}】！", {"技能": habilidad})
	var golpe := enemigo.ataque_en_combate() * multiplicador(habilidad) / 100.0
	var dada_de_alta := Registro.habilidad_enemigo(habilidad)
	if dada_de_alta.is_empty():
		push_error("HabilidadesEnemigo: no sé ejecutar «%s»" % habilidad)
		return
	(dada_de_alta["ejecutar"] as Callable).call(duelo, habilidad, golpe)


# ---------------------------------------------------------------------------------------------
# Lo que hace cada una (las ramas de 敌人用技能())
# ---------------------------------------------------------------------------------------------

## 平A y 至尊平A: puede ser crítico; solo gana energía si acierta.
static func _golpe_normal(duelo: Duelo, habilidad: String, golpe: float) -> void:
	if duelo.atacar_jugador(golpe, true) > 0.0:
		duelo.enemigo.energia += energia_ganada(habilidad)


## 重击 y 蛮横重击: sin crítico; solo gasta energía si acierta.
static func _golpe_fuerte(duelo: Duelo, habilidad: String, golpe: float) -> void:
	if duelo.atacar_jugador(golpe) > 0.0:
		duelo.enemigo.energia -= coste_energia(habilidad, duelo.enemigo)


## 大招 y 究极大招: sin crítico; si acierta se queda sin energía (si falla la conserva).
static func _definitiva(duelo: Duelo, _habilidad: String, golpe: float) -> void:
	if duelo.atacar_jugador(golpe) > 0.0:
		duelo.enemigo.energia = 0.0


## 吃草 y 霸气吃草: recupera un % al azar de su vida máxima (sin pasar de ella).
static func _pastar(duelo: Duelo, habilidad: String, _golpe: float) -> void:
	var enemigo := duelo.enemigo
	var rango := rango_pastar(habilidad)
	var recuperado := enemigo.vida_max * duelo.azar.entero(rango.x, rango.y) / 100.0
	recuperado = minf(recuperado, enemigo.vida_max - enemigo.vida)
	enemigo.vida += recuperado
	enemigo.energia -= coste_energia(habilidad, enemigo)
	duelo.decir(">> {敌人名字}恢复了{上色(round(恢复量), '生命')}点生命值！", {"恢复量": recuperado})


## 变硬: gana escudo (sin pasar del tope) y se enfría: 敌人_变硬冷却回合 turnos o, en tiempo real, esos
## turnos × los segundos de cada uno (regla del usuario: 3 turnos = 15 s).
static func _endurecerse(duelo: Duelo, _habilidad: String, _golpe: float) -> void:
	var enemigo := duelo.enemigo
	var ganado := maxf(0.0, minf(enemigo.defensa_en_combate() * _dato("敌人_变硬") / 100.0, enemigo.escudo_maximo() - enemigo.escudo))
	enemigo.escudo += ganado
	enemigo.energia -= _dato("敌人_变硬消耗能量")
	var turnos := roundi(_dato("敌人_变硬冷却回合"))
	if duelo.en_tiempo_real():
		enemigo.segundos_endurecerse = turnos * duelo.segundos_por_turno
	else:
		enemigo.enfriamiento_endurecerse = turnos
	duelo.decir(">> {敌人名字}全身变硬了，获得了{上色(round(获得), '护盾')}点护盾！（护盾: {上色(round(敌人_当前护盾), '护盾')}/{上色(round(敌人护盾上限()), '护盾')}）", {
		"获得": ganado,
		"敌人_当前护盾": enemigo.escudo,
		"敌人护盾上限()": enemigo.escudo_maximo(),
	})


## 嗜血: sube el ataque unos turnos. El turno en que la usa cuenta como el primero: en la práctica
## dura los 2 siguientes. En tiempo real dura esos turnos × los segundos de cada uno desde que la usa
## (regla del usuario: 3 turnos = 15 s).
static func _sed_de_sangre(duelo: Duelo, _habilidad: String, _golpe: float) -> void:
	var enemigo := duelo.enemigo
	var duracion := roundi(_dato("敌人_嗜血持续回合"))
	if duelo.en_tiempo_real():
		enemigo.segundos_sed_de_sangre = duracion * duelo.segundos_por_turno
		enemigo.energia -= _dato("敌人_嗜血消耗能量")
		duelo.decir(">> {敌人名字}的眼睛红了！攻击力+{上色(敌人_嗜血攻击力增加, '伤害')}%（接下来{持续秒数}秒）", {
			"敌人_嗜血攻击力增加": _dato("敌人_嗜血攻击力增加"),
			"持续秒数": Idioma.texto_valor(enemigo.segundos_sed_de_sangre),
		})
		return
	enemigo.turnos_sed_de_sangre = duracion
	enemigo.energia -= _dato("敌人_嗜血消耗能量")
	duelo.decir(">> {敌人名字}的眼睛红了！攻击力+{上色(敌人_嗜血攻击力增加, '伤害')}%（接下来{敌人_嗜血持续回合 - 1}回合）", {
		"敌人_嗜血攻击力增加": _dato("敌人_嗜血攻击力增加"),
		"敌人_嗜血持续回合 - 1": duracion - 1,
	})


## 汲取: sin crítico; si acierta gasta energía y se cura parte del daño hecho.
static func _absorber(duelo: Duelo, _habilidad: String, golpe: float) -> void:
	var enemigo := duelo.enemigo
	var dano := duelo.atacar_jugador(golpe)
	if dano > 0.0 and enemigo.vida > 0.0:
		enemigo.energia -= _dato("敌人_汲取消耗能量")
		var recuperado := minf(dano * _dato("敌人_汲取恢复") / 100.0, enemigo.vida_max - enemigo.vida)
		enemigo.vida += recuperado
		duelo.decir(">> {敌人名字}吸走了你的生命，恢复了{上色(round(恢复量), '生命')}点生命值！", {"恢复量": recuperado})


## 自爆: nunca falla; daño según la vida que le queda, y muere.
static func _autodestruccion(duelo: Duelo, _habilidad: String, _golpe: float) -> void:
	var enemigo := duelo.enemigo
	duelo.atacar_jugador(enemigo.vida * _dato("敌人_自爆倍率") / 100.0, false, true)
	enemigo.vida = 0.0
	duelo.decir(">> {敌人名字}把自己炸没了……")


## 俱焚: nunca falla; quema parte de su vida y hace daño según lo quemado.
static func _arder_juntos(duelo: Duelo, _habilidad: String, _golpe: float) -> void:
	var enemigo := duelo.enemigo
	var quemado := enemigo.vida * _dato("敌人_俱焚消耗生命值") / 100.0
	enemigo.vida -= quemado
	enemigo.energia = 0.0
	duelo.decir(">> {敌人名字}烧掉了自己{上色(round(消耗), '生命')}点生命值！", {"消耗": quemado})
	duelo.atacar_jugador(quemado * _dato("敌人_俱焚倍率") / 100.0, false, true)

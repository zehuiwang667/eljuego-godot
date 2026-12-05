class_name Enemigo
extends RefCounted
## Un enemigo: sus stats, sus cuatro habilidades y su estado dentro del combate.
## Se genera con las reglas de 刷新敌人() (REGLAS.md, «Enemigos»).

signal vida_cambiada(vida: float, vida_max: float)
signal escudo_cambiado(escudo: float)
signal energia_cambiada(energia: float, energia_max: float)

# Tipos de enemigo (敌人种类列表).
const TIPO_NORMAL := "普怪"
const TIPO_ELITE := "精英怪"
const TIPO_JEFE := "头目"
const TIPO_JEFE_FINAL := "终章头目"

## Casillas de habilidad, en el orden de 敌人技能格子. La IA decide una casilla (1–4 en el
## original); qué habilidad hay en cada una depende de lo que le tocó al enemigo.
enum Casilla { GOLPE, GOLPE_FUERTE, RECUPERACION, DEFINITIVA }

const NIVEL_IA_MINIMO := 1
const NIVEL_IA_MAXIMO := 5

# Rangos de 刷新敌人(): [mínimo, máximo] de la tirada entera de cada stat en el piso 0.
const RANGO_VIDA := Vector2i(50, 100)
const RANGO_ATAQUE := Vector2i(40, 60)
const RANGO_DEFENSA := Vector2i(30, 50)
const RANGO_PRECISION := Vector2i(70, 80)
const RANGO_PROB_CRITICO := Vector2i(5, 10)
const RANGO_DANO_CRITICO := Vector2i(150, 200)
## Vida, ataque y defensa crecen un 12,5 % por piso (piso / 8); precisión y críticos un 10 %.
const PISOS_POR_DOBLE_CUERPO := 8.0
const PISOS_POR_DOBLE_PUNTERIA := 10.0

## Los élites se llaman "精英" + nombre del monstruo; 敌人名字文字() lo traduce así.
const PREFIJO_ELITE := "精英"
const FORMATO_ELITE_ES := "%s de élite"
const FORMATO_ELITE_EN := "Elite %s"

var nombre: String = "敌人"  ## Nombre original (chino); se traduce al enseñarlo.
var tipo: String = TIPO_NORMAL

var vida_max: float = 0.0
var ataque_base: float = 0.0
var ataque: float = 0.0
var defensa_base: float = 0.0
var defensa: float = 0.0
var precision_base: float = 0.0
var precision: float = 0.0
var prob_critico_base: float = 0.0
var prob_critico: float = 0.0
var dano_critico_base: float = 0.0
var dano_critico: float = 0.0
var energia_max: float = 0.0
var nivel_ia: int = NIVEL_IA_MINIMO

## Una habilidad por Casilla.
var habilidades: Array[String] = []

## Nunca baja de 0 (ver la nota de Jugador.vida).
var vida: float = 0.0:
	set(valor):
		var nueva := maxf(valor, 0.0)
		if nueva == vida:
			return
		vida = nueva
		vida_cambiada.emit(vida, vida_max)

## Escudo de «变硬».
var escudo: float = 0.0:
	set(valor):
		var nuevo := maxf(valor, 0.0)
		if nuevo == escudo:
			return
		escudo = nuevo
		escudo_cambiado.emit(escudo)

## Siempre entre 0 y energia_max (el original la recorta al final de cada turno del enemigo;
## como cada habilidad la cambia una sola vez, recortarla aquí da lo mismo).
var energia: float = 0.0:
	set(valor):
		var nueva := clampf(valor, 0.0, energia_max)
		if nueva == energia:
			return
		energia = nueva
		energia_cambiada.emit(energia, energia_max)

var turnos_sed_de_sangre: int = 0  ## 敌人_嗜血剩余回合 (0 = sin efecto)
var enfriamiento_endurecerse: int = 0  ## 敌人_变硬冷却 (0 = puede usarla)
## Lo mismo en el combate en tiempo real, donde cuenta segundos (5 por cada turno del original):
var segundos_sed_de_sangre: float = 0.0  ## Segundos que le quedan a «嗜血» (0 = sin efecto).
var segundos_endurecerse: float = 0.0  ## Segundos de enfriamiento que le quedan a «变硬» (0 = puede usarla).
## Solo en tiempo real: el % de daño que este enemigo hace de menos, a cualquier personaje (la pasiva 2
## del 刺客, 扰乱: respuesta del usuario del 2026-11-21). Entra como reducción del daño que recibe el
## personaje al que pega (Duelo.reduccion_dano_recibido()). Por turnos, siempre 0 (allí la pasiva 2 es
## del 刺客).
var reduccion_de_su_dano: float = 0.0
var segundos_reduccion_de_su_dano: float = 0.0  ## Los segundos que le quedan (0 = nada).
## De qué habilidad sale ({zh, es, en}), para su línea de estado.
var origen_reduccion_de_su_dano: Dictionary = {}
## Solo en tiempo real: las capas de «defensa rota» que le pone el efecto de líder del 拳脚武师 (una por cada golpe del
## equipo que le da, sin pasar de `tope_defensa_rota`). Cada una le quita `defensa_rota_por_capa` % de su defensa
## (defensa_en_combate()); se van todas a la vez cuando pasan `segundos_defensa_rota` sin otro golpe que las renueve (las
## baja CombateATB, como el 嗜血). Por turnos, siempre 0.
var capas_defensa_rota: int = 0
var tope_defensa_rota: int = 0
var defensa_rota_por_capa: float = 0.0
var segundos_defensa_rota: float = 0.0  ## Los segundos que les quedan (0 = nada).
## Solo en tiempo real: el 悬赏 que le ha puesto un 商人 con su definitiva (DISENO_ATB.md, «商人 en tiempo real»). Mientras lo
## tiene recibe `recompensa_dano_de_mas` % más de todo el daño de los personajes (dano_recibido_de_mas(): golpes y daño extra),
## cada daño lo aturde `recompensa_aturdimiento` s (la pasiva 2 de ese 商人; 0 = sin ella) y al caer paga `recompensa_oro` (lo
## cobra CombateATB). Dura hasta que cae, aunque caiga el 商人. `recompensa_de`: el Jugador del 商人 (null = no tiene).
var recompensa_de: Jugador = null
var recompensa_dano_de_mas: float = 0.0
var recompensa_aturdimiento: float = 0.0
var recompensa_oro: float = 0.0
var definitiva_aguantada: int = 0  ## 敌人_忍住大招: turnos seguidos pudiendo usar la definitiva sin usarla

# Lo que piensa la IA en cada decisión.
var prob_recuperarse: float = 0.0  ## 敌人_吃草概率 (%)
var proporcion_golpe_fuerte: float = 0.0  ## 敌人_重击占比 (% de los ataques)
## 敌人对策说明: por qué la IA de nivel 5 jugó así este turno, {zh, es, en}. Vacío si no aplicó
## ninguna contramedida contra la clase del jugador.
var explicacion_contramedida: Dictionary = {}
## 说过的对策: explicaciones que ya se avisaron en este combate (su texto zh), para no repetirlas.
var contramedidas_dichas: Array[String] = []

## 刷新敌人(): enemigo nuevo para el piso (interno) dado.
## `mejora` es el % extra de vida, ataque y defensa de élites y jefes. Con `derrota_forzada`
## (jefes de guion) nunca le toca «自爆».
static func generar(azar: Azar, piso: int, nombre_zh: String, mejora: float = 0.0,
		tipo_enemigo: String = TIPO_NORMAL, derrota_forzada: bool = false) -> Enemigo:
	var enemigo := Enemigo.new()
	enemigo.nombre = nombre_zh
	enemigo.tipo = tipo_enemigo
	var escala_cuerpo := 1.0 + piso / PISOS_POR_DOBLE_CUERPO
	var escala_punteria := 1.0 + piso / PISOS_POR_DOBLE_PUNTERIA
	# El orden de las tiradas es el del original.
	enemigo.vida_max = azar.entero(RANGO_VIDA.x, RANGO_VIDA.y) * escala_cuerpo
	enemigo.ataque_base = azar.entero(RANGO_ATAQUE.x, RANGO_ATAQUE.y) * escala_cuerpo
	enemigo.defensa_base = azar.entero(RANGO_DEFENSA.x, RANGO_DEFENSA.y) * escala_cuerpo
	enemigo.precision_base = clampf(azar.entero(RANGO_PRECISION.x, RANGO_PRECISION.y) * escala_punteria, 0.0, 100.0)
	enemigo.prob_critico_base = azar.entero(RANGO_PROB_CRITICO.x, RANGO_PROB_CRITICO.y) * escala_punteria
	enemigo.dano_critico_base = azar.entero(RANGO_DANO_CRITICO.x, RANGO_DANO_CRITICO.y) * escala_punteria

	var factor_mejora := 1.0 + mejora / 100.0
	enemigo.vida_max *= factor_mejora
	enemigo.ataque_base *= factor_mejora
	enemigo.defensa_base *= factor_mejora

	enemigo.vida = enemigo.vida_max
	enemigo.ataque = enemigo.ataque_base
	enemigo.defensa = enemigo.defensa_base
	enemigo.precision = enemigo.precision_base
	enemigo.prob_critico = enemigo.prob_critico_base
	enemigo.dano_critico = enemigo.dano_critico_base

	enemigo.energia_max = Datos.num(Datos.S_IA, "敌人_能量上限")
	enemigo.energia = 0.0
	enemigo.nivel_ia = sortear_nivel_ia(azar, piso)
	enemigo.habilidades = sortear_habilidades(azar, tipo_enemigo, derrota_forzada)
	return enemigo


## 抽取智能等级(): cada piso tiene un nivel «central» (1 en el primero, 5 en el último); cada
## nivel de distancia al centro multiplica el peso por 智能等级衰减.
static func sortear_nivel_ia(azar: Azar, piso: int) -> int:
	var primer_piso := Datos.num(Datos.S_EVENTOS, "第一层")
	var ultimo_piso := Datos.num(Datos.S_EVENTOS, "最后一层")
	var decaimiento := Datos.num(Datos.S_IA, "智能等级衰减")
	var centro := NIVEL_IA_MINIMO + (minf(piso, ultimo_piso) - primer_piso) \
			* (NIVEL_IA_MAXIMO - NIVEL_IA_MINIMO) / (ultimo_piso - primer_piso)
	var pesos: Array[float] = []
	var suma := 0.0
	for nivel in range(NIVEL_IA_MINIMO, NIVEL_IA_MAXIMO + 1):
		var peso := pow(decaimiento, absf(nivel - centro))
		pesos.append(peso)
		suma += peso
	var tirada := azar.real(0.0, suma)
	var acumulado := 0.0
	for nivel in range(NIVEL_IA_MINIMO, NIVEL_IA_MAXIMO + 1):
		acumulado += pesos[nivel - NIVEL_IA_MINIMO]
		if tirada <= acumulado:
			return nivel
	return NIVEL_IA_MAXIMO


## 抽取敌人技能(): una habilidad por casilla, sorteada con los pesos del tipo de enemigo.
static func sortear_habilidades(azar: Azar, tipo_enemigo: String, derrota_forzada: bool = false) -> Array[String]:
	var seccion := Datos.S_HABILIDADES_ENEMIGO
	var columna := Datos.lista(seccion, "敌人种类列表").find(tipo_enemigo)
	var nombres: Array = Datos.lista(seccion, "敌人技能列表")
	var casilla_de: Array = Datos.lista(seccion, "敌人技能所在格")
	var pesos_por_tipo: Array = Datos.lista(seccion, "敌人技能概率")
	var elegidas: Array[String] = []
	if columna == -1:
		push_error("Enemigo: tipo de enemigo desconocido «%s»" % tipo_enemigo)
		return elegidas
	for casilla: String in Datos.lista(seccion, "敌人技能格子"):
		var candidatas: Array[String] = []
		var pesos: Array[float] = []
		for posicion in nombres.size():
			var habilidad: String = nombres[posicion]
			if casilla_de[posicion] == casilla and not (derrota_forzada and habilidad == HabilidadesEnemigo.AUTODESTRUCCION):
				candidatas.append(habilidad)
				pesos.append(float(pesos_por_tipo[posicion][columna]))
		elegidas.append(candidatas[azar.sorteo(pesos)])
	return elegidas


## 敌人战斗攻击力(): el ataque que cuenta para el daño (con «嗜血» activa, +30 %).
func ataque_en_combate() -> float:
	if sed_de_sangre_activa():
		return ataque * (1.0 + Datos.num(Datos.S_HABILIDADES_ENEMIGO, "敌人_嗜血攻击力增加") / 100.0)
	return ataque


## Si «嗜血» está activa (contando turnos o segundos, según el combate).
func sed_de_sangre_activa() -> bool:
	return turnos_sed_de_sangre > 0 or segundos_sed_de_sangre > 0.0


## Si «变硬» se está enfriando (contando turnos o segundos, según el combate).
func endurecerse_enfriandose() -> bool:
	return enfriamiento_endurecerse > 0 or segundos_endurecerse > 0.0


## 敌人护盾上限(): el escudo de «变硬» no pasa de este tope.
func escudo_maximo() -> float:
	return defensa_en_combate() * Datos.num(Datos.S_HABILIDADES_ENEMIGO, "敌人_变硬护盾上限") / 100.0


## 敌人_当前防御力 dentro del combate: su defensa menos lo que le quitan las capas de defensa rota (en tiempo real; sin capas,
## la de siempre). Es la que miran el daño que recibe, su 变硬 y la IA.
func defensa_en_combate() -> float:
	if capas_defensa_rota <= 0:
		return defensa
	return defensa * maxf(0.0, 1.0 - capas_defensa_rota * defensa_rota_por_capa / 100.0)


## Una capa más de defensa rota, de `por_capa` % (sin pasar de `tope`), y vuelve a empezar la cuenta de `segundos` de todas.
func romper_defensa(por_capa: float, tope: int, segundos: float) -> void:
	defensa_rota_por_capa = por_capa
	tope_defensa_rota = tope
	capas_defensa_rota = mini(capas_defensa_rota + 1, tope)
	segundos_defensa_rota = segundos


## Se le acaban las capas de defensa rota (todas a la vez).
func quitar_defensa_rota() -> void:
	capas_defensa_rota = 0
	segundos_defensa_rota = 0.0


## El 悬赏 de `de` (el Jugador de un 商人): `dano_de_mas` % más de daño recibido, `aturdimiento` s por cada daño y `oro` al caer.
func poner_recompensa(de: Jugador, dano_de_mas: float, aturdimiento: float, oro: float) -> void:
	recompensa_de = de
	recompensa_dano_de_mas = dano_de_mas
	recompensa_aturdimiento = aturdimiento
	recompensa_oro = oro


func quitar_recompensa() -> void:
	recompensa_de = null
	recompensa_dano_de_mas = 0.0
	recompensa_aturdimiento = 0.0
	recompensa_oro = 0.0


func tiene_recompensa() -> bool:
	return recompensa_de != null


## Lo que recibe de más de todo el daño de los personajes, en % (el 悬赏; sin él, 0: por turnos, siempre).
func dano_recibido_de_mas() -> float:
	return recompensa_dano_de_mas if tiene_recompensa() else 0.0


## 敌人能用(): tiene energía y usarla sirve de algo (no pasta con la vida llena, no se endurece
## con el escudo al tope o en enfriamiento, no repite la sed de sangre).
func puede_usar(habilidad: String) -> bool:
	if energia < HabilidadesEnemigo.coste_energia(habilidad, self):
		return false
	match habilidad:
		HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.PASTAR_CON_ESTILO:
			return vida < vida_max
		HabilidadesEnemigo.ENDURECERSE:
			return escudo < escudo_maximo() and not endurecerse_enfriandose()
		HabilidadesEnemigo.SED_DE_SANGRE:
			return not sed_de_sangre_activa()
	return true


func habilidad_de(casilla: Casilla) -> String:
	return habilidades[casilla]


## 敌人名字文字(): el nombre para enseñar en un idioma.
func nombre_mostrado(codigo: String) -> String:
	if nombre.begins_with(PREFIJO_ELITE):
		var monstruo := Idioma.nombre(nombre.substr(PREFIJO_ELITE.length()), codigo)
		if codigo == Idioma.ES:
			return FORMATO_ELITE_ES % monstruo
		if codigo == Idioma.EN:
			return FORMATO_ELITE_EN % monstruo
	return Idioma.nombre(nombre, codigo)

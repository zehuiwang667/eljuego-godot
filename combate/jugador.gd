class_name Jugador
extends RefCounted
## Estado del jugador que dura toda la partida: lo que el original guarda en las variables
## globales 基础X (base), 额外X加成 (extra de amuletos, forja…) y 当前X (valor final).
## Lo que solo existe dentro de un combate (capas, formas, combos…) vive en ClaseJugador.

signal vida_cambiada(vida: float, vida_max: float)
signal escudo_cambiado(escudo: float)
signal energia_cambiada(energia: float, energia_max: float)
## Cambió algún valor final (ataque, defensa…), un nivel de habilidad o una pasiva.
signal stats_cambiados

## Las seis ranuras que se suben de nivel, en el orden de 技能槽名字.
enum Ranura { BASICO, HABILIDAD_1, HABILIDAD_2, DEFINITIVA, PASIVA_1, PASIVA_2 }

const CLASE_GUERRERO := "战士"
const CLASE_TANQUE := "坦克"
const CLASE_ASESINO := "刺客"
## Las dos avanzadas del Asesino; su 突破 apunta cuál le toca (comprobar_evolucion_asesino()). La del crítico se llama
## gagagugu en todo lo que ve el jugador (名字 de datos_atb.json); su nombre en los datos sigue siendo 虎杖悠仁.
const CLASE_GAGAGUGU := "虎杖悠仁"
const CLASE_ARTISTA_MARCIAL := "拳脚武师"
## Las dos avanzadas del Tanque.
const CLASE_ESCUDERO_ESPINAS := "荆棘盾兵"
const CLASE_BLINDADO := "前线装甲"
## Las dos avanzadas del Guerrero.
const CLASE_BERSERKER := "狂战士"
const CLASE_CABALLERO := "重装骑士"
## La cuarta clase base. No hace 转职: es el 商人 nuevo del usuario (2026-12-05), solo en tiempo real.
const CLASE_MERCADER := "商人"

## Nombre original de la clase ("战士"…). Es 行动详情_角色.
var clase: String = ""

# --- 基础X: valores base de la clase ---
var vida_max_base: float = 0.0  ## 最大生命值
var ataque_base: float = 0.0
var defensa_base: float = 0.0
var precision_base: float = 0.0
var prob_critico_base: float = 0.0
var dano_critico_base: float = 0.0
var suerte_base: float = 0.0

# --- 额外X加成: lo que suman amuletos, forja y pociones permanentes ---
var extra_vida: float = 0.0
var extra_ataque: float = 0.0
var extra_defensa: float = 0.0
var extra_precision: float = 0.0
var extra_prob_critico: float = 0.0
var extra_dano_critico: float = 0.0
var extra_suerte: float = 0.0
var extra_monedas: float = 0.0  ## 额外获得金币加成 (%)

# --- 当前X: valores finales; los calcula actualizar_stats_finales() ---
var ataque: float = 0.0
var defensa: float = 0.0
var precision: float = 0.0
var prob_critico: float = 0.0
var dano_critico: float = 0.0
var suerte: float = 0.0

# --- Bonos y reducciones de daño permanentes, en % (造成的伤害加成 …) ---
var bono_dano_hecho: float = 0.0
var reduccion_dano_hecho: float = 0.0
var bono_dano_recibido: float = 0.0
var reduccion_dano_recibido: float = 0.0

## 当前生命值. Puede tener decimales; nunca baja de 0 (el original la deja en negativo un instante
## y luego la pone a 0, sin que nada lea el valor negativo).
var vida: float = 0.0:
	set(valor):
		var nueva := maxf(valor, 0.0)
		if nueva == vida:
			return
		vida = nueva
		vida_cambiada.emit(vida, vida_maxima())

## 当前护盾. Se pierde al empezar y al acabar cada combate.
var escudo: float = 0.0:
	set(valor):
		var nuevo := maxf(valor, 0.0)
		if nuevo == escudo:
			return
		escudo = nuevo
		escudo_cambiado.emit(escudo)

## 当前能量. No se vacía entre combates. Siempre entre 0 y energia_max.
var energia: float = 0.0:
	set(valor):
		var nueva := clampf(valor, 0.0, energia_max)
		if nueva == energia:
			return
		energia = nueva
		energia_cambiada.emit(energia, energia_max)

var energia_max: float = 0.0
var energia_por_basico: float = 0.0  ## 普攻获得能量
var monedas: int = 0
var max_amuletos: int = 0

## Nivel (0–5) de cada Ranura.
var niveles: Array[int] = [0, 0, 0, 0, 0, 0]
var pasiva_1_desbloqueada: bool = false
var pasiva_2_desbloqueada: bool = false
var pre_avanzada_desbloqueada: bool = false  ## 准进阶被动解锁
## Si su efecto de líder (队长效果, combate en tiempo real) funciona cuando va de líder. Como la pasiva
## pre-avanzada, desbloqueado ya está al máximo: no tiene niveles (respuesta E1 del usuario). Aún no hay
## manera de desbloquearlo en el juego («más adelante te diré cómo», 2026-11-21): solo lo encienden las
## pruebas y la escena de prueba.
var efecto_de_lider_desbloqueado: bool = false
## 商人进阶被动解锁 de eljuego.py: el 商人 no hace 转职 y su 进阶 (el 进阶被动 nuevo: energía cada pocos segundos) se compra
## una vez; no tiene 准进阶 (respuesta del usuario del 2026-12-05: «no tiene 准进阶，al comprarlo ya es 进阶»). Cómo y por
## cuánto, con el entrenamiento (锻炼, fase 13); hasta entonces solo lo encienden las pruebas y la escena de prueba.
var pasiva_avanzada_comprada: bool = false

# --- Lo que el Asesino va contando en toda la partida para su 突破 (no se pierde entre combates) ---
## 刺客连续暴击: críticos seguidos. Un golpe que podía ser crítico y no lo fue (o falló) lo pone a 0.
var asesino_criticos_seguidos: int = 0
## 刺客突破: la avanzada cuya condición cumplió antes en esta partida ("" = ninguna todavía;
## CLASE_GAGAGUGU o CLASE_ARTISTA_MARCIAL). Una vez apuntada ya no cambia. La usará el 转职.
var asesino_evolucion: String = ""

## 当前技能等级: los números de las habilidades con los niveles actuales. Qué significa cada
## posición depende de la clase (ver las constantes V_… de cada ClaseJugador).
var valores_habilidad: Array[float] = []


## Jugador recién creado, como al empezar una partida nueva (新游戏() después de 选择职业()).
## Una clase avanzada (进阶职业) no se puede elegir al empezar: se crea su clase original y se le
## aplica el 转职 (evolucionar()), como la orden `class` de la consola del original (控制台_转职(),
## que tampoco desbloquea la pasiva pre-avanzada).
static func crear(clase_zh: String) -> Jugador:
	var original := clase_original(clase_zh)
	if original != clase_zh:
		var avanzado := crear(original)
		avanzado.evolucionar(clase_zh)
		return avanzado
	var jugador := Jugador.new()
	jugador.clase = clase_zh
	var inicial: Dictionary = Datos.tabla(Datos.S_STATS_INICIALES, clase_zh).duplicate()
	# Lo que cambió el usuario de esa fila (初始数值改动 de datos_atb.json: el básico del 商人 nuevo da 15 de energía).
	if Datos.hay_atb(Datos.A_INICIALES, clase_zh):
		inicial.merge(Datos.tabla_atb(Datos.A_INICIALES, clase_zh), true)
	jugador.vida_max_base = inicial["最大生命值"]
	jugador.ataque_base = inicial["基础攻击力"]
	jugador.defensa_base = inicial["基础防御力"]
	jugador.precision_base = inicial["基础命中率"]
	jugador.prob_critico_base = inicial["基础暴击率"]
	jugador.dano_critico_base = inicial["基础暴击伤害"]
	jugador.suerte_base = inicial["基础幸运"]
	jugador.monedas = roundi(inicial["当前持有金币"])
	jugador.max_amuletos = roundi(inicial["最大持有护符的数量"])
	jugador.extra_monedas = inicial["额外获得金币加成"]
	jugador.energia_por_basico = inicial["普攻获得能量"]
	jugador.energia_max = Datos.num(Datos.S_GENERAL, "能量上限")
	jugador.vida = jugador.vida_maxima()
	jugador.actualizar_stats_finales()
	jugador.actualizar_habilidades()
	return jugador


## La clase de la que sale una avanzada (进阶职业的原职业). Una clase base es su propia original.
static func clase_original(clase_zh: String) -> String:
	var posicion := Datos.lista(Datos.S_GENERAL, "进阶职业").find(clase_zh)
	if posicion == -1:
		return clase_zh
	return Datos.lista(Datos.S_GENERAL, "进阶职业的原职业")[posicion]


## 转职(新职业, 显示 = False): pasa a la clase avanzada `nueva_clase` (una de 进阶职业; el jugador tiene
## que ser de su clase original). En el juego lo hace el entrenamiento al encontrar el 突破
## (满级再升级(), sin portar), con el dinero ya cobrado. Solo fuera de combate: Combate crea su
## ClaseJugador al construirse. Los niveles de las habilidades se quedan; cambian la tabla de
## números y los nombres (actualizar_habilidades()).
##   · 虎杖悠仁 (gagagugu) y 拳脚武师 (las del Asesino): vida máxima, ataque, defensa, crítico y daño crítico base
##     pasan a valer sus 虎杖悠仁_X / 拳脚武师_X. 拳脚武师 se queda además sin energía (no la usa).
##   · Las que tienen fila en 转职固定数值 de datos_atb.json (cambio del usuario, respuestas S1 y S2; hoy el 前线装甲, el
##     狂战士, el 重装骑士 y el gagagugu): vida máxima, ataque y defensa base pasan a valer los de esa fila (al gagagugu, encima
##     de lo suyo: su crítico y su daño crítico siguen siendo los de 虎杖悠仁_X).
##   · Las demás (转职数值改动()): vida máxima, ataque y defensa base cambian el % de sus
##     X_生命值改动 / X_攻击力改动 / X_防御力改动. Lo que suman los amuletos (los extras) no cambia.
##   · El básico pasa a dar la energía de 进阶职业_普攻获得能量.
##   · La vida actual sube o baja lo mismo que la máxima (el 转职 no tiene vuelta atrás), sin bajar
##     de 1.
## (Con 显示 = True, que solo usa la consola, el original escribe además los stats de antes y de
## después: irá con la consola.)
func evolucionar(nueva_clase: String) -> void:
	var posicion := Datos.lista(Datos.S_GENERAL, "进阶职业").find(nueva_clase)
	if posicion == -1 or clase_original(nueva_clase) != clase:
		push_error("Jugador.evolucionar(): «%s» no es una clase avanzada de «%s»" % [nueva_clase, clase])
		return
	var vida_max_antes := vida_maxima()
	var con_fijos := Datos.hay_atb(Datos.A_EVOLUCION, nueva_clase)
	if nueva_clase == CLASE_GAGAGUGU or nueva_clase == CLASE_ARTISTA_MARCIAL:
		vida_max_base = Datos.num(Datos.S_CLASES, nueva_clase + "_最大生命值")
		ataque_base = Datos.num(Datos.S_CLASES, nueva_clase + "_基础攻击力")
		defensa_base = Datos.num(Datos.S_CLASES, nueva_clase + "_基础防御力")
		prob_critico_base = Datos.num(Datos.S_CLASES, nueva_clase + "_基础暴击率")
		dano_critico_base = Datos.num(Datos.S_CLASES, nueva_clase + "_基础暴击伤害")
		if nueva_clase == CLASE_ARTISTA_MARCIAL:
			energia = 0.0
	elif not con_fijos:
		vida_max_base = vida_max_base * (1.0 + Datos.num(Datos.S_CLASES, nueva_clase + "_生命值改动") / 100.0)
		ataque_base = ataque_base * (1.0 + Datos.num(Datos.S_CLASES, nueva_clase + "_攻击力改动") / 100.0)
		defensa_base = defensa_base * (1.0 + Datos.num(Datos.S_CLASES, nueva_clase + "_防御力改动") / 100.0)
	if con_fijos:
		var fijos := Datos.tabla_atb(Datos.A_EVOLUCION, nueva_clase)
		vida_max_base = float(fijos["最大生命值"])
		ataque_base = float(fijos["基础攻击力"])
		defensa_base = float(fijos["基础防御力"])
	energia_por_basico = float(Datos.lista(Datos.S_GENERAL, "进阶职业_普攻获得能量")[posicion])
	clase = nueva_clase
	vida = maxf(1.0, vida + (vida_maxima() - vida_max_antes))
	actualizar_stats_finales()
	actualizar_habilidades()


## 生命值上限(): la vida máxima de verdad = base + extra (+ talentos, cuando existan).
func vida_maxima() -> float:
	return vida_max_base + extra_vida


## 生命值百分比()
func porcentaje_vida() -> float:
	return vida / vida_maxima() * 100.0


## 更新最终数值(): valor final = base + extra (+ pasiva pre-avanzada). Hay que llamarla cada vez
## que cambie un extra o una pasiva. Pociones y talentos se sumarán aquí cuando se porten.
func actualizar_stats_finales() -> void:
	ataque = ataque_base + extra_ataque
	if pre_avanzada_desbloqueada and _es_del_linaje(CLASE_GUERRERO):
		ataque += ataque_base * Datos.num(Datos.S_CLASES, "准进阶被动_攻击力提升") / 100.0
	defensa = defensa_base + extra_defensa
	if pre_avanzada_desbloqueada and _es_del_linaje(CLASE_TANQUE):
		defensa += defensa_base * Datos.num(Datos.S_CLASES, "准进阶被动_防御力提升") / 100.0
	precision = precision_base + extra_precision
	prob_critico = prob_critico_base + extra_prob_critico
	if pre_avanzada_desbloqueada and _es_del_linaje(CLASE_ASESINO):
		prob_critico += Datos.num(Datos.S_CLASES, "准进阶被动_暴击率提升")
	dano_critico = dano_critico_base + extra_dano_critico
	if clase == CLASE_GAGAGUGU:
		# Rama 虎杖悠仁 de 更新最终数值(): su crítico y su daño crítico son solo los base (los que sube y baja su pasiva
		# avanzada): ni amuletos, ni pociones, ni talentos, ni la pasiva pre-avanzada del 刺客.
		prob_critico = prob_critico_base
		dano_critico = dano_critico_base
	suerte = suerte_base + extra_suerte
	vida = minf(vida, vida_maxima())
	# 检查刺客突破() mira 战斗暴击率(). Aquí basta prob_critico: esto solo se llama fuera de combate o
	# justo después de 清空战斗状态 (sin capas de la pasiva 1 del Asesino). PUNTO DE EXTENSIÓN: cuando
	# algo lo llame en pleno combate (las pociones), comprobar con el crítico de combate de la clase.
	comprobar_evolucion_asesino(prob_critico)
	stats_cambiados.emit()


## 检查刺客突破(): la condición secreta de 突破 del Asesino que cumpla antes en esta partida queda
## apuntada (sin avisar; en el original, el entrenamiento lo insinúa): un crítico de combate
## (`prob_critico_en_combate`, con las capas de la pasiva 1) de 刺客突破_暴击率 o más, aunque luego
## baje → 虎杖悠仁; 刺客突破_连续暴击 críticos seguidos → 拳脚武师. Las otras clases no apuntan nada.
func comprobar_evolucion_asesino(prob_critico_en_combate: float) -> void:
	if clase != CLASE_ASESINO or not asesino_evolucion.is_empty():
		return
	if prob_critico_en_combate >= Datos.num(Datos.S_CLASES, "刺客突破_暴击率"):
		asesino_evolucion = CLASE_GAGAGUGU
	elif asesino_criticos_seguidos >= Datos.entero(Datos.S_CLASES, "刺客突破_连续暴击"):
		asesino_evolucion = CLASE_ARTISTA_MARCIAL


## 更新技能(): rehace valores_habilidad con los niveles actuales. Cada posición de la tabla de
## la clase pertenece a una ranura (技能位置_X) y toma su número de la fila del nivel de esa ranura.
func actualizar_habilidades() -> void:
	var ranura_de: Array = _tabla_de_niveles("技能位置")
	var tabla_niveles: Array = _tabla_de_niveles("等级表")
	valores_habilidad.clear()
	for posicion in ranura_de.size():
		var nivel := niveles[roundi(ranura_de[posicion])]
		valores_habilidad.append(float(tabla_niveles[nivel][posicion]))
	stats_cambiados.emit()


func nivel_maximo() -> int:
	return _tabla_de_niveles("等级表").size() - 1


## 技能位置_X o 等级表_X (`clave`, sin la clase) de la clase: los de 技能等级 de datos_atb.json si la clase tiene fila (el 商人
## nuevo, otra clase que la de eljuego.py); si no, los de datos_juego.json.
func _tabla_de_niveles(clave: String) -> Array:
	if Datos.hay_atb(Datos.A_NIVELES, clase):
		return Datos.tabla_atb(Datos.A_NIVELES, clase)[clave]
	return Datos.lista(Datos.S_GENERAL, clave + "_" + clase)


## `ranura` es una Ranura.
func poner_nivel(ranura: int, nivel: int) -> void:
	niveles[ranura] = clampi(nivel, 0, nivel_maximo())
	actualizar_habilidades()


## 技能中文名(编号, 形态): nombre original de la habilidad de una ranura (para traducirlo con Idioma.nombre).
## Si la clase no le pone nombre propio (el ataque básico), es el nombre de la ranura. Las clases con formas (el
## 重装骑士) tienen en 技能名字表 los nombres de algunas ranuras por forma: con `forma` (ClaseJugador.forma()), el de esa
## forma; sin ella, esas ranuras dan el nombre de la ranura. Una clase con fila en 技能名字 de datos_atb.json (el 商人 nuevo) usa
## esa en vez de la de 技能名字表.
func nombre_habilidad(ranura: int, forma: String = "") -> String:
	var de_la_clase: Dictionary = Datos.tabla_atb(Datos.A_NOMBRES_HABILIDADES, clase) \
			if Datos.hay_atb(Datos.A_NOMBRES_HABILIDADES, clase) else Datos.tabla(Datos.S_GENERAL, "技能名字表").get(clase, {})
	var de_la_ranura: String = Datos.lista(Datos.S_GENERAL, "技能槽名字")[ranura]
	var de_la_forma: Variant = de_la_clase.get(forma) if not forma.is_empty() else null
	if de_la_forma is Dictionary and (de_la_forma as Dictionary).has(str(ranura)):
		return (de_la_forma as Dictionary)[str(ranura)]
	return de_la_clase.get(str(ranura), de_la_ranura)


## Las pasivas pre-avanzadas valen para la clase base y, si 转职后保留准进阶加成, para sus avanzadas.
func _es_del_linaje(clase_base: String) -> bool:
	if clase == clase_base:
		return true
	var posicion := Datos.lista(Datos.S_GENERAL, "进阶职业").find(clase)
	if posicion == -1:
		return false
	return Datos.lista(Datos.S_GENERAL, "进阶职业的原职业")[posicion] == clase_base \
			and Datos.booleano(Datos.S_CLASES, "转职后保留准进阶加成")

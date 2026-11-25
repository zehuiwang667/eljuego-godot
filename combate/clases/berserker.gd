class_name Berserker
extends ClaseJugador
## 狂战士, la avanzada «de la vida perdida» del Guerrero (se llega con el 转职: Jugador.evolucionar(), con los stats
## fijos de 转职固定数值 de datos_atb.json). Cuanta menos vida le queda, más pega y más deprisa va:
##   · Habilidad 1 (燃起来了！): gasta 狂战士_技能1消耗生命值 % de su vida de ahora y gana de ataque un % de su vida
##     máxima durante 技能1持续秒数. Usarla otra vez recalcula el bono y vuelve a empezar la cuenta (no se acumula).
##     Es sobre sí mismo y no falla.
##   · Habilidad 2 (破釜沉舟): golpe de ataque × % + vida perdida × %; si acierta gasta 狂战士_技能2消耗能量. Sin esa
##     energía no se usa (ni gasta la acción).
##   · Definitiva (虐待狂): golpe de ataque × % + vida perdida × %; si acierta, la energía a 0 y se cura un % del daño del
##     golpe (más lo que dé la pasiva 2), sin pasar de la vida máxima. Si falla, la energía se queda.
##   · Pasiva 1 (你惹到我了！): por debajo del 狂战士_被动分界线 % de vida, +% de daño hecho.
##   · Pasiva 2 (身体健康): las curaciones le curan un % más (bono_curacion(): hoy, el robo de vida de la definitiva).
##   · Pasiva avanzada: los stats del 转职 y, por cada 狂战士_进阶每缺少生命值 completos de vida que le falten,
##     +狂战士_进阶增加攻击力 de ataque y +进阶增加速度 de velocidad.
##
## SOLO EN TIEMPO REAL (respuestas del usuario del 2026-11-23, DISENO_ATB.md «狂战士 en tiempo real»; números en 技能,
## 队长效果 y 转职固定数值 de datos_atb.json): sus cuentas son de segundos (por turnos la habilidad 1 no se acabaría). Lo
## que cambia respecto a eljuego.py:
##   · la habilidad 1 dura 技能1持续秒数 con todos los ataques que quepan (en eljuego.py, sus 2 ataques siguientes; por
##     eso aquí no hay 狂战士攻击了一次());
##   · la pasiva avanzada da también velocidad (el PDF); si cambia mientras se enfría, lo que le queda del enfriamiento
##     se ajusta al momento (Unidad.ajustar_enfriamiento_a_la_velocidad());
##   · los stats del 转职, fijos;
##   · el aviso del robo de vida no va al registro del jugador: sale por la señal de depuración (Duelo.depurar(); el
##     usuario: «nunca saltará en la interfaz de usuario», solo en modo de prueba).
## Efecto de líder: él gana ataque y velocidad por las veintenas completas de vida que le falten a cada compañero en pie.

# Posiciones de Jugador.valores_habilidad para el 狂战士 (技能位置_狂战士 = [0, 1, 2, 2, 3, 3, 3, 4, 5]).
const V_BASICO := 0  ## % del ataque básico
const V_HABILIDAD_1 := 1  ## Habilidad 1: ataque que gana, en % de su vida máxima
const V_GOLPE := 2  ## Habilidad 2: % del ataque
const V_GOLPE_POR_VIDA := 3  ## Habilidad 2: % de la vida perdida
const V_DEFINITIVA := 4  ## Definitiva: % del ataque
const V_DEFINITIVA_POR_VIDA := 5  ## Definitiva: % de la vida perdida
const V_ROBO_DE_VIDA := 6  ## Definitiva: % del daño que se cura
const V_PASIVA_1 := 7  ## Pasiva 1: % de daño hecho
const V_PASIVA_2 := 8  ## Pasiva 2: % de curación de más

## Frase con la que la IA de nivel 5 explica su contramedida (rama 狂战士 de 主动对策()). El original la escribe a mano
## en cada idioma (no pasa por 文()). Es un aviso de depuración: el jugador no lo ve.
const FRASE_ACABAR_RAPIDO := {
	"zh": "{敌人名字}知道你越残越危险，想速战速决！",
	"es": "{敌人名字文字()} sabe que cuanta menos vida tienes más peligroso eres, ¡y quiere acabar rápido!",
	"en": "{敌人名字文字()} knows that the less HP you have, the more dangerous you are, and wants to finish fast!",
}

## 狂战士_技能1攻击力: el ataque que le da la habilidad 1 mientras dura.
var ataque_habilidad_1: float = 0.0
## Lo que le queda a la habilidad 1, en segundos (0 = no está; en eljuego.py, 狂战士_技能1剩余攻击, en ataques).
var segundos_habilidad_1: float = 0.0


func limpiar_estado() -> void:
	ataque_habilidad_1 = 0.0
	segundos_habilidad_1 = 0.0


## La vida que le falta (生命值上限() − 当前生命值).
static func vida_perdida(jugador: Jugador) -> float:
	return jugador.vida_maxima() - jugador.vida


## Las veces que le faltan 狂战士_进阶每缺少生命值 completos de vida (狂战士进阶攻击力(): «不满10点的那部分不算»).
static func tramos_de_vida_perdida(jugador: Jugador) -> float:
	return floorf(vida_perdida(jugador) / Datos.num(Datos.S_CLASES, "狂战士_进阶每缺少生命值"))


## 狂战士进阶攻击力()
static func ataque_de_la_pasiva_avanzada(jugador: Jugador) -> float:
	return tramos_de_vida_perdida(jugador) * Datos.num(Datos.S_CLASES, "狂战士_进阶增加攻击力")


## La velocidad de la pasiva avanzada (el PDF: también +1 de velocidad por cada 10 de vida perdida).
static func velocidad_de_la_pasiva_avanzada(jugador: Jugador) -> float:
	return tramos_de_vida_perdida(jugador) * _dato(&"进阶增加速度")


## Si la habilidad 1 sigue dando su ataque.
func habilidad_1_activa() -> bool:
	return segundos_habilidad_1 > 0.0


## Si la pasiva 1 vale ahora: desbloqueada y por debajo de 狂战士_被动分界线 % de vida.
static func pasiva_1_activa(jugador: Jugador) -> bool:
	return jugador.pasiva_1_desbloqueada and jugador.porcentaje_vida() < Datos.num(Datos.S_CLASES, "狂战士_被动分界线")


# ---------------------------------------------------------------------------------------------
# Números de combate
# ---------------------------------------------------------------------------------------------

## Rama 狂战士 de 战斗攻击力(): el ataque con la pasiva avanzada y, mientras dura, la habilidad 1.
func ataque_de_la_clase(jugador: Jugador) -> float:
	var ataque := jugador.ataque + ataque_de_la_pasiva_avanzada(jugador)
	if habilidad_1_activa():
		ataque += ataque_habilidad_1
	return ataque


## La velocidad con la pasiva avanzada.
func velocidad_de_la_clase(jugador: Jugador, base: float) -> float:
	return base + velocidad_de_la_pasiva_avanzada(jugador)


## Rama 狂战士 de 玩家造成伤害加成(): la pasiva 1.
func bono_dano_hecho(duelo: Duelo) -> float:
	var jugador := duelo.jugador
	return jugador.valores_habilidad[V_PASIVA_1] if pasiva_1_activa(jugador) else 0.0


## Rama 狂战士 de 治疗加成(): la pasiva 2.
func bono_curacion(jugador: Jugador) -> float:
	return jugador.valores_habilidad[V_PASIVA_2] if jugador.pasiva_2_desbloqueada else 0.0


## Contra un enemigo van el básico, la habilidad 2 y la definitiva; la habilidad 1 es sobre sí mismo.
func accion_con_objetivo(accion: int) -> bool:
	return accion == Duelo.Accion.BASICO or accion == Duelo.Accion.HABILIDAD_2 or accion == Duelo.Accion.DEFINITIVA


# ---------------------------------------------------------------------------------------------
# Habilidades
# ---------------------------------------------------------------------------------------------

func usar_habilidad(duelo: Duelo, accion: int) -> bool:
	match accion:
		Duelo.Accion.HABILIDAD_1:
			return _que_arda(duelo)
		Duelo.Accion.HABILIDAD_2:
			return _quemar_las_naves(duelo)
		Duelo.Accion.DEFINITIVA:
			return _sadico(duelo)
	return false


## 狂战士技能1(): gasta un % de la vida de ahora y gana ataque por su vida máxima durante 技能1持续秒数. Otra vez:
## recalcula el bono y vuelve a empezar la cuenta (no se acumula). No falla.
func _que_arda(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	var gasto := jugador.vida * Datos.num(Datos.S_CLASES, "狂战士_技能1消耗生命值") / 100.0
	jugador.vida -= gasto
	ataque_habilidad_1 = jugador.vida_maxima() * jugador.valores_habilidad[V_HABILIDAD_1] / 100.0
	segundos_habilidad_1 = _dato(&"技能1持续秒数")
	duelo.decir("你使用了【{技能名(1)}】！消耗了{上色(round(消耗), '生命')}点生命值，攻击力+{上色(round(狂战士_技能1攻击力), '伤害')}（接下来{持续秒数}秒有效）", {
		"消耗": gasto,
		"狂战士_技能1攻击力": ataque_habilidad_1,
		"持续秒数": Idioma.texto_valor(segundos_habilidad_1),
	})
	return true


## 狂战士技能2(): ataque × % + vida perdida × %; la energía se gasta solo si acierta.
func _quemar_las_naves(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	var coste := Datos.num(Datos.S_CLASES, "狂战士_技能2消耗能量")
	if jugador.energia < coste:
		duelo.decir(">> 能量不足!（需要{上色(狂战士_技能2消耗能量, '能量')}点）", {"狂战士_技能2消耗能量": coste})
		return false
	duelo.decir("你使用了【{技能名(2)}】！")
	var por_la_vida := vida_perdida(jugador) * jugador.valores_habilidad[V_GOLPE_POR_VIDA] / 100.0
	var dano := duelo.atacar_enemigo(jugador.valores_habilidad[V_GOLPE], por_la_vida)
	if dano > 0.0:
		jugador.energia -= coste
	return true


## 狂战士大招(): ataque × % + vida perdida × %; si acierta, la energía a 0 y se cura el robo de vida (× la pasiva 2) del
## daño del golpe entero (el que devuelve Duelo.atacar_enemigo(): también lo que pare el escudo del enemigo y aunque lo
## remate), sin pasar de la vida máxima; si falla, la energía se queda. Que haya energía ya lo comprobó el Duelo.
func _sadico(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	duelo.decir("你使用了【{技能名(3)}】！")
	var por_la_vida := vida_perdida(jugador) * jugador.valores_habilidad[V_DEFINITIVA_POR_VIDA] / 100.0
	var dano := duelo.atacar_enemigo(jugador.valores_habilidad[V_DEFINITIVA], por_la_vida)
	if dano > 0.0:
		jugador.energia = 0.0
		var cura := dano * jugador.valores_habilidad[V_ROBO_DE_VIDA] / 100.0 * (1.0 + bono_curacion(jugador) / 100.0)
		cura = minf(cura, vida_perdida(jugador))
		jugador.vida += cura
		# El aviso, solo para quien prueba el juego (respuesta del usuario del 2026-11-23).
		duelo.depurar(">> 吸血恢复了{上色(round(恢复量), '生命')}点生命值！", {"恢复量": cura})
	return true


## El escudo (en la base) y lo que le queda a la habilidad 1; al acabarse, el aviso del original (狂战士攻击了一次()).
func avanzar_tiempo(duelo: Duelo, segundos: float) -> void:
	super(duelo, segundos)
	if not habilidad_1_activa():
		return
	segundos_habilidad_1 = segundos_tras(segundos_habilidad_1, segundos)
	if segundos_habilidad_1 == 0.0:
		ataque_habilidad_1 = 0.0
		duelo.decir(">> 【{技能名(1)}】的攻击力加成结束了。")


# ---------------------------------------------------------------------------------------------
# Efecto de líder
# ---------------------------------------------------------------------------------------------

## DISENO_ATB.md y respuestas del 2026-11-23: por cada 每缺少生命值 completos que le falten a cada compañero en pie, por
## separado, él gana 增加攻击力 de ataque y 增加速度 de velocidad (dos compañeros con 25 y 25 de menos → +2 y +2; con 15 y
## 15, nada). Los caídos no cuentan.
func ataque_del_propio_lider(_jugador: Jugador, companeros: Array[Jugador]) -> float:
	return _veintenas_de_los_companeros(companeros) * dato_de_lider(Jugador.CLASE_BERSERKER, "增加攻击力")


func velocidad_del_propio_lider(_jugador: Jugador, companeros: Array[Jugador]) -> float:
	return _veintenas_de_los_companeros(companeros) * dato_de_lider(Jugador.CLASE_BERSERKER, "增加速度")


static func _veintenas_de_los_companeros(companeros: Array[Jugador]) -> float:
	var cada := dato_de_lider(Jugador.CLASE_BERSERKER, "每缺少生命值")
	var veces := 0.0
	for companero in companeros:
		if companero.vida > 0.0:
			veces += floorf(vida_perdida(companero) / cada)
	return veces


# ---------------------------------------------------------------------------------------------
# Estado
# ---------------------------------------------------------------------------------------------

## Rama 狂战士 de 战斗状态文字(): la habilidad 1 (en segundos), la pasiva avanzada (con la velocidad) y la pasiva 1.
func textos_estado(duelo: Duelo) -> Array[Dictionary]:
	var jugador := duelo.jugador
	var textos: Array[Dictionary] = []
	if habilidad_1_activa():
		textos.append(Idioma.formatear("{技能名(1)}:攻击力+{上色(round(狂战士_技能1攻击力), '伤害')}(还剩{剩余秒数}秒)", duelo.entorno_texto({
			"狂战士_技能1攻击力": ataque_habilidad_1,
			"剩余秒数": TextoEstado.segundos_que_quedan(segundos_habilidad_1),
		})))
	var ataque := ataque_de_la_pasiva_avanzada(jugador)
	var velocidad := velocidad_de_la_pasiva_avanzada(jugador)
	if ataque > 0.0 or velocidad > 0.0:
		textos.append(Idioma.formatear("进阶被动:攻击力+{上色(狂战士进阶攻击力(), '伤害')},速度+{狂战士进阶速度()}", {
			"狂战士进阶攻击力()": ataque,
			"狂战士进阶速度()": velocidad,
		}))
	if pasiva_1_activa(jugador):
		textos.append(Idioma.formatear("{技能名(4)}:造成的伤害+{上色(当前技能等级[7], '伤害')}%", duelo.entorno_texto({
			"当前技能等级[7]": jugador.valores_habilidad[V_PASIVA_1],
		})))
	return textos


static func _dato(clave: StringName) -> float:
	return dato_de_tiempo_real(Jugador.CLASE_BERSERKER, clave)


# ---------------------------------------------------------------------------------------------
# Lo que sabe de él la IA de nivel 5
# ---------------------------------------------------------------------------------------------

## Rama 狂战士 de 玩家最强一击(): además del básico, la habilidad 2 si tiene la energía y la definitiva si está lista,
## con la vida que le falta ahora (no pueden ser críticas). Con la habilidad 1 puesta, su ataque la lleva mientras
## duren sus segundos (la IA de ahora no sabe si se acabará antes de su próxima acción: irá con la IA nueva).
func golpes_previstos(ia: IAEnemigo) -> Array[float]:
	var jugador := ia.jugador
	var golpes := super(ia)
	var ataque := ataque_en_combate(jugador)
	var perdida := vida_perdida(jugador)
	if jugador.energia >= Datos.num(Datos.S_CLASES, "狂战士_技能2消耗能量"):
		golpes.append(ia.dano_de_golpe_del_jugador(ataque * jugador.valores_habilidad[V_GOLPE] / 100.0
				+ perdida * jugador.valores_habilidad[V_GOLPE_POR_VIDA] / 100.0))
	if definitiva_disponible(ia.duelo):
		golpes.append(ia.dano_de_golpe_del_jugador(ataque * jugador.valores_habilidad[V_DEFINITIVA] / 100.0
				+ perdida * jugador.valores_habilidad[V_DEFINITIVA_POR_VIDA] / 100.0))
	return golpes


## Rama 狂战士 de 主动对策(): por debajo del 狂战士_被动分界线 % de vida pega más cuanto menos vida le queda (la pasiva
## avanzada, la pasiva 1, la 2 y la definitiva): la IA va a por él con su ataque más doloroso, sin perder turnos.
func contramedida_activa(ia: IAEnemigo, amenaza: float) -> IAEnemigo.Contramedida:
	if ia.jugador.porcentaje_vida() >= Datos.num(Datos.S_CLASES, "狂战士_被动分界线"):
		return null
	var explicacion := Idioma.formatear_tres(FRASE_ACABAR_RAPIDO["zh"], FRASE_ACABAR_RAPIDO["es"], FRASE_ACABAR_RAPIDO["en"],
			ia.duelo.entorno_texto())
	return IAEnemigo.Contramedida.new(ia.ataque_mas_doloroso(amenaza), explicacion)

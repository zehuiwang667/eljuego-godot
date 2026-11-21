class_name Guerrero
extends ClaseJugador
## 战士. Gira en torno a las capas de【增益】(«Mejora»):
##   · Habilidad 1 (自我鼓励): gana una capa (máx. 战士_增益最多层数). No gasta energía ni falla.
##   · Cada capa suma ataque y defensa: un % del ataque/defensa actuales.
##   · Habilidad 2 (自信一击): golpe cuyo % crece con las capas; si acierta las gasta todas. Hace falta
##     al menos una capa (cambio pedido por el usuario el 2026-11-15; en eljuego.py se puede sin capas).
##   · Definitiva (无畏): cada capa da X puntos de ataque más. Se acumula sin límite todo el combate.
##   · Pasiva 1 (鼓励型人格): multiplica el ataque que da cada capa.
##   · Pasiva 2 (坚毅之魂): multiplica la defensa que da cada capa.
##   · Pasiva pre-avanzada: ataque base +%; no es de combate, está en Jugador.actualizar_stats_finales().
##   · Efecto de líder (combate en tiempo real): cada compañero recibe la mitad de lo que le dan a él sus
##     capas (ataque y defensa, en puntos).

# Posiciones de Jugador.valores_habilidad para el Guerrero (技能位置_战士 = [0, 1, 2, 2, 3, 4, 5]).
const V_BASICO := 0  ## % del ataque básico
const V_CAPA := 1  ## Habilidad 1: % de ataque y de defensa que da cada capa
const V_GOLPE := 2  ## Habilidad 2: % base del golpe
const V_GOLPE_POR_CAPA := 3  ## Habilidad 2: % extra por capa
const V_DEFINITIVA := 4  ## Definitiva: puntos de ataque extra por capa
const V_PASIVA_1 := 5  ## Pasiva 1: multiplicador del ataque de cada capa
const V_PASIVA_2 := 6  ## Pasiva 2: multiplicador de la defensa de cada capa

## 对策检查(), rama 战士: con estas capas o más, la IA enemiga de nivel 5 se guarda la definitiva.
const CAPAS_QUE_FRENAN_DEFINITIVA := 2
## La frase con la que lo explica. El original la escribe a mano en cada idioma (no pasa por 文(),
## así que no está en textos.json). Es un aviso de depuración: el jugador no la ve.
const FRASE_DEFINITIVA_GUARDADA := {
	"zh": "{敌人名字}发现你叠了{增益层数}层【增益】，大招先留着……",
	"es": "{敌人名字文字()} ve que llevas {增益层数} capas de【Mejora】 y se guarda la Definitiva...",
	"en": "{敌人名字文字()} sees you have {增益层数}【Buff】stacks and saves its Ultimate for later...",
}

var capas: int = 0  ## 增益层数
var bono_definitiva: float = 0.0  ## 增益大招加成: puntos de ataque extra por capa ganados con la definitiva


func limpiar_estado() -> void:
	capas = 0
	bono_definitiva = 0.0


static func capas_maximas() -> int:
	return Datos.entero(Datos.S_CLASES, "战士_增益最多层数")


## 每层增益攻击力(): (ataque actual × % de la habilidad 1 + puntos de la definitiva) × pasiva 1.
func ataque_por_capa(jugador: Jugador) -> float:
	var por_capa := jugador.ataque * jugador.valores_habilidad[V_CAPA] / 100.0 + bono_definitiva
	if jugador.pasiva_1_desbloqueada:
		por_capa *= jugador.valores_habilidad[V_PASIVA_1]
	return por_capa


## 每层增益防御力(): defensa actual × % de la habilidad 1 × pasiva 2 (la definitiva no suma defensa).
func defensa_por_capa(jugador: Jugador) -> float:
	var por_capa := jugador.defensa * jugador.valores_habilidad[V_CAPA] / 100.0
	if jugador.pasiva_2_desbloqueada:
		por_capa *= jugador.valores_habilidad[V_PASIVA_2]
	return por_capa


## % del ataque que pega la habilidad 2 con las capas de ahora.
func porcentaje_golpe_de_confianza(jugador: Jugador) -> float:
	return jugador.valores_habilidad[V_GOLPE] + jugador.valores_habilidad[V_GOLPE_POR_CAPA] * capas


## 战斗攻击力(), rama 战士: el ataque con las capas puestas.
func ataque_de_la_clase(jugador: Jugador) -> float:
	return jugador.ataque + capas * ataque_por_capa(jugador)


## 战斗防御力(), rama 战士: la defensa con las capas puestas.
func defensa_de_la_clase(jugador: Jugador) -> float:
	return jugador.defensa + capas * defensa_por_capa(jugador)


## Efecto de líder del 战士 (DISENO_ATB.md y respuestas del 2026-11-21): cada compañero recibe el
## 共享比例 % (50) de lo que le dan a él sus capas de【增益】, en puntos: el ataque por capa (con la pasiva
## 1 y los puntos de la definitiva) y la defensa por capa (con la pasiva 2). La pasiva pre-avanzada no
## cuenta. Va con sus capas: si las gasta (自信一击), los compañeros también lo pierden.
func ataque_para_companeros(jugador: Jugador) -> float:
	return capas * ataque_por_capa(jugador) * _parte_compartida()


func defensa_para_companeros(jugador: Jugador) -> float:
	return capas * defensa_por_capa(jugador) * _parte_compartida()


static func _parte_compartida() -> float:
	return float(Datos.tabla_atb(Datos.A_LIDER, Jugador.CLASE_GUERRERO)["共享比例"]) / 100.0


## Contra un enemigo van el básico y la habilidad 2 (自信一击); lo demás es sobre sí mismo.
func accion_con_objetivo(accion: int) -> bool:
	return accion == Duelo.Accion.BASICO or accion == Duelo.Accion.HABILIDAD_2


func usar_habilidad(duelo: Duelo, accion: int) -> bool:
	match accion:
		Duelo.Accion.HABILIDAD_1:
			return _darse_animos(duelo)
		Duelo.Accion.HABILIDAD_2:
			return _golpe_de_confianza(duelo)
		Duelo.Accion.DEFINITIVA:
			return _intrepido(duelo)
	return false


## 战士技能1()
func _darse_animos(duelo: Duelo) -> bool:
	var maximo := capas_maximas()
	if capas >= maximo:
		duelo.decir(">> 【增益】已经叠满{战士_增益最多层数}层了!", {"战士_增益最多层数": maximo})
		return false
	capas += 1
	duelo.decir("你使用了【{技能名(1)}】！获得一层【增益】（{增益层数}/{战士_增益最多层数}层，每层攻击力+{上色(round(每层增益攻击力(), 1), '伤害')}，防御力+{上色(round(每层增益防御力(), 1), '防御')}）",
			_entorno_capas(duelo.jugador))
	return true


## 战士技能2(): el daño se calcula con las capas puestas (también cuentan en el ataque);
## solo se gastan si el golpe acierta.
func _golpe_de_confianza(duelo: Duelo) -> bool:
	# Sin capas no se puede usar ni gasta el turno, y no se avisa con ningún mensaje (cambio y
	# decisión del usuario, 2026-11-15).
	if capas == 0:
		return false
	var capas_usadas := capas
	duelo.decir("你使用了【{技能名(2)}】！")
	var dano := duelo.atacar_enemigo(porcentaje_golpe_de_confianza(duelo.jugador))
	if capas_usadas > 0:
		if dano > 0.0:
			capas = 0
			duelo.decir(">> 消耗了{层数}层【增益】。", {"层数": capas_usadas})
		else:
			duelo.decir(">> 没打中，【增益】还在。")
	return true


## 战士大招(): no falla. Que haya energía suficiente ya lo comprobó el Duelo.
func _intrepido(duelo: Duelo) -> bool:
	var puntos := duelo.jugador.valores_habilidad[V_DEFINITIVA]
	bono_definitiva += puntos
	duelo.jugador.energia = 0.0
	duelo.decir("你使用了【{技能名(3)}】！每层【增益】提升的攻击力+{上色(当前技能等级[4], '伤害')}点（这场战斗一共+{上色(增益大招加成, '伤害')}点）", {
		"当前技能等级[4]": puntos,
		"增益大招加成": bono_definitiva,
	})
	return true


func textos_estado(duelo: Duelo) -> Array[Dictionary]:
	var textos: Array[Dictionary] = []
	var entorno := duelo.entorno_texto(_entorno_capas(duelo.jugador))
	if capas > 0:
		textos.append(Idioma.formatear("【增益】×{增益层数}(每层攻击力+{上色(round(每层增益攻击力(), 1), '伤害')},防御力+{上色(round(每层增益防御力(), 1), '防御')})", entorno))
	if bono_definitiva > 0.0:
		textos.append(Idioma.formatear("{技能名(3)}:每层【增益】+{上色(增益大招加成, '伤害')}点", entorno))
	return textos


## Rama 战士 de 玩家最强一击(): además del básico, la habilidad 2, que no gasta energía y pega más
## con cada capa. (La 1 y la definitiva no hacen daño.) Sin capas la habilidad 2 no se puede usar y
## no cuenta (cambio del usuario del 2026-11-15; en eljuego.py cuenta siempre).
func golpes_previstos(ia: IAEnemigo) -> Array[float]:
	var jugador := ia.jugador
	var golpes := super(ia)
	if capas > 0:
		golpes.append(ia.dano_de_golpe_del_jugador(ataque_en_combate(jugador) * porcentaje_golpe_de_confianza(jugador) / 100.0))
	return golpes


## Rama 战士 de 对策检查(): con dos capas o más la defensa del Guerrero ha subido, así que la IA se
## guarda la definitiva hasta que las gaste; mientras, espera con algo útil o da el golpe normal.
func contramedida_al_revisar(ia: IAEnemigo, casilla: Enemigo.Casilla, _amenaza: float) -> IAEnemigo.Contramedida:
	if capas < CAPAS_QUE_FRENAN_DEFINITIVA or not ia.es_de_definitiva(ia.enemigo.habilidad_de(casilla)):
		return null
	var explicacion := Idioma.formatear_tres(FRASE_DEFINITIVA_GUARDADA["zh"], FRASE_DEFINITIVA_GUARDADA["es"],
			FRASE_DEFINITIVA_GUARDADA["en"], ia.duelo.entorno_texto({"增益层数": capas}))
	return IAEnemigo.Contramedida.new(ia.esperar_o_golpear(), explicacion)


func _entorno_capas(jugador: Jugador) -> Dictionary:
	return {
		"增益层数": capas,
		"战士_增益最多层数": capas_maximas(),
		"每层增益攻击力()": ataque_por_capa(jugador),
		"每层增益防御力()": defensa_por_capa(jugador),
		"增益大招加成": bono_definitiva,
	}

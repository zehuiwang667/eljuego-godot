class_name Mercader
extends ClaseJugador
## 商人: el 商人 nuevo que mandó el usuario el 2026-12-05 (DISENO_ATB.md, «商人 nuevo…» y «商人 en tiempo real (fase 10)»), que
## sustituye al de eljuego.py: de este solo quedan sus stats (商人()), con 15 de energía por básico. Solo existe en el combate en
## tiempo real. Es una clase base: no hace 转职. Sus números suben con el nivel (技能等级 de datos_atb.json; ver las V_…) o son
## fijos (技能 de datos_atb.json).
##   · Básico: un golpe a distancia (su alcance es 20) de un % del ataque, que puede ser crítico y da su energía si acierta: el
##     de siempre (Duelo._ataque_basico()).
##   · Habilidad 1 (人身保险): cura a un compañero en pie a su alcance, él incluido (accion_con_companero()): una cantidad fija
##     más un % de SU vida máxima, con el bono de curación del que la recibe y sin pasar de la máxima de este. No falla. Gasta su
##     energía (sin ella, no se ofrece).
##   · Pasiva 1 (快速理赔): la habilidad 1 le quita además al curado un % de lo que le queda de enfriamiento (a él mismo, del
##     enfriamiento que empieza al acabar la acción: Duelo.acortar_enfriamiento).
##   · Habilidad 2 (砸钱): golpe de un % del ataque que puede ser crítico y, si acierta (aunque lo pare el escudo), aturde a su
##     enemigo unos segundos (Duelo.aturdir; varios no se suman: se queda el más largo). Necesita su energía y, como los demás
##     golpes con coste de eljuego.py, solo la gasta si acierta.
##   · Definitiva (悬赏令): pone su 悬赏 en un enemigo a su alcance (Duelo.poner_recompensa), sin tirada: recibe un % más de todo
##     el daño de los personajes y al caer paga oro a la bolsa del equipo (CombateATB). Usarla en otro se lo quita al de antes; en
##     el mismo, lo vuelve a poner. Gasta la energía llena.
##   · Pasiva 2 (赏金猎人): el 悬赏 que pone lleva unos segundos de aturdimiento por cada daño que reciba el enemigo (lo hace
##     CombateATB). Sigue aunque caiga él, como el resto del 悬赏.
##   · Pasiva avanzada (进阶被动): si está comprada (Jugador.pasiva_avanzada_comprada; no hay 准进阶), cada 进阶被动间隔秒数 de
##     juego desde que empieza la batalla, 进阶被动获得能量 de energía, también enfriándose o aturdido.
##   · Efecto de líder: revivir pagando a un compañero que acaba de caer (los ganchos de abajo; lo hace CombateATB.revivir()).
##   · IA enemiga de nivel 5: nada propio (fase 11); la de ahora solo le ve el básico.

## Posiciones de valores_habilidad (技能位置 de su fila de 技能等级 en datos_atb.json).
const V_BASICO := 0  ## Básico: % del ataque.
const V_CURA_FIJA := 1  ## Habilidad 1: vida que cura, fija.
const V_CURA_VIDA := 2  ## Habilidad 1: % de su vida máxima que cura además.
const V_GOLPE := 3  ## Habilidad 2: % del ataque.
const V_ATURDIR := 4  ## Habilidad 2: segundos de aturdimiento.
const V_RECOMPENSA_DANO := 5  ## Definitiva: % de daño que recibe de más el del 悬赏.
const V_RECOMPENSA_ORO := 6  ## Definitiva: oro que paga al caer.
const V_PASIVA_1 := 7  ## Pasiva 1: % de lo que le queda de enfriamiento al curado.
const V_PASIVA_2 := 8  ## Pasiva 2: segundos de aturdimiento por cada daño al del 悬赏.

## Pasiva avanzada: los segundos de juego que lleva desde la última vez que le dio energía (o desde que empezó la batalla).
var segundos_avanzada: float = 0.0


func limpiar_estado() -> void:
	segundos_avanzada = 0.0


## El básico, la habilidad 2 y la definitiva van contra un enemigo a su alcance; la habilidad 1, a un compañero.
func accion_con_objetivo(accion: int) -> bool:
	return accion == Duelo.Accion.BASICO or accion == Duelo.Accion.HABILIDAD_2 or accion == Duelo.Accion.DEFINITIVA


func accion_con_companero(accion: int) -> bool:
	return accion == Duelo.Accion.HABILIDAD_1


## Las habilidades 1 y 2 no se ofrecen sin su energía (la definitiva, sin la energía llena: definitiva_disponible()).
func accion_disponible(duelo: Duelo, accion: int) -> bool:
	match accion:
		Duelo.Accion.HABILIDAD_1:
			return duelo.jugador.energia >= _dato(&"技能1消耗能量")
		Duelo.Accion.HABILIDAD_2:
			return duelo.jugador.energia >= _dato(&"技能2消耗能量")
	return true


func usar_habilidad(duelo: Duelo, accion: int) -> bool:
	match accion:
		Duelo.Accion.HABILIDAD_2:
			return _golpe_que_aturde(duelo)
		Duelo.Accion.DEFINITIVA:
			return _poner_recompensa(duelo)
	return false


func usar_habilidad_con_companero(duelo: Duelo, accion: int, companero: Duelo) -> bool:
	if accion != Duelo.Accion.HABILIDAD_1:
		return false
	return _curar(duelo, companero)


## Habilidad 1 (人身保险) y pasiva 1 (快速理赔). Lo curado y el enfriamiento quitado, solo en depuración (como las curaciones del
## gagagugu, G8).
func _curar(duelo: Duelo, companero: Duelo) -> bool:
	var jugador := duelo.jugador
	var coste := _dato(&"技能1消耗能量")
	if jugador.energia < coste:
		return false
	var curado := companero.jugador
	var nombre_curado := Idioma.nombre_tres(curado.clase)
	if curado == jugador:
		duelo.decir("你对自己使用了【{技能名(1)}】！")
	else:
		duelo.decir("你对{队友}使用了【{技能名(1)}】！", {"队友": nombre_curado})
	jugador.energia -= coste
	var puntos := jugador.valores_habilidad[V_CURA_FIJA] + jugador.vida_maxima() * jugador.valores_habilidad[V_CURA_VIDA] / 100.0
	var cura := clampf(puntos * (1.0 + companero.clase.bono_curacion(curado) / 100.0), 0.0, curado.vida_maxima() - curado.vida)
	curado.vida += cura
	duelo.depurar(">> {技能名(1)}：{队友}恢复了{上色(round(恢复量), '生命')}点生命值！", {"队友": nombre_curado, "恢复量": cura})
	var recorte := jugador.valores_habilidad[V_PASIVA_1]
	if jugador.pasiva_1_desbloqueada and recorte > 0.0 and companero.acortar_enfriamiento.is_valid() \
			and companero.acortar_enfriamiento.call(recorte, curado == jugador):
		duelo.depurar(">> {技能名(4)}：{队友}的冷却减少了{数值文字(比例)}%。", {"队友": nombre_curado, "比例": recorte})
	return true


## Habilidad 2 (砸钱): golpe que puede ser crítico; si acierta, gasta su energía y aturde a su enemigo.
func _golpe_que_aturde(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	var coste := _dato(&"技能2消耗能量")
	if jugador.energia < coste:
		return false
	duelo.decir("你使用了【{技能名(2)}】！")
	var dano := duelo.atacar_enemigo(jugador.valores_habilidad[V_GOLPE], 0.0, true)
	if dano <= 0.0:
		return true
	jugador.energia -= coste
	var segundos := jugador.valores_habilidad[V_ATURDIR]
	if duelo.aturdir.is_valid() and duelo.aturdir.call(segundos):
		duelo.decir(">> {敌人名字}被砸晕了，{数值文字(秒数)}秒内无法行动！", {"秒数": segundos})
	return true


## Definitiva (悬赏令): el 悬赏 en su enemigo, con lo que da la pasiva 2 si la tiene; sin tirada. Gasta la energía llena.
func _poner_recompensa(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	var porcentaje := jugador.valores_habilidad[V_RECOMPENSA_DANO]
	var oro := jugador.valores_habilidad[V_RECOMPENSA_ORO]
	var aturdimiento := jugador.valores_habilidad[V_PASIVA_2] if jugador.pasiva_2_desbloqueada else 0.0
	duelo.decir("你使用了【{技能名(3)}】！")
	var anterior: Enemigo = null
	if duelo.poner_recompensa.is_valid():
		anterior = duelo.poner_recompensa.call(porcentaje, aturdimiento, oro)
	else:
		duelo.enemigo.poner_recompensa(jugador, porcentaje, aturdimiento, oro)
	if anterior != null:
		duelo.decir(">> 之前的悬赏撤销了。")
	duelo.decir(">> 悬赏{敌人名字}：受到的伤害+{上色(数值文字(悬赏加成), '伤害')}%，倒下时赏金{上色(数值文字(悬赏金币), '金币')}G！", {
		"悬赏加成": porcentaje,
		"悬赏金币": oro,
	})
	jugador.energia -= coste_definitiva(jugador)
	return true


## Pasiva avanzada: energía cada 进阶被动间隔秒数 de juego, si está comprada.
func avanzar_tiempo(duelo: Duelo, segundos: float) -> void:
	super(duelo, segundos)
	var jugador := duelo.jugador
	if not jugador.pasiva_avanzada_comprada:
		return
	segundos_avanzada += segundos
	if segundos_avanzada < _dato(&"进阶被动间隔秒数") - CombateATB.MARGEN:
		return
	segundos_avanzada = 0.0
	jugador.energia += _dato(&"进阶被动获得能量")


# ---------------------------------------------------------------------------------------------
# Efecto de líder (DISENO_ATB.md y respuestas del 2026-12-05, N16 y pregunta 3): hasta 3 s después de caer un compañero se puede
# pagar de la bolsa del equipo (50 + caídas del equipo de antes × 25) G para revivirlo con el 50 % de su vida; sin enfriamiento;
# cada compañero, como mucho 2 veces por combate. Lo hace CombateATB (revivir()) con estos números de 队长效果.
# ---------------------------------------------------------------------------------------------

func segundos_para_revivir(_jugador: Jugador) -> float:
	return dato_de_lider(Jugador.CLASE_MERCADER, "复活秒数")


func precio_de_revivir(_jugador: Jugador, caidas_de_antes: int) -> int:
	return roundi(dato_de_lider(Jugador.CLASE_MERCADER, "复活基础花费")
			+ caidas_de_antes * dato_de_lider(Jugador.CLASE_MERCADER, "每次阵亡加价"))


func vida_al_revivir(_jugador: Jugador) -> float:
	return dato_de_lider(Jugador.CLASE_MERCADER, "复活生命值比例")


func veces_que_revive_a_cada_uno(_jugador: Jugador) -> int:
	return roundi(dato_de_lider(Jugador.CLASE_MERCADER, "每人最多复活次数"))


## Un número de su fila de 技能 en datos_atb.json.
static func _dato(clave: StringName) -> float:
	return dato_de_tiempo_real(Jugador.CLASE_MERCADER, clave)

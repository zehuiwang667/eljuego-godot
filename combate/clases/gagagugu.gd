class_name Gagagugu
extends ClaseJugador
## 虎杖悠仁, que en todo lo que ve el jugador se llama gagagugu (名字 de datos_atb.json): la avanzada «de crítico» del
## Asesino (se llega con su 突破, Jugador.comprobar_evolucion_asesino(), y el 转职, Jugador.evolucionar(): el crítico y el
## daño crítico de 虎杖悠仁_X, la vida, el ataque y la defensa de 转职固定数值). Es la descripción nueva
## (descripciones_habilidades.json, «comment2»), otra clase que la del 虎杖 de eljuego.py; de este se toman la pasiva
## avanzada (虎杖悠仁暴击了(), 虎杖悠仁新的战斗() y su rama de 更新最终数值(), en Jugador) y la pasiva 1 (虎杖悠仁真实伤害()).
## Todos sus golpes pueden ser críticos y todos activan la pasiva avanzada:
##   · Básico (左拳): % del ataque + 普攻敌人当前生命值比例 % de la vida que tiene el enemigo (dano_extra_basico()); su
##     energía, la de siempre, si acierta.
##   · Habilidad 1 (右拳): % del ataque + 技能1敌人已损失生命值比例 % de la vida que le falta al enemigo; 技能1获得能量 de
##     energía si acierta. Sin coste.
##   · Habilidad 2 (赝拳): gasta su energía y prepara el próximo golpe (básico, 右拳 o el primero de la definitiva): acierta y
##     es crítico seguro, y ese crítico solo cura. Mientras esté preparado no se puede volver a usar.
##   · Definitiva (轮拳上阵): hasta 大招最多次数 golpes de un % del ataque al mismo enemigo; cada uno necesita
##     大招每次消耗能量 y los gasta solo si acierta; el último de los cinco acierta y es crítico seguro.
##   · Pasiva 1 (直击灵魂): cada golpe tiene un % de ser daño verdadero (sin la defensa del enemigo; golpe_verdadero()).
##   · Pasiva 2 (喘口气): cada 被动2间隔秒数 de juego cura un % de la vida máxima.
##   · Pasiva avanzada: cada crítico cura el 虎杖悠仁_暴击恢复 % de la vida que le falta, sube su crítico base (× 倍率, con
##     tope) y su daño crítico base (+, con tope) para el resto de la partida y le da energía; cada combate nuevo los baja
##     (al_empezar_el_combate()). Ni amuletos, ni pociones, ni talentos los suben (Jugador.actualizar_stats_finales()).
##
## SOLO EN TIEMPO REAL (respuestas del usuario del 2026-12-02, DISENO_ATB.md «Para el 虎杖悠仁…»; números en 技能 y
## 队长效果 de datos_atb.json). La definitiva es una acción de varios toques: activarla da el primer golpe; desde ahí, el
## tiempo del combate va a 大招时间流速 (¼, ritmo_del_tiempo()) y, durante 大招点击秒数 de juego en total, cada orden es otro
## golpe al mismo enemigo (enemigo_obligado()), sin enfriamiento (sigue_lista_tras()) y sin poder hacer otra cosa ni
## moverse. Se acaba al dar el último, al no tener energía para otro, al caer su enemigo o al acabarse el tiempo, y
## entonces empieza su enfriamiento (en los dos últimos casos, con Duelo.gastar_la_accion).
## Los avisos que solo dicen números (las curaciones y los cambios del crítico) van por la señal de depuración (G8: como el
## robo de vida del 狂战士, «nunca saltará en la interfaz de usuario»).
## Efecto de líder: por cada compañero caído, él gana crítico y daño crítico; el crítico que pase del tope de su pasiva se
## convierte en daño crítico, y nada de esto cuenta para su pasiva avanzada (va aparte de su crítico base).

# Posiciones de Jugador.valores_habilidad para el gagagugu (技能位置_虎杖悠仁 = [0, 1, 2, 3, 4, 5]).
const V_BASICO := 0  ## % del ataque del básico
const V_GOLPE_DERECHO := 1  ## Habilidad 1: % del ataque
const V_COSTE_FINTA := 2  ## Habilidad 2: energía que gasta
const V_DEFINITIVA := 3  ## Definitiva: % del ataque de cada golpe
const V_PASIVA_1 := 4  ## Pasiva 1: % de que un golpe sea daño verdadero
const V_PASIVA_2 := 5  ## Pasiva 2: % de la vida máxima que cura cada 被动2间隔秒数

## 赝拳 preparado: el próximo golpe es crítico seguro, y ese crítico solo cura.
var finta_preparada: bool = false
## La definitiva en curso: el enemigo al que va (null = no hay ninguna), los golpes que lleva y los segundos de juego que
## le quedan para pulsar.
var enemigo_de_la_definitiva: Enemigo = null
var golpes_de_la_definitiva: int = 0
var segundos_definitiva: float = 0.0
## Los segundos de juego que lleva contados la pasiva 2 hacia su próxima curación.
var segundos_pasiva_2: float = 0.0
## El golpe que se está dando ahora es el del 赝拳 (lo apunta critico_seguro_del_golpe() y lo gasta tras_decidir_critico()).
var _golpe_de_la_finta: bool = false


func limpiar_estado() -> void:
	finta_preparada = false
	enemigo_de_la_definitiva = null
	golpes_de_la_definitiva = 0
	segundos_definitiva = 0.0
	segundos_pasiva_2 = 0.0
	_golpe_de_la_finta = false


## Si está en mitad de la definitiva (puede seguir pegando).
func definitiva_en_curso() -> bool:
	return enemigo_de_la_definitiva != null


## Los golpes que aún puede dar en la definitiva en curso: los que faltan hasta el máximo, si tiene la energía de cada
## uno (la de sus críticos de en medio también cuenta, cuando llega).
func golpes_que_quedan(jugador: Jugador) -> int:
	if not definitiva_en_curso():
		return 0
	var por_energia := floori(jugador.energia / coste_definitiva(jugador))
	return mini(roundi(_dato(&"大招最多次数")) - golpes_de_la_definitiva, por_energia)


# ---------------------------------------------------------------------------------------------
# Qué puede hacer ahora
# ---------------------------------------------------------------------------------------------

## Durante la definitiva, solo la definitiva (otro golpe).
func accion_disponible(_duelo: Duelo, accion: int) -> bool:
	return accion == Duelo.Accion.DEFINITIVA if definitiva_en_curso() else true


## Durante la definitiva no se mueve.
func puede_moverse(_duelo: Duelo) -> bool:
	return not definitiva_en_curso()


## Contra un enemigo van el básico, el 右拳 y la definitiva; el 赝拳 es sobre sí mismo.
func accion_con_objetivo(accion: int) -> bool:
	return accion != Duelo.Accion.HABILIDAD_2


## Tras un golpe de la definitiva que no la acaba, sigue listo para el siguiente.
func sigue_lista_tras(_duelo: Duelo, accion: int) -> bool:
	return accion == Duelo.Accion.DEFINITIVA and definitiva_en_curso()


## Los golpes de la definitiva van todos al mismo enemigo.
func enemigo_obligado(_duelo: Duelo) -> Enemigo:
	return enemigo_de_la_definitiva


## Mientras se puede pulsar la definitiva, el tiempo del combate va a 大招时间流速 (S5: ¼ de lo que iba).
func ritmo_del_tiempo(_duelo: Duelo) -> float:
	return _dato(&"大招时间流速") if definitiva_en_curso() else 1.0


## Cada golpe de la definitiva necesita 大招每次消耗能量 (con eso se puede activar: G10).
func coste_definitiva(_jugador: Jugador) -> float:
	return _dato(&"大招每次消耗能量")


# ---------------------------------------------------------------------------------------------
# Números de combate
# ---------------------------------------------------------------------------------------------

## El básico suma el 普攻敌人当前生命值比例 % de la vida que tiene el enemigo antes del golpe (G2: antes del crítico y de
## la defensa, como el daño extra del básico del 坦克). La IA de ahora lo cuenta con su básico.
func dano_extra_basico(duelo: Duelo) -> float:
	if duelo.enemigo == null:
		return 0.0
	return duelo.enemigo.vida * _dato(&"普攻敌人当前生命值比例") / 100.0


## El crítico que gana de líder, sin pasar del tope de su pasiva (lo que pasa va al daño crítico). Es lo que suma a su
## 战斗暴击率() y lo que enseña su estado.
func critico_del_lider_en_combate(jugador: Jugador) -> float:
	return critico_de_equipo - _critico_de_lider_que_sobra(jugador)


## El daño crítico que gana de líder y, por cada punto de crítico de líder que pasa del tope, 超出上限每点暴击伤害 más (G11:
## sin el tope de 400 de su pasiva).
func dano_critico_del_lider_en_combate(jugador: Jugador) -> float:
	return dano_critico_de_equipo + _critico_de_lider_que_sobra(jugador) * dato_de_lider(Jugador.CLASE_GAGAGUGU, "超出上限每点暴击伤害")


## Lo que el crítico de líder pasa del tope de su pasiva (虎杖悠仁_暴击率上限). Si su crítico base ya estuviera por encima,
## sobra entero.
func _critico_de_lider_que_sobra(jugador: Jugador) -> float:
	if critico_de_equipo <= 0.0:
		return 0.0
	var sobra := jugador.prob_critico + critico_de_equipo - _de_la_clase("虎杖悠仁_暴击率上限")
	return clampf(sobra, 0.0, critico_de_equipo)


# ---------------------------------------------------------------------------------------------
# Habilidades
# ---------------------------------------------------------------------------------------------

func usar_habilidad(duelo: Duelo, accion: int) -> bool:
	match accion:
		Duelo.Accion.HABILIDAD_1:
			return _golpe_derecho(duelo)
		Duelo.Accion.HABILIDAD_2:
			return _finta(duelo)
		Duelo.Accion.DEFINITIVA:
			return _definitiva(duelo)
	return false


## 右拳: % del ataque + el 技能1敌人已损失生命值比例 % de la vida que le falta al enemigo (antes del crítico y de la
## defensa); puede ser crítico; si acierta, 技能1获得能量 de energía (G3).
func _golpe_derecho(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	var enemigo := duelo.enemigo
	duelo.decir("你使用了【{技能名(1)}】！")
	var extra := (enemigo.vida_max - enemigo.vida) * _dato(&"技能1敌人已损失生命值比例") / 100.0
	var dano := duelo.atacar_enemigo(jugador.valores_habilidad[V_GOLPE_DERECHO], extra, true)
	if dano > 0.0:
		jugador.energia += _dato(&"技能1获得能量")
	return true


## 赝拳 (G4): gasta su energía y prepara el próximo golpe. Ya preparado no se usa (el aviso va antes que el de la energía,
## como el 专注 del 刺客); sin energía, tampoco. Ninguno de los dos gasta la acción.
func _finta(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	if finta_preparada:
		duelo.decir(">> 【{技能名(2)}】的效果还在（下次攻击一定暴击），先攻击!")
		return false
	var coste := jugador.valores_habilidad[V_COSTE_FINTA]
	if jugador.energia < coste:
		duelo.decir(">> 能量不足!（需要{上色(消耗能量, '能量')}点）", {"消耗能量": coste})
		return false
	jugador.energia -= coste
	finta_preparada = true
	duelo.decir("你使用了【{技能名(2)}】！下次攻击一定打中、一定暴击（只会触发进阶被动的回血）")
	return true


## 轮拳上阵 (G9, G10): la primera orden la activa (empiezan los 大招点击秒数 con el tiempo lento) y da el primer golpe; cada
## orden siguiente, otro al mismo enemigo. Que tenga la energía de un golpe ya lo miró el Duelo (definitiva_disponible()).
func _definitiva(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	if not definitiva_en_curso():
		enemigo_de_la_definitiva = duelo.enemigo
		golpes_de_la_definitiva = 0
		segundos_definitiva = _dato(&"大招点击秒数")
		duelo.decir("你使用了【{技能名(3)}】！时间变慢了，{持续秒数}秒内可以接着出拳（最多{最多次数}下）", {
			"持续秒数": Idioma.texto_valor(segundos_definitiva),
			"最多次数": roundi(_dato(&"大招最多次数")),
		})
	elif duelo.enemigo != enemigo_de_la_definitiva:
		return false
	golpes_de_la_definitiva += 1
	var maximo := roundi(_dato(&"大招最多次数"))
	duelo.decir("【{技能名(3)}】第{第几下}下！", {"第几下": golpes_de_la_definitiva})
	var dano := duelo.atacar_enemigo(jugador.valores_habilidad[V_DEFINITIVA], 0.0, true, golpes_de_la_definitiva == maximo)
	if dano > 0.0:
		jugador.energia -= coste_definitiva(jugador)
	# Si su enemigo cae, se acaba en el paso siguiente (_contar_la_definitiva()): hasta acabar la acción no se sabe si cae de
	# verdad (el jefe de una derrota de guion vuelve a 1 de vida en CombateATB._tras_accion()).
	if golpes_que_quedan(jugador) <= 0:
		_acabar_la_definitiva(duelo)
	return true


## La definitiva se acaba (con su aviso): el tiempo vuelve a su ritmo. Si se acaba sola (tiempo, su enemigo cae), quien la
## acaba pide además el enfriamiento.
func _acabar_la_definitiva(duelo: Duelo) -> void:
	duelo.decir(">> 【{技能名(3)}】结束了（打了{次数}下），时间恢复正常。", {"次数": golpes_de_la_definitiva})
	enemigo_de_la_definitiva = null
	golpes_de_la_definitiva = 0
	segundos_definitiva = 0.0


# ---------------------------------------------------------------------------------------------
# Pasivas
# ---------------------------------------------------------------------------------------------

## 虎杖悠仁真实伤害(): con la pasiva 1, un % de los golpes son daño verdadero (la tirada, en cada golpe, antes del acierto).
func golpe_verdadero(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	return jugador.pasiva_1_desbloqueada and duelo.azar.real(0.0, 100.0) < jugador.valores_habilidad[V_PASIVA_1]


## El 赝拳 preparado hace crítico seguro el golpe que va a dar, y se gasta.
func critico_seguro_del_golpe(_duelo: Duelo) -> bool:
	if not finta_preparada:
		return false
	finta_preparada = false
	_golpe_de_la_finta = true
	return true


## 虎杖悠仁暴击了() (desde 暴击判定以后()): tras cada golpe suyo que podía ser crítico, si lo fue, la pasiva avanzada:
## primero la curación y luego, salvo en el crítico del 赝拳 (que solo cura), lo demás.
func tras_decidir_critico(duelo: Duelo, fue_critico: bool) -> void:
	var de_la_finta := _golpe_de_la_finta
	_golpe_de_la_finta = false
	if not fue_critico:
		return
	_curar_por_el_critico(duelo)
	if not de_la_finta:
		_subir_el_critico(duelo)


## La curación de cada crítico: el 虎杖悠仁_暴击恢复 % de la vida que le falta, si llega a 0,5 (el original no la da si se
## enseñaría como 0) y sigue en pie.
func _curar_por_el_critico(duelo: Duelo) -> void:
	var jugador := duelo.jugador
	var puntos := (jugador.vida_maxima() - jugador.vida) * _de_la_clase("虎杖悠仁_暴击恢复") / 100.0
	if puntos >= 0.5 and jugador.vida > 0.0:
		_curar(duelo, puntos, Idioma.nombre_tres("进阶被动"))


## Lo demás de cada crítico: crítico base × 虎杖悠仁_暴击率倍率 (sin pasar de 虎杖悠仁_暴击率上限), daño crítico base +
## 虎杖悠仁_暴击伤害增加 (sin pasar de 虎杖悠仁_暴击伤害上限) y 虎杖悠仁_暴击能量 de energía. Va a los base: dura toda la
## partida. El aviso del original, por depuración.
func _subir_el_critico(duelo: Duelo) -> void:
	var jugador := duelo.jugador
	var critico_antes := jugador.prob_critico_base
	var dano_antes := jugador.dano_critico_base
	var tope := _de_la_clase("虎杖悠仁_暴击率上限")
	if jugador.prob_critico_base < tope:
		jugador.prob_critico_base = minf(tope, jugador.prob_critico_base * _de_la_clase("虎杖悠仁_暴击率倍率"))
	var tope_dano := _de_la_clase("虎杖悠仁_暴击伤害上限")
	if jugador.dano_critico_base < tope_dano:
		jugador.dano_critico_base = minf(tope_dano, jugador.dano_critico_base + _de_la_clase("虎杖悠仁_暴击伤害增加"))
	var energia := _de_la_clase("虎杖悠仁_暴击能量")
	jugador.energia += energia
	jugador.actualizar_stats_finales()
	duelo.depurar(">> 进阶被动：暴击率 {上色(数值文字(round(旧暴击率, 2)), '暴击率')} → {上色(数值文字(round(基础暴击率, 2)), '暴击率')}，暴击伤害 {上色(数值文字(旧暴击伤害), '暴击伤害')} → {上色(数值文字(基础暴击伤害), '暴击伤害')}，能量+{上色(虎杖悠仁_暴击能量, '能量')}", {
		"旧暴击率": critico_antes,
		"基础暴击率": jugador.prob_critico_base,
		"旧暴击伤害": dano_antes,
		"基础暴击伤害": jugador.dano_critico_base,
		"虎杖悠仁_暴击能量": energia,
	})


## 虎杖悠仁新的战斗(): al entrar en un combate nuevo, crítico base × 虎杖悠仁_新战斗暴击率倍率 (sin bajar de
## 虎杖悠仁_暴击率最低: cambio del usuario; el original no baja de su 虎杖悠仁_基础暴击率) y daño crítico base −
## 虎杖悠仁_新战斗暴击伤害减少 (sin bajar de 虎杖悠仁_基础暴击伤害); también el primero tras el 转职 (G7). Si cambia algo, el
## aviso del original, por depuración. Luego 清空战斗状态 pone los valores finales.
func al_empezar_el_combate(duelo: Duelo) -> void:
	var jugador := duelo.jugador
	var critico_antes := jugador.prob_critico_base
	var dano_antes := jugador.dano_critico_base
	jugador.prob_critico_base = maxf(_de_la_clase("虎杖悠仁_暴击率最低"), critico_antes * _de_la_clase("虎杖悠仁_新战斗暴击率倍率"))
	jugador.dano_critico_base = maxf(_de_la_clase("虎杖悠仁_基础暴击伤害"), dano_antes - _de_la_clase("虎杖悠仁_新战斗暴击伤害减少"))
	if critico_antes == jugador.prob_critico_base and dano_antes == jugador.dano_critico_base:
		return
	duelo.depurar(">> 进阶被动：新的战斗，暴击率 {上色(数值文字(round(旧暴击率, 2)), '暴击率')} → {上色(数值文字(round(基础暴击率, 2)), '暴击率')}，暴击伤害 {上色(数值文字(旧暴击伤害), '暴击伤害')} → {上色(数值文字(基础暴击伤害), '暴击伤害')}", {
		"旧暴击率": critico_antes,
		"基础暴击率": jugador.prob_critico_base,
		"旧暴击伤害": dano_antes,
		"基础暴击伤害": jugador.dano_critico_base,
	})


## Lo que cuenta segundos: el escudo (en la base; no tiene), la pasiva 2 y la definitiva en curso.
func avanzar_tiempo(duelo: Duelo, segundos: float) -> void:
	super(duelo, segundos)
	_contar_la_pasiva_2(duelo, segundos)
	_contar_la_definitiva(duelo, segundos)


## Pasiva 2 (G6): cada 被动2间隔秒数 de juego desde que empieza la batalla, el % de la vida máxima, si le falta vida.
func _contar_la_pasiva_2(duelo: Duelo, segundos: float) -> void:
	var jugador := duelo.jugador
	if not jugador.pasiva_2_desbloqueada:
		return
	segundos_pasiva_2 += segundos
	if segundos_pasiva_2 < _dato(&"被动2间隔秒数") - CombateATB.MARGEN:
		return
	segundos_pasiva_2 = 0.0
	if jugador.vida < jugador.vida_maxima():
		_curar(duelo, jugador.vida_maxima() * jugador.valores_habilidad[V_PASIVA_2] / 100.0,
				Idioma.nombre_tres(jugador.nombre_habilidad(Jugador.Ranura.PASIVA_2)))


## La definitiva en curso se acaba sola si ha caído su enemigo (por un golpe suyo o de otro: se mira en el paso siguiente) o
## se acaban sus segundos, y empieza su enfriamiento.
func _contar_la_definitiva(duelo: Duelo, segundos: float) -> void:
	if not definitiva_en_curso():
		return
	if enemigo_de_la_definitiva.vida > 0.0:
		segundos_definitiva = segundos_tras(segundos_definitiva, segundos)
		if segundos_definitiva > 0.0:
			return
	_acabar_la_definitiva(duelo)
	if duelo.gastar_la_accion.is_valid():
		duelo.gastar_la_accion.call()


## 恢复生命值点数(): `puntos` de vida con el bono de curación, sin pasar de la máxima. El aviso, solo por depuración (G8).
func _curar(duelo: Duelo, puntos: float, origen: Dictionary) -> void:
	var jugador := duelo.jugador
	var cura := minf(puntos * (1.0 + bono_curacion(jugador) / 100.0), jugador.vida_maxima() - jugador.vida)
	jugador.vida += cura
	duelo.depurar(">> {来源}恢复了{上色(round(恢复量), '生命')}点生命值！", {"来源": origen, "恢复量": cura})


# ---------------------------------------------------------------------------------------------
# Efecto de líder y estado
# ---------------------------------------------------------------------------------------------

## Efecto de líder (DISENO_ATB.md y respuesta G11): por cada compañero caído de este combate, él gana
## 每倒下一个队友暴击率 de crítico.
func critico_del_propio_lider(_jugador: Jugador, companeros: Array[Jugador]) -> float:
	return _caidos(companeros) * dato_de_lider(Jugador.CLASE_GAGAGUGU, "每倒下一个队友暴击率")


## Y 每倒下一个队友暴击伤害 de daño crítico.
func dano_critico_del_propio_lider(_jugador: Jugador, companeros: Array[Jugador]) -> float:
	return _caidos(companeros) * dato_de_lider(Jugador.CLASE_GAGAGUGU, "每倒下一个队友暴击伤害")


static func _caidos(companeros: Array[Jugador]) -> int:
	var cuantos := 0
	for companero in companeros:
		if companero.vida <= 0.0:
			cuantos += 1
	return cuantos


## Su estado: el 赝拳 preparado y la definitiva en curso.
func textos_estado(duelo: Duelo) -> Array[Dictionary]:
	var textos: Array[Dictionary] = []
	if finta_preparada:
		textos.append(Idioma.formatear("{技能名(2)}:下次攻击一定暴击", duelo.entorno_texto()))
	if definitiva_en_curso():
		textos.append(Idioma.formatear("{技能名(3)}:还能打{剩余次数}下(还剩{剩余秒数}秒)", duelo.entorno_texto({
			"剩余次数": golpes_que_quedan(duelo.jugador),
			"剩余秒数": TextoEstado.segundos_que_quedan(segundos_definitiva),
		})))
	return textos


static func _dato(clave: StringName) -> float:
	return dato_de_tiempo_real(Jugador.CLASE_GAGAGUGU, clave)


static func _de_la_clase(clave: String) -> float:
	return Datos.num(Datos.S_CLASES, clave)

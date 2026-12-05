class_name EscuderoDeEspinas
extends ClaseJugador
## 荆棘盾兵, la avanzada «de espinas» del Tanque (se llega con el 转职: Jugador.evolucionar()). Un
## escudo que estalla y espinas que devuelven los golpes:
##   · Habilidad 1 (玻璃脆盾): la del Tanque (Tanque.ganar_escudo()) con sus números y
##     荆棘盾兵_技能1消耗能量. Cuando un golpe le rompe el escudo, estalla (荆棘盾兵护盾被打没()): le
##     hace al enemigo un % de la defensa de combate (荆棘盾兵破盾伤害()), que la defensa de este reduce.
##   · Habilidad 2 (昂首挺胸): defensa +% por capa, hasta 荆棘盾兵_技能2最多层数 capas, durante los
##     荆棘盾兵_技能2持续 turnos siguientes del enemigo (usarla otra vez empieza la cuenta de nuevo).
##     No gasta energía y nunca se rechaza.
##   · Definitiva (自爆盾): pega escudo × % + defensa × %. Si acierta gasta toda la energía y, si tenía
##     escudo, también el escudo, que estalla. Sin escudo también se puede lanzar.
##   · Pasiva 1 (应激): si un golpe le quita más de 荆棘盾兵_被动1触发线 % de la vida que tenía, gana
##     un % del escudo de la habilidad 1 (sin pasar del tope de esta) y no vuelve a saltar hasta que
##     pasen 荆棘盾兵_被动1冷却回合 turnos (el del golpe cuenta: los que esperan son los del enemigo).
##   · Pasiva 2 (刺玫瑰): devuelve un % de cada golpe como daño verdadero.
##   · Pasiva avanzada (siempre activa: se tiene desde el 转职): los stats del 转职 y, si un golpe le
##     quita más de 荆棘盾兵_进阶触发线 % de la vida que tenía, contraataca con 荆棘盾兵_进阶伤害比例 %
##     del estallido de la habilidad 1 (sin enfriamiento).
## «Golpe» = ClaseJugador.DanoRecibido.dano_sufrido() (lo que para el escudo cuenta 护盾挡住算几成 %).
## El daño que no es un golpe suyo (estallido, espinas, contraataque) va por
## Duelo.dano_extra_al_enemigo() (玩家额外伤害()): no falla y no es crítico.
##
## Atado a los turnos: la duración de la habilidad 2 y el enfriamiento de la pasiva 1 (los dos cuentan
## turnos del enemigo, en fin_de_turno()) y la revisión de la IA de nivel 5 antes de cada turno suyo
## (contramedida_al_revisar()). Lo demás solo depende de cada golpe.
## En tiempo real (descripciones_habilidades.json; números en 技能 de datos_atb.json) cuentan segundos, en
## avanzar_tiempo(): la habilidad 2 dura 技能2持续秒数 (usarla otra vez vuelve a empezar la cuenta), la
## pasiva 1 se enfría 被动1冷却秒数 y el escudo dura 护盾持续秒数 desde la última vez que gana escudo
## (también el de la pasiva 1). La IA decide justo antes de cada acción del enemigo, y entonces revisa.
## Y el escudo, se rompa como se rompa, estalla contra todos los enemigos del área de 破盾范围 × 破盾范围
## casillas alrededor de él; si se acaba por tiempo, al 护盾到时伤害比例 % (respuesta del 2026-11-21). El
## contraataque de la pasiva avanzada sigue yendo solo al enemigo que pegó.

# Posiciones de Jugador.valores_habilidad para el 荆棘盾兵 (技能位置_荆棘盾兵 = [0, 1, 1, 1, 2, 3, 3, 4, 5]).
const V_BASICO := 0  ## % del ataque básico
const V_ESCUDO := 1  ## Habilidad 1: escudo que da, en % de la defensa
const V_ESCUDO_TOPE := 2  ## Habilidad 1: tope del escudo, en % de la defensa
const V_ESTALLIDO := 3  ## Habilidad 1: lo que hace el escudo al estallar, en % de la defensa
const V_DEFENSA_CAPA := 4  ## Habilidad 2: defensa que suma cada capa, en %
const V_DEFINITIVA_ESCUDO := 5  ## Definitiva: % del escudo que pega
const V_DEFINITIVA_DEFENSA := 6  ## Definitiva: % de la defensa que pega
const V_PASIVA_1 := 7  ## Pasiva 1: escudo que da, en % del que da la habilidad 1
const V_PASIVA_2 := 8  ## Pasiva 2: % del golpe que devuelve

## Frase con la que la IA de nivel 5 explica su contramedida contra el 荆棘盾兵 (rama 荆棘盾兵 de
## 对策检查()). El original la escribe a mano en cada idioma (no pasa por 文(), así que no está en
## textos.json). Es un aviso de depuración: el jugador no lo ve.
const FRASE_ESPINAS := {
	"zh": "{敌人名字}怕被荆棘扎到，出手很小心……",
	"es": "{敌人名字文字()} tiene miedo de las espinas y ataca con cuidado...",
	"en": "{敌人名字文字()} is afraid of the thorns and attacks carefully...",
}

var capas_habilidad_2: int = 0  ## 荆棘盾兵_技能2层数
## 荆棘盾兵_技能2剩余回合: turnos del enemigo que le quedan a la habilidad 2 (0 = no está puesta).
var turnos_habilidad_2: int = 0
## 荆棘盾兵_被动1冷却: turnos del enemigo que faltan para que la pasiva 1 pueda volver a saltar (0 = puede).
var enfriamiento_pasiva_1: int = 0
## Lo mismo en tiempo real, en segundos (0 = no está puesta / puede saltar):
var segundos_habilidad_2: float = 0.0
var segundos_pasiva_1: float = 0.0


func limpiar_estado() -> void:
	capas_habilidad_2 = 0
	turnos_habilidad_2 = 0
	enfriamiento_pasiva_1 = 0
	segundos_habilidad_2 = 0.0
	segundos_pasiva_1 = 0.0


## Si la habilidad 2 está puesta (por turnos o en tiempo real).
func habilidad_2_puesta() -> bool:
	return turnos_habilidad_2 > 0 or segundos_habilidad_2 > 0.0


## Si la pasiva 1 puede saltar (no se está enfriando, ni por turnos ni en tiempo real).
func pasiva_1_lista() -> bool:
	return enfriamiento_pasiva_1 == 0 and segundos_pasiva_1 <= 0.0


## Tiempo real: el escudo dura 护盾持续秒数 (15 s).
func duracion_escudo() -> float:
	return dato_de_tiempo_real(Jugador.CLASE_ESCUDERO_ESPINAS, "护盾持续秒数")


## Efecto de líder (DISENO_ATB.md y respuesta L2 del 2026-11-21): el odio base de cada compañero baja el
## 嘲讽降低 % (20), y con él su tope y su mínimo.
func odio_para_companeros(_jugador: Jugador) -> float:
	return -dato_de_lider(Jugador.CLASE_ESCUDERO_ESPINAS, "嘲讽降低")


## Rama 荆棘盾兵 de 计算防御力(): con la habilidad 2 puesta, defensa × (1 + capas × %). (Lo que le dé el
## líder en un combate en equipo se suma después, en defensa_en_combate(): el % no lo multiplica.)
func defensa_de_la_clase(jugador: Jugador) -> float:
	var defensa := jugador.defensa
	if habilidad_2_puesta():
		defensa = defensa * (1.0 + capas_habilidad_2 * jugador.valores_habilidad[V_DEFENSA_CAPA] / 100.0)
	return defensa


## 荆棘盾兵破盾伤害(): lo que hace el escudo al estallar = defensa de combate × %.
func dano_de_estallido(jugador: Jugador) -> float:
	return defensa_en_combate(jugador) * jugador.valores_habilidad[V_ESTALLIDO] / 100.0


## Contra un enemigo van el básico y la definitiva (自爆盾); lo demás es sobre sí mismo.
func accion_con_objetivo(accion: int) -> bool:
	return accion == Duelo.Accion.BASICO or accion == Duelo.Accion.DEFINITIVA


func usar_habilidad(duelo: Duelo, accion: int) -> bool:
	match accion:
		Duelo.Accion.HABILIDAD_1:
			return _escudo_de_cristal(duelo)
		Duelo.Accion.HABILIDAD_2:
			return _frente_en_alto(duelo)
		Duelo.Accion.DEFINITIVA:
			return _escudo_explosivo(duelo)
	return false


## 荆棘盾兵技能1(): la habilidad 1 del Tanque con sus números. Que el escudo estalle al romperse va
## en al_recibir_dano().
func _escudo_de_cristal(duelo: Duelo) -> bool:
	var valores := duelo.jugador.valores_habilidad
	return Tanque.ganar_escudo(duelo, valores[V_ESCUDO], valores[V_ESCUDO_TOPE], Datos.num(Datos.S_CLASES, "荆棘盾兵_技能1消耗能量"))


## 荆棘盾兵技能2(): una capa más (si no está en el tope) y la cuenta de turnos (en tiempo real, de
## segundos) empieza de nuevo.
func _frente_en_alto(duelo: Duelo) -> bool:
	if capas_habilidad_2 < Datos.entero(Datos.S_CLASES, "荆棘盾兵_技能2最多层数"):
		capas_habilidad_2 += 1
	if duelo.en_tiempo_real():
		segundos_habilidad_2 = dato_de_tiempo_real(Jugador.CLASE_ESCUDERO_ESPINAS, "技能2持续秒数")
		duelo.decir("你使用了【{技能名(2)}】！防御力+{上色(数值文字(荆棘盾兵_技能2层数 * 当前技能等级[4]), '防御')}%（{荆棘盾兵_技能2层数}/{荆棘盾兵_技能2最多层数}层，接下来{持续秒数}秒有效）",
				_entorno_habilidad_2(duelo.jugador))
		return true
	turnos_habilidad_2 = Datos.entero(Datos.S_CLASES, "荆棘盾兵_技能2持续")
	duelo.decir("你使用了【{技能名(2)}】！防御力+{上色(数值文字(荆棘盾兵_技能2层数 * 当前技能等级[4]), '防御')}%（{荆棘盾兵_技能2层数}/{荆棘盾兵_技能2最多层数}层，接下来敌人的{荆棘盾兵_技能2持续}个回合有效）",
			_entorno_habilidad_2(duelo.jugador))
	return true


## 荆棘盾兵大招(): pega escudo × % + defensa × %. Como las demás definitivas, solo si acierta gasta lo
## que usa: toda la energía y, si tenía escudo, el escudo, que entonces estalla. Que haya energía ya
## lo comprobó el Duelo.
func _escudo_explosivo(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	duelo.decir("你使用了【{技能名(3)}】！")
	var escudo := jugador.escudo
	var dano_base := escudo * jugador.valores_habilidad[V_DEFINITIVA_ESCUDO] / 100.0 \
			+ defensa_en_combate(jugador) * jugador.valores_habilidad[V_DEFINITIVA_DEFENSA] / 100.0
	var dano := duelo.atacar_enemigo(0.0, dano_base)
	if dano > 0.0:
		jugador.energia = 0.0
		if escudo > 0.0:
			jugador.escudo = 0.0
			duelo.decir(">> 用掉了{上色(round(护盾), '护盾')}点护盾。", {"护盾": escudo})
			_estallar(duelo)
	else:
		duelo.decir(">> 没打中，护盾、能量都还在。")
	return true


## 荆棘盾兵护盾被打没(): el escudo estalla (roto por un golpe o gastado por la definitiva) y le hace al
## enemigo dano_de_estallido() × `factor`, que su defensa reduce. En tiempo real, a cada enemigo del área
## alrededor de él. (Un factor y no un %: × 1,0 deja el número tal cual, como en el original.)
func _estallar(duelo: Duelo, factor: float = 1.0) -> void:
	duelo.decir(">> 护盾碎了！碎片扎向了敌人！")
	var dano := dano_de_estallido(duelo.jugador) * factor
	for con_uno in _duelos_del_estallido(duelo):
		con_uno.dano_extra_al_enemigo(dano, false, Idioma.formatear("{技能名(1)}·护盾碎了", con_uno.entorno_texto()))


## A quién le hace daño el estallido: por turnos, al enemigo del duelo (el único); en tiempo real, a los del
## área de 破盾范围 × 破盾范围 casillas alrededor de él.
func _duelos_del_estallido(duelo: Duelo) -> Array[Duelo]:
	if not duelo.en_tiempo_real():
		var solo_el_suyo: Array[Duelo] = [duelo]
		return solo_el_suyo
	return duelo.duelos_alrededor(roundi(dato_de_tiempo_real(Jugador.CLASE_ESCUDERO_ESPINAS, "破盾范围")))


## Tiempo real: el escudo se ha acabado por tiempo y estalla igual, al 护盾到时伤害比例 % (la mitad), contra los
## enemigos del área. Si no hay ninguno, no hay nada que decir.
func al_acabarse_el_escudo(duelo: Duelo, _perdido: float) -> void:
	if _duelos_del_estallido(duelo).is_empty():
		return
	_estallar(duelo, dato_de_tiempo_real(Jugador.CLASE_ESCUDERO_ESPINAS, "护盾到时伤害比例") / 100.0)


## Rama 荆棘盾兵 de 坦克系受伤以后(), en el orden del original: si el golpe le rompió el escudo, este
## estalla; la pasiva 2 devuelve su %; la pasiva 1 (si no se está enfriando) da escudo si el golpe pasa
## de su línea; y la pasiva avanzada contraataca si pasa de la suya. Las líneas son % de la vida que
## tenía antes del golpe. Nada de esto se gasta al recibir daño: si el golpe lo mata, no pasa nada.
func al_recibir_dano(duelo: Duelo, golpe: ClaseJugador.DanoRecibido) -> void:
	var jugador := duelo.jugador
	if jugador.vida <= 0.0:
		return
	var sufrido := golpe.dano_sufrido()
	if golpe.escudo_roto:
		_estallar(duelo)
	if jugador.pasiva_2_desbloqueada:
		duelo.dano_extra_al_enemigo(sufrido * jugador.valores_habilidad[V_PASIVA_2] / 100.0, true,
				Idioma.formatear("{技能名(5)}·回敬", duelo.entorno_texto()))
	if jugador.pasiva_1_desbloqueada and pasiva_1_lista() \
			and sufrido > golpe.vida_antes * Datos.num(Datos.S_CLASES, "荆棘盾兵_被动1触发线") / 100.0:
		_reaccion_al_estres(duelo)
	if sufrido > golpe.vida_antes * Datos.num(Datos.S_CLASES, "荆棘盾兵_进阶触发线") / 100.0:
		duelo.dano_extra_al_enemigo(dano_de_estallido(jugador) * Datos.num(Datos.S_CLASES, "荆棘盾兵_进阶伤害比例") / 100.0,
				false, Idioma.formatear("进阶被动·反击"))


## La pasiva 1 al saltar: un % del escudo de la habilidad 1, sin pasar del tope de esta. Si el escudo
## ya está en el tope no gana nada, y entonces tampoco se enfría.
func _reaccion_al_estres(duelo: Duelo) -> void:
	var jugador := duelo.jugador
	var valores := jugador.valores_habilidad
	var defensa := defensa_en_combate(jugador)
	var tope := defensa * valores[V_ESCUDO_TOPE] / 100.0
	var ganado := maxf(0.0, minf(defensa * valores[V_ESCUDO] / 100.0 * valores[V_PASIVA_1] / 100.0, tope - jugador.escudo))
	if ganado <= 0.0:
		return
	jugador.escudo += ganado
	escudo_ganado(duelo)
	if duelo.en_tiempo_real():
		segundos_pasiva_1 = dato_de_tiempo_real(Jugador.CLASE_ESCUDERO_ESPINAS, "被动1冷却秒数")
	else:
		enfriamiento_pasiva_1 = Datos.entero(Datos.S_CLASES, "荆棘盾兵_被动1冷却回合")
	duelo.decir(">> {技能名(4)}：这一下太痛了！获得了{上色(round(获得), '护盾')}点护盾（护盾: {上色(round(当前护盾), '护盾')}/{上色(round(护盾上限), '护盾')}）", {
		"获得": ganado,
		"当前护盾": jugador.escudo,
		"护盾上限": tope,
	})


## Rama 荆棘盾兵 de 回合结束(): la habilidad 2 y el enfriamiento de la pasiva 1 cuentan los turnos del
## enemigo. Cuando se acaba la habilidad 2, se pierden sus capas.
func fin_de_turno(duelo: Duelo, quien: StringName) -> void:
	if quien != Combate.ENEMIGO:
		return
	if turnos_habilidad_2 > 0:
		turnos_habilidad_2 -= 1
		if turnos_habilidad_2 == 0:
			capas_habilidad_2 = 0
			duelo.decir(">> 【{技能名(2)}】的防御力加成结束了。")
	if enfriamiento_pasiva_1 > 0:
		enfriamiento_pasiva_1 -= 1


## Tiempo real: el escudo (en la base), la habilidad 2 (al acabarse se pierden sus capas, como por turnos)
## y el enfriamiento de la pasiva 1, en segundos.
func avanzar_tiempo(duelo: Duelo, segundos: float) -> void:
	super(duelo, segundos)
	if segundos_habilidad_2 > 0.0:
		segundos_habilidad_2 = segundos_tras(segundos_habilidad_2, segundos)
		if segundos_habilidad_2 == 0.0:
			capas_habilidad_2 = 0
			duelo.decir(">> 【{技能名(2)}】的防御力加成结束了。")
	if segundos_pasiva_1 > 0.0:
		segundos_pasiva_1 = segundos_tras(segundos_pasiva_1, segundos)


func textos_estado(duelo: Duelo) -> Array[Dictionary]:
	var jugador := duelo.jugador
	var textos: Array[Dictionary] = []
	if segundos_habilidad_2 > 0.0:
		var entorno := _entorno_habilidad_2(jugador)
		entorno["剩余秒数"] = TextoEstado.segundos_que_quedan(segundos_habilidad_2)
		textos.append(Idioma.formatear("{技能名(2)}:防御力+{上色(数值文字(荆棘盾兵_技能2层数 * 当前技能等级[4]), '防御')}%({荆棘盾兵_技能2层数}层,还剩{剩余秒数}秒)",
				duelo.entorno_texto(entorno)))
	elif turnos_habilidad_2 > 0:
		var entorno := _entorno_habilidad_2(jugador)
		entorno["荆棘盾兵_技能2剩余回合"] = turnos_habilidad_2
		textos.append(Idioma.formatear("{技能名(2)}:防御力+{上色(数值文字(荆棘盾兵_技能2层数 * 当前技能等级[4]), '防御')}%({荆棘盾兵_技能2层数}层,还剩{荆棘盾兵_技能2剩余回合}回合)",
				duelo.entorno_texto(entorno)))
	if jugador.pasiva_1_desbloqueada and segundos_pasiva_1 > 0.0:
		textos.append(Idioma.formatear("【{技能名(4)}】冷却中(还剩{剩余秒数}秒)",
				duelo.entorno_texto({"剩余秒数": TextoEstado.segundos_que_quedan(segundos_pasiva_1)})))
	elif jugador.pasiva_1_desbloqueada and enfriamiento_pasiva_1 > 0:
		textos.append(Idioma.formatear("【{技能名(4)}】冷却中(还剩{荆棘盾兵_被动1冷却}回合)",
				duelo.entorno_texto({"荆棘盾兵_被动1冷却": enfriamiento_pasiva_1})))
	return textos


func _entorno_habilidad_2(jugador: Jugador) -> Dictionary:
	return {
		"荆棘盾兵_技能2层数 * 当前技能等级[4]": capas_habilidad_2 * jugador.valores_habilidad[V_DEFENSA_CAPA],
		"荆棘盾兵_技能2层数": capas_habilidad_2,
		"荆棘盾兵_技能2最多层数": Datos.entero(Datos.S_CLASES, "荆棘盾兵_技能2最多层数"),
		"荆棘盾兵_技能2持续": Datos.entero(Datos.S_CLASES, "荆棘盾兵_技能2持续"),
		"持续秒数": Idioma.texto_valor(dato_de_tiempo_real(Jugador.CLASE_ESCUDERO_ESPINAS, "技能2持续秒数")),
	}


# ---------------------------------------------------------------------------------------------
# Lo que sabe de él la IA de nivel 5
# ---------------------------------------------------------------------------------------------

## Rama 荆棘盾兵 de 玩家最强一击(): además del básico, la definitiva si está disponible y, si tiene
## escudo, el estallido que la sigue.
func golpes_previstos(ia: IAEnemigo) -> Array[float]:
	var jugador := ia.jugador
	var golpes := super(ia)
	if definitiva_disponible(ia.duelo):
		var definitiva := ia.dano_de_golpe_del_jugador(jugador.escudo * jugador.valores_habilidad[V_DEFINITIVA_ESCUDO] / 100.0
				+ defensa_en_combate(jugador) * jugador.valores_habilidad[V_DEFINITIVA_DEFENSA] / 100.0)
		if jugador.escudo > 0.0:
			definitiva += _dano_extra_previsto(ia, dano_de_estallido(jugador))
		golpes.append(definitiva)
	return golpes


## Rama 荆棘盾兵 de 对策检查(): si lo que pensaba usar haría saltar las espinas, lo compara con el
## ataque más doloroso que no las hace saltar (ataque_sin_espinas()): si este hace de media más que
## lo pensado menos lo que costarían las espinas (coste_de_espinas()), cambia. Por la habilidad 2 no
## espera: no gasta energía y se puede volver a usar cuando quiera.
func contramedida_al_revisar(ia: IAEnemigo, casilla: Enemigo.Casilla, _amenaza: float) -> IAEnemigo.Contramedida:
	var habilidad := ia.enemigo.habilidad_de(casilla)
	if not provoca_espinas(ia, habilidad):
		return null
	var valor_pensado := ia.dano_esperado(habilidad, true) - coste_de_espinas(ia, habilidad)
	var nueva: Enemigo.Casilla = casilla
	var segura := ataque_sin_espinas(ia)
	if segura != IAEnemigo.NINGUNA and ia.dano_esperado(ia.enemigo.habilidad_de(segura as Enemigo.Casilla), true) > valor_pensado:
		nueva = segura as Enemigo.Casilla
	var explicacion := Idioma.formatear_tres(FRASE_ESPINAS["zh"], FRASE_ESPINAS["es"], FRASE_ESPINAS["en"],
			ia.duelo.entorno_texto())
	return IAEnemigo.Contramedida.new(nueva, explicacion)


## 荆棘反击代价(): si esta habilidad del enemigo, al acertar, haría saltar la pasiva 1 (escudo) o el
## contraataque de la pasiva avanzada, lo que eso le costaría de media: el daño del contraataque más
## el escudo que ganaría el jugador, por la probabilidad de acertar. 0 si no pega o si mataría al
## jugador. Mira lo mismo que al_recibir_dano() (el golpe con lo parado por el escudo a la mitad;
## las líneas, en % de la vida de ahora).
func coste_de_espinas(ia: IAEnemigo, habilidad: String) -> float:
	var dano := ia.dano_al_jugador(habilidad)
	if dano <= 0.0:
		return 0.0
	var jugador := ia.jugador
	var parado := minf(jugador.escudo, dano)
	var a_la_vida := dano - parado
	if a_la_vida >= jugador.vida:
		return 0.0
	var sufrido := a_la_vida + parado * Datos.num(Datos.S_CLASES, "护盾挡住算几成") / 100.0
	var coste := 0.0
	if sufrido > jugador.vida * Datos.num(Datos.S_CLASES, "荆棘盾兵_进阶触发线") / 100.0:
		coste += _dano_extra_previsto(ia, dano_de_estallido(jugador) * Datos.num(Datos.S_CLASES, "荆棘盾兵_进阶伤害比例") / 100.0)
	if jugador.pasiva_1_desbloqueada and pasiva_1_lista() \
			and sufrido > jugador.vida * Datos.num(Datos.S_CLASES, "荆棘盾兵_被动1触发线") / 100.0:
		var valores := jugador.valores_habilidad
		var defensa := defensa_en_combate(jugador)
		var tope := defensa * valores[V_ESCUDO_TOPE] / 100.0
		coste += maxf(0.0, minf(defensa * valores[V_ESCUDO] / 100.0 * valores[V_PASIVA_1] / 100.0, tope - (jugador.escudo - parado)))
	return coste * ia.prob_acierto(habilidad)


## 会被荆棘反击(): esta habilidad haría saltar la pasiva 1 o el contraataque.
func provoca_espinas(ia: IAEnemigo, habilidad: String) -> bool:
	return coste_de_espinas(ia, habilidad) > 0.0


## 不会被荆棘反击的最痛攻击(): de los ataques que puede usar y que no harían saltar las espinas (ni
## 自爆 ni 俱焚), la casilla que más duele de media. IAEnemigo.NINGUNA si no hay ninguno. (En el
## original recibe la amenaza del jugador, pero no la usa.)
func ataque_sin_espinas(ia: IAEnemigo) -> int:
	var mejor := IAEnemigo.NINGUNA
	var mayor_dano := 0.0
	for casilla in IAEnemigo.CASILLAS:
		var habilidad := ia.enemigo.habilidad_de(casilla)
		if not ia.enemigo.puede_usar(habilidad) or habilidad == HabilidadesEnemigo.AUTODESTRUCCION \
				or habilidad == HabilidadesEnemigo.ARDER_JUNTOS or not ia.es_ataque(habilidad) or provoca_espinas(ia, habilidad):
			continue
		var dano := ia.dano_esperado(habilidad, true)
		if dano > mayor_dano:
			mejor = casilla
			mayor_dano = dano
	return mejor


## Daño de 玩家额外伤害() tal como lo calcula la IA: la defensa del enemigo lo reduce y no le suman los
## bonos de daño hecho (las reducciones sí le restan; lo que el enemigo recibe de más, el 悬赏 del 商人, sí le suma).
func _dano_extra_previsto(ia: IAEnemigo, dano_base: float) -> float:
	return dano_base * Formulas.resto_tras_defensa(ia.enemigo.defensa_en_combate()) \
			* Formulas.factor_bono_reduccion(ia.duelo.bono_del_enemigo(), ia.duelo.reduccion_dano_hecho())

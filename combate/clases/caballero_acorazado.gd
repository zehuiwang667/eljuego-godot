class_name CaballeroAcorazado
extends ClaseJugador
## 重装骑士, la avanzada «de las dos formas» del Guerrero (se llega con el 转职: Jugador.evolucionar(), con los stats fijos
## de 转职固定数值 de datos_atb.json). Cada forma cambia su ataque, su defensa, su velocidad y su odio, y lo que hacen sus
## tres habilidades y cómo se llaman (forma()):
##   · 防御形态, con la que empieza cada combate (清空战斗状态):
##       · Habilidad 1 (举盾): escudo = un % de la defensa de combate, sin pasar de un tope (otro %); gasta
##         重装骑士_技能1消耗能量. Es la del 坦克 (Tanque.ganar_escudo()). No falla.
##       · Habilidad 2 (转守为攻): el próximo golpe que le haga daño le quita un %; tras él, si sigue en pie, pasa a
##         攻击形态. Sin coste; no se puede volver a usar mientras está preparada.
##       · Definitiva (不倒城墙): recibe un % menos de daño durante un tiempo; cambiar de forma la acaba. Toda la energía.
##   · 攻击形态:
##       · Habilidad 1 (大力打击): golpe de ataque × %; necesita 重装骑士_技能1消耗能量 y solo la gasta si acierta.
##       · Habilidad 2 (转攻为守): golpe de ataque × %; si acierta, pasa a 防御形态. Sin coste.
##       · Definitiva (全力打击): golpe de ataque × %; si acierta, la energía a 0.
##   · Pasiva 1 (专一): al cambiar de forma, +% del stat de la forma nueva (defensa en 防御形态, ataque en 攻击形态) durante
##     un tiempo, sumado al % de la forma (重装骑士形态加成()).
##   · Pasiva 2 (快充): el básico que acierta da energía de más.
##   · Pasiva avanzada: las dos formas (ataque, defensa, velocidad y odio, en %) y los stats del 转职.
##
## SOLO EN TIEMPO REAL (respuestas del usuario del 2026-12-01, DISENO_ATB.md «重装骑士 en tiempo real»; números en 技能,
## 队长效果 y 转职固定数值 de datos_atb.json): sus cuentas son de segundos. Lo que cambia respecto a eljuego.py:
##   · el escudo dura 护盾持续秒数 (cualquier escudo que gane vuelve a empezar la cuenta) y cambiar de forma no lo quita;
##   · 转守为攻 vale 技能2持续秒数 (lo gasta el primer daño de cualquier enemigo; si no llega, se pierde sin cambiar de
##     forma); 不倒城墙 dura 大招持续秒数; 专一, 被动1持续秒数 desde el cambio de forma (en eljuego.py, turnos);
##   · las formas: la defensa de 防御形态 (防御形态防御力, el PDF) y el ataque de 攻击形态 (攻击形态攻击力, el usuario), y la
##     velocidad y el odio de cada forma (el PDF); los otros dos % siguen siendo los de datos_juego.json;
##   · los stats del 转职, fijos.
## Efecto de líder: en 防御形态, sus compañeros en pie hacen un % más de daño; en 攻击形态, reciben un % menos. Cambia en el
## acto al cambiar de forma (avisa con Jugador.stats_cambiados).
## La IA de nivel 5 no sabe nada propio de él (respuesta del usuario del 2026-12-01: irá con la IA nueva de la fase 11): la
## base cuenta solo su básico, que es lo que hace el original en 防御形态. Las reglas del original para esa IA están
## apuntadas en MIGRACION.md.

## Las dos formas (las claves de 技能名字表 y lo que vale 重装骑士形态 en el original).
const FORMA_DEFENSA := "防御形态"
const FORMA_ATAQUE := "攻击形态"

# Posiciones de Jugador.valores_habilidad para el 重装骑士 (技能位置_重装骑士 = [0, 1, 1, 2, 3, 1, 2, 3, 4, 5]).
const V_BASICO := 0  ## % del ataque básico
const V_ESCUDO := 1  ## 举盾: escudo que da, en % de la defensa
const V_ESCUDO_TOPE := 2  ## 举盾: tope del escudo, en % de la defensa
const V_REDUCCION_HABILIDAD_2 := 3  ## 转守为攻: % menos del golpe siguiente
const V_REDUCCION_DEFINITIVA := 4  ## 不倒城墙: % menos de daño recibido
const V_GOLPE_HABILIDAD_1 := 5  ## 大力打击: % del ataque
const V_GOLPE_HABILIDAD_2 := 6  ## 转攻为守: % del ataque
const V_GOLPE_DEFINITIVA := 7  ## 全力打击: % del ataque
const V_PASIVA_1 := 8  ## 专一: % de más del stat de la forma nueva
const V_PASIVA_2 := 9  ## 快充: energía de más del básico

## 重装骑士形态
var forma_actual: String = FORMA_DEFENSA
## 重装骑士_下次受伤减免: % que quita 转守为攻 al próximo golpe que le haga daño (0 = no está preparada).
var reduccion_proximo_golpe: float = 0.0
## Lo que le queda a 转守为攻 preparada, en segundos.
var segundos_habilidad_2: float = 0.0
## 重装骑士_大招减免: % que quita 不倒城墙 mientras dura (0 = no está).
var reduccion_definitiva: float = 0.0
## Lo que le queda a 不倒城墙, en segundos (en eljuego.py, 重装骑士_大招剩余回合).
var segundos_definitiva: float = 0.0
## Lo que le queda a 专一, en segundos (en eljuego.py, 重装骑士_被动1剩余, en turnos).
var segundos_pasiva_1: float = 0.0


## Rama 重装骑士 de 清空战斗状态(): «重装骑士从防御形态开始».
func limpiar_estado() -> void:
	forma_actual = FORMA_DEFENSA
	reduccion_proximo_golpe = 0.0
	segundos_habilidad_2 = 0.0
	reduccion_definitiva = 0.0
	segundos_definitiva = 0.0
	segundos_pasiva_1 = 0.0


func forma() -> String:
	return forma_actual


func en_defensa() -> bool:
	return forma_actual == FORMA_DEFENSA


## Si 专一 sigue dando su % (desde el último cambio de forma).
func pasiva_1_activa() -> bool:
	return segundos_pasiva_1 > 0.0


## Si 不倒城墙 sigue quitando daño.
func definitiva_activa() -> bool:
	return segundos_definitiva > 0.0


# ---------------------------------------------------------------------------------------------
# Números de combate
# ---------------------------------------------------------------------------------------------

## 重装骑士形态加成(属性): en cuánto cambia (en %) su ataque (`del_ataque`) o su defensa con la forma de ahora y, mientras
## dura 专一, el stat de esa forma (la defensa en 防御形态, el ataque en 攻击形态).
func porcentaje_de_la_forma(jugador: Jugador, del_ataque: bool) -> float:
	var porcentaje: float
	var sube_con_la_pasiva_1: bool
	if en_defensa():
		porcentaje = Datos.num(Datos.S_CLASES, "重装骑士_防御形态_攻击力") if del_ataque else _dato(&"防御形态防御力")
		sube_con_la_pasiva_1 = not del_ataque
	else:
		porcentaje = _dato(&"攻击形态攻击力") if del_ataque else Datos.num(Datos.S_CLASES, "重装骑士_攻击形态_防御力")
		sube_con_la_pasiva_1 = del_ataque
	if sube_con_la_pasiva_1 and pasiva_1_activa():
		porcentaje += jugador.valores_habilidad[V_PASIVA_1]
	return porcentaje


## Rama 重装骑士 de 战斗攻击力(): el ataque × (1 + el % de la forma), como en eljuego.py (sobre todo el ataque; respuesta
## del usuario del 2026-12-01).
func ataque_de_la_clase(jugador: Jugador) -> float:
	return jugador.ataque * (1.0 + porcentaje_de_la_forma(jugador, true) / 100.0)


## Rama 重装骑士 de 计算防御力(): la defensa × (1 + el % de la forma).
func defensa_de_la_clase(jugador: Jugador) -> float:
	return jugador.defensa * (1.0 + porcentaje_de_la_forma(jugador, false) / 100.0)


## La velocidad de la forma (el PDF): la de la tabla × (1 + 防御形态速度 o 攻击形态速度 %).
func velocidad_de_la_clase(_jugador: Jugador, base: float) -> float:
	return base * (1.0 + _dato_de_la_forma("速度") / 100.0)


## El odio base de la forma (el PDF): el de la tabla × (1 + 防御形态嘲讽值 o 攻击形态嘲讽值 %).
func odio_de_la_clase(_jugador: Jugador, base: float) -> float:
	return base * (1.0 + _dato_de_la_forma("嘲讽值") / 100.0)


## Rama 重装骑士 de 玩家受到伤害减免(): 转守为攻 preparada y, mientras dura, 不倒城墙 (se suman).
func reduccion_dano_recibido(_duelo: Duelo) -> float:
	return reduccion_proximo_golpe + (reduccion_definitiva if definitiva_activa() else 0.0)


## Rama 重装骑士 de 玩家普攻(): con la pasiva 2, el básico que acierta da energía de más.
func energia_extra_basico(duelo: Duelo) -> float:
	var jugador := duelo.jugador
	return jugador.valores_habilidad[V_PASIVA_2] if jugador.pasiva_2_desbloqueada else 0.0


## Tiempo real: el escudo (el de 举盾) dura 护盾持续秒数 (15 s).
func duracion_escudo() -> float:
	return _dato(&"护盾持续秒数")


## El básico va contra un enemigo; las habilidades, según la forma: en 防御形态 son sobre sí mismo, en 攻击形态 pegan.
func accion_con_objetivo(accion: int) -> bool:
	return accion == Duelo.Accion.BASICO or not en_defensa()


# ---------------------------------------------------------------------------------------------
# Habilidades
# ---------------------------------------------------------------------------------------------

func usar_habilidad(duelo: Duelo, accion: int) -> bool:
	match accion:
		Duelo.Accion.HABILIDAD_1:
			return _habilidad_1(duelo)
		Duelo.Accion.HABILIDAD_2:
			return _habilidad_2(duelo)
		Duelo.Accion.DEFINITIVA:
			return _definitiva(duelo)
	return false


## 重装骑士技能1(): sin la energía no se usa en ninguna forma (el aviso del original). En 防御形态, 举盾 (la del 坦克:
## 坦克系加护盾(); con el escudo lleno, su aviso y no se usa); en 攻击形态, 大力打击, que la gasta solo si acierta.
func _habilidad_1(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	var coste := Datos.num(Datos.S_CLASES, "重装骑士_技能1消耗能量")
	if en_defensa():
		return Tanque.ganar_escudo(duelo, jugador.valores_habilidad[V_ESCUDO], jugador.valores_habilidad[V_ESCUDO_TOPE], coste)
	if jugador.energia < coste:
		duelo.decir(">> 能量不足!（需要{上色(重装骑士_技能1消耗能量, '能量')}点）", {"重装骑士_技能1消耗能量": coste})
		return false
	duelo.decir("你使用了【{技能名(1)}】！")
	if duelo.atacar_enemigo(jugador.valores_habilidad[V_GOLPE_HABILIDAD_1]) > 0.0:
		jugador.energia -= coste
	return true


## 重装骑士技能2(): en 防御形态, 转守为攻 (prepara la reducción del golpe siguiente durante 技能2持续秒数; gastarla y
## cambiar de forma van en al_recibir_dano(), y perderla si no le hacen daño, en avanzar_tiempo()); en 攻击形态, 转攻为守:
## un golpe que, si acierta, lo pasa a 防御形态. Ninguna cuesta energía.
func _habilidad_2(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	if en_defensa():
		if reduccion_proximo_golpe > 0.0:
			duelo.decir(">> 已经准备好了，下次受到的伤害会减少!")
			return false
		reduccion_proximo_golpe = jugador.valores_habilidad[V_REDUCCION_HABILIDAD_2]
		segundos_habilidad_2 = _dato(&"技能2持续秒数")
		duelo.decir("你使用了【{技能名(2)}】！{持续秒数}秒内敌人下一次对你造成的伤害减少{上色(重装骑士_下次受伤减免, '伤害')}%，受到伤害后切换成攻击形态（没受到伤害就取消）", {
			"持续秒数": Idioma.texto_valor(segundos_habilidad_2),
			"重装骑士_下次受伤减免": reduccion_proximo_golpe,
		})
		return true
	duelo.decir("你使用了【{技能名(2)}】！")
	if duelo.atacar_enemigo(jugador.valores_habilidad[V_GOLPE_HABILIDAD_2]) > 0.0:
		cambiar_de_forma(duelo, FORMA_DEFENSA)
	else:
		duelo.decir(">> 没打中，没有切换形态。")
	return true


## 重装骑士大招(): en 防御形态, 不倒城墙 (un % menos de daño recibido durante 大招持续秒数 y la energía a 0; usarla otra vez
## mientras dura vuelve a empezar la cuenta); en 攻击形态, 全力打击: un golpe que, si acierta, deja la energía a 0. Que haya
## energía ya lo comprobó el Duelo.
func _definitiva(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	if en_defensa():
		reduccion_definitiva = jugador.valores_habilidad[V_REDUCCION_DEFINITIVA]
		segundos_definitiva = _dato(&"大招持续秒数")
		jugador.energia = 0.0
		duelo.decir("你使用了【{技能名(3)}】！受到的伤害减少{上色(重装骑士_大招减免, '伤害')}%，持续{持续秒数}秒（切换形态会提前结束）", {
			"重装骑士_大招减免": reduccion_definitiva,
			"持续秒数": Idioma.texto_valor(segundos_definitiva),
		})
		return true
	duelo.decir("你使用了【{技能名(3)}】！")
	if duelo.atacar_enemigo(jugador.valores_habilidad[V_GOLPE_DEFINITIVA]) > 0.0:
		jugador.energia = 0.0
	return true


## Rama 重装骑士 de 敌人对玩家造成伤害(): con 转守为攻 preparada, este es el golpe que para (ya lo redujo: es parte de
## reduccion_dano_recibido()). Se gasta aunque lo tumbe y, si sigue en pie, pasa a 攻击形态 («活着才切换形态»).
func al_recibir_dano(duelo: Duelo, _golpe: DanoRecibido) -> void:
	if reduccion_proximo_golpe <= 0.0:
		return
	reduccion_proximo_golpe = 0.0
	segundos_habilidad_2 = 0.0
	if duelo.jugador.vida > 0.0:
		cambiar_de_forma(duelo, FORMA_ATAQUE)


## 切换形态(新形态): el escudo se queda; 不倒城墙 (que es de 防御形态) se acaba, con su aviso; con la pasiva 1, empiezan los
## 被动1持续秒数 de 专一 con el stat de la forma nueva (otra vez, si ya corrían). Cambian su ataque y su defensa de combate,
## su velocidad, su odio y lo que da de líder: lo avisa con Jugador.stats_cambiados, con la que CombateATB reparte el
## efecto de líder en el acto (aunque sea en mitad del golpe de un enemigo).
func cambiar_de_forma(duelo: Duelo, nueva: String) -> void:
	var jugador := duelo.jugador
	forma_actual = nueva
	duelo.decir(">> 切换成了【{新形态}】！", {"新形态": nueva})
	if definitiva_activa():
		segundos_definitiva = 0.0
		reduccion_definitiva = 0.0
		duelo.decir(">> 切换了形态，【{大招名字}】的减伤提前结束了。", {"大招名字": _nombre_en_defensa(jugador, 3)})
	if jugador.pasiva_1_desbloqueada:
		segundos_pasiva_1 = _dato(&"被动1持续秒数")
		var entorno := {"当前技能等级[8]": jugador.valores_habilidad[V_PASIVA_1], "持续秒数": Idioma.texto_valor(segundos_pasiva_1)}
		if nueva == FORMA_DEFENSA:
			duelo.decir(">> {技能名(4)}：接下来{持续秒数}秒防御力+{上色(当前技能等级[8], '防御')}%", entorno)
		else:
			duelo.decir(">> {技能名(4)}：接下来{持续秒数}秒攻击力+{上色(当前技能等级[8], '伤害')}%", entorno)
	jugador.stats_cambiados.emit()


## El escudo (en la base) y lo que dura en segundos: 转守为攻 (si se acaba sin que le hagan daño, se pierde sin cambiar de
## forma: es la rama 重装骑士 de 回合结束() en segundos), 不倒城墙 (al acabarse, el aviso del original) y 专一 (sin aviso,
## como en eljuego.py).
func avanzar_tiempo(duelo: Duelo, segundos: float) -> void:
	super(duelo, segundos)
	if segundos_habilidad_2 > 0.0:
		segundos_habilidad_2 = segundos_tras(segundos_habilidad_2, segundos)
		if segundos_habilidad_2 == 0.0 and reduccion_proximo_golpe > 0.0:
			reduccion_proximo_golpe = 0.0
			duelo.decir(">> {持续秒数}秒内没有受到伤害，【{技能名(2, 形态='防御形态')}】的效果取消了（没有切换形态）。",
					_con_nombres_en_defensa(duelo.jugador, {"持续秒数": Idioma.texto_valor(_dato(&"技能2持续秒数"))}))
	if definitiva_activa():
		segundos_definitiva = segundos_tras(segundos_definitiva, segundos)
		if not definitiva_activa():
			reduccion_definitiva = 0.0
			duelo.decir(">> 【{技能名(3, 形态='防御形态')}】的减伤结束了。", _con_nombres_en_defensa(duelo.jugador))
	if pasiva_1_activa():
		segundos_pasiva_1 = segundos_tras(segundos_pasiva_1, segundos)


# ---------------------------------------------------------------------------------------------
# Efecto de líder
# ---------------------------------------------------------------------------------------------

## DISENO_ATB.md y respuestas del 2026-12-01: en 防御形态, sus compañeros en pie hacen un 防御形态造成伤害加成 % más de
## daño (sumado a su 造成伤害加成).
func bono_dano_para_companeros(_jugador: Jugador) -> float:
	return dato_de_lider(Jugador.CLASE_CABALLERO, "防御形态造成伤害加成") if en_defensa() else 0.0


## En 攻击形态, reciben un 攻击形态受到伤害减免 % menos (sumado a su 受到伤害减免).
func reduccion_dano_para_companeros(_jugador: Jugador) -> float:
	return 0.0 if en_defensa() else dato_de_lider(Jugador.CLASE_CABALLERO, "攻击形态受到伤害减免")


# ---------------------------------------------------------------------------------------------
# Estado y textos
# ---------------------------------------------------------------------------------------------

## Rama 重装骑士 de 战斗状态文字(): la forma (siempre, la primera), 转守为攻 preparada, 不倒城墙 y 专一, con lo que les queda.
func textos_estado(duelo: Duelo) -> Array[Dictionary]:
	var jugador := duelo.jugador
	var textos: Array[Dictionary] = [Idioma.formatear("【{重装骑士形态}】", {"重装骑士形态": forma_actual})]
	if reduccion_proximo_golpe > 0.0:
		textos.append(Idioma.formatear("{技能名(2, 形态='防御形态')}:下次受到的伤害-{上色(重装骑士_下次受伤减免, '伤害')}%(还剩{剩余秒数}秒)",
				duelo.entorno_texto(_con_nombres_en_defensa(jugador, {
					"重装骑士_下次受伤减免": reduccion_proximo_golpe,
					"剩余秒数": TextoEstado.segundos_que_quedan(segundos_habilidad_2),
				}))))
	if definitiva_activa():
		textos.append(Idioma.formatear("{技能名(3, 形态='防御形态')}:受到的伤害-{上色(重装骑士_大招减免, '伤害')}%(还剩{剩余秒数}秒)",
				duelo.entorno_texto(_con_nombres_en_defensa(jugador, {
					"重装骑士_大招减免": reduccion_definitiva,
					"剩余秒数": TextoEstado.segundos_que_quedan(segundos_definitiva),
				}))))
	if pasiva_1_activa():
		var entorno := duelo.entorno_texto({
			"当前技能等级[8]": jugador.valores_habilidad[V_PASIVA_1],
			"剩余秒数": TextoEstado.segundos_que_quedan(segundos_pasiva_1),
		})
		if en_defensa():
			textos.append(Idioma.formatear("{技能名(4)}:防御力+{上色(当前技能等级[8], '防御')}%(还剩{剩余秒数}秒)", entorno))
		else:
			textos.append(Idioma.formatear("{技能名(4)}:攻击力+{上色(当前技能等级[8], '伤害')}%(还剩{剩余秒数}秒)", entorno))
	return textos


## El nombre de la habilidad de `ranura` en 防御形态, en los tres idiomas (技能名(n, 形态='防御形态') del original: los
## avisos de 转守为攻 y de 不倒城墙, que son de esa forma, la nombran así aunque ya haya cambiado).
static func _nombre_en_defensa(jugador: Jugador, ranura: int) -> Dictionary:
	return Idioma.nombre_tres(jugador.nombre_habilidad(ranura, FORMA_DEFENSA))


## `locales` y lo que necesitan los textos que nombran 转守为攻 y 不倒城墙 por su forma: la expresión entera
## «技能名(n, 形态='防御形态')» como variable (Idioma no sabe de argumentos con nombre).
static func _con_nombres_en_defensa(jugador: Jugador, locales: Dictionary = {}) -> Dictionary:
	var entorno := {
		"技能名(2, 形态='防御形态')": _nombre_en_defensa(jugador, 2),
		"技能名(3, 形态='防御形态')": _nombre_en_defensa(jugador, 3),
	}
	entorno.merge(locales, true)
	return entorno


static func _dato(clave: StringName) -> float:
	return dato_de_tiempo_real(Jugador.CLASE_CABALLERO, clave)


## Un número de la forma de ahora en 技能 de datos_atb.json (防御形态速度, 攻击形态嘲讽值…).
func _dato_de_la_forma(que: String) -> float:
	return dato_de_tiempo_real(Jugador.CLASE_CABALLERO, forma_actual + que)

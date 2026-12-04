class_name ArtistaMarcial
extends ClaseJugador
## 拳脚武师: la avanzada «de golpes seguidos» del Asesino (se llega con su 突破 por críticos seguidos,
## Jugador.comprobar_evolucion_asesino(), y el 转职, Jugador.evolucionar(): vida, ataque, defensa, crítico y daño crítico
## fijos de 拳脚武师_X, sin energía). Pelea con dos posturas y el combo (【连招】, 拳脚武师_连招):
##   · Básico (寸拳): % del ataque; no puede ser crítico (普攻能暴击()). No da energía: no la usa (有能量条()).
##   · Habilidad 1 (拳打), solo en【拳】, y habilidad 2 (脚踢), solo en【脚】 (拳脚武师出招()): % del ataque + la pasiva 1;
##     pueden ser críticos. Un crítico suma una capa, cambia de postura y no acaba el turno; sin crítico (fallar también
##     cuenta), sí. Con 拳脚武师_最多连招 capas no se puede ninguna de las dos (拳脚武师锁住了()).
##   · Definitiva (拳脚并用, 拳脚武师大招()): % del ataque × capas + la pasiva 2; puede ser crítico; con una capa o más
##     (大招能用()), sin energía. Deja el combo a 0 y acaba el turno.
##   · Pasiva 1 (借力打力): 拳打 y 脚踢 hacen además un % del ataque × las capas de antes del golpe (拳脚武师被动1伤害()).
##   · Pasiva 2 (谢幕): 拳脚并用 hace además un % de la vida que le falta al enemigo antes del golpe (拳脚武师被动2伤害()).
##   · Pasiva avanzada: cada combate empieza en【拳】(清空战斗状态()); al acabarse el turno el combo vuelve a 0 (回合结束())
##     y la postura se queda como esté.
##
## SOLO EN TIEMPO REAL (respuestas del usuario del 2026-12-04, DISENO_ATB.md «拳脚武师 en tiempo real…»; números en 技能 y
## 队长效果 de datos_atb.json). «不结束回合» = sigue listo, sin enfriamiento (sigue_lista_tras()); mientras dura el combo, el
## tiempo del combate va a 连招时间流速 (¼, ritmo_del_tiempo()), no se mueve y puede pegar a cualquier enemigo a su alcance.
## Desde el primer crítico tiene 连招点击秒数 de juego en total para seguir: si se acaban sin que haya acabado el combo, sale
## solo el 拳脚并用, contra el último enemigo al que pegó o, si ya no está, contra el más cercano a su alcance (sin nadie, el
## combo se pierde), y empieza su enfriamiento (Duelo.gastar_la_accion). «结束回合» = la acción se gasta: empieza el
## enfriamiento y el combo vuelve a 0 (al_gastar_la_accion(), con el aviso de 回合结束()).
## Efecto de líder: cada golpe del equipo que acierta, los suyos también, pone una capa de defensa rota en ese enemigo
## (tras_golpe_del_equipo(), Enemigo.romper_defensa()); si cae, las que haya siguen hasta acabarse.
## IA de nivel 5: nada propio todavía (fase 11; sus reglas del original están en MIGRACION.md); la de ahora le ve el 寸拳.

# Posiciones de Jugador.valores_habilidad para el 拳脚武师 (技能位置_拳脚武师 = [0, 1, 2, 3, 4, 5]).
const V_BASICO := 0  ## 寸拳: % del ataque
const V_PUNETAZO := 1  ## Habilidad 1 (拳打): % del ataque
const V_PATADA := 2  ## Habilidad 2 (脚踢): % del ataque
const V_DEFINITIVA := 3  ## Definitiva (拳脚并用): % del ataque por capa
const V_PASIVA_1 := 4  ## Pasiva 1: % del ataque por capa
const V_PASIVA_2 := 5  ## Pasiva 2: % de la vida que le falta al enemigo

## Las posturas (拳脚武师_姿势): en【拳】solo se puede 拳打; en【脚】, solo 脚踢. Son también las claves de su nombre en
## textos.json (el 姿势文字 del original).
const PUNO := "拳"
const PIE := "脚"

var postura: String = PUNO
var capas_combo: int = 0  ## 拳脚武师_连招
## Tiempo real: los segundos de juego que le quedan para seguir el combo (desde el primer crítico, en total).
var segundos_combo: float = 0.0
## Tiempo real: el enemigo del último golpe del combo, al que va el remate automático si sigue a su alcance.
var enemigo_del_combo: Enemigo = null
## El último 拳打 / 脚踢 fue crítico (这一下不结束回合): lo pone _golpe_de_postura() y lo miran, justo después,
## al_gastar_la_accion() y sigue_lista_tras().
var _combo_sigue: bool = false


func limpiar_estado() -> void:
	postura = PUNO
	capas_combo = 0
	segundos_combo = 0.0
	enemigo_del_combo = null
	_combo_sigue = false


static func capas_maximas() -> int:
	return Datos.entero(Datos.S_CLASES, "拳脚武师_最多连招")


## Si está en mitad de un combo: desde un crítico de 拳打 / 脚踢 hasta que se acaba.
func en_combo() -> bool:
	return capas_combo > 0


# ---------------------------------------------------------------------------------------------
# Qué puede hacer ahora
# ---------------------------------------------------------------------------------------------

## 拳脚武师锁住了() y 大招能用(): 拳打 solo en【拳】y 脚踢 solo en【脚】, ninguna de las dos con el combo al tope; 拳脚并用 con
## una capa o más; el 寸拳, siempre (también en mitad del combo, que lo acaba).
func accion_disponible(_duelo: Duelo, accion: int) -> bool:
	match accion:
		Duelo.Accion.HABILIDAD_1:
			return postura == PUNO and capas_combo < capas_maximas()
		Duelo.Accion.HABILIDAD_2:
			return postura == PIE and capas_combo < capas_maximas()
		Duelo.Accion.DEFINITIVA:
			return capas_combo > 0
	return true


## 大招能用(), rama 拳脚武师: con una capa de combo o más (no usa energía).
func definitiva_disponible(_duelo: Duelo) -> bool:
	return capas_combo > 0


## 大招要多少能量(), rama 拳脚武师: nada.
func coste_definitiva(_jugador: Jugador) -> float:
	return 0.0


## 有能量条(): no usa energía.
func usa_energia() -> bool:
	return false


## 普攻能暴击(): su 寸拳 no puede ser crítico.
func basico_puede_criticar() -> bool:
	return false


## Sus cuatro golpes van contra un enemigo.
func accion_con_objetivo(_accion: int) -> bool:
	return true


## Mientras dura el combo no se mueve.
func puede_moverse(_duelo: Duelo) -> bool:
	return not en_combo()


## Tras un 拳打 / 脚踢 crítico sigue listo, sin enfriamiento (这一下不结束回合).
func sigue_lista_tras(_duelo: Duelo, accion: int) -> bool:
	return _sigue_el_combo_tras(accion)


## «结束回合»: tras una acción que no sigue el combo (también moverse), su parte de 回合结束(): el combo vuelve a 0.
func al_gastar_la_accion(duelo: Duelo, accion: int) -> void:
	if not _sigue_el_combo_tras(accion):
		_acabar_el_combo(duelo)


## Si la acción que acaba de salir deja el combo abierto: un 拳打 / 脚踢 crítico.
func _sigue_el_combo_tras(accion: int) -> bool:
	return _combo_sigue and (accion == Duelo.Accion.HABILIDAD_1 or accion == Duelo.Accion.HABILIDAD_2)


## Mientras dura el combo, el tiempo del combate va a 连招时间流速 (S5: ¼ de lo que iba).
func ritmo_del_tiempo(_duelo: Duelo) -> float:
	return _dato(&"连招时间流速") if en_combo() else 1.0


# ---------------------------------------------------------------------------------------------
# Habilidades
# ---------------------------------------------------------------------------------------------

func usar_habilidad(duelo: Duelo, accion: int) -> bool:
	match accion:
		Duelo.Accion.HABILIDAD_1:
			return _golpe_de_postura(duelo, V_PUNETAZO)
		Duelo.Accion.HABILIDAD_2:
			return _golpe_de_postura(duelo, V_PATADA)
		Duelo.Accion.DEFINITIVA:
			return _punos_y_patadas(duelo)
	return false


## 拳脚武师出招(): 拳打 (`posicion` V_PUNETAZO, en【拳】) o 脚踢 (V_PATADA, en【脚】): % del ataque + la pasiva 1, puede ser
## crítico. Crítico: una capa más, cambia de postura y el combo sigue (listo y con el tiempo lento; el primero empieza los
## 连招点击秒数); si no (fallar también cuenta), se acaba. Que su postura y sus capas lo dejen ya lo miró accion_disponible() (el
## aviso «这个技能现在锁着!» del original no sale nunca: lo que está bloqueado no se ofrece).
func _golpe_de_postura(duelo: Duelo, posicion: int) -> bool:
	var jugador := duelo.jugador
	_combo_sigue = false
	if posicion == V_PUNETAZO:
		duelo.decir("你使用了【{技能名(1)}】！")
	else:
		duelo.decir("你使用了【{技能名(2)}】！")
	enemigo_del_combo = duelo.enemigo
	duelo.atacar_enemigo(jugador.valores_habilidad[posicion], _dano_pasiva_1(duelo), true)
	if not duelo.ultimo_golpe_critico:
		duelo.decir(">> 没暴击，进入冷却。")
		return true
	capas_combo += 1
	postura = PIE if posicion == V_PUNETAZO else PUNO
	_combo_sigue = true
	if capas_combo == 1:
		segundos_combo = _dato(&"连招点击秒数")
	if capas_combo >= capas_maximas():
		duelo.decir(">> 连招！【连招】{拳脚武师_连招}/{拳脚武师_最多连招}（满了，用【{技能名(3)}】收尾吧!）", {
			"拳脚武师_连招": capas_combo,
			"拳脚武师_最多连招": capas_maximas(),
		})
	else:
		duelo.decir(">> 连招！【连招】{拳脚武师_连招}/{拳脚武师_最多连招}，换成【{姿势文字}】（时间变慢了，{剩余秒数}秒内接着出招）", {
			"拳脚武师_连招": capas_combo,
			"拳脚武师_最多连招": capas_maximas(),
			"姿势文字": Idioma.formatear(postura),
			"剩余秒数": TextoEstado.segundos_que_quedan(segundos_combo),
		})
	return true


## 拳脚武师大招(): 拳脚并用, % del ataque × capas + la pasiva 2, puede ser crítico; el combo vuelve a 0 y se acaba (que tenga una
## capa o más ya lo miró accion_disponible()).
func _punos_y_patadas(duelo: Duelo) -> bool:
	var jugador := duelo.jugador
	var capas := capas_combo
	duelo.decir("你使用了【{技能名(3)}】！（【连招】{层数}层）", {"层数": capas})
	duelo.atacar_enemigo(jugador.valores_habilidad[V_DEFINITIVA] * capas, _dano_pasiva_2(duelo), true)
	capas_combo = 0
	return true


## El combo se acaba (sin remate, o ya rematado): si quedaban capas, vuelven a 0 con el aviso (el de 回合结束(), en tiempo real);
## con ellas, los segundos para seguir y el enemigo del combo.
func _acabar_el_combo(duelo: Duelo) -> void:
	_combo_sigue = false
	segundos_combo = 0.0
	enemigo_del_combo = null
	if capas_combo > 0:
		capas_combo = 0
		duelo.decir(">> 连招结束，【连招】归0。")


# ---------------------------------------------------------------------------------------------
# Pasivas y tiempo
# ---------------------------------------------------------------------------------------------

## 拳脚武师被动1伤害(): con la pasiva 1, % del ataque de combate × las capas de antes del golpe.
func _dano_pasiva_1(duelo: Duelo) -> float:
	var jugador := duelo.jugador
	if not jugador.pasiva_1_desbloqueada:
		return 0.0
	return ataque_en_combate(jugador) * jugador.valores_habilidad[V_PASIVA_1] / 100.0 * capas_combo


## 拳脚武师被动2伤害(): con la pasiva 2, % de la vida que le falta al enemigo antes del golpe.
func _dano_pasiva_2(duelo: Duelo) -> float:
	var jugador := duelo.jugador
	if not jugador.pasiva_2_desbloqueada:
		return 0.0
	return maxf(0.0, duelo.enemigo.vida_max - duelo.enemigo.vida) * jugador.valores_habilidad[V_PASIVA_2] / 100.0


## Lo que cuenta segundos: el escudo (en la base; no tiene) y los segundos del combo, que al acabarse lo rematan solo y
## empiezan su enfriamiento.
func avanzar_tiempo(duelo: Duelo, segundos: float) -> void:
	super(duelo, segundos)
	if not en_combo():
		return
	segundos_combo = segundos_tras(segundos_combo, segundos)
	if segundos_combo > 0.0:
		return
	_rematar_solo(duelo)
	if duelo.gastar_la_accion.is_valid():
		duelo.gastar_la_accion.call()


## Se acabaron los segundos del combo sin que lo acabara (Q3): sale solo el 拳脚并用 contra el último enemigo al que pegó, si
## sigue vivo y a su alcance, o contra el más cercano a su alcance (Duelo.duelos_al_alcance()); sin nadie, el combo se pierde.
func _rematar_solo(duelo: Duelo) -> void:
	var al_alcance := duelo.duelos_al_alcance()
	if al_alcance.is_empty():
		duelo.decir(">> 时间到了，身边没有敌人，连招结束，【连招】归0。")
		capas_combo = 0
		_acabar_el_combo(duelo)
		return
	var contra: Duelo = al_alcance[0]
	for de_uno in al_alcance:
		if de_uno.enemigo == enemigo_del_combo:
			contra = de_uno
			break
	duelo.decir(">> 时间到了，自动用【{技能名(3)}】收尾！")
	_punos_y_patadas(contra)
	_acabar_el_combo(duelo)


# ---------------------------------------------------------------------------------------------
# Efecto de líder y estado
# ---------------------------------------------------------------------------------------------

## Efecto de líder (DISENO_ATB.md y respuestas Q7–Q9): cada golpe del equipo que acierta, los suyos también, pone una capa de
## defensa rota de 每层防御力降低 % en ese enemigo, hasta 最多层数, y vuelve a empezar los 持续秒数 de todas.
func tras_golpe_del_equipo(duelo: Duelo, _quien: Jugador) -> void:
	duelo.enemigo.romper_defensa(dato_de_lider(Jugador.CLASE_ARTISTA_MARCIAL, "每层防御力降低"),
			roundi(dato_de_lider(Jugador.CLASE_ARTISTA_MARCIAL, "最多层数")),
			dato_de_lider(Jugador.CLASE_ARTISTA_MARCIAL, "持续秒数"))


## 战斗状态文字(), rama 拳脚武师: la postura y, en mitad del combo, sus capas con los segundos que le quedan para seguir.
func textos_estado(duelo: Duelo) -> Array[Dictionary]:
	var textos: Array[Dictionary] = []
	if postura == PUNO:
		textos.append(Idioma.formatear("【拳】(只能用【{技能名(1)}】)", duelo.entorno_texto()))
	else:
		textos.append(Idioma.formatear("【脚】(只能用【{技能名(2)}】)", duelo.entorno_texto()))
	if en_combo():
		textos.append(Idioma.formatear("【连招】{拳脚武师_连招}/{拳脚武师_最多连招}(还剩{剩余秒数}秒)", duelo.entorno_texto({
			"拳脚武师_连招": capas_combo,
			"拳脚武师_最多连招": capas_maximas(),
			"剩余秒数": TextoEstado.segundos_que_quedan(segundos_combo),
		})))
	return textos


static func _dato(clave: StringName) -> float:
	return dato_de_tiempo_real(Jugador.CLASE_ARTISTA_MARCIAL, clave)

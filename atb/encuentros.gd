class_name Encuentros
extends RefCounted
## Qué enemigos salen en un combate según su tipo y el piso (DISENO_ATB.md, «Encuentros»), con los
## nombres de su capítulo (sección 章节 de datos_juego.json; la lista está en docs/ENEMIGOS.md). Cada
## enemigo se genera como en el original (Enemigo.generar() = 刷新敌人()): los normales tal cual
## (普通战斗), las élites con «精英» delante del nombre y su subida (精英怪), el jefe con la suya
## (头目事件, 最终头目事件, 临时头目). Sin estado: solo funciones estáticas.
##
## Lo que va cambiando del primer piso del capítulo al último lo marca el avance t (0 en el primero
## que se juega, 1 en el último): las cantidades y los % de entre medias van en línea recta (lo dejó
## decidir el usuario; ver datos_atb.json, 遭遇).
##
## PENDIENTE (fase 13, con las salas): las rutas de los capítulos 4–6 (hoy el jefe final es el de
## 章节最终头目, el mismo que «sin ruta»), los jefes «instantánea» (快照) y quién lleva derrota de guion
## (一定输): eso lo decide la sala y se pasa con `derrota_forzada` y CombateATB.forzar_derrota().

enum Tipo {
	NORMAL,  ## Salas 1, 2, 4, 6 y 8, y el combate improvisado de la 3 (普通战斗, 临时战斗).
	ELITE,  ## Sala 7 (精英怪).
	JEFE,  ## Sala 9 (头目事件; en el último piso del capítulo, el jefe final: 最终头目事件).
	JEFE_IMPROVISADO,  ## Sala 3 (临时头目): uno de los jefes del capítulo al azar.
}

## El 第八章 se juega después del 第九章 和, en la misma partida: sus pisos del juego van del 11 al 21
## (本章第一层() / 本章最后一层() del original, que lo dicen con este nombre).
const CAPITULO_OCTAVO := "第八章"


## Lo que sale: los enemigos y cuál es el jefe.
class Encuentro extends RefCounted:
	var enemigos: Array[Enemigo] = []
	## Posición del jefe en `enemigos` (-1 si no hay).
	var jefe: int = -1


## Los enemigos de un combate de tipo `tipo` en el piso (del juego) `piso` de `capitulo`. Con
## `derrota_forzada` (一定输), al jefe no le toca 自爆.
static func generar(azar: Azar, capitulo: String, piso: int, tipo: Tipo, derrota_forzada: bool = false) -> Encuentro:
	var encuentro := Encuentro.new()
	var t := avance(capitulo, piso)
	match tipo:
		Tipo.NORMAL:
			for i in cantidad_normal(azar, t):
				encuentro.enemigos.append(_normal(azar, capitulo, piso))
		Tipo.ELITE:
			for es_elite in cuales_son_elite(azar, cantidad_elite(azar), t):
				encuentro.enemigos.append(_elite(azar, capitulo, piso) if es_elite else _normal(azar, capitulo, piso))
		Tipo.JEFE, Tipo.JEFE_IMPROVISADO:
			encuentro.enemigos.append(_jefe(azar, capitulo, piso, tipo == Tipo.JEFE_IMPROVISADO, derrota_forzada))
			encuentro.jefe = 0
			var su_escolta := escolta(azar, t)
			for i in int(su_escolta["cantidad"]):
				encuentro.enemigos.append(_elite(azar, capitulo, piso) if su_escolta["elite"] else _normal(azar, capitulo, piso))
	return encuentro


# ---------------------------------------------------------------------------------------------
# Cuántos
# ---------------------------------------------------------------------------------------------

## 本章第一层(): el primer piso (del juego) del capítulo.
static func primer_piso(capitulo: String) -> int:
	if capitulo == CAPITULO_OCTAVO:
		return Datos.entero(Datos.S_EVENTOS, "最后一层") + 1
	return Datos.entero(Datos.S_EVENTOS, "第一层")


## 本章最后一层(): el último piso (del juego) del capítulo.
static func ultimo_piso(capitulo: String) -> int:
	if capitulo == CAPITULO_OCTAVO:
		return Datos.entero(Datos.S_EVENTOS, "最后一层") * 2 + 1
	return Datos.entero(Datos.S_EVENTOS, "最后一层")


## t: 0 en el primer piso que se juega del capítulo, 1 en el último (vale igual para los que suben,
## los 第九章, que bajan, y el 第八章).
static func avance(capitulo: String, piso: int) -> float:
	var primero := primer_piso(capitulo)
	var ultimo := ultimo_piso(capitulo)
	return clampf(float(piso - primero) / float(ultimo - primero), 0.0, 1.0)


## Combate normal: las cantidades del primer piso desplazadas el redondeo de (las del último − las
## del primero) × t, con los mismos pesos. UNA tirada.
static func cantidad_normal(azar: Azar, t: float) -> int:
	var seccion := Datos.A_ENCUENTROS
	var primeras := Datos.lista_atb(seccion, "普通数量_第一层")
	var ultimas := Datos.lista_atb(seccion, "普通数量_最后一层")
	var desplazamiento := roundi((float(ultimas[0]) - float(primeras[0])) * t)
	return int(primeras[azar.sorteo(Datos.lista_atb(seccion, "普通数量权重"))]) + desplazamiento


## Combate de élite: cuántos salen (igual en todos los pisos). UNA tirada.
static func cantidad_elite(azar: Azar) -> int:
	var seccion := Datos.A_ENCUENTROS
	return int(Datos.lista_atb(seccion, "精英数量")[azar.sorteo(Datos.lista_atb(seccion, "精英数量权重"))])


## % de que cada enemigo de un combate de élite de `cantidad` sea élite (100 si sale uno solo).
static func prob_elite(cantidad: int, t: float) -> float:
	var primeras := Datos.tabla_atb(Datos.A_ENCUENTROS, "精英概率_第一层")
	var ultimas := Datos.tabla_atb(Datos.A_ENCUENTROS, "精英概率_最后一层")
	var clave := str(cantidad)
	if cantidad <= 1 or not primeras.has(clave):
		return 100.0
	return lerpf(float(primeras[clave]), float(ultimas[clave]), t)


## Cuáles de los `cantidad` de un combate de élite son élite: una tirada por enemigo (ninguna si
## es uno solo) y, si no sale ninguna, uno al azar pasa a serlo (otra tirada).
static func cuales_son_elite(azar: Azar, cantidad: int, t: float) -> Array[bool]:
	var son: Array[bool] = []
	if cantidad <= 1:
		if cantidad == 1:
			son.append(true)
		return son
	var probabilidad := prob_elite(cantidad, t)
	var alguna := false
	for i in cantidad:
		var es_elite := azar.real(0.0, 100.0) < probabilidad
		son.append(es_elite)
		alguna = alguna or es_elite
	if not alguna:
		son[azar.entero(0, cantidad - 1)] = true
	return son


## % de que la escolta de un jefe sea normal (si no, de élite).
static func prob_escolta_normal(t: float) -> float:
	var seccion := Datos.A_ENCUENTROS
	return lerpf(Datos.num_atb(seccion, "头目普通护卫概率_第一层"), Datos.num_atb(seccion, "头目普通护卫概率_最后一层"), t)


## Los pesos de cuántos van en la escolta (normal o de élite), cada uno en línea recta con t.
static func pesos_escolta(de_elite: bool, t: float) -> Array[float]:
	var prefijo := "头目精英护卫权重_" if de_elite else "头目普通护卫权重_"
	var primeros := Datos.lista_atb(Datos.A_ENCUENTROS, prefijo + "第一层")
	var ultimos := Datos.lista_atb(Datos.A_ENCUENTROS, prefijo + "最后一层")
	var pesos: Array[float] = []
	for i in primeros.size():
		pesos.append(lerpf(float(primeros[i]), float(ultimos[i]), t))
	return pesos


## La escolta de un jefe: {elite: bool, cantidad: int}. DOS tiradas (de qué es y cuántos).
static func escolta(azar: Azar, t: float) -> Dictionary:
	var de_elite := azar.real(0.0, 100.0) >= prob_escolta_normal(t)
	var cantidades := Datos.lista_atb(Datos.A_ENCUENTROS, "头目精英护卫数量" if de_elite else "头目普通护卫数量")
	return {"elite": de_elite, "cantidad": int(cantidades[azar.sorteo(pesos_escolta(de_elite, t))])}


# ---------------------------------------------------------------------------------------------
# Quiénes
# ---------------------------------------------------------------------------------------------

## 随机小怪(): un normal del capítulo al azar.
static func nombre_normal(azar: Azar, capitulo: String) -> String:
	return azar.elegir(Datos.lista(Datos.S_CAPITULOS, "章节小怪")[_posicion(capitulo)])


## 随机头目(): uno de los jefes del capítulo al azar (el del jefe improvisado).
static func nombre_jefe_al_azar(azar: Azar, capitulo: String) -> String:
	return azar.elegir(Datos.lista(Datos.S_CAPITULOS, "章节头目")[_posicion(capitulo)])


## 本层头目名字(): en el último piso, el jefe final; si el piso tiene un jefe especial (特别头目), ese;
## si no, los jefes del capítulo por turnos.
static func nombre_jefe_del_piso(capitulo: String, piso: int) -> String:
	var posicion := _posicion(capitulo)
	if piso >= ultimo_piso(capitulo):
		return Datos.lista(Datos.S_CAPITULOS, "章节最终头目")[posicion]
	var especial := _jefe_especial(capitulo, piso)
	if not especial.is_empty():
		return especial
	var nombres: Array = Datos.lista(Datos.S_CAPITULOS, "章节头目")[posicion]
	return nombres[(piso - primer_piso(capitulo)) % nombres.size()]


## 特别头目编号(): el jefe especial de ese piso ("" si no hay).
static func _jefe_especial(capitulo: String, piso: int) -> String:
	var capitulos: Array = Datos.lista(Datos.S_CAPITULOS, "特别头目_章节")
	var pisos: Array = Datos.lista(Datos.S_CAPITULOS, "特别头目_层数")
	for i in capitulos.size():
		if capitulos[i] == capitulo and int(pisos[i]) == piso:
			return Datos.lista(Datos.S_CAPITULOS, "特别头目_名字")[i]
	return ""


static func _posicion(capitulo: String) -> int:
	var posicion := Datos.lista(Datos.S_CAPITULOS, "章节列表").find(capitulo)
	if posicion == -1:
		push_error("Encuentros: capítulo desconocido «%s»" % capitulo)
		return 0
	return posicion


## 普通战斗(): un normal al azar (UNA tirada) y 刷新敌人().
static func _normal(azar: Azar, capitulo: String, piso: int) -> Enemigo:
	return Enemigo.generar(azar, piso, nombre_normal(azar, capitulo))


## 精英怪(): su subida (精英数值提升最少–最多), «精英» + un normal al azar, y 刷新敌人() como 精英怪.
static func _elite(azar: Azar, capitulo: String, piso: int) -> Enemigo:
	var mejora := azar.entero(Datos.entero(Datos.S_EVENTOS, "精英数值提升最少"), Datos.entero(Datos.S_EVENTOS, "精英数值提升最多"))
	var nombre := Enemigo.PREFIJO_ELITE + nombre_normal(azar, capitulo)
	return Enemigo.generar(azar, piso, nombre, mejora, Enemigo.TIPO_ELITE)


## 头目事件() / 最终头目事件() / 临时头目(): su subida (头目数值提升最少–最多; el jefe final, más la de
## 章节最终头目额外提升 y el nivel de IA 最终头目智能等级) y su nombre.
static func _jefe(azar: Azar, capitulo: String, piso: int, improvisado: bool, derrota_forzada: bool) -> Enemigo:
	var mejora := azar.entero(Datos.entero(Datos.S_EVENTOS, "头目数值提升最少"), Datos.entero(Datos.S_EVENTOS, "头目数值提升最多"))
	if improvisado:
		return Enemigo.generar(azar, piso, nombre_jefe_al_azar(azar, capitulo), mejora, Enemigo.TIPO_JEFE, derrota_forzada)
	if piso >= ultimo_piso(capitulo):
		mejora += roundi(Datos.lista(Datos.S_CAPITULOS, "章节最终头目额外提升")[_posicion(capitulo)])
		var final := Enemigo.generar(azar, piso, nombre_jefe_del_piso(capitulo, piso), mejora, Enemigo.TIPO_JEFE_FINAL, derrota_forzada)
		final.nivel_ia = Datos.entero(Datos.S_RUTAS, "最终头目智能等级")
		return final
	return Enemigo.generar(azar, piso, nombre_jefe_del_piso(capitulo, piso), mejora, Enemigo.TIPO_JEFE, derrota_forzada)

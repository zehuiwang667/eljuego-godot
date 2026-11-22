class_name Unidad
extends RefCounted
## Lo que ocupa casillas en el campo del combate en tiempo real: un personaje del jugador (su Jugador
## y su ClaseJugador) o un enemigo. Guarda lo que el combate por turnos no tenía: dónde está y cuánto
## ocupa, su velocidad, movimiento y alcance, y cuánto le falta para poder volver a actuar.
## Los números salen de datos_atb.json (personajes: 角色; enemigos: 敌人).

enum Bando { JUGADOR, ENEMIGO }

## Esquina de una unidad que no está en el campo.
const FUERA := Vector2i(-1, -1)
## jugada_pendiente cuando no hay ninguna.
const SIN_JUGADA := -1

var bando: Bando = Bando.JUGADOR
var jugador: Jugador  ## Solo los personajes.
var clase: ClaseJugador  ## Solo los personajes.
var enemigo: Enemigo  ## Solo los enemigos.
## La casilla de arriba a la izquierda de las que ocupa (FUERA si no está en el campo).
var esquina: Vector2i = FUERA
## Casillas que ocupa: columnas × filas.
var tamano: Vector2i = Vector2i.ONE
var velocidad: float = 0.0  ## 速度
var movimiento: float = 0.0  ## 移动距离: cada 每格距离 (10), una casilla por acción.
var alcance: float = 0.0  ## 攻击距离: cada 每格距离 (10), una casilla.
## 嘲讽值: el odio base de un personaje (tabla 角色; ver Odio). Los enemigos no tienen.
var odio_base: float = 0.0
## En cuánto cambia ahora su odio base por el efecto de líder, en % (el del 荆棘盾兵: −20). Lo pone
## CombateATB al repartir el efecto de líder; 0 = nada.
var odio_de_equipo: float = 0.0
## Segundos de juego que le faltan para poder actuar (0 = lista).
var enfriamiento: float = 0.0
## Lo que un enemigo decidió hacer y aún no ha podido (ver IAATB): una Enemigo.Casilla o SIN_JUGADA.
var jugada_pendiente: int = SIN_JUGADA
## Solo los enemigos: el personaje al que va (lo sortea por odio cada vez que va a actuar; ver IAATB).
## null mientras no ha actuado nunca. Para saber si sigue valiendo: CombateATB.objetivo_de().
var objetivo: Unidad = null


## Un personaje del jugador, con la velocidad, el movimiento y el alcance de su clase (tabla del PDF).
static func de_personaje(jugador_del_personaje: Jugador, su_clase: ClaseJugador) -> Unidad:
	var unidad := Unidad.new()
	unidad.bando = Bando.JUGADOR
	unidad.jugador = jugador_del_personaje
	unidad.clase = su_clase
	var nombre := jugador_del_personaje.clase
	if Datos.hay_atb(Datos.A_PERSONAJES, nombre):
		var fila := Datos.tabla_atb(Datos.A_PERSONAJES, nombre)
		unidad.velocidad = float(fila["速度"])
		unidad.movimiento = float(fila["移动距离"])
		unidad.alcance = float(fila["攻击距离"])
		unidad.odio_base = float(fila["嘲讽值"])
	else:
		# Es un error de datos (una clase sin su fila en 角色). Para que el combate pueda seguir: el
		# enfriamiento base, una casilla de movimiento y de alcance y sin odio (solo le eligen si no
		# queda nadie más con odio).
		push_error("Unidad: la clase «%s» no tiene sus números en 角色 de datos_atb.json" % nombre)
		unidad.velocidad = Datos.num_atb(Datos.A_TIEMPO, "速度基准")
		unidad.movimiento = Datos.num_atb(Datos.A_CAMPO, "每格距离")
		unidad.alcance = Datos.num_atb(Datos.A_CAMPO, "每格距离")
	return unidad


## Un enemigo del piso (del juego) `piso`: velocidad 基础速度 × (1 + piso / 速度翻倍层数), movimiento
## sorteado (UNA tirada) y alcance fijo; los 魔神 y 天神 ocupan 2×2 (占格).
static func de_enemigo(enemigo_del_campo: Enemigo, piso: int, azar: Azar) -> Unidad:
	var unidad := Unidad.new()
	unidad.bando = Bando.ENEMIGO
	unidad.enemigo = enemigo_del_campo
	var seccion := Datos.A_ENEMIGOS
	unidad.velocidad = Datos.num_atb(seccion, "基础速度") * (1.0 + piso / Datos.num_atb(seccion, "速度翻倍层数"))
	var distancias := Datos.lista_atb(seccion, "移动距离")
	unidad.movimiento = float(distancias[azar.sorteo(Datos.lista_atb(seccion, "移动距离权重"))])
	unidad.alcance = Datos.num_atb(seccion, "攻击距离")
	var tamanos := Datos.tabla_atb(seccion, "占格")
	if tamanos.has(enemigo_del_campo.nombre):
		var casillas_que_ocupa: Array = tamanos[enemigo_del_campo.nombre]
		unidad.tamano = Vector2i(int(casillas_que_ocupa[0]), int(casillas_que_ocupa[1]))
	return unidad


func es_personaje() -> bool:
	return bando == Bando.JUGADOR


func esta_en_el_campo() -> bool:
	return esquina != FUERA


func viva() -> bool:
	return vida() > 0.0


func vida() -> float:
	return jugador.vida if es_personaje() else enemigo.vida


func vida_maxima() -> float:
	return jugador.vida_maxima() if es_personaje() else enemigo.vida_max


## El odio base con el que cuenta ahora el odio (Odio): el de su clase con lo que le cambia el líder.
func odio_base_actual() -> float:
	return odio_base * (1.0 + odio_de_equipo / 100.0)


## Lo que tarda en volver a estar lista tras actuar: 基础冷却 / (速度 / 速度基准).
func enfriamiento_completo() -> float:
	return Datos.num_atb(Datos.A_TIEMPO, "基础冷却") / (velocidad / Datos.num_atb(Datos.A_TIEMPO, "速度基准"))


func lista() -> bool:
	return enfriamiento <= 0.0


## Las casillas que ocupa, fila a fila.
func casillas() -> Array[Vector2i]:
	var todas: Array[Vector2i] = []
	for dy in tamano.y:
		for dx in tamano.x:
			todas.append(esquina + Vector2i(dx, dy))
	return todas


## El nombre original (la clase del personaje o el nombre del enemigo).
func nombre_original() -> String:
	return jugador.clase if es_personaje() else enemigo.nombre


## El nombre para enseñar en un idioma.
func nombre_mostrado(codigo: String = "") -> String:
	if es_personaje():
		return Idioma.nombre(jugador.clase, codigo)
	return enemigo.nombre_mostrado(codigo if not codigo.is_empty() else Idioma.actual)

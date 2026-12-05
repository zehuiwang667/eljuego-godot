class_name Campo
extends RefCounted
## La rejilla del combate en tiempo real vista desde arriba: columnas (X, el largo) × filas (Y, el
## ancho), 8 × 6 (DISENO_ATB.md, «Campo de batalla»). Sabe quién ocupa cada casilla, cuánto distan
## dos unidades, a quién llega un golpe y adónde se puede mover una unidad. No sabe nada de tiempo.
##
## Las distancias son en pasos de 4 direcciones (|dx| + |dy|, nunca en diagonal); cada paso son
## 每格距离 (10) de movimiento o de alcance. Con alcance 20 se pega en diagonal o con una casilla de
## por medio (respuesta C8 del usuario). Una unidad de varias casillas (los 2×2) cuenta desde su
## casilla más cercana: decisión mía mientras no se conteste la duda C9. Los golpes no miran si hay
## alguien en medio (duda C11; hoy todos pegan solo a la casilla de al lado).

## Orden en que se miran las vecinas: izquierda, derecha, arriba, abajo. Es lo que deshace los
## empates entre caminos igual de cortos.
const DIRECCIONES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var columnas: int
var filas: int
## 每格距离: lo que vale una casilla de movimiento o de alcance.
var distancia_por_casilla: float
var _ocupantes: Dictionary = {}  # Vector2i → Unidad


func _init() -> void:
	columnas = Datos.entero_atb(Datos.A_CAMPO, "列数")
	filas = Datos.entero_atb(Datos.A_CAMPO, "行数")
	distancia_por_casilla = Datos.num_atb(Datos.A_CAMPO, "每格距离")


func dentro(casilla: Vector2i) -> bool:
	return casilla.x >= 0 and casilla.y >= 0 and casilla.x < columnas and casilla.y < filas


## Quién ocupa la casilla (null si está libre).
func ocupante(casilla: Vector2i) -> Unidad:
	return _ocupantes.get(casilla)


## Si `unidad` cabe con su esquina en `esquina`: todas sus casillas dentro y libres (o suyas).
func cabe(unidad: Unidad, esquina: Vector2i) -> bool:
	for dy in unidad.tamano.y:
		for dx in unidad.tamano.x:
			var casilla := esquina + Vector2i(dx, dy)
			if not dentro(casilla):
				return false
			var otro: Unidad = _ocupantes.get(casilla)
			if otro != null and otro != unidad:
				return false
	return true


## Pone a `unidad` con su esquina en `esquina` (si ya estaba en el campo, la cambia de sitio). false,
## sin cambiar nada, si no cabe.
func poner(unidad: Unidad, esquina: Vector2i) -> bool:
	if not cabe(unidad, esquina):
		return false
	_soltar(unidad)
	unidad.esquina = esquina
	for casilla in unidad.casillas():
		_ocupantes[casilla] = unidad
	return true


## Como poner(): no mira el movimiento de la unidad (eso es de quien ordena moverse, con destinos()).
func mover(unidad: Unidad, esquina: Vector2i) -> bool:
	return poner(unidad, esquina)


## Saca a `unidad` del campo (al caer).
func quitar(unidad: Unidad) -> void:
	_soltar(unidad)
	unidad.esquina = Unidad.FUERA


func _soltar(unidad: Unidad) -> void:
	if not unidad.esta_en_el_campo():
		return
	for casilla in unidad.casillas():
		if _ocupantes.get(casilla) == unidad:
			_ocupantes.erase(casilla)


# ---------------------------------------------------------------------------------------------
# Distancias y alcance
# ---------------------------------------------------------------------------------------------

## Pasos de 4 direcciones entre las casillas más cercanas de dos unidades.
static func distancia(a: Unidad, b: Unidad) -> int:
	return distancia_entre(a.esquina, a.tamano, b.esquina, b.tamano)


## Pasos de 4 direcciones entre la casilla más cercana de `unidad` y `casilla`.
static func distancia_a_casilla(unidad: Unidad, casilla: Vector2i) -> int:
	return distancia_entre(unidad.esquina, unidad.tamano, casilla, Vector2i.ONE)


## Pasos de 4 direcciones entre las casillas más cercanas de dos rectángulos (esquina y tamaño).
static func distancia_entre(esquina_a: Vector2i, tamano_a: Vector2i, esquina_b: Vector2i, tamano_b: Vector2i) -> int:
	var dx := maxi(0, maxi(esquina_a.x - (esquina_b.x + tamano_b.x - 1), esquina_b.x - (esquina_a.x + tamano_a.x - 1)))
	var dy := maxi(0, maxi(esquina_a.y - (esquina_b.y + tamano_b.y - 1), esquina_b.y - (esquina_a.y + tamano_a.y - 1)))
	return dx + dy


## Si alguna casilla de `otra` cae en el cuadrado de `lado` × `lado` casillas centrado en `centro`: para un
## 1×1 y lado 3, sus 9 casillas, diagonales incluidas (las áreas de las habilidades: la definitiva del 坦克,
## el estallido del escudo del 荆棘盾兵). Un centro de varias casillas se agranda lo mismo por cada lado.
static func en_area(centro: Unidad, otra: Unidad, lado: int) -> bool:
	@warning_ignore("integer_division")
	var radio := (lado - 1) / 2
	var dx := maxi(0, maxi(centro.esquina.x - (otra.esquina.x + otra.tamano.x - 1), otra.esquina.x - (centro.esquina.x + centro.tamano.x - 1)))
	var dy := maxi(0, maxi(centro.esquina.y - (otra.esquina.y + otra.tamano.y - 1), otra.esquina.y - (centro.esquina.y + centro.tamano.y - 1)))
	return dx <= radio and dy <= radio


## Si un golpe de `atacante` llega a `objetivo`: distancia × 每格距离 ≤ alcance.
func alcanza(atacante: Unidad, objetivo: Unidad) -> bool:
	return distancia(atacante, objetivo) * distancia_por_casilla <= atacante.alcance


func alcanza_casilla(atacante: Unidad, casilla: Vector2i) -> bool:
	return distancia_a_casilla(atacante, casilla) * distancia_por_casilla <= atacante.alcance


# ---------------------------------------------------------------------------------------------
# Movimiento
# ---------------------------------------------------------------------------------------------

## Casillas que anda `unidad` en una acción (cada 每格距离 de movimiento, una).
func pasos_de(unidad: Unidad) -> int:
	return floori(unidad.movimiento / distancia_por_casilla + 0.000001)


## Las esquinas a las que puede ir `unidad` en una acción: hasta pasos_de() pasos en 4 direcciones,
## en línea o en L, por casillas libres (no se atraviesa a nadie). Esquina → pasos que cuesta. Su
## propia casilla no cuenta (quedarse quieto no es moverse).
func destinos(unidad: Unidad) -> Dictionary:
	var pasos := _recorrer(unidad, pasos_de(unidad), {})
	pasos.erase(unidad.esquina)
	return pasos


## Para la IA: adónde se mueve `unidad` en una acción para acercarse a `objetivo` por el camino más
## corto hasta una esquina desde la que le alcance (si el movimiento no da para llegar, se queda
## por el camino). Si no hay ningún camino hasta una de esas esquinas, va a la que, a su alcance,
## más la acerca. Devuelve su propia esquina si no puede acercarse.
func paso_hacia(unidad: Unidad, objetivo: Unidad) -> Vector2i:
	var maximo := pasos_de(unidad)
	if maximo <= 0:
		return unidad.esquina
	var padres := {}
	var pasos := _recorrer(unidad, -1, padres)
	# Las esquinas salen en el orden del recorrido: la primera de las más cercanas gana los empates.
	var meta := Unidad.FUERA
	for esquina: Vector2i in pasos:
		if pasos[esquina] > 0 and _alcanzaria(unidad, esquina, objetivo) \
				and (meta == Unidad.FUERA or pasos[esquina] < pasos[meta]):
			meta = esquina
	if meta != Unidad.FUERA:
		var camino: Array[Vector2i] = [meta]
		while padres[camino[0]] != unidad.esquina:
			camino.push_front(padres[camino[0]])
		return camino[mini(maximo, camino.size()) - 1]
	var mejor := unidad.esquina
	var menor := distancia(unidad, objetivo)
	for esquina: Vector2i in pasos:
		if pasos[esquina] == 0 or pasos[esquina] > maximo:
			continue
		var queda := distancia_entre(esquina, unidad.tamano, objetivo.esquina, objetivo.tamano)
		if queda < menor:
			mejor = esquina
			menor = queda
	return mejor


## Recorrido en anchura desde la esquina de `unidad` por donde cabe: esquina → pasos (hasta
## `maximo`; −1 = sin límite). En `padres` deja de qué esquina se llega a cada una.
func _recorrer(unidad: Unidad, maximo: int, padres: Dictionary) -> Dictionary:
	var pasos := {unidad.esquina: 0}
	var cola: Array[Vector2i] = [unidad.esquina]
	while not cola.is_empty():
		var actual: Vector2i = cola.pop_front()
		if maximo >= 0 and pasos[actual] >= maximo:
			continue
		for direccion in DIRECCIONES:
			var siguiente := actual + direccion
			if pasos.has(siguiente) or not cabe(unidad, siguiente):
				continue
			pasos[siguiente] = pasos[actual] + 1
			padres[siguiente] = actual
			cola.append(siguiente)
	return pasos


func _alcanzaria(unidad: Unidad, esquina: Vector2i, objetivo: Unidad) -> bool:
	return distancia_entre(esquina, unidad.tamano, objetivo.esquina, objetivo.tamano) * distancia_por_casilla <= unidad.alcance


# ---------------------------------------------------------------------------------------------
# Colocación
# ---------------------------------------------------------------------------------------------

## Donde poner a `unidad`, que no está en el campo, lo más cerca posible de `desde`: allí si cabe; si no, la esquina libre con
## menos pasos de 4 direcciones hasta `desde`; a igualdad, la de más a la izquierda y luego la de más arriba. Unidad.FUERA si no
## cabe en ninguna. (Lo usa revivir a un personaje caído: vuelve a la casilla donde cayó.)
func esquina_libre_cercana(unidad: Unidad, desde: Vector2i) -> Vector2i:
	if cabe(unidad, desde):
		return desde
	var mejor := Unidad.FUERA
	var menor := -1
	for x in columnas:
		for y in filas:
			var esquina := Vector2i(x, y)
			if not cabe(unidad, esquina):
				continue
			var pasos := distancia_entre(esquina, unidad.tamano, desde, unidad.tamano)
			if menor == -1 or pasos < menor:
				menor = pasos
				mejor = esquina
	return mejor


## Las esquinas donde `unidad` cabe con todas sus casillas en `columnas_permitidas`, fila a fila.
func esquinas_libres(unidad: Unidad, columnas_permitidas: Array) -> Array[Vector2i]:
	var libres: Array[Vector2i] = []
	for y in filas:
		for x in columnas:
			var todas_dentro := true
			for dx in unidad.tamano.x:
				if not columnas_permitidas.has(x + dx):
					todas_dentro = false
			if todas_dentro and cabe(unidad, Vector2i(x, y)):
				libres.append(Vector2i(x, y))
	return libres

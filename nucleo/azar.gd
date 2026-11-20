class_name Azar
extends RefCounted
## Fuente de azar del juego. Toda tirada pasa por aquí para poder repetir una partida con una
## semilla y para que las pruebas puedan sustituirla por tiradas escritas a mano.

var _generador := RandomNumberGenerator.new()


## semilla < 0 → semilla al azar.
func _init(semilla: int = -1) -> void:
	if semilla < 0:
		_generador.randomize()
	else:
		_generador.seed = semilla


## Entero entre minimo y maximo, ambos incluidos. Es random.randint() del original.
func entero(minimo: int, maximo: int) -> int:
	return _generador.randi_range(minimo, maximo)


## Real entre minimo y maximo. Es random.uniform() del original.
func real(minimo: float, maximo: float) -> float:
	return _generador.randf_range(minimo, maximo)


## Elemento al azar de una lista. Es random.choice() del original.
func elegir(opciones: Array) -> Variant:
	return opciones[entero(0, opciones.size() - 1)]


## Sorteo por pesos: devuelve la posición ganadora. Es 按权重抽取() del original:
## tirada real entre 0 y la suma; gana el primer tramo que la contiene; un peso 0 nunca sale.
func sorteo(pesos: Array) -> int:
	var suma := 0.0
	for posicion in pesos.size():
		suma += float(pesos[posicion])
	var tirada := real(0.0, suma)
	var acumulado := 0.0
	for posicion in pesos.size():
		var peso := float(pesos[posicion])
		acumulado += peso
		if peso > 0.0 and tirada <= acumulado:
			return posicion
	return pesos.size() - 1

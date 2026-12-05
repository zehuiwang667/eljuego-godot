class_name PilotoATB
extends RefCounted
## Un jugador automático para el combate en tiempo real: lo usan las pruebas (combates enteros con
## semilla) y la escena de prueba con --auto. No es lógica del juego.
##
## Al final de cada paso del reloj (CombateATB.reloj_avanzado), primero revive a los caídos que se pueda
## (el efecto de líder del 商人, siempre que haya oro) y luego cada personaje listo del equipo, por
## orden, recibe una orden al azar entre las que puede dar, con su propio azar (para no cambiar las
## tiradas del combate): si tiene enemigos al alcance, sobre todo pegarles; si no, sobre todo acercarse
## al más cercano (sin pasar por encima de sus compañeros: Campo.destinos()); una acción que va a un
## compañero (el 技能1 del 商人), a uno al azar de los que tiene a su alcance, él incluido. Los caídos ya no
## reciben órdenes. Como actúa siempre dentro de un paso, la misma semilla da el mismo combate aunque el
## reloj se avance a trozos distintos.

var combate: CombateATB
var azar: Azar
## Cuántas órdenes ha dado y a cuántos ha revivido (para las pruebas).
var ordenes: int = 0
var revividos: int = 0


func _init(combate_a_jugar: CombateATB, semilla: int) -> void:
	combate = combate_a_jugar
	azar = Azar.new(semilla)
	combate.reloj_avanzado.connect(_al_avanzar_el_reloj.unbind(1))


func _al_avanzar_el_reloj() -> void:
	for caida in combate.revivibles():
		if combate.monedas >= caida.precio and combate.revivir(caida.personaje):
			revividos += 1
	for personaje in combate.personajes:
		if combate.puede_actuar(personaje):
			actuar(personaje)


## Da una orden a `personaje` (que tiene que estar listo). Prueba opciones al azar, por sus pesos,
## hasta que una sale; si ninguna puede, espera al paso siguiente.
func actuar(personaje: Unidad) -> void:
	var al_alcance := combate.objetivos_al_alcance(personaje)
	var opciones: Array[Callable] = []
	var pesos: Array[float] = []
	for accion: int in Duelo.Accion.values():
		if not personaje.clase.accion_disponible(combate.duelo_propio(personaje), accion):
			continue
		var peso := 50.0 if accion == Duelo.Accion.BASICO else 15.0
		if combate.necesita_companero(personaje, accion):
			var companeros := combate.companeros_al_alcance(personaje)
			opciones.append(combate.ordenar.bind(personaje, accion, companeros[azar.entero(0, companeros.size() - 1)]))
		elif combate.necesita_objetivo(personaje, accion):
			if al_alcance.is_empty():
				continue
			var objetivo: Unidad = al_alcance[azar.entero(0, al_alcance.size() - 1)]
			opciones.append(combate.ordenar.bind(personaje, accion, objetivo))
		else:
			if accion == Duelo.Accion.DEFINITIVA and not combate.definitiva_disponible(personaje):
				continue
			opciones.append(combate.ordenar.bind(personaje, accion, null))
		pesos.append(peso)
	var destinos := combate.destinos(personaje)
	if not destinos.is_empty():
		opciones.append(combate.mover_personaje.bind(personaje, _destino_hacia_enemigos(personaje, destinos)))
		pesos.append(5.0 if not al_alcance.is_empty() else 120.0)
	while not opciones.is_empty():
		var elegida := azar.sorteo(pesos)
		if (opciones[elegida] as Callable).call():
			ordenes += 1
			return
		opciones.remove_at(elegida)
		pesos.remove_at(elegida)


## De `destinos`, el que deja a `personaje` más cerca de algún enemigo (a igualdad, uno al azar).
func _destino_hacia_enemigos(personaje: Unidad, destinos: Array[Vector2i]) -> Vector2i:
	var mejores: Array[Vector2i] = []
	var menor := -1
	for destino in destinos:
		var distancia := -1
		for enemigo in combate.enemigos:
			if not enemigo.viva():
				continue
			var hasta := Campo.distancia_entre(destino, personaje.tamano, enemigo.esquina, enemigo.tamano)
			if distancia == -1 or hasta < distancia:
				distancia = hasta
		if menor == -1 or distancia < menor:
			menor = distancia
			mejores = [destino]
		elif distancia == menor:
			mejores.append(destino)
	return mejores[azar.entero(0, mejores.size() - 1)]

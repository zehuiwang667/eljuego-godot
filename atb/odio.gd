class_name Odio
extends RefCounted
## El odio (嘲讽值) del combate en tiempo real: cuánto atrae cada personaje a cada enemigo
## (DISENO_ATB.md, «Odio», y las respuestas del 2026-11-21). Un enemigo elige a quién va por sorteo: la
## probabilidad de cada personaje es su odio para ese enemigo / el odio de todo el equipo para él.
##
## El odio de un personaje para un enemigo:
##     odio = max(min(base + 10 · x^1.1, 3 · base) − 5 · casillas, 50 % · base)
##   · base: su 嘲讽值 (tabla 角色 de datos_atb.json; Unidad.odio_base), con lo que le cambie el efecto de
##     líder (el del 荆棘盾兵, −20 %: respuesta L2; Unidad.odio_base_actual()).
##   · x: los golpes seguidos que le lleva dados ahora a ese enemigo. Solo cuentan los que aciertan. x baja 1
##     cada 7,5 s; un golpe nuevo suma 1 y vuelve a empezar la cuenta. El bono es el de los golpes de ahora
##     (T1): con 3 golpes, +33,5; al bajar a 2, +21,4.
##   · primero el tope (3 × base) y luego la distancia (T3); las casillas, en 4 direcciones (|dx| + |dy|) y
##     desde la casilla más cercana de un 2×2 (T2); nunca baja del 50 % de la base (T3).
## Los números salen de la sección 嘲讽 de datos_atb.json. No sabe de tiempo real más que lo que le cuenta
## CombateATB (los golpes y el tiempo que pasa).


## Lo que se lleva de una pareja personaje–enemigo.
class Golpes extends RefCounted:
	## 受击次数: los golpes seguidos que cuentan ahora.
	var seguidos: int = 0
	## Segundos de juego que faltan para que `seguidos` baje 1 (0 si ya no hay golpes).
	var restante: float = 0.0


var _golpes: Dictionary = {}  # Unidad personaje → {Unidad enemigo → Golpes}


# ---------------------------------------------------------------------------------------------
# La fórmula
# ---------------------------------------------------------------------------------------------

## Lo que suben `golpes` golpes seguidos: 受击提升值 × golpes^受击次数指数 (10 · x^1.1). 0 sin golpes.
static func bono_por_golpes(golpes: int) -> float:
	if golpes <= 0:
		return 0.0
	return Datos.num_atb(Datos.A_ODIO, "受击提升值") * pow(float(golpes), Datos.num_atb(Datos.A_ODIO, "受击次数指数"))


## El odio de un personaje de odio base `base` con `golpes` golpes seguidos a un enemigo que está a
## `casillas` casillas (en 4 direcciones): el tope primero, luego la distancia, y nunca menos del mínimo.
static func valor(base: float, golpes: int, casillas: int) -> float:
	var con_golpes := minf(base + bono_por_golpes(golpes), base * Datos.num_atb(Datos.A_ODIO, "上限倍数"))
	var con_distancia := con_golpes - casillas * Datos.num_atb(Datos.A_ODIO, "每格降低")
	return maxf(con_distancia, base * Datos.num_atb(Datos.A_ODIO, "下限比例") / 100.0)


## Las probabilidades que dan unos odios: cada uno / la suma. Si todos son 0 (solo puede pasar con odios
## base de 0, p. ej. una clase de un mod sin su fila en 角色), todos igual.
static func probabilidades_de(odios: Array[float]) -> Array[float]:
	var total := 0.0
	for valor_odio in odios:
		total += maxf(valor_odio, 0.0)
	var resultado: Array[float] = []
	for valor_odio in odios:
		resultado.append(maxf(valor_odio, 0.0) / total if total > 0.0 else 1.0 / odios.size())
	return resultado


## Para enseñarlas: las probabilidades en % enteros que suman 100, por el método del mayor resto (como el
## ejemplo del PDF: 130/200/80/110 → 25/39/15/21, aunque 200/520 sea un 38,46 %). (Decisión mía: es como
## salen los números del ejemplo.)
static func porcentajes_enteros(probabilidades: Array[float]) -> Array[int]:
	var enteros: Array[int] = []
	var restos: Array[float] = []
	var repartidos := 0
	for probabilidad in probabilidades:
		var porcentaje := probabilidad * 100.0
		var entero := floori(porcentaje + CombateATB.MARGEN)
		enteros.append(entero)
		# Redondeados, para que dos restos que solo difieren por los decimales de la cuenta sean iguales
		# y el orden de abajo sea un orden de verdad (comparar con margen no lo es).
		restos.append(snappedf(porcentaje - entero, CombateATB.MARGEN))
		repartidos += entero
	if probabilidades.is_empty():
		return enteros
	# Lo que falta hasta 100 va, de uno en uno, a los de mayor resto (a igualdad, al primero).
	var orden: Array[int] = []
	orden.assign(range(probabilidades.size()))
	orden.sort_custom(func(a: int, b: int) -> bool: return restos[a] > restos[b] or (restos[a] == restos[b] and a < b))
	for i in clampi(100 - repartidos, 0, orden.size()):
		enteros[orden[i]] += 1
	return enteros


# ---------------------------------------------------------------------------------------------
# Lo que pasa en el combate
# ---------------------------------------------------------------------------------------------

## Un golpe de `personaje` que acertó a `enemigo`: un golpe seguido más y vuelve a empezar la cuenta.
func registrar_golpe(personaje: Unidad, enemigo: Unidad) -> void:
	var golpes := _de(personaje, enemigo, true)
	golpes.seguidos += 1
	golpes.restante = Datos.num_atb(Datos.A_ODIO, "受击次数衰减秒数")


## Pasan `segundos` de juego: cada pareja con golpes pierde uno cada 7,5 s sin golpes nuevos. Lo que
## queda a menos de CombateATB.MARGEN de acabar cuenta como acabado (como los enfriamientos).
func avanzar(segundos: float) -> void:
	var cada := Datos.num_atb(Datos.A_ODIO, "受击次数衰减秒数")
	for de_personaje: Dictionary in _golpes.values():
		for golpes: Golpes in de_personaje.values():
			var queda := segundos
			while golpes.seguidos > 0 and queda > CombateATB.MARGEN:
				if golpes.restante > queda + CombateATB.MARGEN:
					golpes.restante -= queda
					break
				queda -= golpes.restante
				golpes.seguidos -= 1
				golpes.restante = cada if golpes.seguidos > 0 else 0.0


## Se olvida lo de una unidad que ha caído (personaje o enemigo).
func quitar(unidad: Unidad) -> void:
	_golpes.erase(unidad)
	for de_personaje: Dictionary in _golpes.values():
		de_personaje.erase(unidad)


func golpes_seguidos(personaje: Unidad, enemigo: Unidad) -> int:
	var golpes := _de(personaje, enemigo, false)
	return golpes.seguidos if golpes != null else 0


## Segundos que faltan para que bajen los golpes seguidos de la pareja (0 si no tiene).
func segundos_para_bajar(personaje: Unidad, enemigo: Unidad) -> float:
	var golpes := _de(personaje, enemigo, false)
	return golpes.restante if golpes != null else 0.0


## El odio de `personaje` para `enemigo` ahora (los dos en el campo).
func odio(personaje: Unidad, enemigo: Unidad) -> float:
	return valor(personaje.odio_base_actual(), golpes_seguidos(personaje, enemigo), Campo.distancia(personaje, enemigo))


## El odio de cada uno de `candidatos` para `enemigo`, en el mismo orden.
func odios(enemigo: Unidad, candidatos: Array[Unidad]) -> Array[float]:
	var lista: Array[float] = []
	for personaje in candidatos:
		lista.append(odio(personaje, enemigo))
	return lista


## La probabilidad de cada uno de `candidatos` de ser el elegido de `enemigo`, en el mismo orden.
func probabilidades(enemigo: Unidad, candidatos: Array[Unidad]) -> Array[float]:
	return probabilidades_de(odios(enemigo, candidatos))


## A quién va `enemigo` de entre `candidatos` (los personajes en pie): sorteo con los odios de pesos
## (Azar.sorteo(): una tirada entre 0 y la suma de los odios). Con uno solo no hay nada que sortear y no
## se tira el dado. null si no hay ninguno.
func elegir(enemigo: Unidad, candidatos: Array[Unidad], azar: Azar) -> Unidad:
	if candidatos.is_empty():
		return null
	if candidatos.size() == 1:
		return candidatos[0]
	var pesos := odios(enemigo, candidatos)
	var total := 0.0
	for peso in pesos:
		total += maxf(peso, 0.0)
	if total <= 0.0:
		pesos = probabilidades_de(pesos)
	return candidatos[azar.sorteo(pesos)]


func _de(personaje: Unidad, enemigo: Unidad, crear: bool) -> Golpes:
	var de_personaje: Dictionary = _golpes.get(personaje, {})
	var golpes: Golpes = de_personaje.get(enemigo)
	if golpes == null and crear:
		golpes = Golpes.new()
		de_personaje[enemigo] = golpes
		_golpes[personaje] = de_personaje
	return golpes

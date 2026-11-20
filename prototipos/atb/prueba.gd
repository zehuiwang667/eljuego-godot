extends SceneTree
## Prueba sin pantalla del prototipo: muchas batallas con el piloto automático; todas tienen que
## terminar, sin errores. Saca también cuánto gana un jugador que juega «sin pensar».
##   Godot --headless --path prototipos/atb --script res://prueba.gd

const Batalla := preload("res://batalla.gd")
const Piloto := preload("res://piloto.gd")
const RECT := Rect2(40, 104, 1200, 450)
const PASO := 1.0 / 30.0
const POR_COMBINACION := 10


func _init() -> void:
	var sin_terminar := 0
	var resumen := {}  # "2对3" -> [batallas, victorias, segundos de juego]
	for semilla in 24 * POR_COMBINACION:
		var b := Batalla.new()
		var combinacion := semilla / POR_COMBINACION
		b.ajustes["guerreros"] = 1 + combinacion % 4
		b.ajustes["enemigos"] = 1 + combinacion / 4
		b.empezar(RECT, semilla)
		var segundos := 0.0
		while not b.terminado and segundos < 900.0:
			for u in b.unidades:
				if u.es_jugador():
					Piloto.jugar(b, u)
			b.avanzar(PASO)
			segundos += PASO
		var clave := "%d对%d" % [b.ajustes["guerreros"], b.ajustes["enemigos"]]
		if not b.terminado:
			sin_terminar += 1
			print("SIN TERMINAR: semilla %d (%s)" % [semilla, clave])
			continue
		var fila: Array = resumen.get(clave, [0, 0, 0.0])
		fila[0] += 1
		if b.victoria:
			fila[1] += 1
		fila[2] += b.tiempo_de_juego
		resumen[clave] = fila
	for clave in resumen:
		var fila: Array = resumen[clave]
		print("%s: gana %d de %d, %.0f s de juego de media" % [clave, fila[1], fila[0], fila[2] / fila[0]])
	print("TERMINADAS: %d, SIN TERMINAR: %d" % [24 * POR_COMBINACION - sin_terminar, sin_terminar])
	quit(1 if sin_terminar > 0 else 0)

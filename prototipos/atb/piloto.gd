extends RefCounted
## Jugador automático muy simple, para la prueba sin pantalla y las capturas (--auto). No juega
## bien: solo sirve para que pasen cosas.

const Batalla := preload("res://batalla.gd")
const Unidad := preload("res://unidad.gd")
const N := preload("res://numeros.gd")


static func jugar(b: Batalla, u: Unidad) -> void:
	if b.puede_actuar(u) != "":
		return
	var enemigo := b.enemigo_mas_cercano(u)
	if enemigo == null:
		return
	if u.vida < u.vida_max * 0.35 and b.pociones > 0:
		b.ordenar_pocion(u)
	elif u.energia >= N.ENERGIA_MAX:
		b.ordenar_definitiva(u)
	elif b.en_alcance(u, enemigo):
		if u.capas >= 2:
			b.ordenar_habilidad_2(u, enemigo)
		else:
			b.ordenar_basico(u, enemigo)
	elif u.capas == 0 and u.posicion.distance_to(enemigo.posicion) > b.paso_max_px() * 2.0:
		b.ordenar_habilidad_1(u)
	else:
		b.ordenar_mover(u, b.punto_para_alcanzar(u, enemigo))

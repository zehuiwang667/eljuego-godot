class_name IAATB
extends RefCounted
## Cómo actúa un enemigo en el combate en tiempo real. Es una mezcla de la IA de ahora y de la nueva
## (la duda A1 la dejó el usuario en manos de Claude: «puedes hacer una mezcla»):
##   · A QUIÉN: cada vez que va a actuar sortea a quién va por odio (CombateATB.elegir_objetivo(), Odio;
##     respuesta T4 del usuario). Con un solo personaje en pie no se tira el dado. Todos los niveles de
##     IA sortean igual: cuánto les influye el odio según su nivel (0–5) va con la IA nueva (fase 11).
##   · QUÉ hace: lo decide la IA de ahora (IAEnemigo, niveles 1–5) en su duelo con ese personaje, una vez
##     por acción, como si fuera su turno (Duelo.decidir_jugada_enemigo()).
##   · ADÓNDE: si lo decidido pega y el objetivo no está a su alcance, en vez de pegar se acerca por el
##     camino más corto (Campo.paso_hacia()); si no puede ni moverse ni pegar, espera sin gastar el
##     enfriamiento y se guarda a quién va y lo que decidió (Unidad.objetivo, Unidad.jugada_pendiente):
##     no vuelve a sortear, pensar ni tirar dados hasta que pueda hacerlo (T4). Si su objetivo cae mientras
##     espera, sortea y decide otra vez (decisión mía: lo decidido era contra ese personaje).
## 敌人_忍住大招 (aguantar la definitiva) cuenta las decisiones del propio enemigo hasta la IA nueva
## (fase 11). Retirarse, kitear, colocarse, el nivel 0 y las etiquetas, también en la fase 11.


## Que actúe `unidad`, un enemigo listo de `combate`. true si gastó su acción (usó una habilidad o se
## movió); false si espera.
static func actuar(combate: CombateATB, unidad: Unidad) -> bool:
	var objetivo := combate.objetivo_de(unidad)
	if objetivo == null or unidad.jugada_pendiente == Unidad.SIN_JUGADA:
		objetivo = combate.elegir_objetivo(unidad)
		unidad.objetivo = objetivo
		unidad.jugada_pendiente = Unidad.SIN_JUGADA
		if objetivo == null:
			return false
		unidad.jugada_pendiente = combate.duelo_entre(objetivo, unidad).decidir_jugada_enemigo()
	var duelo := combate.duelo_entre(objetivo, unidad)
	var enemigo := unidad.enemigo
	var casilla := unidad.jugada_pendiente as Enemigo.Casilla
	# Por si acaso, como al final de 敌人决定行动(): si lo decidido ya no se puede usar, el golpe normal.
	if not enemigo.puede_usar(enemigo.habilidad_de(casilla)):
		casilla = Enemigo.Casilla.GOLPE
	if not IAEnemigo.new(duelo).es_ataque(enemigo.habilidad_de(casilla)) or combate.campo.alcanza(unidad, objetivo):
		unidad.jugada_pendiente = Unidad.SIN_JUGADA
		duelo.ejecutar_jugada_enemigo(casilla)
		return true
	var destino := combate.campo.paso_hacia(unidad, objetivo)
	if destino == unidad.esquina:
		return false
	unidad.jugada_pendiente = Unidad.SIN_JUGADA
	combate.mover_unidad(unidad, destino)
	return true

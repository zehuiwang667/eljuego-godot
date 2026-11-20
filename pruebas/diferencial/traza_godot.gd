extends Node
## Lado Godot de la prueba diferencial (la lanza pruebas/diferencial/comparar.py; ver ese archivo).
## Juega los escenarios de un JSON con el port y escribe una traza: el enemigo generado y, tras
## cada acción del jugador, el estado, lo que la IA calculaba justo antes de su turno («sondas») y
## los textos en los tres idiomas. comparar.py hace lo mismo con las funciones reales de eljuego.py
## y compara las dos trazas.
##
##     Godot --headless --path . res://pruebas/diferencial/traza_godot.tscn -- --escenarios=<json> --salida=<json>

const SEPARADOR_ESTADOS := TextoEstado.SEPARADOR_ESTADOS


## La misma secuencia de tiradas que la clase AzarComun de comparar.py: si el port pide una tirada
## de más, de menos o en otro orden que el original, las trazas dejan de coincidir.
class AzarComun extends Azar:
	var estado: int = 0

	func _init(semilla: int = 0) -> void:
		estado = semilla

	func _siguiente() -> int:
		estado = (estado * 1103515245 + 12345) % 2147483648
		return estado >> 8

	func entero(minimo: int, maximo: int) -> int:
		return minimo + _siguiente() % (maximo - minimo + 1)

	func real(minimo: float, maximo: float) -> float:
		return minimo + (maximo - minimo) * (_siguiente() / 8388608.0)


func _ready() -> void:
	var ruta_escenarios := ""
	var ruta_salida := ""
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--escenarios="):
			ruta_escenarios = argumento.trim_prefix("--escenarios=")
		elif argumento.begins_with("--salida="):
			ruta_salida = argumento.trim_prefix("--salida=")
	var escenarios: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta_escenarios))
	if not (escenarios is Array) or ruta_salida.is_empty():
		push_error("traza_godot: faltan --escenarios=<json> y --salida=<json>, o el JSON no es una lista")
		get_tree().quit(2)
		return
	Idioma.marcar_colores = false
	var traza: Array = []
	for escenario: Dictionary in escenarios:
		traza.append(_jugar(escenario))
	var archivo := FileAccess.open(ruta_salida, FileAccess.WRITE)
	if archivo == null:
		push_error("traza_godot: no puedo escribir %s" % ruta_salida)
		get_tree().quit(2)
		return
	archivo.store_string(JSON.stringify(traza, "", false, true))
	archivo.close()
	print("traza_godot: %d escenarios escritos en %s" % [traza.size(), ruta_salida])
	get_tree().quit(0)


## Juega un escenario. Si viene «rebalanceado», cambia en memoria los números de balance de Datos
## mientras dura (los mismos que comparar.py cambia en el original) y luego los deja como estaban.
func _jugar(escenario: Dictionary) -> Dictionary:
	var ajustes: Dictionary = escenario.get("ajustes", {})
	var anteriores := {}
	for seccion: String in ajustes:
		var datos_seccion: Dictionary = Datos.juego[seccion]
		for clave: String in ajustes[seccion]:
			anteriores[[seccion, clave]] = datos_seccion[clave]
			datos_seccion[clave] = ajustes[seccion][clave]
	var traza := _jugar_combate(escenario)
	for donde: Array in anteriores:
		Datos.juego[donde[0]][donde[1]] = anteriores[donde]
	return traza


func _jugar_combate(escenario: Dictionary) -> Dictionary:
	var azar := AzarComun.new(int(escenario["semilla"]))
	# Una clase avanzada, como en el juego: su clase original y luego el 转职.
	var clase: String = escenario.get("clase", Jugador.CLASE_GUERRERO)
	var jugador := Jugador.crear(Jugador.clase_original(clase))
	var niveles: Array = escenario["niveles"]
	for ranura in niveles.size():
		jugador.niveles[ranura] = int(niveles[ranura])
	jugador.pasiva_1_desbloqueada = escenario["pasiva_1"]
	jugador.pasiva_2_desbloqueada = escenario["pasiva_2"]
	jugador.pre_avanzada_desbloqueada = escenario["pre_avanzada"]
	jugador.extra_vida = float(escenario["vida_extra"])
	jugador.extra_prob_critico = float(escenario.get("critico_extra", 0))
	jugador.actualizar_stats_finales()
	jugador.actualizar_habilidades()
	jugador.vida = jugador.vida_maxima()
	if clase != jugador.clase:
		# El 转职 es en el entrenamiento, con la vida que tenga (ver VIDA_AL_EVOLUCIONAR en comparar.py).
		jugador.vida = jugador.vida_maxima() * float(escenario.get("vida_al_evolucionar", 1.0))
		jugador.evolucionar(clase)
	jugador.energia = float(escenario["energia"])

	var enemigo := Enemigo.generar(azar, int(escenario["piso"]), escenario["nombre"], float(escenario["mejora"]), escenario["tipo"])
	# Energía inicial del escenario (en el juego siempre es 0; ver ENERGIAS_ENEMIGO en comparar.py).
	enemigo.energia = float(escenario.get("energia_enemigo", 0))
	var generado := {
		"vida_max": enemigo.vida_max,
		"ataque": enemigo.ataque,
		"defensa": enemigo.defensa,
		"precision": enemigo.precision,
		"prob_critico": enemigo.prob_critico,
		"dano_critico": enemigo.dano_critico,
		"energia_max": enemigo.energia_max,
		"nivel_ia": enemigo.nivel_ia,
		"habilidades": enemigo.habilidades,
		"valores_habilidad": jugador.valores_habilidad,
		"ataque_jugador": jugador.ataque,
		"defensa_jugador": jugador.defensa,
		"vida_jugador": jugador.vida,
		"clase_jugador": jugador.clase,
		"vida_max_jugador": jugador.vida_maxima(),
		"energia_por_basico": jugador.energia_por_basico,
	}

	var combate := Combate.new(jugador, azar)
	# El turno del enemigo se resuelve a mano para poder sondear su IA justo antes.
	combate.turno_enemigo_automatico = false
	var mensajes: Array[Dictionary] = []
	combate.mensaje.connect(func(texto: Dictionary) -> void: mensajes.append(texto))
	# El original, con 敌人智能_显示对策 encendido, imprime la frase de la contramedida entre los
	# mensajes del turno; aquí llega por su propia señal.
	combate.contramedida_ia.connect(func(texto: Dictionary) -> void: mensajes.append(texto))
	# Nivel de IA: el del escenario o, si es 0, el que le tocó al generarlo.
	combate.empezar(enemigo, int(escenario.get("nivel_ia", 0)))
	var pasos: Array = []
	for accion: Variant in escenario["acciones"]:
		if not combate.en_curso():
			break
		mensajes.clear()
		var hecho := combate.accion_jugador(int(accion))
		var sondas := {}
		var frases: Array[Dictionary] = []
		if combate.fase == Combate.Fase.TURNO_ENEMIGO:
			sondas = _sondear(combate, frases)
			combate.resolver_turno_enemigo()
		var resultado := "sigue"
		if not hecho:
			resultado = "rechazada"
		elif combate.fase == Combate.Fase.TERMINADO:
			resultado = "victoria" if combate.victoria else "derrota"
		pasos.append({"resultado": resultado, "estado": _estado(combate), "sondas": sondas, "textos": _textos(combate, mensajes, frases)})
	return {"id": escenario["id"], "generado": generado, "nivel_ia": enemigo.nivel_ia, "pasos": pasos}


## Mismas claves que estado() de comparar.py. El estado de las clases que no son la del jugador va a
## 0 (en el original, sus variables globales siguen a 0).
func _estado(combate: Combate) -> Dictionary:
	var j := combate.jugador
	var e := combate.enemigo
	var guerrero := combate.clase as Guerrero
	var tanque := combate.clase as Tanque
	var asesino := combate.clase as Asesino
	var escudero := combate.clase as EscuderoDeEspinas
	return {
		"vida": j.vida,
		"escudo": j.escudo,
		"energia": j.energia,
		"ataque": j.ataque,
		"defensa": j.defensa,
		"ataque_combate": combate.clase.ataque_en_combate(j),
		"defensa_combate": combate.clase.defensa_en_combate(j),
		"capas": guerrero.capas if guerrero != null else 0,
		"bono_definitiva": guerrero.bono_definitiva if guerrero != null else 0.0,
		"reduccion_tanque": tanque.reduccion_proximo_golpe if tanque != null else 0.0,
		"capas_asesino": asesino.capas_pasiva_1 if asesino != null else 0,
		"bono_critico_asesino": asesino.bono_dano_critico if asesino != null else 0.0,
		"reduccion_asesino": asesino.reduccion_pasiva_2 if asesino != null else 0.0,
		"capas_escudero": escudero.capas_habilidad_2 if escudero != null else 0,
		"turnos_escudero": escudero.turnos_habilidad_2 if escudero != null else 0,
		"enfriamiento_escudero": escudero.enfriamiento_pasiva_1 if escudero != null else 0,
		"prob_critico_combate": combate.clase.prob_critico_en_combate(j),
		"dano_critico_combate": combate.clase.dano_critico_en_combate(j),
		# Lo que dura toda la partida (el 突破 del Asesino).
		"criticos_seguidos": j.asesino_criticos_seguidos,
		"evolucion_asesino": j.asesino_evolucion,
		"vida_enemigo": e.vida,
		"escudo_enemigo": e.escudo,
		"energia_enemigo": e.energia,
		"ataque_enemigo": e.ataque_en_combate(),
		"sed_de_sangre": e.turnos_sed_de_sangre,
		"enfriamiento": e.enfriamiento_endurecerse,
		"prob_recuperarse": e.prob_recuperarse,
		"proporcion_golpe_fuerte": e.proporcion_golpe_fuerte,
		"definitiva_aguantada": e.definitiva_aguantada,
	}


## Lo que calcula la IA en este momento (justo antes del turno del enemigo), con las funciones que
## no tiran dados. Mismas claves que sondear() de comparar.py. En `frases` deja la explicación
## {zh, es, en} de la revisión de cada casilla.
func _sondear(combate: Combate, frases: Array[Dictionary]) -> Dictionary:
	var ia := IAEnemigo.new(combate.duelo)
	var e := combate.enemigo
	var por_habilidad: Array[Dictionary] = []
	for habilidad in e.habilidades:
		por_habilidad.append({
			"puede": e.puede_usar(habilidad),
			"dano": ia.dano_al_jugador(habilidad),
			"acierto": ia.prob_acierto(habilidad),
			"esperado_4": ia.dano_esperado(habilidad, false),
			"esperado_5": ia.dano_esperado(habilidad, true),
			"tras_salvarse": ia.vida_tras_salvarse(habilidad),
			"desperdicio": ia.curarse_es_desperdicio(habilidad),
			"es_ataque": ia.es_ataque(habilidad),
			"es_pesado": ia.es_golpe_pesado(habilidad),
		})
	var amenaza_nivel_5 := ia.amenaza_del_jugador(true)
	var sondas := {
		"golpe_basico": ia.dano_basico_del_jugador(),
		"cargando": ia.esta_cargando_definitiva(),
		"esperar_un_turno": ia.esperar_un_turno(),
		"esperar_o_golpear": ia.esperar_o_golpear(),
		"por_habilidad": por_habilidad,
		"nivel_4": _sondear_nivel(ia, ia.amenaza_del_jugador(false), false),
		"nivel_5": _sondear_nivel(ia, amenaza_nivel_5, true),
	}
	var escudero := combate.clase as EscuderoDeEspinas
	if escudero != null:
		# Mismas claves que sondear() de comparar.py: lo que la IA de nivel 5 calcula de las espinas.
		var coste: Array[float] = []
		var provoca: Array[bool] = []
		for habilidad in e.habilidades:
			coste.append(escudero.coste_de_espinas(ia, habilidad))
			provoca.append(escudero.provoca_espinas(ia, habilidad))
		sondas["espinas"] = {
			"coste": coste,
			"provoca": provoca,
			"sin_espinas": escudero.ataque_sin_espinas(ia),
			"estallido": escudero.dano_de_estallido(combate.jugador),
		}
	# 对策检查() de cada casilla; apunta la explicación en el enemigo, que luego se restaura.
	var explicacion := e.explicacion_contramedida
	var revision: Array[int] = []
	for casilla: int in Enemigo.Casilla.values():
		e.explicacion_contramedida = {}
		revision.append(ia.revisar_jugada(casilla, amenaza_nivel_5))
		frases.append(e.explicacion_contramedida)
	e.explicacion_contramedida = explicacion
	sondas["revision"] = revision
	return sondas


func _sondear_nivel(ia: IAEnemigo, amenaza: float, mira_clase: bool) -> Dictionary:
	return {
		"amenaza": amenaza,
		"compensa_arder": ia.compensa_arder(amenaza),
		"mas_danina": ia.casilla_mas_danina(mira_clase, false),
		"mas_danina_con_autodestruccion": ia.casilla_mas_danina(mira_clase, true),
		"rematar": ia.rematar(mira_clase),
		"salvarse": ia.salvarse(amenaza, mira_clase),
		"toca_definitiva": ia.toca_definitiva(amenaza),
		"toca_guardar_energia": ia.toca_guardar_energia(mira_clase),
		"conviene_parar": ia.conviene_parar(amenaza),
		"toca_sed_de_sangre": ia.toca_sed_de_sangre(amenaza, mira_clase),
		"ataque_mas_doloroso": ia.ataque_mas_doloroso(amenaza),
	}


func _textos(combate: Combate, mensajes: Array[Dictionary], frases: Array[Dictionary]) -> Dictionary:
	var estado_jugador := Idioma.unir(combate.clase.textos_estado(combate.duelo), SEPARADOR_ESTADOS)
	var estado_enemigo := Idioma.unir(TextoEstado.estados_enemigo(combate.enemigo), SEPARADOR_ESTADOS)
	var descripciones: Array[Dictionary] = []
	for habilidad in combate.enemigo.habilidades:
		descripciones.append(TextoEstado.descripcion_habilidad_enemigo(combate.enemigo, habilidad))
	var textos := {}
	for codigo in Idioma.CODIGOS:
		var lineas := PackedStringArray()
		for mensaje in mensajes:
			lineas.append(mensaje[codigo])
		var habilidades: Array[String] = []
		for descripcion in descripciones:
			habilidades.append(descripcion[codigo])
		var revision: Array[String] = []
		for frase in frases:
			revision.append(frase.get(codigo, ""))
		textos[codigo] = {
			"mensajes": "\n".join(lineas),
			"estado_jugador": estado_jugador[codigo],
			"estado_enemigo": estado_enemigo[codigo],
			"habilidades": habilidades,
			"revision": revision,
		}
	return textos

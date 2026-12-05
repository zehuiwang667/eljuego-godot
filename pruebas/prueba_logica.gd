extends Node
## Comprobaciones automáticas de la lógica de combate. Se lanza sin ventana:
##     Godot --headless --path . res://pruebas/prueba_logica.tscn
## Sale con código 0 si todo va bien y 1 si algo falla. Cada número esperado está calculado a
## mano a partir de las fórmulas de REGLAS.md y de los valores de datos_juego.json.

const SLIME := "史莱姆"
const HABILIDADES_BASICAS: Array[String] = [HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.GOLPE_FUERTE, HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.DEFINITIVA]
const TOLERANCIA := 0.0001

## Lo que queda del daño tras la defensa del Guerrero (45) y la del enemigo de prueba (50).
const RESTO_GUERRERO := 1.0 - 45.0 / 195.0
const RESTO_ENEMIGO := 0.75
## Con dos capas el Guerrero tiene 54 de defensa (45 + 2 × 4,5).
const RESTO_GUERRERO_DOS_CAPAS := 1.0 - 54.0 / 204.0
## Lo que deja pasar la defensa del Tanque (80).
const RESTO_TANQUE := 1.0 - 80.0 / 230.0
## Lo que deja pasar la defensa del Asesino (40).
const RESTO_ASESINO := 1.0 - 40.0 / 190.0

# Enemigos de prueba para la IA: [golpe, golpe fuerte, recuperación, definitiva].
const CON_ENDURECERSE: Array[String] = [HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.GOLPE_FUERTE, HabilidadesEnemigo.ENDURECERSE, HabilidadesEnemigo.DEFINITIVA]
const CON_ABSORBER: Array[String] = [HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.GOLPE_FUERTE, HabilidadesEnemigo.ABSORBER, HabilidadesEnemigo.DEFINITIVA]
const CON_SED_DE_SANGRE: Array[String] = [HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.SED_DE_SANGRE, HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.ULTRADEFINITIVA]
const CON_AUTODESTRUCCION: Array[String] = [HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.GOLPE_FUERTE, HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.AUTODESTRUCCION]
const CON_ARDER_JUNTOS: Array[String] = [HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.GOLPE_FUERTE, HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.ARDER_JUNTOS]
## Tirada del «fallo» de los niveles 4 y 5 (la primera entera de cada decisión): con más de 10, calcula.
const NO_FALLA := 50
const C_GOLPE := Enemigo.Casilla.GOLPE
const C_FUERTE := Enemigo.Casilla.GOLPE_FUERTE
const C_RECUPERACION := Enemigo.Casilla.RECUPERACION
const C_DEFINITIVA := Enemigo.Casilla.DEFINITIVA

var _comprobaciones: int = 0
var _fallos: Array[String] = []
var _seccion: String = ""


## Azar con las tiradas escritas a mano: cada tirada saca el siguiente valor de su cola.
class AzarGuion extends Azar:
	var enteros: Array[int] = []
	var reales: Array[float] = []
	var sin_guion: int = 0  ## Tiradas pedidas con la cola vacía.

	func entero(minimo: int, _maximo: int) -> int:
		if enteros.is_empty():
			sin_guion += 1
			return minimo
		return enteros.pop_front()

	func real(minimo: float, _maximo: float) -> float:
		if reales.is_empty():
			sin_guion += 1
			return minimo
		return reales.pop_front()

	func guion(nuevos_enteros: Array[int], nuevos_reales: Array[float]) -> void:
		enteros.append_array(nuevos_enteros)
		reales.append_array(nuevos_reales)


## Un combate montado para probar: jugador nuevo (Guerrero, si no se pide otra clase) contra un
## enemigo de stats fijos.
class Banco extends RefCounted:
	var azar := AzarGuion.new()
	var jugador: Jugador
	var enemigo: Enemigo
	var combate: Combate
	var guerrero: Guerrero  ## null si la clase es otra
	var tanque: Tanque  ## null si la clase es otra
	var asesino: Asesino  ## null si la clase es otra
	var escudero: EscuderoDeEspinas  ## null si la clase es otra
	var mensajes: Array[Dictionary] = []
	var contramedidas: Array[Dictionary] = []  ## Avisos de depuración de la IA de nivel 5.
	var eventos: Array[String] = []

	func _init(habilidades: Array[String], turno_enemigo_automatico: bool = false, nivel_ia: int = 1,
			clase_zh: String = Jugador.CLASE_GUERRERO) -> void:
		jugador = Jugador.crear(clase_zh)
		enemigo = enemigo_de_prueba(habilidades)
		combate = Combate.new(jugador, azar)
		combate.turno_enemigo_automatico = turno_enemigo_automatico
		combate.mensaje.connect(_al_mensaje)
		combate.combate_iniciado.connect(_al_evento.bind("iniciado"))
		combate.turno_jugador_iniciado.connect(_al_evento_numerado.bind("turno_jugador"))
		combate.turno_enemigo_iniciado.connect(_al_evento_numerado.bind("turno_enemigo"))
		combate.ronda_terminada.connect(_al_evento_numerado.bind("ronda_terminada"))
		combate.combate_terminado.connect(_al_terminar)
		combate.contramedida_ia.connect(_al_avisar_contramedida)
		combate.empezar(enemigo, nivel_ia)
		guerrero = combate.clase as Guerrero
		tanque = combate.clase as Tanque
		asesino = combate.clase as Asesino
		escudero = combate.clase as EscuderoDeEspinas

	## El enemigo de stats fijos de las pruebas: 200 de vida, 50 de ataque, defensa y precisión, 10 de
	## crítico y 200 de daño crítico, 100 de energía máxima.
	static func enemigo_de_prueba(habilidades: Array[String]) -> Enemigo:
		var enemigo := Enemigo.new()
		enemigo.nombre = SLIME
		enemigo.vida_max = 200.0
		enemigo.vida = 200.0
		enemigo.ataque_base = 50.0
		enemigo.ataque = 50.0
		enemigo.defensa_base = 50.0
		enemigo.defensa = 50.0
		enemigo.precision_base = 50.0
		enemigo.precision = 50.0
		enemigo.prob_critico_base = 10.0
		enemigo.prob_critico = 10.0
		enemigo.dano_critico_base = 200.0
		enemigo.dano_critico = 200.0
		enemigo.energia_max = 100.0
		enemigo.habilidades.assign(habilidades)
		return enemigo

	func _al_mensaje(texto: Dictionary) -> void:
		mensajes.append(texto)

	func _al_avisar_contramedida(texto: Dictionary) -> void:
		contramedidas.append(texto)

	func _al_evento(nombre: String) -> void:
		eventos.append(nombre)

	func _al_evento_numerado(numero: int, nombre: String) -> void:
		eventos.append("%s %d" % [nombre, numero])

	func _al_terminar(victoria: bool) -> void:
		eventos.append("terminado " + ("victoria" if victoria else "derrota"))

	## Los mensajes emitidos desde la última llamada, en un idioma.
	func leer(codigo: String) -> Array[String]:
		var textos: Array[String] = []
		for mensaje in mensajes:
			textos.append(mensaje[codigo])
		mensajes.clear()
		return textos

	## El enemigo juega su turno eligiendo el golpe normal y fallándolo (precisión 50, tirada 100).
	func turno_enemigo_en_blanco() -> void:
		azar.guion([100], [0.0])
		combate.resolver_turno_enemigo()
		mensajes.clear()


func _ready() -> void:
	Idioma.marcar_colores = false
	# Con `-- --solo=texto1,texto2` solo se pasan las secciones cuyo nombre de función contiene alguno (para
	# ir más deprisa mientras se programa; la pasada que vale es la entera). Las dos de los textos van siempre.
	var solo := _secciones_pedidas()
	var secciones: Array[Callable] = [
		_probar_datos,
		_probar_formulas,
		_probar_azar,
		_probar_textos,
		_probar_jugador,
		_probar_generacion_de_enemigos,
		_probar_golpe_basico,
		_probar_duelo,
		_probar_guerrero,
		_probar_tanque,
		_probar_asesino,
		_probar_evolucion_del_asesino,
		_probar_evolucion,
		_probar_escudero,
		_probar_dano_extra,
		_probar_ia,
		_probar_ia_nivel_2,
		_probar_ia_nivel_3,
		_probar_ia_calculos,
		_probar_ia_nivel_4,
		_probar_ia_nivel_5,
		_probar_ia_en_combate,
		_probar_ia_contra_el_tanque,
		_probar_ia_contra_el_asesino,
		_probar_ia_contra_el_escudero,
		_probar_habilidades_enemigas,
		_probar_flujo,
		_probar_texto_de_estado,
		_probar_combates_al_azar,
		_probar_datos_atb,
		_probar_registro,
		_probar_campo,
		_probar_unidades,
		_probar_odio,
		_probar_combate_atb,
		_probar_movimiento_atb,
		_probar_espera_atb,
		_probar_equipo_atb,
		_probar_objetivo_atb,
		_probar_caidas_en_equipo_atb,
		_probar_lider_atb,
		_probar_final_atb,
		_probar_derrota_forzada_atb,
		_probar_efectos_en_segundos,
		_probar_clases_en_segundos,
		_probar_ia_en_segundos_contra_el_escudero,
		_probar_areas_atb,
		_probar_lideres_fase_9,
		_probar_encuentros,
		_probar_combates_atb_al_azar,
		_probar_combates_atb_en_equipo,
		_probar_combates_atb_varias_clases,
		_probar_revision_atb,
		_probar_revision_fase_8,
		_probar_revision_fase_9,
		_probar_blindado,
		_probar_blindado_cargas,
		_probar_blindado_definitiva,
		_probar_blindado_pasivas_y_lider,
		_probar_ia_contra_el_blindado,
		_probar_combates_atb_con_el_blindado,
		_probar_revision_fase_10,
		_probar_velocidad_que_cambia,
		_probar_berserker,
		_probar_berserker_golpes,
		_probar_berserker_pasivas_y_lider,
		_probar_ia_contra_el_berserker,
		_probar_combates_atb_con_el_berserker,
		_probar_ganchos_del_caballero,
		_probar_caballero,
		_probar_caballero_formas,
		_probar_caballero_definitivas,
		_probar_caballero_lider,
		_probar_combates_atb_con_el_caballero,
		_probar_ganchos_de_gagagugu,
		_probar_gagagugu,
		_probar_gagagugu_finta_y_pasivas,
		_probar_gagagugu_definitiva,
		_probar_gagagugu_lider,
		_probar_combates_atb_con_el_gagagugu,
		_probar_ganchos_del_artista_marcial,
		_probar_artista_marcial,
		_probar_artista_marcial_combo,
		_probar_artista_marcial_pasivas,
		_probar_artista_marcial_lider,
		_probar_combates_atb_con_el_artista,
		_probar_mercader_en_los_datos,
		_probar_ganchos_del_mercader,
		_probar_companeros_del_mercader,
		_probar_mercader,
		_probar_mercader_curar,
		_probar_mercader_recompensa,
		_probar_mercader_avanzada,
		_probar_mercader_revivir,
		_probar_combates_atb_con_el_mercader,
	]
	for seccion in secciones:
		if solo.is_empty() or solo.any(func(texto: String) -> bool: return seccion.get_method().contains(texto)):
			seccion.call()
	_probar_textos_sin_huecos()
	_probar_claves_del_codigo()
	print("")
	var parcial := "" if solo.is_empty() else " (SOLO %s)" % ",".join(PackedStringArray(solo))
	if _fallos.is_empty():
		print("RESULTADO%s: TODO BIEN (%d comprobaciones)" % [parcial, _comprobaciones])
	else:
		print("RESULTADO%s: %d FALLOS de %d comprobaciones" % [parcial, _fallos.size(), _comprobaciones])
		for fallo in _fallos:
			print("  FALLO  " + fallo)
	get_tree().quit(0 if _fallos.is_empty() else 1)


# ---------------------------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------------------------

## Las secciones pedidas con `--solo=` (después de `--` en la línea de órdenes); vacío = todas.
func _secciones_pedidas() -> Array[String]:
	var pedidas: Array[String] = []
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--solo="):
			pedidas.assign(argumento.trim_prefix("--solo=").split(",", false))
	return pedidas


func _empezar(seccion: String) -> void:
	_seccion = seccion
	print("· " + seccion)


func _cierto(condicion: bool, que: String) -> void:
	_comprobaciones += 1
	if not condicion:
		_fallos.append("[%s] %s" % [_seccion, que])


func _igual(obtenido: Variant, esperado: Variant, que: String) -> void:
	var iguales := false
	if (obtenido is float or obtenido is int) and (esperado is float or esperado is int):
		iguales = absf(float(obtenido) - float(esperado)) <= TOLERANCIA
	else:
		iguales = typeof(obtenido) == typeof(esperado) and obtenido == esperado
	_comprobaciones += 1
	if not iguales:
		_fallos.append("[%s] %s: esperaba %s y salió %s" % [_seccion, que, var_to_str(esperado), var_to_str(obtenido)])


func _entre(obtenido: float, minimo: float, maximo: float, que: String) -> void:
	_comprobaciones += 1
	if obtenido < minimo - TOLERANCIA or obtenido > maximo + TOLERANCIA:
		_fallos.append("[%s] %s: %s no está entre %s y %s" % [_seccion, que, obtenido, minimo, maximo])


func _sin_tiradas_pendientes(banco: Banco, que: String) -> void:
	_cierto(banco.azar.sin_guion == 0, que + ": pidió tiradas que el guion no tenía")
	_cierto(banco.azar.enteros.is_empty() and banco.azar.reales.is_empty(), que + ": sobraron tiradas del guion")


# ---------------------------------------------------------------------------------------------
# Datos, fórmulas, azar
# ---------------------------------------------------------------------------------------------

func _probar_datos() -> void:
	_empezar("Datos")
	_cierto(not Datos.juego.is_empty(), "datos_juego.json cargado")
	_cierto(Datos.descripciones.has(Jugador.CLASE_GUERRERO), "descripciones del Guerrero cargadas")
	_igual(Datos.textos.size(), 772, "número de textos")
	for seccion: String in [Datos.S_GENERAL, Datos.S_IDIOMA, Datos.S_STATS_INICIALES, Datos.S_CLASES,
			Datos.S_HABILIDADES_ENEMIGO, Datos.S_IA, Datos.S_EVENTOS, Datos.S_CAPITULOS]:
		_cierto(Datos.juego.has(seccion), "existe la sección " + seccion)
	_igual(Datos.num(Datos.S_GENERAL, "伤害减免上限"), 95.0, "tope de reducción de daño")
	_igual(Datos.entero(Datos.S_CLASES, "战士_增益最多层数"), 3, "capas máximas del Guerrero")


func _probar_formulas() -> void:
	_empezar("Fórmulas")
	_igual(Formulas.resto_tras_defensa(45.0), 1.0 - 45.0 / 195.0, "defensa 45")
	_igual(Formulas.resto_tras_defensa(0.0), 1.0, "defensa 0")
	_cierto(Formulas.resto_tras_defensa(100000.0) > 0.0, "la defensa nunca anula el daño")
	_igual(Formulas.factor_bono_reduccion(20.0, 30.0), 0.9, "bono 20, reducción 30")
	_igual(Formulas.factor_bono_reduccion(0.0, 120.0), 0.05, "la reducción se queda en 95")
	_igual(Formulas.factor_bono_reduccion(250.0, 0.0), 2.0, "el bono se queda en 100")
	_igual(Formulas.factor_bono_reduccion(-10.0, -10.0), 1.0, "bono y reducción no bajan de 0")
	_igual(Formulas.critico_medio(20.0, 200.0), 1.2, "crítico medio")
	var azar := AzarGuion.new()
	azar.guion([90, 91], [4.999, 5.0])
	_cierto(Formulas.acierta(azar, 90.0), "tirada 90 con precisión 90 acierta")
	_cierto(not Formulas.acierta(azar, 90.0), "tirada 91 con precisión 90 falla")
	_cierto(Formulas.es_critico(azar, 5.0), "tirada 4,999 con 5 % es crítico")
	_cierto(not Formulas.es_critico(azar, 5.0), "tirada 5 con 5 % no es crítico")


func _probar_azar() -> void:
	_empezar("Azar")
	var azar := Azar.new(7)
	var veces := [0, 0, 0]
	for i in 3000:
		veces[azar.sorteo([30.0, 0.0, 70.0])] += 1
	_igual(veces[1], 0, "un peso 0 nunca sale")
	_entre(veces[0] / 3000.0, 0.26, 0.34, "peso 30 de 100")
	var guion := AzarGuion.new()
	guion.reales = [0.0, 30.0, 30.001, 100.0]
	_igual(guion.sorteo([30.0, 0.0, 70.0]), 0, "tirada 0")
	_igual(guion.sorteo([30.0, 0.0, 70.0]), 0, "tirada en el borde del primer tramo")
	_igual(guion.sorteo([30.0, 0.0, 70.0]), 2, "tirada justo después del borde")
	_igual(guion.sorteo([30.0, 0.0, 70.0]), 2, "tirada máxima")
	guion.reales = [0.0]
	_igual(guion.sorteo([0.0, 5.0]), 1, "tirada 0 con el primer peso a 0")
	var mismo_a := Azar.new(99)
	var mismo_b := Azar.new(99)
	_igual(mismo_a.entero(1, 1000000), mismo_b.entero(1, 1000000), "misma semilla, misma tirada")
	for i in 200:
		var tirada := azar.entero(1, 100)
		if tirada < 1 or tirada > 100:
			_cierto(false, "entero(1, 100) dio %d" % tirada)


# ---------------------------------------------------------------------------------------------
# Textos e idiomas
# ---------------------------------------------------------------------------------------------

func _probar_textos() -> void:
	_empezar("Textos e idiomas")
	_igual(Idioma.redondear(22.5), 22, "round(22.5) de Python")
	_igual(Idioma.redondear(23.5), 24, "round(23.5) de Python")
	_igual(Idioma.redondear(0.4), 0, "round(0.4)")
	_igual(Idioma.redondear(-2.5), -2, "round(-2.5) de Python")
	# round(x, n): [x, n, resultado de Python]. Python redondea el valor exacto del float.
	var redondeos := [[13.65, 1, 13.7], [2.675, 2, 2.67], [1.625, 2, 1.62], [0.125, 2, 0.12], [-13.65, 1, -13.7],
			[1.005, 2, 1.0], [0.35, 1, 0.3], [0.45, 1, 0.5], [6.0, 1, 6.0], [22.75, 1, 22.8], [5.4, 1, 5.4],
			[99.95, 1, 100.0], [-0.05, 1, -0.1], [123456.785, 2, 123456.79], [0.0, 1, 0.0]]
	for caso: Array in redondeos:
		_igual(Idioma.redondear_decimales(caso[0], caso[1]), caso[2], "round(%s, %d) de Python" % [caso[0], caso[1]])
	_igual(Idioma.texto_vida(0.4), "1", "con algo de vida se enseña 1 como mínimo")
	_igual(Idioma.texto_vida(0.0), "0", "vida 0")
	_igual(Idioma.texto_valor(10.0), "10", "数值文字(10.0)")
	_igual(Idioma.texto_valor(12.5), "12.5", "数值文字(12.5)")
	_igual(Idioma.texto_vida_y_escudo(80.2, 0.0, 100.0), "80/100", "vida sin escudo")
	_igual(Idioma.texto_vida_y_escudo(100.0, 30.0, 100.0), "100+30/100", "vida con escudo")

	_igual(Idioma.nombre("战士", Idioma.ES), "Guerrero", "nombre en español")
	_igual(Idioma.nombre("战士", Idioma.EN), "Warrior", "nombre en inglés")
	_igual(Idioma.nombre("战士", Idioma.ZH), "战士", "nombre en chino")
	# 虎杖悠仁 se llama gagagugu en los tres idiomas (名字 de datos_atb.json, encima de 中文显示名字表 y 名字翻译表).
	_igual([Idioma.nombre("虎杖悠仁", Idioma.ZH), Idioma.nombre("虎杖悠仁", Idioma.ES), Idioma.nombre("虎杖悠仁", Idioma.EN)],
			["gagagugu", "gagagugu", "gagagugu"], "gagagugu, el nombre que cambió el usuario, en los tres idiomas")
	_igual(Idioma.nombre("拳脚武师", Idioma.ZH), "拳脚武师", "los demás, como estaban")
	var pre_avanzada_del_asesino := Idioma.formatear("暴击率+{上色(准进阶被动_暴击率提升, '暴击率')}。可转职：【{名('虎杖悠仁')}】【拳脚武师】（怎么转职要靠自己发现）",
			{"准进阶被动_暴击率提升": 20})
	_cierto((pre_avanzada_del_asesino[Idioma.ZH] as String).contains("【gagagugu】") and (pre_avanzada_del_asesino[Idioma.ES] as String).contains("【gagagugu】")
			and (pre_avanzada_del_asesino[Idioma.EN] as String).contains("【gagagugu】"), "y los textos que ya lo nombran con 名() (%s)" % [pre_avanzada_del_asesino])
	_igual(Idioma.nombre("no existe", Idioma.ES), "no existe", "nombre desconocido se deja igual")

	var nombre_del_enemigo := func(_argumentos: Array, codigo: String) -> String:
		return Idioma.nombre(SLIME, codigo)
	var entorno := {"敌人名字": SLIME, "敌人名字文字": nombre_del_enemigo, "扣生命值": 22.5}
	var dano := Idioma.formatear("对{敌人名字}造成了{上色(round(扣生命值), '伤害')}点伤害！", entorno)
	_igual(dano[Idioma.ZH], "对史莱姆造成了22点伤害！", "daño en chino")
	_igual(dano[Idioma.ES], "¡Le haces 22 de daño a Slime!", "daño en español")
	_igual(dano[Idioma.EN], "You deal 22 damage to Slime!", "daño en inglés")

	Idioma.marcar_colores = true
	var con_color := Idioma.formatear("对{敌人名字}造成了{上色(round(扣生命值), '伤害')}点伤害！", entorno)
	_igual(con_color[Idioma.ES], "¡Le haces [color=#ff5f57]22[/color] de daño a Slime!", "daño con color")
	_igual(Idioma.color("护盾"), "#5fffff", "color ANSI 87 pasado a hexadecimal")
	_igual(Idioma.color("能量"), "#af87ff", "color ANSI 141 pasado a hexadecimal")
	_igual(Idioma.tres("[1]", "[1]", "[1]")[Idioma.ES], "[lb]1]", "los corchetes se escapan con colores activos")
	Idioma.marcar_colores = false

	var decimales := Idioma.formatear("【增益】×{增益层数}(每层攻击力+{上色(round(每层增益攻击力(), 1), '伤害')},防御力+{上色(round(每层增益防御力(), 1), '防御')})",
			{"增益层数": 2, "每层增益攻击力()": 6.0, "每层增益防御力()": 4.5})
	_igual(decimales[Idioma.ES], "【Mejora】×2 (cada capa: ataque +6.0, defensa +4.5)", "round(x, 1) conserva el .0 como Python")

	# Plantillas escritas a mano (lo que el original no pasa por 文() y no está en textos.json).
	var a_mano := Idioma.formatear_tres("{敌人名字}有{层数}层", "{敌人名字文字()} tiene {层数} capas", "{敌人名字文字()} has {层数} stacks",
			{"敌人名字": SLIME, "敌人名字文字": nombre_del_enemigo, "层数": 2})
	_igual(a_mano, {"zh": "史莱姆有2层", "es": "Slime tiene 2 capas", "en": "Slime has 2 stacks"}, "plantillas dadas a mano en los tres idiomas")

	var elite := Enemigo.new()
	elite.nombre = Enemigo.PREFIJO_ELITE + SLIME
	_igual(elite.nombre_mostrado(Idioma.ZH), "精英史莱姆", "élite en chino")
	_igual(elite.nombre_mostrado(Idioma.ES), "Slime de élite", "élite en español")
	_igual(elite.nombre_mostrado(Idioma.EN), "Elite Slime", "élite en inglés")

	var anterior := Idioma.actual
	Idioma.actual = Idioma.EN
	_igual(Idioma.t("暴击！"), "Critical hit!", "t() usa el idioma actual")
	_igual(Idioma.elegir(dano), "You deal 22 damage to Slime!", "elegir() usa el idioma actual")
	Idioma.actual = anterior

	var descripcion := Idioma.descripcion_habilidad(Jugador.CLASE_GUERRERO, 0, 0)
	_igual(descripcion[Idioma.ES], "Hace (50% del ataque) de daño y te da 25 de energía", "descripción del básico a nivel 0")
	_cierto(not (descripcion[Idioma.ZH] as String).is_empty() and not (descripcion[Idioma.EN] as String).is_empty(), "descripción en los tres idiomas")


# ---------------------------------------------------------------------------------------------
# Jugador
# ---------------------------------------------------------------------------------------------

func _probar_jugador() -> void:
	_empezar("Jugador")
	var j := Jugador.crear(Jugador.CLASE_GUERRERO)
	_igual(j.vida_maxima(), 100.0, "vida máxima")
	_igual(j.vida, 100.0, "empieza con la vida llena")
	_igual(j.ataque, 60.0, "ataque")
	_igual(j.defensa, 45.0, "defensa")
	_igual(j.precision, 90.0, "precisión")
	_igual(j.prob_critico, 5.0, "prob. de crítico")
	_igual(j.dano_critico, 170.0, "daño crítico")
	_igual(j.suerte, 1.0, "suerte")
	_igual(j.monedas, 3, "monedas")
	_igual(j.max_amuletos, 7, "huecos de amuleto")
	_igual(j.energia, 0.0, "energía inicial")
	_igual(j.energia_max, 100.0, "energía máxima")
	_igual(j.energia_por_basico, 25.0, "energía por ataque básico")
	_igual(j.valores_habilidad, [50.0, 10.0, 75.0, 10.0, 5.0, 1.0, 1.0] as Array[float], "valores a nivel 0")
	_igual(j.nivel_maximo(), 5, "nivel máximo")

	j.poner_nivel(Jugador.Ranura.HABILIDAD_2, 3)
	_igual(j.valores_habilidad, [50.0, 10.0, 120.0, 16.0, 5.0, 1.0, 1.0] as Array[float], "la habilidad 2 a nivel 3 cambia sus dos posiciones")
	j.poner_nivel(Jugador.Ranura.PASIVA_1, 5)
	j.poner_nivel(Jugador.Ranura.DEFINITIVA, 99)
	_igual(j.valores_habilidad, [50.0, 10.0, 120.0, 16.0, 10.0, 2.0, 1.0] as Array[float], "pasiva 1 y definitiva al máximo")

	_igual(j.nombre_habilidad(0), "普攻", "el básico no tiene nombre propio")
	_igual(j.nombre_habilidad(1), "自我鼓励", "nombre de la habilidad 1")
	_igual(j.nombre_habilidad(5), "坚毅之魂", "nombre de la pasiva 2")

	j.pre_avanzada_desbloqueada = true
	j.actualizar_stats_finales()
	_igual(j.ataque, 78.0, "pasiva pre-avanzada: ataque base +30 %")
	_igual(j.defensa, 45.0, "la pre-avanzada del Guerrero no toca la defensa")
	j.extra_ataque = 25.0
	j.extra_vida = 45.0
	j.actualizar_stats_finales()
	_igual(j.ataque, 103.0, "los extras no se multiplican: 60 × 1,3 + 25")
	_igual(j.vida_maxima(), 145.0, "vida máxima con extra")
	_igual(j.vida, 100.0, "subir el máximo no cura")
	j.extra_vida = -20.0
	j.actualizar_stats_finales()
	_igual(j.vida, 80.0, "bajar el máximo recorta la vida")
	j.vida = -5.0
	_igual(j.vida, 0.0, "la vida no baja de 0")
	j.energia = 500.0
	_igual(j.energia, 100.0, "la energía no pasa del máximo")


# ---------------------------------------------------------------------------------------------
# Generación de enemigos
# ---------------------------------------------------------------------------------------------

func _probar_generacion_de_enemigos() -> void:
	_empezar("Generación de enemigos")
	var seccion := Datos.S_HABILIDADES_ENEMIGO
	var casillas: Array = Datos.lista(seccion, "敌人技能格子")

	# Tiradas escritas: vida 80, ataque 50, defensa 40, precisión 75, crítico 8, daño crítico 180.
	var guion := AzarGuion.new()
	guion.guion([80, 50, 40, 75, 8, 180], [0.0, 0.0, 0.0, 0.0, 0.0])
	var fijo := Enemigo.generar(guion, 4, SLIME, 20.0, Enemigo.TIPO_ELITE)
	_igual(fijo.vida_max, 144.0, "vida: 80 × (1 + 4/8) × 1,2")
	_igual(fijo.vida, 144.0, "empieza con la vida llena")
	_igual(fijo.ataque, 90.0, "ataque: 50 × 1,5 × 1,2")
	_igual(fijo.defensa, 72.0, "defensa: 40 × 1,5 × 1,2")
	_igual(fijo.precision, 100.0, "precisión: 75 × 1,4 recortada a 100")
	_igual(fijo.prob_critico, 11.2, "crítico: 8 × 1,4 (la mejora no lo toca)")
	_igual(fijo.dano_critico, 252.0, "daño crítico: 180 × 1,4")
	_igual(fijo.energia, 0.0, "energía inicial")
	_igual(fijo.energia_max, 100.0, "energía máxima")
	_igual(fijo.nivel_ia, 1, "tirada 0 → nivel de IA 1")
	_igual(fijo.habilidades, HABILIDADES_BASICAS, "tirada 0 en cada casilla → las cuatro básicas")
	_cierto(guion.sin_guion == 0 and guion.enteros.is_empty() and guion.reales.is_empty(), "número de tiradas de la generación")

	var azar := Azar.new(2024)
	for piso: int in [0, 10]:
		var cuerpo := 1.0 + piso / 8.0
		var punteria := 1.0 + piso / 10.0
		for i in 300:
			var e := Enemigo.generar(azar, piso, SLIME)
			_entre(e.vida_max, 50.0 * cuerpo, 100.0 * cuerpo, "vida en el piso %d" % piso)
			_entre(e.ataque, 40.0 * cuerpo, 60.0 * cuerpo, "ataque en el piso %d" % piso)
			_entre(e.defensa, 30.0 * cuerpo, 50.0 * cuerpo, "defensa en el piso %d" % piso)
			_entre(e.precision, minf(70.0 * punteria, 100.0), minf(80.0 * punteria, 100.0), "precisión en el piso %d" % piso)
			_entre(e.prob_critico, 5.0 * punteria, 10.0 * punteria, "crítico en el piso %d" % piso)
			_entre(e.dano_critico, 150.0 * punteria, 200.0 * punteria, "daño crítico en el piso %d" % piso)
			_cierto(e.habilidades.size() == 4, "cuatro habilidades")
			for c in e.habilidades.size():
				_cierto(HabilidadesEnemigo.casilla_de(e.habilidades[c]) == casillas[c], "la habilidad %s está en su casilla" % e.habilidades[c])

	var vistas := {}
	for tipo: String in [Enemigo.TIPO_NORMAL, Enemigo.TIPO_ELITE, Enemigo.TIPO_JEFE, Enemigo.TIPO_JEFE_FINAL]:
		vistas[tipo] = {}
		for i in 1500:
			for habilidad in Enemigo.sortear_habilidades(azar, tipo):
				vistas[tipo][habilidad] = true
	_cierto(not vistas[Enemigo.TIPO_NORMAL].has(HabilidadesEnemigo.ULTRADEFINITIVA), "a un monstruo normal nunca le toca 究极大招 (peso 0)")
	_cierto(not vistas[Enemigo.TIPO_JEFE_FINAL].has(HabilidadesEnemigo.AUTODESTRUCCION), "a un jefe final nunca le toca 自爆 (peso 0)")
	_igual(vistas[Enemigo.TIPO_ELITE].size(), 13, "a los élites les pueden tocar las 13")
	for i in 1500:
		_cierto(not Enemigo.sortear_habilidades(azar, Enemigo.TIPO_NORMAL, true).has(HabilidadesEnemigo.AUTODESTRUCCION), "con derrota forzada no hay 自爆")

	# Nivel de IA: el nivel central tiene peso 1 y cada nivel de distancia lo multiplica por 0,4.
	var esperado := {0: [1, 1.0 / 1.6496], 5: [3, 1.0 / 2.12], 10: [5, 1.0 / 1.6496]}
	for piso: int in esperado:
		var cuenta := 0
		for i in 4000:
			var nivel := Enemigo.sortear_nivel_ia(azar, piso)
			_cierto(nivel >= 1 and nivel <= 5, "nivel de IA entre 1 y 5")
			if nivel == esperado[piso][0]:
				cuenta += 1
		_entre(cuenta / 4000.0, esperado[piso][1] - 0.04, esperado[piso][1] + 0.04, "frecuencia del nivel central en el piso %d" % piso)


# ---------------------------------------------------------------------------------------------
# Golpe básico y Guerrero
# ---------------------------------------------------------------------------------------------

func _probar_golpe_basico() -> void:
	_empezar("Golpe básico")
	var banco := Banco.new(HABILIDADES_BASICAS)
	_igual(banco.combate.fase, Combate.Fase.TURNO_JUGADOR, "empieza en el turno del jugador")

	# Acierta (1 ≤ 90) y no es crítico (50 ≥ 5): 60 × 50 % × 0,75 = 22,5.
	banco.azar.guion([1], [50.0])
	_cierto(banco.combate.accion_jugador(Combate.Accion.BASICO), "el básico consume el turno")
	_igual(banco.enemigo.vida, 177.5, "vida del enemigo tras el básico")
	_igual(banco.jugador.energia, 25.0, "el básico que acierta da 25 de energía")
	_cierto(not banco.combate.duelo.ultimo_golpe_critico, "no fue crítico")
	_igual(banco.combate.fase, Combate.Fase.TURNO_ENEMIGO, "pasa al turno del enemigo")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "¡Le haces 22 de daño a Slime!"] as Array[String], "registro del básico")
	_cierto(not banco.combate.accion_jugador(Combate.Accion.BASICO), "fuera de su turno el jugador no actúa")
	_sin_tiradas_pendientes(banco, "básico")
	banco.turno_enemigo_en_blanco()

	# Crítico (1 < 5): 60 × 50 % × 1,7 × 0,75 = 38,25.
	banco.azar.guion([90], [1.0])
	banco.combate.accion_jugador(Combate.Accion.BASICO)
	_igual(banco.enemigo.vida, 177.5 - 38.25, "vida del enemigo tras el crítico")
	_cierto(banco.combate.duelo.ultimo_golpe_critico, "fue crítico")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "¡Crítico!", "¡Le haces 38 de daño a Slime!"] as Array[String], "registro del crítico")
	_igual(banco.jugador.energia, 50.0, "energía tras dos básicos")
	banco.turno_enemigo_en_blanco()

	# Falla (91 > 90): sin daño, sin energía y sin tirada de crítico.
	banco.azar.guion([91], [])
	_cierto(banco.combate.accion_jugador(Combate.Accion.BASICO), "fallar también consume el turno")
	_igual(banco.enemigo.vida, 177.5 - 38.25, "fallar no hace daño")
	_igual(banco.jugador.energia, 50.0, "fallar no da energía")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "...¡pero falla!"] as Array[String], "registro del fallo")
	_sin_tiradas_pendientes(banco, "fallo")
	banco.turno_enemigo_en_blanco()

	# El escudo del enemigo para el golpe antes que la vida.
	banco.enemigo.escudo = 10.0
	banco.azar.guion([1], [50.0])
	banco.combate.accion_jugador(Combate.Accion.BASICO)
	_igual(banco.enemigo.escudo, 0.0, "el escudo se gasta")
	_igual(banco.enemigo.vida, 177.5 - 38.25 - 12.5, "a la vida solo llega lo que no paró el escudo")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "¡El escudo de Slime para 10 de daño!", "¡Le haces 12 de daño a Slime!"] as Array[String], "registro con escudo")
	banco.turno_enemigo_en_blanco()

	# Bonos y reducciones de daño hecho: 22,5 × (1 + (20 − 30) / 100).
	banco.jugador.bono_dano_hecho = 20.0
	banco.jugador.reduccion_dano_hecho = 30.0
	var vida_antes := banco.enemigo.vida
	banco.azar.guion([1], [50.0])
	banco.combate.accion_jugador(Combate.Accion.BASICO)
	_igual(vida_antes - banco.enemigo.vida, 22.5 * 0.9, "bono y reducción del daño hecho")

	# Energía: no pasa del máximo.
	banco.turno_enemigo_en_blanco()
	banco.jugador.energia = 90.0
	banco.azar.guion([1], [50.0])
	banco.combate.accion_jugador(Combate.Accion.BASICO)
	_igual(banco.jugador.energia, 100.0, "la energía se queda en el máximo")


## Duelo: lo que resuelve cada golpe entre un personaje y un enemigo, sin turnos (lo usan el combate
## por turnos y el de tiempo real). Lo que un personaje se hace a sí mismo no necesita enemigo.
func _probar_duelo() -> void:
	_empezar("Duelo (sin turnos)")
	var azar := AzarGuion.new()
	var jugador := Jugador.crear(Jugador.CLASE_GUERRERO)
	var mensajes: Array[Dictionary] = []
	var guardar := func(texto: Dictionary) -> void: mensajes.append(texto)

	var con_capas := Guerrero.new()
	var solo := Duelo.new(jugador, con_capas, null, azar)
	solo.mensaje.connect(guardar)
	_igual(solo.segundos_por_turno, 0.0, "de entrada, las duraciones cuentan turnos")
	_cierto(solo.usar(Duelo.Accion.HABILIDAD_1), "sin enemigo, la habilidad 1 se usa")
	_igual(con_capas.capas, 1, "una capa")
	_igual((mensajes.back() as Dictionary)[Idioma.ES], "¡Usas【Darse Ánimos】! Ganas una capa de【Mejora】(1/3 capas, cada capa: ataque +6.0, defensa +4.5)",
			"el mismo texto que en el combate por turnos")
	_cierto(not solo.usar(Duelo.Accion.DEFINITIVA), "sin energía no hay definitiva")
	_igual((mensajes.back() as Dictionary)[Idioma.ES], ">> ¡No tienes suficiente energía para【Intrépido】! (necesitas 100)", "aviso de energía sin enemigo")
	_igual(azar.sin_guion, 0, "sin enemigo no se tira ningún dado")
	jugador.escudo = 10.0
	Duelo.limpiar_estado(jugador, con_capas)
	_igual(con_capas.capas, 0, "limpiar_estado() quita las capas")
	_igual(jugador.escudo, 0.0, "limpiar_estado() quita el escudo")

	# Con enemigo: el básico (60 × 50 % × 0,75 = 22,5) y el golpe normal del enemigo (15 × resto).
	var guerrero := Guerrero.new()
	var enemigo := Banco.enemigo_de_prueba(HABILIDADES_BASICAS)
	var duelo := Duelo.new(jugador, guerrero, enemigo, azar)
	duelo.mensaje.connect(guardar)
	mensajes.clear()
	azar.guion([1], [50.0])
	_cierto(duelo.usar(Duelo.Accion.BASICO), "el básico se usa")
	_igual(enemigo.vida, 200.0 - 22.5, "daño del básico")
	_igual(jugador.energia, 25.0, "el básico que acierta da su energía")
	_igual((mensajes.back() as Dictionary)[Idioma.ES], "¡Le haces 22 de daño a Slime!", "el texto lleva el nombre del enemigo del duelo")
	# La IA de nivel 1 elige el golpe normal (sin energía no hay otra cosa) y acierta sin crítico.
	azar.guion([1], [0.0, 99.0])
	var casilla := duelo.decidir_jugada_enemigo()
	_igual(casilla, Enemigo.Casilla.GOLPE, "la IA elige el golpe")
	duelo.ejecutar_jugada_enemigo(casilla)
	_igual(jugador.vida, 100.0 - 15.0 * RESTO_GUERRERO, "daño del golpe normal")
	_cierto(azar.sin_guion == 0 and azar.enteros.is_empty() and azar.reales.is_empty(), "duelo: las tiradas justas")


func _probar_guerrero() -> void:
	_empezar("Guerrero")
	var banco := Banco.new(HABILIDADES_BASICAS)
	var c := banco.combate
	var g := banco.guerrero
	var j := banco.jugador
	_cierto(g != null, "la clase del combate es Guerrero")

	# Habilidad 1: una capa por uso; no gasta energía ni tira dados.
	_cierto(c.accion_jugador(Combate.Accion.HABILIDAD_1), "la habilidad 1 consume el turno")
	_igual(g.capas, 1, "una capa")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Darse Ánimos】! Ganas una capa de【Mejora】(1/3 capas, cada capa: ataque +6.0, defensa +4.5)"] as Array[String], "registro de la habilidad 1")
	_igual(g.ataque_en_combate(j), 66.0, "ataque con una capa: 60 + 6")
	_igual(g.defensa_en_combate(j), 49.5, "defensa con una capa: 45 + 4,5")
	banco.turno_enemigo_en_blanco()
	c.accion_jugador(Combate.Accion.HABILIDAD_1)
	banco.turno_enemigo_en_blanco()
	_igual(g.ataque_en_combate(j), 72.0, "ataque con dos capas")
	_igual(g.defensa_en_combate(j), 54.0, "defensa con dos capas")

	# Habilidad 2 que falla: las capas se quedan.
	banco.azar.guion([100], [])
	_cierto(c.accion_jugador(Combate.Accion.HABILIDAD_2), "la habilidad 2 consume el turno aunque falle")
	_igual(g.capas, 2, "si falla, las capas se quedan")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Golpe de Confianza】!", "...¡pero falla!", ">> Has fallado, la【Mejora】se queda."] as Array[String], "registro de la habilidad 2 fallada")
	banco.turno_enemigo_en_blanco()

	# Habilidad 2 que acierta: 72 × (75 + 10 × 2) % × 0,75 = 51,3. No puede ser crítico aunque la
	# tirada de crítico sea 0.
	banco.azar.guion([1], [0.0])
	c.accion_jugador(Combate.Accion.HABILIDAD_2)
	_igual(banco.enemigo.vida, 200.0 - 51.3, "daño de la habilidad 2 con dos capas")
	_igual(g.capas, 0, "si acierta, gasta todas las capas")
	_cierto(not c.duelo.ultimo_golpe_critico, "la habilidad 2 no puede ser crítica")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Golpe de Confianza】!", "¡Le haces 51 de daño a Slime!", ">> Gastas 2 capas de【Mejora】."] as Array[String], "registro de la habilidad 2")
	_igual(j.energia, 0.0, "las habilidades 1 y 2 no dan ni gastan energía")
	banco.turno_enemigo_en_blanco()

	# Habilidad 2 sin capas: no se puede usar (hace falta al menos una; cambio del usuario del
	# 2026-11-15), no gasta el turno ni tira dados, y no avisa con ningún mensaje (decisión del usuario).
	_cierto(not c.accion_jugador(Combate.Accion.HABILIDAD_2), "sin capas, la habilidad 2 no se usa")
	_igual(c.fase, Combate.Fase.TURNO_JUGADOR, "sigue siendo su turno")
	_igual(banco.enemigo.vida, 200.0 - 51.3, "sin capas no hace daño")
	_igual(banco.leer(Idioma.ES), [] as Array[String], "sin aviso")
	_sin_tiradas_pendientes(banco, "habilidad 2 sin capas")

	# Definitiva sin energía: no se usa y el turno sigue siendo del jugador.
	_cierto(not c.definitiva_disponible(), "sin energía no hay definitiva")
	_cierto(not c.accion_jugador(Combate.Accion.DEFINITIVA), "la definitiva sin energía no consume el turno")
	_igual(c.fase, Combate.Fase.TURNO_JUGADOR, "sigue siendo el turno del jugador")
	_igual(banco.leer(Idioma.ES), [">> ¡No tienes suficiente energía para【Intrépido】! (necesitas 100)"] as Array[String], "aviso de energía")

	# Definitiva con energía: +5 puntos por capa, se queda sin energía.
	j.energia = 100.0
	_cierto(c.definitiva_disponible(), "con 100 de energía hay definitiva")
	_cierto(c.accion_jugador(Combate.Accion.DEFINITIVA), "la definitiva consume el turno")
	_igual(g.bono_definitiva, 5.0, "bono de la definitiva")
	_igual(j.energia, 0.0, "la definitiva gasta toda la energía")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Intrépido】! Cada capa de【Mejora】da +5 de ataque (en este combate llevas +5 en total)"] as Array[String], "registro de la definitiva")
	_igual(g.ataque_por_capa(j), 11.0, "ataque por capa tras la definitiva: 6 + 5")
	_igual(g.defensa_por_capa(j), 4.5, "la definitiva no sube la defensa por capa")
	banco.turno_enemigo_en_blanco()

	# La definitiva se acumula.
	j.energia = 100.0
	c.accion_jugador(Combate.Accion.DEFINITIVA)
	_igual(g.bono_definitiva, 10.0, "la definitiva se acumula")
	banco.turno_enemigo_en_blanco()
	g.bono_definitiva = 5.0

	# Pasivas (ejemplos de los comentarios del original): (6 + 5) × 1,5 = 16,5 y 4,5 × 1,5 = 6,75.
	j.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	j.poner_nivel(Jugador.Ranura.PASIVA_2, 1)
	_igual(g.ataque_por_capa(j), 11.0, "una pasiva sin desbloquear no cuenta aunque tenga nivel")
	j.pasiva_1_desbloqueada = true
	j.pasiva_2_desbloqueada = true
	_igual(g.ataque_por_capa(j), 16.5, "pasiva 1: multiplica el ataque por capa")
	_igual(g.defensa_por_capa(j), 6.75, "pasiva 2: multiplica la defensa por capa")

	# Tope de capas: la cuarta no entra y no consume el turno.
	for i in 3:
		c.accion_jugador(Combate.Accion.HABILIDAD_1)
		banco.turno_enemigo_en_blanco()
	_igual(g.capas, 3, "tres capas")
	_igual(g.ataque_en_combate(j), 60.0 + 3 * 16.5, "ataque con tres capas y pasiva")
	_cierto(not c.accion_jugador(Combate.Accion.HABILIDAD_1), "la cuarta capa no consume el turno")
	_igual(g.capas, 3, "no pasa de tres capas")
	_igual(banco.leer(Idioma.ES), [">> ¡Ya tienes las 3 capas de【Mejora】!"] as Array[String], "aviso de capas al máximo")
	_igual(c.fase, Combate.Fase.TURNO_JUGADOR, "tras el aviso sigue siendo su turno")

	# Las capas también suben la defensa con la que recibe los golpes: 45 + 3 × 6,75 = 65,25.
	# El jugador falla la habilidad 2 (las capas siguen) y el enemigo acierta un golpe normal (15).
	banco.azar.guion([100], [])
	c.accion_jugador(Combate.Accion.HABILIDAD_2)
	_igual(g.defensa_en_combate(j), 65.25, "defensa con tres capas y pasiva 2")
	_igual(j.vida, 100.0, "hasta aquí el enemigo no ha acertado ningún golpe")
	banco.azar.guion([1], [0.0, 50.0])
	c.resolver_turno_enemigo()
	_igual(100.0 - j.vida, 15.0 * Formulas.resto_tras_defensa(65.25), "el golpe recibido usa la defensa de combate")
	_cierto(Formulas.resto_tras_defensa(65.25) < RESTO_GUERRERO, "más defensa, menos daño")
	_sin_tiradas_pendientes(banco, "guerrero")

	# Al acabar el combate se pierde todo el estado de clase, pero no la energía.
	var final := Banco.new(HABILIDADES_BASICAS)
	final.combate.accion_jugador(Combate.Accion.HABILIDAD_1)
	final.turno_enemigo_en_blanco()
	final.jugador.energia = 40.0
	final.guerrero.bono_definitiva = 5.0
	final.enemigo.vida = 1.0
	final.azar.guion([1], [50.0])
	final.combate.accion_jugador(Combate.Accion.BASICO)
	_igual(final.combate.fase, Combate.Fase.TERMINADO, "el combate termina al caer el enemigo")
	_cierto(final.combate.victoria, "victoria")
	_igual(final.guerrero.capas, 0, "al terminar se pierden las capas")
	_igual(final.guerrero.bono_definitiva, 0.0, "al terminar se pierde el bono de la definitiva")
	_igual(final.jugador.energia, 65.0, "la energía se conserva entre combates")


## Tanque nivel 0: 40 de ataque, 80 de defensa, 80 de precisión; valores [50, 25, 50, 75, 100, 0, 0].
## El enemigo de prueba falla con 100 (precisión 50) y su golpe normal es de 15 (30 % de 50).
func _probar_tanque() -> void:
	_empezar("Tanque")
	var banco := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_TANQUE)
	var c := banco.combate
	var t := banco.tanque
	var j := banco.jugador
	var e := banco.enemigo
	_cierto(t != null, "la clase del combate es Tanque")
	_igual(j.defensa, 80.0, "defensa inicial")
	_igual(j.energia_por_basico, 15.0, "el básico del Tanque da 15 de energía")

	# Habilidad 1 sin energía: no se usa y sigue su turno.
	_cierto(not c.accion_jugador(Combate.Accion.HABILIDAD_1), "sin 15 de energía no levanta el escudo")
	_igual(c.fase, Combate.Fase.TURNO_JUGADOR, "sigue siendo su turno")
	_igual(banco.leer(Idioma.ES), [">> ¡No tienes suficiente energía! (necesitas 15)"] as Array[String], "aviso de energía de la habilidad 1")

	# Habilidad 1: 80 × 25 % = 20 de escudo (tope: 80 × 50 % = 40) por 15 de energía. No tira dados.
	j.energia = 100.0
	_cierto(c.accion_jugador(Combate.Accion.HABILIDAD_1), "la habilidad 1 consume el turno")
	_igual(j.escudo, 20.0, "20 de escudo")
	_igual(j.energia, 85.0, "gasta 15 de energía")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Alzar el Escudo】! Ganas 20 de escudo (20/40)"] as Array[String], "registro de la habilidad 1")
	_sin_tiradas_pendientes(banco, "habilidad 1")
	banco.turno_enemigo_en_blanco()
	c.accion_jugador(Combate.Accion.HABILIDAD_1)
	_igual(j.escudo, 40.0, "segundo uso: 40, el tope")
	banco.turno_enemigo_en_blanco()
	_cierto(not c.accion_jugador(Combate.Accion.HABILIDAD_1), "con el escudo en el tope no se usa")
	_igual(banco.leer(Idioma.ES), [">> ¡Tu escudo ya está lleno! (máximo 40)"] as Array[String], "aviso de escudo lleno")
	_igual(j.energia, 70.0, "el aviso no gasta energía")
	j.escudo = 30.0
	c.accion_jugador(Combate.Accion.HABILIDAD_1)
	_igual(j.escudo, 40.0, "cerca del tope solo gana lo que cabe")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Alzar el Escudo】! Ganas 10 de escudo (40/40)"] as Array[String], "registro: gana 10")
	_igual(j.energia, 55.0, "cada uso gasta 15")
	banco.turno_enemigo_en_blanco()

	# Pasiva pre-avanzada: defensa base +30 % (80 → 104).
	j.pre_avanzada_desbloqueada = true
	j.actualizar_stats_finales()
	_igual(j.defensa, 104.0, "pasiva pre-avanzada: defensa 80 + 24")
	j.pre_avanzada_desbloqueada = false
	j.actualizar_stats_finales()

	# Pasiva 1 (nivel 2: 15 % de la defensa): el básico hace (40 × 50 % + 12) × 0,75 = 24.
	j.poner_nivel(Jugador.Ranura.PASIVA_1, 2)
	_igual(t.dano_extra_basico(c.duelo), 0.0, "sin desbloquear, la pasiva 1 no suma")
	j.pasiva_1_desbloqueada = true
	_igual(t.dano_extra_basico(c.duelo), 12.0, "pasiva 1: 15 % de 80")
	banco.azar.guion([1], [50.0])
	c.accion_jugador(Combate.Accion.BASICO)
	_igual(e.vida, 176.0, "el básico suma la defensa")
	_igual(j.energia, 70.0, "el básico que acierta da 15")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "¡Le haces 24 de daño a Slime!"] as Array[String], "registro del básico con la pasiva 1")
	_igual(IAEnemigo.new(c.duelo).dano_basico_del_jugador(), 32.0 * 1.025 * RESTO_ENEMIGO, "la IA cuenta la pasiva 1 en el básico")
	banco.turno_enemigo_en_blanco()

	# Habilidad 2: sin 25 de energía, no.
	j.energia = 10.0
	_cierto(not c.accion_jugador(Combate.Accion.HABILIDAD_2), "sin 25 de energía no se prepara")
	_igual(banco.leer(Idioma.ES), [">> ¡No tienes suficiente energía! (necesitas 25)"] as Array[String], "aviso de energía de la habilidad 2")
	# Prepara −35 % y devolver el 75 %, por 25 de energía. No tira dados.
	j.energia = 25.0
	j.escudo = 0.0
	_cierto(c.accion_jugador(Combate.Accion.HABILIDAD_2), "la habilidad 2 consume el turno")
	_igual(t.reduccion_proximo_golpe, 35.0, "prepara la reducción")
	_igual(c.duelo.reduccion_dano_recibido(), 35.0, "cuenta como reducción del daño recibido")
	_igual(j.energia, 0.0, "gasta 25 de energía")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Escudo de Contraataque】! El daño del enemigo en su próximo turno baja un 35% y, si te da, le devuelves el 75% (si no te da, se cancela)"] as Array[String], "registro de la habilidad 2")
	_igual(Idioma.unir(t.textos_estado(c.duelo), " | ")[Idioma.ES], "Escudo de Contraataque: próximo daño que recibes -35%, devuelves el 75%", "estado mientras está preparada")
	_sin_tiradas_pendientes(banco, "habilidad 2 preparada")

	# El enemigo acierta un golpe normal: 15 × 150/230 × 0,65 = 6,3587 a la vida. Le devuelve el 75 %,
	# que su defensa reduce: 6,3587 × 0,75 × 0,75 = 3,5768.
	var recibido := 15.0 * RESTO_TANQUE * 0.65
	banco.azar.guion([1], [0.0, 50.0])
	c.resolver_turno_enemigo()
	_igual(j.vida, 120.0 - recibido, "la habilidad 2 quita el 35 % del golpe")
	_igual(e.vida, 176.0 - recibido * 0.75 * RESTO_ENEMIGO, "devuelve el 75 % (lo reduce la defensa del enemigo)")
	_igual(t.reduccion_proximo_golpe, 0.0, "el golpe gasta la habilidad 2")
	_igual(banco.leer(Idioma.ES), ["¡Slime usa【Golpe】!", "¡Recibes 6 de daño!", ">> Escudo de Contraataque · devolver: ¡le haces 4 de daño a Slime!"] as Array[String], "registro del golpe parado")
	_igual(Idioma.unir(t.textos_estado(c.duelo), " | ")[Idioma.ES], "", "gastada, ya no sale en el estado")
	_sin_tiradas_pendientes(banco, "golpe parado")
	var vida_jugador := j.vida
	var vida_enemigo := e.vida

	# Si en el turno del enemigo no le hacen daño, se pierde (y lo avisa).
	j.energia = 25.0
	c.accion_jugador(Combate.Accion.HABILIDAD_2)
	banco.leer(Idioma.ES)
	banco.azar.guion([100], [0.0])
	c.resolver_turno_enemigo()
	_igual(t.reduccion_proximo_golpe, 0.0, "se pierde al acabar el turno del enemigo")
	_igual(banco.leer(Idioma.ES), ["¡Slime usa【Golpe】!", "...¡pero falla!", ">> Este turno no has recibido daño, así que se cancela【Escudo de Contraataque】."] as Array[String], "aviso de que se pierde")

	# Ya preparada, no se vuelve a preparar (el aviso va antes que el de la energía).
	t.reduccion_proximo_golpe = 35.0
	_cierto(not c.accion_jugador(Combate.Accion.HABILIDAD_2), "no se prepara dos veces")
	_igual(banco.leer(Idioma.ES), [">> ¡Ya lo tienes preparado, el próximo daño que recibas será menor!"] as Array[String], "aviso de que ya está preparada")

	# Con escudo, lo que para cuenta la mitad (护盾挡住算几成 = 50): 6,3587 − 4 = 2,3587 a la vida, y
	# devuelve el 75 % de 2,3587 + 2 = 4,3587. Con la pasiva 2 desbloqueada, en el golpe que para la
	# habilidad 2 solo devuelve la habilidad 2. El jugador falla el básico (100 > 80).
	j.poner_nivel(Jugador.Ranura.PASIVA_2, 1)  # devuelve el 5 %
	j.pasiva_2_desbloqueada = true
	j.escudo = 4.0
	banco.azar.guion([100, 1], [0.0, 50.0])
	c.accion_jugador(Combate.Accion.BASICO)
	c.resolver_turno_enemigo()
	_igual(j.escudo, 0.0, "el escudo para lo que puede")
	_igual(j.vida, vida_jugador - (recibido - 4.0), "a la vida llega el resto")
	_igual(e.vida, vida_enemigo - (recibido - 4.0 + 2.0) * 0.75 * RESTO_ENEMIGO, "lo parado cuenta la mitad")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "...¡pero falla!", "¡Slime usa【Golpe】!", "¡Tu escudo bloquea 4 de daño!", "¡Recibes 2 de daño!", ">> Escudo de Contraataque · devolver: ¡le haces 2 de daño a Slime!"] as Array[String], "registro: solo devuelve la habilidad 2")
	vida_jugador = j.vida
	vida_enemigo = e.vida

	# Pasiva 2 sola: devuelve el 5 % de 15 × 150/230 = 9,7826 → 0,3668, que se enseña con un decimal.
	var golpe_entero := 15.0 * RESTO_TANQUE
	banco.azar.guion([100, 1], [0.0, 50.0])
	c.accion_jugador(Combate.Accion.BASICO)
	c.resolver_turno_enemigo()
	_igual(j.vida, vida_jugador - golpe_entero, "sin la habilidad 2, el golpe entero")
	_igual(e.vida, vida_enemigo - golpe_entero * 0.05 * RESTO_ENEMIGO, "la pasiva 2 devuelve el 5 %")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "...¡pero falla!", "¡Slime usa【Golpe】!", "¡Recibes 10 de daño!", ">> Erizo Humano · devolver: ¡le haces 0.4 de daño a Slime!"] as Array[String], "registro de la pasiva 2 (menos de 1: con un decimal)")
	vida_enemigo = e.vida

	# Lo devuelto gasta antes el escudo del enemigo: 0,3668 − 0,3 = 0,0668 a la vida (sale «0.1»).
	e.escudo = 0.3
	banco.azar.guion([100, 1], [0.0, 50.0])
	c.accion_jugador(Combate.Accion.BASICO)
	c.resolver_turno_enemigo()
	_igual(e.escudo, 0.0, "lo devuelto gasta el escudo del enemigo")
	_igual(e.vida, vida_enemigo - (golpe_entero * 0.05 * RESTO_ENEMIGO - 0.3), "a su vida llega el resto")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "...¡pero falla!", "¡Slime usa【Golpe】!", "¡Recibes 10 de daño!", "¡El escudo de Slime para 0 de daño!", ">> Erizo Humano · devolver: ¡le haces 0.1 de daño a Slime!"] as Array[String], "registro con el escudo del enemigo")
	_sin_tiradas_pendientes(banco, "devolver el daño")

	# Si el golpe lo mata, la habilidad 2 se gasta igual (no sale el aviso de que se pierde) y no
	# devuelve nada.
	var muere := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_TANQUE)
	muere.jugador.vida = 5.0
	muere.jugador.energia = 25.0
	muere.combate.accion_jugador(Combate.Accion.HABILIDAD_2)
	muere.leer(Idioma.ES)
	muere.azar.guion([1], [0.0, 50.0])
	muere.combate.resolver_turno_enemigo()
	_cierto(muere.combate.fase == Combate.Fase.TERMINADO and not muere.combate.victoria, "el golpe lo mata")
	_igual(muere.enemigo.vida, 200.0, "muerto, no devuelve el daño")
	_igual(muere.leer(Idioma.ES), ["¡Slime usa【Golpe】!", "¡Recibes 6 de daño!", "Has caído..."] as Array[String], "registro: ni devuelve ni avisa de que se pierde")

	# Lo devuelto puede acabar el combate en el turno del enemigo: 6,3587 − 1 de escudo → devuelve el
	# 75 % de 5,3587 + 0,5 = 3,2955 a un enemigo con 3. Al terminar se pierden el escudo y la habilidad 2.
	var gana := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_TANQUE)
	gana.jugador.energia = 25.0
	gana.jugador.escudo = 1.0
	gana.enemigo.vida = 3.0
	gana.combate.accion_jugador(Combate.Accion.HABILIDAD_2)
	gana.leer(Idioma.ES)
	gana.azar.guion([1], [0.0, 50.0])
	gana.combate.resolver_turno_enemigo()
	_cierto(gana.combate.fase == Combate.Fase.TERMINADO and gana.combate.victoria, "lo devuelto lo mata: victoria")
	var registro_gana := gana.leer(Idioma.ES)
	_cierto(registro_gana.has(">> Escudo de Contraataque · devolver: ¡le haces 3 de daño a Slime!"), "lo mata lo devuelto")
	_igual(gana.jugador.escudo, 0.0, "al terminar se pierde el escudo")
	_igual(gana.tanque.reduccion_proximo_golpe, 0.0, "…y la habilidad 2")

	# 汲取 que muere por lo devuelto no se cura (en el original: «不然会活过来»).
	var absorbe := Banco.new(CON_ABSORBER, false, 1, Jugador.CLASE_TANQUE)
	absorbe.tanque.reduccion_proximo_golpe = 35.0
	absorbe.enemigo.vida = 1.0
	absorbe.enemigo.energia = 50.0
	absorbe.azar.guion([1], [50.0])
	HabilidadesEnemigo.ejecutar(absorbe.combate.duelo, HabilidadesEnemigo.ABSORBER)
	_igual(absorbe.enemigo.vida, 0.0, "lo devuelto lo mata")
	_igual(absorbe.enemigo.energia, 50.0, "muerto, no gasta energía…")
	_cierto(not "\n".join(absorbe.leer(Idioma.ES)).contains("recupera"), "…ni se cura")
	_sin_tiradas_pendientes(absorbe, "汲取 contra la habilidad 2")

	# Definitiva: sin energía, no; sin escudo, tampoco.
	var u := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_TANQUE)
	u.jugador.escudo = 40.0
	u.jugador.energia = 50.0
	_cierto(not u.combate.accion_jugador(Combate.Accion.DEFINITIVA), "sin energía no hay definitiva")
	_igual(u.leer(Idioma.ES), [">> ¡No tienes suficiente energía para【Embestida de Escudo】! (necesitas 100)"] as Array[String], "aviso de energía de la definitiva")
	u.jugador.energia = 100.0
	u.jugador.escudo = 0.0
	_cierto(not u.combate.accion_jugador(Combate.Accion.DEFINITIVA), "sin escudo no se usa")
	_igual(u.leer(Idioma.ES), [">> No tienes escudo, ¡【Embestida de Escudo】no haría daño! (primero junta escudo con【Alzar el Escudo】)"] as Array[String], "aviso de que no hay escudo")
	_igual(u.combate.fase, Combate.Fase.TURNO_JUGADOR, "sigue siendo su turno")
	# Falla (100 > 80): se quedan el escudo y la energía; sin tirada de crítico.
	u.jugador.escudo = 40.0
	u.azar.guion([100], [])
	_cierto(u.combate.accion_jugador(Combate.Accion.DEFINITIVA), "fallar la definitiva consume el turno")
	_igual(u.jugador.escudo, 40.0, "si falla, el escudo se queda")
	_igual(u.jugador.energia, 100.0, "…y la energía también")
	_igual(u.leer(Idioma.ES), ["¡Usas【Embestida de Escudo】!", "...¡pero falla!", ">> Has fallado, el escudo se queda."] as Array[String], "registro de la definitiva fallada")
	u.turno_enemigo_en_blanco()
	# Acierta: 40 × 100 % × 0,75 = 30. Nunca es crítica (la tirada de 0 no lo hace crítico).
	u.azar.guion([1], [0.0])
	u.combate.accion_jugador(Combate.Accion.DEFINITIVA)
	_igual(u.enemigo.vida, 170.0, "pega el escudo × 100 %")
	_cierto(not u.combate.duelo.ultimo_golpe_critico, "la definitiva no puede ser crítica")
	_igual(u.jugador.escudo, 0.0, "gasta el escudo")
	_igual(u.jugador.energia, 0.0, "gasta la energía")
	_igual(u.leer(Idioma.ES), ["¡Usas【Embestida de Escudo】!", "¡Le haces 30 de daño a Slime!", ">> Gastas 40 de escudo."] as Array[String], "registro de la definitiva")
	_sin_tiradas_pendientes(u, "definitiva del Tanque")


## 刺客, con el enemigo de prueba (defensa 50 → 0,75) y 1000 de vida para que aguante toda la prueba.
## El Asesino: ataque 70, defensa 40, precisión 95, crítico 20, daño crítico 200; a nivel 0, sus
## números son [50, 75, 50, 100, 0, 0].
func _probar_asesino() -> void:
	_empezar("Asesino")
	var banco := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_ASESINO)
	var c := banco.combate
	var a := banco.asesino
	var j := banco.jugador
	var e := banco.enemigo
	e.vida_max = 1000.0
	e.vida = 1000.0
	_cierto(a != null, "la clase del combate es Asesino")
	_igual(j.prob_critico, 20.0, "prob. de crítico inicial")
	_igual(j.dano_critico, 200.0, "daño crítico inicial")
	_igual(j.energia_por_basico, 20.0, "el básico del Asesino da 20 de energía")
	_cierto((TextoEstado.jugador(c.duelo)[Idioma.ES] as String).contains("Precisión:【95】|Prob. crítico:【20】|Daño crítico:【200】|Monedas:【10】"), "barra de estado inicial")

	# Pasiva pre-avanzada: prob. de crítico +20 (puntos, no %).
	j.pre_avanzada_desbloqueada = true
	j.actualizar_stats_finales()
	_igual(j.prob_critico, 40.0, "pasiva pre-avanzada: crítico 20 + 20")
	j.pre_avanzada_desbloqueada = false
	j.actualizar_stats_finales()

	# Básico sin pasivas: 70 × 50 % × 0,75 = 26,25. Sin crítico (50 ≥ 20) no pasa nada más.
	banco.azar.guion([1], [50.0])
	c.accion_jugador(Combate.Accion.BASICO)
	_igual(e.vida, 1000.0 - 26.25, "básico: 70 × 50 % × 0,75")
	_igual(j.energia, 20.0, "el básico que acierta da 20")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "¡Le haces 26 de daño a Slime!"] as Array[String], "registro del básico sin pasivas")
	_sin_tiradas_pendientes(banco, "básico del Asesino")
	banco.turno_enemigo_en_blanco()

	# Habilidad 1 sin 40 de energía: no se usa y sigue su turno.
	_cierto(not c.accion_jugador(Combate.Accion.HABILIDAD_1), "sin 40 de energía no hay ataque especial")
	_igual(c.fase, Combate.Fase.TURNO_JUGADOR, "sigue siendo su turno")
	_igual(banco.leer(Idioma.ES), [">> ¡No tienes suficiente energía! (necesitas 40)"] as Array[String], "aviso de energía de la habilidad 1")

	# Habilidad 1 crítica (10 < 20): 70 × 75 % × 2 × 0,75 = 78,75. Acierta, así que gasta 40.
	j.energia = 100.0
	var vida_enemigo := e.vida
	banco.azar.guion([1], [10.0])
	_cierto(c.accion_jugador(Combate.Accion.HABILIDAD_1), "la habilidad 1 consume el turno")
	_igual(e.vida, vida_enemigo - 78.75, "habilidad 1 crítica")
	_cierto(c.duelo.ultimo_golpe_critico, "la habilidad 1 puede ser crítica")
	_igual(j.energia, 60.0, "acierta: gasta 40")
	_igual(j.asesino_criticos_seguidos, 1, "lleva un crítico seguido")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque Especial】!", "¡Crítico!", "¡Le haces 79 de daño a Slime!"] as Array[String], "registro de la habilidad 1 (sin pasivas ni subida, nada más)")
	_sin_tiradas_pendientes(banco, "habilidad 1")
	banco.turno_enemigo_en_blanco()

	# Si falla (100 > 95) no gasta energía ni se tira el crítico, y corta los críticos seguidos.
	banco.azar.guion([100], [])
	c.accion_jugador(Combate.Accion.HABILIDAD_1)
	_igual(j.energia, 60.0, "si falla, no gasta energía")
	_igual(j.asesino_criticos_seguidos, 0, "fallar corta los críticos seguidos")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque Especial】!", "...¡pero falla!"] as Array[String], "registro de la habilidad 1 fallada")
	_sin_tiradas_pendientes(banco, "habilidad 1 fallada")
	banco.turno_enemigo_en_blanco()

	# Pasiva 1 (nivel 2: +12,5 por capa, hasta 3): cada golpe sin crítico gana una capa, falle o no.
	j.poner_nivel(Jugador.Ranura.PASIVA_1, 2)
	j.pasiva_1_desbloqueada = true
	banco.azar.guion([100], [])
	c.accion_jugador(Combate.Accion.BASICO)
	_igual(a.capas_pasiva_1, 1, "un básico fallado gana una capa")
	_igual(a.prob_critico_en_combate(j), 32.5, "crítico de combate: 20 + 12,5")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "...¡pero falla!", ">> La Próxima Seguro: no ha sido crítico, prob. de crítico +12.5 (1/3 capas, ahora 32.5)"] as Array[String], "registro de la primera capa")
	_cierto((TextoEstado.jugador(c.duelo)[Idioma.ES] as String).contains("Prob. crítico:【32.5】"), "la barra de estado enseña el crítico de combate")
	banco.turno_enemigo_en_blanco()
	banco.azar.guion([1], [40.0])  # 40 ≥ 32,5: no es crítico
	c.accion_jugador(Combate.Accion.BASICO)
	_igual(a.capas_pasiva_1, 2, "un básico sin crítico gana otra")
	_igual(j.energia, 80.0, "…y da su energía")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "¡Le haces 26 de daño a Slime!", ">> La Próxima Seguro: no ha sido crítico, prob. de crítico +12.5 (2/3 capas, ahora 45)"] as Array[String], "registro de la segunda capa")
	banco.turno_enemigo_en_blanco()
	banco.azar.guion([100], [])
	c.accion_jugador(Combate.Accion.BASICO)
	_igual(a.capas_pasiva_1, 3, "tercera capa")
	_igual(banco.leer(Idioma.ES).back(), ">> La Próxima Seguro: no ha sido crítico, prob. de crítico +12.5 (3/3 capas, ahora 57.5)", "aviso de la tercera capa")
	banco.turno_enemigo_en_blanco()
	banco.azar.guion([100], [])
	c.accion_jugador(Combate.Accion.BASICO)
	_igual(a.capas_pasiva_1, 3, "en el tope no gana más")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "...¡pero falla!"] as Array[String], "en el tope no avisa")
	_igual(Idioma.unir(a.textos_estado(c.duelo), " | ")[Idioma.ES], "La Próxima Seguro: prob. de crítico +37.5 (3/3 capas)", "estado con las capas")
	_igual(IAEnemigo.new(c.duelo).dano_basico_del_jugador(), 35.0 * 1.575 * RESTO_ENEMIGO, "la IA cuenta las capas en el crítico medio")
	banco.turno_enemigo_en_blanco()

	# Crítico (50 < 57,5): 70 × 50 % × 2 × 0,75 = 52,5, que se enseña «52» (round de Python: al par).
	# Quita las capas; sin la pasiva 2, nada más.
	vida_enemigo = e.vida
	banco.azar.guion([1], [50.0])
	c.accion_jugador(Combate.Accion.BASICO)
	_igual(e.vida, vida_enemigo - 52.5, "básico crítico")
	_igual(a.capas_pasiva_1, 0, "el crítico quita las capas")
	_igual(a.reduccion_pasiva_2, 0.0, "sin la pasiva 2, el crítico no la pone")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "¡Crítico!", "¡Le haces 52 de daño a Slime!", ">> Se quita la subida de prob. de crítico de【La Próxima Seguro】."] as Array[String], "registro del crítico que quita las capas")
	banco.turno_enemigo_en_blanco()

	# Habilidad 2: sin 10 de energía, no.
	j.energia = 5.0
	_cierto(not c.accion_jugador(Combate.Accion.HABILIDAD_2), "sin 10 de energía no se concentra")
	_igual(banco.leer(Idioma.ES), [">> ¡No tienes suficiente energía! (necesitas 10)"] as Array[String], "aviso de energía de la habilidad 2")
	# Sube el daño crítico 50 (nivel 0) por 10 de energía. No falla ni tira dados.
	j.energia = 100.0
	_cierto(c.accion_jugador(Combate.Accion.HABILIDAD_2), "la habilidad 2 consume el turno")
	_igual(a.bono_dano_critico, 50.0, "sube el daño crítico 50")
	_igual(a.dano_critico_en_combate(j), 250.0, "daño crítico de combate: 250")
	_igual(j.energia, 90.0, "gasta 10")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Concentración】! Daño crítico +50 (ahora 250), se gasta en tu próximo crítico"] as Array[String], "registro de la habilidad 2")
	_igual(Idioma.unir(a.textos_estado(c.duelo), " | ")[Idioma.ES], "Concentración: daño crítico +50 (se gasta en el próximo crítico)", "estado con la subida")
	_sin_tiradas_pendientes(banco, "habilidad 2")
	banco.turno_enemigo_en_blanco()
	# Con la subida puesta no se vuelve a usar (y ese aviso va antes que el de la energía).
	j.energia = 5.0
	_cierto(not c.accion_jugador(Combate.Accion.HABILIDAD_2), "no se acumula")
	_igual(banco.leer(Idioma.ES), [">> Ya tienes el daño crítico subido (+50), ¡haz un crítico antes de volver a usarla!"] as Array[String], "aviso de que ya está subido")
	_igual(j.energia, 5.0, "el aviso no gasta energía")
	j.energia = 90.0

	# Un golpe sin crítico no gasta la subida (y gana una capa).
	banco.azar.guion([1], [90.0])
	c.accion_jugador(Combate.Accion.BASICO)
	_igual(a.bono_dano_critico, 50.0, "sin crítico la subida se queda")
	_igual(a.capas_pasiva_1, 1, "…y gana una capa")
	banco.leer(Idioma.ES)
	banco.turno_enemigo_en_blanco()

	# Pasiva 2 (nivel 1: 15 %). El crítico (0 < 32,5) usa la subida: 70 × 50 % × 2,5 × 0,75 = 65,625;
	# la gasta, quita la capa y pone la pasiva 2, y avisa en ese orden.
	j.poner_nivel(Jugador.Ranura.PASIVA_2, 1)
	j.pasiva_2_desbloqueada = true
	vida_enemigo = e.vida
	banco.azar.guion([1], [0.0])
	c.accion_jugador(Combate.Accion.BASICO)
	_igual(e.vida, vida_enemigo - 65.625, "el crítico usa la subida de la habilidad 2")
	_igual(a.bono_dano_critico, 0.0, "el crítico gasta la subida")
	_igual(a.capas_pasiva_1, 0, "…y quita las capas")
	_igual(a.reduccion_pasiva_2, 15.0, "pasiva 2: el enemigo hará un 15 % menos")
	_igual(c.duelo.reduccion_dano_recibido(), 15.0, "cuenta como reducción del daño recibido")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "¡Crítico!", "¡Le haces 66 de daño a Slime!",
			">> Se gasta la subida de daño crítico de【Concentración】.", ">> Se quita la subida de prob. de crítico de【La Próxima Seguro】.",
			">> Perturbar: ¡este golpe le rompe el ritmo al enemigo! En su próximo turno hace un -15% de daño"] as Array[String], "registro del crítico que lo gasta todo")
	_igual(Idioma.unir(a.textos_estado(c.duelo), " | ")[Idioma.ES], "Perturbar: el enemigo hace un -15% de daño en su próximo turno", "estado con la pasiva 2")
	_igual(IAEnemigo.new(c.duelo).dano_al_jugador(HabilidadesEnemigo.GOLPE), 15.0 * RESTO_ASESINO * 0.85, "la IA cuenta la pasiva 2")

	# El enemigo acierta el golpe normal: 15 × 150/190 × 0,85 = 10,07. Al acabar su turno se pierde.
	banco.azar.guion([1], [0.0, 50.0])
	c.resolver_turno_enemigo()
	_igual(j.vida, 80.0 - 15.0 * RESTO_ASESINO * 0.85, "la pasiva 2 le quita el 15 % al golpe")
	_igual(a.reduccion_pasiva_2, 0.0, "se pierde al acabar el turno del enemigo")
	_igual(banco.leer(Idioma.ES), ["¡Slime usa【Golpe】!", "¡Recibes 10 de daño!"] as Array[String], "registro del golpe reducido (perderla no avisa)")
	_sin_tiradas_pendientes(banco, "pasiva 2")

	# Otro crítico la vuelve a poner igual (no se acumula); si el enemigo falla, se pierde igual.
	a.reduccion_pasiva_2 = 15.0
	banco.azar.guion([1], [0.0])
	c.accion_jugador(Combate.Accion.BASICO)
	_igual(a.reduccion_pasiva_2, 15.0, "otro crítico no la acumula")
	banco.leer(Idioma.ES)
	banco.turno_enemigo_en_blanco()
	_igual(a.reduccion_pasiva_2, 0.0, "si el enemigo falla, se pierde igual")

	# Los tres efectos a la vez, en los tres idiomas.
	a.capas_pasiva_1 = 2
	a.bono_dano_critico = 50.0
	a.reduccion_pasiva_2 = 15.0
	_igual(Idioma.unir(a.textos_estado(c.duelo), " | "), {
		"zh": "下次一定:暴击率+25(2/3层) | 专注:暴击伤害+50(下次暴击用掉) | 扰乱:敌人下一回合造成的伤害-15%",
		"es": "La Próxima Seguro: prob. de crítico +25 (2/3 capas) | Concentración: daño crítico +50 (se gasta en el próximo crítico) | Perturbar: el enemigo hace un -15% de daño en su próximo turno",
		"en": "Next Time for Sure: crit rate +25 (2/3 stacks) | Focus: crit damage +50 (spent on your next crit) | Disrupt: the enemy deals -15% damage on its next turn",
	}, "estado con todo, en los tres idiomas")
	a.limpiar_estado()

	# Definitiva: con menos de 80 de energía, no (no hace falta tenerla llena).
	j.energia = 79.0
	_cierto(not c.definitiva_disponible(), "con 79 de energía no está disponible")
	_cierto(not c.accion_jugador(Combate.Accion.DEFINITIVA), "…ni se usa")
	_igual(banco.leer(Idioma.ES), [">> ¡No tienes suficiente energía para【Superataque】! (necesitas 80)"] as Array[String], "aviso de energía de la definitiva")
	j.energia = 85.0
	_cierto(c.definitiva_disponible(), "con 80 ya está disponible")
	# Falla: la energía se queda y no se tira el crítico (la pasiva 1 gana su capa).
	banco.azar.guion([100], [])
	_cierto(c.accion_jugador(Combate.Accion.DEFINITIVA), "fallar la definitiva consume el turno")
	_igual(j.energia, 85.0, "si falla, no gasta energía")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Superataque】!", "...¡pero falla!", ">> La Próxima Seguro: no ha sido crítico, prob. de crítico +12.5 (1/3 capas, ahora 32.5)"] as Array[String], "registro de la definitiva fallada")
	banco.turno_enemigo_en_blanco()
	# Crítica (0 < 32,5): 70 × 100 % × 2 × 0,75 = 105. Gasta 80 y le quedan 5.
	vida_enemigo = e.vida
	banco.azar.guion([1], [0.0])
	c.accion_jugador(Combate.Accion.DEFINITIVA)
	_igual(e.vida, vida_enemigo - 105.0, "definitiva crítica")
	_cierto(c.duelo.ultimo_golpe_critico, "la definitiva puede ser crítica")
	_igual(j.energia, 5.0, "gasta 80 y la que sobra se queda")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Superataque】!", "¡Crítico!", "¡Le haces 105 de daño a Slime!", ">> Se quita la subida de prob. de crítico de【La Próxima Seguro】.",
			">> Perturbar: ¡este golpe le rompe el ritmo al enemigo! En su próximo turno hace un -15% de daño"] as Array[String], "registro de la definitiva")
	_sin_tiradas_pendientes(banco, "definitiva del Asesino")
	banco.turno_enemigo_en_blanco()

	# Al acabar el combate se pierden la subida, las capas y la pasiva 2.
	a.capas_pasiva_1 = 2
	a.bono_dano_critico = 50.0
	a.reduccion_pasiva_2 = 15.0
	e.vida = 1.0
	banco.azar.guion([1], [90.0])
	c.accion_jugador(Combate.Accion.BASICO)
	_cierto(c.fase == Combate.Fase.TERMINADO and c.victoria, "el básico lo mata: victoria")
	_cierto(_sin_estado_de_combate(c), "al terminar no queda nada del Asesino")


## 检查刺客突破(): la condición del 突破 que el Asesino cumpla antes en la partida queda apuntada, sin
## avisar, y ya no cambia: 4 críticos seguidos (刺客突破_连续暴击) → 拳脚武师; un crítico de combate de
## 100 o más (刺客突破_暴击率) → 虎杖悠仁. La cuenta de críticos sigue de un combate al siguiente.
func _probar_evolucion_del_asesino() -> void:
	_empezar("Asesino: 突破")
	var banco := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_ASESINO)
	var j := banco.jugador
	var c := banco.combate
	banco.enemigo.vida_max = 1000.0
	banco.enemigo.vida = 1000.0
	for golpe in 3:
		banco.azar.guion([1], [0.0])
		c.accion_jugador(Combate.Accion.BASICO)
		banco.turno_enemigo_en_blanco()
	_igual(j.asesino_criticos_seguidos, 3, "tres críticos seguidos")
	_igual(j.asesino_evolucion, "", "con tres todavía no")
	banco.azar.guion([1], [90.0])
	c.accion_jugador(Combate.Accion.BASICO)
	banco.turno_enemigo_en_blanco()
	_igual(j.asesino_criticos_seguidos, 0, "un golpe sin crítico corta la cuenta")
	# Dos críticos, y el segundo gana el combate: la cuenta sigue en el siguiente.
	banco.azar.guion([1], [0.0])
	c.accion_jugador(Combate.Accion.BASICO)
	banco.turno_enemigo_en_blanco()
	banco.enemigo.vida = 1.0
	banco.azar.guion([1], [0.0])
	c.accion_jugador(Combate.Accion.BASICO)
	_cierto(c.fase == Combate.Fase.TERMINADO and c.victoria, "el segundo crítico gana el combate")
	_igual(j.asesino_criticos_seguidos, 2, "acabar el combate no borra la cuenta")
	banco.enemigo.vida = 1000.0
	c.empezar(banco.enemigo, 1)
	banco.azar.guion([1], [0.0])
	c.accion_jugador(Combate.Accion.BASICO)
	banco.turno_enemigo_en_blanco()
	_igual(j.asesino_evolucion, "", "tres seguidos (uno en este combate): todavía no")
	banco.leer(Idioma.ES)
	banco.azar.guion([1], [0.0])
	c.accion_jugador(Combate.Accion.BASICO)
	_igual(j.asesino_criticos_seguidos, 4, "cuatro críticos seguidos")
	_igual(j.asesino_evolucion, Jugador.CLASE_ARTISTA_MARCIAL, "cuatro seguidos: 拳脚武师")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "¡Crítico!", "¡Le haces 52 de daño a Slime!"] as Array[String], "sin ningún aviso")
	banco.turno_enemigo_en_blanco()
	# Una vez apuntado ya no cambia, aunque luego llegue a 100 de crítico.
	j.extra_prob_critico = 80.0
	j.actualizar_stats_finales()
	_igual(j.asesino_evolucion, Jugador.CLASE_ARTISTA_MARCIAL, "ya apuntado, no cambia")
	_sin_tiradas_pendientes(banco, "críticos seguidos")

	# Crítico de combate de 100: pre-avanzada (40) + 3 capas de la pasiva 1 a nivel 5 (20 cada una).
	var otro := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_ASESINO)
	var j2 := otro.jugador
	otro.enemigo.vida_max = 1000.0
	otro.enemigo.vida = 1000.0
	j2.pre_avanzada_desbloqueada = true
	j2.pasiva_1_desbloqueada = true
	j2.poner_nivel(Jugador.Ranura.PASIVA_1, 5)
	j2.actualizar_stats_finales()
	for fallo in 2:
		otro.azar.guion([100], [])
		otro.combate.accion_jugador(Combate.Accion.BASICO)
		otro.turno_enemigo_en_blanco()
	_igual(otro.asesino.prob_critico_en_combate(j2), 80.0, "40 + 2 capas × 20")
	_igual(j2.asesino_evolucion, "", "con 80 todavía no")
	otro.azar.guion([100], [])
	otro.combate.accion_jugador(Combate.Accion.BASICO)
	_igual(j2.asesino_evolucion, Jugador.CLASE_GAGAGUGU, "con 100 de crítico de combate: 虎杖悠仁")
	_igual(otro.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "...¡pero falla!", ">> La Próxima Seguro: no ha sido crítico, prob. de crítico +20 (3/3 capas, ahora 100)"] as Array[String], "sin ningún aviso más")
	otro.turno_enemigo_en_blanco()
	# Aunque el crítico quite las capas (y baje) y luego haga cuatro seguidos, ya no cambia.
	for golpe in 4:
		otro.azar.guion([1], [0.0])
		otro.combate.accion_jugador(Combate.Accion.BASICO)
		otro.turno_enemigo_en_blanco()
	_igual(j2.asesino_criticos_seguidos, 4, "cuatro críticos seguidos")
	_igual(j2.asesino_evolucion, Jugador.CLASE_GAGAGUGU, "ya apuntado, no cambia")
	_sin_tiradas_pendientes(otro, "crítico de 100")

	# Fuera de combate cuenta el crítico de siempre (更新最终数值()); las otras clases no apuntan nada.
	var fuera := Jugador.crear(Jugador.CLASE_ASESINO)
	fuera.extra_prob_critico = 79.0
	fuera.actualizar_stats_finales()
	_igual(fuera.asesino_evolucion, "", "con 99 de crítico, no")
	fuera.extra_prob_critico = 80.0
	fuera.actualizar_stats_finales()
	_igual(fuera.asesino_evolucion, Jugador.CLASE_GAGAGUGU, "con 100, al actualizar los stats: 虎杖悠仁")
	var guerrero := Jugador.crear(Jugador.CLASE_GUERRERO)
	guerrero.extra_prob_critico = 100.0
	guerrero.actualizar_stats_finales()
	_igual(guerrero.asesino_evolucion, "", "las otras clases no apuntan nada")


## 转职 (Jugador.evolucionar()): stats nuevos, vida, energía del básico y tabla de números.
func _probar_evolucion() -> void:
	_empezar("Jugador: 转职")
	_igual(Jugador.clase_original(Jugador.CLASE_ESCUDERO_ESPINAS), Jugador.CLASE_TANQUE, "el 荆棘盾兵 sale del Tanque")
	_igual(Jugador.clase_original(Jugador.CLASE_TANQUE), Jugador.CLASE_TANQUE, "una clase base es su propia original")

	# Tanque → 荆棘盾兵 (vida +20 %, ataque −20 %, defensa +25 %): 120 → 144, 40 → 32, 80 → 100. Con la
	# vida llena, sigue llena.
	var j := Jugador.crear(Jugador.CLASE_TANQUE)
	j.evolucionar(Jugador.CLASE_ESCUDERO_ESPINAS)
	_igual(j.clase, Jugador.CLASE_ESCUDERO_ESPINAS, "cambia de clase")
	_igual(j.vida_maxima(), 144.0, "vida máxima 120 × 1,2")
	_igual(j.vida, 144.0, "con la vida llena, sigue llena")
	_igual(j.ataque, 32.0, "ataque 40 × 0,8")
	_igual(j.defensa, 100.0, "defensa 80 × 1,25")
	_igual(j.energia_por_basico, 15.0, "el básico da 15 de energía (进阶职业_普攻获得能量)")
	_igual(j.valores_habilidad, [50.0, 25.0, 50.0, 35.0, 15.0, 75.0, 35.0, 0.0, 0.0] as Array[float], "sus números a nivel 0")
	_igual(j.nombre_habilidad(1), "玻璃脆盾", "los nombres de sus habilidades")

	# A medias, con extras de amuletos y niveles subidos: la vida sube lo mismo que la máxima, los
	# extras no cambian y los niveles se quedan (con la tabla del 荆棘盾兵).
	var medio := Jugador.crear(Jugador.CLASE_TANQUE)
	medio.extra_vida = 30.0
	medio.extra_ataque = 5.0
	medio.extra_defensa = 10.0
	medio.actualizar_stats_finales()
	medio.vida = 60.0
	medio.niveles.assign([2, 1, 0, 0, 3, 0])
	medio.actualizar_habilidades()
	medio.evolucionar(Jugador.CLASE_ESCUDERO_ESPINAS)
	_igual(medio.vida_maxima(), 174.0, "144 + 30 de los amuletos")
	_igual(medio.vida, 84.0, "60 + 24")
	_igual(medio.ataque, 37.0, "32 + 5")
	_igual(medio.defensa, 110.0, "100 + 10")
	_igual(medio.valores_habilidad, [70.0, 30.0, 60.0, 42.0, 15.0, 75.0, 35.0, 75.0, 0.0] as Array[float], "los niveles se quedan")

	# La pre-avanzada del Tanque (defensa base +30 %) deja de sumar tras el 转职, salvo con
	# 转职后保留准进阶加成.
	var pre := Jugador.crear(Jugador.CLASE_TANQUE)
	pre.pre_avanzada_desbloqueada = true
	pre.actualizar_stats_finales()
	_igual(pre.defensa, 104.0, "Tanque con la pre-avanzada: 80 + 24")
	pre.evolucionar(Jugador.CLASE_ESCUDERO_ESPINAS)
	_igual(pre.defensa, 100.0, "tras el 转职, la pre-avanzada ya no suma")
	var de_clases: Dictionary = Datos.juego[Datos.S_CLASES]
	de_clases["转职后保留准进阶加成"] = true
	pre.actualizar_stats_finales()
	_igual(pre.defensa, 130.0, "con 转职后保留准进阶加成 sigue sumando: 100 + 30")
	de_clases["转职后保留准进阶加成"] = false
	pre.actualizar_stats_finales()

	# Un 转职 que baja la vida máxima no deja al jugador por debajo de 1: Guerrero → 重装骑士 (stats fijos 80 / 100 / 100,
	# respuesta S1 del 2026-12-01; en eljuego.py, vida −25 %, ataque y defensa +30 %) con 10 de vida: 10 − 20 → 1.
	var caballero := Jugador.crear(Jugador.CLASE_GUERRERO)
	caballero.vida = 10.0
	caballero.evolucionar(Jugador.CLASE_CABALLERO)
	_igual(caballero.vida_maxima(), 80.0, "vida máxima fija: 80")
	_igual(caballero.vida, 1.0, "la vida no baja de 1")
	_igual(caballero.ataque, 100.0, "ataque fijo: 100")
	_igual(caballero.defensa, 100.0, "defensa fija: 100")
	_igual(caballero.energia_por_basico, 20.0, "el básico pasa a dar 20")

	# Las del Asesino toman stats fijos: 虎杖悠仁 (gagagugu: vida 125 —la del PDF, respuesta S2: fila de 转职固定数值—,
	# ataque 50, defensa 50, crítico 10, daño crítico 150; el básico da 10; cambios del usuario del 2026-11-16 y del
	# 2026-12-02) y 拳脚武师 (70, 30, 65, 20, 150; el básico no da nada y pierde la energía).
	var gagagugu := Jugador.crear(Jugador.CLASE_ASESINO)
	gagagugu.evolucionar(Jugador.CLASE_GAGAGUGU)
	_igual([gagagugu.vida_maxima(), gagagugu.vida, gagagugu.ataque, gagagugu.defensa, gagagugu.prob_critico_base,
			gagagugu.dano_critico_base, gagagugu.energia_por_basico], [125.0, 125.0, 50.0, 50.0, 10.0, 150.0, 10.0],
			"虎杖悠仁: vida (80 → 125, llena), ataque, defensa, crítico, daño crítico y energía del básico")
	var artista := Jugador.crear(Jugador.CLASE_ASESINO)
	artista.energia = 60.0
	artista.vida = 40.0
	artista.evolucionar(Jugador.CLASE_ARTISTA_MARCIAL)
	_igual([artista.vida_maxima(), artista.vida, artista.ataque, artista.defensa, artista.prob_critico_base,
			artista.dano_critico_base, artista.energia_por_basico, artista.energia], [70.0, 30.0, 30.0, 65.0, 20.0, 150.0, 0.0, 0.0],
			"拳脚武师: vida (40 − 10), ataque, defensa, crítico, daño crítico, energía del básico y energía")

	# Jugador.crear() con una avanzada: la original + 转职, como la orden «class» de la consola (que no
	# desbloquea la pre-avanzada).
	var directo := Jugador.crear(Jugador.CLASE_ESCUDERO_ESPINAS)
	_igual([directo.clase, directo.vida, directo.ataque, directo.defensa], [Jugador.CLASE_ESCUDERO_ESPINAS, 144.0, 32.0, 100.0],
			"creado directamente como 荆棘盾兵")
	_cierto(not directo.pre_avanzada_desbloqueada, "sin la pre-avanzada")


## 荆棘盾兵 nivel 0 (el Tanque tras el 转职: vida 144, ataque 32, defensa 100, precisión 80); sus números
## [50, 25, 50, 35, 15, 75, 35, 0, 0]. Su defensa deja pasar 1 − 100/250 = 0,6: el golpe normal del
## enemigo de prueba (15) le quita 9. El escudo estalla con 100 × 35 % = 35, que la defensa del
## enemigo deja en 26,25.
func _probar_escudero() -> void:
	_empezar("荆棘盾兵")
	var banco := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_ESCUDERO_ESPINAS)
	var c := banco.combate
	var s := banco.escudero
	var j := banco.jugador
	var e := banco.enemigo
	_cierto(s != null, "la clase del combate es EscuderoDeEspinas")
	_igual(j.vida, 144.0, "vida del 转职")
	_igual(s.defensa_en_combate(j), 100.0, "sin la habilidad 2, la defensa de siempre")
	_igual(s.dano_de_estallido(j), 35.0, "el escudo estalla con el 35 % de la defensa")

	# Habilidad 1: sin 20 de energía, no; con ella, 100 × 25 % = 25 de escudo (tope 50). No tira dados.
	_cierto(not c.accion_jugador(Combate.Accion.HABILIDAD_1), "sin 20 de energía no hay escudo")
	_igual(c.fase, Combate.Fase.TURNO_JUGADOR, "sigue siendo su turno")
	_igual(banco.leer(Idioma.ES), [">> ¡No tienes suficiente energía! (necesitas 20)"] as Array[String], "aviso de energía de la habilidad 1")
	j.energia = 100.0
	_cierto(c.accion_jugador(Combate.Accion.HABILIDAD_1), "la habilidad 1 consume el turno")
	_igual(j.escudo, 25.0, "25 de escudo")
	_igual(j.energia, 80.0, "gasta 20 de energía")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Escudo de Cristal】! Ganas 25 de escudo (25/50)"] as Array[String], "registro de la habilidad 1")
	_sin_tiradas_pendientes(banco, "habilidad 1")
	banco.turno_enemigo_en_blanco()
	c.accion_jugador(Combate.Accion.HABILIDAD_1)
	_igual(j.escudo, 50.0, "segundo uso: 50, el tope")
	banco.turno_enemigo_en_blanco()
	_cierto(not c.accion_jugador(Combate.Accion.HABILIDAD_1), "con el escudo en el tope no se usa")
	_igual(banco.leer(Idioma.ES), [">> ¡Tu escudo ya está lleno! (máximo 50)"] as Array[String], "aviso de escudo lleno")
	_igual(j.energia, 60.0, "el aviso no gasta energía")

	# Habilidad 2: +15 % de defensa por capa durante los 2 turnos siguientes del enemigo. Sin energía ni dados.
	_cierto(c.accion_jugador(Combate.Accion.HABILIDAD_2), "la habilidad 2 consume el turno")
	_igual(s.capas_habilidad_2, 1, "una capa")
	_igual(s.turnos_habilidad_2, 2, "dura los 2 turnos siguientes del enemigo")
	_igual(s.defensa_en_combate(j), 115.0, "defensa 100 × 1,15")
	_igual(j.energia, 60.0, "no gasta energía")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Con la Frente en Alto】! Defensa +15% (1/2 capas, durante los 2 turnos siguientes del enemigo)"] as Array[String], "registro de la habilidad 2")
	_igual(Idioma.unir(s.textos_estado(c.duelo), " | ")[Idioma.ES], "Con la Frente en Alto: defensa +15% (1 capas, quedan 2 turnos)", "estado con una capa")
	_sin_tiradas_pendientes(banco, "habilidad 2")
	banco.turno_enemigo_en_blanco()
	_igual(s.turnos_habilidad_2, 1, "el turno del enemigo cuenta")
	c.accion_jugador(Combate.Accion.HABILIDAD_2)
	_igual(s.capas_habilidad_2, 2, "dos capas")
	_igual(s.turnos_habilidad_2, 2, "usarla otra vez empieza la cuenta de nuevo")
	_igual(s.defensa_en_combate(j), 130.0, "defensa 100 × 1,3")
	banco.turno_enemigo_en_blanco()
	c.accion_jugador(Combate.Accion.HABILIDAD_2)
	_igual(s.capas_habilidad_2, 2, "no pasa del tope de capas")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Con la Frente en Alto】! Defensa +30% (2/2 capas, durante los 2 turnos siguientes del enemigo)"] as Array[String], "registro con el tope de capas")
	banco.turno_enemigo_en_blanco()
	# La habilidad 1 sale de la defensa de combate: tope 130 × 50 % = 65, así que caben 15 más.
	c.accion_jugador(Combate.Accion.HABILIDAD_1)
	_igual(j.escudo, 65.0, "el tope sube con la defensa de combate")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Escudo de Cristal】! Ganas 15 de escudo (65/65)"] as Array[String], "registro: gana lo que cabe")
	# Segundo turno del enemigo: se acaban las capas (y lo avisa). El escudo de más se queda.
	banco.azar.guion([100], [0.0])
	c.resolver_turno_enemigo()
	_igual(s.capas_habilidad_2, 0, "se pierden las capas")
	_igual(s.defensa_en_combate(j), 100.0, "vuelve la defensa de siempre")
	_igual(j.escudo, 65.0, "el escudo se queda aunque pase del tope")
	_igual(banco.leer(Idioma.ES), ["¡Slime usa【Golpe】!", "...¡pero falla!", ">> Se acaba la defensa extra de【Con la Frente en Alto】."] as Array[String], "aviso de que se acaba")
	_igual(Idioma.unir(s.textos_estado(c.duelo), " | ")[Idioma.ES], "", "sin nada en el estado")

	# Definitiva: sin la energía llena, no; si falla (100 > 80), se quedan el escudo y la energía.
	_cierto(not c.accion_jugador(Combate.Accion.DEFINITIVA), "sin energía no hay definitiva")
	_igual(banco.leer(Idioma.ES), [">> ¡No tienes suficiente energía para【Escudo Explosivo】! (necesitas 100)"] as Array[String], "aviso de energía de la definitiva")
	j.energia = 100.0
	banco.azar.guion([100], [])
	_cierto(c.accion_jugador(Combate.Accion.DEFINITIVA), "fallar la definitiva consume el turno")
	_igual(j.escudo, 65.0, "si falla, el escudo se queda")
	_igual(j.energia, 100.0, "…y la energía también")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Escudo Explosivo】!", "...¡pero falla!", ">> Has fallado, el escudo y la energía se quedan."] as Array[String], "registro de la definitiva fallada")
	banco.turno_enemigo_en_blanco()
	# Acierta: (65 × 75 % + 100 × 35 %) × 0,75 = 62,8125; gasta la energía y el escudo, que estalla
	# (26,25). Nunca es crítica.
	banco.azar.guion([1], [0.0])
	c.accion_jugador(Combate.Accion.DEFINITIVA)
	_igual(e.vida, 200.0 - 62.8125 - 26.25, "pega escudo y defensa, y el escudo estalla")
	_cierto(not c.duelo.ultimo_golpe_critico, "la definitiva no puede ser crítica")
	_igual(j.escudo, 0.0, "gasta el escudo")
	_igual(j.energia, 0.0, "gasta la energía")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Escudo Explosivo】!", "¡Le haces 63 de daño a Slime!", ">> Gastas 65 de escudo.",
			">> ¡Se rompe el escudo! ¡Los trozos salen disparados contra el enemigo!",
			">> Escudo de Cristal · escudo roto: ¡le haces 26 de daño a Slime!"] as Array[String], "registro de la definitiva con escudo")
	_sin_tiradas_pendientes(banco, "definitiva con escudo")
	banco.turno_enemigo_en_blanco()
	# Sin escudo también se puede: solo la parte de la defensa, 100 × 35 % × 0,75 = 26,25, sin estallido.
	j.energia = 100.0
	banco.azar.guion([1], [0.0])
	c.accion_jugador(Combate.Accion.DEFINITIVA)
	_igual(e.vida, 200.0 - 62.8125 - 26.25 - 26.25, "sin escudo, la parte de la defensa")
	_igual(j.energia, 0.0, "gasta la energía")
	_igual(banco.leer(Idioma.ES), ["¡Usas【Escudo Explosivo】!", "¡Le haces 26 de daño a Slime!"] as Array[String], "sin escudo: ni lo gasta ni estalla")
	banco.turno_enemigo_en_blanco()
	# El básico: 32 × 50 % × 0,75 = 12 y 15 de energía.
	banco.azar.guion([1], [50.0])
	c.accion_jugador(Combate.Accion.BASICO)
	_igual(e.vida, 200.0 - 62.8125 - 26.25 - 26.25 - 12.0, "el básico")
	_igual(j.energia, 15.0, "el básico que acierta da 15")
	_sin_tiradas_pendientes(banco, "básico del 荆棘盾兵")

	# Un golpe que le rompe el escudo (5): a la vida llegan 4 y el escudo estalla. «Golpe» = 4 + 5 × 50 %
	# = 6,5, lejos de las líneas de las pasivas (20 % y 30 % de 144). En cada turno de esta parte el
	# jugador falla el básico (100 > 80) y el enemigo da el golpe normal y acierta (1).
	var rompe := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_ESCUDERO_ESPINAS)
	rompe.jugador.escudo = 5.0
	_turno_con_golpe(rompe)
	_igual(rompe.jugador.vida, 140.0, "a la vida llega lo que no paró el escudo")
	_igual(rompe.enemigo.vida, 200.0 - 26.25, "el escudo estalla")
	_igual(rompe.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "...¡pero falla!", "¡Slime usa【Golpe】!", "¡Tu escudo bloquea 5 de daño!", "¡Recibes 4 de daño!",
			">> ¡Se rompe el escudo! ¡Los trozos salen disparados contra el enemigo!", ">> Escudo de Cristal · escudo roto: ¡le haces 26 de daño a Slime!"] as Array[String], "registro del escudo roto")
	_sin_tiradas_pendientes(rompe, "escudo roto")

	# Pasiva 2 (nivel 1: el 10 %), como daño verdadero: 9 × 10 % = 0,9, que la defensa no reduce.
	var espinas := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_ESCUDERO_ESPINAS)
	espinas.jugador.pasiva_2_desbloqueada = true
	espinas.jugador.poner_nivel(Jugador.Ranura.PASIVA_2, 1)
	_turno_con_golpe(espinas)
	_igual(espinas.enemigo.vida, 200.0 - 0.9, "devuelve el 10 % sin que lo reduzca la defensa")
	_igual(espinas.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "...¡pero falla!", "¡Slime usa【Golpe】!", "¡Recibes 9 de daño!",
			">> Rosa con Espinas · devolver: ¡le haces 0.9 de daño a Slime! (daño verdadero)"] as Array[String], "registro de la pasiva 2")

	# Pasiva 1 (nivel 1: el 50 % del escudo de la habilidad 1, 12,5) y el contraataque de la pasiva
	# avanzada (35 × 50 % × 0,75 = 13,125), turno a turno. Las líneas son el 20 % y el 30 % de la vida
	# de antes del golpe.
	var estres := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_ESCUDERO_ESPINAS)
	var se := estres.escudero
	estres.jugador.pasiva_1_desbloqueada = true
	estres.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	# Con 40 de vida el golpe (9) pasa de 8 pero no de 12: salta la pasiva 1 (round(12,5) = 12, como en
	# Python) y se enfría 3 turnos, el de este golpe incluido.
	estres.jugador.vida = 40.0
	_turno_con_golpe(estres)
	_igual(estres.jugador.vida, 31.0, "recibe el golpe entero")
	_igual(estres.jugador.escudo, 12.5, "gana el 50 % del escudo de la habilidad 1")
	_igual(se.enfriamiento_pasiva_1, 2, "enfriándose: el turno del golpe ya contó")
	_igual(estres.enemigo.vida, 200.0, "sin contraataque (no pasa del 30 %)")
	_igual(estres.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "...¡pero falla!", "¡Slime usa【Golpe】!", "¡Recibes 9 de daño!",
			">> Reacción al Estrés: ¡ese golpe ha dolido! Ganas 12 de escudo (Escudo: 12/50)"] as Array[String], "registro de la pasiva 1")
	_igual(Idioma.unir(se.textos_estado(estres.combate.duelo), " | ")[Idioma.ES], "【Reacción al Estrés】en enfriamiento (quedan 2 turnos)", "estado mientras se enfría")
	# Con 31 el golpe pasa de 6,2, pero la pasiva 1 se está enfriando; no pasa de 9,3.
	estres.jugador.escudo = 0.0
	_turno_con_golpe(estres)
	_igual(estres.jugador.escudo, 0.0, "enfriándose, no salta")
	_igual(se.enfriamiento_pasiva_1, 1, "le queda un turno")
	_igual(estres.leer(Idioma.ES).back(), "¡Recibes 9 de daño!", "registro: nada después del golpe")
	# Con 22 pasa de 6,6: contraataca (sin enfriamiento). La pasiva 1 aún se enfría.
	_turno_con_golpe(estres)
	_igual(estres.enemigo.vida, 200.0 - 13.125, "el contraataque")
	_igual(estres.jugador.escudo, 0.0, "la pasiva 1 aún no salta")
	_igual(se.enfriamiento_pasiva_1, 0, "ya se ha enfriado")
	_igual(estres.leer(Idioma.ES).back(), ">> Pasiva avanzada · contraataque: ¡le haces 13 de daño a Slime!", "registro del contraataque")
	# Con 13, las dos: primero la pasiva 1 y luego el contraataque.
	_turno_con_golpe(estres)
	_igual(estres.jugador.vida, 4.0, "le quedan 4")
	_igual(estres.jugador.escudo, 12.5, "salta otra vez la pasiva 1")
	_igual(estres.enemigo.vida, 200.0 - 13.125 * 2.0, "y contraataca otra vez")
	_igual(estres.leer(Idioma.ES).slice(4), [">> Reacción al Estrés: ¡ese golpe ha dolido! Ganas 12 de escudo (Escudo: 12/50)",
			">> Pasiva avanzada · contraataque: ¡le haces 13 de daño a Slime!"] as Array[String], "registro: la pasiva 1 y luego el contraataque")
	se.capas_habilidad_2 = 2
	se.turnos_habilidad_2 = 1
	_igual(Idioma.unir(se.textos_estado(estres.combate.duelo), " | ")[Idioma.ES],
			"Con la Frente en Alto: defensa +30% (2 capas, quedan 1 turnos) | 【Reacción al Estrés】en enfriamiento (quedan 2 turnos)", "estado con las dos cosas")
	_sin_tiradas_pendientes(estres, "pasiva 1 y contraataque")

	# Con el escudo por encima del tope (65 de 50), un golpe todo parado (9 → «golpe» 4,5) pasa del 20 %
	# de 20, pero la pasiva 1 no tiene nada que dar: no salta ni se enfría.
	var lleno := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_ESCUDERO_ESPINAS)
	lleno.jugador.pasiva_1_desbloqueada = true
	lleno.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	lleno.jugador.vida = 20.0
	lleno.jugador.escudo = 65.0
	_turno_con_golpe(lleno)
	_igual(lleno.jugador.escudo, 56.0, "el escudo solo para el golpe")
	_igual(lleno.escudero.enfriamiento_pasiva_1, 0, "no se enfría")
	_igual(lleno.leer(Idioma.ES).slice(2), ["¡Slime usa【Golpe】!", "¡Tu escudo bloquea 9 de daño!", "¡Recibes 0 de daño!"] as Array[String], "registro sin la pasiva 1")
	# Con 50 de escudo, tras el golpe (41) solo caben 9 de los 12,5.
	var recorta := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_ESCUDERO_ESPINAS)
	recorta.jugador.pasiva_1_desbloqueada = true
	recorta.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	recorta.jugador.vida = 20.0
	recorta.jugador.escudo = 50.0
	_turno_con_golpe(recorta)
	_igual(recorta.jugador.escudo, 50.0, "gana solo lo que cabe")
	_igual(recorta.leer(Idioma.ES).back(), ">> Reacción al Estrés: ¡ese golpe ha dolido! Ganas 9 de escudo (Escudo: 50/50)", "registro: gana 9")

	# Si el golpe lo mata, ni estalla el escudo ni saltan las pasivas.
	var muere := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_ESCUDERO_ESPINAS)
	muere.jugador.pasiva_1_desbloqueada = true
	muere.jugador.pasiva_2_desbloqueada = true
	muere.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	muere.jugador.poner_nivel(Jugador.Ranura.PASIVA_2, 1)
	muere.jugador.vida = 3.0
	muere.jugador.escudo = 2.0
	_turno_con_golpe(muere)
	_cierto(muere.combate.fase == Combate.Fase.TERMINADO and not muere.combate.victoria, "el golpe lo mata")
	_igual(muere.enemigo.vida, 200.0, "muerto, no hace nada")
	_igual(muere.leer(Idioma.ES).slice(2), ["¡Slime usa【Golpe】!", "¡Tu escudo bloquea 2 de daño!", "¡Recibes 7 de daño!", "Has caído..."] as Array[String], "registro: solo la derrota")

	# El estallido puede acabar el combate en el turno del enemigo. Lo de después ya no hace daño (el
	# contraataque no sale), pero la pasiva 1 salta igual; al terminar se pierden su escudo y su enfriamiento.
	var gana := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_ESCUDERO_ESPINAS)
	gana.jugador.pasiva_1_desbloqueada = true
	gana.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	gana.jugador.vida = 20.0
	gana.jugador.escudo = 5.0
	gana.enemigo.vida = 20.0
	_turno_con_golpe(gana)
	_cierto(gana.combate.fase == Combate.Fase.TERMINADO and gana.combate.victoria, "el estallido lo mata: victoria")
	_igual(gana.leer(Idioma.ES).slice(3), ["¡Tu escudo bloquea 5 de daño!", "¡Recibes 4 de daño!", ">> ¡Se rompe el escudo! ¡Los trozos salen disparados contra el enemigo!",
			">> Escudo de Cristal · escudo roto: ¡le haces 26 de daño a Slime!", ">> Reacción al Estrés: ¡ese golpe ha dolido! Ganas 12 de escudo (Escudo: 12/50)",
			"¡Slime cae! ¡Has ganado el combate!"] as Array[String], "registro: sin contraataque tras matarlo")
	_igual(gana.jugador.escudo, 0.0, "al terminar se pierde el escudo")
	_igual(gana.escudero.enfriamiento_pasiva_1, 0, "…y el enfriamiento")


## Un turno de las pruebas del 荆棘盾兵: el jugador falla el básico (100 > 80) y el enemigo de prueba da
## el golpe normal y acierta (1), sin crítico (50 > 10).
func _turno_con_golpe(banco: Banco) -> void:
	banco.azar.guion([100, 1], [0.0, 50.0])
	banco.combate.accion_jugador(Combate.Accion.BASICO)
	banco.combate.resolver_turno_enemigo()


## Combate.dano_extra_al_enemigo() (玩家额外伤害()), con el enemigo de prueba (defensa 50 → 0,75).
func _probar_dano_extra() -> void:
	_empezar("Daño extra al enemigo")
	var banco := Banco.new(HABILIDADES_BASICAS, false, 1, Jugador.CLASE_TANQUE)
	var c := banco.combate
	var e := banco.enemigo
	var origen := Idioma.igual("Prueba")
	_igual(c.duelo.dano_extra_al_enemigo(10.0, false, origen), 7.5, "lo reduce la defensa del enemigo")
	_igual(e.vida, 192.5, "le quita la vida")
	_igual(banco.leer(Idioma.ES), [">> Prueba: ¡le haces 8 de daño a Slime!"] as Array[String], "registro")
	_igual(c.duelo.dano_extra_al_enemigo(10.0, true, origen), 10.0, "el daño verdadero no lo reduce la defensa")
	var mensajes := banco.mensajes.duplicate()
	_igual(banco.leer(Idioma.ES), [">> Prueba: ¡le haces 10 de daño a Slime! (daño verdadero)"] as Array[String], "registro del daño verdadero")
	_igual(mensajes.size(), 1, "un solo mensaje")
	if mensajes.size() == 1:
		_igual(mensajes[0], {"zh": ">> Prueba：对史莱姆造成了10点伤害！（真实伤害）", "es": ">> Prueba: ¡le haces 10 de daño a Slime! (daño verdadero)",
				"en": ">> Prueba: you deal 10 damage to Slime! (true damage)"}, "en los tres idiomas")
	# Los bonos de daño hecho no le suman; las reducciones sí le restan: 10 × 0,75 × 0,8 = 6.
	banco.jugador.bono_dano_hecho = 50.0
	banco.jugador.reduccion_dano_hecho = 20.0
	_igual(c.duelo.dano_extra_al_enemigo(10.0, false, origen), 6.0, "sin bono de daño, con reducción")
	banco.jugador.bono_dano_hecho = 0.0
	banco.jugador.reduccion_dano_hecho = 0.0
	banco.leer(Idioma.ES)
	# Nada que hacer: sin daño, o con el enemigo ya caído.
	_igual(c.duelo.dano_extra_al_enemigo(0.0, false, origen), 0.0, "sin daño no hace nada")
	e.vida = 0.0
	_igual(c.duelo.dano_extra_al_enemigo(10.0, false, origen), 0.0, "al enemigo caído no le hace nada")
	_igual(banco.leer(Idioma.ES).size(), 0, "…y no dice nada")
	_sin_tiradas_pendientes(banco, "daño extra")


# ---------------------------------------------------------------------------------------------
# IA y habilidades enemigas
# ---------------------------------------------------------------------------------------------

func _probar_ia() -> void:
	_empezar("IA de nivel 1")
	var banco := Banco.new(HABILIDADES_BASICAS)
	var e := banco.enemigo

	# Con el 50 % de vida: prob. de pastar = 0,5² × 100 = 25; 30 % de los ataques son fuertes.
	# Tramos: golpe 52,5 | fuerte 22,5 | pastar 25.
	e.vida = 100.0
	e.energia = 50.0
	banco.azar.guion([], [52.4, 52.6, 74.9, 75.1])
	_igual(IAEnemigo.decidir(banco.combate.duelo), Enemigo.Casilla.GOLPE, "tirada 52,4 → golpe")
	_igual(e.prob_recuperarse, 25.0, "probabilidad de pastar con media vida")
	_igual(e.proporcion_golpe_fuerte, 30.0, "proporción de golpes fuertes")
	_igual(IAEnemigo.decidir(banco.combate.duelo), Enemigo.Casilla.GOLPE_FUERTE, "tirada 52,6 → golpe fuerte")
	_igual(IAEnemigo.decidir(banco.combate.duelo), Enemigo.Casilla.GOLPE_FUERTE, "tirada 74,9 → golpe fuerte")
	_igual(IAEnemigo.decidir(banco.combate.duelo), Enemigo.Casilla.RECUPERACION, "tirada 75,1 → pastar")

	# Sin energía no puede ni el golpe fuerte ni pastar: todo va al golpe normal.
	e.energia = 0.0
	banco.azar.guion([], [99.9])
	_igual(IAEnemigo.decidir(banco.combate.duelo), Enemigo.Casilla.GOLPE, "sin energía solo queda el golpe")

	# Con la vida llena nunca pasta: golpe 70 | fuerte 30.
	e.vida = 200.0
	e.energia = 50.0
	banco.azar.guion([], [69.9, 99.9])
	_igual(IAEnemigo.decidir(banco.combate.duelo), Enemigo.Casilla.GOLPE, "vida llena, tirada 69,9 → golpe")
	_igual(IAEnemigo.decidir(banco.combate.duelo), Enemigo.Casilla.GOLPE_FUERTE, "vida llena, tirada 99,9 → golpe fuerte")
	_igual(e.prob_recuperarse, 0.0, "con la vida llena no quiere pastar")

	# Con la energía llena usa la definitiva sin tirar dados.
	e.energia = 100.0
	_igual(IAEnemigo.decidir(banco.combate.duelo), Enemigo.Casilla.DEFINITIVA, "energía llena → definitiva")
	_sin_tiradas_pendientes(banco, "decisiones de la IA")

	# Lo que no sirve de nada no se puede usar.
	_cierto(not e.puede_usar(HabilidadesEnemigo.PASTAR), "no pasta con la vida llena")
	e.vida = 150.0
	_cierto(e.puede_usar(HabilidadesEnemigo.PASTAR), "pasta si le falta vida")
	e.energia = 5.0
	_cierto(not e.puede_usar(HabilidadesEnemigo.PASTAR), "no pasta sin energía")
	_cierto(not e.puede_usar(HabilidadesEnemigo.GOLPE_FUERTE), "no da el golpe fuerte sin energía")
	_cierto(e.puede_usar(HabilidadesEnemigo.GOLPE), "el golpe normal siempre se puede")
	e.energia = 99.0
	_cierto(not e.puede_usar(HabilidadesEnemigo.ARDER_JUNTOS), "las de la casilla de definitiva piden la energía llena")
	e.energia = 100.0
	_cierto(e.puede_usar(HabilidadesEnemigo.ARDER_JUNTOS), "con la energía llena puede")
	_cierto(e.puede_usar(HabilidadesEnemigo.ENDURECERSE), "se endurece si no tiene el escudo al tope")
	e.escudo = e.escudo_maximo()
	_cierto(not e.puede_usar(HabilidadesEnemigo.ENDURECERSE), "no se endurece con el escudo al tope")
	e.escudo = 0.0
	e.enfriamiento_endurecerse = 1
	_cierto(not e.puede_usar(HabilidadesEnemigo.ENDURECERSE), "no se endurece en enfriamiento")
	e.turnos_sed_de_sangre = 1
	_cierto(not e.puede_usar(HabilidadesEnemigo.SED_DE_SANGRE), "no repite la sed de sangre mientras dura")


# ---------------------------------------------------------------------------------------------
# IA de los niveles 2 a 5
#
# Enemigo del Banco: vida 200, ataque 50, defensa 50, precisión 50, crítico 10 % × 200 % (de media × 1,1).
# Guerrero nuevo: vida 100, ataque 60, defensa 45, precisión 90, crítico 5 % × 170 % (de media × 1,035);
# básico 50 %, habilidad 2 75 % (+10 % por capa); cada capa da +6 de ataque y +4,5 de defensa.
# Lo que le hace cada habilidad enemiga al Guerrero si acierta (× RESTO_GUERRERO):
#   平A 15 → 11,54 · 至尊平A 25 → 19,23 · 重击 30 → 23,08 · 蛮横重击 40 → 30,77 · 汲取 35 → 26,92 ·
#   大招 50 → 38,46 · 究极大招 100 → 76,92
# Lo que le hace el Guerrero al enemigo: básico 60 × 50 % × 1,035 × 0,75 = 23,2875. La habilidad 2
# necesita al menos una capa (cambio del usuario del 2026-11-15): con una, 66 × 85 % × 0,75 = 42,075.
# En los niveles 4 y 5 la primera tirada entera de cada decisión es la del fallo (NO_FALLA = calcula).
# ---------------------------------------------------------------------------------------------

func _banco_ia(nivel: int, habilidades: Array[String], vida_enemigo: float = 200.0, energia_enemigo: float = 0.0,
		clase_zh: String = Jugador.CLASE_GUERRERO) -> Banco:
	var banco := Banco.new(habilidades, false, nivel, clase_zh)
	banco.enemigo.vida = vida_enemigo
	banco.enemigo.energia = energia_enemigo
	return banco


## Una decisión de la IA con las tiradas dadas: tiene que elegir `esperada` sin pedir tiradas que
## el guion no tenga ni dejar ninguna sin usar.
func _decide(banco: Banco, enteros: Array[int], reales: Array[float], esperada: int, que: String) -> void:
	banco.azar.guion(enteros, reales)
	_igual(IAEnemigo.decidir(banco.combate.duelo), esperada, que)
	_sin_tiradas_pendientes(banco, que)
	banco.azar.sin_guion = 0
	banco.azar.enteros.clear()
	banco.azar.reales.clear()


func _probar_ia_nivel_2() -> void:
	_empezar("IA de nivel 2")
	var banco := _banco_ia(2, HABILIDADES_BASICAS, 100.0, 50.0)
	var e := banco.enemigo
	var j := banco.jugador

	# Enemigo a media vida y jugador sano: 25 (nivel 1) − 0 (jugador sano) + 10 (él a medias) = 35.
	# Sus vidas se parecen poco (50 puntos de diferencia, más de 20): sin descuento.
	# Tramos: golpe 45,5 | fuerte 19,5 | pastar 35.
	_decide(banco, [], [45.4], C_GOLPE, "tirada 45,4 → golpe")
	_igual(e.prob_recuperarse, 35.0, "enemigo a media vida contra jugador sano")
	_igual(e.proporcion_golpe_fuerte, 30.0, "el nivel 2 no toca la proporción de golpes fuertes")
	_decide(banco, [], [45.6], C_FUERTE, "tirada 45,6 → golpe fuerte")
	_decide(banco, [], [64.9], C_FUERTE, "tirada 64,9 → golpe fuerte")
	_decide(banco, [], [65.1], C_RECUPERACION, "tirada 65,1 → pastar")

	# Jugador también a media vida: 25 − 10 (jugador herido) + 10 − 15 (misma proporción) = 10.
	j.vida = 50.0
	_decide(banco, [], [0.0], C_GOLPE, "decisión con los dos a media vida")
	_igual(e.prob_recuperarse, 10.0, "con los dos igual de heridos quiere pelear")
	# Jugador al 60 %: 25 − 8 + 10 − 7,5 (a 10 puntos de distancia: medio descuento) = 19,5.
	j.vida = 60.0
	_decide(banco, [], [0.0], C_GOLPE, "decisión con el jugador al 60 %")
	_igual(e.prob_recuperarse, 19.5, "el descuento por igualdad baja con la distancia")
	# Los dos sanos: 0 − 0 + 0 − 15 = −15, que en el sorteo cuenta como 0. Golpe 70 | fuerte 30.
	e.vida = 200.0
	j.vida = 100.0
	_decide(banco, [], [69.9], C_GOLPE, "los dos sanos, tirada 69,9 → golpe")
	_igual(e.prob_recuperarse, -15.0, "las ganas de pastar pueden salir negativas")
	_decide(banco, [], [70.1], C_FUERTE, "los dos sanos, tirada 70,1 → golpe fuerte")


func _probar_ia_nivel_3() -> void:
	_empezar("IA de nivel 3")
	var banco := _banco_ia(3, HABILIDADES_BASICAS, 100.0, 50.0)
	var e := banco.enemigo
	var j := banco.jugador

	# Puntos del enemigo contra el Guerrero: vida 100 = 100 → 0; ataque 50 < 60 → −2; defensa
	# 50 > 45 → +2; precisión 50 < 90 → −1; crítico 10 > 5 → +1; daño crítico 200 > 170 → +1. Total +1.
	# Pastar: 35 (nivel 2) − 1 × 3 = 32. Golpe fuerte: 30 + 1 × 2 = 32 %.
	# Tramos: golpe 46,24 | fuerte 21,76 | pastar 32.
	_decide(banco, [], [46.2], C_GOLPE, "tirada 46,2 → golpe")
	_igual(e.prob_recuperarse, 32.0, "un punto de ventaja: menos ganas de pastar")
	_igual(e.proporcion_golpe_fuerte, 32.0, "un punto de ventaja: más golpes fuertes")
	_decide(banco, [], [46.3], C_FUERTE, "tirada 46,3 → golpe fuerte")
	_decide(banco, [], [67.9], C_FUERTE, "tirada 67,9 → golpe fuerte")
	_decide(banco, [], [68.1], C_RECUPERACION, "tirada 68,1 → pastar")

	# La energía del jugador asusta a partir de la mitad: 75 → +10; 100 → +20; 50 → +0.
	j.energia = 75.0
	_decide(banco, [], [0.0], C_GOLPE, "decisión con el jugador a 75 de energía")
	_igual(e.prob_recuperarse, 42.0, "energía del jugador al 75 %")
	j.energia = 100.0
	_decide(banco, [], [0.0], C_GOLPE, "decisión con el jugador a 100 de energía")
	_igual(e.prob_recuperarse, 52.0, "energía del jugador llena")
	j.energia = 50.0
	_decide(banco, [], [0.0], C_GOLPE, "decisión con el jugador a 50 de energía")
	_igual(e.prob_recuperarse, 32.0, "hasta la mitad de la energía no cuenta")
	j.energia = 0.0

	# El escudo del enemigo cuenta como vida: 110 > 100 → +1. Total +2: 35 − 6 = 29; 30 + 4 = 34.
	e.escudo = 10.0
	_decide(banco, [], [0.0], C_GOLPE, "decisión con escudo")
	_igual(e.prob_recuperarse, 29.0, "con escudo tiene más «vida» que el jugador")
	_igual(e.proporcion_golpe_fuerte, 34.0, "dos puntos de ventaja")
	e.escudo = 0.0

	# Con dos capas el Guerrero tiene ataque 72 y defensa 54 > 50: la defensa pasa de +2 a −2.
	# Total −3: 35 + 9 = 44; 30 − 6 = 24.
	banco.guerrero.capas = 2
	_decide(banco, [], [0.0], C_GOLPE, "decisión contra dos capas")
	_igual(e.prob_recuperarse, 44.0, "compara con la defensa de combate del jugador")
	_igual(e.proporcion_golpe_fuerte, 24.0, "tres puntos de desventaja")
	banco.guerrero.capas = 0

	# Con sed de sangre su ataque es 65 > 60: el ataque pasa de −2 a +2. Total +5: 35 − 15 = 20; 40.
	e.turnos_sed_de_sangre = 2
	_decide(banco, [], [0.0], C_GOLPE, "decisión con sed de sangre")
	_igual(e.prob_recuperarse, 20.0, "compara con su ataque de combate")
	_igual(e.proporcion_golpe_fuerte, 40.0, "cinco puntos de ventaja")

	# Con la energía llena usa la definitiva sin pensar, sea la que sea.
	var ardiente := _banco_ia(3, CON_ARDER_JUNTOS, 90.0, 100.0)
	_decide(ardiente, [], [], C_DEFINITIVA, "俱焚 en cuanto puede, aunque le quede poca vida")
	var bomba := _banco_ia(3, CON_AUTODESTRUCCION, 40.0, 100.0)
	_decide(bomba, [], [], C_DEFINITIVA, "自爆 en cuanto puede, aunque no mate")
	# Sin pastar si casi no le falta vida: eso solo lo miran los niveles 4 y 5 (ver _probar_ia_nivel_4).
	# Con 195 de vida y la energía del jugador llena: golpe 65,05 | fuerte 33,51 | pastar 1,4375.
	var sobrado := _banco_ia(3, HABILIDADES_BASICAS, 195.0, 50.0)
	sobrado.jugador.energia = 100.0
	_decide(sobrado, [], [99.5], C_RECUPERACION, "pasta aunque solo le falten 5 de vida")
	_igual(sobrado.enemigo.prob_recuperarse, 1.4375, "ganas de pastar casi sano contra un jugador con la energía llena")


func _probar_ia_calculos() -> void:
	_empezar("IA de niveles 4 y 5: lo que calcula")
	var banco := _banco_ia(4, HABILIDADES_BASICAS)
	var e := banco.enemigo
	var j := banco.jugador
	var ia := IAEnemigo.new(banco.combate.duelo)

	# 敌人技能打玩家伤害(): el golpe acertado y sin crítico, tras la defensa del jugador.
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.GOLPE), 15.0 * RESTO_GUERRERO, "平A: 30 % del ataque")
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.GOLPE_FUERTE), 30.0 * RESTO_GUERRERO, "重击: 60 %")
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.ULTRADEFINITIVA), 100.0 * RESTO_GUERRERO, "究极大招: 200 %")
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.ABSORBER), 35.0 * RESTO_GUERRERO, "汲取: 70 %")
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.PASTAR), 0.0, "pastar no pega")
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.ENDURECERSE), 0.0, "endurecerse no pega")
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.SED_DE_SANGRE), 0.0, "la sed de sangre no pega")
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.AUTODESTRUCCION), 500.0 * RESTO_GUERRERO, "自爆: 250 % de su vida (200)")
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.ARDER_JUNTOS), 150.0 * RESTO_GUERRERO, "俱焚: quema media vida y pega el 150 % de lo quemado")
	e.vida = 80.0
	e.turnos_sed_de_sangre = 2
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.GOLPE), 19.5 * RESTO_GUERRERO, "con sed de sangre el ataque es 65")
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.AUTODESTRUCCION), 200.0 * RESTO_GUERRERO, "自爆 va con la vida que le queda, no con el ataque")
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.ARDER_JUNTOS), 60.0 * RESTO_GUERRERO, "俱焚 también")
	e.vida = 200.0
	e.turnos_sed_de_sangre = 0
	banco.guerrero.capas = 2
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.GOLPE), 15.0 * RESTO_GUERRERO_DOS_CAPAS, "cuenta la defensa de combate del jugador (capas)")
	banco.guerrero.capas = 0
	j.reduccion_dano_recibido = 20.0
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.GOLPE), 15.0 * RESTO_GUERRERO * 0.8, "cuenta la reducción de daño del jugador")
	j.bono_dano_recibido = 10.0
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.GOLPE), 15.0 * RESTO_GUERRERO * 0.9, "…y el bono de daño recibido")
	j.reduccion_dano_recibido = 0.0
	j.bono_dano_recibido = 0.0

	# 敌人技能命中率() y 敌人技能期望伤害(): × probabilidad de acertar; el golpe normal, además, × crítico medio.
	_igual(ia.prob_acierto(HabilidadesEnemigo.GOLPE_FUERTE), 0.5, "acierta la mitad de las veces")
	_igual(ia.prob_acierto(HabilidadesEnemigo.AUTODESTRUCCION), 1.0, "自爆 no falla")
	_igual(ia.prob_acierto(HabilidadesEnemigo.ARDER_JUNTOS), 1.0, "俱焚 no falla")
	_igual(ia.dano_esperado(HabilidadesEnemigo.GOLPE, false), 15.0 * RESTO_GUERRERO * 0.5 * 1.1, "平A: acierto y crítico medio")
	_igual(ia.dano_esperado(HabilidadesEnemigo.GOLPE_SUPREMO, false), 25.0 * RESTO_GUERRERO * 0.5 * 1.1, "至尊平A también puede ser crítico")
	_igual(ia.dano_esperado(HabilidadesEnemigo.GOLPE_FUERTE, false), 30.0 * RESTO_GUERRERO * 0.5, "重击 no puede ser crítico")
	_igual(ia.dano_esperado(HabilidadesEnemigo.ARDER_JUNTOS, false), 150.0 * RESTO_GUERRERO, "俱焚: el daño entero")
	_igual(ia.dano_esperado(HabilidadesEnemigo.GOLPE, true), 15.0 * RESTO_GUERRERO * 0.5 * 1.1, "contra el Guerrero (que no esquiva) el nivel 5 espera lo mismo")
	e.precision = 120.0
	_igual(ia.prob_acierto(HabilidadesEnemigo.GOLPE), 1.0, "la precisión no cuenta por encima de 100")
	e.precision = 50.0

	# 玩家出手伤害(): un golpe del jugador con el crítico de media.
	_igual(ia.dano_de_golpe_del_jugador(100.0), 75.0, "sin crítico: solo la defensa del enemigo")
	_igual(ia.dano_de_golpe_del_jugador(100.0, true), 77.625, "con crítico posible: × 1,035")
	_igual(ia.dano_de_golpe_del_jugador(100.0, false, true), 127.5, "con crítico seguro: × 170 %")
	_igual(ia.dano_de_golpe_del_jugador(100.0, false, false, true), 100.0, "el daño verdadero se salta la defensa")
	j.bono_dano_hecho = 20.0
	_igual(ia.dano_de_golpe_del_jugador(100.0), 90.0, "cuenta el bono de daño del jugador")
	j.bono_dano_hecho = 0.0

	# 玩家打敌人伤害(), 玩家最强一击() y 玩家威胁().
	_igual(ia.dano_basico_del_jugador(), 23.2875, "el básico con el crítico de media")
	# Sin capas el Guerrero no puede usar la habilidad 2 (cambio del usuario del 2026-11-15): no cuenta.
	_igual(ia.golpe_mas_fuerte_del_jugador(), 23.2875, "sin capas, su golpe más fuerte es el básico")
	_igual(ia.amenaza_del_jugador(false), 23.2875, "nivel 4: solo sabe del básico")
	_igual(ia.amenaza_del_jugador(true), 23.2875, "nivel 5: sin capas no cuenta la habilidad 2")
	j.energia = 100.0
	_igual(ia.amenaza_del_jugador(false), 46.575, "nivel 4: con la definitiva del jugador lista cuenta el doble")
	_igual(ia.amenaza_del_jugador(true), 23.2875, "nivel 5: sabe que la definitiva del Guerrero no pega")
	j.energia = 0.0
	banco.guerrero.capas = 1
	_igual(ia.amenaza_del_jugador(true), 42.075, "una capa: habilidad 2 al 85 % de 66")
	banco.guerrero.capas = 2
	_igual(ia.amenaza_del_jugador(false), 27.945, "dos capas: básico con ataque 72")
	_igual(ia.amenaza_del_jugador(true), 51.3, "dos capas: habilidad 2 al 95 % de 72")
	banco.guerrero.bono_definitiva = 5.0
	_igual(ia.amenaza_del_jugador(true), 58.425, "dos capas tras una definitiva (+5 por capa): ataque 82")
	banco.guerrero.capas = 0
	banco.guerrero.bono_definitiva = 0.0

	# 敌人保命后生命(): vida + escudo que tendría después (lo que cura, de media).
	e.vida = 20.0
	_igual(ia.vida_tras_salvarse(HabilidadesEnemigo.PASTAR), 40.0, "pastar cura de media el 10 % (20)")
	_igual(ia.vida_tras_salvarse(HabilidadesEnemigo.PASTAR_CON_ESTILO), 60.0, "霸气吃草 cura de media el 20 % (40)")
	_igual(ia.vida_tras_salvarse(HabilidadesEnemigo.ENDURECERSE), 57.5, "endurecerse da el 75 % de su defensa en escudo")
	_igual(ia.vida_tras_salvarse(HabilidadesEnemigo.ABSORBER), 20.0 + 35.0 * RESTO_GUERRERO * 0.25, "absorber cura la mitad del daño esperado")
	_igual(ia.vida_tras_salvarse(HabilidadesEnemigo.GOLPE), 20.0, "lo que no cura lo deja igual")
	e.vida = 195.0
	e.escudo = 50.0
	_igual(ia.vida_tras_salvarse(HabilidadesEnemigo.PASTAR), 250.0, "no cura por encima de la vida máxima")
	_igual(ia.vida_tras_salvarse(HabilidadesEnemigo.ENDURECERSE), 270.0, "el escudo no pasa de su tope (75)")
	e.escudo = 0.0

	# 回血会浪费(): le falta menos de la mitad de lo que cura de media.
	e.vida = 191.0
	_cierto(ia.curarse_es_desperdicio(HabilidadesEnemigo.PASTAR), "le faltan 9 y la mitad de la media es 10")
	_cierto(not ia.curarse_es_desperdicio(HabilidadesEnemigo.ENDURECERSE), "solo vale para pastar")
	e.vida = 190.0
	_cierto(not ia.curarse_es_desperdicio(HabilidadesEnemigo.PASTAR), "le faltan 10: ya no es desperdicio")
	_cierto(ia.curarse_es_desperdicio(HabilidadesEnemigo.PASTAR_CON_ESTILO), "霸气吃草 cura el doble: con 10 aún es desperdicio")
	e.vida = 180.0
	_cierto(not ia.curarse_es_desperdicio(HabilidadesEnemigo.PASTAR_CON_ESTILO), "le faltan 20")

	# 俱焚划算(): con media vida o más, y si lo que le queda aguanta el golpe del jugador.
	e.vida = 100.0
	_cierto(ia.compensa_arder(23.2875), "media vida justa y le quedarían 50")
	_cierto(not ia.compensa_arder(50.0), "le quedarían 50 y el jugador quita 50")
	e.escudo = 1.0
	_cierto(ia.compensa_arder(50.0), "el escudo cuenta: 51 > 50")
	e.escudo = 0.0
	e.vida = 99.0
	_cierto(not ia.compensa_arder(0.0), "con menos de media vida, nunca")
	e.vida = 200.0

	# 正在攒大招(): dos golpes normales más y llena la energía (solo con 大招 o 究极大招).
	e.energia = 70.0
	_cierto(ia.esta_cargando_definitiva(), "70 + 2 × 15 llega a 100")
	e.energia = 69.0
	_cierto(not ia.esta_cargando_definitiva(), "69 + 30 no llega")
	var supremo := _banco_ia(4, [HabilidadesEnemigo.GOLPE_SUPREMO, HabilidadesEnemigo.GOLPE_FUERTE, HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.ULTRADEFINITIVA], 200.0, 50.0)
	_cierto(IAEnemigo.new(supremo.combate.duelo).esta_cargando_definitiva(), "至尊平A da 25: con 50 ya está cargando")
	var kamikaze := _banco_ia(4, CON_AUTODESTRUCCION, 200.0, 90.0)
	_cierto(not IAEnemigo.new(kamikaze.combate.duelo).esta_cargando_definitiva(), "自爆 no se «carga»")

	# 伤害最高的格子(), 敌人斩杀() y 敌人保命() cuando no hay nada que hacer.
	e.energia = 100.0
	_igual(ia.casilla_mas_danina(false, true), C_DEFINITIVA, "con energía, la definitiva es lo que más duele")
	e.energia = 10.0
	_igual(ia.casilla_mas_danina(false, true), C_FUERTE, "sin la definitiva, el golpe fuerte")
	e.energia = 0.0
	_igual(ia.casilla_mas_danina(false, true), C_GOLPE, "sin energía, el golpe normal")
	kamikaze.enemigo.energia = 100.0
	_igual(IAEnemigo.new(kamikaze.combate.duelo).casilla_mas_danina(false, true), C_DEFINITIVA, "自爆 cuenta cuando se le deja")
	_igual(IAEnemigo.new(kamikaze.combate.duelo).casilla_mas_danina(false, false), C_FUERTE, "…y no cuando no")
	_igual(ia.rematar(false), IAEnemigo.NINGUNA, "no puede rematar a un jugador sano")
	_igual(ia.salvarse(23.2875, false), IAEnemigo.NINGUNA, "sano no necesita salvarse")

	# 该挡一下(): endurecerse porque el jugador le va a quitar el 30 % o más de lo que le queda.
	var duro := _banco_ia(4, CON_ENDURECERSE, 70.0, 20.0)
	var ia_duro := IAEnemigo.new(duro.combate.duelo)
	_cierto(ia_duro.conviene_parar(23.2875), "23,29 de 70 es más del 30 %")
	duro.enemigo.escudo = 5.0
	_cierto(ia_duro.conviene_parar(23.2875), "23,29 de 75 sigue siendo el 30 %, y el escudo (5) no lo para")
	duro.enemigo.escudo = 30.0
	_cierto(not ia_duro.conviene_parar(23.2875), "con 30 de escudo ya lo para")
	duro.enemigo.escudo = 0.0
	duro.enemigo.vida = 78.0
	_cierto(not ia_duro.conviene_parar(23.2875), "23,29 de 78 no llega al 30 %")
	_cierto(not ia.conviene_parar(1000.0), "sin 变硬 no hay con qué parar")

	# 敌人等一回合() y 等一回合或者平A(): con qué esperar sin pegar (变硬 → 嗜血 → pastar).
	e.energia = 10.0
	_igual(ia.esperar_un_turno(), IAEnemigo.NINGUNA, "sano no puede pastar: nada con que esperar")
	_igual(ia.esperar_o_golpear(), C_GOLPE, "…así que golpea")
	e.vida = 150.0
	_igual(ia.esperar_un_turno(), C_RECUPERACION, "herido, espera pastando")
	e.vida = 195.0
	_igual(ia.esperar_un_turno(), IAEnemigo.NINGUNA, "pastar para nada no es esperar")
	e.vida = 200.0
	var paciente := _banco_ia(4, [HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.SED_DE_SANGRE, HabilidadesEnemigo.ENDURECERSE, HabilidadesEnemigo.DEFINITIVA], 200.0, 20.0)
	var ia_paciente := IAEnemigo.new(paciente.combate.duelo)
	_igual(ia_paciente.esperar_un_turno(), C_RECUPERACION, "primero 变硬")
	paciente.enemigo.enfriamiento_endurecerse = 2
	_igual(ia_paciente.esperar_un_turno(), C_FUERTE, "si no puede, 嗜血")
	paciente.enemigo.turnos_sed_de_sangre = 1
	_igual(ia_paciente.esperar_o_golpear(), C_GOLPE, "si tampoco, golpea")

	# 敌人最痛的攻击(): lo que más duele sin 自爆 (y con 俱焚 solo si compensa).
	var ardiente := _banco_ia(5, CON_ARDER_JUNTOS, 200.0, 100.0)
	var ia_ardiente := IAEnemigo.new(ardiente.combate.duelo)
	_igual(ia_ardiente.ataque_mas_doloroso(33.75), C_DEFINITIVA, "俱焚 cuando compensa")
	ardiente.enemigo.vida = 90.0
	_igual(ia_ardiente.ataque_mas_doloroso(33.75), C_FUERTE, "si 俱焚 no compensa, el golpe fuerte")
	_igual(IAEnemigo.new(kamikaze.combate.duelo).ataque_mas_doloroso(33.75), C_FUERTE, "自爆 nunca cuenta")

	# 是打人的招() y 是重的招().
	for habilidad: String in [HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.GOLPE_SUPREMO, HabilidadesEnemigo.GOLPE_FUERTE, HabilidadesEnemigo.GOLPE_BESTIAL,
			HabilidadesEnemigo.DEFINITIVA, HabilidadesEnemigo.ULTRADEFINITIVA, HabilidadesEnemigo.ABSORBER, HabilidadesEnemigo.AUTODESTRUCCION, HabilidadesEnemigo.ARDER_JUNTOS]:
		_cierto(ia.es_ataque(habilidad), "%s pega al jugador" % habilidad)
	for habilidad: String in [HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.PASTAR_CON_ESTILO, HabilidadesEnemigo.ENDURECERSE, HabilidadesEnemigo.SED_DE_SANGRE]:
		_cierto(not ia.es_ataque(habilidad), "%s no pega al jugador" % habilidad)
	for habilidad: String in [HabilidadesEnemigo.GOLPE_FUERTE, HabilidadesEnemigo.GOLPE_BESTIAL, HabilidadesEnemigo.ABSORBER, HabilidadesEnemigo.DEFINITIVA,
			HabilidadesEnemigo.ULTRADEFINITIVA, HabilidadesEnemigo.AUTODESTRUCCION, HabilidadesEnemigo.ARDER_JUNTOS]:
		_cierto(ia.es_golpe_pesado(habilidad), "%s es un golpe pesado" % habilidad)
	for habilidad: String in [HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.GOLPE_SUPREMO, HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.PASTAR_CON_ESTILO,
			HabilidadesEnemigo.ENDURECERSE, HabilidadesEnemigo.SED_DE_SANGRE]:
		_cierto(not ia.es_golpe_pesado(habilidad), "%s no es un golpe pesado" % habilidad)


func _probar_ia_nivel_4() -> void:
	_empezar("IA de nivel 4")

	# --- El fallo: una de cada diez veces juega como un nivel 3 ---
	# Enemigo con 20 de vida y 10 de energía: si calcula, pasta para aguantar el básico del jugador;
	# si falla, sortea como el nivel 3: golpe 0,7 | fuerte 0,3 | pastar 99.
	var torpe := _banco_ia(4, HABILIDADES_BASICAS, 20.0, 10.0)
	_decide(torpe, [11], [], C_RECUPERACION, "tirada 11: calcula y pasta sin sortear")
	_decide(torpe, [10], [0.5], C_GOLPE, "tirada 10: falla y sortea como el nivel 3")
	_igual(torpe.enemigo.prob_recuperarse, 99.0, "al fallar usa las probabilidades del nivel 3")

	# --- Rematar (敌人斩杀) ---
	var remate := _banco_ia(4, HABILIDADES_BASICAS)
	remate.jugador.vida = 10.0
	_decide(remate, [NO_FALLA], [], C_GOLPE, "al jugador le quedan 10: el golpe normal (11,54) lo mata")
	remate.enemigo.energia = 100.0
	_decide(remate, [NO_FALLA], [], C_GOLPE, "si varias matan con la misma seguridad, la primera (la más barata)")
	remate.jugador.vida = 20.0
	remate.enemigo.energia = 10.0
	_decide(remate, [NO_FALLA], [], C_FUERTE, "al jugador le quedan 20: hace falta el golpe fuerte (23,08)")
	remate.jugador.vida = 10.0
	remate.jugador.escudo = 5.0
	_decide(remate, [NO_FALLA], [], C_FUERTE, "el escudo del jugador cuenta como vida (15)")
	remate.jugador.escudo = 0.0
	remate.jugador.vida = 15.0 * RESTO_GUERRERO
	remate.enemigo.energia = 0.0
	_decide(remate, [NO_FALLA], [], C_GOLPE, "si el golpe quita justo la vida que queda, también remata")
	var kamikaze := _banco_ia(4, CON_AUTODESTRUCCION, 200.0, 100.0)
	_decide(kamikaze, [NO_FALLA], [], C_DEFINITIVA, "自爆 (384,6) mata al jugador sano: revienta")
	kamikaze.jugador.vida = 10.0
	_decide(kamikaze, [NO_FALLA], [], C_DEFINITIVA, "entre las que matan, la que no puede fallar")

	# --- Salvarse (敌人保命): el básico del jugador le quita 23,29 ---
	var apurado := _banco_ia(4, HABILIDADES_BASICAS, 20.0, 10.0)
	_decide(apurado, [NO_FALLA], [], C_RECUPERACION, "le van a matar y pastando aguanta (20 + 20 > 23,29)")
	apurado.enemigo.vida = 2.0
	_decide(apurado, [NO_FALLA], [], C_FUERTE, "ni pastando aguanta (22): pega con lo que más duele")
	apurado.enemigo.energia = 0.0
	_decide(apurado, [NO_FALLA], [], C_GOLPE, "sin energía lo que más duele es el golpe normal")
	apurado.enemigo.vida = 40.0
	apurado.enemigo.energia = 10.0
	apurado.jugador.energia = 100.0
	_decide(apurado, [NO_FALLA], [], C_RECUPERACION, "con la definitiva del jugador lista teme el doble (46,58 ≥ 40)")
	apurado.jugador.energia = 0.0
	# Sin esa amenaza (23,29 < 40) no hay peligro y sortea: golpe 14 | fuerte 6 | pastar 80.
	_decide(apurado, [NO_FALLA], [13.9], C_GOLPE, "sin peligro, sortea: tirada 13,9 → golpe")
	_igual(apurado.enemigo.prob_recuperarse, 80.0, "…con las probabilidades del nivel 3")
	_decide(apurado, [NO_FALLA], [20.1], C_RECUPERACION, "tirada 20,1 → pastar")
	var acorralado := _banco_ia(4, [HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.GOLPE_FUERTE, HabilidadesEnemigo.ENDURECERSE, HabilidadesEnemigo.AUTODESTRUCCION], 20.0, 100.0)
	_decide(acorralado, [NO_FALLA], [], C_RECUPERACION, "le van a matar y endureciéndose aguanta (20 + 37,5)")
	acorralado.enemigo.enfriamiento_endurecerse = 1
	_decide(acorralado, [NO_FALLA], [], C_DEFINITIVA, "sin poder endurecerse, se lleva por delante lo que pueda: 自爆 (38,46)")

	# --- La definitiva (该放大招了) ---
	var cargado := _banco_ia(4, HABILIDADES_BASICAS, 200.0, 100.0)
	_decide(cargado, [NO_FALLA], [], C_DEFINITIVA, "con la energía llena usa la definitiva")
	# 俱焚 quema la mitad de su vida: solo con media vida o más.
	var ardiente := _banco_ia(4, CON_ARDER_JUNTOS, 200.0, 100.0)
	_decide(ardiente, [NO_FALLA], [], C_DEFINITIVA, "俱焚 con la vida llena")
	ardiente.enemigo.vida = 90.0
	# Con 90 de vida se la guarda y sortea: golpe 41,125 | fuerte 17,625 | pastar 41,25.
	_decide(ardiente, [NO_FALLA], [41.0], C_GOLPE, "俱焚 con menos de media vida: se la guarda")
	_igual(ardiente.enemigo.prob_recuperarse, 41.25, "ganas de pastar con 90 de vida")
	_decide(ardiente, [10], [], C_DEFINITIVA, "…salvo cuando falla, que la usa como un nivel 3")
	# 自爆 no se usa por tener la energía llena: solo para matar o al ir a morir.
	var bomba := _banco_ia(4, CON_AUTODESTRUCCION, 40.0, 100.0)
	# Con 40 de vida: golpe 14 | fuerte 6 | pastar 80.
	_decide(bomba, [NO_FALLA], [13.9], C_GOLPE, "自爆 no mata (76,9) ni él está en peligro: no revienta")
	_decide(bomba, [10], [13.9], C_GOLPE, "ni siquiera cuando falla")

	# --- Sed de sangre (该嗜血了): el preludio de la definitiva ---
	var sediento := _banco_ia(4, CON_SED_DE_SANGRE, 200.0, 95.0)
	_decide(sediento, [NO_FALLA], [], C_FUERTE, "嗜血 ahora, golpe (llena la energía) y definitiva")
	sediento.enemigo.energia = 94.0
	_decide(sediento, [NO_FALLA], [99.9], C_GOLPE, "aún es pronto (tras 嗜血 y un golpe se quedaría en 99): golpea")
	sediento.enemigo.energia = 95.0
	sediento.enemigo.vida = 40.0
	# En dos turnos puede morir (2 × 23,29 ≥ 40): no gasta en 嗜血 y sortea: golpe 20 | pastar 80.
	_decide(sediento, [NO_FALLA], [19.9], C_GOLPE, "si en dos turnos puede morir, nada de 嗜血")
	_decide(sediento, [NO_FALLA], [20.1], C_RECUPERACION, "…y casi siempre pasta")
	sediento.enemigo.vida = 200.0
	sediento.jugador.vida = 80.0
	_decide(sediento, [NO_FALLA], [], C_GOLPE, "si golpe y definitiva (76,92) ya matan, sobra 嗜血: golpea")
	var flojo := _banco_ia(4, [HabilidadesEnemigo.GOLPE_SUPREMO, HabilidadesEnemigo.SED_DE_SANGRE, HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.DEFINITIVA], 200.0, 85.0)
	_decide(flojo, [NO_FALLA], [99.9], C_GOLPE, "su definitiva no llega al triple del golpe normal: no merece 嗜血")

	# --- Endurecerse (该变硬了) ---
	var duro := _banco_ia(4, CON_ENDURECERSE, 70.0, 20.0)
	_decide(duro, [NO_FALLA], [], C_RECUPERACION, "el jugador le quita el 30 % o más de lo que le queda: se endurece")
	duro.jugador.vida = 24.0
	# Jugador por debajo del 25 %: a por él. Ni se endurece ni tira el dado de «por si acaso».
	# Sortea: golpe 47,98 | fuerte 24,72 | endurecerse 27,3.
	_decide(duro, [NO_FALLA], [47.9], C_GOLPE, "con el jugador casi muerto no se endurece")
	_igual(duro.enemigo.prob_recuperarse, 27.3, "ganas de recuperarse con 70 de vida contra un jugador con 24")
	duro.jugador.vida = 100.0
	duro.enemigo.vida = 200.0
	# Sano y sin escudo: el 30 % de las veces se endurece igualmente. Si no, sortea: golpe 66 | fuerte 34.
	_decide(duro, [NO_FALLA, 30], [], C_RECUPERACION, "sano y sin escudo: con un 30 se endurece")
	_decide(duro, [NO_FALLA, 31], [65.9], C_GOLPE, "…y con un 31 no: sortea, tirada 65,9 → golpe")
	_decide(duro, [NO_FALLA, 31], [66.1], C_FUERTE, "tirada 66,1 → golpe fuerte")
	duro.enemigo.escudo = 10.0
	_decide(duro, [NO_FALLA], [65.9], C_GOLPE, "con algo de escudo no tira ese dado")
	duro.enemigo.escudo = 0.0
	duro.enemigo.energia = 70.0
	_decide(duro, [NO_FALLA], [99.9], C_GOLPE, "cargando la definitiva no gasta energía: ni 变硬 ni golpe fuerte")

	# --- Absorber (该汲取了): daño esperado 13,46 ---
	var vampiro := _banco_ia(4, CON_ABSORBER, 190.0, 30.0)
	_decide(vampiro, [NO_FALLA], [], C_RECUPERACION, "herido: pega y se cura")
	vampiro.enemigo.vida = 200.0
	_decide(vampiro, [NO_FALLA, 60], [], C_RECUPERACION, "sano: lo usa como ataque el 60 % de las veces")
	_decide(vampiro, [NO_FALLA, 61], [65.9], C_GOLPE, "…y si no, sortea sin contar con 汲取: tirada 65,9 → golpe")
	_decide(vampiro, [NO_FALLA, 61], [66.1], C_FUERTE, "tirada 66,1 → golpe fuerte")
	vampiro.enemigo.energia = 70.0
	_decide(vampiro, [NO_FALLA], [99.9], C_GOLPE, "cargando la definitiva no gasta en 汲取")
	var bruto := _banco_ia(4, [HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.GOLPE_BESTIAL, HabilidadesEnemigo.ABSORBER, HabilidadesEnemigo.DEFINITIVA], 200.0, 30.0)
	_decide(bruto, [NO_FALLA], [66.1], C_FUERTE, "sano y con un golpe fuerte que duele más (15,38): no se plantea 汲取")

	# --- Guardar energía (该攒能量了) ---
	var paciente := _banco_ia(4, HABILIDADES_BASICAS, 200.0, 85.0)
	paciente.jugador.vida = 44.0
	_decide(paciente, [NO_FALLA], [], C_GOLPE, "un golpe más y la definitiva (38,46) remataría: golpea para llenar la energía")
	paciente.jugador.vida = 46.0
	_decide(paciente, [NO_FALLA], [99.9], C_GOLPE, "si no remataría, sortea (y cargando la definitiva solo golpea)")

	# --- El sorteo de los listos: no pasta si casi no le falta vida ---
	# 195 de vida y la energía del jugador llena: golpe 66,49 (con lo de pastar) | fuerte 33,51.
	var sobrado := _banco_ia(4, HABILIDADES_BASICAS, 195.0, 50.0)
	sobrado.jugador.energia = 100.0
	_decide(sobrado, [NO_FALLA], [99.5], C_FUERTE, "le faltan 5 y pastar cura 20 de media: no pasta")
	_igual(sobrado.enemigo.prob_recuperarse, 1.4375, "aunque algo de ganas tiene")
	_decide(sobrado, [10], [99.5], C_RECUPERACION, "si falla, pasta como un nivel 3")


func _probar_ia_nivel_5() -> void:
	_empezar("IA de nivel 5")

	# --- Sabe qué clase tiene delante: con una capa el Guerrero pega 42,075 con la habilidad 2 ---
	var precavido := _banco_ia(5, HABILIDADES_BASICAS, 30.0, 10.0)
	precavido.guerrero.capas = 1
	_decide(precavido, [NO_FALLA], [], C_RECUPERACION, "le quedan 30 y la habilidad 2 lo mataría: pasta")
	# Sin capas no puede usarla (cambio del usuario del 2026-11-15): solo cuenta el básico (23,29), no
	# ve peligro y sortea (golpe 7,525 | fuerte 3,225 | pastar 89,25).
	precavido.guerrero.capas = 0
	_decide(precavido, [NO_FALLA], [7.4], C_GOLPE, "sin capas la habilidad 2 no cuenta: sortea")
	# El nivel 4 solo cuenta el básico (con una capa, 25,62) y sortea igual (los puntos de la
	# comparación no cambian: con la capa sigue ganando en ataque y perdiendo en defensa).
	var confiado := _banco_ia(4, HABILIDADES_BASICAS, 30.0, 10.0)
	confiado.guerrero.capas = 1
	_decide(confiado, [NO_FALLA], [7.4], C_GOLPE, "el nivel 4, con una capa, no ve el peligro")
	# …y la definitiva del Guerrero no hace daño: no le asusta que esté lista (al nivel 4 sí).
	# Con 40 de vida y la energía del jugador llena, las ganas de pastar son 80 + 20 = 100.
	var tranquilo := _banco_ia(5, HABILIDADES_BASICAS, 40.0, 10.0)
	tranquilo.jugador.energia = 100.0
	_decide(tranquilo, [NO_FALLA], [50.0], C_RECUPERACION, "no se «salva» de la definitiva del Guerrero: sortea")
	_igual(tranquilo.enemigo.prob_recuperarse, 100.0, "…aunque el sorteo solo pueda dar pastar")

	# --- Contramedida contra el Guerrero (对策检查): con 2 capas o más se guarda la definitiva ---
	var listo := _banco_ia(5, HABILIDADES_BASICAS, 200.0, 100.0)
	listo.guerrero.capas = 1
	_decide(listo, [NO_FALLA], [], C_DEFINITIVA, "con una capa usa la definitiva")
	_cierto(listo.enemigo.explicacion_contramedida.is_empty(), "…y no hay nada que explicar")
	listo.guerrero.capas = 2
	_decide(listo, [NO_FALLA], [], C_GOLPE, "con dos capas se la guarda; sin nada útil con que esperar, golpea")
	_igual(listo.enemigo.explicacion_contramedida, {
		"zh": "史莱姆发现你叠了2层【增益】，大招先留着……",
		"es": "Slime ve que llevas 2 capas de【Mejora】 y se guarda la Definitiva...",
		"en": "Slime sees you have 2【Buff】stacks and saves its Ultimate for later...",
	}, "explica por qué, en los tres idiomas")
	listo.enemigo.vida = 150.0
	_decide(listo, [NO_FALLA], [], C_RECUPERACION, "si le falta vida, espera pastando")
	listo.enemigo.vida = 195.0
	_decide(listo, [NO_FALLA], [], C_GOLPE, "si pastar sería un desperdicio, golpea")
	listo.enemigo.vida = 200.0
	listo.enemigo.definitiva_aguantada = 1
	_decide(listo, [NO_FALLA], [], C_GOLPE, "un turno aguantándola: sigue esperando")
	listo.enemigo.definitiva_aguantada = 2
	_decide(listo, [NO_FALLA], [], C_DEFINITIVA, "dos turnos aguantándola: ya no espera más")
	_cierto(listo.enemigo.explicacion_contramedida.is_empty(), "…y entonces no hay contramedida que explicar")
	listo.enemigo.definitiva_aguantada = 0
	listo.jugador.vida = 30.0
	_decide(listo, [NO_FALLA], [], C_DEFINITIVA, "si la definitiva mata (36,76 ≥ 30), las capas no la frenan")

	var nivel_4 := _banco_ia(4, HABILIDADES_BASICAS, 200.0, 100.0)
	nivel_4.guerrero.capas = 2
	_decide(nivel_4, [NO_FALLA], [], C_DEFINITIVA, "el nivel 4 no sabe nada de capas")
	var con_escudo := _banco_ia(5, CON_ENDURECERSE, 200.0, 100.0)
	con_escudo.guerrero.capas = 2
	_decide(con_escudo, [NO_FALLA], [], C_RECUPERACION, "mientras espera, se endurece")
	var con_sed := _banco_ia(5, [HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.SED_DE_SANGRE, HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.DEFINITIVA], 200.0, 100.0)
	con_sed.guerrero.capas = 3
	_decide(con_sed, [NO_FALLA], [], C_FUERTE, "mientras espera, 嗜血")
	_igual(con_sed.enemigo.explicacion_contramedida.get("es", ""), "Slime ve que llevas 3 capas de【Mejora】 y se guarda la Definitiva...", "la frase dice cuántas capas ve")
	# Solo frena lo que va en la casilla de la definitiva. Con dos capas y 50 de energía sortea
	# (tres puntos de desventaja): golpe 74 | fuerte 26.
	var sin_energia := _banco_ia(5, HABILIDADES_BASICAS, 200.0, 50.0)
	sin_energia.guerrero.capas = 2
	_decide(sin_energia, [NO_FALLA], [74.1], C_FUERTE, "el golpe fuerte no se revisa")
	_cierto(sin_energia.enemigo.explicacion_contramedida.is_empty(), "…ni se explica")
	_igual(IAEnemigo.new(sin_energia.combate.duelo).revisar_jugada(C_FUERTE, 51.3), C_FUERTE, "revisar una jugada que no es la definitiva la deja igual")


func _probar_ia_en_combate() -> void:
	_empezar("IA de nivel 5 dentro del combate")
	var banco := _banco_ia(5, HABILIDADES_BASICAS, 200.0, 100.0)
	var e := banco.enemigo
	banco.guerrero.capas = 2

	# Ronda 1. Tiradas: el jugador falla el básico (100); el enemigo calcula (50), se guarda la
	# definitiva y falla el golpe normal (100).
	banco.azar.guion([100, NO_FALLA, 100], [])
	banco.combate.accion_jugador(Combate.Accion.BASICO)
	banco.combate.resolver_turno_enemigo()
	var registro := banco.leer(Idioma.ES)
	_cierto(registro.has("¡Slime usa【Golpe】!"), "con dos capas golpea en vez de usar la definitiva")
	_igual(e.definitiva_aguantada, 1, "lleva un turno aguantando la definitiva")
	_igual(banco.contramedidas, [{
		"zh": ">> 史莱姆发现你叠了2层【增益】，大招先留着……",
		"es": ">> Slime ve que llevas 2 capas de【Mejora】 y se guarda la Definitiva...",
		"en": ">> Slime sees you have 2【Buff】stacks and saves its Ultimate for later...",
	}] as Array[Dictionary], "avisa de la contramedida por su propia señal, en los tres idiomas")
	_cierto(not "\n".join(registro).contains("Mejora"), "el aviso no entra en el registro del jugador")

	# Ronda 2: el jugador gana la tercera capa (sin tiradas); el enemigo vuelve a guardársela.
	banco.azar.guion([NO_FALLA, 100], [])
	banco.combate.accion_jugador(Combate.Accion.HABILIDAD_1)
	banco.combate.resolver_turno_enemigo()
	_igual(e.definitiva_aguantada, 2, "lleva dos turnos aguantándola")
	_igual(banco.contramedidas.size(), 2, "con tres capas la frase es otra: vuelve a avisar")
	var segundo_aviso: Dictionary = {} if banco.contramedidas.is_empty() else banco.contramedidas.back()
	_igual(segundo_aviso.get("es", ""), ">> Slime ve que llevas 3 capas de【Mejora】 y se guarda la Definitiva...", "el segundo aviso")

	# Ronda 3: ya la aguantó dos turnos: la usa (y la falla, así que conserva la energía).
	banco.leer(Idioma.ES)
	banco.azar.guion([100, NO_FALLA, 100], [])
	banco.combate.accion_jugador(Combate.Accion.BASICO)
	banco.combate.resolver_turno_enemigo()
	_cierto(banco.leer(Idioma.ES).has("¡Slime usa【Definitiva】!"), "al tercer turno usa la definitiva")
	_igual(e.definitiva_aguantada, 0, "al usarla, la cuenta vuelve a cero")
	_igual(banco.contramedidas.size(), 2, "esta vez no hay contramedida")

	# Ronda 4: vuelve a guardársela, pero la frase de las tres capas ya la dijo en este combate.
	banco.azar.guion([100, NO_FALLA, 100], [])
	banco.combate.accion_jugador(Combate.Accion.BASICO)
	banco.combate.resolver_turno_enemigo()
	_igual(e.definitiva_aguantada, 1, "empieza otra vez a aguantarla")
	_igual(banco.contramedidas.size(), 2, "cada frase sale una sola vez por combate")
	_sin_tiradas_pendientes(banco, "cuatro rondas contra el nivel 5")


## Lo que la IA de nivel 5 sabe del Tanque (玩家最强一击, 主动对策 y 对策检查, ramas 坦克).
func _probar_ia_contra_el_tanque() -> void:
	_empezar("IA de nivel 5 contra el Tanque")
	# Golpes que prevé: el básico, 40 × 50 % × 1,025 (crítico medio: 5 %, 150) × 0,75 = 15,375; con la
	# energía llena y escudo, también la definitiva, 40 × 100 % × 0,75 = 30 (no puede ser crítica).
	var banco := _banco_ia(5, HABILIDADES_BASICAS, 200.0, 50.0, Jugador.CLASE_TANQUE)
	var t := banco.tanque
	var j := banco.jugador
	var e := banco.enemigo
	var ia := IAEnemigo.new(banco.combate.duelo)
	j.escudo = 40.0
	var golpes := t.golpes_previstos(ia)
	_igual(golpes.size(), 1, "sin energía, solo el básico")
	_igual(golpes[0], 15.375, "el básico")
	j.energia = 100.0
	golpes = t.golpes_previstos(ia)
	_igual(golpes.size(), 2, "con la energía llena y escudo, también la definitiva")
	_igual(golpes[golpes.size() - 1], 30.0, "la definitiva: el escudo × 100 %")
	_igual(ia.amenaza_del_jugador(true), 30.0, "su golpe más fuerte es la definitiva")
	j.escudo = 0.0
	_igual(t.golpes_previstos(ia).size(), 1, "sin escudo, la definitiva no cuenta")
	j.escudo = 40.0

	# 主动对策: con la definitiva lista y escudo, le rompe el escudo con su ataque más doloroso, el
	# golpe fuerte: 30 × 150/230 × 0,5 = 9,78 contra 15 × 150/230 × 0,5 × 1,1 = 5,38 del normal. Sin sortear.
	_decide(banco, [NO_FALLA], [], C_FUERTE, "rompe el escudo con el golpe fuerte")
	_igual(e.explicacion_contramedida, {
		"zh": "史莱姆想在你放【护盾冲击】之前把护盾打掉！",
		"es": "¡Slime quiere romperte el escudo antes de tu【Embestida de Escudo】!",
		"en": "Slime wants to break your shield before your【Shield Bash】!",
	}, "explica por qué, en los tres idiomas")
	j.energia = 99.0
	_cierto(t.contramedida_activa(ia, 30.0) == null, "sin la energía de la definitiva, nada que romper")
	j.energia = 100.0
	j.escudo = 0.0
	_cierto(t.contramedida_activa(ia, 30.0) == null, "sin escudo, tampoco")
	j.escudo = 40.0
	t.reduccion_proximo_golpe = 35.0
	_cierto(t.contramedida_activa(ia, 30.0) == null, "con la habilidad 2 preparada, esto no")

	# 对策检查: con la habilidad 2 preparada no le pega (le devolvería el daño): espera o da el golpe
	# normal, el más flojo. Pastar no es pegar. (Con la vida llena, pastar sería un desperdicio.)
	e.explicacion_contramedida = {}
	_igual(ia.revisar_jugada(C_FUERTE, 30.0), C_GOLPE, "en vez del golpe fuerte, el normal")
	_igual(e.explicacion_contramedida, {
		"zh": "史莱姆看穿了你的【反击之盾】……",
		"es": "Slime ve venir tu【Escudo de Contraataque】...",
		"en": "Slime sees your【Counter Shield】coming...",
	}, "explica por qué, en los tres idiomas")
	e.explicacion_contramedida = {}
	_igual(ia.revisar_jugada(C_GOLPE, 30.0), C_GOLPE, "el golpe normal se queda")
	_cierto(e.explicacion_contramedida.is_empty(), "…y no hay nada que explicar")
	_igual(ia.revisar_jugada(C_RECUPERACION, 30.0), C_RECUPERACION, "pastar no es pegar: se queda")
	e.vida = 150.0
	_igual(ia.revisar_jugada(C_FUERTE, 30.0), C_RECUPERACION, "si le falta vida, espera pastando")
	e.vida = 200.0
	t.reduccion_proximo_golpe = 0.0
	e.explicacion_contramedida = {}
	_igual(ia.revisar_jugada(C_FUERTE, 30.0), C_FUERTE, "sin la habilidad 2 no cambia nada")
	_cierto(e.explicacion_contramedida.is_empty(), "…ni lo explica")

	# Dentro del combate: el jugador falla el básico (100 > 80); el enemigo calcula (50), va a por el
	# escudo con el golpe fuerte y lo falla (100). El aviso sale por su señal.
	var combate_5 := _banco_ia(5, HABILIDADES_BASICAS, 200.0, 50.0, Jugador.CLASE_TANQUE)
	combate_5.jugador.energia = 100.0
	combate_5.jugador.escudo = 40.0
	combate_5.azar.guion([100, NO_FALLA, 100], [])
	combate_5.combate.accion_jugador(Combate.Accion.BASICO)
	combate_5.combate.resolver_turno_enemigo()
	_cierto(combate_5.leer(Idioma.ES).has("¡Slime usa【Porrazo】!"), "usa el golpe fuerte")
	_igual(combate_5.contramedidas, [{
		"zh": ">> 史莱姆想在你放【护盾冲击】之前把护盾打掉！",
		"es": ">> ¡Slime quiere romperte el escudo antes de tu【Embestida de Escudo】!",
		"en": ">> Slime wants to break your shield before your【Shield Bash】!",
	}] as Array[Dictionary], "avisa por su propia señal")
	_sin_tiradas_pendientes(combate_5, "contramedida contra el Tanque en combate")


## Lo que la IA de nivel 5 sabe del Asesino (玩家最强一击 y 对策检查, ramas 刺客; no tiene 主动对策).
func _probar_ia_contra_el_asesino() -> void:
	_empezar("IA de nivel 5 contra el Asesino")
	# Golpes que prevé, con el crítico medio (20 %, 200 → ×1,2) y la defensa del enemigo (0,75): el
	# básico, 70 × 50 % → 31,5; con 40 de energía, la habilidad 1, 70 × 75 % → 47,25; con 80, también
	# la definitiva, 70 × 100 % → 63.
	var banco := _banco_ia(5, HABILIDADES_BASICAS, 200.0, 100.0, Jugador.CLASE_ASESINO)
	var a := banco.asesino
	var j := banco.jugador
	var e := banco.enemigo
	var ia := IAEnemigo.new(banco.combate.duelo)
	j.energia = 39.0
	var golpes := a.golpes_previstos(ia)
	_igual(golpes.size(), 1, "con 39 de energía, solo el básico")
	_igual(golpes[0], 31.5, "el básico")
	j.energia = 40.0
	golpes = a.golpes_previstos(ia)
	_igual(golpes.size(), 2, "con 40, también la habilidad 1")
	_igual(golpes[golpes.size() - 1], 47.25, "la habilidad 1, con crítico medio")
	j.energia = 80.0
	golpes = a.golpes_previstos(ia)
	_igual(golpes.size(), 3, "con 80, también la definitiva")
	_igual(golpes[golpes.size() - 1], 63.0, "la definitiva, con crítico medio")
	_igual(ia.amenaza_del_jugador(true), 63.0, "su golpe más fuerte es la definitiva")
	# El nivel 4 ve la definitiva disponible con 80 (sin la energía llena): el básico × 2.
	_igual(ia.amenaza_del_jugador(false), 63.0, "el nivel 4, con la definitiva disponible: el básico × 2")
	j.energia = 79.0
	_igual(ia.amenaza_del_jugador(false), 31.5, "…y con 79, solo el básico")
	# Las capas de la pasiva 1 y la subida de la habilidad 2 cuentan en el crítico medio: 45 %, 250 → ×1,675.
	j.poner_nivel(Jugador.Ranura.PASIVA_1, 2)
	a.capas_pasiva_1 = 2
	a.bono_dano_critico = 50.0
	_igual(a.golpes_previstos(ia)[0], 35.0 * 1.675 * RESTO_ENEMIGO, "el básico con dos capas y la subida")
	a.limpiar_estado()
	_cierto(a.contramedida_activa(ia, 63.0) == null, "contra el Asesino no hay contramedida activa")

	# 对策检查: sin la pasiva 2, nada.
	e.explicacion_contramedida = {}
	_igual(ia.revisar_jugada(C_DEFINITIVA, 63.0), C_DEFINITIVA, "sin la pasiva 2, la definitiva se queda")
	_cierto(e.explicacion_contramedida.is_empty(), "…y no hay nada que explicar")
	# Con la pasiva 2 (este turno hará menos daño) se guarda los golpes pesados: espera o da el golpe
	# normal. (Con la vida llena, pastar sería un desperdicio.)
	a.reduccion_pasiva_2 = 15.0
	_igual(ia.revisar_jugada(C_DEFINITIVA, 63.0), C_GOLPE, "en vez de la definitiva, el golpe normal")
	_igual(e.explicacion_contramedida, {
		"zh": "史莱姆被你打乱了节奏，先稳一稳……",
		"es": "Le has roto el ritmo a Slime, que se lo toma con calma...",
		"en": "You've broken Slime's rhythm, so it takes it easy...",
	}, "explica por qué, en los tres idiomas")
	_igual(ia.revisar_jugada(C_FUERTE, 63.0), C_GOLPE, "el golpe fuerte también es pesado")
	e.explicacion_contramedida = {}
	_igual(ia.revisar_jugada(C_GOLPE, 63.0), C_GOLPE, "el golpe normal no es pesado: se queda")
	_igual(ia.revisar_jugada(C_RECUPERACION, 63.0), C_RECUPERACION, "pastar tampoco")
	_cierto(e.explicacion_contramedida.is_empty(), "…y no hay nada que explicar")
	e.vida = 150.0
	_igual(ia.revisar_jugada(C_FUERTE, 63.0), C_RECUPERACION, "si le falta vida, espera pastando")
	e.vida = 200.0
	e.definitiva_aguantada = 2
	_igual(ia.revisar_jugada(C_DEFINITIVA, 63.0), C_DEFINITIVA, "dos turnos aguantando la definitiva: ya no espera más")
	_igual(ia.revisar_jugada(C_FUERTE, 63.0), C_GOLPE, "…pero el golpe fuerte sigue esperando")
	e.definitiva_aguantada = 0
	# 汲取 también es pesado; con 变硬, espera endureciéndose.
	var absorbe := _banco_ia(5, CON_ABSORBER, 200.0, 50.0, Jugador.CLASE_ASESINO)
	absorbe.asesino.reduccion_pasiva_2 = 15.0
	_igual(IAEnemigo.new(absorbe.combate.duelo).revisar_jugada(C_RECUPERACION, 31.5), C_GOLPE, "汲取 es pesado: el golpe normal")
	var duro := _banco_ia(5, CON_ENDURECERSE, 200.0, 50.0, Jugador.CLASE_ASESINO)
	duro.asesino.reduccion_pasiva_2 = 15.0
	_igual(IAEnemigo.new(duro.combate.duelo).revisar_jugada(C_FUERTE, 31.5), C_RECUPERACION, "mientras espera, se endurece")

	# Dentro del combate: el básico del jugador es crítico (10 < 20) y pone la pasiva 2; el enemigo (con
	# 2000 de vida, para que pastar sea un desperdicio) tiene la energía llena, pero calcula (50), se
	# guarda la definitiva y falla el golpe normal (100 > 50). El aviso sale por su señal.
	var combate_5 := _banco_ia(5, HABILIDADES_BASICAS, 2000.0, 100.0, Jugador.CLASE_ASESINO)
	combate_5.enemigo.vida_max = 2000.0
	combate_5.jugador.poner_nivel(Jugador.Ranura.PASIVA_2, 1)
	combate_5.jugador.pasiva_2_desbloqueada = true
	combate_5.azar.guion([1, NO_FALLA, 100], [10.0])
	combate_5.combate.accion_jugador(Combate.Accion.BASICO)
	combate_5.combate.resolver_turno_enemigo()
	_cierto(combate_5.leer(Idioma.ES).has("¡Slime usa【Golpe】!"), "golpe normal en vez de la definitiva")
	_igual(combate_5.enemigo.definitiva_aguantada, 1, "lleva un turno aguantándola")
	_igual(combate_5.contramedidas, [{
		"zh": ">> 史莱姆被你打乱了节奏，先稳一稳……",
		"es": ">> Le has roto el ritmo a Slime, que se lo toma con calma...",
		"en": ">> You've broken Slime's rhythm, so it takes it easy...",
	}] as Array[Dictionary], "avisa por su propia señal")
	_igual(combate_5.asesino.reduccion_pasiva_2, 0.0, "al acabar el turno del enemigo se pierde la pasiva 2")
	_sin_tiradas_pendientes(combate_5, "contramedida contra el Asesino en combate")


## Lo que la IA de nivel 5 sabe del 荆棘盾兵 (玩家最强一击 y 对策检查, ramas 荆棘盾兵; no tiene 主动对策).
## Los golpes del enemigo de prueba (precisión 50) contra su defensa (0,6): 平A 50 × 30 % × 0,6 = 9,
## 重击 18 y 大招 30. Las espinas: el contraataque, 35 × 50 % × 0,75 = 13,125; la pasiva 1 a nivel 1, 12,5
## de escudo.
func _probar_ia_contra_el_escudero() -> void:
	_empezar("IA de nivel 5 contra el 荆棘盾兵")
	var banco := _banco_ia(5, HABILIDADES_BASICAS, 200.0, 50.0, Jugador.CLASE_ESCUDERO_ESPINAS)
	var s := banco.escudero
	var j := banco.jugador
	var e := banco.enemigo
	var ia := IAEnemigo.new(banco.combate.duelo)
	# Golpes que prevé: el básico, 32 × 50 % × 1,025 (crítico medio: 5 %, 150) × 0,75 = 12,3; con la
	# energía llena, la definitiva: sin escudo, 100 × 35 % × 0,75 = 26,25; con 40 de escudo,
	# (30 + 35) × 0,75 = 48,75 y el estallido, 26,25: 75.
	var golpes := s.golpes_previstos(ia)
	_igual(golpes.size(), 1, "sin energía, solo el básico")
	_igual(golpes[0], 12.3, "el básico")
	j.energia = 100.0
	golpes = s.golpes_previstos(ia)
	_igual(golpes.size(), 2, "con la energía llena, también la definitiva")
	_igual(golpes[1], 26.25, "la definitiva sin escudo: la parte de la defensa")
	j.escudo = 40.0
	_igual(s.golpes_previstos(ia)[1], 75.0, "con escudo, también el estallido")
	_igual(ia.amenaza_del_jugador(true), 75.0, "su golpe más fuerte es la definitiva")
	_cierto(s.contramedida_activa(ia, 75.0) == null, "contra el 荆棘盾兵 no hay contramedida activa")
	j.escudo = 0.0
	j.energia = 0.0

	# 荆棘反击代价: con la vida llena (144) ningún golpe pasa del 30 % (43,2), y la pasiva 1 está bloqueada.
	for habilidad in e.habilidades:
		_igual(s.coste_de_espinas(ia, habilidad), 0.0, "con la vida llena, %s no hace saltar nada" % habilidad)
	# Con 40 de vida el contraataque salta con más de 12: con 重击 y 大招 (aunque ahora no lo pueda usar),
	# no con 平A. Por acertar (50 %): 6,5625. 吃草 no pega.
	j.vida = 40.0
	_igual(s.coste_de_espinas(ia, HabilidadesEnemigo.GOLPE), 0.0, "平A (9) no pasa de 12")
	_igual(s.coste_de_espinas(ia, HabilidadesEnemigo.GOLPE_FUERTE), 6.5625, "重击: el contraataque")
	_igual(s.coste_de_espinas(ia, HabilidadesEnemigo.PASTAR), 0.0, "吃草 no pega")
	_igual(s.coste_de_espinas(ia, HabilidadesEnemigo.DEFINITIVA), 6.5625, "大招: el contraataque")
	_cierto(not s.provoca_espinas(ia, HabilidadesEnemigo.GOLPE) and s.provoca_espinas(ia, HabilidadesEnemigo.GOLPE_FUERTE),
			"会被荆棘反击: 重击 sí, 平A no")
	# Con la pasiva 1 cuenta también el escudo que ganaría, con más de 8: 平A 12,5 × 50 % = 6,25; 重击 y
	# 大招 (13,125 + 12,5) × 50 % = 12,8125. Enfriándose, no.
	j.pasiva_1_desbloqueada = true
	j.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	_igual(s.coste_de_espinas(ia, HabilidadesEnemigo.GOLPE), 6.25, "平A: el escudo de la pasiva 1")
	_igual(s.coste_de_espinas(ia, HabilidadesEnemigo.GOLPE_FUERTE), 12.8125, "重击: contraataque y escudo")
	_igual(s.coste_de_espinas(ia, HabilidadesEnemigo.DEFINITIVA), 12.8125, "大招: también")
	s.enfriamiento_pasiva_1 = 1
	_igual(s.coste_de_espinas(ia, HabilidadesEnemigo.GOLPE), 0.0, "con la pasiva 1 enfriándose, 平A ya no cuesta nada")
	_igual(s.coste_de_espinas(ia, HabilidadesEnemigo.GOLPE_FUERTE), 6.5625, "…y 重击, solo el contraataque")
	s.enfriamiento_pasiva_1 = 0
	# Lo que pararía el escudo cuenta la mitad, y el escudo que ganaría se mide con el que quedaría tras
	# el golpe. Con 20 de escudo: 平A (todo parado: 4,5) no llega; 重击 (todo parado: 9) solo hace saltar
	# la pasiva 1, 6,25; 大招 (20 parados y 10 a la vida: 20) las dos, 12,8125.
	j.escudo = 20.0
	_igual(s.coste_de_espinas(ia, HabilidadesEnemigo.GOLPE), 0.0, "con escudo, 平A no llega")
	_igual(s.coste_de_espinas(ia, HabilidadesEnemigo.GOLPE_FUERTE), 6.25, "重击 parado por el escudo: solo la pasiva 1")
	_igual(s.coste_de_espinas(ia, HabilidadesEnemigo.DEFINITIVA), 12.8125, "大招: las dos")
	j.escudo = 0.0
	# Un golpe que lo mataría no cuesta nada: con 25 de vida, 大招 (30) lo mata; 重击 (18), no.
	j.vida = 25.0
	_igual(s.coste_de_espinas(ia, HabilidadesEnemigo.DEFINITIVA), 0.0, "un golpe que lo mata no hace saltar nada")
	_igual(s.coste_de_espinas(ia, HabilidadesEnemigo.GOLPE_FUERTE), 12.8125, "重击 no lo mata y pasa de las dos líneas")

	# 不会被荆棘反击的最痛攻击: con 45 de vida (líneas 9 y 13,5), 平A no hace saltar nada y 重击 sí. Con 40
	# (línea de la pasiva 1: 8), todos los ataques las hacen saltar.
	j.vida = 45.0
	_igual(s.ataque_sin_espinas(ia), C_GOLPE, "平A es el ataque sin espinas")
	j.vida = 40.0
	_igual(s.ataque_sin_espinas(ia), IAEnemigo.NINGUNA, "con 40 de vida no hay ataque sin espinas")

	# 对策检查 con 45 de vida: 重击 hace 9 de media y sus espinas cuestan 12,8125: menos que 平A (9 × 50 %
	# × 1,1 = 4,95). Cambia a 平A y lo explica.
	j.vida = 45.0
	e.explicacion_contramedida = {}
	_igual(ia.revisar_jugada(C_FUERTE, 0.0), C_GOLPE, "en vez del golpe fuerte, el normal")
	_igual(e.explicacion_contramedida, {
		"zh": "史莱姆怕被荆棘扎到，出手很小心……",
		"es": "Slime tiene miedo de las espinas y ataca con cuidado...",
		"en": "Slime is afraid of the thorns and attacks carefully...",
	}, "explica por qué, en los tres idiomas")
	e.explicacion_contramedida = {}
	_igual(ia.revisar_jugada(C_GOLPE, 0.0), C_GOLPE, "平A no hace saltar las espinas: se queda")
	_igual(ia.revisar_jugada(C_RECUPERACION, 0.0), C_RECUPERACION, "pastar no pega: se queda")
	_cierto(e.explicacion_contramedida.is_empty(), "…y no hay nada que explicar")
	# Con la energía llena, el 大招 (30 × 50 % = 15) menos sus espinas (12,8125) también vale menos que
	# 平A… salvo si ya lleva 敌人智能_最多忍几回合 turnos aguantándolo.
	e.energia = 100.0
	_igual(ia.revisar_jugada(C_DEFINITIVA, 0.0), C_GOLPE, "la definitiva también cambia a 平A")
	e.definitiva_aguantada = 2
	_igual(ia.revisar_jugada(C_DEFINITIVA, 0.0), C_DEFINITIVA, "dos turnos aguantándola: ya no espera más")
	e.definitiva_aguantada = 0
	# Sin la pasiva 1 al 大招 solo le cuesta el contraataque: 15 − 6,5625 = 8,4375 > 4,95, compensa.
	j.pasiva_1_desbloqueada = false
	e.explicacion_contramedida = {}
	_igual(ia.revisar_jugada(C_DEFINITIVA, 0.0), C_DEFINITIVA, "si lo pensado compensa las espinas, se queda")
	_cierto(e.explicacion_contramedida.is_empty(), "…sin nada que explicar")
	# Sin ataque sin espinas se queda con lo pensado: con 40 de vida y la pasiva 1, todos las hacen saltar.
	j.pasiva_1_desbloqueada = true
	j.vida = 40.0
	_igual(ia.revisar_jugada(C_FUERTE, 0.0), C_FUERTE, "sin ataque sin espinas, se queda")

	# Dentro del combate: el enemigo (con 2000 de vida y la energía llena) quiere su definitiva, pero con
	# 45 de vida y la pasiva 1 el 荆棘盾兵 se la castigaría: da el golpe normal y lo falla (100 > 50).
	var combate_5 := _banco_ia(5, HABILIDADES_BASICAS, 2000.0, 100.0, Jugador.CLASE_ESCUDERO_ESPINAS)
	combate_5.enemigo.vida_max = 2000.0
	combate_5.jugador.vida = 45.0
	combate_5.jugador.pasiva_1_desbloqueada = true
	combate_5.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	combate_5.azar.guion([100, NO_FALLA, 100], [])
	combate_5.combate.accion_jugador(Combate.Accion.BASICO)
	combate_5.combate.resolver_turno_enemigo()
	_cierto(combate_5.leer(Idioma.ES).has("¡Slime usa【Golpe】!"), "golpe normal en vez de la definitiva")
	_igual(combate_5.enemigo.definitiva_aguantada, 1, "lleva un turno aguantándola")
	_igual(combate_5.contramedidas, [{
		"zh": ">> 史莱姆怕被荆棘扎到，出手很小心……",
		"es": ">> Slime tiene miedo de las espinas y ataca con cuidado...",
		"en": ">> Slime is afraid of the thorns and attacks carefully...",
	}] as Array[Dictionary], "avisa por su propia señal")
	_sin_tiradas_pendientes(combate_5, "contramedida contra el 荆棘盾兵 en combate")


func _probar_habilidades_enemigas() -> void:
	_empezar("Habilidades enemigas")
	var banco := Banco.new(HABILIDADES_BASICAS)
	var c := banco.combate
	var e := banco.enemigo
	var j := banco.jugador

	# 平A: 50 × 30 % = 15 antes de la defensa. Puede ser crítico (×2).
	banco.azar.guion([50], [50.0])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.GOLPE)
	_igual(100.0 - j.vida, 15.0 * RESTO_GUERRERO, "golpe normal")
	_igual(e.energia, 15.0, "el golpe que acierta da 15 de energía")
	_igual(banco.leer(Idioma.ES), ["¡Slime usa【Golpe】!", "¡Recibes 12 de daño!"] as Array[String], "registro del golpe")
	j.vida = 100.0
	banco.azar.guion([50], [9.9])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.GOLPE)
	_igual(100.0 - j.vida, 30.0 * RESTO_GUERRERO, "golpe normal crítico")
	_igual(banco.leer(Idioma.EN), ["Slime uses【Strike】!", "Critical hit!", "You take 23 damage!"] as Array[String], "registro del golpe crítico")
	j.vida = 100.0
	banco.azar.guion([51], [])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.GOLPE)
	_igual(j.vida, 100.0, "golpe fallado (51 > 50)")
	_igual(e.energia, 30.0, "fallar no da energía")
	_igual(banco.leer(Idioma.ZH), ["史莱姆使用了【平A】！", "……但是落空了！"] as Array[String], "registro del golpe fallado")

	# 至尊平A: 50 %, +25 de energía.
	banco.azar.guion([1], [50.0])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.GOLPE_SUPREMO)
	_igual(100.0 - j.vida, 25.0 * RESTO_GUERRERO, "golpe supremo")
	_igual(e.energia, 55.0, "el golpe supremo da 25 de energía")
	j.vida = 100.0

	# 重击 / 蛮横重击: 60 % y 80 %, sin crítico, gastan energía solo si aciertan.
	banco.azar.guion([1], [0.0])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.GOLPE_FUERTE)
	_igual(100.0 - j.vida, 30.0 * RESTO_GUERRERO, "golpe fuerte (sin crítico aunque la tirada sea 0)")
	_igual(e.energia, 45.0, "el golpe fuerte gasta 10")
	j.vida = 100.0
	banco.azar.guion([100], [])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.GOLPE_BESTIAL)
	_igual(e.energia, 45.0, "el golpe bestial fallado no gasta")
	banco.azar.guion([1], [50.0])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.GOLPE_BESTIAL)
	_igual(100.0 - j.vida, 40.0 * RESTO_GUERRERO, "golpe bestial")
	_igual(e.energia, 25.0, "el golpe bestial gasta 20")
	j.vida = 100.0

	# 大招 / 究极大招: 100 % y 200 %; al acertar se queda sin energía, al fallar la conserva.
	e.energia = 100.0
	banco.azar.guion([100], [])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.DEFINITIVA)
	_igual(e.energia, 100.0, "la definitiva fallada conserva la energía")
	banco.azar.guion([1], [50.0])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.DEFINITIVA)
	_igual(100.0 - j.vida, 50.0 * RESTO_GUERRERO, "definitiva")
	_igual(e.energia, 0.0, "la definitiva que acierta vacía la energía")
	j.vida = 100.0
	e.energia = 100.0
	banco.azar.guion([1], [50.0])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.ULTRADEFINITIVA)
	_igual(100.0 - j.vida, 100.0 * RESTO_GUERRERO, "ultradefinitiva")
	j.vida = 100.0
	banco.leer(Idioma.ES)

	# 吃草 / 霸气吃草: recupera un % al azar de la vida máxima, sin pasarse.
	e.energia = 50.0
	e.vida = 100.0
	banco.azar.guion([10], [])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.PASTAR)
	_igual(e.vida, 120.0, "pastar: 10 % de 200")
	_igual(e.energia, 40.0, "pastar gasta 10")
	_igual(banco.leer(Idioma.ES), ["¡Slime usa【Pastar】!", ">> ¡Slime recupera 20 de vida!"] as Array[String], "registro de pastar")
	e.vida = 190.0
	banco.azar.guion([30], [])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.PASTAR_CON_ESTILO)
	_igual(e.vida, 200.0, "pastar no pasa de la vida máxima")
	_igual(e.energia, 20.0, "pastar con estilo gasta 20")
	_igual(HabilidadesEnemigo.rango_pastar(HabilidadesEnemigo.PASTAR), Vector2i(5, 15), "rango de pastar")
	_igual(HabilidadesEnemigo.rango_pastar(HabilidadesEnemigo.PASTAR_CON_ESTILO), Vector2i(10, 30), "rango de pastar con estilo")
	banco.leer(Idioma.ES)

	# 变硬: escudo = 75 % de la defensa (37,5), tope 150 % (75), gasta 20, enfriamiento 3.
	e.energia = 100.0
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.ENDURECERSE)
	_igual(e.escudo, 37.5, "escudo de endurecerse")
	_igual(e.energia, 80.0, "endurecerse gasta 20")
	_igual(e.enfriamiento_endurecerse, 3, "enfriamiento de endurecerse")
	_igual(banco.leer(Idioma.ES), ["¡Slime usa【Endurecerse】!", ">> ¡Slime se pone duro como una piedra y gana 38 de escudo! (Escudo: 38/75)"] as Array[String], "registro de endurecerse")
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.ENDURECERSE)
	_igual(e.escudo, 75.0, "segundo escudo")
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.ENDURECERSE)
	_igual(e.escudo, 75.0, "el escudo no pasa del tope")
	e.escudo = 0.0
	e.enfriamiento_endurecerse = 0
	banco.leer(Idioma.ES)

	# 嗜血: ataque +30 % durante 3 turnos contando el del uso.
	e.energia = 50.0
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.SED_DE_SANGRE)
	_igual(e.turnos_sed_de_sangre, 3, "duración de la sed de sangre")
	_igual(e.ataque_en_combate(), 65.0, "ataque con sed de sangre")
	_igual(e.energia, 40.0, "la sed de sangre gasta 10")
	_igual(banco.leer(Idioma.ES), ["¡Slime usa【Sed de Sangre】!", ">> ¡A Slime se le ponen los ojos rojos! Ataque +30% (los próximos 2 turnos)"] as Array[String], "registro de la sed de sangre")
	e.turnos_sed_de_sangre = 0

	# 汲取: 70 %, sin crítico; al acertar gasta 30 y se cura la mitad del daño hecho.
	e.vida = 100.0
	e.energia = 50.0
	banco.azar.guion([1], [0.0])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.ABSORBER)
	var absorbido := 35.0 * RESTO_GUERRERO
	_igual(100.0 - j.vida, absorbido, "daño de absorber")
	_igual(e.vida, 100.0 + absorbido / 2.0, "absorber cura la mitad del daño")
	_igual(e.energia, 20.0, "absorber gasta 30")
	j.vida = 100.0
	banco.azar.guion([100], [])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.ABSORBER)
	_igual(e.energia, 20.0, "absorber fallado no gasta")
	e.vida = 195.0
	e.energia = 50.0
	banco.azar.guion([1], [50.0])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.ABSORBER)
	_igual(e.vida, 200.0, "absorber no cura por encima del máximo")
	j.vida = 100.0
	banco.leer(Idioma.ES)

	# 俱焚: quema la mitad de su vida y hace el 150 % de lo quemado; nunca falla (ni tira acierto… sí
	# tira, pero con precisión 100).
	e.vida = 80.0
	e.energia = 100.0
	banco.azar.guion([100], [0.0])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.ARDER_JUNTOS)
	_igual(e.vida, 40.0, "arder juntos quema la mitad de su vida")
	_igual(e.energia, 0.0, "arder juntos vacía la energía")
	_igual(100.0 - j.vida, 60.0 * RESTO_GUERRERO, "daño de arder juntos (sin crítico)")
	_igual(banco.leer(Idioma.ES), ["¡Slime usa【Arder Juntos】!", ">> ¡Slime quema 40 de su propia vida!", "¡Recibes 46 de daño!"] as Array[String], "registro de arder juntos")
	j.vida = 100.0

	# El escudo del jugador para el golpe antes que la vida, y «absorber» cuenta lo que paró.
	j.escudo = 10.0
	e.vida = 100.0
	e.energia = 50.0
	banco.azar.guion([1], [50.0])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.ABSORBER)
	_igual(j.escudo, 0.0, "el escudo del jugador se gasta")
	_igual(100.0 - j.vida, absorbido - 10.0, "a la vida llega lo que no paró el escudo")
	_igual(e.vida, 100.0 + absorbido / 2.0, "absorber cura contando lo que paró el escudo")
	_igual(banco.leer(Idioma.ES)[1], "¡Tu escudo bloquea 10 de daño!", "registro del escudo del jugador")
	j.vida = 100.0

	# Bonos y reducciones de daño recibido.
	j.bono_dano_recibido = 50.0
	j.reduccion_dano_recibido = 200.0
	banco.azar.guion([1], [50.0])
	HabilidadesEnemigo.ejecutar(c.duelo, HabilidadesEnemigo.GOLPE)
	_igual(100.0 - j.vida, 15.0 * RESTO_GUERRERO * (1.0 + (50.0 - 95.0) / 100.0), "la reducción recibida se queda en 95")
	j.bono_dano_recibido = 0.0
	j.reduccion_dano_recibido = 0.0
	j.vida = 100.0
	_sin_tiradas_pendientes(banco, "habilidades enemigas")

	# 自爆: 250 % de la vida que le queda, nunca falla, y muere. Si mata al jugador, este pierde.
	var bomba := Banco.new([HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.GOLPE_FUERTE, HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.AUTODESTRUCCION])
	bomba.enemigo.vida = 20.0
	bomba.enemigo.energia = 100.0
	bomba.combate.accion_jugador(Combate.Accion.HABILIDAD_1)
	bomba.leer(Idioma.ES)
	bomba.azar.guion([100], [50.0])
	bomba.combate.resolver_turno_enemigo()
	# El jugador tiene una capa: defensa 49,5.
	_igual(100.0 - bomba.jugador.vida, 50.0 * Formulas.resto_tras_defensa(49.5), "daño de la autodestrucción")
	_igual(bomba.enemigo.vida, 0.0, "el enemigo muere al autodestruirse")
	_cierto(bomba.combate.fase == Combate.Fase.TERMINADO and bomba.combate.victoria, "si el jugador sobrevive, gana")
	_igual(bomba.leer(Idioma.ES), ["¡Slime usa【Autodestrucción】!", "¡Recibes 38 de daño!", ">> Slime ha reventado...", "¡Slime cae! ¡Has ganado el combate!"] as Array[String], "registro de la autodestrucción")
	_igual(bomba.eventos.back(), "terminado victoria", "señal de victoria")

	var bomba_mortal := Banco.new([HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.GOLPE_FUERTE, HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.AUTODESTRUCCION])
	bomba_mortal.enemigo.energia = 100.0
	bomba_mortal.combate.accion_jugador(Combate.Accion.HABILIDAD_1)
	bomba_mortal.leer(Idioma.ES)
	bomba_mortal.azar.guion([100], [50.0])
	bomba_mortal.combate.resolver_turno_enemigo()
	_igual(bomba_mortal.jugador.vida, 0.0, "la autodestrucción con 200 de vida mata al jugador")
	_cierto(bomba_mortal.combate.fase == Combate.Fase.TERMINADO and not bomba_mortal.combate.victoria, "si caen los dos, pierde el jugador")
	_igual(bomba_mortal.leer(Idioma.ES).back(), "Has caído...", "mensaje de derrota")
	_igual(bomba_mortal.eventos.back(), "terminado derrota", "señal de derrota")


# ---------------------------------------------------------------------------------------------
# Flujo de turnos y señales
# ---------------------------------------------------------------------------------------------

func _probar_flujo() -> void:
	_empezar("Flujo de turnos y señales")
	var banco := Banco.new(HABILIDADES_BASICAS, true)
	var vidas: Array[String] = []
	var energias: Array[String] = []
	banco.combate.vida_cambiada.connect(func(quien: StringName, vida: float, _vida_max: float) -> void: vidas.append("%s %.2f" % [quien, vida]))
	banco.combate.energia_cambiada.connect(func(quien: StringName, energia: float, _energia_max: float) -> void: energias.append("%s %d" % [quien, roundi(energia)]))
	_igual(banco.eventos, ["iniciado", "turno_jugador 1"] as Array[String], "señales al empezar")

	# Ronda completa: básico del jugador (22,5) y golpe normal del enemigo (15 × resto).
	# Reales: crítico del jugador, decisión de la IA, crítico del enemigo.
	banco.azar.guion([1, 1], [50.0, 0.0, 99.0])
	_cierto(banco.combate.accion_jugador(Combate.Accion.BASICO), "acción del jugador")
	_igual(banco.eventos, ["iniciado", "turno_jugador 1", "turno_enemigo 1", "ronda_terminada 1", "turno_jugador 2"] as Array[String], "señales de una ronda")
	_igual(vidas, ["enemigo 177.50", "jugador %.2f" % (100.0 - 15.0 * RESTO_GUERRERO)] as Array[String], "señales de vida")
	_igual(energias, ["jugador 25", "enemigo 15"] as Array[String], "señales de energía")
	_igual(banco.combate.ronda, 2, "número de ronda")
	_igual(banco.combate.fase, Combate.Fase.TURNO_JUGADOR, "vuelve el turno del jugador")
	_sin_tiradas_pendientes(banco, "ronda completa")

	# Sed de sangre: dura el turno del uso y los dos siguientes; avisa al acabarse.
	var sed := Banco.new([HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.SED_DE_SANGRE, HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.DEFINITIVA], true)
	sed.enemigo.energia = 10.0
	# Ronda 1: el jugador falla; la IA elige la casilla del golpe fuerte (tirada 70 de 100).
	sed.azar.guion([100], [70.0])
	sed.combate.accion_jugador(Combate.Accion.BASICO)
	_igual(sed.enemigo.turnos_sed_de_sangre, 2, "tras el turno del uso quedan 2")
	_igual(sed.enemigo.energia, 0.0, "gastó 10 de energía")
	# Rondas 2 y 3: el jugador falla; el enemigo (sin energía) golpea y falla.
	sed.azar.guion([100, 100], [0.0])
	sed.combate.accion_jugador(Combate.Accion.BASICO)
	_igual(sed.enemigo.turnos_sed_de_sangre, 1, "queda 1")
	_igual(sed.enemigo.ataque_en_combate(), 65.0, "sigue con el ataque subido")
	sed.leer(Idioma.ES)
	sed.azar.guion([100, 100], [0.0])
	sed.combate.accion_jugador(Combate.Accion.BASICO)
	_igual(sed.enemigo.turnos_sed_de_sangre, 0, "se acabó")
	_igual(sed.enemigo.ataque_en_combate(), 50.0, "vuelve a su ataque")
	_igual(sed.leer(Idioma.ES).back(), ">> Slime se calma (se acaba la Sed de Sangre).", "aviso de fin de la sed de sangre")

	# Enfriamiento de endurecerse: 3 → 2 → 1 → 0 al final de cada turno del enemigo.
	var duro := Banco.new([HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.GOLPE_FUERTE, HabilidadesEnemigo.ENDURECERSE, HabilidadesEnemigo.DEFINITIVA], true)
	duro.enemigo.energia = 20.0
	duro.enemigo.vida = 100.0
	# Con media vida y sin poder dar el golpe fuerte tras gastar… tramos: golpe 52,5 | fuerte 22,5 | recuperación 25.
	duro.azar.guion([100], [80.0])
	duro.combate.accion_jugador(Combate.Accion.BASICO)
	_igual(duro.enemigo.escudo, 37.5, "se endureció")
	_igual(duro.enemigo.enfriamiento_endurecerse, 2, "tras el turno del uso quedan 2")
	duro.azar.guion([100, 100], [99.0])
	duro.combate.accion_jugador(Combate.Accion.BASICO)
	_igual(duro.enemigo.enfriamiento_endurecerse, 1, "queda 1")

	# Definitiva aguantada: solo cuenta si podía usarla y no la usó (aquí siempre la usa).
	var lleno := Banco.new(HABILIDADES_BASICAS, true)
	lleno.enemigo.energia = 100.0
	lleno.azar.guion([100, 100], [])
	lleno.combate.accion_jugador(Combate.Accion.BASICO)
	_igual(lleno.enemigo.definitiva_aguantada, 0, "usó la definitiva en cuanto pudo")
	_igual(lleno.enemigo.energia, 100.0, "la definitiva fallada conserva la energía")
	_igual(lleno.leer(Idioma.ES)[2], "¡Slime usa【Definitiva】!", "con la energía llena usa la definitiva")

	# Derrota normal.
	var derrota := Banco.new(HABILIDADES_BASICAS, true)
	derrota.jugador.vida = 5.0
	derrota.azar.guion([100, 1], [0.0, 50.0])
	derrota.combate.accion_jugador(Combate.Accion.BASICO)
	_igual(derrota.jugador.vida, 0.0, "el jugador cae")
	_igual(derrota.eventos.slice(-2), ["ronda_terminada 1", "terminado derrota"] as Array[String], "señales de la derrota")
	_cierto(not derrota.combate.accion_jugador(Combate.Accion.BASICO), "tras terminar no se puede actuar")

	# El mismo objeto sirve para otro combate, y un jugador sin vida pierde al instante.
	derrota.eventos.clear()
	derrota.combate.empezar(Enemigo.generar(Azar.new(1), 0, SLIME), 1)
	_igual(derrota.eventos, ["iniciado", "terminado derrota"] as Array[String], "empezar sin vida es perder")
	derrota.jugador.vida = 50.0
	derrota.eventos.clear()
	derrota.combate.empezar(Enemigo.generar(Azar.new(1), 0, SLIME), 1)
	_igual(derrota.eventos, ["iniciado", "turno_jugador 1"] as Array[String], "segundo combate con el mismo objeto")
	_igual(derrota.combate.ronda, 1, "la ronda vuelve a empezar")

	# Turno del enemigo a mano.
	var manual := Banco.new(HABILIDADES_BASICAS, false)
	manual.azar.guion([100], [])
	manual.combate.accion_jugador(Combate.Accion.BASICO)
	_igual(manual.eventos.back(), "turno_enemigo 1", "espera en el turno del enemigo")
	manual.turno_enemigo_en_blanco()
	_igual(manual.eventos.back(), "turno_jugador 2", "tras resolverlo vuelve el jugador")


# ---------------------------------------------------------------------------------------------
# Texto de estado
# ---------------------------------------------------------------------------------------------

func _probar_texto_de_estado() -> void:
	_empezar("Texto de estado")
	var banco := Banco.new([HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.SED_DE_SANGRE, HabilidadesEnemigo.ENDURECERSE, HabilidadesEnemigo.ARDER_JUNTOS])
	banco.combate.accion_jugador(Combate.Accion.HABILIDAD_1)
	banco.turno_enemigo_en_blanco()
	banco.guerrero.bono_definitiva = 5.0
	var jugador := TextoEstado.jugador(banco.combate.duelo)
	_igual(jugador[Idioma.ES], "\n[Jugador]\n    Vida:【100/100】|Energía:【0】|Ataque:【71】|Defensa:【50】\n    Precisión:【90】|Prob. crítico:【5】|Daño crítico:【170】|Monedas:【3】\n    Estado: 【Mejora】×1 (cada capa: ataque +11.0, defensa +4.5) | Intrépido: cada capa de【Mejora】+5", "estado del jugador en español")
	_cierto((jugador[Idioma.ZH] as String).begins_with("\n[玩家]\n    生命值:【100/100】|能量:【0】|攻击力:【71】"), "estado del jugador en chino")
	_cierto((jugador[Idioma.EN] as String).contains("Status: 【Buff】×1 (each stack: attack +11.0, defense +4.5) | Fearless: each【Buff】stack +5"), "estado del jugador en inglés")

	banco.enemigo.turnos_sed_de_sangre = 2
	banco.enemigo.enfriamiento_endurecerse = 1
	banco.enemigo.escudo = 30.0
	banco.enemigo.vida = 120.4
	var enemigo := TextoEstado.enemigo(banco.combate.duelo)
	var esperado := "\n[Slime]\n    Vida:【120+30/200】|Energía:【0】|Ataque:【65】|Defensa:【50】\n    Precisión:【50】|Prob. crítico:【10】|Daño crítico:【200】|Nivel de IA:【1】" \
			+ "\n    Estado: Sed de Sangre: ataque +15 (quedan 2 turnos) | Endurecerse en enfriamiento (faltan 1 turnos)" \
			+ "\n    Golpe: Te hace 20 de daño (puede ser crítico); si acierta gana 15 de energía" \
			+ "\n    Sed de Sangre: Ataque +15 durante 3 turnos (el turno en que la usa cuenta como el 1.º); gasta 10 de energía" \
			+ "\n    Endurecerse: Gana 38 de escudo (como mucho 75); gasta 20 de energía; enfriamiento de 3 turnos (el turno en que la usa cuenta como el 1.º); en enfriamiento (faltan 1 turnos)" \
			+ "\n    Arder Juntos: Necesita la energía llena. Quema 60 de su vida y te hace 90 de daño; nunca falla"
	_igual(enemigo[Idioma.ES], esperado, "estado del enemigo en español")
	_cierto((enemigo[Idioma.ZH] as String).contains("变硬: 获得38点护盾(最多叠到75点),消耗20点能量,冷却3回合(用的那回合算第1回合),冷却中(还要等1回合)"), "estado del enemigo en chino")
	_cierto((enemigo[Idioma.EN] as String).contains("Harden: Gains 38 shield (at most 75); spends 20 energy; 3-turn cooldown (the turn it uses it counts as the 1st); on cooldown (1 turns left)"), "estado del enemigo en inglés")

	# Las 13 descripciones se resuelven en los tres idiomas.
	for habilidad: String in Datos.lista(Datos.S_HABILIDADES_ENEMIGO, "敌人技能列表"):
		var descripcion := TextoEstado.descripcion_habilidad_enemigo(banco.enemigo, habilidad)
		for codigo in Idioma.CODIGOS:
			var texto: String = descripcion[codigo]
			_cierto(not texto.is_empty() and not texto.contains("{"), "descripción de %s en %s" % [habilidad, codigo])


# ---------------------------------------------------------------------------------------------
# Combates completos al azar
# ---------------------------------------------------------------------------------------------

func _probar_combates_al_azar() -> void:
	_empezar("Combates completos al azar")
	var tipos: Array[String] = [Enemigo.TIPO_NORMAL, Enemigo.TIPO_ELITE, Enemigo.TIPO_JEFE, Enemigo.TIPO_JEFE_FINAL]
	var acciones: Array[int] = [Combate.Accion.BASICO, Combate.Accion.HABILIDAD_1, Combate.Accion.HABILIDAD_2, Combate.Accion.DEFINITIVA]
	var combates := 0
	var victorias := 0
	var habilidades_vistas := {}
	var niveles_vistos := {}
	var contadores := {"terminados": 0, "mensajes": 0, "huecos": 0}
	for clase_zh: String in [Jugador.CLASE_GUERRERO, Jugador.CLASE_TANQUE, Jugador.CLASE_ASESINO, Jugador.CLASE_ESCUDERO_ESPINAS]:
		for semilla in 150:
			var azar := Azar.new(semilla)
			var jugador := Jugador.crear(clase_zh)
			jugador.pasiva_1_desbloqueada = semilla % 2 == 0
			jugador.pasiva_2_desbloqueada = semilla % 3 == 0
			for ranura in 6:
				jugador.poner_nivel(ranura, azar.entero(0, 5))
			var combate := Combate.new(jugador, azar)
			combate.combate_terminado.connect(func(_victoria: bool) -> void: contadores["terminados"] += 1)
			combate.mensaje.connect(func(texto: Dictionary) -> void:
				contadores["mensajes"] += 1
				for codigo in Idioma.CODIGOS:
					if not texto.has(codigo) or (texto[codigo] as String).is_empty() or (texto[codigo] as String).contains("{"):
						contadores["huecos"] += 1)
			var donde := "%s, semilla %d" % [clase_zh, semilla]
			for numero in 6:
				if jugador.vida <= 0.0:
					break
				var piso := azar.entero(0, 10)
				var enemigo := Enemigo.generar(azar, piso, SLIME, azar.entero(0, 30), tipos[azar.entero(0, 3)])
				for habilidad in enemigo.habilidades:
					habilidades_vistas[habilidad] = true
				niveles_vistos[enemigo.nivel_ia] = true
				var terminados_antes: int = contadores["terminados"]
				combate.empezar(enemigo)
				var pasos := 0
				while combate.en_curso() and pasos < 5000:
					pasos += 1
					combate.accion_jugador(acciones[azar.entero(0, 3)])
					if jugador.vida < 0.0 or enemigo.vida < 0.0 or jugador.energia < 0.0 or jugador.energia > jugador.energia_max \
							or enemigo.energia < 0.0 or enemigo.energia > enemigo.energia_max or enemigo.escudo > enemigo.escudo_maximo() + TOLERANCIA:
						_cierto(false, "valores fuera de rango (%s)" % donde)
						break
				combates += 1
				_cierto(combate.fase == Combate.Fase.TERMINADO, "el combate termina (%s)" % donde)
				_cierto(contadores["terminados"] == terminados_antes + 1, "combate_terminado se emite una sola vez (%s)" % donde)
				_cierto(combate.victoria == (jugador.vida > 0.0), "gana quien sigue vivo (%s)" % donde)
				if combate.victoria:
					victorias += 1
					_cierto(enemigo.vida <= 0.0, "si gana, el enemigo cayó (%s)" % donde)
				_cierto(_sin_estado_de_combate(combate), "al terminar no queda estado de combate (%s)" % donde)
	_cierto(combates > 150, "se jugaron varios combates por partida (%d)" % combates)
	_cierto(victorias > 0 and victorias < combates, "hubo victorias y derrotas (%d de %d)" % [victorias, combates])
	_igual(contadores["huecos"], 0, "ningún mensaje con huecos o sin algún idioma (de %d)" % contadores["mensajes"])
	_igual(habilidades_vistas.size(), 13, "en los combates salieron las 13 habilidades enemigas")
	_igual(niveles_vistos.size(), 5, "en los combates salieron los cinco niveles de IA")
	print("    %d combates, %d victorias, %d mensajes" % [combates, victorias, contadores["mensajes"]])


## Tras terminar un combate no queda escudo ni nada de la clase (capas, habilidad 2 preparada…).
func _sin_estado_de_combate(combate: Combate) -> bool:
	return _sin_estado_de_clase(combate.jugador, combate.clase)


## Si al personaje no le queda nada de combate: escudo, lo del líder y lo de su clase (en turnos y en segundos).
func _sin_estado_de_clase(jugador: Jugador, clase: ClaseJugador) -> bool:
	if jugador.escudo != 0.0 or clase.segundos_escudo != 0.0 or clase.ataque_de_equipo != 0.0 or clase.defensa_de_equipo != 0.0 \
			or clase.bono_dano_de_equipo != 0.0 or clase.reduccion_dano_de_equipo != 0.0 or clase.critico_de_equipo != 0.0 \
			or clase.dano_critico_de_equipo != 0.0:
		return false
	if clase is Mercader:
		return (clase as Mercader).segundos_avanzada == 0.0
	if clase is ArtistaMarcial:
		var artista := clase as ArtistaMarcial
		return artista.postura == ArtistaMarcial.PUNO and artista.capas_combo == 0 and artista.segundos_combo == 0.0 \
				and artista.enemigo_del_combo == null
	if clase is Gagagugu:
		var gagagugu := clase as Gagagugu
		return not gagagugu.finta_preparada and not gagagugu.definitiva_en_curso() and gagagugu.golpes_de_la_definitiva == 0 \
				and gagagugu.segundos_definitiva == 0.0 and gagagugu.segundos_pasiva_2 == 0.0
	if clase is Guerrero:
		var guerrero := clase as Guerrero
		return guerrero.capas == 0 and guerrero.bono_definitiva == 0.0
	if clase is Tanque:
		var tanque := clase as Tanque
		return tanque.reduccion_proximo_golpe == 0.0 and tanque.segundos_habilidad_2 == 0.0
	if clase is Asesino:
		var asesino := clase as Asesino
		return asesino.capas_pasiva_1 == 0 and asesino.bono_dano_critico == 0.0 and asesino.reduccion_pasiva_2 == 0.0
	if clase is BlindadoDeVanguardia:
		var blindado := clase as BlindadoDeVanguardia
		return not blindado.golpe_pendiente and blindado.cargas == 0 and blindado.segundos_definitiva == 0.0 and blindado.capas_pasiva_1 == 0
	if clase is Berserker:
		var berserker := clase as Berserker
		return berserker.ataque_habilidad_1 == 0.0 and berserker.segundos_habilidad_1 == 0.0
	if clase is CaballeroAcorazado:
		var caballero := clase as CaballeroAcorazado
		return caballero.forma_actual == CaballeroAcorazado.FORMA_DEFENSA and caballero.reduccion_proximo_golpe == 0.0 				and caballero.segundos_habilidad_2 == 0.0 and caballero.reduccion_definitiva == 0.0 and caballero.segundos_definitiva == 0.0 				and caballero.segundos_pasiva_1 == 0.0
	if clase is EscuderoDeEspinas:
		var escudero := clase as EscuderoDeEspinas
		return escudero.capas_habilidad_2 == 0 and escudero.turnos_habilidad_2 == 0 and escudero.enfriamiento_pasiva_1 == 0 				and escudero.segundos_habilidad_2 == 0.0 and escudero.segundos_pasiva_1 == 0.0
	return true


# ---------------------------------------------------------------------------------------------
# Combate en tiempo real (ATB): datos, registro, campo y unidades
# ---------------------------------------------------------------------------------------------

## Una clase que no es del juego, como la que daría de alta un mod.
class ClaseDePrueba extends ClaseJugador:
	pass


## Fase 10 (狂战士), para probar lo compartido sin el 狂战士: un 战士 que va `de_mas` más deprisa por su clase y que, de
## líder, gana 2 de ataque y 5 de velocidad por cada compañero en pie.
class GuerreroVeloz extends Guerrero:
	var de_mas: float = 0.0

	func velocidad_de_la_clase(_jugador: Jugador, base: float) -> float:
		return base + de_mas

	func ataque_del_propio_lider(_jugador: Jugador, companeros: Array[Jugador]) -> float:
		return 2.0 * _en_pie(companeros)

	func velocidad_del_propio_lider(_jugador: Jugador, companeros: Array[Jugador]) -> float:
		return 5.0 * _en_pie(companeros)

	static func _en_pie(companeros: Array[Jugador]) -> int:
		var cuantos := 0
		for companero in companeros:
			if companero.vida > 0.0:
				cuantos += 1
		return cuantos


## Fase 10 (重装骑士), para probar lo compartido sin el 重装骑士: un 战士 con una forma (la de los nombres de las
## habilidades), que multiplica su odio base, gana energía de más con el básico y, de líder, da a sus compañeros un % de
## daño de más y otro de menos.
class GuerreroDeFormas extends Guerrero:
	var forma_de_ahora: String = ""
	var odio_por: float = 1.0
	var energia_de_mas: float = 0.0
	var bono_que_da: float = 0.0
	var reduccion_que_da: float = 0.0

	func forma() -> String:
		return forma_de_ahora

	func odio_de_la_clase(_jugador: Jugador, base: float) -> float:
		return base * odio_por

	func energia_extra_basico(_duelo: Duelo) -> float:
		return energia_de_mas

	func bono_dano_para_companeros(_jugador: Jugador) -> float:
		return bono_que_da

	func reduccion_dano_para_companeros(_jugador: Jugador) -> float:
		return reduccion_que_da


## Fase 10 (gagagugu), para probar lo compartido sin el gagagugu: un 战士 cuyos golpes pueden ser daño verdadero (con su
## tirada, si prob_verdadero ≥ 0), que puede tener preparado un crítico seguro, que apunta cuándo empieza un combate, que
## pide un ritmo del tiempo, que tiene un enemigo obligado, que acaba su acción desde avanzar_tiempo() y que, de líder, gana
## crítico y daño crítico por cada compañero caído.
class GuerreroDeCriticos extends Guerrero:
	var prob_verdadero: float = -1.0
	var critico_seguro_preparado: bool = false
	var llamadas: Array[String] = []
	var ritmo: float = 1.0
	var obligado: Enemigo = null
	var acabar_al_avanzar: bool = false
	var critico_por_caido: float = 0.0
	var dano_critico_por_caido: float = 0.0
	var pasos_contados: int = 0
	## Lo que vio tras_golpe_del_equipo(), golpe a golpe: [quien (Jugador), si el duelo es el suyo (bool), la vida del enemigo].
	## (Sin guardar el duelo: el duelo guarda la clase y no se liberarían.)
	var golpes_del_equipo: Array = []

	func tras_golpe_del_equipo(duelo: Duelo, quien: Jugador) -> void:
		golpes_del_equipo.append([quien, duelo.clase == self, duelo.enemigo.vida])

	func golpe_verdadero(duelo: Duelo) -> bool:
		return prob_verdadero >= 0.0 and duelo.azar.real(0.0, 100.0) < prob_verdadero

	func critico_seguro_del_golpe(_duelo: Duelo) -> bool:
		var preparado := critico_seguro_preparado
		critico_seguro_preparado = false
		return preparado

	func al_empezar_el_combate(duelo: Duelo) -> void:
		llamadas.append("empezar con escudo %d" % roundi(duelo.jugador.escudo))

	func limpiar_estado() -> void:
		super()
		llamadas.append("limpiar")

	func ritmo_del_tiempo(_duelo: Duelo) -> float:
		return ritmo

	func enemigo_obligado(_duelo: Duelo) -> Enemigo:
		return obligado

	func avanzar_tiempo(duelo: Duelo, segundos: float) -> void:
		super(duelo, segundos)
		pasos_contados += 1
		if acabar_al_avanzar:
			acabar_al_avanzar = false
			duelo.gastar_la_accion.call()

	func critico_del_propio_lider(_jugador: Jugador, companeros: Array[Jugador]) -> float:
		return critico_por_caido * _caidos(companeros)

	func dano_critico_del_propio_lider(_jugador: Jugador, companeros: Array[Jugador]) -> float:
		return dano_critico_por_caido * _caidos(companeros)

	static func _caidos(companeros: Array[Jugador]) -> int:
		var cuantos := 0
		for companero in companeros:
			if companero.vida <= 0.0:
				cuantos += 1
		return cuantos


func _probar_datos_atb() -> void:
	_empezar("Datos del combate en tiempo real (datos_atb.json)")
	_cierto(not Datos.atb.is_empty(), "datos_atb.json cargado")
	_igual(Datos.entero_atb(Datos.A_CAMPO, "列数"), 8, "8 columnas")
	_igual(Datos.entero_atb(Datos.A_CAMPO, "行数"), 6, "6 filas")
	_igual(Datos.num_atb(Datos.A_CAMPO, "每格距离"), 10.0, "10 de distancia por casilla")
	_igual(Datos.num_atb(Datos.A_TIEMPO, "基础冷却"), 5.0, "enfriamiento base de 5 s")
	_igual(Datos.num_atb(Datos.A_TIEMPO, "开场倒计时"), 3.0, "cuenta atrás de 3 s")
	_igual(Datos.num_atb(Datos.A_TIEMPO, "每回合秒数"), 5.0, "cada turno del original son 5 s")
	_igual(Datos.num_atb(Datos.A_TIEMPO, "剧情杀秒数"), 30.0, "el 剧情杀, a los 30 s")
	_igual(Datos.lista_atb(Datos.A_TIEMPO, "时间倍率"), [0.25, 0.5, 1.0, 1.5, 2.0, 3.0], "multiplicadores del tiempo")
	_igual(Datos.entero_atb(Datos.A_EQUIPO, "最多人数"), 4, "un equipo de 4 como mucho")
	_igual(Datos.tabla_atb(Datos.A_LIDER, "战士")["共享比例"], 50.0, "el líder 战士 comparte el 50 %")
	_cierto(Datos.atb[Datos.A_LIDER].has("出处"), "los efectos de líder tienen su referencia")
	# Cada número lleva su referencia en «出处».
	for seccion: String in [Datos.A_CAMPO, Datos.A_TIEMPO, Datos.A_ENEMIGOS, Datos.A_ENCUENTROS, Datos.A_ODIO, Datos.A_EQUIPO]:
		var tabla: Dictionary = Datos.atb[seccion]
		var referencias: Dictionary = tabla.get("出处", {})
		for clave: String in tabla:
			if clave != "出处":
				_cierto(referencias.has(clave), "%s / %s tiene su referencia" % [seccion, clave])
	# Las 10 clases de la tabla del PDF, con velocidad, movimiento, alcance y odio.
	for clase: String in ["战士", "狂战士", "重装骑士", "坦克", "荆棘盾兵", "前线装甲", "刺客", "虎杖悠仁", "拳脚武师", "商人"]:
		var fila := Datos.tabla_atb(Datos.A_PERSONAJES, clase)
		for clave: String in ["速度", "移动距离", "攻击距离", "嘲讽值"]:
			_cierto(fila.has(clave), "%s tiene %s" % [clase, clave])
	_igual(Datos.tabla_atb(Datos.A_PERSONAJES, "坦克")["速度"], 90.0, "velocidad del Tanque (PDF)")
	_igual(Datos.tabla_atb(Datos.A_PERSONAJES, "商人")["攻击距离"], 20.0, "alcance del Mercader (PDF)")
	_igual(Datos.tabla_atb(Datos.A_PERSONAJES, "荆棘盾兵")["嘲讽值"], 200.0, "odio del 荆棘盾兵 (PDF)")
	# Los textos nuevos: en los tres idiomas, sin repetir una clave de textos.json, y los conoce Idioma.
	var del_original := {}
	for entrada: Dictionary in Datos.textos:
		del_original[entrada[Idioma.ZH]] = true
	_cierto(Datos.textos_atb().size() >= 8, "hay textos nuevos")
	for entrada: Dictionary in Datos.textos_atb():
		var clave: String = entrada.get(Idioma.ZH, "")
		for codigo in Idioma.CODIGOS:
			_cierto(not (entrada.get(codigo, "") as String).is_empty(), "«%s» está en %s" % [clave, codigo])
		_cierto(not del_original.has(clave), "«%s» no repite una clave de textos.json" % clave)
		_cierto(Idioma.existe(clave), "Idioma conoce «%s»" % clave)
	_igual(Idioma.formatear("战斗开始！"), {"zh": "战斗开始！", "es": "¡Empieza el combate!", "en": "The fight begins!"}, "un texto nuevo, en los tres idiomas")


func _probar_registro() -> void:
	_empezar("Registro (el contenido se da de alta por su nombre)")
	_cierto(Registro.crear_clase(Jugador.CLASE_GUERRERO) is Guerrero, "战士 → Guerrero")
	_cierto(Registro.crear_clase(Jugador.CLASE_TANQUE) is Tanque, "坦克 → Tanque")
	_cierto(Registro.crear_clase(Jugador.CLASE_ASESINO) is Asesino, "刺客 → Asesino")
	_cierto(Registro.crear_clase(Jugador.CLASE_ESCUDERO_ESPINAS) is EscuderoDeEspinas, "荆棘盾兵 → EscuderoDeEspinas")
	_cierto(Registro.crear_clase(Jugador.CLASE_BLINDADO) is BlindadoDeVanguardia, "前线装甲 → BlindadoDeVanguardia")
	_cierto(Registro.crear_clase(Jugador.CLASE_BERSERKER) is Berserker, "狂战士 → Berserker")
	_cierto(Registro.crear_clase(Jugador.CLASE_GAGAGUGU) is Gagagugu, "虎杖悠仁 → Gagagugu")
	_cierto(Registro.crear_clase(Jugador.CLASE_ARTISTA_MARCIAL) is ArtistaMarcial, "拳脚武师 → ArtistaMarcial")
	_cierto(Registro.crear_clase(Jugador.CLASE_MERCADER) is Mercader, "商人 → Mercader")
	_igual(Registro.clases(), [Jugador.CLASE_GUERRERO, Jugador.CLASE_TANQUE, Jugador.CLASE_ASESINO, Jugador.CLASE_ESCUDERO_ESPINAS,
			Jugador.CLASE_BLINDADO, Jugador.CLASE_BERSERKER, Jugador.CLASE_CABALLERO, Jugador.CLASE_GAGAGUGU, Jugador.CLASE_ARTISTA_MARCIAL,
			Jugador.CLASE_MERCADER] as Array[String], "las diez clases portadas, en su orden")
	_cierto(Combate.new(Jugador.crear(Jugador.CLASE_ASESINO)).clase is Asesino, "el combate por turnos crea la clase con el registro")
	# Una clase nueva, como la daría de alta un mod, se crea igual (sin tocar el núcleo).
	Registro.registrar_clase("测试职业", func() -> ClaseJugador: return ClaseDePrueba.new())
	_cierto(Registro.tiene_clase("测试职业"), "la clase nueva está dada de alta")
	_cierto(Registro.crear_clase("测试职业") is ClaseDePrueba, "y se crea por su nombre")

	# Las 13 habilidades enemigas del juego están dadas de alta, cada una con lo que hace.
	var del_juego: Array = Datos.lista(Datos.S_HABILIDADES_ENEMIGO, "敌人技能列表")
	for habilidad: String in del_juego:
		_cierto(Registro.tiene_habilidad_enemigo(habilidad), "%s está dada de alta" % habilidad)
	_igual(Registro.habilidades_enemigo().size(), del_juego.size(), "las 13 del juego")
	# Lo que antes eran listas cerradas sale ahora de lo que dice cada habilidad al darse de alta.
	var enemigo := Banco.enemigo_de_prueba(HABILIDADES_BASICAS)
	var seccion := Datos.S_HABILIDADES_ENEMIGO
	_igual(HabilidadesEnemigo.multiplicador(HabilidadesEnemigo.ABSORBER), Datos.num(seccion, "敌人_汲取倍率"), "汲取 pega con el ataque")
	_igual(HabilidadesEnemigo.multiplicador(HabilidadesEnemigo.PASTAR), 0.0, "吃草 no pega")
	_igual(HabilidadesEnemigo.coste_energia(HabilidadesEnemigo.ENDURECERSE, enemigo), Datos.num(seccion, "敌人_变硬消耗能量"), "变硬 cuesta energía")
	_igual(HabilidadesEnemigo.coste_energia(HabilidadesEnemigo.ARDER_JUNTOS, enemigo), 100.0, "俱焚 pide la energía llena")
	_igual(HabilidadesEnemigo.coste_energia(HabilidadesEnemigo.GOLPE, enemigo), 0.0, "平A no cuesta nada")
	_igual(HabilidadesEnemigo.energia_ganada(HabilidadesEnemigo.GOLPE_SUPREMO), Datos.num(seccion, "敌人_至尊平A获得能量"), "至尊平A da energía")
	_igual(HabilidadesEnemigo.energia_ganada(HabilidadesEnemigo.GOLPE_FUERTE), 0.0, "重击 no da energía")
	# Una habilidad nueva de un mod: HabilidadesEnemigo.ejecutar() usa la que se dio de alta.
	var usadas: Array[String] = []
	var golpes: Array[float] = []
	Registro.registrar_habilidad_enemigo("测试技能", func(_duelo: Duelo, habilidad: String, golpe: float) -> void:
		usadas.append(habilidad)
		golpes.append(golpe), true, false, false)
	Datos.juego[seccion]["敌人_测试技能倍率"] = 40.0
	var banco := Banco.new(HABILIDADES_BASICAS)
	HabilidadesEnemigo.ejecutar(banco.combate.duelo, "测试技能")
	_igual(usadas, ["测试技能"] as Array[String], "se ejecuta la del mod")
	_igual(golpes, [20.0] as Array[float], "con su daño según el ataque (40 % de 50)")
	_igual(banco.leer(Idioma.ES), ["¡Slime usa【测试技能】!"] as Array[String], "y se anuncia como las del juego")
	Datos.juego[seccion].erase("敌人_测试技能倍率")


## Una unidad sin personaje ni enemigo detrás: para probar el campo.
func _unidad_suelta(movimiento: float = 10.0, alcance: float = 10.0, tamano: Vector2i = Vector2i.ONE) -> Unidad:
	var unidad := Unidad.new()
	unidad.movimiento = movimiento
	unidad.alcance = alcance
	unidad.tamano = tamano
	return unidad


func _probar_campo() -> void:
	_empezar("Campo (rejilla de 8 × 6)")
	var campo := Campo.new()
	_igual(campo.columnas, 8, "8 columnas")
	_igual(campo.filas, 6, "6 filas")
	_cierto(campo.dentro(Vector2i(0, 0)) and campo.dentro(Vector2i(7, 5)), "las esquinas están dentro")
	_cierto(not campo.dentro(Vector2i(8, 0)) and not campo.dentro(Vector2i(0, 6)) and not campo.dentro(Vector2i(-1, 2)), "lo de fuera no")

	# Distancia en pasos de 4 direcciones (|dx| + |dy|); se llega si distancia × 10 ≤ alcance.
	var centro := _unidad_suelta()
	var vecina := _unidad_suelta()
	var en_diagonal := _unidad_suelta()
	_cierto(campo.poner(centro, Vector2i(3, 2)) and campo.poner(vecina, Vector2i(4, 2)) and campo.poner(en_diagonal, Vector2i(2, 3)), "se ponen tres unidades")
	_cierto(not campo.poner(_unidad_suelta(), Vector2i(4, 2)), "en una casilla ocupada no cabe otra")
	_igual(campo.ocupante(Vector2i(4, 2)), vecina, "quién ocupa cada casilla")
	_igual(Campo.distancia(centro, vecina), 1, "la vecina, a 1")
	_igual(Campo.distancia(centro, en_diagonal), 2, "la diagonal, a 2")
	_cierto(campo.alcanza(centro, vecina), "con alcance 10 se llega a la vecina")
	_cierto(not campo.alcanza(centro, en_diagonal), "con alcance 10 no se llega en diagonal")
	centro.alcance = 20.0
	_cierto(campo.alcanza(centro, en_diagonal), "con alcance 20, sí")
	var al_alcance := 0
	for x in campo.columnas:
		for y in campo.filas:
			if Vector2i(x, y) != centro.esquina and campo.alcanza_casilla(centro, Vector2i(x, y)):
				al_alcance += 1
	_igual(al_alcance, 12, "alcance 20 = 12 casillas (4 a un paso y 8 a dos)")

	# Movimiento: 10 = 1 casilla en 4 direcciones; 20 = hasta 2, también en L, sin atravesar unidades.
	var solo := Campo.new()
	var andarin := _unidad_suelta(10.0)
	solo.poner(andarin, Vector2i(3, 2))
	_igual(solo.destinos(andarin).size(), 4, "movimiento 10: las 4 vecinas")
	andarin.movimiento = 20.0
	_igual(solo.destinos(andarin).size(), 12, "movimiento 20: 4 a un paso y 8 a dos (las de en L incluidas)")
	_cierto(solo.destinos(andarin).has(Vector2i(4, 3)), "en L: una a la derecha y otra abajo")
	_cierto(not solo.destinos(andarin).has(Vector2i(3, 2)), "quedarse quieto no es moverse")
	var en_medio := _unidad_suelta()
	solo.poner(en_medio, Vector2i(4, 2))
	var destinos := solo.destinos(andarin)
	_igual(destinos.size(), 10, "con una unidad al lado: 3 vecinas y 7 a dos pasos")
	_cierto(not destinos.has(Vector2i(4, 2)), "no se puede ir a una casilla ocupada")
	_cierto(not destinos.has(Vector2i(5, 2)), "ni pasar por encima para llegar a la de detrás")
	_cierto(destinos.has(Vector2i(4, 1)) and destinos.has(Vector2i(4, 3)), "rodeándola, en L, sí")
	var al_borde := _unidad_suelta(10.0)
	solo.poner(al_borde, Vector2i(0, 0))
	_igual(solo.destinos(al_borde).size(), 2, "en la esquina solo hay 2 vecinas")
	_cierto(solo.mover(andarin, Vector2i(4, 3)) and andarin.esquina == Vector2i(4, 3), "moverse cambia la casilla")
	_cierto(solo.ocupante(Vector2i(3, 2)) == null and solo.ocupante(Vector2i(4, 3)) == andarin, "y deja libre la de antes")
	solo.quitar(en_medio)
	_cierto(solo.ocupante(Vector2i(4, 2)) == null and en_medio.esquina == Unidad.FUERA, "quitar una unidad la saca del campo")

	# Los 2×2 (魔神, 天神): ocupan 4 casillas; la distancia es desde su casilla más cercana.
	var grande := Campo.new()
	var dios := _unidad_suelta(10.0, 10.0, Vector2i(2, 2))
	_cierto(grande.poner(dios, Vector2i(6, 2)), "un 2×2 en las dos últimas columnas")
	_igual(dios.casillas(), [Vector2i(6, 2), Vector2i(7, 2), Vector2i(6, 3), Vector2i(7, 3)] as Array[Vector2i], "sus 4 casillas")
	_igual(grande.ocupante(Vector2i(7, 3)), dios, "las 4 son suyas")
	_cierto(not grande.poner(_unidad_suelta(10.0, 10.0, Vector2i(2, 2)), Vector2i(7, 0)), "un 2×2 no cabe en la última columna")
	var pegada := _unidad_suelta()
	grande.poner(pegada, Vector2i(5, 3))
	_igual(Campo.distancia(dios, pegada), 1, "pegada a su casilla de la izquierda, a 1")
	_cierto(grande.alcanza(pegada, dios) and grande.alcanza(dios, pegada), "se alcanzan los dos")
	var lejos := _unidad_suelta()
	grande.poner(lejos, Vector2i(4, 0))
	_igual(Campo.distancia(dios, lejos), 4, "(4, 0) está a 2 + 2 de su casilla más cercana, (6, 2)")
	_igual(grande.destinos(dios).size(), 2, "un 2×2 con movimiento 10 en (6, 2): arriba y abajo (a la izquierda está la otra)")
	# Dónde puede salir cada uno.
	var vacio := Campo.new()
	_igual(vacio.esquinas_libres(_unidad_suelta(), [0]).size(), 6, "en la columna de la izquierda, 6 casillas")
	_igual(vacio.esquinas_libres(_unidad_suelta(), [6, 7]).size(), 12, "en las dos últimas columnas, 12")
	_igual(vacio.esquinas_libres(_unidad_suelta(10.0, 10.0, Vector2i(2, 2)), [6, 7]).size(), 5, "un 2×2 en las dos últimas: 5 sitios")


func _probar_unidades() -> void:
	_empezar("Unidades: velocidad, movimiento y alcance")
	# Personajes (tabla del PDF): enfriamiento = 5 s / (velocidad / 100).
	var guerrero := Unidad.de_personaje(Jugador.crear(Jugador.CLASE_GUERRERO), Guerrero.new())
	_igual(guerrero.velocidad, 100.0, "velocidad del 战士")
	_igual(guerrero.enfriamiento_completo(), 5.0, "5 / (100 / 100) = 5 s")
	_igual(guerrero.movimiento, 10.0, "el 战士 anda 1 casilla")
	_igual(guerrero.alcance, 10.0, "y pega a la de al lado")
	_cierto(guerrero.es_personaje() and guerrero.tamano == Vector2i.ONE, "un personaje ocupa una casilla")
	var tanque := Unidad.de_personaje(Jugador.crear(Jugador.CLASE_TANQUE), Tanque.new())
	_igual(tanque.enfriamiento_completo(), 5.0 / 0.9, "ejemplo del PDF: 5 / (90 / 100) = 5 / 0,9")
	_cierto(absf(tanque.enfriamiento_completo() - 5.556) < 0.001, "≈ 5,556 s («坦克的冷却是5.6秒»)")
	var asesino := Unidad.de_personaje(Jugador.crear(Jugador.CLASE_ASESINO), Asesino.new())
	_igual(asesino.enfriamiento_completo(), 5.0 / 1.2, "刺客: 5 / 1,2")
	_igual(asesino.movimiento, 20.0, "el 刺客 anda hasta 2 casillas")
	# El odio base, de la misma tabla.
	_igual(guerrero.odio_base, 100.0, "odio base del 战士: 100")
	_igual(tanque.odio_base, 150.0, "del 坦克: 150")
	_igual(asesino.odio_base, 80.0, "del 刺客: 80")

	# Enemigos: velocidad 50 × (1 + piso / 8); movimiento al azar 10 (50 %), 20 (30 %), 30 (20 %); alcance 10.
	var azar := AzarGuion.new()
	azar.guion([], [0.0])
	var piso_0 := Unidad.de_enemigo(Banco.enemigo_de_prueba(HABILIDADES_BASICAS), 0, azar)
	_igual(piso_0.velocidad, 50.0, "piso 0: velocidad 50")
	_igual(piso_0.enfriamiento_completo(), 10.0, "piso 0: 5 / 0,5 = 10 s")
	_igual(piso_0.movimiento, 10.0, "tirada 0 de 100: movimiento 10")
	_igual(piso_0.alcance, 10.0, "alcance 10")
	_cierto(not piso_0.es_personaje(), "es un enemigo")
	azar.guion([], [50.0])
	_igual(Unidad.de_enemigo(Banco.enemigo_de_prueba(HABILIDADES_BASICAS), 0, azar).movimiento, 10.0, "tirada 50: aún 10 (el tramo del 50 %)")
	azar.guion([], [50.001])
	var piso_10 := Unidad.de_enemigo(Banco.enemigo_de_prueba(HABILIDADES_BASICAS), 10, azar)
	_igual(piso_10.velocidad, 112.5, "piso 10: 50 × (1 + 10/8) = 112,5")
	_igual(piso_10.enfriamiento_completo(), 5.0 / 1.125, "piso 10: 5 / 1,125 = 4,444 s")
	_igual(piso_10.movimiento, 20.0, "tirada 50,001: movimiento 20")
	azar.guion([], [80.5])
	var piso_21 := Unidad.de_enemigo(Banco.enemigo_de_prueba(HABILIDADES_BASICAS), 21, azar)
	_igual(piso_21.velocidad, 181.25, "piso 21 (último del 第八章): 181,25")
	_igual(piso_21.movimiento, 30.0, "tirada 80,5: movimiento 30")
	_cierto(azar.sin_guion == 0 and azar.reales.is_empty(), "una tirada por enemigo (su movimiento)")
	# 魔神 y 天神 ocupan 2×2; los demás, una casilla.
	for nombre: String in ["魔神", "天神"]:
		var grande := Banco.enemigo_de_prueba(HABILIDADES_BASICAS)
		grande.nombre = nombre
		azar.guion([], [0.0])
		_igual(Unidad.de_enemigo(grande, 10, azar).tamano, Vector2i(2, 2), "%s ocupa 2×2" % nombre)
	_igual(piso_0.tamano, Vector2i.ONE, "un 史莱姆 ocupa una casilla")


## Una unidad suelta con odio base, para probar el odio sin combate.
func _con_odio(base: float, tamano: Vector2i = Vector2i.ONE) -> Unidad:
	var unidad := _unidad_suelta(10.0, 10.0, tamano)
	unidad.odio_base = base
	return unidad


func _probar_odio() -> void:
	_empezar("Odio (嘲讽值)")
	# La subida por golpes: 10 · x^1.1 (la gráfica del PDF llega a 1584,9 en x = 100).
	_igual(Odio.bono_por_golpes(0), 0.0, "sin golpes, nada")
	_igual(Odio.bono_por_golpes(1), 10.0, "10 × 1^1.1 = 10")
	_igual(Odio.bono_por_golpes(2), 10.0 * pow(2.0, 1.1), "10 × 2^1.1")
	_cierto(absf(Odio.bono_por_golpes(2) - 21.4355) < 0.001, "≈ 21,44")
	_cierto(absf(Odio.bono_por_golpes(3) - 33.4830) < 0.001, "10 × 3^1.1 ≈ 33,48 (el bono de 3 golpes, no la suma 64,9)")
	_cierto(absf(Odio.bono_por_golpes(100) - 1584.893) < 0.01, "10 × 100^1.1 ≈ 1584,9")
	# El ejemplo del PDF, equipo de 4: 狂战士 130, 荆棘盾兵 200, 刺客 80, 商人 110 → total 520.
	var equipo: Array[float] = [Odio.valor(130.0, 0, 0), Odio.valor(200.0, 0, 0), Odio.valor(80.0, 0, 0), Odio.valor(110.0, 0, 0)]
	_igual(equipo, [130.0, 200.0, 80.0, 110.0] as Array[float], "sin golpes ni distancia, el odio base")
	var probabilidades := Odio.probabilidades_de(equipo)
	_igual(probabilidades, [130.0 / 520.0, 200.0 / 520.0, 80.0 / 520.0, 110.0 / 520.0] as Array[float], "cada odio / 520")
	_igual(Odio.porcentajes_enteros(probabilidades), [25, 39, 15, 21] as Array[int], "25 %, 39 %, 15 %, 21 %, como en el PDF (suman 100)")
	_igual(Odio.porcentajes_enteros([1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0] as Array[float]), [34, 33, 33] as Array[int], "a igual resto, el punto que falta va al primero")
	# Distancia: 狂战士 a 3 casillas = 30 de distancia → 30 / 10 × 5 = 15 → 115, y el total pasa a 505.
	_igual(Odio.valor(130.0, 0, 3), 115.0, "狂战士 a 3 casillas: 130 − 15 = 115")
	_igual(Odio.valor(130.0, 0, 3) + equipo[1] + equipo[2] + equipo[3], 505.0, "el total del equipo pasa a 505")
	# El tope: 3 × base. Primero el tope y luego la distancia (T3).
	_igual(Odio.valor(100.0, 15, 0), 100.0 + 10.0 * pow(15.0, 1.1), "战士 con 15 golpes: 100 + 196,7, aún por debajo del tope")
	_igual(Odio.valor(100.0, 16, 0), 300.0, "con 16 (100 + 211,1): el tope, 3 × 100 = 300")
	_igual(Odio.valor(100.0, 16, 3), 285.0, "y a 3 casillas: min(311,1, 300) − 15 = 285")
	# El mínimo: el 50 % del odio base (T3).
	_igual(Odio.valor(100.0, 0, 10), 50.0, "战士 a 10 casillas: 100 − 50 = 50, justo el mínimo")
	_igual(Odio.valor(100.0, 0, 11), 50.0, "a 11: sería 45, pero no baja de 50")
	_igual(Odio.valor(80.0, 0, 9), 40.0, "刺客 a 9 casillas: sería 35 → 40")
	_igual(Odio.valor(80.0, 0, 12), 40.0, "刺客 a 12 (lo más lejos en 8 × 6): 40")
	_igual(Odio.valor(100.0, 1, 11), 55.0, "con un golpe, a 11 casillas: 110 − 55 = 55")

	# En el campo: casillas en 4 direcciones (|dx| + |dy|), desde la más cercana de un 2×2 (T2).
	var campo := Campo.new()
	var guerrero := _con_odio(100.0)
	var asesino := _con_odio(80.0)
	var slime := _con_odio(0.0)
	var diagonal := _con_odio(0.0)
	var dios := _con_odio(0.0, Vector2i(2, 2))
	campo.poner(guerrero, Vector2i(0, 2))
	campo.poner(asesino, Vector2i(0, 0))
	campo.poner(slime, Vector2i(3, 2))
	campo.poner(diagonal, Vector2i(1, 3))
	campo.poner(dios, Vector2i(6, 2))
	var odio := Odio.new()
	_igual(odio.odio(guerrero, slime), 85.0, "战士 a 3 casillas en línea: 100 − 15")
	_igual(odio.odio(asesino, slime), 55.0, "刺客 a 3 + 2 = 5 casillas: 80 − 25")
	_igual(odio.odio(guerrero, diagonal), 90.0, "la diagonal vecina son 2 casillas: 100 − 10")
	_igual(odio.odio(guerrero, dios), 70.0, "un 2×2 en (6, 2), desde su casilla más cercana: 6 casillas, 100 − 30")
	# Los golpes seguidos: el bono es el de los de ahora y baja 1 cada 7,5 s (T1).
	odio.registrar_golpe(guerrero, slime)
	_igual(odio.golpes_seguidos(guerrero, slime), 1, "un golpe")
	_igual(odio.odio(guerrero, slime), 95.0, "100 + 10 − 15")
	odio.registrar_golpe(guerrero, slime)
	odio.registrar_golpe(guerrero, slime)
	_igual(odio.odio(guerrero, slime), 100.0 + 10.0 * pow(3.0, 1.1) - 15.0, "con 3 golpes: 100 + 33,5 − 15")
	_igual(odio.golpes_seguidos(asesino, slime), 0, "los golpes son de cada pareja: el 刺客 no lleva ninguno")
	_igual(odio.golpes_seguidos(guerrero, diagonal), 0, "ni el 战士 a otro enemigo")
	_igual(odio.odio(asesino, slime), 55.0, "el odio del 刺客 no cambia")
	for i in 149:
		odio.avanzar(0.05)
	_igual(odio.golpes_seguidos(guerrero, slime), 3, "a los 7,45 s siguen los 3")
	odio.avanzar(0.05)
	_igual(odio.golpes_seguidos(guerrero, slime), 2, "a los 7,5 s baja a 2")
	_igual(odio.odio(guerrero, slime), 100.0 + 10.0 * pow(2.0, 1.1) - 15.0, "y el bono, al de 2 golpes (21,4)")
	odio.avanzar(5.0)
	odio.registrar_golpe(guerrero, slime)
	_igual(odio.golpes_seguidos(guerrero, slime), 3, "un golpe nuevo suma 1")
	_igual(odio.segundos_para_bajar(guerrero, slime), 7.5, "y vuelve a empezar la cuenta de los 7,5 s")
	odio.avanzar(7.4)
	_igual(odio.golpes_seguidos(guerrero, slime), 3, "a los 7,4 s del golpe, siguen los 3")
	odio.avanzar(0.1)
	_igual(odio.golpes_seguidos(guerrero, slime), 2, "a los 7,5 s, 2")
	odio.avanzar(15.0)
	_igual(odio.golpes_seguidos(guerrero, slime), 0, "15 s más, de una vez: 0 (uno cada 7,5 s)")
	_igual(odio.odio(guerrero, slime), 85.0, "sin golpes, el odio de antes")
	_igual(odio.segundos_para_bajar(guerrero, slime), 0.0, "y ya no cuenta nada")
	odio.avanzar(30.0)
	_igual(odio.golpes_seguidos(guerrero, slime), 0, "no baja de 0")

	# El sorteo: los odios son los pesos (una tirada entre 0 y su suma).
	var candidatos: Array[Unidad] = [guerrero, asesino]
	_igual(odio.probabilidades(slime, candidatos), [85.0 / 140.0, 55.0 / 140.0] as Array[float], "85 y 55 de 140")
	var azar := AzarGuion.new()
	azar.guion([], [85.0, 85.001])
	_igual(odio.elegir(slime, candidatos, azar), guerrero, "tirada 85 de 140: el 战士 (de 0 a 85)")
	_igual(odio.elegir(slime, candidatos, azar), asesino, "tirada 85,001: el 刺客 (de 85 a 140)")
	_igual(odio.elegir(slime, [guerrero] as Array[Unidad], azar), guerrero, "con uno solo, ese")
	_cierto(azar.sin_guion == 0 and azar.reales.is_empty(), "y sin tirar el dado")
	_igual(odio.elegir(slime, [] as Array[Unidad], azar), null, "sin nadie, nadie")
	var sin_odio_1 := _con_odio(0.0)
	var sin_odio_2 := _con_odio(0.0)
	campo.poner(sin_odio_1, Vector2i(2, 0))
	campo.poner(sin_odio_2, Vector2i(2, 5))
	_igual(odio.probabilidades(slime, [sin_odio_1, sin_odio_2] as Array[Unidad]), [0.5, 0.5] as Array[float], "con odio base 0 (una clase sin su fila en 角色), a partes iguales")
	# Lo de una unidad caída se olvida.
	odio.registrar_golpe(asesino, slime)
	odio.quitar(slime)
	_igual(odio.golpes_seguidos(asesino, slime), 0, "los golpes a un enemigo caído se olvidan")


# ---------------------------------------------------------------------------------------------
# Combate en tiempo real (ATB): el bucle, la IA, los encuentros y combates enteros
# ---------------------------------------------------------------------------------------------

## Un combate en tiempo real de prueba: un 战士 de nivel 0 (u otra clase, con `clase_zh`) contra enemigos
## de stats fijos (Banco.enemigo_de_prueba: 200 de vida, 50 de ataque, defensa y precisión, IA de nivel
## 1), cada uno en la casilla que se le diga, con movimiento 10 y del piso 0 (tardan 10 s en actuar). Con
## `companeros`, el equipo lleva además otros personajes de nivel 0 en esas casillas (fuera de la columna
## de la izquierda se ponen a mano, para probar): 战士, o las clases de `clases_companeros`.
class BancoATB extends RefCounted:
	var azar := AzarGuion.new()
	var combate: CombateATB
	var jugador: Jugador
	## El primer personaje (un 战士 si no se pidió otra clase).
	var guerrero: Unidad
	var clase: Guerrero  ## null si el primero es de otra clase
	## El equipo: el 战士 de siempre y, detrás, los compañeros, en el orden pedido.
	var personajes: Array[Unidad] = []
	var enemigos: Array[Unidad] = []
	var mensajes: Array[Dictionary] = []
	## De quién habla cada línea de `mensajes` (el personaje que da CombateATB.mensaje, o null).
	var de_quien: Array[Unidad] = []
	var eventos: Array[String] = []
	## [unidad, acción, objetivo] o [unidad, acción, objetivo, quién]: cuando cae esa unidad, el 战士 (o
	## `quién`) recibe esa orden en el acto (una vez). Lo que vea entonces queda en `al_ordenar`.
	var orden_al_caer: Array = []
	## Lo que se vio al dar la orden de `orden_al_caer`: el ataque de equipo de quien la recibe.
	var al_ordenar: Dictionary = {}
	## Los avisos de depuración (CombateATB.depuracion), aparte del registro, y de quién es cada uno.
	var depuraciones: Array[Dictionary] = []
	var depuraciones_de: Array[Unidad] = []
	## Cada aviso de vida de un personaje: [unidad, vida, si estaba en el campo, su enfriamiento] (lo que ve quien se entera).
	var vidas: Array = []

	func _init(habilidades: Array, esquinas: Array[Vector2i], esquina_guerrero: Vector2i = Vector2i(0, 2), empezar_ya: bool = true,
			companeros: Array[Vector2i] = [], clase_zh: String = Jugador.CLASE_GUERRERO, clases_companeros: Array[String] = []) -> void:
		combate = CombateATB.new(azar)
		# Con métodos y no con lambdas: una lambda que usa los miembros del banco lo guardaría dentro de
		# las señales de su propio combate, y no se liberaría nunca.
		combate.mensaje.connect(_al_mensaje)
		combate.depuracion.connect(_al_depurar)
		combate.cuenta_atras_cambiada.connect(_al_contar)
		combate.batalla_empezada.connect(_al_empezar)
		combate.unidad_lista.connect(_al_estar_lista)
		combate.unidad_caida.connect(_al_caer)
		combate.unidad_revivida.connect(_al_revivir)
		combate.combate_terminado.connect(_al_terminar)
		combate.monedas_cambiadas.connect(_al_cambiar_monedas)
		combate.vida_cambiada.connect(_al_cambiar_vida)
		jugador = Jugador.crear(clase_zh)
		guerrero = combate.anadir_personaje(jugador)
		clase = guerrero.clase as Guerrero
		personajes.append(guerrero)
		for i in companeros.size():
			var de_clase := clases_companeros[i] if i < clases_companeros.size() else Jugador.CLASE_GUERRERO
			personajes.append(combate.anadir_personaje(Jugador.crear(de_clase)))
		for i in esquinas.size():
			var de_este: Array[String] = []
			de_este.assign(habilidades[i])
			azar.guion([], [0.0])  # su movimiento: 10
			enemigos.append(combate.anadir_enemigo(Banco.enemigo_de_prueba(de_este), 0, esquinas[i]))
		combate.colocar(guerrero, esquina_guerrero)
		for i in companeros.size():
			if not combate.colocar(personajes[i + 1], companeros[i]):
				combate.campo.poner(personajes[i + 1], companeros[i])
		if empezar_ya:
			arrancar()
		mensajes.clear()
		de_quien.clear()
		eventos.clear()

	## Empieza la batalla: la cuenta atrás de 3 s, de una vez.
	func arrancar() -> void:
		combate.empezar()
		combate.avanzar(Datos.num_atb(Datos.A_TIEMPO, "开场倒计时"))

	func _al_mensaje(texto: Dictionary, personaje: Unidad) -> void:
		mensajes.append(texto)
		de_quien.append(personaje)

	func _al_depurar(texto: Dictionary, personaje: Unidad) -> void:
		depuraciones.append(texto)
		depuraciones_de.append(personaje)

	## Los avisos de depuración que hay ahora, en un idioma (y se olvidan).
	func leer_depuracion(codigo: String) -> Array[String]:
		var textos: Array[String] = []
		for texto in depuraciones:
			textos.append(texto[codigo])
		depuraciones.clear()
		depuraciones_de.clear()
		return textos

	func _al_contar(segundos: int) -> void:
		eventos.append("cuenta %d" % segundos)

	func _al_empezar() -> void:
		eventos.append("batalla")

	func _al_estar_lista(unidad: Unidad) -> void:
		eventos.append("lista %s %.2f" % [unidad.nombre_original(), combate.tiempo])

	func _al_caer(unidad: Unidad) -> void:
		eventos.append("cae " + unidad.nombre_original())
		if not orden_al_caer.is_empty() and orden_al_caer[0] == unidad:
			var orden := orden_al_caer
			orden_al_caer = []
			var quien: Unidad = orden[3] if orden.size() > 3 else guerrero
			al_ordenar = {"ataque_de_equipo": quien.clase.ataque_de_equipo}
			combate.ordenar(quien, orden[1], orden[2])

	func _al_terminar(victoria: bool) -> void:
		eventos.append("fin " + ("victoria" if victoria else "derrota"))

	func _al_cambiar_monedas(monedas: int) -> void:
		eventos.append("monedas %d" % monedas)

	func _al_revivir(unidad: Unidad) -> void:
		eventos.append("revive " + unidad.nombre_original())

	func _al_cambiar_vida(unidad: Unidad, vida: float, _vida_max: float) -> void:
		if unidad.es_personaje():
			vidas.append([unidad, vida, unidad.esta_en_el_campo(), unidad.enfriamiento])

	## Deja pasar `segundos` de juego (con el multiplicador a 1).
	func esperar(segundos: float) -> void:
		combate.multiplicador = 1.0
		combate.avanzar(segundos)

	func leer(codigo: String) -> Array[String]:
		var textos: Array[String] = []
		for mensaje in mensajes:
			textos.append(mensaje[codigo])
		mensajes.clear()
		de_quien.clear()
		return textos

	## De quién son las líneas que hay ahora, por su posición en `personajes` (−1 = de nadie).
	func quienes() -> Array[int]:
		var posiciones: Array[int] = []
		for personaje in de_quien:
			posiciones.append(personajes.find(personaje) if personaje != null else -1)
		return posiciones

	func sin_tiradas_pendientes() -> bool:
		return azar.sin_guion == 0 and azar.enteros.is_empty() and azar.reales.is_empty()


func _probar_combate_atb() -> void:
	_empezar("Tiempo real: colocación, cuenta atrás y enfriamientos")
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false)
	var c := b.combate
	var slime := b.enemigos[0]
	_igual(c.fase, CombateATB.Fase.COLOCACION, "se empieza colocando")
	_igual(slime.esquina, Vector2i(1, 2), "el enemigo, donde se le puso")
	_igual(c.casillas_de_colocacion(b.guerrero).size(), 6, "el personaje va en la columna de la izquierda (6 casillas)")
	_cierto(not c.colocar(b.guerrero, Vector2i(1, 0)), "fuera de la columna de la izquierda, no")
	_cierto(c.colocar(b.guerrero, Vector2i(0, 5)) and c.colocar(b.guerrero, Vector2i(0, 2)), "antes de empezar se puede cambiar de casilla")
	_cierto(not c.ordenar(b.guerrero, Duelo.Accion.BASICO, slime), "antes de empezar no hay órdenes")
	_cierto(c.empezar(), "empieza la cuenta atrás")
	_igual(c.fase, CombateATB.Fase.CUENTA_ATRAS, "cuenta atrás")
	# La cuenta atrás es en tiempo real: el multiplicador no la acorta.
	c.multiplicador = 3.0
	c.avanzar(2.9)
	_igual(c.fase, CombateATB.Fase.CUENTA_ATRAS, "a ×3, a los 2,9 s sigue la cuenta atrás")
	_igual(b.eventos, ["cuenta 3", "cuenta 2", "cuenta 1"] as Array[String], "3, 2, 1")
	c.avanzar(0.1)
	_igual(c.fase, CombateATB.Fase.EN_CURSO, "a los 3 s empieza la batalla")
	_igual(b.eventos.back(), "batalla", "aviso de que empieza")
	_igual(b.leer(Idioma.ES), ["¡Empieza el combate!"] as Array[String], "y en el registro")
	# Todos empiezan con el enfriamiento lleno: el 战士, 5 s; el enemigo del piso 0, 10 s.
	_igual(b.guerrero.enfriamiento, 5.0, "el 战士 empieza con 5 s de enfriamiento")
	_igual(slime.enfriamiento, 10.0, "el enemigo del piso 0, con 10 s")
	_cierto(not c.ordenar(b.guerrero, Duelo.Accion.BASICO, slime), "nadie actúa antes de su primer enfriamiento")
	# A ×2, el tiempo de juego corre al doble: 2,5 s reales son los 5 s del 战士.
	c.multiplicador = 2.0
	c.avanzar(2.45)
	_cierto(not b.guerrero.lista(), "a ×2, 2,45 s reales (4,9 de juego): aún no")
	c.avanzar(0.05)
	_cierto(b.guerrero.lista(), "a ×2, 2,5 s reales (5 de juego): listo")
	_igual(c.tiempo, 5.0, "el reloj de juego va por los 5 s")
	_igual(b.eventos.back(), "lista 战士 5.00", "aviso de que está listo")
	# La habilidad 2 sin capas no se usa: ni aviso ni enfriamiento.
	_cierto(not c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_2, slime), "sin capas, la habilidad 2 no se usa")
	_cierto(b.guerrero.lista() and b.leer(Idioma.ES).is_empty(), "y sigue listo, sin aviso")
	# El básico contra el de al lado: el mismo golpe que por turnos (60 × 50 % × 0,75 = 22,5).
	b.azar.guion([1], [50.0])
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.BASICO, slime), "el básico se usa")
	_igual(slime.enemigo.vida, 177.5, "daño del básico")
	_igual(b.jugador.energia, 25.0, "da su energía")
	_igual(b.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "¡Le haces 22 de daño a Slime!"] as Array[String], "registro del básico")
	_igual(b.guerrero.enfriamiento, 5.0, "tras actuar, otros 5 s")
	_cierto(not c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1), "en enfriamiento no hay órdenes")
	# A ×0,5 va a la mitad. El enemigo actúa a los 10 s de juego: IA de nivel 1, golpe normal
	# (tirada 0); acierta (1) sin crítico (99): 15 × lo que deja la defensa del 战士.
	c.multiplicador = 0.5
	c.avanzar(9.9)
	_cierto(slime.enfriamiento > 0.0 and b.jugador.vida == 100.0, "a los 9,95 s de juego no ha actuado")
	b.azar.guion([1], [0.0, 99.0])
	c.avanzar(0.1)
	_igual(c.tiempo, 10.0, "10 s de juego")
	_igual(b.jugador.vida, 100.0 - 15.0 * RESTO_GUERRERO, "a los 10 s, el enemigo pega")
	_igual(slime.enfriamiento, 10.0, "y vuelve a empezar su enfriamiento")
	_igual(b.leer(Idioma.ES), ["¡Slime usa【Golpe】!", "¡Recibes 12 de daño!"] as Array[String], "registro del golpe del enemigo")
	_cierto(b.guerrero.lista(), "el 战士 vuelve a estar listo (5 + 5)")
	# Lo que es sobre sí mismo sale en el acto, sin elegir enemigo.
	_cierto(not c.necesita_objetivo(b.guerrero, Duelo.Accion.HABILIDAD_1), "la habilidad 1 es sobre sí mismo")
	_cierto(c.necesita_objetivo(b.guerrero, Duelo.Accion.BASICO) and c.necesita_objetivo(b.guerrero, Duelo.Accion.HABILIDAD_2), "el básico y la habilidad 2, contra un enemigo")
	_cierto(not c.necesita_objetivo(b.guerrero, Duelo.Accion.DEFINITIVA), "la definitiva, sobre sí mismo")
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1), "la habilidad 1 se usa")
	_igual(b.clase.capas, 1, "una capa")
	_cierto(b.sin_tiradas_pendientes(), "colocación y enfriamientos: las tiradas justas")


func _probar_movimiento_atb() -> void:
	_empezar("Tiempo real: moverse y acercarse")
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(5, 2)] as Array[Vector2i])
	var c := b.combate
	var slime := b.enemigos[0]
	b.esperar(5.0)
	_cierto(not c.ordenar(b.guerrero, Duelo.Accion.BASICO, slime), "a un enemigo que no está a su alcance no se le pega")
	_cierto(b.guerrero.lista() and b.sin_tiradas_pendientes(), "y no gasta nada (ni tira dados)")
	_igual(c.objetivos_al_alcance(b.guerrero), [] as Array[Unidad], "no tiene a nadie al alcance")
	_igual(c.destinos(b.guerrero).size(), 3, "desde (0, 2) con movimiento 10: derecha, arriba y abajo")
	_cierto(not c.mover_personaje(b.guerrero, Vector2i(2, 2)), "dos casillas no (movimiento 10)")
	_cierto(c.mover_personaje(b.guerrero, Vector2i(1, 2)), "una, sí")
	_igual(b.guerrero.esquina, Vector2i(1, 2), "está en (1, 2)")
	_igual(b.guerrero.enfriamiento, 5.0, "moverse gasta la acción")
	_igual(b.leer(Idioma.ES), ["Vas a la columna 2, fila 3."] as Array[String], "registro del movimiento")
	# A los 10 s el enemigo (golpe normal) no llega: se acerca por el camino más corto hacia una
	# casilla vecina del 战士; solo tira el dado de su decisión.
	b.azar.guion([], [0.0])
	b.esperar(5.0)
	_igual(slime.esquina, Vector2i(4, 2), "se acerca una casilla: de (5, 2) a (4, 2)")
	_igual(slime.enfriamiento, 10.0, "moverse le gasta la acción")
	_igual(b.leer(Idioma.ES), ["Slime va a la columna 5, fila 3."] as Array[String], "registro del movimiento del enemigo")
	_cierto(b.sin_tiradas_pendientes(), "solo la tirada de su decisión")
	# Con movimiento 30 anda hasta 3 casillas, pero se para en cuanto llega.
	slime.movimiento = 30.0
	slime.enfriamiento = 0.05
	b.azar.guion([], [0.0])
	b.esperar(0.05)
	_igual(slime.esquina, Vector2i(2, 2), "de (4, 2) a (2, 2): justo al lado del 战士 (2 casillas, no 3)")
	_cierto(b.sin_tiradas_pendientes(), "otra vez, solo su decisión")


func _probar_espera_atb() -> void:
	_empezar("Tiempo real: esperar sin gastar el enfriamiento")
	# El 战士 en la esquina (0, 0) con dos enemigos pegados, en (1, 0) y (0, 1); el tercero, en (2, 0),
	# no tiene ninguna casilla libre al lado del 战士 ni ninguna que lo acerque: espera.
	var b := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS, HABILIDADES_BASICAS],
			[Vector2i(1, 0), Vector2i(0, 1), Vector2i(2, 0)] as Array[Vector2i], Vector2i(0, 0))
	var tercero := b.enemigos[2]
	# A los 10 s actúan los tres, por orden: los dos de al lado pegan (y fallan) y el tercero espera.
	b.azar.guion([100, 100], [0.0, 0.0, 0.0])
	b.esperar(10.0)
	_igual(b.jugador.vida, 100.0, "los dos de al lado fallan")
	_igual(tercero.esquina, Vector2i(2, 0), "el tercero no se mueve")
	_igual(tercero.enfriamiento, 0.0, "ni gasta su enfriamiento: sigue listo")
	_igual(tercero.jugada_pendiente, Enemigo.Casilla.GOLPE, "y se guarda lo que decidió")
	_cierto(b.sin_tiradas_pendientes(), "una decisión por enemigo")
	b.esperar(1.0)
	_cierto(b.sin_tiradas_pendientes(), "mientras espera no vuelve a pensar (ni a tirar dados)")
	# Se abre un hueco al lado del 战士: el tercero va hacia él, con lo que ya había decidido.
	b.combate.campo.mover(b.enemigos[1], Vector2i(0, 4))
	b.esperar(0.05)
	_igual(tercero.esquina, Vector2i(2, 1), "en cuanto puede, se acerca: (2, 0) → (2, 1) camino de (0, 1)")
	_igual(tercero.enfriamiento, 10.0, "y entonces sí gasta la acción")
	_igual(tercero.jugada_pendiente, Unidad.SIN_JUGADA, "ya no tiene nada pendiente")
	_cierto(b.sin_tiradas_pendientes(), "sin tiradas nuevas")


func _probar_equipo_atb() -> void:
	_empezar("Tiempo real: el equipo (hasta 4), su colocación y el líder")
	var azar := AzarGuion.new()
	var c := CombateATB.new(azar)
	var unidades: Array[Unidad] = []
	for i in 4:
		unidades.append(c.anadir_personaje(Jugador.crear(Jugador.CLASE_GUERRERO)))
	_igual(c.personajes.size(), 4, "caben 4 personajes")
	_cierto(c.anadir_personaje(Jugador.crear(Jugador.CLASE_GUERRERO)) == null and c.personajes.size() == 4, "un 5.º no (avisa: es un error de uso)")
	var otro := CombateATB.new(AzarGuion.new())
	var repetido := Jugador.crear(Jugador.CLASE_GUERRERO)
	otro.anadir_personaje(repetido)
	_cierto(otro.anadir_personaje(repetido) == null and otro.personajes.size() == 1, "el mismo personaje dos veces, tampoco (avisa)")
	azar.guion([], [0.0])
	c.anadir_enemigo(Banco.enemigo_de_prueba(HABILIDADES_BASICAS), 0, Vector2i(7, 2))
	# Todos en la columna de la izquierda, cada uno en su casilla.
	_igual(c.casillas_de_colocacion(unidades[0]).size(), 6, "las 6 casillas de la columna de la izquierda")
	_cierto(c.colocar(unidades[0], Vector2i(0, 0)) and c.colocar(unidades[1], Vector2i(0, 1)), "se colocan dos")
	_cierto(not c.colocar(unidades[2], Vector2i(0, 1)), "no en la casilla de otro")
	_cierto(not c.colocar(unidades[2], Vector2i(1, 3)), "ni fuera de la columna de la izquierda")
	_igual(c.casillas_de_colocacion(unidades[2]).size(), 4, "quedan 4 libres")
	_cierto(c.colocar(unidades[2], Vector2i(0, 3)), "el tercero")
	_cierto(not c.empezar(), "sin colocar a todos no se empieza")
	_cierto(c.colocar(unidades[3], Vector2i(0, 5)) and c.colocar(unidades[0], Vector2i(0, 4)), "el cuarto; y el primero se cambia a otra libre")
	# El líder: antes de empezar, uno de los suyos (o ninguno).
	_cierto(c.lider == null, "de entrada, sin líder")
	_cierto(c.elegir_lider(unidades[1]) and c.lider == unidades[1], "se elige el líder")
	_cierto(not c.elegir_lider(otro.personajes[0]) and c.lider == unidades[1], "no uno de otro combate")
	_cierto(c.elegir_lider(null) and c.lider == null, "se puede quitar")
	c.elegir_lider(unidades[2])
	_cierto(c.empezar(), "con los 4 colocados, empieza")
	_cierto(not c.elegir_lider(unidades[0]) and c.lider == unidades[2], "empezado, el líder ya no se cambia")
	_igual(unidades[0].esquina, Vector2i(0, 4), "cada uno en su casilla")
	_cierto(azar.sin_guion == 0 and azar.reales.is_empty(), "colocar no tira dados")


func _probar_objetivo_atb() -> void:
	_empezar("Tiempo real: a quién va cada enemigo (odio)")
	# El 战士 en (0, 2), al lado del slime (1, 2); su compañero en (0, 4), a 1 + 2 = 3 casillas.
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), true, [Vector2i(0, 4)] as Array[Vector2i])
	var c := b.combate
	var slime := b.enemigos[0]
	var companero := b.personajes[1]
	_igual(c.odio_de(b.guerrero, slime), 95.0, "odio del 战士 para el slime: 100 − 5")
	_igual(c.odio_de(companero, slime), 85.0, "y el del compañero: 100 − 15")
	_igual(c.probabilidades_de_objetivo(slime), [95.0 / 180.0, 85.0 / 180.0] as Array[float], "probabilidades: 95 y 85 de 180")
	_cierto(c.objetivo_de(slime) == null, "antes de actuar no va a por nadie")
	# A los 5 s el 战士 le acierta (1, crítico 50): un golpe seguido, +10 de odio.
	b.esperar(5.0)
	b.azar.guion([1], [50.0])
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.BASICO, slime), "el 战士 pega")
	_igual(c.odio.golpes_seguidos(b.guerrero, slime), 1, "un golpe que acierta cuenta")
	_igual(c.odio_de(b.guerrero, slime), 105.0, "100 + 10 − 5")
	_igual(b.quienes(), [0, 0] as Array[int], "sus líneas dicen que son del 战士")
	b.leer(Idioma.ES)
	# A los 10 s el slime sortea (105 y 85, de 190): tirada 100, el 战士; golpe normal (0); falla (100).
	b.azar.guion([100], [100.0, 0.0])
	b.esperar(5.0)
	_igual(slime.objetivo, b.guerrero, "tirada 100 de 190: el 战士 (de 0 a 105)")
	_igual(c.objetivo_de(slime), b.guerrero, "va a por él")
	_igual(b.quienes(), [0, 0] as Array[int], "lo que le hace el slime sale con el 战士")
	b.leer(Idioma.ES)
	# El 战士 falla (100): un golpe que falla no cuenta.
	b.azar.guion([100], [])
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.BASICO, slime), "el 战士 vuelve a pegar")
	_igual(c.odio.golpes_seguidos(b.guerrero, slime), 1, "falla: sigue con 1 golpe")
	b.leer(Idioma.ES)
	# El golpe del segundo 5 baja a los 12,5 s.
	b.esperar(2.45)
	_igual(c.odio.golpes_seguidos(b.guerrero, slime), 1, "a los 12,45 s, aún 1")
	b.esperar(0.05)
	_igual(c.odio.golpes_seguidos(b.guerrero, slime), 0, "a los 12,5 s (7,5 s tras el golpe), 0")
	_igual(c.odio_de(b.guerrero, slime), 95.0, "y vuelve a 95")
	# A los 20 s vuelve a sortear (cada vez que actúa): tirada 95,001 de 180, el compañero. Golpe normal
	# (0), pero no le llega: se acerca por el camino más corto, de (1, 2) a (1, 3), camino de (0, 3).
	b.azar.guion([], [95.001, 0.0])
	b.esperar(7.5)
	_igual(slime.objetivo, companero, "ahora va a por el compañero")
	_igual(slime.esquina, Vector2i(1, 3), "y se acerca a él")
	_igual(b.quienes(), [-1] as Array[int], "su movimiento no es de ningún personaje")
	_cierto(b.sin_tiradas_pendientes(), "una tirada para el sorteo cada vez que actúa, y las de siempre")

	# Si espera (no puede ni moverse ni pegar) se queda con su objetivo y lo decidido; si su objetivo cae,
	# sortea y decide otra vez. El 战士 en (0, 0) con dos enemigos pegados; el tercero, en (2, 0), no tiene
	# sitio; el compañero, en (0, 5).
	var e := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS, HABILIDADES_BASICAS],
			[Vector2i(1, 0), Vector2i(0, 1), Vector2i(2, 0)] as Array[Vector2i], Vector2i(0, 0), true, [Vector2i(0, 5)] as Array[Vector2i])
	var tercero := e.enemigos[2]
	var lejano := e.personajes[1]
	# A los 10 s: cada uno sortea (tirada 0: el 战士, el de más odio de los dos, primero) y decide el golpe
	# normal (0); los de al lado fallan (100, 100) y el tercero espera.
	e.azar.guion([100, 100], [0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	e.esperar(10.0)
	_igual(tercero.objetivo, e.guerrero, "el tercero va a por el 战士")
	_cierto(tercero.lista() and tercero.jugada_pendiente == Enemigo.Casilla.GOLPE, "espera con lo que decidió")
	_cierto(e.sin_tiradas_pendientes(), "un sorteo y una decisión por enemigo")
	e.esperar(1.0)
	_cierto(e.sin_tiradas_pendientes() and tercero.objetivo == e.guerrero, "mientras espera no vuelve a sortear ni a pensar")
	# A los 20 s el primero tumba al 战士 (sorteo 0, golpe 0, acierta 1, sin crítico 99). Al segundo ya solo
	# le queda el compañero: no sortea; decide (0) y se acerca. El tercero: su objetivo ha caído; con uno
	# solo no sortea; decide otra vez (0) y va hacia el compañero.
	e.jugador.vida = 1.0
	e.azar.guion([1], [0.0, 0.0, 99.0, 0.0, 0.0])
	e.esperar(9.0)
	_cierto(not e.guerrero.viva() and e.combate.fase == CombateATB.Fase.EN_CURSO, "el 战士 cae y el combate sigue")
	_igual(e.enemigos[1].objetivo, lejano, "el segundo va a por el compañero")
	_igual(e.enemigos[1].esquina, Vector2i(0, 2), "y se acerca: (0, 1) → (0, 2)")
	_igual(tercero.objetivo, lejano, "el tercero, también")
	_cierto(tercero.esquina != Vector2i(2, 0) and tercero.jugada_pendiente == Unidad.SIN_JUGADA and not tercero.lista(), "y se pone en marcha (gasta su acción)")
	_cierto(e.sin_tiradas_pendientes(), "con un solo personaje en pie no se tira el dado del sorteo")


func _probar_caidas_en_equipo_atb() -> void:
	_empezar("Tiempo real: con equipo, el combate sigue cuando cae uno")
	# El 战士 en (0, 2), al lado del slime (1, 2); su compañero, en (0, 5).
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), true, [Vector2i(0, 5)] as Array[Vector2i])
	var slime := b.enemigos[0]
	var companero := b.personajes[1]
	b.jugador.vida = 1.0
	# A los 10 s el slime sortea: el 战士 (95) o el compañero (a 4 casillas: 80), de 175. Tirada 95: el
	# 战士; golpe normal (0); acierta (1) sin crítico (99): cae.
	b.azar.guion([1], [95.0, 0.0, 99.0])
	b.esperar(10.0)
	_cierto(not b.guerrero.viva() and not b.guerrero.esta_en_el_campo(), "el 战士 cae y sale del campo")
	_igual(b.combate.fase, CombateATB.Fase.EN_CURSO, "el combate sigue: queda su compañero")
	_igual(b.quienes(), [0, 0, 0] as Array[int], "las tres líneas son del 战士")
	_igual(b.leer(Idioma.ES), ["¡Slime usa【Golpe】!", "¡Recibes 12 de daño!", "Has caído..."] as Array[String], "y la última, «Has caído...»")
	_cierto(b.eventos.has("cae 战士") and not b.eventos.has("fin derrota"), "aviso de la caída, sin fin del combate")
	_cierto(b.combate.objetivo_de(slime) == null, "el slime ya no va a por nadie: su objetivo ha caído")
	_cierto(b.combate.puede_actuar(companero) and not b.combate.puede_actuar(b.guerrero), "el compañero sigue mandando; el caído, no")
	# A los 20 s solo queda el compañero: no se sortea. Golpe normal (0), no le llega: va hacia él por el
	# camino más corto, que pasa por donde estaba el 战士: (1, 2) → (0, 2).
	b.azar.guion([], [0.0])
	b.esperar(10.0)
	_igual(slime.objetivo, companero, "va a por el compañero")
	_igual(slime.esquina, Vector2i(0, 2), "y se mete en la casilla que dejó el 战士")
	_cierto(b.sin_tiradas_pendientes(), "solo la tirada de su decisión")
	# Cuando cae el último, se pierde.
	companero.jugador.vida = 1.0
	b.combate.campo.mover(slime, Vector2i(0, 4))
	b.azar.guion([1], [0.0, 99.0])
	b.esperar(10.0)
	_igual(b.combate.fase, CombateATB.Fase.TERMINADO, "al caer el último, se acaba")
	_cierto(not b.combate.victoria and b.eventos.has("fin derrota"), "con derrota")
	_igual(b.leer(Idioma.ES).back(), "Has caído...", "«Has caído...» del último")
	_cierto(b.sin_tiradas_pendientes(), "las tiradas justas")


func _probar_lider_atb() -> void:
	_empezar("Tiempo real: el efecto de líder del 战士")
	# Los ganchos: cada compañero recibe el 50 % de lo que le dan a él sus capas, en puntos.
	var g := Guerrero.new()
	var j := Jugador.crear(Jugador.CLASE_GUERRERO)
	_igual(g.ataque_para_companeros(j), 0.0, "sin capas, nada")
	g.capas = 3
	_igual(g.ataque_para_companeros(j), 9.0, "3 capas a nivel 0 (6 de ataque cada una): 18 × 50 % = 9")
	_igual(g.defensa_para_companeros(j), 6.75, "y de defensa (4,5 cada una): 13,5 × 50 % = 6,75")
	j.pasiva_1_desbloqueada = true
	j.pasiva_2_desbloqueada = true
	j.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	j.poner_nivel(Jugador.Ranura.PASIVA_2, 1)
	_igual(g.ataque_para_companeros(j), 13.5, "con la pasiva 1 a nivel 1 (×1,5): 3 × 9 × 50 %")
	_igual(g.defensa_para_companeros(j), 10.125, "con la pasiva 2 a nivel 1 (×1,5): 3 × 6,75 × 50 %")
	g.bono_definitiva = 5.0
	_igual(g.ataque_para_companeros(j), 24.75, "con los 5 puntos de la definitiva: 3 × (6 + 5) × 1,5 × 50 % = 24,75")
	var pre := Jugador.crear(Jugador.CLASE_GUERRERO)
	pre.pre_avanzada_desbloqueada = true
	pre.actualizar_stats_finales()
	g.bono_definitiva = 0.0
	_igual(g.ataque_para_companeros(pre), 3.0 * 78.0 * 0.1 * 0.5, "la pre-avanzada no se comparte (+30 % de su base, 60 → 78), pero sus capas valen más: 3 × 7,8 × 50 %")
	_igual(ClaseJugador.new().ataque_para_companeros(j), 0.0, "una clase sin efecto de líder no da nada")

	# En combate. El líder en (0, 2), al lado del slime (1, 2); un compañero también al lado, en (1, 3), y
	# otro lejos, en (0, 5). El slime no se mueve: sus sorteos, a mano.
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(1, 3), Vector2i(0, 5)] as Array[Vector2i])
	var c := b.combate
	var slime := b.enemigos[0]
	var cerca := b.personajes[1]
	var lejos := b.personajes[2]
	_cierto(c.elegir_lider(b.guerrero), "el 战士 de siempre es el líder")
	b.jugador.efecto_de_lider_desbloqueado = true
	b.arrancar()
	b.leer(Idioma.ES)
	b.esperar(5.0)
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1), "el líder gana una capa")
	_igual(cerca.clase.ataque_de_equipo, 3.0, "cada compañero: +3 de ataque (6 × 50 %)")
	_igual(lejos.clase.defensa_de_equipo, 2.25, "y +2,25 de defensa (4,5 × 50 %), también el de lejos")
	_igual(cerca.clase.ataque_en_combate(cerca.jugador), 63.0, "su ataque de combate: 60 + 3")
	_igual(b.guerrero.clase.ataque_de_equipo, 0.0, "al líder no le suma nada")
	_igual(b.clase.ataque_en_combate(b.jugador), 66.0, "él, lo suyo: 60 + 6")
	b.leer(Idioma.ES)
	# A los 10 s el slime sortea (95, 95 y 80, de 270): tirada 100, el de cerca; golpe normal (0); acierta
	# (1) sin crítico (99), contra su defensa de 45 + 2,25.
	b.azar.guion([1], [100.0, 0.0, 99.0])
	b.esperar(5.0)
	_igual(cerca.jugador.vida, 100.0 - 15.0 * Formulas.resto_tras_defensa(47.25), "el golpe del slime cuenta la defensa que le da el líder")
	_igual(b.quienes(), [1, 1] as Array[int], "y sus líneas salen con él")
	b.leer(Idioma.ES)
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1), "segunda capa")
	_igual(cerca.clase.ataque_de_equipo, 6.0, "2 capas: +6")
	b.esperar(5.0)
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1), "tercera capa")
	_igual(cerca.clase.ataque_de_equipo, 9.0, "3 capas: +9 de ataque")
	_igual(cerca.clase.defensa_de_equipo, 6.75, "y +6,75 de defensa (el ejemplo de la pregunta)")
	# El de cerca pega con 69 de ataque: 69 × 50 % × 0,75 = 25,875.
	b.leer(Idioma.ES)
	b.azar.guion([1], [50.0])
	_cierto(c.ordenar(cerca, Duelo.Accion.BASICO, slime), "el de cerca pega")
	_igual(slime.enemigo.vida, 200.0 - 25.875, "con el ataque que le da el líder")
	_igual(b.leer(Idioma.ES), ["¡Usas【Ataque básico】!", "¡Le haces 26 de daño a Slime!"] as Array[String], "registro del golpe")
	_igual(c.odio.golpes_seguidos(cerca, slime), 1, "y sube su odio")
	var estado: Dictionary = Idioma.unir(c.textos_estado(cerca), " | ")
	_igual(estado[Idioma.ES], "Efecto de líder: ataque +9.0, defensa +6.8", "su estado lo dice")
	_igual(estado[Idioma.ZH], "队长效果:攻击力+9.0,防御力+6.8", "también en chino")
	_cierto(not (Idioma.unir(c.textos_estado(b.guerrero), " | ")[Idioma.ES] as String).contains("líder"), "el del líder, no")
	# A los 20 s el slime (95, 105 y 80, de 280) sortea 96: el de cerca; golpe normal (0) y falla (100).
	# El líder usa la definitiva (energía llena): +5 por capa → (6 + 5) × 3 × 50 % = 16,5.
	b.azar.guion([100], [96.0, 0.0])
	b.esperar(5.0)
	b.jugador.energia = 100.0
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.DEFINITIVA), "el líder usa la definitiva")
	_igual(cerca.clase.ataque_de_equipo, 16.5, "los puntos de la definitiva también se comparten: +16,5")
	_igual(cerca.clase.defensa_de_equipo, 6.75, "la defensa, igual")
	# A los 25 s gasta las capas con 自信一击 (acierta 1, sin crítico 50): los compañeros lo pierden.
	b.esperar(5.0)
	b.azar.guion([1], [50.0])
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_2, slime), "el líder usa 自信一击")
	_igual(b.clase.capas, 0, "gasta sus capas")
	_cierto(cerca.clase.ataque_de_equipo == 0.0 and lejos.clase.defensa_de_equipo == 0.0, "y los compañeros pierden lo que les daban")
	_cierto(b.sin_tiradas_pendientes(), "líder en combate: las tiradas justas")

	# Si cae el líder, sus compañeros lo pierden en el acto; el combate sigue.
	var f := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false, [Vector2i(0, 4)] as Array[Vector2i])
	var companero := f.personajes[1]
	f.combate.elegir_lider(f.guerrero)
	f.jugador.efecto_de_lider_desbloqueado = true
	f.arrancar()
	f.clase.capas = 3
	f.jugador.actualizar_stats_finales()
	_igual(companero.clase.ataque_de_equipo, 9.0, "si cambian los stats del líder, se reparte al momento")
	# A los 10 s el slime (95 y 85) sortea 50: el líder; golpe normal (0); acierta (1) sin crítico (99).
	f.jugador.vida = 1.0
	f.azar.guion([1], [50.0, 0.0, 99.0])
	f.esperar(10.0)
	_cierto(not f.guerrero.viva() and f.combate.fase == CombateATB.Fase.EN_CURSO, "cae el líder y el combate sigue")
	_cierto(companero.clase.ataque_de_equipo == 0.0 and companero.clase.defensa_de_equipo == 0.0, "su compañero pierde el efecto en el acto")
	_cierto(f.sin_tiradas_pendientes(), "líder caído: las tiradas justas")

	# Sin el efecto desbloqueado, o sin líder, o si el que tiene capas no es el líder: nada.
	var sin := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i], Vector2i(0, 2), false, [Vector2i(0, 4)] as Array[Vector2i])
	sin.combate.elegir_lider(sin.guerrero)
	sin.arrancar()
	sin.clase.capas = 3
	sin.jugador.actualizar_stats_finales()
	_igual(sin.personajes[1].clase.ataque_de_equipo, 0.0, "sin el efecto desbloqueado, el líder no da nada (aún no hay manera de desbloquearlo)")
	var nadie := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i], Vector2i(0, 2), true, [Vector2i(0, 4)] as Array[Vector2i])
	nadie.jugador.efecto_de_lider_desbloqueado = true
	nadie.clase.capas = 3
	nadie.jugador.actualizar_stats_finales()
	_igual(nadie.personajes[1].clase.ataque_de_equipo, 0.0, "sin líder, nada")
	var otro := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(0, 4), Vector2i(0, 5)] as Array[Vector2i])
	otro.combate.elegir_lider(otro.guerrero)
	otro.jugador.efecto_de_lider_desbloqueado = true
	otro.arrancar()
	var no_lider := otro.personajes[1]
	(no_lider.clase as Guerrero).capas = 3
	no_lider.jugador.efecto_de_lider_desbloqueado = true
	no_lider.jugador.actualizar_stats_finales()
	_igual(otro.personajes[2].clase.ataque_de_equipo, 0.0, "las capas de un 战士 que no es el líder no se comparten")
	_igual(otro.clase.ataque_de_equipo, 0.0, "y al líder nunca le llega nada")


func _probar_final_atb() -> void:
	_empezar("Tiempo real: victoria y derrota")
	var b := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS], [Vector2i(1, 2), Vector2i(0, 1)] as Array[Vector2i])
	var primero := b.enemigos[0]
	var segundo := b.enemigos[1]
	primero.enemigo.vida = 1.0
	segundo.enemigo.vida = 1.0
	b.esperar(5.0)
	b.azar.guion([1], [50.0])
	_cierto(b.combate.ordenar(b.guerrero, Duelo.Accion.BASICO, primero), "el 战士 pega al primero")
	_cierto(not primero.viva() and not primero.esta_en_el_campo(), "el que cae sale del campo")
	_cierto(b.combate.campo.ocupante(Vector2i(1, 2)) == null, "y deja libre su casilla")
	_igual(b.leer(Idioma.ES).back(), "¡Slime cae!", "aviso de que cae (quedan otros)")
	_igual(b.eventos.back(), "cae 史莱姆", "señal de que cae")
	_igual(b.combate.fase, CombateATB.Fase.EN_CURSO, "el combate sigue")
	_igual(b.combate.objetivos_al_alcance(b.guerrero), [segundo] as Array[Unidad], "solo queda el segundo al alcance")
	# A los 10 s el segundo falla (100) y el 战士, otra vez listo, lo remata.
	b.azar.guion([100], [0.0])
	b.esperar(5.0)
	b.azar.guion([1], [50.0])
	_cierto(b.combate.ordenar(b.guerrero, Duelo.Accion.BASICO, segundo), "el 战士 pega al segundo")
	_igual(b.leer(Idioma.ES).back(), "¡Slime cae! ¡Has ganado el combate!", "el último que cae: victoria")
	_cierto(b.combate.fase == CombateATB.Fase.TERMINADO and b.combate.victoria, "victoria")
	_igual(b.eventos.back(), "fin victoria", "señal del final")
	_igual(b.jugador.energia, 50.0, "la energía se conserva al acabar")
	_cierto(not b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1), "tras acabar no hay órdenes")
	b.combate.avanzar(10.0)
	_igual(b.combate.tiempo, 10.0, "y el reloj se para")
	_cierto(b.sin_tiradas_pendientes(), "victoria: tiradas justas")

	# Derrota: con 1 de vida, el golpe del enemigo a los 10 s lo tumba.
	var d := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i])
	d.jugador.vida = 1.0
	d.azar.guion([1], [0.0, 99.0])
	d.esperar(10.0)
	_igual(d.jugador.vida, 0.0, "el 战士 cae")
	_igual(d.leer(Idioma.ES).back(), "Has caído...", "aviso de derrota")
	_cierto(d.combate.fase == CombateATB.Fase.TERMINADO and not d.combate.victoria, "derrota")
	_cierto(not d.guerrero.esta_en_el_campo(), "el que cae sale del campo")
	# Al acabar se pierde lo de combate.
	var capas := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i])
	capas.esperar(5.0)
	capas.combate.ordenar(capas.guerrero, Duelo.Accion.HABILIDAD_1)
	_igual(capas.clase.capas, 1, "una capa")
	capas.enemigos[0].enemigo.vida = 1.0
	# A los 10 s el enemigo falla (100) y el 战士 lo tumba.
	capas.azar.guion([100], [0.0])
	capas.esperar(5.0)
	capas.azar.guion([1], [50.0])
	capas.combate.ordenar(capas.guerrero, Duelo.Accion.BASICO, capas.enemigos[0])
	_cierto(capas.combate.fase == CombateATB.Fase.TERMINADO and capas.combate.victoria, "victoria")
	_igual(capas.clase.capas, 0, "al acabar se pierden las capas")
	_cierto(capas.sin_tiradas_pendientes(), "capas: tiradas justas")


func _probar_derrota_forzada_atb() -> void:
	_empezar("Tiempo real: derrota de guion (一定输, 剧情杀 a los 30 s)")
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false)
	var jefe := b.enemigos[0]
	jefe.velocidad = 5.0  # que no actúe en esta prueba (tardaría 100 s)
	b.combate.forzar_derrota(jefe)
	b.combate.empezar()
	b.combate.avanzar(3.0)
	b.mensajes.clear()
	jefe.enemigo.vida = 10.0
	b.esperar(5.0)
	b.azar.guion([1], [50.0])
	b.combate.ordenar(b.guerrero, Duelo.Accion.BASICO, jefe)
	_igual(jefe.enemigo.vida, 1.0, "el jefe no baja de 1 de vida")
	_igual(b.leer(Idioma.ES).back(), ">> A Slime solo le queda 1 de vida, pero no hay manera de tumbarlo...", "aviso")
	_cierto(jefe.esta_en_el_campo() and b.combate.fase == CombateATB.Fase.EN_CURSO, "y sigue en pie")
	b.esperar(24.95)
	_igual(b.combate.fase, CombateATB.Fase.EN_CURSO, "a los 29,95 s sigue el combate")
	b.esperar(0.05)
	_igual(b.leer(Idioma.ES), ["¡Slime usa【Muerte de Guion】!", "¡Recibes 100 de daño!", "Has caído..."] as Array[String], "a los 30 s, el 剧情杀")
	_cierto(b.combate.fase == CombateATB.Fase.TERMINADO and not b.combate.victoria, "derrota")
	_igual(b.jugador.vida, 0.0, "el 剧情杀 deja la vida a 0")
	_cierto(b.sin_tiradas_pendientes(), "el 剧情杀 no tira dados")


func _probar_efectos_en_segundos() -> void:
	_empezar("Tiempo real: lo que duraba turnos dura segundos (5 s por turno)")
	_igual(Datos.num_atb(Datos.A_TIEMPO, "每回合秒数") * 2.0, 10.0, "2 turnos del original = 10 s")
	var b := BancoATB.new([[HabilidadesEnemigo.GOLPE, HabilidadesEnemigo.SED_DE_SANGRE, HabilidadesEnemigo.PASTAR, HabilidadesEnemigo.DEFINITIVA]],
			[Vector2i(1, 2)] as Array[Vector2i])
	var e := b.enemigos[0].enemigo
	e.energia = 10.0
	# A los 10 s, la IA de nivel 1 elige la casilla del golpe fuerte (tirada 70): 嗜血, 3 turnos = 15 s.
	b.azar.guion([], [70.0])
	b.esperar(10.0)
	_igual(e.segundos_sed_de_sangre, 15.0, "嗜血 dura 3 turnos del original = 15 s")
	_igual(e.turnos_sed_de_sangre, 0, "y no cuenta turnos")
	_igual(e.ataque_en_combate(), 65.0, "ataque +30 %")
	_igual(b.leer(Idioma.ES).back(), ">> ¡A Slime se le ponen los ojos rojos! Ataque +30% (los próximos 15 s)", "aviso, en segundos")
	_igual(Idioma.unir(TextoEstado.estados_enemigo(e), " | ")[Idioma.ES], "Sed de Sangre: ataque +15 (quedan 15 s)", "estado, en segundos")
	_cierto(not e.puede_usar(HabilidadesEnemigo.SED_DE_SANGRE), "mientras dura no la repite")
	# A los 20 s vuelve a actuar (golpe normal, falla); a los 25 s se le acaba.
	b.azar.guion([100], [0.0])
	b.esperar(14.95)
	_igual(e.ataque_en_combate(), 65.0, "a los 24,95 s sigue")
	_igual(Idioma.unir(TextoEstado.estados_enemigo(e), " | ")[Idioma.ES], "Sed de Sangre: ataque +15 (quedan 1 s)", "con 0,05 s se enseña 1")
	b.esperar(0.05)
	_igual(e.ataque_en_combate(), 50.0, "a los 25 s se acaba")
	_igual(b.leer(Idioma.ES).back(), ">> Slime se calma (se acaba la Sed de Sangre).", "aviso de que se acaba")
	_cierto(b.sin_tiradas_pendientes(), "嗜血 en segundos: tiradas justas")

	# 变硬: se enfría 3 turnos = 15 s.
	var d := BancoATB.new([CON_ENDURECERSE], [Vector2i(5, 2)] as Array[Vector2i])
	var duro := d.enemigos[0]
	duro.enfriamiento = 100.0
	duro.enemigo.energia = 20.0
	HabilidadesEnemigo.ejecutar(d.combate.duelo_entre(d.guerrero, duro), HabilidadesEnemigo.ENDURECERSE)
	_igual(duro.enemigo.escudo, 37.5, "gana su escudo, como por turnos")
	_igual(duro.enemigo.segundos_endurecerse, 15.0, "y se enfría 15 s")
	_igual(duro.enemigo.enfriamiento_endurecerse, 0, "no cuenta turnos")
	_igual(Idioma.unir(TextoEstado.estados_enemigo(duro.enemigo), " | ")[Idioma.ES], "Endurecerse en enfriamiento (faltan 15 s)", "estado, en segundos")
	duro.enemigo.energia = 20.0
	_cierto(not duro.enemigo.puede_usar(HabilidadesEnemigo.ENDURECERSE), "mientras se enfría no se puede usar")
	d.esperar(14.95)
	_cierto(not duro.enemigo.puede_usar(HabilidadesEnemigo.ENDURECERSE), "a los 14,95 s, aún no")
	d.esperar(0.05)
	_cierto(duro.enemigo.puede_usar(HabilidadesEnemigo.ENDURECERSE), "a los 15 s, ya")


## Fase 9: lo que en las clases contaba turnos cuenta segundos (descripciones_habilidades.json).
func _probar_clases_en_segundos() -> void:
	_empezar("Tiempo real: lo que duran las habilidades del 坦克, el 刺客 y el 荆棘盾兵")
	var del_tanque := Datos.tabla_atb(Datos.A_HABILIDADES, Jugador.CLASE_TANQUE)
	_igual(del_tanque["护盾持续秒数"], 15.0, "el escudo del 坦克 dura 15 s")
	_igual(del_tanque["技能2持续秒数"], 10.0, "su habilidad 2 vale 10 s")
	_igual(del_tanque["大招范围"], 3.0, "su definitiva, en 3×3")
	_igual(Datos.tabla_atb(Datos.A_HABILIDADES, Jugador.CLASE_ASESINO)["被动2持续秒数"], 5.0, "la pasiva 2 del 刺客 dura 5 s")
	var del_escudero := Datos.tabla_atb(Datos.A_HABILIDADES, Jugador.CLASE_ESCUDERO_ESPINAS)
	_igual(del_escudero["护盾持续秒数"], 15.0, "el escudo del 荆棘盾兵 dura 15 s")
	_igual(del_escudero["技能2持续秒数"], 15.0, "su habilidad 2, 15 s (la descripción; con 5 s por turno serían 10)")
	_igual(del_escudero["被动1冷却秒数"], 20.0, "su pasiva 1 se enfría 20 s (la descripción; con 5 s por turno serían 15)")
	_igual(del_escudero["护盾到时伤害比例"], 50.0, "si el escudo se acaba por tiempo, estalla a la mitad")
	_igual(del_escudero["破盾范围"], 3.0, "y estalla en 3×3")
	var referencias: Dictionary = Datos.atb[Datos.A_HABILIDADES]["出处"]
	for clase: String in Datos.atb[Datos.A_HABILIDADES]:
		if clase != "出处":
			_cierto(referencias.has(clase), "技能 / %s tiene su referencia" % clase)

	# El escudo del 坦克 dura 15 s desde la última vez que gana escudo. El slime, lejos y lento: no actúa.
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[] as Array[Vector2i], Jugador.CLASE_TANQUE)
	var tanque := b.guerrero
	var t := tanque.clase as Tanque
	b.enemigos[0].velocidad = 5.0
	b.arrancar()
	b.jugador.energia = 100.0
	b.esperar(5.6)
	_cierto(tanque.lista(), "el 坦克 (velocidad 90: 5,556 s) está listo a los 5,6 s")
	_cierto(b.combate.ordenar(tanque, Duelo.Accion.HABILIDAD_1), "举盾")
	_igual(b.jugador.escudo, 20.0, "20 de escudo (25 % de 80)")
	_igual(t.segundos_escudo, 15.0, "que dura 15 s")
	_igual(Idioma.unir(b.combate.textos_estado(tanque), " | ")[Idioma.ES], "Escudo: quedan 15 s", "su estado lo dice")
	b.esperar(5.6)
	_igual(t.segundos_escudo, 9.4, "5,6 s después le quedan 9,4")
	_cierto(b.combate.ordenar(tanque, Duelo.Accion.HABILIDAD_1), "举盾 otra vez")
	_igual(b.jugador.escudo, 40.0, "el escudo se suma hasta el tope (50 % de 80)")
	_igual(t.segundos_escudo, 15.0, "y vuelve a empezar los 15 s")
	b.leer(Idioma.ES)
	b.esperar(14.95)
	_igual(b.jugador.escudo, 40.0, "a los 14,95 s sigue entero")
	_igual(Idioma.unir(b.combate.textos_estado(tanque), " | ")[Idioma.ES], "Escudo: quedan 1 s", "con 0,05 s se enseña 1")
	b.esperar(0.05)
	_igual(b.jugador.escudo, 0.0, "a los 15 s se va entero")
	_igual(b.leer(Idioma.ES), [">> Se acaba el tiempo del escudo: pierdes 40 de escudo."] as Array[String], "con su aviso")
	_igual(b.leer(Idioma.ZH), [] as Array[String], "una sola vez")
	_cierto(b.combate.textos_estado(tanque).is_empty(), "y su estado ya no dice nada")
	_cierto(b.sin_tiradas_pendientes(), "escudo de 15 s: sin tiradas")

	# Un escudo roto por un golpe ya no se acaba por tiempo. Con 1 de escudo, el golpe del slime a los 10 s
	# (golpe normal 0, acierta 1, sin crítico 99: 15 × lo que deja la defensa de 80) se lo rompe.
	var r := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), true,
			[] as Array[Vector2i], Jugador.CLASE_TANQUE)
	r.jugador.energia = 100.0
	r.esperar(5.6)
	r.combate.ordenar(r.guerrero, Duelo.Accion.HABILIDAD_1)
	r.jugador.escudo = 1.0
	r.azar.guion([1], [0.0, 99.0])
	r.esperar(4.45)
	_igual(r.jugador.escudo, 0.0, "el golpe le rompe el escudo")
	_igual(r.jugador.vida, 120.0 - (15.0 * RESTO_TANQUE - 1.0), "y le quita el resto")
	_igual((r.guerrero.clase as Tanque).segundos_escudo, 0.0, "y la cuenta del escudo se para")
	r.enemigos[0].enfriamiento = 1000.0
	r.leer(Idioma.ES)
	r.esperar(15.0)
	_igual(r.leer(Idioma.ES), [] as Array[String], "y no hay aviso de que se acabe")
	_cierto(r.sin_tiradas_pendientes(), "escudo roto: las tiradas justas")

	# La habilidad 2 del 坦克 vale 10 s: si en ese tiempo no le hacen daño, se pierde.
	var d := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[] as Array[Vector2i], Jugador.CLASE_TANQUE)
	var td := d.guerrero.clase as Tanque
	d.enemigos[0].velocidad = 5.0
	d.arrancar()
	d.jugador.energia = 100.0
	d.esperar(5.6)
	d.leer(Idioma.ES)
	_cierto(d.combate.ordenar(d.guerrero, Duelo.Accion.HABILIDAD_2), "反击之盾")
	_igual(d.leer(Idioma.ZH), ["你使用了【反击之盾】！10秒内敌人下一次对你造成的伤害减少35%，受到伤害以后把75%回敬给它（没受到伤害就取消）"] as Array[String],
			"aviso, en segundos")
	_igual(td.segundos_habilidad_2, 10.0, "vale 10 s")
	_igual(Idioma.unir(d.combate.textos_estado(d.guerrero), " | ")[Idioma.ZH], "反击之盾:下次受到的伤害-35%,回敬75%(还剩10秒)", "su estado")
	d.esperar(9.95)
	_igual(td.reduccion_proximo_golpe, 35.0, "a los 9,95 s sigue preparada")
	_igual(Idioma.unir(d.combate.textos_estado(d.guerrero), " | ")[Idioma.ZH], "反击之盾:下次受到的伤害-35%,回敬75%(还剩1秒)", "con 0,05 s se enseña 1")
	d.esperar(0.05)
	_igual(td.reduccion_proximo_golpe, 0.0, "a los 10 s se pierde")
	_igual(d.leer(Idioma.ZH), [">> 10秒内没有受到伤害，【反击之盾】的效果取消了。"] as Array[String], "con su aviso")
	_cierto(d.combate.textos_estado(d.guerrero).is_empty(), "y ya no sale en su estado")
	_cierto(d.sin_tiradas_pendientes(), "habilidad 2 perdida: sin tiradas")

	# La gasta el primer daño de cualquier enemigo. Dos slimes al lado; a los 10 s actúan, por orden (golpe
	# normal 0, acierta 1, sin crítico 99 los dos): el primero se lleva el −35 % y el 75 % devuelto (su
	# defensa de 50 deja el 75 %); el segundo pega normal.
	var g := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS], [Vector2i(1, 2), Vector2i(0, 1)] as Array[Vector2i], Vector2i(0, 2), true,
			[] as Array[Vector2i], Jugador.CLASE_TANQUE)
	var tg := g.guerrero.clase as Tanque
	g.jugador.energia = 100.0
	g.esperar(5.6)
	g.combate.ordenar(g.guerrero, Duelo.Accion.HABILIDAD_2)
	g.azar.guion([1, 1], [0.0, 99.0, 0.0, 99.0])
	g.esperar(4.4)
	var reducido := 15.0 * RESTO_TANQUE * 0.65
	_igual(g.jugador.vida, 120.0 - reducido - 15.0 * RESTO_TANQUE, "el primer golpe, −35 %; el segundo, entero")
	_igual(g.enemigos[0].enemigo.vida, 200.0 - reducido * 0.75 * 0.75, "al primero le devuelve el 75 %")
	_igual(g.enemigos[1].enemigo.vida, 200.0, "al segundo, nada")
	_cierto(tg.reduccion_proximo_golpe == 0.0 and tg.segundos_habilidad_2 == 0.0, "la habilidad 2 se ha gastado")
	_cierto(g.sin_tiradas_pendientes(), "habilidad 2 gastada: las tiradas justas")

	# La pasiva 2 del 刺客 se la lleva el enemigo del crítico: durante 5 s hace un 15 % menos de daño a
	# cualquiera. El 刺客 en (0, 2) y un 战士 en (1, 3); el slime A en (1, 2), al lado de los dos, y el B en
	# (2, 3), al lado del 战士.
	var a := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS], [Vector2i(1, 2), Vector2i(2, 3)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(1, 3)] as Array[Vector2i], Jugador.CLASE_ASESINO)
	var asesino := a.guerrero
	var guerrero := a.personajes[1]
	var slime_a := a.enemigos[0].enemigo
	var slime_b := a.enemigos[1].enemigo
	a.jugador.pasiva_2_desbloqueada = true
	a.jugador.poner_nivel(Jugador.Ranura.PASIVA_2, 1)
	a.arrancar()
	a.esperar(6.0)
	a.leer(Idioma.ES)
	# A los 6 s el 刺客 pega a A: acierta (1) y es crítico (0 < 20).
	a.azar.guion([1], [0.0])
	_cierto(a.combate.ordenar(asesino, Duelo.Accion.BASICO, a.enemigos[0]), "el 刺客 pega a A")
	_igual(slime_a.reduccion_de_su_dano, 15.0, "A hace un 15 % menos de daño")
	_igual(slime_a.segundos_reduccion_de_su_dano, 5.0, "durante 5 s")
	_igual((asesino.clase as Asesino).reduccion_pasiva_2, 0.0, "en tiempo real la pasiva 2 no es del 刺客")
	_igual(a.leer(Idioma.ZH).back(), ">> 扰乱：这一下打乱了史莱姆的节奏！它5秒内造成的伤害-15%", "aviso, en segundos")
	_igual(Idioma.unir(TextoEstado.estados_enemigo(slime_a), " | ")[Idioma.ZH], "扰乱:造成的伤害-15%(还剩5秒)", "sale en el estado de A")
	_cierto(TextoEstado.estados_enemigo(slime_b).is_empty(), "B, nada")
	# A los 10 s los dos van a por el 战士. A sortea entre el 刺客 (80 + 10 de su golpe − 5) y el 战士 (100 − 5):
	# tirada 100 de 180, el 战士; B, entre el 刺客 (80 − 15) y el 战士 (95): 100 de 160, el 战士. Golpe normal
	# (0), aciertan (1) y sin crítico (99): el de A, un 15 % menos.
	a.azar.guion([1, 1], [100.0, 0.0, 99.0, 100.0, 0.0, 99.0])
	a.esperar(4.0)
	_igual(guerrero.jugador.vida, 100.0 - 15.0 * RESTO_GUERRERO * 0.85 - 15.0 * RESTO_GUERRERO, "A le hace al 战士 un 15 % menos; B, lo de siempre")
	# A los 10,5 s otro crítico a A vuelve a empezar los 5 s (no se acumula).
	a.esperar(0.5)
	a.azar.guion([1], [0.0])
	a.combate.ordenar(asesino, Duelo.Accion.BASICO, a.enemigos[0])
	_igual(slime_a.segundos_reduccion_de_su_dano, 5.0, "otro crítico vuelve a empezar los 5 s")
	_igual(slime_a.reduccion_de_su_dano, 15.0, "sin acumularse")
	a.leer(Idioma.ES)
	a.esperar(4.95)
	_igual(slime_a.reduccion_de_su_dano, 15.0, "a los 4,95 s sigue")
	a.esperar(0.05)
	_igual(slime_a.reduccion_de_su_dano, 0.0, "a los 5 s se acaba")
	_igual(a.leer(Idioma.ES), [] as Array[String], "sin aviso, como en el original")
	_cierto(TextoEstado.estados_enemigo(slime_a).is_empty(), "y ya no sale en su estado")
	_cierto(a.sin_tiradas_pendientes(), "pasiva 2 del 刺客: las tiradas justas")

	# La reducción del enemigo entra como reducción del daño que recibe quien pega, con el tope de siempre.
	var j := Jugador.crear(Jugador.CLASE_GUERRERO)
	var e := Banco.enemigo_de_prueba(HABILIDADES_BASICAS)
	var duelo := Duelo.new(j, Guerrero.new(), e, AzarGuion.new())
	_igual(duelo.reduccion_dano_recibido(), 0.0, "sin nada, 0")
	e.reduccion_de_su_dano = 15.0
	_igual(duelo.reduccion_dano_recibido(), 15.0, "la del enemigo cuenta")
	j.reduccion_dano_recibido = 90.0
	_igual(duelo.reduccion_dano_recibido(), Formulas.reduccion_maxima(), "con el tope (伤害减免上限)")
	# La IA de nivel 5 del enemigo con el ritmo roto se guarda los golpes pesados (rama 刺客 de 对策检查).
	var ja := Jugador.crear(Jugador.CLASE_ASESINO)
	var ea := Banco.enemigo_de_prueba(HABILIDADES_BASICAS)
	var clase_a := Asesino.new()
	var duelo_a := Duelo.new(ja, clase_a, ea, AzarGuion.new())
	var ia := IAEnemigo.new(duelo_a)
	_cierto(clase_a.contramedida_al_revisar(ia, C_FUERTE, 0.0) == null, "sin la pasiva 2 en el enemigo, nada que revisar")
	ea.reduccion_de_su_dano = 15.0
	var contramedida := clase_a.contramedida_al_revisar(ia, C_FUERTE, 0.0)
	_cierto(contramedida != null and contramedida.casilla == C_GOLPE, "con el ritmo roto, en vez del golpe fuerte, el normal")

	# El 荆棘盾兵: su habilidad 2 dura 15 s y usarla otra vez vuelve a empezar la cuenta.
	var s := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[] as Array[Vector2i], Jugador.CLASE_ESCUDERO_ESPINAS)
	var escudero := s.guerrero
	var se := escudero.clase as EscuderoDeEspinas
	s.enemigos[0].velocidad = 5.0
	s.arrancar()
	s.esperar(6.25)
	_cierto(escudero.lista(), "el 荆棘盾兵 (velocidad 80) está listo a los 6,25 s")
	s.leer(Idioma.ES)
	_cierto(s.combate.ordenar(escudero, Duelo.Accion.HABILIDAD_2), "昂首挺胸")
	_igual(se.defensa_en_combate(s.jugador), 115.0, "defensa 100 × 1,15")
	_igual(se.segundos_habilidad_2, 15.0, "durante 15 s")
	_igual(se.turnos_habilidad_2, 0, "no cuenta turnos")
	_igual(s.leer(Idioma.ZH), ["你使用了【昂首挺胸】！防御力+15%（1/2层，接下来15秒有效）"] as Array[String], "aviso, en segundos")
	_igual(Idioma.unir(s.combate.textos_estado(escudero), " | ")[Idioma.ZH], "昂首挺胸:防御力+15%(1层,还剩15秒)", "su estado")
	s.esperar(6.25)
	s.combate.ordenar(escudero, Duelo.Accion.HABILIDAD_2)
	_igual(se.defensa_en_combate(s.jugador), 130.0, "segunda capa: × 1,30")
	_igual(se.segundos_habilidad_2, 15.0, "y la cuenta vuelve a empezar")
	s.leer(Idioma.ES)
	s.esperar(14.95)
	_igual(se.defensa_en_combate(s.jugador), 130.0, "a los 14,95 s sigue")
	_igual(Idioma.unir(s.combate.textos_estado(escudero), " | ")[Idioma.ZH], "昂首挺胸:防御力+30%(2层,还剩1秒)", "con 0,05 s se enseña 1")
	s.esperar(0.05)
	_igual(se.capas_habilidad_2, 0, "a los 15 s se acaba y se pierden las capas")
	_igual(se.defensa_en_combate(s.jugador), 100.0, "la defensa vuelve a 100")
	_igual(s.leer(Idioma.ZH), [">> 【昂首挺胸】的防御力加成结束了。"] as Array[String], "con su aviso")
	_cierto(s.sin_tiradas_pendientes(), "habilidad 2 del 荆棘盾兵: sin tiradas")

	# Su pasiva 1 se enfría 20 s, y su escudo dura 15 s (también el de la pasiva 1). Con 40 de vida, el golpe
	# del slime a los 10 s (golpe normal 0, acierta 1, sin crítico 99: 15 × 0,6 = 9) pasa del 20 % (8) y no del
	# 30 % (12): gana 12,5 de escudo (100 × 25 % × 50 %, la pasiva 1 a nivel 1), sin contraataque.
	var p := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), true,
			[] as Array[Vector2i], Jugador.CLASE_ESCUDERO_ESPINAS)
	var pe := p.guerrero.clase as EscuderoDeEspinas
	p.jugador.vida = 40.0
	p.jugador.pasiva_1_desbloqueada = true
	p.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	p.azar.guion([1], [0.0, 99.0])
	p.esperar(10.0)
	_igual(p.jugador.vida, 31.0, "recibe 9")
	_igual(p.jugador.escudo, 12.5, "la pasiva 1 le da 12,5 de escudo")
	_igual(pe.segundos_pasiva_1, 20.0, "y se enfría 20 s")
	_igual(pe.enfriamiento_pasiva_1, 0, "sin contar turnos")
	_cierto(not pe.pasiva_1_lista(), "mientras, no puede saltar")
	_igual(pe.segundos_escudo, 15.0, "su escudo dura 15 s")
	_igual(Idioma.unir(p.combate.textos_estado(p.guerrero), " | ")[Idioma.ZH], "【应激】冷却中(还剩20秒) | 护盾:还剩15秒", "su estado")
	# El slime, lejos y quieto: que no le pegue más.
	var slime := p.enemigos[0]
	p.combate.campo.mover(slime, Vector2i(7, 2))
	slime.enfriamiento = 1000.0
	p.leer(Idioma.ES)
	p.esperar(14.95)
	_igual(p.jugador.escudo, 12.5, "a los 14,95 s sigue el escudo")
	p.esperar(0.05)
	_igual(p.jugador.escudo, 0.0, "a los 15 s se acaba")
	_igual(p.leer(Idioma.ES), [">> Se acaba el tiempo del escudo: pierdes 12 de escudo."] as Array[String], "con su aviso (sin nadie al lado al que estallarle)")
	p.esperar(4.95)
	_cierto(not pe.pasiva_1_lista(), "a los 19,95 s la pasiva 1 sigue enfriándose")
	_igual(Idioma.unir(p.combate.textos_estado(p.guerrero), " | ")[Idioma.ZH], "【应激】冷却中(还剩1秒)", "con 0,05 s se enseña 1")
	p.esperar(0.05)
	_cierto(pe.pasiva_1_lista(), "a los 20 s ya puede saltar")
	_cierto(p.sin_tiradas_pendientes(), "pasiva 1 del 荆棘盾兵: las tiradas justas")


## Fase 9: la IA de nivel 5 revisa su jugada contra el 荆棘盾兵 justo antes de cada acción, con su pasiva 1
## en segundos. Es la escena de «IA de nivel 5 contra el 荆棘盾兵» del combate por turnos: el enemigo (2000
## de vida, la energía llena) quiere su definitiva; con 45 de vida y la pasiva 1 lista, el 荆棘盾兵 se la
## castigaría, así que da el golpe normal (y lo falla, 100 > 50).
func _probar_ia_en_segundos_contra_el_escudero() -> void:
	_empezar("Tiempo real: la IA de nivel 5 revisa su jugada contra el 荆棘盾兵 antes de cada acción")
	for enfriandose: bool in [false, true]:
		var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), true,
				[] as Array[Vector2i], Jugador.CLASE_ESCUDERO_ESPINAS)
		var e := b.enemigos[0].enemigo
		e.nivel_ia = 5
		e.vida_max = 2000.0
		e.vida = 2000.0
		e.energia = 100.0
		b.jugador.vida = 45.0
		b.jugador.pasiva_1_desbloqueada = true
		b.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
		var s := b.guerrero.clase as EscuderoDeEspinas
		b.esperar(9.0)
		if enfriandose:
			s.segundos_pasiva_1 = 5.0
		b.leer(Idioma.ZH)
		b.azar.guion([NO_FALLA, 100], [])
		b.esperar(1.0)
		var lineas := b.leer(Idioma.ZH)
		if enfriandose:
			# Con la pasiva 1 enfriándose, al 大招 (30 × 50 % = 15) solo le cuesta el contraataque (6,5625): compensa.
			_cierto(lineas.has("史莱姆使用了【大招】！"), "con la pasiva 1 enfriándose (en segundos), se queda con la definitiva (%s)" % [lineas])
			_cierto(e.explicacion_contramedida.is_empty(), "sin nada que explicar")
		else:
			_cierto(lineas.has("史莱姆使用了【平A】！"), "con la pasiva 1 lista, golpe normal en vez de la definitiva (%s)" % [lineas])
			_igual(e.explicacion_contramedida.get(Idioma.ES, ""), "Slime tiene miedo de las espinas y ataca con cuidado...", "y lo explica")
		_cierto(b.sin_tiradas_pendientes(), "las tiradas justas (pasiva 1 %s)" % ("enfriándose" if enfriandose else "lista"))


## Fase 9: las áreas de 3×3 (la definitiva del 坦克 y el estallido del escudo del 荆棘盾兵).
func _probar_areas_atb() -> void:
	_empezar("Tiempo real: áreas de 3×3 (definitiva del 坦克, estallido del 荆棘盾兵)")
	# El cuadrado de 3×3: las 9 casillas alrededor, diagonales incluidas; un 2×2 cuenta si alguna de sus
	# casillas cae dentro.
	var centro := _unidad_suelta()
	centro.esquina = Vector2i(3, 3)
	var otra := _unidad_suelta()
	for caso: Array in [[Vector2i(4, 4), true, "la diagonal"], [Vector2i(3, 2), true, "la de arriba"], [Vector2i(5, 3), false, "a 2 en línea"],
			[Vector2i(5, 5), false, "a 2 en diagonal"], [Vector2i(3, 3), true, "la suya"]]:
		otra.esquina = caso[0]
		_igual(Campo.en_area(centro, otra, 3), caso[1], "3×3: %s" % caso[2])
	var grande := _unidad_suelta(10.0, 10.0, Vector2i(2, 2))
	grande.esquina = Vector2i(4, 1)
	_cierto(Campo.en_area(centro, grande, 3), "un 2×2 con una casilla en la diagonal, dentro")
	grande.esquina = Vector2i(5, 1)
	_cierto(not Campo.en_area(centro, grande, 3), "un 2×2 a 2 casillas, fuera")

	# La definitiva del 坦克 en (0, 2): es sobre sí mismo y pega a los tres del área ((1, 1) en diagonal,
	# (1, 2) y (0, 3)), no al de (2, 2). 20 de escudo × 100 % (nivel 0) × 0,75 = 15 a cada uno; no falla
	# (solo se tira el crítico, imposible: 50).
	var b := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS, HABILIDADES_BASICAS, HABILIDADES_BASICAS],
			[Vector2i(1, 1), Vector2i(1, 2), Vector2i(0, 3), Vector2i(2, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[] as Array[Vector2i], Jugador.CLASE_TANQUE)
	var tanque := b.guerrero
	for unidad in b.enemigos:
		unidad.velocidad = 5.0
	b.arrancar()
	b.jugador.energia = 100.0
	b.esperar(5.6)
	b.combate.ordenar(tanque, Duelo.Accion.HABILIDAD_1)
	b.jugador.energia = 100.0
	b.esperar(5.6)
	_cierto(not b.combate.necesita_objetivo(tanque, Duelo.Accion.DEFINITIVA), "la definitiva del 坦克 es sobre sí mismo")
	b.leer(Idioma.ES)
	b.azar.guion([], [50.0, 50.0, 50.0])
	_cierto(b.combate.ordenar(tanque, Duelo.Accion.DEFINITIVA), "护盾冲击")
	var vidas: Array[float] = []
	for unidad in b.enemigos:
		vidas.append(unidad.enemigo.vida)
	_igual(vidas, [185.0, 185.0, 185.0, 200.0] as Array[float], "15 a cada uno de los del área; al de fuera, nada")
	_igual(b.leer(Idioma.ZH), ["你使用了【护盾冲击】！", "对史莱姆造成了15点伤害！", "对史莱姆造成了15点伤害！", "对史莱姆造成了15点伤害！", ">> 用掉了20点护盾。"] as Array[String],
			"registro")
	_cierto(b.jugador.escudo == 0.0 and b.jugador.energia == 0.0, "gasta el escudo y la energía")
	var golpes: Array[int] = []
	for unidad in b.enemigos:
		golpes.append(b.combate.odio.golpes_seguidos(tanque, unidad))
	_igual(golpes, [1, 1, 1, 0] as Array[int], "cada golpe sube su odio con ese enemigo")
	_cierto(not tanque.lista(), "y gasta la acción")
	_cierto(b.sin_tiradas_pendientes(), "definitiva en área: las tiradas justas")

	# Si tumba a varios de una vez, caen todos (cada uno con su aviso); con el último, la victoria, una vez.
	# Tres slimes con 10 de vida: dos en el área ((1, 2) y (0, 3)) y uno fuera ((2, 2)); 20 de escudo → 15.
	var t := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS, HABILIDADES_BASICAS],
			[Vector2i(1, 2), Vector2i(0, 3), Vector2i(2, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[] as Array[Vector2i], Jugador.CLASE_TANQUE)
	for unidad in t.enemigos:
		unidad.velocidad = 5.0
		unidad.enemigo.vida = 10.0
	t.arrancar()
	t.esperar(5.6)
	t.jugador.escudo = 20.0
	t.jugador.energia = 100.0
	t.leer(Idioma.ES)
	t.azar.guion([], [50.0, 50.0])
	t.combate.ordenar(t.guerrero, Duelo.Accion.DEFINITIVA)
	_cierto(not t.enemigos[0].esta_en_el_campo() and not t.enemigos[1].esta_en_el_campo(), "caen los dos del área")
	_cierto(t.enemigos[2].esta_en_el_campo() and t.combate.fase == CombateATB.Fase.EN_CURSO, "el de fuera sigue, y el combate")
	_igual(t.leer(Idioma.ZH).slice(-2), ["史莱姆倒下了！", "史莱姆倒下了！"] as Array[String], "cada caída, con su aviso")
	t.combate.campo.mover(t.enemigos[2], Vector2i(1, 1))
	t.esperar(5.6)
	t.jugador.escudo = 20.0
	t.jugador.energia = 100.0
	t.azar.guion([], [50.0])
	t.combate.ordenar(t.guerrero, Duelo.Accion.DEFINITIVA)
	_cierto(t.combate.fase == CombateATB.Fase.TERMINADO and t.combate.victoria, "el último, en el área: victoria")
	_igual(t.eventos.count("fin victoria"), 1, "una sola vez")
	_cierto(t.sin_tiradas_pendientes(), "definitiva que tumba a varios: las tiradas justas")

	# Sin nadie en el área se usa igual: gasta el escudo, la energía y la acción. Sin escudo, no se puede.
	var v := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[] as Array[Vector2i], Jugador.CLASE_TANQUE)
	v.enemigos[0].velocidad = 5.0
	v.arrancar()
	v.esperar(5.6)
	v.jugador.escudo = 10.0
	v.jugador.energia = 100.0
	v.leer(Idioma.ES)
	_cierto(v.combate.ordenar(v.guerrero, Duelo.Accion.DEFINITIVA), "sin nadie en el área, se usa")
	_igual(v.leer(Idioma.ZH), ["你使用了【护盾冲击】！", ">> 周围3×3格内没有敌人。", ">> 用掉了10点护盾。"] as Array[String], "registro")
	_cierto(v.jugador.escudo == 0.0 and v.jugador.energia == 0.0 and not v.guerrero.lista(), "y gasta el escudo, la energía y la acción")
	v.esperar(5.6)
	v.jugador.energia = 100.0
	_cierto(not v.combate.ordenar(v.guerrero, Duelo.Accion.DEFINITIVA), "sin escudo no se puede usar")
	_cierto(v.guerrero.lista() and v.jugador.energia == 100.0, "y no gasta nada")
	_cierto(v.sin_tiradas_pendientes(), "definitiva sin nadie: sin tiradas")

	# El escudo del 荆棘盾兵 que rompe un golpe estalla contra todos los del área. El slime de (1, 2) le pega a
	# los 10 s (golpe normal 0, acierta 1, sin crítico 99: 9, que rompe 1 de escudo); el estallido (35 % de
	# 100 de defensa × 0,75 = 26,25) le da a él y al de (1, 1), no al de (0, 4).
	var e := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS, HABILIDADES_BASICAS], [Vector2i(1, 2), Vector2i(1, 1), Vector2i(0, 4)] as Array[Vector2i],
			Vector2i(0, 2), false, [] as Array[Vector2i], Jugador.CLASE_ESCUDERO_ESPINAS)
	e.enemigos[1].velocidad = 5.0
	e.enemigos[2].velocidad = 5.0
	e.arrancar()
	e.esperar(9.0)
	e.jugador.escudo = 1.0
	e.leer(Idioma.ES)
	e.azar.guion([1], [0.0, 99.0])
	e.esperar(1.0)
	vidas.clear()
	for unidad in e.enemigos:
		vidas.append(unidad.enemigo.vida)
	_igual(vidas, [173.75, 173.75, 200.0] as Array[float], "el estallido, a los dos del área")
	_igual(e.leer(Idioma.ZH), ["史莱姆使用了【平A】！", "护盾抵消了1点伤害！", "你受到了8点伤害！", ">> 护盾碎了！碎片扎向了敌人！",
			">> 玻璃脆盾·护盾碎了：对史莱姆造成了26点伤害！", ">> 玻璃脆盾·护盾碎了：对史莱姆造成了26点伤害！"] as Array[String], "registro")
	_igual(e.combate.odio.golpes_seguidos(e.guerrero, e.enemigos[1]), 0, "el estallido no sube el odio")
	_cierto(e.sin_tiradas_pendientes(), "estallido por un golpe: las tiradas justas")

	# El que gasta su definitiva, también: 40 × 75 % + 100 × 35 % = 65 × 0,75 = 48,75 al de (1, 2), y el
	# estallido (26,25) a él y al de (0, 1); al de (2, 2), nada. Acierta (1); el crítico, imposible (50).
	var f := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS, HABILIDADES_BASICAS], [Vector2i(1, 2), Vector2i(0, 1), Vector2i(2, 2)] as Array[Vector2i],
			Vector2i(0, 2), false, [] as Array[Vector2i], Jugador.CLASE_ESCUDERO_ESPINAS)
	for unidad in f.enemigos:
		unidad.velocidad = 5.0
	f.arrancar()
	f.esperar(6.25)
	f.jugador.escudo = 40.0
	f.jugador.energia = 100.0
	f.leer(Idioma.ES)
	f.azar.guion([1], [50.0])
	_cierto(f.combate.ordenar(f.guerrero, Duelo.Accion.DEFINITIVA, f.enemigos[0]), "自爆盾")
	vidas.clear()
	for unidad in f.enemigos:
		vidas.append(unidad.enemigo.vida)
	_igual(vidas, [125.0, 173.75, 200.0] as Array[float], "el golpe y el estallido al de delante; el estallido al de al lado")
	_igual(f.leer(Idioma.ZH), ["你使用了【自爆盾】！", "对史莱姆造成了49点伤害！", ">> 用掉了40点护盾。", ">> 护盾碎了！碎片扎向了敌人！",
			">> 玻璃脆盾·护盾碎了：对史莱姆造成了26点伤害！", ">> 玻璃脆盾·护盾碎了：对史莱姆造成了26点伤害！"] as Array[String], "registro")
	_cierto(f.sin_tiradas_pendientes(), "estallido de la definitiva: las tiradas justas")

	# Y el que se acaba por tiempo estalla a la mitad: 35 × 50 % = 17,5 × 0,75 = 13,125. El de (1, 2), con 10
	# de vida, cae; el de (0, 1) se queda con 186,875; el de lejos, nada. El combate sigue.
	var h := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS, HABILIDADES_BASICAS], [Vector2i(1, 2), Vector2i(0, 1), Vector2i(7, 2)] as Array[Vector2i],
			Vector2i(0, 2), false, [] as Array[Vector2i], Jugador.CLASE_ESCUDERO_ESPINAS)
	for unidad in h.enemigos:
		unidad.velocidad = 5.0
	h.enemigos[0].enemigo.vida = 10.0
	h.arrancar()
	h.esperar(6.25)
	h.jugador.energia = 100.0
	h.combate.ordenar(h.guerrero, Duelo.Accion.HABILIDAD_1)
	_igual(h.jugador.escudo, 25.0, "玻璃脆盾: 25 de escudo")
	h.leer(Idioma.ES)
	h.esperar(14.95)
	_igual(h.jugador.escudo, 25.0, "a los 14,95 s sigue")
	h.esperar(0.05)
	_igual(h.leer(Idioma.ZH), [">> 护盾的时间到了，25点护盾消失了。", ">> 护盾碎了！碎片扎向了敌人！", ">> 玻璃脆盾·护盾碎了：对史莱姆造成了13点伤害！",
			">> 玻璃脆盾·护盾碎了：对史莱姆造成了13点伤害！", "史莱姆倒下了！"] as Array[String], "a los 15 s se acaba, estalla a la mitad y uno cae")
	_cierto(not h.enemigos[0].esta_en_el_campo(), "el que cae sale del campo")
	_igual(h.enemigos[1].enemigo.vida, 200.0 - 13.125, "al otro del área, la mitad del estallido")
	_igual(h.enemigos[2].enemigo.vida, 200.0, "al de lejos, nada")
	_igual(h.combate.fase, CombateATB.Fase.EN_CURSO, "y el combate sigue")
	_cierto(h.sin_tiradas_pendientes(), "estallido por tiempo: sin tiradas")


## Fase 9: los efectos de líder del 坦克, el 荆棘盾兵 y el 刺客 (respuestas L1–L3), con los números a mano.
func _probar_lideres_fase_9() -> void:
	_empezar("Tiempo real: los efectos de líder del 坦克, el 荆棘盾兵 y el 刺客")
	var jt := Jugador.crear(Jugador.CLASE_TANQUE)
	_igual(Tanque.new().parte_de_dano_de_companeros(jt), 25.0, "el 坦克 se queda el 25 % de los golpes a sus compañeros")
	_igual(EscuderoDeEspinas.new().odio_para_companeros(jt), -20.0, "el 荆棘盾兵 les baja el odio base un 20 %")
	_igual(ClaseJugador.dato_de_lider(Jugador.CLASE_ASESINO, "攻击力比例"), 30.0, "el 刺客 responde con un 30 % de su ataque")
	for clase: ClaseJugador in [ClaseJugador.new(), Guerrero.new(), Asesino.new()]:
		_cierto(clase.parte_de_dano_de_companeros(jt) == 0.0 and clase.odio_para_companeros(jt) == 0.0, "las demás, ni reparto ni odio")

	# 坦克 de líder en (0, 5), lejos; su compañero 战士 en (1, 3), al lado del slime (1, 2). El 坦克 tiene la
	# habilidad 2 preparada, la pasiva 2 (devolvería un 5 %) y 1 de escudo. A los 10 s el slime sortea entre
	# el 坦克 (150 − 5 × 4 = 130) y el 战士 (100 − 5 = 95): tirada 200 de 225, el 战士. Golpe normal (0),
	# acierta (1), sin crítico (99): 15. El 战士 recibe 11,25 × lo que deja su defensa (45); el 坦克, 3,75 ×
	# lo que deja la suya (80), menos 1 que le para el escudo, sin el −35 % de su habilidad 2, que sigue
	# preparada, y sin devolver nada.
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 5), false,
			[Vector2i(1, 3)] as Array[Vector2i], Jugador.CLASE_TANQUE)
	var tanque := b.guerrero
	var companero := b.personajes[1]
	var slime := b.enemigos[0]
	var tt := tanque.clase as Tanque
	b.combate.elegir_lider(tanque)
	b.jugador.efecto_de_lider_desbloqueado = true
	b.jugador.pasiva_2_desbloqueada = true
	b.jugador.poner_nivel(Jugador.Ranura.PASIVA_2, 1)
	b.arrancar()
	b.jugador.energia = 100.0
	b.esperar(5.6)
	b.combate.ordenar(tanque, Duelo.Accion.HABILIDAD_2)
	b.jugador.escudo = 1.0
	b.leer(Idioma.ES)
	b.azar.guion([1], [200.0, 0.0, 99.0])
	b.esperar(4.4)
	_igual(companero.jugador.vida, 100.0 - 11.25 * RESTO_GUERRERO, "el compañero recibe su 75 %")
	_igual(b.jugador.vida, 120.0 - (3.75 * RESTO_TANQUE - 1.0), "el 坦克, su 25 %, por su defensa y su escudo")
	_igual(b.jugador.escudo, 0.0, "que le para 1")
	_cierto(tt.reduccion_proximo_golpe == 35.0 and tt.segundos_habilidad_2 > 0.0, "su habilidad 2 ni se gasta ni se le aplica")
	_igual(slime.enemigo.vida, 200.0, "y no devuelve nada (ni la habilidad 2 ni la pasiva 2)")
	_igual(b.leer(Idioma.ES), ["¡Slime usa【Golpe】!", "¡Recibes 9 de daño!", ">> Efecto de líder: te quedas el 25% del golpe a Guerrero.",
			"¡Tu escudo bloquea 1 de daño!", "¡Recibes 1 de daño!"] as Array[String], "registro")
	_igual(Idioma.unir(b.combate.textos_estado(companero), " | ")[Idioma.ES], "Efecto de líder: Tanque se queda el 25% del daño que recibes",
			"el estado del compañero lo dice")
	_cierto(not (Idioma.unir(b.combate.textos_estado(tanque), " | ")[Idioma.ES] as String).contains("líder"), "el del líder, no")
	# Lo que devuelve el golpe (lo que cura 汲取) es lo de los dos: 20 → 15 al 战士 y 5 al 坦克.
	b.azar.guion([1], [99.0])
	var vida_companero := companero.jugador.vida
	var vida_tanque := b.jugador.vida
	var hecho := b.combate.duelo_entre(companero, slime).atacar_jugador(20.0)
	_igual(hecho, 15.0 * RESTO_GUERRERO + 5.0 * RESTO_TANQUE, "el golpe devuelve lo que hizo a los dos")
	_igual(vida_companero - companero.jugador.vida, 15.0 * RESTO_GUERRERO, "15 al compañero")
	_igual(vida_tanque - b.jugador.vida, 5.0 * RESTO_TANQUE, "5 al 坦克")
	_cierto(b.sin_tiradas_pendientes(), "reparto del 坦克: las tiradas justas")

	# Si su parte lo deja a 0, cae como con cualquier golpe y su efecto se acaba: a los 20 s el 战士, solo,
	# recibe el golpe entero (sin sorteo).
	var m := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 5), false,
			[Vector2i(1, 3)] as Array[Vector2i], Jugador.CLASE_TANQUE)
	var otro := m.personajes[1]
	m.combate.elegir_lider(m.guerrero)
	m.jugador.efecto_de_lider_desbloqueado = true
	m.arrancar()
	m.jugador.vida = 1.0
	m.azar.guion([1, 1], [200.0, 0.0, 99.0, 0.0, 99.0])
	m.esperar(10.0)
	_cierto(not m.guerrero.esta_en_el_campo(), "su parte (2,45) lo tumba")
	_igual(otro.jugador.vida, 100.0 - 11.25 * RESTO_GUERRERO, "el compañero recibe solo su 75 %")
	var lineas := m.leer(Idioma.ES)
	_cierto(lineas.has("Has caído..."), "la caída se dice (%s)" % [lineas])
	_igual(m.combate.fase, CombateATB.Fase.EN_CURSO, "y el combate sigue")
	m.esperar(10.0)
	_igual(otro.jugador.vida, 100.0 - 11.25 * RESTO_GUERRERO - 15.0 * RESTO_GUERRERO, "sin líder, el golpe entero")
	_cierto(m.sin_tiradas_pendientes(), "el 坦克 cae: las tiradas justas")
	# Sin el efecto desbloqueado, no reparte.
	var n := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 5), false,
			[Vector2i(1, 3)] as Array[Vector2i], Jugador.CLASE_TANQUE)
	n.combate.elegir_lider(n.guerrero)
	n.arrancar()
	n.azar.guion([1], [200.0, 0.0, 99.0])
	n.esperar(10.0)
	_igual(n.personajes[1].jugador.vida, 100.0 - 15.0 * RESTO_GUERRERO, "sin el efecto desbloqueado, el compañero recibe todo")
	_igual(n.jugador.vida, 120.0, "y el 坦克, nada")

	# 荆棘盾兵 de líder en (0, 2) y un 战士 en (0, 0); slimes en (3, 0) y (7, 5), quietos. El odio base del 战士
	# pasa a 80: a 3 casillas, 80 − 15 = 65 (sin líder, 85); a 12, el mínimo, 50 % de 80 = 40 (sin líder, 50);
	# con 16 golpes, el tope, 3 × 80 = 240, − 15 = 225 (sin líder, 285). El del líder, el suyo.
	var s := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS], [Vector2i(3, 0), Vector2i(7, 5)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(0, 0)] as Array[Vector2i], Jugador.CLASE_ESCUDERO_ESPINAS)
	var escudero := s.guerrero
	var guerrero := s.personajes[1]
	var cerca := s.enemigos[0]
	var lejos := s.enemigos[1]
	for unidad in s.enemigos:
		unidad.velocidad = 5.0
	s.combate.elegir_lider(escudero)
	s.jugador.efecto_de_lider_desbloqueado = true
	s.arrancar()
	_igual(guerrero.odio_de_equipo, -20.0, "el compañero lleva −20 % de odio base")
	_igual(guerrero.odio_base_actual(), 80.0, "100 → 80")
	_igual(s.combate.odio_de(guerrero, cerca), 65.0, "a 3 casillas: 65")
	_igual(s.combate.odio_de(guerrero, lejos), 40.0, "a 12 casillas, el mínimo con la base del líder: 40")
	_igual(s.combate.odio_de(escudero, cerca), 175.0, "el del líder, sin cambiar: 200 − 25")
	for i in 16:
		s.combate.odio.registrar_golpe(guerrero, cerca)
	_igual(s.combate.odio_de(guerrero, cerca), 225.0, "con 16 golpes, el tope con la base del líder: 240 − 15")
	_igual(Idioma.unir(s.combate.textos_estado(guerrero), " | ")[Idioma.ES], "Efecto de líder: odio -20%", "el estado del compañero lo dice")
	_igual(Idioma.unir(s.combate.textos_estado(guerrero), " | ")[Idioma.ZH], "队长效果:嘲讽值-20%", "también en chino")
	_cierto(s.combate.textos_estado(escudero).is_empty(), "el del líder, nada")
	# Si cae el líder, se acaba: el 战士 se mueve a (0, 1) y, a 4 casillas, con sus 16 golpes vuelve al tope de
	# siempre: 300 − 20 = 280.
	s.esperar(5.0)
	s.jugador.vida = 0.0
	_cierto(s.combate.mover_personaje(guerrero, Vector2i(0, 1)), "el 战士 se mueve")
	_cierto(not escudero.esta_en_el_campo(), "el líder ha caído")
	_igual(guerrero.odio_de_equipo, 0.0, "y su efecto se acaba")
	_igual(s.combate.odio_de(guerrero, cerca), 280.0, "el odio vuelve a ser el de siempre")

	# 刺客 de líder, lejos (0, 5), con la pasiva 1 (+10 de crítico por capa) y luego la 2; un 战士 en (1, 3), al
	# lado del slime (1, 2), que no actúa. A los 5 s el 战士 pega: acierta (1) y es crítico (0 < 5): 60 × 50 % ×
	# 170 % × 0,75 = 38,25. El 刺客 responde sin tirar el acierto: 70 × 30 % = 21, sin crítico (99), × 0,75 =
	# 15,75; su pasiva 1 gana una capa; sube su odio; no gasta su acción ni gana energía.
	var a := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 5), false,
			[Vector2i(1, 3)] as Array[Vector2i], Jugador.CLASE_ASESINO)
	var asesino := a.guerrero
	var ca := asesino.clase as Asesino
	var amigo := a.personajes[1]
	var objetivo := a.enemigos[0]
	objetivo.velocidad = 5.0
	a.combate.elegir_lider(asesino)
	a.jugador.efecto_de_lider_desbloqueado = true
	a.jugador.pasiva_1_desbloqueada = true
	a.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	a.arrancar()
	a.esperar(5.0)
	a.leer(Idioma.ES)
	a.azar.guion([1], [0.0, 99.0])
	_cierto(a.combate.ordenar(amigo, Duelo.Accion.BASICO, objetivo), "el 战士 pega")
	_igual(objetivo.enemigo.vida, 200.0 - 38.25 - 15.75, "su crítico y la respuesta del 刺客")
	lineas = a.leer(Idioma.ES)
	_cierto(lineas.has(">> Efecto de líder: ¡Guerrero hace un crítico y tú rematas!") and lineas.has("¡Le haces 16 de daño a Slime!"),
			"registro (%s)" % [lineas])
	_igual(ca.capas_pasiva_1, 1, "cuenta para su pasiva 1")
	_igual(a.combate.odio.golpes_seguidos(asesino, objetivo), 1, "y para su odio")
	_cierto(asesino.lista(), "no gasta su acción")
	_igual(a.jugador.energia, 0.0, "ni le da energía")
	# A los 10 s, otra vez; ahora el 刺客 hace crítico (0 < 30, con la capa): 21 × 200 % × 0,75 = 31,5. Cuenta para
	# su 突破, pone su pasiva 2 en el slime y le quita la capa; y su crítico no hace responder a nadie.
	a.jugador.pasiva_2_desbloqueada = true
	a.jugador.poner_nivel(Jugador.Ranura.PASIVA_2, 1)
	a.esperar(5.0)
	a.azar.guion([1], [0.0, 0.0])
	a.combate.ordenar(amigo, Duelo.Accion.BASICO, objetivo)
	_igual(objetivo.enemigo.vida, 146.0 - 38.25 - 31.5, "su respuesta, crítica")
	_igual(a.jugador.asesino_criticos_seguidos, 1, "cuenta para su 突破")
	_igual(objetivo.enemigo.reduccion_de_su_dano, 15.0, "y para su pasiva 2")
	_igual(ca.capas_pasiva_1, 0, "el crítico le quita la capa")
	var respuestas := 0
	for linea in a.leer(Idioma.ES):
		if linea.begins_with(">> Efecto de líder"):
			respuestas += 1
	_igual(respuestas, 1, "una sola respuesta: su propio crítico no hace responder a nadie")
	_cierto(a.sin_tiradas_pendientes(), "respuesta del 刺客: las tiradas justas")
	# Si el crítico del compañero tumba al enemigo, no hay nada a lo que responder.
	var k := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS], [Vector2i(1, 2), Vector2i(7, 0)] as Array[Vector2i], Vector2i(0, 5), false,
			[Vector2i(1, 3)] as Array[Vector2i], Jugador.CLASE_ASESINO)
	for unidad in k.enemigos:
		unidad.velocidad = 5.0
	k.combate.elegir_lider(k.guerrero)
	k.jugador.efecto_de_lider_desbloqueado = true
	k.arrancar()
	k.enemigos[0].enemigo.vida = 1.0
	k.esperar(5.0)
	k.leer(Idioma.ES)
	k.azar.guion([1], [0.0])
	k.combate.ordenar(k.personajes[1], Duelo.Accion.BASICO, k.enemigos[0])
	_cierto(not k.enemigos[0].esta_en_el_campo(), "el crítico lo tumba")
	_cierto(not "\n".join(k.leer(Idioma.ES)).contains("Efecto de líder"), "y el 刺客 no responde")
	_cierto(k.sin_tiradas_pendientes(), "enemigo tumbado: las tiradas justas")
	# Sin el efecto desbloqueado, tampoco.
	var q := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 5), false,
			[Vector2i(1, 3)] as Array[Vector2i], Jugador.CLASE_ASESINO)
	q.enemigos[0].velocidad = 5.0
	q.combate.elegir_lider(q.guerrero)
	q.arrancar()
	q.esperar(5.0)
	q.azar.guion([1], [0.0])
	q.combate.ordenar(q.personajes[1], Duelo.Accion.BASICO, q.enemigos[0])
	_igual(q.enemigos[0].enemigo.vida, 200.0 - 38.25, "sin el efecto desbloqueado, solo el golpe del 战士")
	_cierto(q.sin_tiradas_pendientes(), "sin desbloquear: las tiradas justas")


func _probar_encuentros() -> void:
	_empezar("Encuentros por piso")
	_igual(Encuentros.avance("第一章", 0), 0.0, "primer piso: t = 0")
	_igual(Encuentros.avance("第一章", 5), 0.5, "piso 5: t = 0,5")
	_igual(Encuentros.avance("第一章", 10), 1.0, "último piso: t = 1")
	_igual(Encuentros.avance("第九章 阴", 0), 0.0, "第九章 (baja de 10 a 0): el primero que se juega es el 0 del juego")
	_igual(Encuentros.primer_piso("第八章"), 11, "el 第八章 empieza en el 11 del juego")
	_igual(Encuentros.ultimo_piso("第八章"), 21, "y acaba en el 21")
	_igual(Encuentros.avance("第八章", 16), 0.5, "第八章, piso 16: t = 0,5")
	# Combate normal: 1–4 en el primero, 5–8 en el último, subiendo de una en una; 50/25/15/10 %.
	var azar := AzarGuion.new()
	for caso: Array in [[0.0, 0.0, 1], [0.0, 99.9, 4], [0.1, 0.0, 1], [0.2, 0.0, 2], [0.4, 0.0, 3], [0.5, 0.0, 3],
			[0.5, 60.0, 4], [0.5, 80.0, 5], [0.5, 99.9, 6], [0.7, 0.0, 4], [0.9, 0.0, 5], [1.0, 0.0, 5], [1.0, 99.9, 8]]:
		azar.guion([], [caso[1]])
		_igual(Encuentros.cantidad_normal(azar, caso[0]), caso[2], "normal, t = %s, tirada %s" % [caso[0], caso[1]])
	# Élite: 1–4 (50/25/15/10 %) en todos los pisos; cada uno es élite con un % según cuántos salen.
	azar.guion([], [99.9])
	_igual(Encuentros.cantidad_elite(azar), 4, "élite: tirada 99,9 → 4")
	_igual(Encuentros.prob_elite(1, 0.3), 100.0, "si sale 1, es élite")
	for caso: Array in [[2, 0.0, 60.0], [3, 0.0, 25.0], [4, 0.0, 15.0], [2, 1.0, 15.0], [3, 1.0, 25.0], [4, 1.0, 60.0],
			[2, 0.5, 37.5], [3, 0.5, 25.0], [4, 0.5, 37.5]]:
		_igual(Encuentros.prob_elite(caso[0], caso[1]), caso[2], "élite: con %d, t = %s" % [caso[0], caso[1]])
	azar.guion([], [10.0, 70.0])
	_igual(Encuentros.cuales_son_elite(azar, 2, 0.0), [true, false] as Array[bool], "con 2 en el primer piso: 10 < 60 sí, 70 no")
	azar.guion([1], [99.0, 99.0])
	_igual(Encuentros.cuales_son_elite(azar, 2, 0.0), [false, true] as Array[bool], "si no sale ninguna, una al azar lo es")
	_igual(Encuentros.cuales_son_elite(azar, 1, 0.0), [true] as Array[bool], "si sale uno, es élite sin tirar")
	_cierto(azar.sin_guion == 0 and azar.enteros.is_empty() and azar.reales.is_empty(), "élites: tiradas justas")
	# Jefe: escolta normal (75 % → 25 %) o de élite (25 % → 75 %), con sus cantidades.
	_igual(Encuentros.prob_escolta_normal(0.0), 75.0, "escolta normal en el primer piso: 75 %")
	_igual(Encuentros.prob_escolta_normal(0.5), 50.0, "a mitad: 50 %")
	_igual(Encuentros.prob_escolta_normal(1.0), 25.0, "en el último: 25 %")
	_igual(Encuentros.pesos_escolta(false, 0.0), [50.0, 25.0, 15.0, 10.0] as Array[float], "escolta normal en el primer piso: 1–4 al 50/25/15/10 %")
	_igual(Encuentros.pesos_escolta(false, 0.5), [30.0, 20.0, 20.0, 30.0] as Array[float], "a mitad, cada % en línea recta")
	_igual(Encuentros.pesos_escolta(false, 1.0), [10.0, 15.0, 25.0, 50.0] as Array[float], "en el último: 10/15/25/50 %")
	_igual(Encuentros.pesos_escolta(true, 0.0), [70.0, 30.0] as Array[float], "escolta de élite en el primero: 1–2 al 70/30 %")
	_igual(Encuentros.pesos_escolta(true, 0.5), [50.0, 50.0] as Array[float], "a mitad: 50/50 %")
	azar.guion([], [74.9, 99.9])
	_igual(Encuentros.escolta(azar, 0.0), {"elite": false, "cantidad": 4}, "tirada 74,9 < 75: normal; 99,9: 4")
	azar.guion([], [75.0, 0.0])
	_igual(Encuentros.escolta(azar, 0.0), {"elite": true, "cantidad": 1}, "tirada 75: de élite; 0: 1")
	# Los nombres de cada capítulo (sección 章节; docs/ENEMIGOS.md).
	_igual(Encuentros.nombre_jefe_del_piso("第一章", 0), "哥布林王", "第一章, piso 0")
	_igual(Encuentros.nombre_jefe_del_piso("第一章", 5), "骷髅将军", "piso 5 (5 % 4 = 1)")
	_igual(Encuentros.nombre_jefe_del_piso("第一章", 7), "黑骑士", "piso 7")
	_igual(Encuentros.nombre_jefe_del_piso("第一章", 10), "魔王", "el último piso: el jefe final")
	_igual(Encuentros.nombre_jefe_del_piso("第九章 和", 9), "北方来的陌生人", "el jefe especial del 第九章 和 (su piso 1)")
	_igual(Encuentros.nombre_jefe_del_piso("第八章", 11), "骨王", "第八章, el primero de sus pisos")
	_igual(Encuentros.nombre_jefe_del_piso("第八章", 21), "魔神", "第八章, el último")
	azar.guion([2], [])
	_igual(Encuentros.nombre_normal(azar, "第一章"), "骷髅兵", "un normal del capítulo al azar")

	# Encuentros generados de verdad, en muchos pisos.
	var monstruos: Array = Datos.lista(Datos.S_CAPITULOS, "章节小怪")[0]
	var jefes: Array = Datos.lista(Datos.S_CAPITULOS, "章节头目")[0]
	var veces_uno := 0
	var problemas: Array[String] = []
	for semilla in 600:
		var normal_0 := Encuentros.generar(Azar.new(semilla), "第一章", 0, Encuentros.Tipo.NORMAL)
		if normal_0.enemigos.size() == 1:
			veces_uno += 1
		if normal_0.enemigos.size() < 1 or normal_0.enemigos.size() > 4 or normal_0.jefe != -1:
			problemas.append("normal piso 0: %d" % normal_0.enemigos.size())
		for enemigo in normal_0.enemigos:
			if enemigo.tipo != Enemigo.TIPO_NORMAL or not monstruos.has(enemigo.nombre):
				problemas.append("normal piso 0: " + enemigo.nombre)
		var normal_10 := Encuentros.generar(Azar.new(semilla), "第一章", 10, Encuentros.Tipo.NORMAL)
		if normal_10.enemigos.size() < 5 or normal_10.enemigos.size() > 8:
			problemas.append("normal piso 10: %d" % normal_10.enemigos.size())
		var elite := Encuentros.generar(Azar.new(semilla), "第一章", 5, Encuentros.Tipo.ELITE)
		var elites := 0
		for enemigo in elite.enemigos:
			if enemigo.tipo == Enemigo.TIPO_ELITE and enemigo.nombre.begins_with(Enemigo.PREFIJO_ELITE):
				elites += 1
		if elite.enemigos.size() < 1 or elite.enemigos.size() > 4 or elites < 1:
			problemas.append("élite: %d con %d élites" % [elite.enemigos.size(), elites])
		var jefe_3 := Encuentros.generar(Azar.new(semilla), "第一章", 3, Encuentros.Tipo.JEFE)
		var el_jefe := jefe_3.enemigos[jefe_3.jefe]
		var escala := 1.0 + 3 / 8.0
		if el_jefe.nombre != "黑骑士" or el_jefe.tipo != Enemigo.TIPO_JEFE or jefe_3.enemigos.size() < 2 or jefe_3.enemigos.size() > 5 \
				or el_jefe.vida_max < 50 * escala * 1.15 - TOLERANCIA or el_jefe.vida_max > 100 * escala * 1.30 + TOLERANCIA:
			problemas.append("jefe piso 3: %s %s %d %s" % [el_jefe.nombre, el_jefe.tipo, jefe_3.enemigos.size(), el_jefe.vida_max])
		var final := Encuentros.generar(Azar.new(semilla), "第一章", 10, Encuentros.Tipo.JEFE)
		var el_final := final.enemigos[final.jefe]
		if el_final.nombre != "魔王" or el_final.tipo != Enemigo.TIPO_JEFE_FINAL or el_final.nivel_ia != 5 \
				or el_final.vida_max < 50 * 2.25 * 1.65 - TOLERANCIA or el_final.vida_max > 100 * 2.25 * 1.80 + TOLERANCIA:
			problemas.append("jefe final: %s %s %d %s" % [el_final.nombre, el_final.tipo, el_final.nivel_ia, el_final.vida_max])
		var improvisado := Encuentros.generar(Azar.new(semilla), "第一章", 4, Encuentros.Tipo.JEFE_IMPROVISADO)
		if not jefes.has(improvisado.enemigos[improvisado.jefe].nombre) or improvisado.enemigos[improvisado.jefe].tipo != Enemigo.TIPO_JEFE:
			problemas.append("improvisado: " + improvisado.enemigos[improvisado.jefe].nombre)
	_igual(problemas, [] as Array[String], "600 semillas: cantidades, tipos, nombres y subidas como manda la tabla")
	_entre(veces_uno / 600.0, 0.44, 0.56, "en el primer piso, 1 enemigo la mitad de las veces")
	# El 魔神 (2×2) sale en las dos últimas columnas, con sus 4 casillas.
	var demonio := Encuentros.generar(Azar.new(1), "第三章", 10, Encuentros.Tipo.JEFE)
	_igual(demonio.enemigos[demonio.jefe].nombre, "魔神", "el jefe final del 第三章 es el 魔神")
	var combate := CombateATB.new(Azar.new(2))
	combate.anadir_personaje(Jugador.crear(Jugador.CLASE_GUERRERO))
	var unidades := combate.anadir_enemigos(demonio.enemigos, 10)
	var el_dios := unidades[demonio.jefe]
	_igual(el_dios.tamano, Vector2i(2, 2), "el 魔神 ocupa 2×2")
	var en_su_sitio := true
	for unidad in unidades:
		for casilla in unidad.casillas():
			if casilla.x < 6 or combate.campo.ocupante(casilla) != unidad:
				en_su_sitio = false
	_cierto(en_su_sitio, "todos en las dos últimas columnas, cada uno en sus casillas")


func _probar_combates_atb_al_azar() -> void:
	_empezar("Tiempo real: combates enteros simulados con semilla")
	var capitulos: Array = Datos.lista(Datos.S_CAPITULOS, "章节列表")
	var tipos: Array[int] = [Encuentros.Tipo.NORMAL, Encuentros.Tipo.ELITE, Encuentros.Tipo.JEFE, Encuentros.Tipo.JEFE_IMPROVISADO]
	var multiplicadores: Array = Datos.lista_atb(Datos.A_TIEMPO, "时间倍率")
	var cuentas := {"combates": 0, "victorias": 0, "derrotas": 0, "forzadas": 0, "mensajes": 0, "huecos": 0, "ordenes": 0}
	var habilidades_usadas := {}
	var niveles := {}
	var problemas: Array[String] = []
	var uso := RegEx.new()
	uso.compile("使用了【(.+?)】！")
	for semilla in 150:
		var registro := _combate_atb_simulado(semilla, capitulos[semilla % capitulos.size()], tipos[semilla % tipos.size()],
				float(multiplicadores[semilla % multiplicadores.size()]), 0.5)
		cuentas["combates"] += 1
		cuentas["mensajes"] += registro["mensajes"].size()
		cuentas["ordenes"] += registro["ordenes"]
		for texto: Dictionary in registro["mensajes"]:
			for codigo in Idioma.CODIGOS:
				if not texto.has(codigo) or (texto[codigo] as String).is_empty() or (texto[codigo] as String).contains("{"):
					cuentas["huecos"] += 1
			var hallazgo := uso.search(texto[Idioma.ZH])
			if hallazgo != null:
				habilidades_usadas[hallazgo.get_string(1)] = true
		for nivel: int in registro["niveles"]:
			niveles[nivel] = true
		problemas.append_array(registro["problemas"])
		if registro["victoria"]:
			cuentas["victorias"] += 1
		else:
			cuentas["derrotas"] += 1
		if registro["forzada"]:
			cuentas["forzadas"] += 1
	_igual(problemas, [] as Array[String], "150 combates: terminan, sin estados imposibles")
	_cierto(cuentas["victorias"] > 0 and cuentas["derrotas"] > 0, "hubo victorias y derrotas (%d / %d)" % [cuentas["victorias"], cuentas["derrotas"]])
	_cierto(cuentas["forzadas"] > 0, "hubo derrotas de guion que llegaron al 剧情杀 (%d)" % cuentas["forzadas"])
	_igual(cuentas["huecos"], 0, "ningún mensaje con huecos o sin algún idioma (de %d)" % cuentas["mensajes"])
	_cierto(habilidades_usadas.size() >= 12, "los enemigos usaron casi todas sus habilidades (%d de 13)" % habilidades_usadas.size())
	_igual(niveles.size(), 5, "salieron los cinco niveles de IA")
	print("    %d combates, %d victorias, %d derrotas de guion, %d órdenes, %d mensajes" % [cuentas["combates"], cuentas["victorias"],
			cuentas["forzadas"], cuentas["ordenes"], cuentas["mensajes"]])
	# La misma semilla da el mismo combate, vaya el reloj a la velocidad que vaya.
	var lento := _combate_atb_simulado(5, "第二章", Encuentros.Tipo.NORMAL, 1.0, 1.0 / 60.0)
	var rapido := _combate_atb_simulado(5, "第二章", Encuentros.Tipo.NORMAL, 3.0, 1.0)
	_cierto(lento["mensajes"].size() > 5, "el combate de la semilla 5 tiene algo que contar")
	_igual(rapido["mensajes"], lento["mensajes"], "misma semilla, mismo combate (a ×1 en pasos de 1/60 s y a ×3 en pasos de 1 s)")
	_igual(rapido["tiempo"], lento["tiempo"], "y acaba en el mismo segundo")


func _probar_combates_atb_en_equipo() -> void:
	_empezar("Tiempo real: combates enteros con equipo (2 a 4 战士) y semilla")
	var capitulos: Array = Datos.lista(Datos.S_CAPITULOS, "章节列表")
	var tipos: Array[int] = [Encuentros.Tipo.NORMAL, Encuentros.Tipo.ELITE, Encuentros.Tipo.JEFE, Encuentros.Tipo.JEFE_IMPROVISADO]
	var multiplicadores: Array = Datos.lista_atb(Datos.A_TIEMPO, "时间倍率")
	var cuentas := {"combates": 0, "victorias": 0, "derrotas": 0, "mensajes": 0, "huecos": 0, "ordenes": 0, "con_caidos": 0,
			"con_lider": 0, "varios_objetivos": 0}
	var por_tamano := {2: 0, 3: 0, 4: 0}
	var problemas: Array[String] = []
	for i in 120:
		var semilla := 1000 + i
		var equipo := 2 + i % 3
		var registro := _combate_atb_simulado(semilla, capitulos[i % capitulos.size()], tipos[i % tipos.size()],
				float(multiplicadores[i % multiplicadores.size()]), 0.5, equipo)
		cuentas["combates"] += 1
		por_tamano[equipo] += 1
		cuentas["mensajes"] += registro["mensajes"].size()
		cuentas["ordenes"] += registro["ordenes"]
		for texto: Dictionary in registro["mensajes"]:
			for codigo in Idioma.CODIGOS:
				if not texto.has(codigo) or (texto[codigo] as String).is_empty() or (texto[codigo] as String).contains("{"):
					cuentas["huecos"] += 1
		problemas.append_array(registro["problemas"])
		cuentas["victorias" if registro["victoria"] else "derrotas"] += 1
		if registro["siguio_con_caidos"]:
			cuentas["con_caidos"] += 1
		if registro["bono_de_lider"] > 0.0:
			cuentas["con_lider"] += 1
		if registro["objetivos"] > 1:
			cuentas["varios_objetivos"] += 1
	_igual(problemas, [] as Array[String], "120 combates en equipo: terminan, sin estados imposibles")
	_igual(por_tamano, {2: 40, 3: 40, 4: 40}, "40 de cada tamaño")
	_cierto(cuentas["victorias"] > 0 and cuentas["derrotas"] > 0, "hubo victorias y derrotas (%d / %d)" % [cuentas["victorias"], cuentas["derrotas"]])
	_cierto(cuentas["con_caidos"] > 0, "combates que siguieron tras caer un personaje (%d)" % cuentas["con_caidos"])
	_cierto(cuentas["con_lider"] > 0, "combates en los que el efecto de líder llegó a los compañeros (%d)" % cuentas["con_lider"])
	_cierto(cuentas["varios_objetivos"] > 0, "combates en los que los enemigos fueron a por personajes distintos (%d)" % cuentas["varios_objetivos"])
	_igual(cuentas["huecos"], 0, "ningún mensaje con huecos o sin algún idioma (de %d)" % cuentas["mensajes"])
	print("    %d combates en equipo, %d victorias, %d siguieron tras una caída, %d con efecto de líder, %d con varios objetivos, %d órdenes" % [
			cuentas["combates"], cuentas["victorias"], cuentas["con_caidos"], cuentas["con_lider"], cuentas["varios_objetivos"], cuentas["ordenes"]])
	# La misma semilla da el mismo combate en equipo, vaya el reloj como vaya.
	var lento := _combate_atb_simulado(1005, "第二章", Encuentros.Tipo.NORMAL, 1.0, 1.0 / 60.0, 3)
	var rapido := _combate_atb_simulado(1005, "第二章", Encuentros.Tipo.NORMAL, 3.0, 1.0, 3)
	_cierto(lento["mensajes"].size() > 5, "el combate en equipo de la semilla 1005 tiene algo que contar")
	_igual(rapido["mensajes"], lento["mensajes"], "misma semilla, mismo combate en equipo (a ×1 en pasos de 1/60 s y a ×3 en pasos de 1 s)")
	_igual(rapido["tiempo"], lento["tiempo"], "y acaba en el mismo segundo")


## Fase 9: combates enteros con equipos de varias clases (también repetidas: es para probar), uno de ellos de
## líder, con el efecto desbloqueado en dos de cada tres semillas. Lo nuevo de la fase tiene que salir.
func _probar_combates_atb_varias_clases() -> void:
	_empezar("Tiempo real: combates enteros con equipos de varias clases y semilla")
	var capitulos: Array = Datos.lista(Datos.S_CAPITULOS, "章节列表")
	var tipos: Array[int] = [Encuentros.Tipo.NORMAL, Encuentros.Tipo.ELITE, Encuentros.Tipo.JEFE, Encuentros.Tipo.JEFE_IMPROVISADO]
	var multiplicadores: Array = Datos.lista_atb(Datos.A_TIEMPO, "时间倍率")
	# Las cuatro portadas (no las del Registro: ahí sigue la de prueba de _probar_registro()).
	var clases: Array[String] = [Jugador.CLASE_GUERRERO, Jugador.CLASE_TANQUE, Jugador.CLASE_ASESINO, Jugador.CLASE_ESCUDERO_ESPINAS]
	var cuentas := {"combates": 0, "victorias": 0, "derrotas": 0, "mensajes": 0, "huecos": 0, "ordenes": 0, "odio_del_lider": 0}
	var por_clase := {}
	var lideres := {}
	var problemas: Array[String] = []
	# Lo que tiene que verse en el registro (el chino de cada aviso).
	var marcas := {
		"el escudo se acaba por tiempo": "护盾的时间到了",
		"la habilidad 2 del 坦克 se pierde a los 10 s": "秒内没有受到伤害",
		"la pasiva 2 del 刺客 se queda en el enemigo": "的节奏！它",
		"la habilidad 2 del 荆棘盾兵 se acaba": "的防御力加成结束了",
		"la definitiva del 坦克, en área": "你使用了【护盾冲击】！",
		"el escudo del 荆棘盾兵 estalla": "护盾碎了！碎片扎向了敌人！",
		"el 坦克 líder se queda su parte": "队长效果：你替",
		"el 刺客 líder responde a un crítico": "打出了暴击，你跟上一击！",
	}
	var vistas := {}
	var azar_de_clases := Azar.new(77)
	for i in 160:
		var semilla := 2000 + i
		var equipo := 2 + i % 3
		var de_este: Array[String] = []
		for j in equipo:
			de_este.append(clases[azar_de_clases.entero(0, clases.size() - 1)])
		var registro := _combate_atb_simulado(semilla, capitulos[i % capitulos.size()], tipos[i % tipos.size()],
				float(multiplicadores[i % multiplicadores.size()]), 0.5, equipo, de_este)
		cuentas["combates"] += 1
		cuentas["mensajes"] += registro["mensajes"].size()
		cuentas["ordenes"] += registro["ordenes"]
		for clase in de_este:
			por_clase[clase] = por_clase.get(clase, 0) + 1
		if registro["lider_activo"] != "":
			lideres[registro["lider_activo"]] = lideres.get(registro["lider_activo"], 0) + 1
		if registro["odio_de_equipo"] < 0.0:
			cuentas["odio_del_lider"] += 1
		for texto: Dictionary in registro["mensajes"]:
			for codigo in Idioma.CODIGOS:
				if not texto.has(codigo) or (texto[codigo] as String).is_empty() or (texto[codigo] as String).contains("{"):
					cuentas["huecos"] += 1
			for nombre: String in marcas:
				if (texto[Idioma.ZH] as String).contains(marcas[nombre]):
					vistas[nombre] = vistas.get(nombre, 0) + 1
		problemas.append_array(registro["problemas"])
		cuentas["victorias" if registro["victoria"] else "derrotas"] += 1
	_igual(problemas, [] as Array[String], "160 combates con varias clases: terminan, sin estados imposibles")
	_cierto(cuentas["victorias"] > 0 and cuentas["derrotas"] > 0, "hubo victorias y derrotas (%d / %d)" % [cuentas["victorias"], cuentas["derrotas"]])
	_igual(cuentas["huecos"], 0, "ningún mensaje con huecos o sin algún idioma (de %d)" % cuentas["mensajes"])
	for clase in clases:
		_cierto(por_clase.get(clase, 0) > 0 and lideres.get(clase, 0) > 0, "%s jugó (%d) y fue líder con su efecto (%d)" % [clase, por_clase.get(clase, 0), lideres.get(clase, 0)])
	_cierto(cuentas["odio_del_lider"] > 0, "el 荆棘盾兵 líder bajó el odio de sus compañeros (%d combates)" % cuentas["odio_del_lider"])
	for nombre: String in marcas:
		# La definitiva del 坦克 casi no sale al azar: hacen falta a la vez 100 de energía y un escudo, que dura
		# 15 s y los enemigos rompen enseguida (es al que más van). La prueban las áreas, a mano.
		if marcas[nombre] == "你使用了【护盾冲击】！":
			continue
		_cierto(vistas.get(nombre, 0) > 0, "se vio: %s (%d)" % [nombre, vistas.get(nombre, 0)])
	print("    %d combates con varias clases, %d victorias, %d órdenes, %d mensajes; vistos: %s" % [cuentas["combates"], cuentas["victorias"],
			cuentas["ordenes"], cuentas["mensajes"], vistas])
	# La misma semilla da el mismo combate con las cuatro clases, vaya el reloj como vaya.
	var las_cuatro: Array[String] = [Jugador.CLASE_TANQUE, Jugador.CLASE_ASESINO, Jugador.CLASE_ESCUDERO_ESPINAS, Jugador.CLASE_GUERRERO]
	var lento := _combate_atb_simulado(2005, "第二章", Encuentros.Tipo.NORMAL, 1.0, 1.0 / 60.0, 4, las_cuatro)
	var rapido := _combate_atb_simulado(2005, "第二章", Encuentros.Tipo.NORMAL, 3.0, 1.0, 4, las_cuatro)
	_cierto(lento["mensajes"].size() > 5, "el combate de las cuatro clases de la semilla 2005 tiene algo que contar")
	_igual(rapido["mensajes"], lento["mensajes"], "misma semilla, mismo combate con las cuatro clases (×1 en pasos de 1/60 s y ×3 en pasos de 1 s)")
	_igual(rapido["tiempo"], lento["tiempo"], "y acaba en el mismo segundo")


## Fase 10: un 前线装甲 en (0, 2) y un slime al lado, en (1, 2), tan lento que no actúa (100 s), con 100 de
## energía y listo (velocidad 90: 5,556 s → 5,60).
func _banco_blindado() -> BancoATB:
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[] as Array[Vector2i], Jugador.CLASE_BLINDADO)
	b.enemigos[0].velocidad = 5.0
	b.arrancar()
	b.jugador.energia = 100.0
	b.esperar(5.6)
	b.leer(Idioma.ES)
	return b


## Fase 10: el 前线装甲 (avanzada del 坦克) en tiempo real: el 转职 con los stats fijos, sus datos y la habilidad 1.
func _probar_blindado() -> void:
	_empezar("前线装甲: 转职, datos y la habilidad 1 (蓄力冲击)")
	var fila := Datos.tabla_atb(Datos.A_HABILIDADES, Jugador.CLASE_BLINDADO)
	_igual(fila["护盾持续秒数"], 15.0, "su escudo dura 15 s, como el del 坦克")
	_igual(fila["大招选择秒数"], 7.0, "tras la definitiva, 7 s para la 1 o la 2")
	_igual(fila["进阶防御力起点"], 150.0, "pasiva avanzada: por encima de 150 (el PDF)")
	_igual(fila["进阶每多少防御力"], 15.0, "cada 15 (el PDF)")
	var del_lider := Datos.tabla_atb(Datos.A_LIDER, Jugador.CLASE_BLINDADO)
	_igual(del_lider["防御力起点"], 150.0, "efecto de líder: por encima de 150")
	_igual(del_lider["每多少防御力"], 10.0, "cada 10")
	_igual(del_lider["每次加成"], 1.0, "+1 de defensa")
	_cierto((Datos.atb[Datos.A_LIDER]["出处"] as Dictionary).has(Jugador.CLASE_BLINDADO), "队长效果 / 前线装甲 tiene su referencia")
	_cierto((Datos.atb[Datos.A_EVOLUCION]["出处"] as Dictionary).has(Jugador.CLASE_BLINDADO), "转职固定数值 / 前线装甲 tiene su referencia")
	# El 转职: del 坦克 (120 / 40 / 80) a los fijos del PDF, 100 / 45 / 100 (no los % de 转职数值改动: 96 / 32 / 120).
	var j := Jugador.crear(Jugador.CLASE_BLINDADO)
	_igual(j.clase, Jugador.CLASE_BLINDADO, "se crea como 前线装甲")
	_igual(j.vida_max_base, 100.0, "vida base fija: 100")
	_igual(j.ataque_base, 45.0, "ataque base fijo: 45")
	_igual(j.defensa_base, 100.0, "defensa base fija: 100")
	_igual(j.ataque, 45.0, "el ataque, sin extras, igual")
	_igual(j.defensa, 100.0, "la defensa, sin extras, igual")
	_igual(j.vida, 100.0, "la vida baja lo mismo que la máxima (120 → 100)")
	_igual(j.energia_por_basico, 20.0, "el básico da 20 de energía (进阶职业_普攻获得能量)")
	_igual(j.valores_habilidad, [50.0, 25.0, 10.0, 20.0, 0.0, 0.0] as Array[float], "con la tabla de niveles del 前线装甲")
	var con_extras := Jugador.crear(Jugador.CLASE_TANQUE)
	con_extras.extra_defensa = 10.0
	con_extras.vida = 60.0
	con_extras.evolucionar(Jugador.CLASE_BLINDADO)
	_igual(con_extras.defensa, 110.0, "los extras se quedan: 100 + 10")
	_igual(con_extras.vida, 40.0, "con 60 de vida, 60 − 20 = 40")
	var escudero := Jugador.crear(Jugador.CLASE_ESCUDERO_ESPINAS)
	_igual(escudero.defensa_base, 100.0, "el 荆棘盾兵 sigue con sus % (80 × 1,25)")

	# Sin nada: escudo (20 % de 100) y 25 de energía; el golpe queda pendiente para el turno siguiente.
	var b := _banco_blindado()
	var u := b.guerrero
	var f := u.clase as BlindadoDeVanguardia
	var slime := b.enemigos[0]
	_cierto(not b.combate.necesita_objetivo(u, Duelo.Accion.HABILIDAD_1), "sin nada, la habilidad 1 es sobre sí mismo")
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1), "蓄力冲击")
	_igual(b.jugador.escudo, 20.0, "20 de escudo")
	_igual(b.jugador.energia, 75.0, "gasta 25 de energía")
	_cierto(f.golpe_pendiente, "el golpe queda pendiente")
	_igual(f.segundos_escudo, 15.0, "el escudo dura 15 s")
	_igual(b.leer(Idioma.ZH), ["你使用了【蓄力冲击】！获得了20点护盾，开始蓄力（下个回合由你选一个敌人出手）"] as Array[String], "su aviso")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH],
			"【蓄力冲击】蓄力中(下个回合由你选一个敌人出手;移动会失去蓄力) | 护盾:还剩15秒", "su estado")
	_cierto(not b.combate.puede_actuar(u), "y se enfría")
	for accion: int in [Duelo.Accion.BASICO, Duelo.Accion.HABILIDAD_2, Duelo.Accion.DEFINITIVA]:
		_cierto(not b.combate.accion_disponible(u, accion), "con el golpe pendiente, la acción %d no se puede" % accion)
	_cierto(b.combate.accion_disponible(u, Duelo.Accion.HABILIDAD_1) and b.combate.necesita_objetivo(u, Duelo.Accion.HABILIDAD_1),
			"solo soltar el golpe, contra un enemigo")
	b.esperar(5.6)
	_cierto(b.combate.puede_actuar(u), "al acabar el enfriamiento queda listo")
	_cierto(f.golpe_pendiente, "con el golpe pendiente: no sale solo")
	_cierto(not b.combate.ordenar(u, Duelo.Accion.BASICO, slime), "no puede usar el básico")
	_cierto(not b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1), "ni soltarlo sin enemigo")
	_cierto(b.sin_tiradas_pendientes(), "nada de eso tira dados")
	# Lo suelta: 100 × 25 % × (1 + 20 × 1 %) = 30, que la defensa del slime deja en 22,5. No puede ser crítico.
	b.azar.guion([1], [50.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1, slime), "lo suelta contra el slime")
	_igual(slime.enemigo.vida, 177.5, "30 × 0,75 = 22,5")
	_igual(b.leer(Idioma.ZH), ["【蓄力冲击】出手！（护盾还有20点，伤害+20%）", "对史莱姆造成了22点伤害！"] as Array[String], "con el escudo que le queda")
	_cierto(not f.golpe_pendiente and not b.combate.puede_actuar(u), "se gasta y vuelve a enfriarse")
	_igual(b.jugador.energia, 75.0, "soltarlo no gasta energía")
	_cierto(b.sin_tiradas_pendientes(), "golpe de la habilidad 1: las tiradas justas")

	# Si falla, se pierde (como en eljuego.py).
	var fa := _banco_blindado()
	fa.combate.ordenar(fa.guerrero, Duelo.Accion.HABILIDAD_1)
	fa.esperar(5.6)
	fa.leer(Idioma.ES)
	fa.azar.guion([100], [])
	_cierto(fa.combate.ordenar(fa.guerrero, Duelo.Accion.HABILIDAD_1, fa.enemigos[0]), "lo suelta y falla (100 > 80)")
	_cierto(not (fa.guerrero.clase as BlindadoDeVanguardia).golpe_pendiente, "y el golpe se pierde")
	_igual(fa.enemigos[0].enemigo.vida, 200.0, "sin daño")
	_cierto(fa.sin_tiradas_pendientes(), "fallo: las tiradas justas")

	# Moverse con el golpe pendiente lo pierde; el escudo se queda.
	var m := _banco_blindado()
	m.combate.ordenar(m.guerrero, Duelo.Accion.HABILIDAD_1)
	m.esperar(5.6)
	m.leer(Idioma.ES)
	_cierto(m.combate.destinos(m.guerrero).has(Vector2i(0, 1)), "con el golpe pendiente puede moverse")
	_cierto(m.combate.mover_personaje(m.guerrero, Vector2i(0, 1)), "se mueve")
	_cierto(not (m.guerrero.clase as BlindadoDeVanguardia).golpe_pendiente, "y pierde la carga")
	_igual(m.leer(Idioma.ES), ["Vas a la columna 1, fila 2.", ">> Te has movido: pierdes la carga de【Impacto Cargado】."] as Array[String], "con su aviso")
	_igual(m.jugador.escudo, 20.0, "el escudo se queda")
	_cierto(not m.combate.puede_actuar(m.guerrero), "moverse gasta la acción")

	# Sin los 25 de energía no se usa (ni gasta nada).
	var sin := _banco_blindado()
	sin.jugador.energia = 24.0
	_cierto(not sin.combate.ordenar(sin.guerrero, Duelo.Accion.HABILIDAD_1), "con 24 de energía, no")
	_igual(sin.leer(Idioma.ZH), [">> 能量不足!（需要25点）"] as Array[String], "con el aviso del original")
	_cierto(sin.combate.puede_actuar(sin.guerrero) and sin.jugador.escudo == 0.0, "sin gastar la acción ni ganar escudo")


## Fase 10: la habilidad 2 (勾践式, cargas) y el 格挡 de la pasiva 2.
func _probar_blindado_cargas() -> void:
	_empezar("前线装甲: la habilidad 2 (勾践式) y el 格挡")
	var b := _banco_blindado()
	var u := b.guerrero
	var f := u.clase as BlindadoDeVanguardia
	var slime := b.enemigos[0]
	b.jugador.pasiva_2_desbloqueada = true
	b.jugador.poner_nivel(Jugador.Ranura.PASIVA_2, 1)
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2), "勾践式")
	_igual(f.cargas, 1, "una carga")
	_igual(b.jugador.energia, 100.0, "sin gastar energía")
	_igual(b.leer(Idioma.ZH), ["你使用了【勾践式】！蓄力（现在蓄了1次）。下个回合只能用【蓄力冲击】（放出去）或者【勾践式】（继续蓄力）"] as Array[String], "su aviso")
	_cierto(b.combate.destinos(u).is_empty(), "cargando no puede moverse")
	_cierto(not b.combate.mover_personaje(u, Vector2i(0, 1)), "ni aunque se lo manden")
	_cierto(not b.combate.accion_disponible(u, Duelo.Accion.BASICO), "ni usar el básico")
	_cierto(not b.combate.accion_disponible(u, Duelo.Accion.DEFINITIVA) and not b.combate.definitiva_disponible(u),
			"ni la definitiva, aunque tenga 100 de energía")
	_cierto(b.combate.accion_disponible(u, Duelo.Accion.HABILIDAD_1) and b.combate.necesita_objetivo(u, Duelo.Accion.HABILIDAD_1),
			"la 1 suelta las cargas contra un enemigo")
	_cierto(b.combate.accion_disponible(u, Duelo.Accion.HABILIDAD_2), "y la 2 sigue cargando")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "蓄力×1(只能用【蓄力冲击】放出去、【勾践式】继续蓄力) | 你打不动我你信吗?:格挡5点",
			"su estado, con el 格挡 de la pasiva 2 a nivel 1")
	# 格挡: el golpe de 20 deja 20 × 0,6 = 12 tras su defensa de 100; para 5 y le quita 7.
	var duelo := b.combate.duelo_entre(u, slime)
	b.azar.guion([1], [99.0])
	_igual(duelo.atacar_jugador(20.0), 7.0, "格挡: 12 − 5 = 7")
	_igual(b.jugador.vida, 93.0, "le quita 7")
	_igual(b.leer(Idioma.ZH), ["格挡了5点伤害！", "你受到了7点伤害！"] as Array[String], "con el aviso del original, antes del daño")
	b.azar.guion([1], [99.0])
	_igual(duelo.atacar_jugador(5.0), 0.0, "un golpe de 3 se para entero")
	_igual(b.jugador.vida, 93.0, "sin daño")
	_igual(b.leer(Idioma.ZH), ["格挡了3点伤害！", "你受到了0点伤害！"] as Array[String], "para solo lo que hay")
	var ia := IAEnemigo.new(duelo)
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.GOLPE), 4.0, "la IA cuenta el 格挡: 15 × 0,6 − 5 = 4")
	# Otra carga y soltarlas: 100 × (10 + 15 × 2) % = 40, que la defensa del slime deja en 30. Si falla, se quedan.
	b.esperar(5.6)
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2), "otra carga")
	_igual(f.cargas, 2, "dos")
	b.esperar(5.6)
	b.leer(Idioma.ES)
	b.azar.guion([100], [])
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1, slime), "las suelta y falla")
	_igual(f.cargas, 2, "y se quedan")
	_igual(b.leer(Idioma.ZH), ["你使用了【蓄力冲击】！把蓄了2次的力放出去！", "……但是落空了！", ">> 没打中，蓄的力还在（下个回合还是只能用【蓄力冲击】、【勾践式】）。"] as Array[String],
			"con los avisos del original")
	b.esperar(5.6)
	b.azar.guion([1], [50.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1, slime), "las suelta otra vez")
	_igual(slime.enemigo.vida, 170.0, "40 × 0,75 = 30")
	_igual(f.cargas, 0, "y se gastan")
	_igual(f.bloqueo(b.combate.duelo_propio(u)), 0.0, "sin carga, sin 格挡")
	_igual(ia.dano_al_jugador(HabilidadesEnemigo.GOLPE), 15.0 * 0.6, "y la IA ya no lo cuenta")
	_cierto(b.sin_tiradas_pendientes(), "cargas: las tiradas justas")
	# Con el golpe de la 1 pendiente también para (a nivel 5, 10 puntos); sin la pasiva 2, nada.
	var p := _banco_blindado()
	p.jugador.pasiva_2_desbloqueada = true
	p.jugador.poner_nivel(Jugador.Ranura.PASIVA_2, 5)
	p.combate.ordenar(p.guerrero, Duelo.Accion.HABILIDAD_1)
	_igual((p.guerrero.clase as BlindadoDeVanguardia).bloqueo(p.combate.duelo_propio(p.guerrero)), 10.0, "con el golpe pendiente, a nivel 5 para 10")
	var sin_pasiva := _banco_blindado()
	sin_pasiva.combate.ordenar(sin_pasiva.guerrero, Duelo.Accion.HABILIDAD_2)
	_igual((sin_pasiva.guerrero.clase as BlindadoDeVanguardia).bloqueo(sin_pasiva.combate.duelo_propio(sin_pasiva.guerrero)), 0.0, "sin la pasiva 2, nada")


## Fase 10: la definitiva (憋坨大的): sin enfriamiento, 7 s para la 1 o la 2, el escudo que sustituye al de antes.
func _probar_blindado_definitiva() -> void:
	_empezar("前线装甲: la definitiva (憋坨大的)")
	var b := _banco_blindado()
	var u := b.guerrero
	var f := u.clase as BlindadoDeVanguardia
	var slime := b.enemigos[0]
	b.jugador.escudo = 30.0
	_cierto(b.combate.ordenar(u, Duelo.Accion.DEFINITIVA), "憋坨大的")
	_igual(b.jugador.escudo, 20.0, "el escudo pasa a ser el suyo (20 % de 100), no 30 + 20")
	_igual(b.jugador.energia, 0.0, "gasta toda la energía")
	_igual(f.segundos_definitiva, 7.0, "7 s para la 1 o la 2")
	_igual(f.segundos_escudo, 15.0, "su escudo dura 15 s")
	_cierto(b.combate.puede_actuar(u) and u.enfriamiento == 0.0, "sin enfriamiento: sigue listo")
	_igual(b.leer(Idioma.ZH), ["你使用了【憋坨大的】！获得了20点护盾。接下来7秒内：【蓄力冲击】不用蓄力直接出手（不耗能量），【勾践式】一次蓄2次力",
			">> 原来的30点护盾被新的护盾替换了。"] as Array[String], "sus avisos")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH],
			"憋坨大的:还剩7秒,【蓄力冲击】直接出手、【勾践式】蓄2次 | 护盾:还剩15秒", "su estado")
	_cierto(b.combate.necesita_objetivo(u, Duelo.Accion.HABILIDAD_1), "la 1 va contra un enemigo")
	# A los 2 s, la 1: escudo de siempre (20 → 40) y golpe al momento: 100 × 25 % × 1,4 = 35, 26,25 tras la defensa.
	b.esperar(2.0)
	b.azar.guion([1], [50.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1, slime), "蓄力冲击 al momento")
	_igual(b.jugador.escudo, 40.0, "el escudo de la 1 sí se suma")
	_igual(slime.enemigo.vida, 200.0 - 26.25, "35 × 0,75")
	_igual(b.jugador.energia, 0.0, "sin gastar energía")
	_cierto(not f.golpe_pendiente and f.segundos_definitiva == 0.0, "nada pendiente")
	_cierto(not b.combate.puede_actuar(u), "y ahora sí se enfría")
	_igual(b.leer(Idioma.ZH), ["你使用了【蓄力冲击】！获得了20点护盾。憋坨大的：不用蓄力，直接出手！", "【蓄力冲击】出手！（护盾还有40点，伤害+40%）",
			"对史莱姆造成了26点伤害！"] as Array[String], "con los avisos del original")
	_cierto(b.sin_tiradas_pendientes(), "definitiva y la 1: las tiradas justas")

	# La 2: dos cargas de golpe.
	var c := _banco_blindado()
	var fc := c.guerrero.clase as BlindadoDeVanguardia
	c.combate.ordenar(c.guerrero, Duelo.Accion.DEFINITIVA)
	c.leer(Idioma.ES)
	_cierto(c.combate.ordenar(c.guerrero, Duelo.Accion.HABILIDAD_2), "勾践式 tras la definitiva")
	_igual(fc.cargas, 2, "2 cargas de golpe")
	_igual(c.leer(Idioma.ZH), ["你使用了【勾践式】！憋坨大的：一次蓄了2次力（现在蓄了2次）"] as Array[String], "con su aviso")
	_igual(fc.segundos_definitiva, 0.0, "y se gasta")

	# Sin escudo de antes, sin el aviso de sustituirlo. Si pasan los 7 s, se pierde y sigue listo.
	var t := _banco_blindado()
	var ft := t.guerrero.clase as BlindadoDeVanguardia
	t.combate.ordenar(t.guerrero, Duelo.Accion.DEFINITIVA)
	_igual(t.leer(Idioma.ES).size(), 1, "sin escudo de antes, un solo aviso")
	t.esperar(6.95)
	_igual(ft.segundos_definitiva, 0.05, "a los 6,95 s sigue")
	_igual(t.leer(Idioma.ES), [] as Array[String], "sin avisos")
	t.esperar(0.05)
	_igual(ft.segundos_definitiva, 0.0, "a los 7 s se pierde")
	_igual(t.leer(Idioma.ZH), [">> 7秒内没有用【蓄力冲击】或【勾践式】，【憋坨大的】的效果没了。"] as Array[String], "con su aviso")
	_cierto(t.combate.puede_actuar(t.guerrero), "y sigue listo")
	_cierto(not t.combate.necesita_objetivo(t.guerrero, Duelo.Accion.HABILIDAD_1), "la 1 vuelve a ser la de siempre")
	_igual(t.jugador.escudo, 20.0, "el escudo se queda")

	# Hacer otra cosa en los 7 s (el básico, moverse) pierde el efecto.
	var o := _banco_blindado()
	var fo := o.guerrero.clase as BlindadoDeVanguardia
	o.combate.ordenar(o.guerrero, Duelo.Accion.DEFINITIVA)
	o.leer(Idioma.ES)
	o.azar.guion([100], [])
	_cierto(o.combate.ordenar(o.guerrero, Duelo.Accion.BASICO, o.enemigos[0]), "el básico en los 7 s")
	_igual(o.leer(Idioma.ZH).back(), ">> 你没有用【蓄力冲击】或【勾践式】，【憋坨大的】的效果没了。", "pierde el efecto, con aviso")
	_cierto(fo.segundos_definitiva == 0.0 and not o.combate.puede_actuar(o.guerrero), "y se enfría")
	var mv := _banco_blindado()
	mv.combate.ordenar(mv.guerrero, Duelo.Accion.DEFINITIVA)
	_cierto(mv.combate.mover_personaje(mv.guerrero, Vector2i(0, 1)), "moverse en los 7 s")
	_igual((mv.guerrero.clase as BlindadoDeVanguardia).segundos_definitiva, 0.0, "también lo pierde")


## Fase 10: la pasiva 1 (capas de defensa), la pasiva avanzada (150 / 15) y el efecto de líder.
func _probar_blindado_pasivas_y_lider() -> void:
	_empezar("前线装甲: pasiva 1, pasiva avanzada y efecto de líder")
	var b := _banco_blindado()
	var u := b.guerrero
	var f := u.clase as BlindadoDeVanguardia
	var duelo := b.combate.duelo_entre(u, b.enemigos[0])
	b.jugador.pasiva_1_desbloqueada = true
	b.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	b.azar.guion([1], [99.0])
	duelo.atacar_jugador(20.0)
	_igual(b.jugador.vida, 88.0, "un golpe de 20: 20 × 0,6 = 12")
	_igual(f.capas_pasiva_1, 1, "una capa")
	_igual(f.defensa_en_combate(b.jugador), 103.0, "defensa +3 %: 103")
	_igual(b.leer(Idioma.ZH).back(), ">> 受：防御力+3%（1/5层）", "con el aviso del original")
	b.azar.guion([1], [99.0])
	duelo.atacar_jugador(20.0)
	_igual(b.jugador.vida, 88.0 - 20.0 * 150.0 / 253.0, "el siguiente, con 103 de defensa")
	_igual(f.defensa_en_combate(b.jugador), 106.0, "dos capas: 106")
	f.capas_pasiva_1 = 5
	b.leer(Idioma.ES)
	b.azar.guion([1], [99.0])
	duelo.atacar_jugador(20.0)
	_igual(f.capas_pasiva_1, 5, "hasta 5 capas")
	_cierto(not b.leer(Idioma.ZH).back().begins_with(">> 受"), "en el tope, sin aviso")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "受:防御力+15%(5/5层)", "su estado")
	b.jugador.vida = 1.0
	f.capas_pasiva_1 = 2
	b.azar.guion([1], [99.0])
	duelo.atacar_jugador(20.0)
	_igual(f.capas_pasiva_1, 2, "el golpe que lo tumba no le da capa")
	b.jugador.vida = 50.0
	f.capas_pasiva_1 = 0
	b.jugador.pasiva_1_desbloqueada = false
	b.azar.guion([1], [99.0])
	duelo.atacar_jugador(20.0)
	_igual(f.capas_pasiva_1, 0, "sin la pasiva 1, nada")

	# Pasiva avanzada (el PDF): por cada 15 completos por encima de 150, +1 % de daño hecho.
	var defensas: Array[float] = [150.0, 164.0, 165.0, 183.0, 225.0]
	var bonos: Array[float] = [0.0, 0.0, 1.0, 2.0, 5.0]
	for i in defensas.size():
		b.jugador.extra_defensa = defensas[i] - 100.0
		b.jugador.actualizar_stats_finales()
		_igual(f.bono_de_la_pasiva_avanzada(b.jugador), bonos[i], "defensa %s → +%s %%" % [defensas[i], bonos[i]])
	b.jugador.extra_defensa = 83.0
	b.jugador.actualizar_stats_finales()
	_igual(duelo.bono_dano_hecho(), 2.0, "entra en el daño hecho")
	_cierto(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH].contains("进阶被动:造成的伤害+2%"), "y en su estado")
	b.jugador.extra_defensa = 50.0
	b.jugador.actualizar_stats_finales()
	b.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 5)
	f.capas_pasiva_1 = 1
	_igual(f.bono_de_la_pasiva_avanzada(b.jugador), 0.0, "cuenta la defensa de combate: 150 × 1,08 = 162 → 12 de más, aún nada")
	f.capas_pasiva_1 = 2
	_igual(f.bono_de_la_pasiva_avanzada(b.jugador), 1.0, "150 × 1,16 = 174 → +1 %")
	# Soltar las cargas con +2 %: 183 × 40 % × 1,02 = 74,664, que la defensa del slime deja en 55,998.
	b.jugador.extra_defensa = 83.0
	b.jugador.actualizar_stats_finales()
	f.capas_pasiva_1 = 0
	f.cargas = 2
	b.enemigos[0].enemigo.vida = 200.0
	b.azar.guion([1], [50.0])
	duelo.usar(Duelo.Accion.HABILIDAD_1)
	_igual(b.enemigos[0].enemigo.vida, 200.0 - 183.0 * 0.4 * 1.02 * 0.75, "su golpe lleva el +2 %")
	_cierto(b.sin_tiradas_pendientes(), "pasivas: las tiradas justas")

	# Efecto de líder: por cada 10 completos de su defensa de combate por encima de 150, +1 a cada compañero.
	var l := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(0, 3)] as Array[Vector2i], Jugador.CLASE_BLINDADO)
	var lider := l.guerrero
	var fl := lider.clase as BlindadoDeVanguardia
	var companero := l.personajes[1]
	l.combate.elegir_lider(lider)
	l.jugador.efecto_de_lider_desbloqueado = true
	var defensas_lider: Array[float] = [149.0, 150.0, 159.0, 160.0, 168.0, 195.0]
	var da: Array[float] = [0.0, 0.0, 0.0, 1.0, 1.0, 4.0]
	for i in defensas_lider.size():
		l.jugador.extra_defensa = defensas_lider[i] - 100.0
		l.jugador.actualizar_stats_finales()
		_igual(fl.defensa_para_companeros(l.jugador), da[i], "defensa %s → +%s a cada compañero" % [defensas_lider[i], da[i]])
	l.jugador.extra_defensa = 68.0
	l.jugador.actualizar_stats_finales()
	l.arrancar()
	_igual(companero.clase.defensa_de_equipo, 1.0, "con 168, el compañero gana +1")
	_igual(lider.clase.defensa_de_equipo, 0.0, "a él, nada")
	_igual(Idioma.unir(l.combate.textos_estado(companero), " | ")[Idioma.ES], "Efecto de líder: defensa +1", "el estado del compañero lo dice")
	# Con capas de la pasiva 1 (nivel 5: 8 %) sube durante el combate: 168 × 1,16 = 194,88 → +4.
	l.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 5)
	fl.capas_pasiva_1 = 2
	l.jugador.actualizar_stats_finales()
	_igual(companero.clase.defensa_de_equipo, 4.0, "con 2 capas (194,88), +4")
	_igual(companero.clase.defensa_en_combate(companero.jugador), 45.0 + 4.0, "que cuenta en su defensa")
	l.jugador.efecto_de_lider_desbloqueado = false
	l.jugador.actualizar_stats_finales()
	_igual(companero.clase.defensa_de_equipo, 0.0, "sin desbloquear, nada")


## Fase 10: lo que sabe del 前线装甲 la IA de nivel 5 (玩家最强一击 y 主动对策, ramas 前线装甲).
func _probar_ia_contra_el_blindado() -> void:
	_empezar("IA de nivel 5 contra el 前线装甲")
	var banco := _banco_ia(5, HABILIDADES_BASICAS, 200.0, 50.0, Jugador.CLASE_BLINDADO)
	var f := banco.combate.clase as BlindadoDeVanguardia
	var j := banco.jugador
	var e := banco.enemigo
	var ia := IAEnemigo.new(banco.combate.duelo)
	# Sin nada: el básico, 45 × 50 % × 1,025 (crítico medio: 5 %, 150) × 0,75.
	var basico := 45.0 * 0.5 * 1.025 * 0.75
	_igual(f.golpes_previstos(ia), [basico] as Array[float], "sin nada, el básico")
	_cierto(f.contramedida_activa(ia, 30.0) == null, "sin carga, nada que contrarrestar")
	# Con el golpe de la 1 pendiente y 20 de escudo: solo ese, 100 × 25 % × 1,2 × 0,75 = 22,5 (no es crítico).
	j.escudo = 20.0
	f.golpe_pendiente = true
	_igual(f.golpes_previstos(ia), [22.5] as Array[float], "con el golpe pendiente, solo ese")
	f.golpe_pendiente = false
	# Con 2 cargas: soltarlas, 100 × 40 % × 0,75 = 30; sin básico.
	f.cargas = 2
	_igual(f.golpes_previstos(ia), [30.0] as Array[float], "con cargas, soltarlas (sin básico)")
	# Tras la definitiva: el básico y el golpe al momento con el escudo que ganaría (20 + 20): 25 × 1,4 × 0,75.
	f.cargas = 0
	f.segundos_definitiva = 7.0
	_igual(f.golpes_previstos(ia), [basico, 26.25] as Array[float], "tras la definitiva, el básico y el golpe al momento")
	f.segundos_definitiva = 0.0

	# 主动对策: cargando, su ataque más doloroso (el golpe fuerte); con la frase del original.
	f.cargas = 1
	var contramedida := f.contramedida_activa(ia, 30.0)
	_igual(contramedida.casilla, C_FUERTE, "cargando, el golpe fuerte")
	_igual(contramedida.explicacion, {
		"zh": "史莱姆发现你在蓄力……",
		"es": "Slime se da cuenta de que estás cargando...",
		"en": "Slime notices you're charging...",
	}, "explica por qué, en los tres idiomas")
	f.cargas = 0
	f.golpe_pendiente = true
	_igual(f.contramedida_activa(ia, 30.0).casilla, C_FUERTE, "con el golpe pendiente, igual")
	_decide(banco, [NO_FALLA], [], C_FUERTE, "en su decisión, el golpe fuerte")
	_igual(e.explicacion_contramedida[Idioma.ZH], "史莱姆发现你在蓄力……", "y lo apunta")
	# Con 变硬 y una amenaza que pide parar: se endurece.
	var dura := _banco_ia(5, CON_ENDURECERSE, 200.0, 50.0, Jugador.CLASE_BLINDADO)
	var fd := dura.combate.clase as BlindadoDeVanguardia
	fd.cargas = 1
	var ia_dura := IAEnemigo.new(dura.combate.duelo)
	_igual(fd.contramedida_activa(ia_dura, 100.0).casilla, C_RECUPERACION, "con 变硬 y 100 de amenaza (≥ 30 % de 200), 变硬")
	# Si lo más doloroso es el golpe normal y puede esperar, espera.
	var floja := _banco_ia(5, CON_SED_DE_SANGRE, 200.0, 50.0, Jugador.CLASE_BLINDADO)
	var ff := floja.combate.clase as BlindadoDeVanguardia
	ff.cargas = 1
	var ia_floja := IAEnemigo.new(floja.combate.duelo)
	_igual(ia_floja.ataque_mas_doloroso(30.0), C_GOLPE, "sin energía para la definitiva, lo más doloroso es el golpe normal")
	_igual(ff.contramedida_activa(ia_floja, 30.0).casilla, C_FUERTE, "y espera con 嗜血")


## Fase 10: combates enteros con un 前线装甲 en el equipo (2 a 4, con las otras clases al azar; uno de ellos de
## líder). Lo suyo tiene que salir en el registro y nada puede quedar en un estado imposible.
func _probar_combates_atb_con_el_blindado() -> void:
	_empezar("Tiempo real: combates enteros con el 前线装甲 en el equipo")
	var capitulos: Array = Datos.lista(Datos.S_CAPITULOS, "章节列表")
	var tipos: Array[int] = [Encuentros.Tipo.NORMAL, Encuentros.Tipo.ELITE, Encuentros.Tipo.JEFE, Encuentros.Tipo.JEFE_IMPROVISADO]
	var multiplicadores: Array = Datos.lista_atb(Datos.A_TIEMPO, "时间倍率")
	var clases: Array[String] = [Jugador.CLASE_GUERRERO, Jugador.CLASE_TANQUE, Jugador.CLASE_ASESINO, Jugador.CLASE_ESCUDERO_ESPINAS,
			Jugador.CLASE_BLINDADO]
	var cuentas := {"combates": 0, "victorias": 0, "derrotas": 0, "mensajes": 0, "huecos": 0, "ordenes": 0, "de_lider": 0}
	var problemas: Array[String] = []
	var marcas := {
		"la habilidad 1 empieza a cargar": "开始蓄力（下个回合由你选一个敌人出手）",
		"el golpe de la habilidad 1 sale": "【蓄力冲击】出手！",
		"la habilidad 2 carga": "你使用了【勾践式】！",
		"las cargas se sueltan": "次的力放出去！",
		"la definitiva": "你使用了【憋坨大的】！",
		"la definitiva se pierde": "【憋坨大的】的效果没了。",
		"moverse pierde la carga": "蓄的力没了。",
		"格挡": "格挡了",
		"la pasiva 1": ">> 受：",
		"un escudo se acaba por tiempo": "护盾的时间到了",
	}
	var vistas := {}
	var azar_de_clases := Azar.new(91)
	for i in 120:
		var semilla := 3000 + i
		var equipo := 2 + i % 3
		var de_este: Array[String] = []
		for j in equipo:
			de_este.append(clases[azar_de_clases.entero(0, clases.size() - 1)])
		de_este[azar_de_clases.entero(0, equipo - 1)] = Jugador.CLASE_BLINDADO
		var registro := _combate_atb_simulado(semilla, capitulos[i % capitulos.size()], tipos[i % tipos.size()],
				float(multiplicadores[i % multiplicadores.size()]), 0.5, equipo, de_este)
		cuentas["combates"] += 1
		cuentas["mensajes"] += registro["mensajes"].size()
		cuentas["ordenes"] += registro["ordenes"]
		if registro["lider_activo"] == Jugador.CLASE_BLINDADO:
			cuentas["de_lider"] += 1
		for texto: Dictionary in registro["mensajes"]:
			for codigo in Idioma.CODIGOS:
				if not texto.has(codigo) or (texto[codigo] as String).is_empty() or (texto[codigo] as String).contains("{"):
					cuentas["huecos"] += 1
			for nombre: String in marcas:
				if (texto[Idioma.ZH] as String).contains(marcas[nombre]):
					vistas[nombre] = vistas.get(nombre, 0) + 1
		problemas.append_array(registro["problemas"])
		cuentas["victorias" if registro["victoria"] else "derrotas"] += 1
	_igual(problemas, [] as Array[String], "120 combates con el 前线装甲: terminan, sin estados imposibles")
	_cierto(cuentas["victorias"] > 0 and cuentas["derrotas"] > 0, "hubo victorias y derrotas (%d / %d)" % [cuentas["victorias"], cuentas["derrotas"]])
	_igual(cuentas["huecos"], 0, "ningún mensaje con huecos o sin algún idioma (de %d)" % cuentas["mensajes"])
	_cierto(cuentas["de_lider"] > 0, "el 前线装甲 fue líder con su efecto (%d)" % cuentas["de_lider"])
	for nombre: String in marcas:
		_cierto(vistas.get(nombre, 0) > 0, "se vio: %s (%d)" % [nombre, vistas.get(nombre, 0)])
	print("    %d combates con el 前线装甲, %d victorias, %d órdenes, %d mensajes; vistos: %s" % [cuentas["combates"], cuentas["victorias"],
			cuentas["ordenes"], cuentas["mensajes"], vistas])
	# La misma semilla da el mismo combate, vaya el reloj como vaya.
	var equipo_fijo: Array[String] = [Jugador.CLASE_BLINDADO, Jugador.CLASE_ASESINO, Jugador.CLASE_TANQUE]
	var lento := _combate_atb_simulado(3007, "第二章", Encuentros.Tipo.NORMAL, 1.0, 1.0 / 60.0, 3, equipo_fijo)
	var rapido := _combate_atb_simulado(3007, "第二章", Encuentros.Tipo.NORMAL, 3.0, 1.0, 3, equipo_fijo)
	_cierto(lento["mensajes"].size() > 5, "el combate de la semilla 3007 tiene algo que contar")
	_igual(rapido["mensajes"], lento["mensajes"], "misma semilla, mismo combate con el 前线装甲 (×1 en pasos de 1/60 s y ×3 en pasos de 1 s)")
	_igual(rapido["tiempo"], lento["tiempo"], "y acaba en el mismo segundo")


## Lo que encontró la revisión de la fase 7.
func _probar_revision_atb() -> void:
	_empezar("Tiempo real: lo que encontró la revisión")
	# Un combate abandonado a medias no deja conexiones colgadas en el Jugador.
	var jugador := Jugador.crear(Jugador.CLASE_GUERRERO)
	var abandonado := CombateATB.new(Azar.new(1))
	abandonado.anadir_personaje(jugador)
	abandonado = null
	var colgadas := 0
	for senal: Signal in [jugador.vida_cambiada, jugador.escudo_cambiado, jugador.energia_cambiada, jugador.stats_cambiados]:
		colgadas += senal.get_connections().size()
	_igual(colgadas, 0, "un combate abandonado no deja conexiones en el Jugador")
	# Fuera de la colocación no se añaden enemigos ni se fuerza la derrota (avisan: son errores de uso).
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i])
	var otro: Array[Enemigo] = [Banco.enemigo_de_prueba(HABILIDADES_BASICAS)]
	_igual(b.combate.anadir_enemigos(otro, 0), [] as Array[Unidad], "en plena batalla no se añaden enemigos")
	_igual(b.combate.enemigos.size(), 1, "sigue habiendo uno")
	b.combate.forzar_derrota(b.enemigos[0])
	_cierto(b.combate.jefe_invencible == null, "ni se fuerza la derrota de guion")
	# Una orden dada al caer un enemigo que acaba el combate no lo acaba dos veces. A los 10 s el primero
	# se autodestruye (acierto 1, crítico 50) y, al caer, el 战士 remata al otro (1, 50).
	var doble := BancoATB.new([CON_AUTODESTRUCCION, HABILIDADES_BASICAS], [Vector2i(1, 2), Vector2i(0, 1)] as Array[Vector2i])
	var kamikaze := doble.enemigos[0]
	var ultimo := doble.enemigos[1]
	kamikaze.enemigo.energia = 100.0
	kamikaze.enemigo.vida = 1.0
	ultimo.enemigo.vida = 1.0
	doble.orden_al_caer = [kamikaze, Duelo.Accion.BASICO, ultimo]
	doble.azar.guion([1, 1], [50.0, 50.0])
	doble.esperar(10.0)
	_igual(doble.eventos.count("fin victoria"), 1, "combate_terminado sale una sola vez")
	_cierto(doble.combate.victoria and doble.sin_tiradas_pendientes(), "victoria, con las tiradas justas")
	# El combate por turnos, antes de empezar.
	_cierto(not Combate.new(Jugador.crear(Jugador.CLASE_GUERRERO)).definitiva_disponible(), "por turnos, antes de empezar: sin energía no hay definitiva (y no se rompe)")
	# La escena recorta los tirones de la ventana: un fotograma de 5 s no adelanta 5 s de batalla.
	var escena: GDScript = load("res://pruebas/escena_atb.gd")
	_igual(escena.acotar_delta(5.0), 0.1, "un fotograma de 5 s cuenta como 0,1 s")
	_igual(escena.acotar_delta(0.016), 0.016, "uno normal, tal cual")
	# Campo.paso_hacia(): un 2×2 se acerca por el camino más corto; sin camino, a la casilla que más le acerque.
	var campo := Campo.new()
	var dios := _unidad_suelta(10.0, 10.0, Vector2i(2, 2))
	var objetivo := _unidad_suelta()
	campo.poner(dios, Vector2i(6, 2))
	campo.poner(objetivo, Vector2i(1, 2))
	_igual(campo.paso_hacia(dios, objetivo), Vector2i(5, 2), "un 2×2 da un paso hacia el objetivo")
	var rodeado := Campo.new()
	var en_la_esquina := _unidad_suelta()
	rodeado.poner(en_la_esquina, Vector2i(0, 0))
	rodeado.poner(_unidad_suelta(), Vector2i(1, 0))
	rodeado.poner(_unidad_suelta(), Vector2i(0, 1))
	var buscador := _unidad_suelta()
	rodeado.poner(buscador, Vector2i(3, 0))
	_igual(rodeado.paso_hacia(buscador, en_la_esquina), Vector2i(2, 0), "sin camino hasta él: a la casilla que más le acerca")


## Lo que encontró la revisión de la fase 8.
func _probar_revision_fase_8() -> void:
	_empezar("Tiempo real: lo que encontró la revisión de la fase 8")
	# Cae el líder y, al enterarse, su compañero da en el acto el golpe que acaba el combate: la caída del
	# líder se dice igual, y ese golpe ya va sin el efecto de líder. El líder en (0, 2) y el compañero en
	# (1, 3), los dos al lado del slime (1, 2), que solo tiene 1 de vida.
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false, [Vector2i(1, 3)] as Array[Vector2i])
	var slime := b.enemigos[0]
	var companero := b.personajes[1]
	b.combate.elegir_lider(b.guerrero)
	b.jugador.efecto_de_lider_desbloqueado = true
	b.arrancar()
	b.clase.capas = 3
	b.jugador.actualizar_stats_finales()
	_igual(companero.clase.ataque_de_equipo, 9.0, "el compañero lleva +9 del líder")
	b.jugador.vida = 1.0
	slime.enemigo.vida = 1.0
	b.orden_al_caer = [b.guerrero, Duelo.Accion.BASICO, slime, companero]
	b.leer(Idioma.ES)
	# A los 10 s el slime sortea (95 y 95): tirada 50, el líder; golpe normal (0); acierta (1) sin crítico
	# (99) y lo tumba. El compañero acierta (1) sin crítico (50): 60 × 50 % × 0,75 = 22,5, no 25,875.
	b.azar.guion([1, 1], [50.0, 0.0, 99.0, 50.0])
	b.esperar(10.0)
	_igual(b.al_ordenar.get("ataque_de_equipo", -1.0), 0.0, "al enterarse de la caída del líder, el compañero ya no lleva su efecto")
	var lineas := b.leer(Idioma.ES)
	_cierto(lineas.has("Has caído..."), "la caída del líder se dice aunque el golpe del compañero acabe el combate (%s)" % [lineas])
	_cierto(lineas.has("¡Le haces 22 de daño a Slime!"), "y el golpe del compañero va sin el efecto de líder (22, no 26)")
	_igual(b.eventos.count("fin victoria"), 1, "victoria, una sola vez")
	_cierto(b.sin_tiradas_pendientes(), "las tiradas justas")


## Lo que encontró la revisión de la fase 9.
func _probar_revision_fase_9() -> void:
	_empezar("Tiempo real: lo que encontró la revisión de la fase 9")
	# El jefe de una derrota de guion no baja de 1 tampoco con lo que pasa con el tiempo, aunque no llegue a 0:
	# con 13,5 de vida, el estallido por tiempo del escudo del 荆棘盾兵 (13,125) lo deja en 0,375.
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[] as Array[Vector2i], Jugador.CLASE_ESCUDERO_ESPINAS)
	var jefe := b.enemigos[0]
	jefe.velocidad = 5.0
	b.combate.forzar_derrota(jefe)
	b.arrancar()
	jefe.enemigo.vida = 13.5
	b.esperar(6.25)
	b.jugador.energia = 100.0
	b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1)
	b.esperar(15.0)
	_igual(b.jugador.escudo, 0.0, "a los 15 s el escudo se acaba y estalla")
	_igual(jefe.enemigo.vida, 1.0, "y el jefe se queda en 1, no en 0,375")
	_cierto(jefe.esta_en_el_campo() and b.combate.fase == CombateATB.Fase.EN_CURSO, "sigue en pie, y el combate")
	_cierto(b.sin_tiradas_pendientes(), "jefe invencible y estallido por tiempo: sin tiradas")


## Lo que encontró la revisión de la fase 10 (前线装甲).
func _probar_revision_fase_10() -> void:
	_empezar("Tiempo real: lo que encontró la revisión de la fase 10")
	# Una orden contra un enemigo para una acción que ya no va contra nadie no se cumple: tras la definitiva la 1
	# pega; si se acaban los 7 s mientras se elige el enemigo, la 1 vuelve a ser la de siempre (escudo, 25 de
	# energía y empezar a cargar), que no es lo que se pidió.
	var b := _banco_blindado()
	var f := b.guerrero.clase as BlindadoDeVanguardia
	b.combate.ordenar(b.guerrero, Duelo.Accion.DEFINITIVA)
	_cierto(b.combate.necesita_objetivo(b.guerrero, Duelo.Accion.HABILIDAD_1), "tras la definitiva, la 1 va contra un enemigo")
	b.esperar(7.0)
	b.jugador.energia = 100.0
	b.leer(Idioma.ES)
	_cierto(not b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, b.enemigos[0]), "acabados los 7 s, la orden contra el slime no se cumple")
	_igual(b.jugador.energia, 100.0, "no gasta energía")
	_cierto(not f.golpe_pendiente and b.jugador.escudo == 20.0, "ni empieza a cargar ni gana escudo")
	_igual(b.leer(Idioma.ES), [] as Array[String], "y no dice nada")
	_cierto(b.combate.puede_actuar(b.guerrero), "sigue listo")
	_cierto(b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1), "la 1 sin enemigo sí")
	_cierto(f.golpe_pendiente, "y empieza a cargar")
	# Lo mismo con el golpe pendiente perdido al moverse.
	var m := _banco_blindado()
	m.combate.ordenar(m.guerrero, Duelo.Accion.HABILIDAD_1)
	m.esperar(5.6)
	m.combate.mover_personaje(m.guerrero, Vector2i(0, 1))
	m.esperar(5.6)
	m.jugador.energia = 100.0
	var vecino := m.enemigos[0]
	m.combate.campo.quitar(vecino)
	m.combate.campo.poner(vecino, Vector2i(1, 1))
	_cierto(m.combate.campo.alcanza(m.guerrero, vecino), "el slime, al lado otra vez")
	_cierto(not m.combate.ordenar(m.guerrero, Duelo.Accion.HABILIDAD_1, vecino), "sin el golpe pendiente, la orden contra él no se cumple")
	_igual(m.jugador.energia, 100.0, "sin gastar nada")
	# Las demás clases: una acción sobre sí mismo con un enemigo dado tampoco (nadie lo hacía: el piloto y la escena
	# solo dan enemigo a las que lo necesitan).
	var t := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), true,
			[] as Array[Vector2i], Jugador.CLASE_TANQUE)
	t.jugador.energia = 100.0
	t.esperar(5.6)
	_cierto(not t.combate.ordenar(t.guerrero, Duelo.Accion.HABILIDAD_1, t.enemigos[0]), "el 举盾 del 坦克 con un enemigo dado, no")
	_cierto(t.combate.ordenar(t.guerrero, Duelo.Accion.HABILIDAD_1), "sin él, sí")

	# La pasiva pre-avanzada (sin la cual no hay 转职) no suma tras el 转职 salvo con 转职后保留准进阶加成 (False):
	# el 前线装甲 tiene los 100 de defensa de la tabla.
	var con_pre := Jugador.crear(Jugador.CLASE_TANQUE)
	con_pre.pre_avanzada_desbloqueada = true
	con_pre.actualizar_stats_finales()
	_igual(con_pre.defensa, 104.0, "el 坦克 con la pre-avanzada: 80 × 1,3 = 104")
	con_pre.evolucionar(Jugador.CLASE_BLINDADO)
	_igual(con_pre.defensa, 100.0, "el 前线装甲, 100: la pre-avanzada ya no suma")
	Datos.juego[Datos.S_CLASES]["转职后保留准进阶加成"] = true
	con_pre.actualizar_stats_finales()
	_igual(con_pre.defensa, 130.0, "con 转职后保留准进阶加成, 100 × 1,3 = 130")
	Datos.juego[Datos.S_CLASES]["转职后保留准进阶加成"] = false
	con_pre.actualizar_stats_finales()


## Fase 10 (狂战士), lo compartido: la velocidad que cambia en pleno combate («cambia al momento»: lo que le queda del
## enfriamiento se ajusta a la velocidad nueva), lo que gana el propio líder y la señal de depuración. Con un 战士 de
## prueba (GuerreroVeloz), sin el 狂战士.
func _probar_velocidad_que_cambia() -> void:
	_empezar("Tiempo real: la velocidad que cambia, lo que gana el propio líder y la depuración")
	# En la unidad: la velocidad de ahora y el enfriamiento.
	var veloz := GuerreroVeloz.new()
	var u := Unidad.de_personaje(Jugador.crear(Jugador.CLASE_GUERRERO), veloz)
	_igual(u.velocidad_actual(), 100.0, "sin nada, la de la tabla")
	veloz.de_mas = 10.0
	_igual(u.velocidad_actual(), 110.0, "con lo de su clase: 100 + 10")
	u.velocidad_de_equipo = 5.0
	_igual(u.velocidad_actual(), 115.0, "y con lo del líder: + 5")
	u.velocidad_de_equipo = 0.0
	_igual(u.enfriamiento_completo(), 5.0 / 1.1, "el enfriamiento, con la velocidad de ahora: 5 / 1,1")
	u.empezar_enfriamiento()
	_igual(u.enfriamiento, 5.0 / 1.1, "al actuar, entero")
	_igual(u.velocidad_del_enfriamiento, 110.0, "y se apunta con qué velocidad se cuenta")
	# El ejemplo de la pregunta: con 2,5 s por delante a 100, si pasa a 125 le quedan 2 s.
	veloz.de_mas = 0.0
	u.empezar_enfriamiento()
	u.enfriamiento = 2.5
	veloz.de_mas = 25.0
	_igual(u.enfriamiento_total(), 5.0, "hasta que se ajusta, el total es el de la velocidad apuntada (100)")
	u.ajustar_enfriamiento_a_la_velocidad()
	_igual(u.enfriamiento, 2.0, "2,5 s a 100 → 2 s a 125")
	_igual(u.velocidad_del_enfriamiento, 125.0, "y se apunta la nueva")
	_igual(u.enfriamiento_total(), 4.0, "el total ya es el de 125: 5 / 1,25")
	veloz.de_mas = 0.0
	u.ajustar_enfriamiento_a_la_velocidad()
	_igual(u.enfriamiento, 2.5, "y al revés: 2 s a 125 → 2,5 s a 100")
	u.enfriamiento = 1.234
	u.ajustar_enfriamiento_a_la_velocidad()
	_igual(u.enfriamiento, 1.234, "si la velocidad no cambia, nada")
	var slime_suelto := Unidad.de_enemigo(Banco.enemigo_de_prueba(HABILIDADES_BASICAS), 0, Azar.new(1))
	_igual(slime_suelto.velocidad_actual(), 50.0, "la de un enemigo, la suya")

	# En combate: lejos de un slime que no actúa, un 战士 de prueba que va a 125.
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i], Vector2i(0, 2), false)
	b.enemigos[0].velocidad = 5.0
	var rapido := GuerreroVeloz.new()
	rapido.de_mas = 25.0
	b.guerrero.clase = rapido
	b.arrancar()
	_igual(b.guerrero.enfriamiento, 4.0, "empieza con el enfriamiento a 125: 5 / 1,25 = 4 s")
	b.esperar(3.95)
	_cierto(not b.guerrero.lista(), "a los 3,95 s, aún no está lista")
	b.esperar(0.05)
	_cierto(b.guerrero.lista(), "a los 4 s, sí")
	_cierto(b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1), "gana una capa")
	_igual(b.guerrero.enfriamiento, 4.0, "y otra vez 4 s")
	b.esperar(1.0)
	_igual(b.guerrero.enfriamiento, 3.0, "al cabo de 1 s le quedan 3")
	rapido.de_mas = 0.0
	_igual(b.guerrero.enfriamiento, 3.0, "si le baja la velocidad, hasta el paso siguiente sigue igual")
	b.esperar(0.05)
	_igual(b.guerrero.enfriamiento, 3.75 - 0.05, "en el paso siguiente, 3 s a 125 → 3,75 s a 100, menos ese paso")
	_igual(b.guerrero.velocidad_del_enfriamiento, 100.0, "contados ya a 100")
	b.esperar(3.65)
	_cierto(not b.guerrero.lista(), "3,7 s después del cambio, aún no")
	b.esperar(0.05)
	_cierto(b.guerrero.lista(), "a los 3,75 s, lista")
	_cierto(b.sin_tiradas_pendientes(), "velocidad que cambia: sin tiradas")

	# Lo que gana el propio líder: 2 de ataque y 5 de velocidad por cada compañero en pie. Con dos, +4 y +10, ya en su
	# primer enfriamiento (5 / 1,1); a los compañeros no les da nada (sin capas, el 战士 no da nada).
	var l := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(0, 3), Vector2i(0, 4)] as Array[Vector2i])
	l.enemigos[0].velocidad = 5.0
	l.guerrero.clase = GuerreroVeloz.new()
	l.combate.elegir_lider(l.guerrero)
	l.jugador.efecto_de_lider_desbloqueado = true
	l.arrancar()
	var lider := l.guerrero
	_igual(lider.clase.ataque_de_equipo, 4.0, "el líder gana +4 de ataque (2 por cada compañero en pie)")
	_igual(lider.velocidad_de_equipo, 10.0, "y +10 de velocidad")
	_igual(lider.velocidad_actual(), 110.0, "va a 110")
	_igual(lider.enfriamiento, 5.0 / 1.1, "ya en su primer enfriamiento: 5 / 1,1")
	_igual(lider.clase.ataque_en_combate(l.jugador), 64.0, "su ataque de combate: 60 + 4")
	for companero: Unidad in [l.personajes[1], l.personajes[2]]:
		_igual(companero.clase.ataque_de_equipo, 0.0, "a los compañeros, nada de ataque")
		_igual(companero.velocidad_de_equipo, 0.0, "ni de velocidad")
		_igual(companero.enfriamiento, 5.0, "su enfriamiento, el de siempre")
	_igual(Idioma.unir(l.combate.textos_estado(lider), " | ")[Idioma.ZH], "队长效果:攻击力+4,速度+10", "el estado del líder lo dice")
	_igual(Idioma.unir(l.combate.textos_estado(lider), " | ")[Idioma.ES], "Efecto de líder: ataque +4, velocidad +10", "también en español")
	_cierto(not (Idioma.unir(l.combate.textos_estado(l.personajes[1]), " | ")[Idioma.ES] as String).contains("líder"),
			"el de un compañero no habla del efecto de líder")
	# Al cabo de 1 s cae uno: en ese mismo paso pasa a +2 y +5, y lo que le queda al líder se ajusta a 105.
	l.esperar(1.0)
	var quedaba := lider.enfriamiento
	l.personajes[2].jugador.vida = 0.0
	l.esperar(0.05)
	_igual(lider.clase.ataque_de_equipo, 2.0, "con uno caído, +2")
	_igual(lider.velocidad_de_equipo, 5.0, "y +5")
	_igual(lider.enfriamiento, quedaba * 110.0 / 105.0 - 0.05, "lo que le quedaba, contado a 105, menos ese paso")
	_igual(Idioma.unir(l.combate.textos_estado(lider), " | ")[Idioma.ZH], "队长效果:攻击力+2,速度+5", "y su estado")
	# Sin el efecto desbloqueado, nada.
	var sin := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(0, 3)] as Array[Vector2i])
	sin.guerrero.clase = GuerreroVeloz.new()
	sin.combate.elegir_lider(sin.guerrero)
	sin.arrancar()
	_igual(sin.guerrero.clase.ataque_de_equipo, 0.0, "sin el efecto desbloqueado, el líder no gana nada")
	_igual(sin.guerrero.velocidad_de_equipo, 0.0, "ni velocidad")
	_igual(sin.guerrero.enfriamiento, 5.0, "y su enfriamiento es el de siempre")

	# La señal de depuración: sale con el personaje del duelo y no va al registro del jugador.
	var d := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i])
	d.leer(Idioma.ES)
	d.combate.duelo_propio(d.guerrero).depurar(">> 吸血恢复了{上色(round(恢复量), '生命')}点生命值！", {"恢复量": 9.7875})
	_igual(d.depuraciones_de, [d.guerrero] as Array[Unidad], "sale por la señal de depuración, con su personaje")
	_igual(d.leer_depuracion(Idioma.ES), [">> ¡Con el robo de vida recuperas 10 de vida!"] as Array[String], "en los tres idiomas")
	_igual(d.leer(Idioma.ES), [] as Array[String], "y no por el registro del jugador")


## Fase 10: un 狂战士 en (0, 2) y un slime al lado, en (1, 2), tan lento que no actúa (100 s), con 100 de energía y
## listo (con la vida llena va a 100: 5 s).
func _banco_berserker() -> BancoATB:
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[] as Array[Vector2i], Jugador.CLASE_BERSERKER)
	b.enemigos[0].velocidad = 5.0
	b.arrancar()
	b.jugador.energia = 100.0
	b.esperar(5.0)
	b.leer(Idioma.ES)
	return b


## Fase 10: el 狂战士 (avanzada del 战士) en tiempo real: sus datos, el 转职 con los stats fijos y la habilidad 1.
func _probar_berserker() -> void:
	_empezar("狂战士: 转职, datos y la habilidad 1 (燃起来了！)")
	var fila := Datos.tabla_atb(Datos.A_HABILIDADES, Jugador.CLASE_BERSERKER)
	_igual(fila.get("技能1持续秒数", -1.0), 15.0, "la habilidad 1 dura 15 s (la descripción: «持续15秒»)")
	_igual(fila.get("进阶增加速度", -1.0), 1.0, "la pasiva avanzada da +1 de velocidad (el PDF)")
	var del_lider := Datos.tabla_atb(Datos.A_LIDER, Jugador.CLASE_BERSERKER)
	_igual(del_lider.get("每缺少生命值", -1.0), 20.0, "efecto de líder: cada 20 de vida que le falte a un compañero")
	_igual(del_lider.get("增加攻击力", -1.0), 1.0, "+1 de ataque")
	_igual(del_lider.get("增加速度", -1.0), 1.0, "y +1 de velocidad")
	for seccion: String in [Datos.A_HABILIDADES, Datos.A_LIDER, Datos.A_EVOLUCION]:
		_cierto((Datos.atb[seccion]["出处"] as Dictionary).has(Jugador.CLASE_BERSERKER), "%s / 狂战士 tiene su referencia" % seccion)
	# La pasiva avanzada de descripciones_habilidades.json, con la velocidad (cambio del usuario), en los 6 niveles.
	for nivel in 6:
		var avanzada := Idioma.descripcion_habilidad(Jugador.CLASE_BERSERKER, nivel, 6)
		_igual(avanzada[Idioma.ZH], "每缺少10点生命值增加1点攻击力和1点速度", "pasiva avanzada del nivel %d, en chino" % nivel)
		_igual(avanzada[Idioma.ES], "Por cada 10 de vida que te falte, ganas 1 de ataque y 1 de velocidad", "en español (nivel %d)" % nivel)
		_igual(avanzada[Idioma.EN], "For every 10 HP you're missing, gain 1 attack and 1 speed", "en inglés (nivel %d)" % nivel)
	# El 转职: del 战士 (100 / 60 / 45) a los fijos del PDF, 200 / 50 / 30 (no los % de 转职数值改动: 200 / 75 / 22,5).
	var j := Jugador.crear(Jugador.CLASE_BERSERKER)
	_igual(j.clase, Jugador.CLASE_BERSERKER, "se crea como 狂战士")
	_igual(j.vida_max_base, 200.0, "vida base fija: 200")
	_igual(j.ataque_base, 50.0, "ataque base fijo: 50")
	_igual(j.defensa_base, 30.0, "defensa base fija: 30")
	_igual(j.ataque, 50.0, "el ataque, sin extras, igual")
	_igual(j.defensa, 30.0, "la defensa, sin extras, igual")
	_igual(j.vida, 200.0, "la vida sube lo mismo que la máxima (100 → 200)")
	_igual(j.energia_por_basico, 20.0, "el básico da 20 de energía (进阶职业_普攻获得能量)")
	_igual(j.valores_habilidad, [50.0, 10.0, 50.0, 50.0, 75.0, 75.0, 15.0, 0.0, 0.0] as Array[float], "con la tabla de niveles del 狂战士")
	var con_extras := Jugador.crear(Jugador.CLASE_GUERRERO)
	con_extras.extra_ataque = 10.0
	con_extras.vida = 60.0
	con_extras.evolucionar(Jugador.CLASE_BERSERKER)
	_igual(con_extras.ataque, 60.0, "los extras se quedan: 50 + 10")
	_igual(con_extras.vida, 160.0, "con 60 de vida, 60 + 100 = 160")
	var con_pre := Jugador.crear(Jugador.CLASE_GUERRERO)
	con_pre.pre_avanzada_desbloqueada = true
	con_pre.actualizar_stats_finales()
	_igual(con_pre.ataque, 78.0, "el 战士 con la pre-avanzada: 60 × 1,3 = 78")
	con_pre.evolucionar(Jugador.CLASE_BERSERKER)
	_igual(con_pre.ataque, 50.0, "el 狂战士, 50: la pre-avanzada ya no suma (转职后保留准进阶加成 = False)")

	# La habilidad 1 con la vida llena: gasta el 30 % (60) y gana el 10 % de su vida máxima (+20) durante 15 s.
	var b := _banco_berserker()
	var u := b.guerrero
	var k := u.clase as Berserker
	_cierto(k != null, "el 狂战士 del combate es un Berserker (Registro)")
	if k == null:
		return
	_cierto(not b.combate.necesita_objetivo(u, Duelo.Accion.HABILIDAD_1), "la habilidad 1 es sobre sí mismo")
	for accion: int in [Duelo.Accion.BASICO, Duelo.Accion.HABILIDAD_2, Duelo.Accion.DEFINITIVA]:
		_cierto(b.combate.necesita_objetivo(u, accion), "la acción %d va contra un enemigo" % accion)
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1), "燃起来了！")
	_igual(b.jugador.vida, 140.0, "gasta el 30 % de su vida: 200 → 140")
	_igual(k.ataque_habilidad_1, 20.0, "gana el 10 % de su vida máxima: +20")
	_igual(k.segundos_habilidad_1, 15.0, "durante 15 s")
	_igual(b.leer(Idioma.ZH), ["你使用了【燃起来了！】！消耗了60点生命值，攻击力+20（接下来15秒有效）"] as Array[String], "su aviso")
	_igual(k.ataque_en_combate(b.jugador), 76.0, "su ataque de combate: 50 + 6 (la pasiva avanzada, por los 60 de menos) + 20")
	_igual(u.velocidad_actual(), 106.0, "y va a 106 (100 + 6)")
	_igual(u.enfriamiento, 5.0 / 1.06, "su enfriamiento, con la velocidad de después: 5 / 1,06")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "燃起来了！:攻击力+20(还剩15秒) | 进阶被动:攻击力+6,速度+6", "su estado")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ES],
			"¡Que Arda!: ataque +20 (quedan 15 s) | Pasiva avanzada: ataque +6, velocidad +6", "también en español")
	_cierto(b.sin_tiradas_pendientes(), "la habilidad 1 no tira dados")
	# Vuelve a estar lista a los 4,75 s (4,717 s, en pasos de 0,05).
	b.esperar(4.7)
	_cierto(not b.combate.puede_actuar(u), "a los 4,7 s aún no")
	b.esperar(0.05)
	_cierto(b.combate.puede_actuar(u), "a los 4,75 s, lista")
	# Otra vez mientras dura: recalcula el bono y vuelven a empezar los 15 s (no se acumula). A nivel 5 (30 %): +60, no 80.
	b.jugador.poner_nivel(Jugador.Ranura.HABILIDAD_1, 5)
	b.leer(Idioma.ES)
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1), "otra vez, a los 4,75 s")
	_igual(b.jugador.vida, 98.0, "gasta el 30 % de 140: 42")
	_igual(k.ataque_habilidad_1, 60.0, "el bono se recalcula (30 % de 200 = 60), no se suma")
	_igual(k.segundos_habilidad_1, 15.0, "y vuelven a empezar los 15 s")
	_igual(k.ataque_en_combate(b.jugador), 120.0, "50 + 10 (102 de menos) + 60")
	# Se acaba a los 15 s, con el aviso del original, y el ataque vuelve a 60.
	b.esperar(14.95)
	_cierto(k.habilidad_1_activa(), "a los 14,95 s sigue")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "燃起来了！:攻击力+60(还剩1秒) | 进阶被动:攻击力+10,速度+10",
			"lo que le queda, redondeado hacia arriba")
	b.leer(Idioma.ES)
	b.esperar(0.05)
	_cierto(not k.habilidad_1_activa() and k.ataque_habilidad_1 == 0.0, "a los 15 s se acaba")
	_igual(b.leer(Idioma.ZH), [">> 【燃起来了！】的攻击力加成结束了。"] as Array[String], "con el aviso del original")
	_igual(k.ataque_en_combate(b.jugador), 60.0, "y su ataque vuelve a 50 + 10")
	# Con muy poca vida también se puede usar y no le tumba: con 1, gasta 0,3.
	b.jugador.vida = 1.0
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1), "con 1 de vida")
	_igual(b.jugador.vida, 0.7, "le quedan 0,7")
	_cierto(u.viva(), "y sigue en pie")
	_cierto(b.sin_tiradas_pendientes(), "habilidad 1: sin tiradas")


## Fase 10: la habilidad 2 (破釜沉舟) y la definitiva (虐待狂) del 狂战士, con su robo de vida (que solo se dice por la
## señal de depuración).
func _probar_berserker_golpes() -> void:
	_empezar("狂战士: la habilidad 2 (破釜沉舟) y la definitiva (虐待狂)")
	# La 2, con 130 de vida (70 de menos: +7 de ataque): 57 × 50 % + 70 × 50 % = 63,5, que la defensa del slime deja en
	# 47,625. No puede ser crítica (tira el dado igual).
	var b := _banco_berserker()
	var u := b.guerrero
	var slime := b.enemigos[0]
	b.jugador.vida = 130.0
	b.azar.guion([1], [50.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2, slime), "破釜沉舟")
	_igual(slime.enemigo.vida, 200.0 - 47.625, "63,5 × 0,75")
	_igual(b.jugador.energia, 70.0, "acierta: gasta 30 de energía")
	_igual(b.leer(Idioma.ZH), ["你使用了【破釜沉舟】！", "对史莱姆造成了48点伤害！"] as Array[String], "con los avisos del original")
	_cierto(b.sin_tiradas_pendientes(), "la 2: las tiradas justas")
	# Si falla, no gasta energía (va a 107: 4,67 s de enfriamiento).
	b.esperar(4.7)
	b.azar.guion([100], [])
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2, slime), "falla (100 > 90) y gasta la acción")
	_igual(b.jugador.energia, 70.0, "sin gastar energía")
	_igual(slime.enemigo.vida, 200.0 - 47.625, "ni hacer daño")
	b.leer(Idioma.ES)
	# Sin 30 de energía no se usa ni gasta la acción.
	b.esperar(4.7)
	b.jugador.energia = 29.0
	_cierto(not b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2, slime), "con 29 de energía, no")
	_igual(b.leer(Idioma.ZH), [">> 能量不足!（需要30点）"] as Array[String], "con el aviso del original")
	_cierto(b.combate.puede_actuar(u), "y sigue listo")
	_cierto(b.sin_tiradas_pendientes(), "la 2 sin energía: sin tiradas")

	# La definitiva, con 130 de vida: 57 × 75 % + 70 × 75 % = 95,25 → 71,4375 tras la defensa del slime; se cura el 15 %
	# del daño (10,715625) y la energía va a 0. El robo de vida no sale en el registro: solo por la depuración.
	var d := _banco_berserker()
	var objetivo := d.enemigos[0]
	d.jugador.vida = 130.0
	d.azar.guion([1], [50.0])
	_cierto(d.combate.ordenar(d.guerrero, Duelo.Accion.DEFINITIVA, objetivo), "虐待狂")
	_igual(objetivo.enemigo.vida, 200.0 - 71.4375, "95,25 × 0,75")
	_igual(d.jugador.vida, 130.0 + 71.4375 * 0.15, "se cura el 15 % del daño: 10,715625")
	_igual(d.jugador.energia, 0.0, "gasta toda la energía")
	_igual(d.leer(Idioma.ZH), ["你使用了【虐待狂】！", "对史莱姆造成了71点伤害！"] as Array[String], "en el registro, sin el robo de vida")
	_igual(d.leer_depuracion(Idioma.ZH), [">> 吸血恢复了11点生命值！"] as Array[String], "el robo de vida, solo por la señal de depuración")
	_cierto(d.sin_tiradas_pendientes(), "definitiva: las tiradas justas")
	# Con la pasiva 2 a nivel 5 (+25 %): 10,715625 × 1,25.
	var p := _banco_berserker()
	p.jugador.pasiva_2_desbloqueada = true
	p.jugador.poner_nivel(Jugador.Ranura.PASIVA_2, 5)
	_igual((p.guerrero.clase as Berserker).bono_curacion(p.jugador), 25.0, "la pasiva 2 a nivel 5: las curaciones, +25 %")
	_igual(Berserker.new().bono_curacion(Jugador.crear(Jugador.CLASE_BERSERKER)), 0.0, "sin la pasiva 2, nada")
	p.jugador.vida = 130.0
	p.azar.guion([1], [50.0])
	p.combate.ordenar(p.guerrero, Duelo.Accion.DEFINITIVA, p.enemigos[0])
	_igual(p.jugador.vida, 130.0 + 71.4375 * 0.15 * 1.25, "el robo de vida cura un 25 % más")
	# Sin pasar de la vida máxima: con 199 (1 de menos), 50 × 75 % + 1 × 75 % = 38,25 → 28,6875; robaría 4,3 y cura 1.
	var t := _banco_berserker()
	t.jugador.vida = 199.0
	t.azar.guion([1], [50.0])
	t.combate.ordenar(t.guerrero, Duelo.Accion.DEFINITIVA, t.enemigos[0])
	_igual(t.enemigos[0].enemigo.vida, 200.0 - 28.6875, "38,25 × 0,75")
	_igual(t.jugador.vida, 200.0, "cura solo lo que le falta: 1")
	_igual(t.leer_depuracion(Idioma.ZH), [">> 吸血恢复了1点生命值！"] as Array[String], "y lo dice la depuración")
	# Contra un escudo roba del golpe entero (también lo que para el escudo, como en eljuego.py): 30 de escudo.
	var e := _banco_berserker()
	var con_escudo := e.enemigos[0]
	con_escudo.enemigo.escudo = 30.0
	e.jugador.vida = 130.0
	e.azar.guion([1], [50.0])
	e.combate.ordenar(e.guerrero, Duelo.Accion.DEFINITIVA, con_escudo)
	_igual(con_escudo.enemigo.escudo, 0.0, "se le va el escudo")
	_igual(con_escudo.enemigo.vida, 200.0 - (71.4375 - 30.0), "y 41,4375 de vida")
	_igual(e.jugador.vida, 130.0 + 71.4375 * 0.15, "roba de los 71,4375, no de los 41,4375")
	_igual(e.leer(Idioma.ZH), ["你使用了【虐待狂】！", "史莱姆的护盾挡住了30点伤害！", "对史莱姆造成了41点伤害！"] as Array[String], "su registro")
	# El golpe que lo remata: roba del golpe entero aunque solo le quedaran 10.
	var r := _banco_berserker()
	r.enemigos[0].enemigo.vida = 10.0
	r.jugador.vida = 130.0
	r.azar.guion([1], [50.0])
	r.combate.ordenar(r.guerrero, Duelo.Accion.DEFINITIVA, r.enemigos[0])
	_igual(r.jugador.vida, 130.0 + 71.4375 * 0.15, "roba del golpe entero aunque lo remate")
	_cierto(r.combate.fase == CombateATB.Fase.TERMINADO and r.combate.victoria, "y gana")
	# Si falla, la energía se queda y no cura.
	var f := _banco_berserker()
	f.jugador.vida = 130.0
	f.azar.guion([100], [])
	_cierto(f.combate.ordenar(f.guerrero, Duelo.Accion.DEFINITIVA, f.enemigos[0]), "la definitiva falla")
	_igual(f.jugador.energia, 100.0, "la energía se queda")
	_igual(f.jugador.vida, 130.0, "no cura")
	_igual(f.leer_depuracion(Idioma.ES), [] as Array[String], "ni lo dice la depuración")
	# Sin la energía llena, no se puede (el aviso del original).
	f.esperar(5.0)
	f.jugador.energia = 99.0
	f.leer(Idioma.ES)
	_cierto(not f.combate.ordenar(f.guerrero, Duelo.Accion.DEFINITIVA, f.enemigos[0]), "con 99 de energía, no")
	_igual(f.leer(Idioma.ZH), [">> 能量不够，不能放【虐待狂】!（需要100点）"] as Array[String], "con el aviso del original")
	_cierto(f.sin_tiradas_pendientes(), "definitiva fallada: las tiradas justas")


## Fase 10: las pasivas del 狂战士, su velocidad (el enfriamiento que se ajusta cuando le pegan) y su efecto de líder.
func _probar_berserker_pasivas_y_lider() -> void:
	_empezar("狂战士: pasivas, velocidad y efecto de líder")
	var b := _banco_berserker()
	var u := b.guerrero
	var duelo := b.combate.duelo_entre(u, b.enemigos[0])
	# Pasiva 1 a nivel 1 (+5 %), por debajo del 50 % de vida (100 de 200).
	b.jugador.pasiva_1_desbloqueada = true
	b.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	var vidas: Array[float] = [101.0, 100.0, 99.5]
	var bonos: Array[float] = [0.0, 0.0, 5.0]
	for i in vidas.size():
		b.jugador.vida = vidas[i]
		_igual(duelo.bono_dano_hecho(), bonos[i], "la pasiva 1 con %s de 200 de vida: +%s %%" % [vidas[i], bonos[i]])
	# El básico con 99,5 de vida (100,5 de menos: +10 de ataque): 60 × 50 % × 0,75 × 1,05 = 23,625.
	b.azar.guion([1], [99.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.BASICO, b.enemigos[0]), "el básico")
	_igual(b.enemigos[0].enemigo.vida, 200.0 - 23.625, "con el +5 % de la pasiva 1")
	_cierto(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH].contains("你惹到我了！:造成的伤害+5%"), "su estado lo dice")
	_cierto(b.sin_tiradas_pendientes(), "pasiva 1: las tiradas justas")
	b.jugador.pasiva_1_desbloqueada = false
	_igual(duelo.bono_dano_hecho(), 0.0, "sin desbloquear, nada")
	# La pasiva avanzada: por cada 10 completos de vida perdida, +1 de ataque y +1 de velocidad (sin desbloquear nada).
	var con_vida: Array[float] = [200.0, 191.0, 190.0, 180.5, 130.0, 1.0]
	var tramos: Array[float] = [0.0, 0.0, 1.0, 1.0, 7.0, 19.0]
	for i in con_vida.size():
		b.jugador.vida = con_vida[i]
		_igual(Berserker.ataque_de_la_pasiva_avanzada(b.jugador), tramos[i], "con %s de vida, +%s de ataque" % [con_vida[i], tramos[i]])
		_igual(u.velocidad_actual(), 100.0 + tramos[i], "y +%s de velocidad" % tramos[i])
	b.jugador.vida = 130.0
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "进阶被动:攻击力+7,速度+7", "su estado, con 130 de vida")
	_igual(u.enfriamiento_completo(), 5.0 / 1.07, "con 130 de vida, su enfriamiento es 5 / 1,07")

	# Cuando le pegan mientras se enfría, lo que le queda se ajusta a la velocidad nueva. Un slime de ataque 200 al lado:
	# el 狂战士 actúa a los 7,5 s (5 s a 100) y a los 10 s el slime le quita 60 × (1 − 30 / 180) = 50 → va a 105; en el
	# paso siguiente, 2,5 s a 100 → 2,381 s, así que vuelve a estar listo a los 12,4 s y no a los 12,5.
	var g := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[] as Array[Vector2i], Jugador.CLASE_BERSERKER)
	g.enemigos[0].enemigo.ataque_base = 200.0
	g.enemigos[0].enemigo.ataque = 200.0
	g.arrancar()
	g.esperar(7.5)
	g.azar.guion([100], [])
	_cierto(g.combate.ordenar(g.guerrero, Duelo.Accion.BASICO, g.enemigos[0]), "a los 7,5 s, el básico (falla)")
	_igual(g.guerrero.enfriamiento, 5.0, "a 100: 5 s")
	# A los 10 s el slime: golpe normal (0), acierta (1), sin crítico (99).
	g.azar.guion([1], [0.0, 99.0])
	g.esperar(2.5)
	_igual(g.jugador.vida, 150.0, "el slime le quita 50")
	_igual(g.guerrero.enfriamiento, 2.5, "en ese paso aún le quedan 2,5 s")
	g.esperar(0.05)
	_igual(g.guerrero.enfriamiento, 2.5 * 100.0 / 105.0 - 0.05, "en el siguiente, contados a 105 (2,381 s), menos ese paso")
	g.esperar(2.3)
	_cierto(not g.guerrero.lista(), "a los 12,35 s aún no")
	g.esperar(0.05)
	_cierto(g.guerrero.lista(), "a los 12,4 s, lista (sin el golpe habría sido a los 12,5)")
	_cierto(g.sin_tiradas_pendientes(), "velocidad que cambia al recibir un golpe: las tiradas justas")

	# Efecto de líder: él gana +1 de ataque y +1 de velocidad por cada 20 completos que le falten a cada compañero en pie,
	# por separado. Con dos 战士 (100 de vida).
	var l := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(0, 3), Vector2i(0, 4)] as Array[Vector2i], Jugador.CLASE_BERSERKER)
	l.enemigos[0].velocidad = 5.0
	var lider := l.guerrero
	var a := l.personajes[1]
	var c := l.personajes[2]
	l.combate.elegir_lider(lider)
	l.jugador.efecto_de_lider_desbloqueado = true
	l.arrancar()
	_igual(lider.clase.ataque_de_equipo, 0.0, "con sus compañeros sanos, nada")
	# Con una vida puesta a mano, el reparto llega al cambiar los stats (en el juego, tras la acción que la cambia).
	a.jugador.vida = 85.0
	c.jugador.vida = 85.0
	l.jugador.actualizar_stats_finales()
	_igual(lider.clase.ataque_de_equipo, 0.0, "15 y 15 de menos: nada (cada uno por separado)")
	_igual(lider.velocidad_de_equipo, 0.0, "ni velocidad")
	a.jugador.vida = 75.0
	c.jugador.vida = 75.0
	l.jugador.actualizar_stats_finales()
	_igual(lider.clase.ataque_de_equipo, 2.0, "25 y 25 de menos: +2 de ataque")
	_igual(lider.velocidad_de_equipo, 2.0, "y +2 de velocidad")
	_igual(lider.clase.ataque_en_combate(l.jugador), 52.0, "su ataque de combate: 50 + 2")
	_igual(lider.velocidad_actual(), 102.0, "su velocidad: 100 + 2")
	_igual(Idioma.unir(l.combate.textos_estado(lider), " | ")[Idioma.ZH], "队长效果:攻击力+2,速度+2", "su estado lo dice")
	_igual(Idioma.unir(l.combate.textos_estado(lider), " | ")[Idioma.EN], "Leader effect: attack +2, speed +2", "también en inglés")
	_igual(a.clase.ataque_de_equipo, 0.0, "a los compañeros no les da nada")
	_cierto(not (Idioma.unir(l.combate.textos_estado(a), " | ")[Idioma.ES] as String).contains("líder"), "ni lo dice su estado")
	# Su propia vida no cuenta para el efecto de líder (sí para su pasiva avanzada): con 130, 50 + 7 + 2.
	l.jugador.vida = 130.0
	l.jugador.actualizar_stats_finales()
	_igual(lider.clase.ataque_de_equipo, 2.0, "su propia vida no cuenta para el efecto de líder")
	_igual(lider.clase.ataque_en_combate(l.jugador), 59.0, "pero sí para su pasiva avanzada: 50 + 7 + 2")
	_igual(lider.velocidad_actual(), 109.0, "y su velocidad: 100 + 7 + 2")
	_igual(Idioma.unir(l.combate.textos_estado(lider), " | ")[Idioma.ZH], "进阶被动:攻击力+7,速度+7 | 队长效果:攻击力+2,速度+2", "su estado, con las dos")
	# Los caídos no cuentan: uno caído y el otro con 40 de menos → +2 (no +2 + 5).
	c.jugador.vida = 0.0
	a.jugador.vida = 60.0
	l.jugador.actualizar_stats_finales()
	_igual(lider.clase.ataque_de_equipo, 2.0, "los caídos no cuentan")
	_igual(lider.velocidad_de_equipo, 2.0, "tampoco para la velocidad")
	# Sin el efecto desbloqueado, nada.
	l.jugador.efecto_de_lider_desbloqueado = false
	l.jugador.actualizar_stats_finales()
	_igual(lider.clase.ataque_de_equipo, 0.0, "sin el efecto desbloqueado, nada")
	_igual(lider.velocidad_de_equipo, 0.0, "ni velocidad")
	# Al acabar el combate se quita lo que ganaba, el ataque y también la velocidad (lo vieron los combates simulados).
	l.jugador.efecto_de_lider_desbloqueado = true
	l.jugador.actualizar_stats_finales()
	_igual(lider.velocidad_de_equipo, 2.0, "(otra vez con el efecto: +2)")
	l.enemigos[0].enemigo.vida = 0.0
	l.esperar(0.05)
	_cierto(l.combate.fase == CombateATB.Fase.TERMINADO and l.combate.victoria, "cae el slime y se gana")
	_igual(lider.clase.ataque_de_equipo, 0.0, "al acabar se quita su ataque de líder")
	_igual(lider.velocidad_de_equipo, 0.0, "y su velocidad de líder")
	_igual(lider.velocidad_actual(), 100.0 + Berserker.velocidad_de_la_pasiva_avanzada(l.jugador), "le queda la de su pasiva avanzada")
	# Un 狂战士 compañero de un 战士 líder con 3 capas lleva lo que le da el líder, con el texto de los compañeros.
	var w := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(0, 3)] as Array[Vector2i], Jugador.CLASE_GUERRERO, [Jugador.CLASE_BERSERKER] as Array[String])
	w.enemigos[0].velocidad = 5.0
	w.combate.elegir_lider(w.guerrero)
	w.jugador.efecto_de_lider_desbloqueado = true
	w.arrancar()
	w.clase.capas = 3
	w.jugador.actualizar_stats_finales()
	var companero := w.personajes[1]
	_igual(companero.clase.ataque_de_equipo, 9.0, "el 狂战士 compañero recibe +9 del 战士 líder")
	_igual(companero.velocidad_de_equipo, 0.0, "y nada de velocidad")
	_igual(Idioma.unir(w.combate.textos_estado(companero), " | ")[Idioma.ZH], "队长效果:攻击力+9.0,防御力+6.8", "con el texto de los compañeros")
	_igual(w.guerrero.clase.ataque_de_equipo, 0.0, "y el 战士 líder no gana nada él")


## Fase 10: lo que sabe del 狂战士 la IA de nivel 5 (玩家最强一击 y 主动对策, ramas 狂战士).
func _probar_ia_contra_el_berserker() -> void:
	_empezar("IA de nivel 5 contra el 狂战士")
	var banco := _banco_ia(5, HABILIDADES_BASICAS, 200.0, 50.0, Jugador.CLASE_BERSERKER)
	var k := banco.combate.clase as Berserker
	_cierto(k != null, "por turnos también se crea su clase (para la IA)")
	if k == null:
		return
	var j := banco.jugador
	var ia := IAEnemigo.new(banco.combate.duelo)
	# Con la vida llena y sin energía, el básico: 50 × 50 % × 1,035 (crítico medio: 5 %, 170) × 0,75.
	var basico := 50.0 * 0.5 * 1.035 * 0.75
	_igual(k.golpes_previstos(ia), [basico] as Array[float], "sin energía, el básico")
	# Con 30 de energía, también la 2 (no es crítica): 50 × 50 % × 0,75 = 18,75.
	j.energia = 30.0
	_igual(k.golpes_previstos(ia), [basico, 18.75] as Array[float], "con 30, también la 2")
	# Con 100, también la definitiva: 50 × 75 % × 0,75 = 28,125.
	j.energia = 100.0
	_igual(k.golpes_previstos(ia), [basico, 18.75, 28.125] as Array[float], "con 100, también la definitiva")
	# Con 100 de vida (100 de menos: +10 de ataque) cuenta la vida perdida: la 2, (30 + 50) × 0,75 = 60; la
	# definitiva, (45 + 75) × 0,75 = 90.
	j.vida = 100.0
	_igual(k.golpes_previstos(ia), [60.0 * 0.5 * 1.035 * 0.75, 60.0, 90.0] as Array[float], "con 100 de menos cuenta la vida perdida")
	_igual(ia.golpe_mas_fuerte_del_jugador(), 90.0, "lo más fuerte, la definitiva: 90")
	# Con la habilidad 1 puesta, su ataque la lleva mientras duren sus segundos: +20 → la 2, (40 + 50) × 0,75 = 67,5.
	j.energia = 30.0
	k.ataque_habilidad_1 = 20.0
	k.segundos_habilidad_1 = 15.0
	_igual(k.golpes_previstos(ia), [80.0 * 0.5 * 1.035 * 0.75, 67.5] as Array[float], "con la habilidad 1, su ataque la lleva")
	k.ataque_habilidad_1 = 0.0
	k.segundos_habilidad_1 = 0.0
	# 主动对策: con la mitad de la vida o más, nada; por debajo, su ataque más doloroso, con la frase del original. No
	# hace falta la pasiva 1: es por su vida (como en eljuego.py).
	_cierto(k.contramedida_activa(ia, 30.0) == null, "con el 50 % justo, nada que contrarrestar")
	j.vida = 99.0
	var contramedida := k.contramedida_activa(ia, 30.0)
	_cierto(contramedida != null, "por debajo del 50 %, contramedida")
	if contramedida == null:
		return
	_igual(contramedida.casilla, C_FUERTE, "su ataque más doloroso: el golpe fuerte")
	_igual(contramedida.explicacion, {
		"zh": "史莱姆知道你越残越危险，想速战速决！",
		"es": "Slime sabe que cuanta menos vida tienes más peligroso eres, ¡y quiere acabar rápido!",
		"en": "Slime knows that the less HP you have, the more dangerous you are, and wants to finish fast!",
	}, "explica por qué, en los tres idiomas")
	_cierto(not j.pasiva_1_desbloqueada, "(sin la pasiva 1)")
	j.energia = 0.0
	_decide(banco, [NO_FALLA], [], C_FUERTE, "en su decisión, el golpe fuerte")
	_igual(banco.enemigo.explicacion_contramedida[Idioma.ZH], "史莱姆知道你越残越危险，想速战速决！", "y lo apunta")


## Fase 10: combates enteros con un 狂战士 en el equipo (2 a 4, con las otras clases al azar; uno de ellos de líder). Lo
## suyo tiene que salir en el registro, el robo de vida solo por la depuración, y nada puede quedar en un estado
## imposible (ver _estado_imposible_atb(): también lo que gana el propio líder y el enfriamiento con su velocidad).
func _probar_combates_atb_con_el_berserker() -> void:
	_empezar("Tiempo real: combates enteros con el 狂战士 en el equipo")
	var capitulos: Array = Datos.lista(Datos.S_CAPITULOS, "章节列表")
	var tipos: Array[int] = [Encuentros.Tipo.NORMAL, Encuentros.Tipo.ELITE, Encuentros.Tipo.JEFE, Encuentros.Tipo.JEFE_IMPROVISADO]
	var multiplicadores: Array = Datos.lista_atb(Datos.A_TIEMPO, "时间倍率")
	var clases: Array[String] = [Jugador.CLASE_GUERRERO, Jugador.CLASE_TANQUE, Jugador.CLASE_ASESINO, Jugador.CLASE_ESCUDERO_ESPINAS,
			Jugador.CLASE_BLINDADO, Jugador.CLASE_BERSERKER]
	var cuentas := {"combates": 0, "victorias": 0, "derrotas": 0, "mensajes": 0, "huecos": 0, "ordenes": 0, "de_lider": 0,
			"el_lider_gana": 0, "mas_deprisa": 0, "con_ajustes": 0, "robos": 0, "robo_en_el_registro": 0}
	var problemas: Array[String] = []
	var marcas := {
		"la habilidad 1": "（接下来15秒有效）",
		"la habilidad 1 se acaba": "【燃起来了！】的攻击力加成结束了。",
		"la habilidad 2": "你使用了【破釜沉舟】！",
		"la habilidad 2 sin energía": ">> 能量不足!（需要30点）",
		"la definitiva": "你使用了【虐待狂】！",
	}
	var vistas := {}
	var azar_de_clases := Azar.new(113)
	for i in 120:
		var semilla := 4000 + i
		var equipo := 2 + i % 3
		var de_este: Array[String] = []
		for j in equipo:
			de_este.append(clases[azar_de_clases.entero(0, clases.size() - 1)])
		de_este[azar_de_clases.entero(0, equipo - 1)] = Jugador.CLASE_BERSERKER
		var registro := _combate_atb_simulado(semilla, capitulos[i % capitulos.size()], tipos[i % tipos.size()],
				float(multiplicadores[i % multiplicadores.size()]), 0.5, equipo, de_este)
		cuentas["combates"] += 1
		cuentas["mensajes"] += registro["mensajes"].size()
		cuentas["ordenes"] += registro["ordenes"]
		if registro["lider_activo"] == Jugador.CLASE_BERSERKER:
			cuentas["de_lider"] += 1
		if registro["propio_del_lider"] > 0.0:
			cuentas["el_lider_gana"] += 1
		if registro["velocidad_de_mas"] > 0.0:
			cuentas["mas_deprisa"] += 1
		if registro["ajustes"] > 0:
			cuentas["con_ajustes"] += 1
		for texto: Dictionary in registro["mensajes"] + registro["depuraciones"]:
			for codigo in Idioma.CODIGOS:
				if not texto.has(codigo) or (texto[codigo] as String).is_empty() or (texto[codigo] as String).contains("{"):
					cuentas["huecos"] += 1
		for texto: Dictionary in registro["mensajes"]:
			for nombre: String in marcas:
				if (texto[Idioma.ZH] as String).contains(marcas[nombre]):
					vistas[nombre] = vistas.get(nombre, 0) + 1
			if (texto[Idioma.ZH] as String).contains("吸血恢复了"):
				cuentas["robo_en_el_registro"] += 1
		for texto: Dictionary in registro["depuraciones"]:
			if (texto[Idioma.ZH] as String).contains("吸血恢复了"):
				cuentas["robos"] += 1
		problemas.append_array(registro["problemas"])
		cuentas["victorias" if registro["victoria"] else "derrotas"] += 1
	_igual(problemas, [] as Array[String], "120 combates con el 狂战士: terminan, sin estados imposibles")
	_cierto(cuentas["victorias"] > 0 and cuentas["derrotas"] > 0, "hubo victorias y derrotas (%d / %d)" % [cuentas["victorias"], cuentas["derrotas"]])
	_igual(cuentas["huecos"], 0, "ningún mensaje con huecos o sin algún idioma (de %d)" % cuentas["mensajes"])
	_cierto(cuentas["de_lider"] > 0, "el 狂战士 fue líder con su efecto (%d)" % cuentas["de_lider"])
	_cierto(cuentas["el_lider_gana"] > 0, "y ganó ataque por sus compañeros heridos (%d combates)" % cuentas["el_lider_gana"])
	_cierto(cuentas["mas_deprisa"] > 0, "alguna vez fue más deprisa que su velocidad de la tabla (%d combates)" % cuentas["mas_deprisa"])
	_cierto(cuentas["con_ajustes"] > 0, "algún enfriamiento que corría se ajustó a una velocidad nueva (%d combates)" % cuentas["con_ajustes"])
	_cierto(cuentas["robos"] > 0, "el robo de vida salió por la depuración (%d)" % cuentas["robos"])
	_igual(cuentas["robo_en_el_registro"], 0, "y nunca en el registro del jugador")
	for nombre: String in marcas:
		_cierto(vistas.get(nombre, 0) > 0, "se vio: %s (%d)" % [nombre, vistas.get(nombre, 0)])
	print("    %d combates con el 狂战士, %d victorias, %d órdenes, %d mensajes; vistos: %s; cuentas: %s" % [cuentas["combates"],
			cuentas["victorias"], cuentas["ordenes"], cuentas["mensajes"], vistas, cuentas])
	# La misma semilla da el mismo combate, vaya el reloj como vaya, también cuando el 狂战士 líder gana velocidad por sus
	# compañeros mientras se enfría: la primera semilla (desde 4500) en que pasa, con un 狂战士, un 刺客 y un 坦克.
	var equipo_fijo: Array[String] = [Jugador.CLASE_BERSERKER, Jugador.CLASE_ASESINO, Jugador.CLASE_TANQUE]
	var elegida := -1
	for semilla in range(4500, 4600):
		var prueba := _combate_atb_simulado(semilla, "第二章", Encuentros.Tipo.NORMAL, 1.0, CombateATB.PASO, 3, equipo_fijo)
		if prueba["lider_activo"] == Jugador.CLASE_BERSERKER and prueba["propio_del_lider"] > 0.0 and prueba["ajustes"] > 0:
			elegida = semilla
			break
	_cierto(elegida >= 0, "hay una semilla en que el 狂战士 líder gana velocidad mientras se enfría (la %d)" % elegida)
	if elegida < 0:
		return
	var lento := _combate_atb_simulado(elegida, "第二章", Encuentros.Tipo.NORMAL, 1.0, 1.0 / 60.0, 3, equipo_fijo)
	var rapido := _combate_atb_simulado(elegida, "第二章", Encuentros.Tipo.NORMAL, 3.0, 1.0, 3, equipo_fijo)
	_cierto(lento["ajustes"] > 0 and lento["propio_del_lider"] > 0.0, "en pasos de 1/60 s se ve el ajuste")
	_igual(rapido["mensajes"], lento["mensajes"], "misma semilla, mismo combate (×1 en pasos de 1/60 s y ×3 en pasos de 1 s)")
	_igual(rapido["depuraciones"], lento["depuraciones"], "y los mismos avisos de depuración")
	_igual(rapido["tiempo"], lento["tiempo"], "y acaba en el mismo segundo")


## Fase 10 (重装骑士): lo compartido que añade, probado sin él (con GuerreroDeFormas): los nombres de las habilidades por
## forma, el odio de la clase, la energía de más del básico y el daño de más o de menos que da el líder a sus compañeros.
func _probar_ganchos_del_caballero() -> void:
	_empezar("Tiempo real: nombres por forma, odio de la clase, energía del básico y daño que da el líder")
	# Los nombres (技能中文名() con 形态): el 重装骑士 tiene los de las habilidades 1–3 por forma en 技能名字表.
	var k := Jugador.crear(Jugador.CLASE_CABALLERO)
	var esperados := {
		"防御形态": ["普攻", "举盾", "转守为攻", "不倒城墙", "专一", "快充"],
		"攻击形态": ["普攻", "大力打击", "转攻为守", "全力打击", "专一", "快充"],
	}
	for forma: String in esperados:
		for ranura in 6:
			_igual(k.nombre_habilidad(ranura, forma), esperados[forma][ranura], "%s, ranura %d" % [forma, ranura])
	_igual(k.nombre_habilidad(1), "技能1", "sin forma, las que la tienen dan el nombre de la ranura")
	_igual(k.nombre_habilidad(5), "快充", "y las que no, el suyo")
	_igual(Jugador.crear(Jugador.CLASE_GUERRERO).nombre_habilidad(1, "防御形态"), "自我鼓励", "una clase sin formas no hace caso de la forma")
	# El 技能名 de los textos va con la forma de su clase.
	var de_formas := GuerreroDeFormas.new()
	de_formas.forma_de_ahora = "攻击形态"
	var duelo := Duelo.new(k, de_formas, null, AzarGuion.new())
	var texto := Idioma.formatear("你使用了【{技能名(1)}】！", duelo.entorno_texto())
	_igual(texto[Idioma.ZH], "你使用了【大力打击】！", "技能名, con la forma de ahora")
	_igual(texto[Idioma.ES], "¡Usas【Golpe Potente】!", "también en español")
	de_formas.forma_de_ahora = "防御形态"
	_igual(Idioma.formatear("你使用了【{技能名(1)}】！", duelo.entorno_texto())[Idioma.EN], "You use【Raise Shield】!", "y si cambia, el de la otra")

	# El odio de la clase (×1,2: 120) y, encima, el del líder (−20 %: 96).
	var u := Unidad.de_personaje(Jugador.crear(Jugador.CLASE_GUERRERO), de_formas)
	_igual(u.odio_base_actual(), 100.0, "sin nada, el de la tabla")
	de_formas.odio_por = 1.2
	_igual(u.odio_base_actual(), 120.0, "con lo de su clase: 100 × 1,2")
	u.odio_de_equipo = -20.0
	_igual(u.odio_base_actual(), 96.0, "y lo del líder, encima: 120 × 0,8")
	# En combate, a 7 casillas del slime: 120 − 7 × 5 = 85; con la mitad de base (50), el mínimo es el 50 % de 50.
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(7, 2)] as Array[Vector2i], Vector2i(0, 2), false)
	b.enemigos[0].velocidad = 5.0
	var con_odio := GuerreroDeFormas.new()
	con_odio.odio_por = 1.2
	b.guerrero.clase = con_odio
	b.arrancar()
	_igual(b.combate.odio_de(b.guerrero, b.enemigos[0]), 85.0, "en combate cuenta: 120 − 35")
	con_odio.odio_por = 0.5
	_igual(b.combate.odio_de(b.guerrero, b.enemigos[0]), 25.0, "y su mínimo, en el acto: 50 − 35 = 15 → 25")

	# La energía de más del básico, solo si acierta.
	var e := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false)
	e.enemigos[0].velocidad = 5.0
	var con_energia := GuerreroDeFormas.new()
	con_energia.energia_de_mas = 7.0
	e.guerrero.clase = con_energia
	e.arrancar()
	e.esperar(5.0)
	e.jugador.energia = 0.0
	e.azar.guion([1], [50.0])
	_cierto(e.combate.ordenar(e.guerrero, Duelo.Accion.BASICO, e.enemigos[0]), "un básico que acierta")
	_igual(e.jugador.energia, 25.0 + 7.0, "da la energía de siempre (25) y 7 de más")
	e.esperar(5.0)
	e.azar.guion([100], [])
	_cierto(e.combate.ordenar(e.guerrero, Duelo.Accion.BASICO, e.enemigos[0]), "uno que falla")
	_igual(e.jugador.energia, 32.0, "no da nada")
	_cierto(e.sin_tiradas_pendientes(), "energía del básico: las tiradas justas")

	# El daño de más o de menos que da el líder a sus compañeros en pie (a él, nada), sumado a lo suyo y con los topes.
	var l := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 5), false,
			[Vector2i(0, 2)] as Array[Vector2i])
	l.enemigos[0].velocidad = 5.0
	var lider_de_dano := GuerreroDeFormas.new()
	lider_de_dano.bono_que_da = 15.0
	l.guerrero.clase = lider_de_dano
	l.combate.elegir_lider(l.guerrero)
	l.jugador.efecto_de_lider_desbloqueado = true
	l.arrancar()
	var companero := l.personajes[1]
	var slime := l.enemigos[0]
	var duelo_companero := l.combate.duelo_entre(companero, slime)
	_igual(companero.clase.bono_dano_de_equipo, 15.0, "el compañero hace un 15 % más")
	_igual(l.guerrero.clase.bono_dano_de_equipo, 0.0, "el líder, no")
	_igual(duelo_companero.bono_dano_hecho(), 15.0, "va a su 造成伤害加成")
	l.azar.guion([1], [50.0])
	_igual(duelo_companero.atacar_enemigo(50.0), 60.0 * 0.5 * RESTO_ENEMIGO * 1.15, "un golpe de 30: 30 × 0,75 × 1,15")
	companero.jugador.bono_dano_hecho = 90.0
	_igual(duelo_companero.bono_dano_hecho(), 105.0, "sumado a lo suyo: 90 + 15")
	l.azar.guion([1], [50.0])
	_igual(duelo_companero.atacar_enemigo(50.0), 60.0 * 0.5 * RESTO_ENEMIGO * 2.0, "con el tope de siempre (100 %)")
	companero.jugador.bono_dano_hecho = 0.0
	_igual(Idioma.unir(l.combate.textos_estado(companero), " | ")[Idioma.ZH], "队长效果:造成的伤害+15%", "su estado lo dice")
	_igual(Idioma.unir(l.combate.textos_estado(companero), " | ")[Idioma.ES], "Efecto de líder: daño que haces +15%", "también en español")
	_cierto(not (Idioma.unir(l.combate.textos_estado(l.guerrero), " | ")[Idioma.ES] as String).contains("líder"), "el del líder, no")
	# Si cambia lo que da (como al cambiar de forma el 重装骑士), con Jugador.stats_cambiados se reparte en el acto.
	lider_de_dano.bono_que_da = 0.0
	lider_de_dano.reduccion_que_da = 15.0
	l.jugador.stats_cambiados.emit()
	_igual(companero.clase.bono_dano_de_equipo, 0.0, "en el acto: ya no hace más daño")
	_igual(companero.clase.reduccion_dano_de_equipo, 15.0, "y recibe un 15 % menos")
	_igual(duelo_companero.reduccion_dano_recibido(), 15.0, "va a su 受到伤害减免")
	l.azar.guion([1], [99.0])
	var vida := companero.jugador.vida
	duelo_companero.atacar_jugador(20.0)
	_igual(vida - companero.jugador.vida, 20.0 * RESTO_GUERRERO * 0.85, "un golpe de 20: × 0,85")
	companero.jugador.reduccion_dano_recibido = 90.0
	_igual(duelo_companero.reduccion_dano_recibido(), 95.0, "sumado a lo suyo, con el tope de siempre (95 %)")
	companero.jugador.reduccion_dano_recibido = 0.0
	_igual(Idioma.unir(l.combate.textos_estado(companero), " | ")[Idioma.EN], "Leader effect: damage taken -15%", "su estado lo dice")
	_igual(l.guerrero.clase.reduccion_dano_de_equipo, 0.0, "al líder, nada")
	_cierto(_efecto_de_lider_imposible(l.combate).is_empty(), "el reparto que miran los combates simulados, bien")
	# Si cae el líder, se acaba.
	l.jugador.vida = 0.0
	l.esperar(0.05)
	_igual(companero.clase.reduccion_dano_de_equipo, 0.0, "si cae el líder, se acaba")
	_cierto(l.sin_tiradas_pendientes(), "daño del líder: las tiradas justas")


## Fase 10: un 重装骑士 en (0, 2) y un slime al lado, en (1, 2), tan lento que no actúa (100 s), con 100 de energía y listo
## (empieza en 防御形态, a velocidad 80: 6,25 s). Con `companeros`, otros personajes detrás (de `clases_companeros`; si no,
## 战士) y, con `lider` ≥ 0, ese de líder con el efecto desbloqueado.
func _banco_caballero(companeros: Array[Vector2i] = [], clases_companeros: Array[String] = [], lider: int = -1) -> BancoATB:
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			companeros, Jugador.CLASE_CABALLERO, clases_companeros)
	b.enemigos[0].velocidad = 5.0
	if lider >= 0:
		b.combate.elegir_lider(b.personajes[lider])
		b.personajes[lider].jugador.efecto_de_lider_desbloqueado = true
	b.arrancar()
	b.jugador.energia = 100.0
	b.esperar(6.25)
	b.leer(Idioma.ES)
	return b


## Fase 10: el 重装骑士 (avanzada del 战士) en tiempo real: sus datos, el 转职 con los stats fijos, las formas y la
## habilidad 1 en cada una.
func _probar_caballero() -> void:
	_empezar("重装骑士: 转职, datos, formas y la habilidad 1 (举盾 / 大力打击)")
	var fila := Datos.tabla_atb(Datos.A_HABILIDADES, Jugador.CLASE_CABALLERO)
	var esperados := {"护盾持续秒数": 15.0, "技能2持续秒数": 5.0, "大招持续秒数": 15.0, "被动1持续秒数": 20.0, "防御形态防御力": 75.0,
			"攻击形态攻击力": 75.0, "防御形态速度": -20.0, "攻击形态速度": 20.0, "防御形态嘲讽值": 20.0, "攻击形态嘲讽值": -20.0}
	for clave: String in esperados:
		_igual(float(fila.get(clave, -1000.0)), esperados[clave], "技能 / 重装骑士 / %s" % clave)
	var del_lider := Datos.tabla_atb(Datos.A_LIDER, Jugador.CLASE_CABALLERO)
	_igual(del_lider.get("防御形态造成伤害加成", -1.0), 15.0, "efecto de líder en 防御形态: +15 % de daño hecho")
	_igual(del_lider.get("攻击形态受到伤害减免", -1.0), 15.0, "en 攻击形态: −15 % de daño recibido")
	for seccion: String in [Datos.A_HABILIDADES, Datos.A_LIDER, Datos.A_EVOLUCION]:
		_cierto((Datos.atb[seccion]["出处"] as Dictionary).has(Jugador.CLASE_CABALLERO), "%s / 重装骑士 tiene su referencia" % seccion)
	# La pasiva avanzada de descripciones_habilidades.json (cambios del usuario: defensa de 防御形态 +75, ataque de 攻击形态
	# +75, la velocidad y el odio del PDF), en los 6 niveles.
	for nivel in 6:
		var avanzada := Idioma.descripcion_habilidad(Jugador.CLASE_CABALLERO, nivel, 6)
		_igual(avanzada[Idioma.ZH], "有两种形态。防御形态:攻击力-50%,防御力+75%,速度-20%,嘲讽值+20% | 攻击形态:攻击力+75%,防御力-50%,速度+20%,嘲讽值-20%。现在是【防御形态】",
				"pasiva avanzada del nivel %d, en chino" % nivel)
		_igual(avanzada[Idioma.ES], "Tiene dos modos. Modo Defensa: ataque -50%, defensa +75%, velocidad -20%, odio +20% | Modo Ataque: ataque +75%, defensa -50%, velocidad +20%, odio -20%. Ahora estás en【Modo Defensa】",
				"en español (nivel %d)" % nivel)
		_igual(avanzada[Idioma.EN], "Has two modes. Defense Mode: attack -50%, defense +75%, speed -20%, aggro +20% | Attack Mode: attack +75%, defense -50%, speed +20%, aggro -20%. You're now in【Defense Mode】",
				"en inglés (nivel %d)" % nivel)
	# El 转职: del 战士 (100 / 60 / 45) a los fijos del PDF, 80 / 100 / 100 (no los % de 转职数值改动: 75 / 78 / 58,5).
	var j := Jugador.crear(Jugador.CLASE_CABALLERO)
	_igual(j.clase, Jugador.CLASE_CABALLERO, "se crea como 重装骑士")
	_igual([j.vida_max_base, j.ataque_base, j.defensa_base], [80.0, 100.0, 100.0], "vida, ataque y defensa base fijos: 80 / 100 / 100")
	_igual([j.ataque, j.defensa], [100.0, 100.0], "sin extras, los mismos")
	_igual(j.vida, 80.0, "la vida baja lo mismo que la máxima (100 → 80)")
	_igual(j.energia_por_basico, 20.0, "el básico da 20 de energía (进阶职业_普攻获得能量)")
	_igual(j.valores_habilidad, [50.0, 25.0, 75.0, 25.0, 35.0, 75.0, 50.0, 100.0, 0.0, 0.0] as Array[float], "con la tabla de niveles del 重装骑士")
	var con_extras := Jugador.crear(Jugador.CLASE_GUERRERO)
	con_extras.extra_ataque = 10.0
	con_extras.vida = 60.0
	con_extras.evolucionar(Jugador.CLASE_CABALLERO)
	_igual(con_extras.ataque, 110.0, "los extras se quedan: 100 + 10")
	_igual(con_extras.vida, 40.0, "con 60 de vida, 60 − 20 = 40")
	var con_pre := Jugador.crear(Jugador.CLASE_GUERRERO)
	con_pre.pre_avanzada_desbloqueada = true
	con_pre.evolucionar(Jugador.CLASE_CABALLERO)
	_igual(con_pre.ataque, 100.0, "la pre-avanzada ya no suma (转职后保留准进阶加成 = False)")

	# En combate: empieza en 防御形态 (ataque −50 %, defensa +75 %, velocidad 80, odio 120).
	var b := _banco_caballero()
	var u := b.guerrero
	var k := u.clase as CaballeroAcorazado
	_cierto(k != null, "el 重装骑士 del combate es un CaballeroAcorazado (Registro)")
	if k == null:
		return
	_igual(k.forma(), CaballeroAcorazado.FORMA_DEFENSA, "empieza en 防御形态")
	_igual(k.ataque_en_combate(b.jugador), 50.0, "ataque de combate: 100 × (1 − 50 %)")
	_igual(k.defensa_en_combate(b.jugador), 175.0, "defensa: 100 × (1 + 75 %)")
	_igual(u.velocidad_actual(), 80.0, "velocidad: 100 × 0,8")
	_igual(u.odio_base_actual(), 120.0, "odio base: 100 × 1,2")
	_cierto(b.eventos.has("lista 重装骑士 6.25"), "su primer enfriamiento, a 80: listo a los 6,25 s (%s)" % [b.eventos])
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "【防御形态】", "su estado: la forma")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ES], "【Modo Defensa】", "también en español")
	_cierto(b.combate.necesita_objetivo(u, Duelo.Accion.BASICO), "el básico va contra un enemigo")
	for accion: int in [Duelo.Accion.HABILIDAD_1, Duelo.Accion.HABILIDAD_2, Duelo.Accion.DEFINITIVA]:
		_cierto(not b.combate.necesita_objetivo(u, accion), "en 防御形态, la acción %d es sobre sí mismo" % accion)
	_igual(b.jugador.nombre_habilidad(1, k.forma()), "举盾", "la habilidad 1 se llama 举盾")

	# 举盾: escudo del 25 % de la defensa (43,75), hasta el 75 % (131,25); 25 de energía; 15 s desde el último.
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1), "举盾")
	_igual(b.jugador.escudo, 43.75, "escudo: 175 × 25 %")
	_igual(b.jugador.energia, 75.0, "gasta 25 de energía")
	_igual(k.segundos_escudo, 15.0, "dura 15 s")
	_igual(b.leer(Idioma.ZH), ["你使用了【举盾】！获得了44点护盾（44/131）"] as Array[String], "su aviso, el del original")
	_igual(u.enfriamiento, 6.25, "y su enfriamiento, a 80")
	b.esperar(6.25)
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1), "otra vez")
	_igual(b.jugador.escudo, 87.5, "se suma: 87,5")
	_igual(k.segundos_escudo, 15.0, "y vuelven a empezar los 15 s")
	b.esperar(6.25)
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1), "y otra")
	_igual(b.jugador.escudo, 131.25, "hasta el tope: 131,25")
	_igual(b.jugador.energia, 25.0, "75 de energía gastados")
	b.esperar(6.25)
	b.leer(Idioma.ES)
	_cierto(not b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1), "con el escudo lleno no se usa")
	_igual(b.leer(Idioma.ES), [">> ¡Tu escudo ya está lleno! (máximo 131)"] as Array[String], "con el aviso del original")
	_igual(b.jugador.energia, 25.0, "no gasta energía")
	_cierto(b.combate.puede_actuar(u), "ni la acción")
	b.esperar(8.7)
	_igual(b.jugador.escudo, 131.25, "a los 14,95 s del último sigue")
	b.esperar(0.05)
	_igual(b.jugador.escudo, 0.0, "a los 15 s se va entero")
	_igual(b.leer(Idioma.ZH), [">> 护盾的时间到了，131点护盾消失了。"] as Array[String], "con su aviso")
	b.jugador.energia = 0.0
	_cierto(not b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1), "sin 25 de energía no se usa")
	_igual(b.leer(Idioma.ES), [">> ¡No tienes suficiente energía! (necesitas 25)"] as Array[String], "con el aviso del original")

	# 大力打击 (攻击形态, aquí sin pasar por el golpe que lo cambia): 75 % de 175 de ataque; necesita 25 de energía y la
	# gasta solo si acierta.
	k.cambiar_de_forma(b.combate.duelo_propio(u), CaballeroAcorazado.FORMA_ATAQUE)
	_igual(b.leer(Idioma.ES), [">> ¡Cambias a【Modo Ataque】!"] as Array[String], "el aviso del cambio (sin la pasiva 1, nada más)")
	_igual(k.ataque_en_combate(b.jugador), 175.0, "en 攻击形态, ataque 100 × (1 + 75 %)")
	_igual(k.defensa_en_combate(b.jugador), 50.0, "defensa 100 × (1 − 50 %)")
	_igual(u.velocidad_actual(), 120.0, "velocidad 120")
	_igual(u.odio_base_actual(), 80.0, "odio base 80")
	for accion: int in Duelo.Accion.values():
		_cierto(b.combate.necesita_objetivo(u, accion), "en 攻击形态, la acción %d va contra un enemigo" % accion)
	_igual(b.jugador.nombre_habilidad(1, k.forma()), "大力打击", "y la habilidad 1 se llama 大力打击")
	b.jugador.energia = 24.0
	_cierto(not b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1, b.enemigos[0]), "sin 25 de energía no se usa")
	_igual(b.leer(Idioma.ZH), [">> 能量不足!（需要25点）"] as Array[String], "el aviso del original")
	b.jugador.energia = 100.0
	b.azar.guion([1], [50.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1, b.enemigos[0]), "大力打击")
	_igual(b.enemigos[0].enemigo.vida, 200.0 - 131.25 * RESTO_ENEMIGO, "175 × 75 % × 0,75")
	_igual(b.jugador.energia, 75.0, "gasta 25")
	_igual(b.leer(Idioma.ES), ["¡Usas【Golpe Potente】!", "¡Le haces 98 de daño a Slime!"] as Array[String], "sus avisos")
	_igual(u.enfriamiento, 5.0 / 1.2, "su enfriamiento, a 120")
	b.esperar(4.2)
	b.azar.guion([100], [])
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1, b.enemigos[0]), "otra vez, y falla")
	_igual(b.jugador.energia, 75.0, "si falla, no gasta")
	_cierto(b.sin_tiradas_pendientes(), "举盾 y 大力打击: las tiradas justas")


## Fase 10: los cambios de forma del 重装骑士 (转守为攻, al recibir el golpe; 转攻为守, al acertar) y 专一.
func _probar_caballero_formas() -> void:
	_empezar("重装骑士: 转守为攻, 转攻为守 y 专一")
	var b := _banco_caballero()
	var u := b.guerrero
	var k := u.clase as CaballeroAcorazado
	if k == null:
		_cierto(false, "el 重装骑士 del combate es un CaballeroAcorazado")
		return
	var slime := b.enemigos[0]
	var con_el_slime := b.combate.duelo_entre(u, slime)
	# 转守为攻: durante 5 s, el primer golpe que le haga daño lleva −25 % y lo pasa a 攻击形态.
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2), "转守为攻")
	_igual(k.reduccion_proximo_golpe, 25.0, "prepara −25 %")
	_igual(k.segundos_habilidad_2, 5.0, "durante 5 s")
	_igual(b.jugador.energia, 100.0, "no cuesta energía")
	_igual(b.leer(Idioma.ZH), ["你使用了【转守为攻】！5秒内敌人下一次对你造成的伤害减少25%，受到伤害后切换成攻击形态（没受到伤害就取消）"] as Array[String],
			"su aviso, en segundos")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "【防御形态】 | 转守为攻:下次受到的伤害-25%(还剩5秒)", "su estado")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ES],
			"【Modo Defensa】 | De la Defensa al Ataque: próximo daño que recibes -25% (quedan 5 s)", "también en español")
	# Preparada no se vuelve a usar (aquí a mano: a 80 vuelve a estar listo cuando ya se ha acabado).
	_cierto(not b.combate.duelo_propio(u).usar(Duelo.Accion.HABILIDAD_2), "preparada, no se vuelve a usar")
	_igual(b.leer(Idioma.ES), [">> ¡Ya lo tienes preparado, el próximo daño que recibas será menor!"] as Array[String], "el aviso del original")
	# Al cabo de 1 s le pega el slime (20): pasa a 攻击形态, y lo que le queda del enfriamiento (5,25 s a 80) se ajusta en el
	# paso siguiente (3,5 s a 120).
	b.esperar(1.0)
	_igual(u.enfriamiento, 5.25, "le quedan 5,25 s")
	b.azar.guion([1], [99.0])
	_igual(con_el_slime.atacar_jugador(20.0), 20.0 * 150.0 / 325.0 * 0.75, "el golpe: 20 × (1 − 175 / 325) × 0,75")
	_igual(k.forma(), CaballeroAcorazado.FORMA_ATAQUE, "pasa a 攻击形态")
	_igual(k.reduccion_proximo_golpe, 0.0, "转守为攻 se gasta")
	_igual(b.leer(Idioma.ZH), ["你受到了7点伤害！", ">> 切换成了【攻击形态】！"] as Array[String], "con el aviso del original")
	_igual(u.velocidad_actual(), 120.0, "va a 120")
	_igual(u.enfriamiento, 5.25, "hasta el paso siguiente, lo que le queda sigue igual")
	b.esperar(0.05)
	_igual(u.enfriamiento, 3.5 - 0.05, "en el paso siguiente: 5,25 s a 80 → 3,5 s a 120, menos ese paso")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ES], "【Modo Ataque】", "su estado")
	_igual(b.jugador.nombre_habilidad(2, k.forma()), "转攻为守", "la habilidad 2 es ahora 转攻为守")

	# 转攻为守: golpe del 50 % (87,5); si falla, no cambia; si acierta, vuelve a 防御形态 y el enfriamiento de esa acción ya
	# es el de 80.
	b.esperar(3.45)
	_cierto(b.combate.puede_actuar(u), "listo")
	b.azar.guion([100], [])
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2, slime), "转攻为守 que falla")
	_igual(b.leer(Idioma.ZH), ["你使用了【转攻为守】！", "……但是落空了！", ">> 没打中，没有切换形态。"] as Array[String], "el aviso del original")
	_igual(k.forma(), CaballeroAcorazado.FORMA_ATAQUE, "sigue en 攻击形态")
	_igual(u.enfriamiento, 5.0 / 1.2, "su enfriamiento, a 120")
	b.esperar(4.2)
	b.azar.guion([1], [50.0])
	var vida_slime := slime.enemigo.vida
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2, slime), "转攻为守 que acierta")
	_igual(vida_slime - slime.enemigo.vida, 87.5 * RESTO_ENEMIGO, "175 × 50 % × 0,75")
	_igual(k.forma(), CaballeroAcorazado.FORMA_DEFENSA, "vuelve a 防御形态")
	_igual(b.jugador.energia, 100.0, "sin gastar energía")
	_igual(u.enfriamiento, 6.25, "y el enfriamiento de esa acción ya va a 80: 6,25 s")
	_igual(b.leer(Idioma.ZH), ["你使用了【转攻为守】！", "对史莱姆造成了66点伤害！", ">> 切换成了【防御形态】！"] as Array[String], "sus avisos")

	# Si en 5 s no le hacen daño, se pierde sin cambiar de forma.
	b.esperar(6.25)
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2), "转守为攻 otra vez")
	b.leer(Idioma.ES)
	b.esperar(4.95)
	_igual(k.reduccion_proximo_golpe, 25.0, "a los 4,95 s sigue preparada")
	b.esperar(0.05)
	_igual(k.reduccion_proximo_golpe, 0.0, "a los 5 s se pierde")
	_igual(k.forma(), CaballeroAcorazado.FORMA_DEFENSA, "sin cambiar de forma")
	_igual(b.leer(Idioma.ES), [">> En 5 s no has recibido daño, así que se cancela【De la Defensa al Ataque】(no cambias de modo)."] as Array[String],
			"con el aviso del original, en segundos")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "【防御形态】", "y ya no sale en su estado")

	# 专一 (pasiva 1, nivel 5: 30 %): al cambiar de forma, +30 % del stat de la forma nueva durante 20 s.
	b.jugador.pasiva_1_desbloqueada = true
	b.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 5)
	b.esperar(1.25)
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2), "转守为攻, con 专一")
	b.leer(Idioma.ES)
	b.azar.guion([1], [99.0])
	con_el_slime.atacar_jugador(20.0)
	_igual(b.leer(Idioma.ZH), ["你受到了7点伤害！", ">> 切换成了【攻击形态】！", ">> 专一：接下来20秒攻击力+30%"] as Array[String], "专一, con sus 20 s")
	_igual(k.segundos_pasiva_1, 20.0, "20 s")
	_igual(k.ataque_en_combate(b.jugador), 205.0, "ataque: 100 × (1 + 75 % + 30 %)")
	_igual(k.defensa_en_combate(b.jugador), 50.0, "la defensa no sube")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "【攻击形态】 | 专一:攻击力+30%(还剩20秒)", "su estado")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.EN], "【Attack Mode】 | Single-Minded: attack +30% (20 s left)", "en inglés")
	# Volver a cambiar en esos 20 s vuelve a empezar la cuenta, con el stat de la forma nueva.
	b.esperar(4.2)
	_cierto(b.combate.puede_actuar(u), "listo a los 4,2 s (6,25 s a 80 → 4,17 s a 120)")
	_igual(k.segundos_pasiva_1, 15.8, "a 专一 le quedan 15,8 s")
	b.azar.guion([1], [50.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2, slime), "转攻为守, con 专一")
	_igual(k.segundos_pasiva_1, 20.0, "vuelve a empezar: 20 s")
	_cierto(b.leer(Idioma.ES).has(">> Devoción: durante 20 s, defensa +30%"), "con su aviso")
	_igual(k.defensa_en_combate(b.jugador), 205.0, "ahora sube la defensa: 100 × (1 + 75 % + 30 %)")
	_igual(k.ataque_en_combate(b.jugador), 50.0, "y el ataque ya no")
	b.esperar(19.95)
	_cierto(k.pasiva_1_activa(), "a los 19,95 s sigue")
	b.esperar(0.05)
	_cierto(not k.pasiva_1_activa(), "a los 20 s se acaba")
	_igual(b.leer(Idioma.ES), [] as Array[String], "sin aviso, como en eljuego.py")
	_igual(k.defensa_en_combate(b.jugador), 175.0, "y la defensa vuelve a 175")
	_cierto(b.sin_tiradas_pendientes(), "cambios de forma: las tiradas justas")

	# Si el golpe que gasta 转守为攻 lo tumba, se gasta sin cambiar de forma («活着才切换形态»).
	var t := _banco_caballero()
	var kt := t.guerrero.clase as CaballeroAcorazado
	_cierto(t.combate.ordenar(t.guerrero, Duelo.Accion.HABILIDAD_2), "转守为攻")
	t.jugador.vida = 1.0
	t.azar.guion([1], [99.0])
	t.combate.duelo_entre(t.guerrero, t.enemigos[0]).atacar_jugador(20.0)
	_cierto(not t.guerrero.viva(), "el golpe lo tumba")
	_igual(kt.reduccion_proximo_golpe, 0.0, "转守为攻 se gasta")
	_igual(kt.forma(), CaballeroAcorazado.FORMA_DEFENSA, "y no cambia de forma")
	_cierto(t.sin_tiradas_pendientes(), "el golpe que lo tumba: las tiradas justas")


## Fase 10: las dos definitivas del 重装骑士 (不倒城墙 y 全力打击), el básico en cada forma y 快充.
func _probar_caballero_definitivas() -> void:
	_empezar("重装骑士: 不倒城墙, 全力打击, el básico y 快充")
	var b := _banco_caballero()
	var u := b.guerrero
	var k := u.clase as CaballeroAcorazado
	if k == null:
		_cierto(false, "el 重装骑士 del combate es un CaballeroAcorazado")
		return
	var slime := b.enemigos[0]
	var con_el_slime := b.combate.duelo_entre(u, slime)
	# 不倒城墙 (nivel 0: −35 % durante 15 s; toda la energía).
	_cierto(b.combate.ordenar(u, Duelo.Accion.DEFINITIVA), "不倒城墙")
	_igual(b.jugador.energia, 0.0, "gasta toda la energía")
	_igual([k.reduccion_definitiva, k.segundos_definitiva], [35.0, 15.0], "−35 % durante 15 s")
	_igual(b.leer(Idioma.ZH), ["你使用了【不倒城墙】！受到的伤害减少35%，持续15秒（切换形态会提前结束）"] as Array[String], "su aviso, en segundos")
	_igual(b.leer(Idioma.ES), [] as Array[String], "")
	_igual(con_el_slime.reduccion_dano_recibido(), 35.0, "le quita un 35 % a cada golpe")
	b.esperar(6.25)
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2), "y 转守为攻")
	_igual(con_el_slime.reduccion_dano_recibido(), 60.0, "las dos se suman: 25 + 35")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "【防御形态】 | 转守为攻:下次受到的伤害-25%(还剩5秒) | 不倒城墙:受到的伤害-35%(还剩9秒)",
			"su estado")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.EN],
			"【Defense Mode】 | Defense to Offense: next damage taken -25% (5 s left) | Unbreakable Wall: damage taken -35% (9 s left)", "en inglés")
	# El golpe que gasta 转守为攻 lo cambia de forma, y eso acaba 不倒城墙.
	b.leer(Idioma.ES)
	b.azar.guion([1], [99.0])
	_igual(con_el_slime.atacar_jugador(20.0), 20.0 * 150.0 / 325.0 * 0.4, "el golpe: × 0,4")
	_igual(b.leer(Idioma.ZH), ["你受到了4点伤害！", ">> 切换成了【攻击形态】！", ">> 切换了形态，【不倒城墙】的减伤提前结束了。"] as Array[String],
			"cambiar de forma la acaba, con el aviso del original")
	_cierto(not k.definitiva_activa() and k.reduccion_definitiva == 0.0, "se acaba")
	_igual(con_el_slime.reduccion_dano_recibido(), 0.0, "ya no le quita nada")
	# Otra vez mientras dura vuelve a empezar los 15 s; al acabarse, el aviso del original. (Vuelve a 防御形态 sin que haya
	# pasado ni un paso desde el golpe: lo que le queda del enfriamiento de 转守为攻 sigue contándose a 80, 6,25 s.)
	k.cambiar_de_forma(b.combate.duelo_propio(u), CaballeroAcorazado.FORMA_DEFENSA)
	b.esperar(6.25)
	b.jugador.energia = 100.0
	_cierto(b.combate.ordenar(u, Duelo.Accion.DEFINITIVA), "不倒城墙")
	b.esperar(6.25)
	b.jugador.energia = 100.0
	_cierto(b.combate.ordenar(u, Duelo.Accion.DEFINITIVA), "otra vez, a los 6,25 s")
	_igual(k.segundos_definitiva, 15.0, "vuelve a empezar: 15 s")
	b.leer(Idioma.ES)
	b.esperar(14.95)
	_cierto(k.definitiva_activa(), "a los 14,95 s sigue")
	b.esperar(0.05)
	_cierto(not k.definitiva_activa() and k.reduccion_definitiva == 0.0, "a los 15 s se acaba")
	_igual(b.leer(Idioma.ES), [">> Se acaba la reducción de daño de【Muralla Inquebrantable】."] as Array[String], "con el aviso del original")

	# 全力打击 (攻击形态, nivel 0: 100 % de 175); si acierta, la energía a 0; si falla, se queda. Sin energía, el aviso.
	k.cambiar_de_forma(b.combate.duelo_propio(u), CaballeroAcorazado.FORMA_ATAQUE)
	b.leer(Idioma.ES)
	b.jugador.energia = 99.0
	_cierto(not b.combate.ordenar(u, Duelo.Accion.DEFINITIVA, slime), "sin la energía llena no se usa")
	_igual(b.leer(Idioma.ZH), [">> 能量不够，不能放【全力打击】!（需要100点）"] as Array[String], "con el aviso del original (y su nombre)")
	b.jugador.energia = 100.0
	b.azar.guion([100], [])
	_cierto(b.combate.ordenar(u, Duelo.Accion.DEFINITIVA, slime), "全力打击 que falla")
	_igual(b.jugador.energia, 100.0, "la energía se queda")
	b.esperar(4.2)
	b.azar.guion([1], [50.0])
	var vida_slime := slime.enemigo.vida
	_cierto(b.combate.ordenar(u, Duelo.Accion.DEFINITIVA, slime), "全力打击 que acierta")
	_igual(vida_slime - slime.enemigo.vida, 175.0 * RESTO_ENEMIGO, "175 × 100 % × 0,75")
	_igual(b.jugador.energia, 0.0, "la energía a 0")
	_cierto(b.leer(Idioma.EN).has("You use【All-Out Strike】!"), "su aviso")

	# El básico: 50 % del ataque de la forma; da 20 de energía y, con 快充 (nivel 5), 10 más.
	slime.enemigo.vida = 200.0
	b.esperar(4.2)
	b.azar.guion([1], [50.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.BASICO, slime), "básico en 攻击形态")
	_igual(200.0 - slime.enemigo.vida, 87.5 * RESTO_ENEMIGO, "175 × 50 % × 0,75")
	_igual(b.jugador.energia, 20.0, "da 20 de energía")
	b.jugador.pasiva_2_desbloqueada = true
	b.jugador.poner_nivel(Jugador.Ranura.PASIVA_2, 5)
	# Lo que le queda del enfriamiento del básico (4,17 s a 120) se cuenta ya a 80: 6,25 s.
	k.cambiar_de_forma(b.combate.duelo_propio(u), CaballeroAcorazado.FORMA_DEFENSA)
	b.esperar(6.25)
	b.azar.guion([1], [50.0])
	var antes := slime.enemigo.vida
	_cierto(b.combate.ordenar(u, Duelo.Accion.BASICO, slime), "básico en 防御形态, con 快充")
	_igual(antes - slime.enemigo.vida, 25.0 * RESTO_ENEMIGO, "50 × 50 % × 0,75")
	_igual(b.jugador.energia, 50.0, "20 + 10 de 快充")
	b.esperar(6.25)
	b.azar.guion([100], [])
	_cierto(b.combate.ordenar(u, Duelo.Accion.BASICO, slime), "un básico que falla")
	_igual(b.jugador.energia, 50.0, "no da nada, tampoco 快充")
	_cierto(b.sin_tiradas_pendientes(), "definitivas y básico: las tiradas justas")


## Fase 10: la velocidad y el odio de las formas del 重装骑士 (también con un 荆棘盾兵 de líder) y su efecto de líder, que
## cambia en el acto con la forma.
func _probar_caballero_lider() -> void:
	_empezar("重装骑士: velocidad, odio y efecto de líder")
	# Con un 荆棘盾兵 líder (odio −20 %): 120 × 0,8 = 96 en 防御形态; 80 × 0,8 = 64 en 攻击形态.
	var e := _banco_caballero([Vector2i(0, 4)] as Array[Vector2i], [Jugador.CLASE_ESCUDERO_ESPINAS] as Array[String], 1)
	var ke := e.guerrero.clase as CaballeroAcorazado
	if ke == null:
		_cierto(false, "el 重装骑士 del combate es un CaballeroAcorazado")
		return
	_igual(e.guerrero.odio_base_actual(), 96.0, "con un 荆棘盾兵 líder, 120 × 0,8")
	ke.cambiar_de_forma(e.combate.duelo_propio(e.guerrero), CaballeroAcorazado.FORMA_ATAQUE)
	_igual(e.guerrero.odio_base_actual(), 64.0, "en 攻击形态, 80 × 0,8")
	_igual(e.combate.odio_de(e.guerrero, e.enemigos[0]), 59.0, "su odio para el slime de al lado: 64 − 5")

	# Él de líder, con dos 战士: en 防御形态, sus compañeros hacen un 15 % más de daño.
	var b := _banco_caballero([Vector2i(0, 4), Vector2i(0, 5)] as Array[Vector2i], [] as Array[String], 0)
	var u := b.guerrero
	var k := u.clase as CaballeroAcorazado
	var slime := b.enemigos[0]
	var companero := b.personajes[1]
	for personaje: Unidad in [b.personajes[1], b.personajes[2]]:
		_igual(personaje.clase.bono_dano_de_equipo, 15.0, "un compañero hace un 15 % más")
		_igual(personaje.clase.reduccion_dano_de_equipo, 0.0, "y no recibe menos")
	_igual(k.bono_dano_de_equipo, 0.0, "a él, nada")
	_igual(Idioma.unir(b.combate.textos_estado(companero), " | ")[Idioma.ZH], "队长效果:造成的伤害+15%", "el estado del compañero")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "【防御形态】", "el suyo, solo la forma")
	b.azar.guion([1], [50.0])
	_igual(b.combate.duelo_entre(companero, slime).atacar_enemigo(50.0), 60.0 * 0.5 * RESTO_ENEMIGO * 1.15, "un golpe del compañero: × 1,15")
	# Pasa a 攻击形态 con el golpe de un enemigo: en el acto (en mitad de ese golpe), reciben un 15 % menos.
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2), "转守为攻")
	b.azar.guion([1], [99.0])
	b.combate.duelo_entre(u, slime).atacar_jugador(20.0)
	_igual(k.forma(), CaballeroAcorazado.FORMA_ATAQUE, "pasa a 攻击形态")
	for personaje: Unidad in [b.personajes[1], b.personajes[2]]:
		_igual(personaje.clase.bono_dano_de_equipo, 0.0, "en el acto, un compañero ya no hace más daño")
		_igual(personaje.clase.reduccion_dano_de_equipo, 15.0, "y recibe un 15 % menos")
	_igual(k.reduccion_dano_de_equipo, 0.0, "él no")
	_igual(Idioma.unir(b.combate.textos_estado(companero), " | ")[Idioma.ES], "Efecto de líder: daño que recibes -15%", "el estado del compañero")
	b.azar.guion([1], [99.0])
	var vida := companero.jugador.vida
	b.combate.duelo_entre(companero, slime).atacar_jugador(20.0)
	_igual(vida - companero.jugador.vida, 20.0 * RESTO_GUERRERO * 0.85, "un golpe al compañero: × 0,85")
	_cierto(_efecto_de_lider_imposible(b.combate).is_empty(), "el reparto, bien")
	# Con 转攻为守 vuelve a 防御形态 y a dar el 15 % de daño (listo a los 4,2 s: 6,25 s a 80 → 4,17 s a 120).
	b.esperar(4.2)
	b.azar.guion([1], [50.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2, slime), "转攻为守")
	_igual(k.forma(), CaballeroAcorazado.FORMA_DEFENSA, "vuelve a 防御形态")
	_igual(companero.clase.bono_dano_de_equipo, 15.0, "y sus compañeros vuelven a hacer un 15 % más")
	_igual(companero.clase.reduccion_dano_de_equipo, 0.0, "sin recibir menos")
	# Sin el efecto desbloqueado, nada; si cae él, se acaba.
	b.jugador.efecto_de_lider_desbloqueado = false
	b.jugador.stats_cambiados.emit()
	_igual(companero.clase.bono_dano_de_equipo, 0.0, "sin el efecto desbloqueado, nada")
	b.jugador.efecto_de_lider_desbloqueado = true
	b.jugador.stats_cambiados.emit()
	_igual(companero.clase.bono_dano_de_equipo, 15.0, "desbloqueado, otra vez")
	b.jugador.vida = 0.0
	b.esperar(0.05)
	_igual(companero.clase.bono_dano_de_equipo, 0.0, "si cae él, se acaba")
	_cierto(b.sin_tiradas_pendientes(), "efecto de líder del 重装骑士: las tiradas justas")


## Fase 10: combates enteros con el jugador automático y un 重装骑士 en equipos de 2 a 4 (con clases al azar entre las
## siete), en los que tiene que salir todo lo suyo sin estados imposibles; y «misma semilla, mismo combate» con uno en
## que cambia de forma (y de velocidad) mientras se enfría.
func _probar_combates_atb_con_el_caballero() -> void:
	_empezar("Tiempo real: combates enteros con el 重装骑士 en el equipo")
	var capitulos: Array = Datos.lista(Datos.S_CAPITULOS, "章节列表")
	var tipos: Array[int] = [Encuentros.Tipo.NORMAL, Encuentros.Tipo.ELITE, Encuentros.Tipo.JEFE, Encuentros.Tipo.JEFE_IMPROVISADO]
	var multiplicadores: Array = Datos.lista_atb(Datos.A_TIEMPO, "时间倍率")
	var clases: Array[String] = [Jugador.CLASE_GUERRERO, Jugador.CLASE_TANQUE, Jugador.CLASE_ASESINO, Jugador.CLASE_ESCUDERO_ESPINAS,
			Jugador.CLASE_BLINDADO, Jugador.CLASE_BERSERKER, Jugador.CLASE_CABALLERO]
	var cuentas := {"combates": 0, "victorias": 0, "derrotas": 0, "mensajes": 0, "huecos": 0, "ordenes": 0, "de_lider": 0,
			"dan_mas_dano": 0, "reciben_menos": 0, "mas_deprisa": 0, "mas_despacio": 0, "con_ajustes": 0}
	var problemas: Array[String] = []
	var marcas := {
		"举盾": "你使用了【举盾】！获得了",
		"举盾 con el escudo lleno": ">> 护盾已经满了!",
		"转守为攻": "你使用了【转守为攻】！",
		"pasa a 攻击形态": ">> 切换成了【攻击形态】！",
		"转守为攻 sin daño": "秒内没有受到伤害，【转守为攻】的效果取消了",
		"不倒城墙": "你使用了【不倒城墙】！",
		"不倒城墙 se acaba": "【不倒城墙】的减伤结束了。",
		"大力打击": "你使用了【大力打击】！",
		"转攻为守": "你使用了【转攻为守】！",
		"pasa a 防御形态": ">> 切换成了【防御形态】！",
		"转攻为守 que falla": ">> 没打中，没有切换形态。",
		"全力打击": "你使用了【全力打击】！",
		"专一": "：接下来20秒",
	}
	var vistas := {}
	var azar_de_clases := Azar.new(127)
	# 120 combates y, si algo suyo aún no ha salido (全力打击 necesita estar en 攻击形态 con la energía llena, y el jugador
	# automático casi nunca llega), los que hagan falta hasta verlo todo, como mucho 480.
	for i in 480:
		if i >= 120 and marcas.keys().all(func(nombre: String) -> bool: return vistas.has(nombre)):
			break
		var semilla := 5000 + i
		var equipo := 2 + i % 3
		var de_este: Array[String] = []
		for j in equipo:
			de_este.append(clases[azar_de_clases.entero(0, clases.size() - 1)])
		de_este[azar_de_clases.entero(0, equipo - 1)] = Jugador.CLASE_CABALLERO
		var registro := _combate_atb_simulado(semilla, capitulos[i % capitulos.size()], tipos[i % tipos.size()],
				float(multiplicadores[i % multiplicadores.size()]), 0.5, equipo, de_este)
		cuentas["combates"] += 1
		cuentas["mensajes"] += registro["mensajes"].size()
		cuentas["ordenes"] += registro["ordenes"]
		if registro["lider_activo"] == Jugador.CLASE_CABALLERO:
			cuentas["de_lider"] += 1
		if registro["bono_dano_de_lider"] > 0.0:
			cuentas["dan_mas_dano"] += 1
		if registro["reduccion_dano_de_lider"] > 0.0:
			cuentas["reciben_menos"] += 1
		# La velocidad, solo la del 重装骑士 (un 狂战士 del equipo también la cambia; lo vio la revisión).
		if (registro["mas_deprisa_por_clase"] as Dictionary).has(Jugador.CLASE_CABALLERO):
			cuentas["mas_deprisa"] += 1
		if (registro["mas_despacio_por_clase"] as Dictionary).has(Jugador.CLASE_CABALLERO):
			cuentas["mas_despacio"] += 1
		if (registro["ajustes_por_clase"] as Dictionary).get(Jugador.CLASE_CABALLERO, 0) > 0:
			cuentas["con_ajustes"] += 1
		for texto: Dictionary in registro["mensajes"] + registro["depuraciones"]:
			for codigo in Idioma.CODIGOS:
				if not texto.has(codigo) or (texto[codigo] as String).is_empty() or (texto[codigo] as String).contains("{"):
					cuentas["huecos"] += 1
		for texto: Dictionary in registro["mensajes"]:
			for nombre: String in marcas:
				if (texto[Idioma.ZH] as String).contains(marcas[nombre]):
					vistas[nombre] = vistas.get(nombre, 0) + 1
		problemas.append_array(registro["problemas"])
		cuentas["victorias" if registro["victoria"] else "derrotas"] += 1
	_igual(problemas, [] as Array[String], "%d combates con el 重装骑士: terminan, sin estados imposibles" % cuentas["combates"])
	_cierto(cuentas["victorias"] > 0 and cuentas["derrotas"] > 0, "hubo victorias y derrotas (%d / %d)" % [cuentas["victorias"], cuentas["derrotas"]])
	_igual(cuentas["huecos"], 0, "ningún mensaje con huecos o sin algún idioma (de %d)" % cuentas["mensajes"])
	_cierto(cuentas["de_lider"] > 0, "el 重装骑士 fue líder con su efecto (%d)" % cuentas["de_lider"])
	_cierto(cuentas["dan_mas_dano"] > 0, "sus compañeros hicieron más daño (%d combates)" % cuentas["dan_mas_dano"])
	_cierto(cuentas["reciben_menos"] > 0, "y recibieron menos (%d combates)" % cuentas["reciben_menos"])
	_cierto(cuentas["mas_deprisa"] > 0, "el 重装骑士 fue más deprisa que su velocidad de la tabla, en 攻击形态 (%d combates)" % cuentas["mas_deprisa"])
	_cierto(cuentas["mas_despacio"] > 0, "y más despacio, en 防御形态 (%d combates)" % cuentas["mas_despacio"])
	_cierto(cuentas["con_ajustes"] > 0, "y a un enfriamiento suyo que corría se le ajustó la velocidad nueva (%d combates)" % cuentas["con_ajustes"])
	for nombre: String in marcas:
		_cierto(vistas.get(nombre, 0) > 0, "se vio: %s (%d)" % [nombre, vistas.get(nombre, 0)])
	print("    %d combates con el 重装骑士, %d victorias, %d órdenes, %d mensajes; vistos: %s; cuentas: %s" % [cuentas["combates"],
			cuentas["victorias"], cuentas["ordenes"], cuentas["mensajes"], vistas, cuentas])
	# La misma semilla da el mismo combate, vaya el reloj como vaya, también cuando el 重装骑士 cambia de forma (y de
	# velocidad) mientras se enfría: la primera semilla (desde 5500) en que pasa, con un 重装骑士, un 刺客 y un 坦克.
	var equipo_fijo: Array[String] = [Jugador.CLASE_CABALLERO, Jugador.CLASE_ASESINO, Jugador.CLASE_TANQUE]
	var elegida := -1
	for semilla in range(5500, 5600):
		var prueba := _combate_atb_simulado(semilla, "第二章", Encuentros.Tipo.NORMAL, 1.0, CombateATB.PASO, 3, equipo_fijo)
		if (prueba["ajustes_por_clase"] as Dictionary).get(Jugador.CLASE_CABALLERO, 0) > 0:
			elegida = semilla
			break
	_cierto(elegida >= 0, "hay una semilla en que el 重装骑士 cambia de velocidad mientras se enfría (la %d)" % elegida)
	if elegida < 0:
		return
	var lento := _combate_atb_simulado(elegida, "第二章", Encuentros.Tipo.NORMAL, 1.0, 1.0 / 60.0, 3, equipo_fijo)
	var rapido := _combate_atb_simulado(elegida, "第二章", Encuentros.Tipo.NORMAL, 3.0, 1.0, 3, equipo_fijo)
	_cierto((lento["ajustes_por_clase"] as Dictionary).get(Jugador.CLASE_CABALLERO, 0) > 0, "en pasos de 1/60 s se ve el ajuste del 重装骑士")
	_igual(rapido["mensajes"], lento["mensajes"], "misma semilla, mismo combate (×1 en pasos de 1/60 s y ×3 en pasos de 1 s)")
	_igual(rapido["tiempo"], lento["tiempo"], "y acaba en el mismo segundo")


## Fase 10 (gagagugu): lo compartido que trae, probado con un 战士 de prueba (GuerreroDeCriticos): daño verdadero de la
## clase, crítico seguro del golpe, lo que pasa al empezar un combate, el crítico que gana el propio líder, el tiempo lento,
## el enemigo obligado y la acción que se acaba sola; y el crítico del gagagugu, sin amuletos.
func _probar_ganchos_de_gagagugu() -> void:
	_empezar("Tiempo real: daño verdadero y crítico seguro de la clase, combate nuevo, crítico del líder, tiempo lento y acciones de varios toques")
	# Daño verdadero de la clase (虎杖悠仁真实伤害()): su tirada va antes de la del acierto; si acierta, sin la defensa del
	# slime y con el aviso del original. El 战士 tiene 60 de ataque, 90 de precisión y 170 de daño crítico.
	var j := Jugador.crear(Jugador.CLASE_GUERRERO)
	var azar := AzarGuion.new()
	var clase := GuerreroDeCriticos.new()
	clase.prob_verdadero = 10.0
	var slime := Banco.enemigo_de_prueba(HABILIDADES_BASICAS)
	var duelo := Duelo.new(j, clase, slime, azar)
	var dichos: Array[Dictionary] = []
	duelo.mensaje.connect(func(texto: Dictionary) -> void: dichos.append(texto))
	azar.guion([1], [5.0, 99.0])
	_igual(duelo.atacar_enemigo(50.0, 0.0, true), 30.0, "con la tirada por debajo (5 < 10): 60 × 50 %, sin defensa")
	_igual(dichos.size(), 2, "dos avisos (%s)" % [dichos])
	if dichos.size() == 2:
		_cierto((dichos[0][Idioma.ZH] as String).ends_with("：这一下变成了真实伤害！（无视敌人的防御力）"), "el del daño verdadero, el del original (%s)" % dichos[0][Idioma.ZH])
		_cierto((dichos[0][Idioma.ES] as String).ends_with(": ¡este golpe es daño verdadero! (ignora la defensa del enemigo)"), "en español (%s)" % dichos[0][Idioma.ES])
		_igual(dichos[1][Idioma.ZH], "对史莱姆造成了30点伤害！", "y luego el del daño")
	dichos.clear()
	azar.guion([1], [50.0, 99.0])
	_igual(duelo.atacar_enemigo(50.0, 0.0, true), 30.0 * RESTO_ENEMIGO, "con la tirada por encima, con defensa")
	_igual(dichos.size(), 1, "y sin el aviso")
	dichos.clear()
	azar.guion([100], [5.0])
	_igual(duelo.atacar_enemigo(50.0, 0.0, true), 0.0, "si falla, nada (y sin tirar el crítico)")
	_igual(dichos.size(), 1, "solo el aviso de fallar, aunque saliera el daño verdadero")
	_cierto(azar.sin_guion == 0 and azar.enteros.is_empty() and azar.reales.is_empty(), "daño verdadero: las tiradas justas")
	# Una clase sin daño verdadero no tira nada de más.
	var sin_nada := Duelo.new(j, Guerrero.new(), Banco.enemigo_de_prueba(HABILIDADES_BASICAS), azar)
	azar.guion([1], [99.0])
	_igual(sin_nada.atacar_enemigo(50.0, 0.0, true), 30.0 * RESTO_ENEMIGO, "un 战士 de siempre")
	_cierto(azar.sin_guion == 0 and azar.reales.is_empty(), "sin la tirada del daño verdadero")

	# Crítico seguro de la clase (el 赝拳): acierta y es crítico aunque las tiradas digan que no; se gasta en ese golpe. En un
	# golpe que no puede ser crítico ni se pregunta.
	clase.prob_verdadero = -1.0
	clase.critico_seguro_preparado = true
	azar.guion([100], [])
	_igual(duelo.atacar_enemigo(50.0), 0.0, "un golpe que no puede ser crítico: no lo usa (y falla con 100)")
	_cierto(clase.critico_seguro_preparado, "y sigue preparado")
	azar.guion([100], [99.0])
	_igual(duelo.atacar_enemigo(50.0, 0.0, true), 30.0 * 1.7 * RESTO_ENEMIGO, "el siguiente que puede: acierta con 100 y es crítico con 99")
	_cierto(not clase.critico_seguro_preparado, "y se gasta")
	azar.guion([100], [])
	_igual(duelo.atacar_enemigo(50.0, 0.0, true), 0.0, "el siguiente, normal: falla con 100")
	_cierto(azar.sin_guion == 0 and azar.enteros.is_empty() and azar.reales.is_empty(), "crítico seguro: las tiradas justas")

	# Al entrar en un combate nuevo: antes de 清空战斗状态 (aún con el escudo de antes), como 虎杖悠仁新的战斗().
	var crear_guerrero: Callable = Registro._clases[Jugador.CLASE_GUERRERO]
	var vistas: Array[String] = []
	Registro.registrar_clase(Jugador.CLASE_GUERRERO, func() -> ClaseJugador:
		var de_prueba := GuerreroDeCriticos.new()
		de_prueba.llamadas = vistas
		return de_prueba
	)
	var con_escudo := Jugador.crear(Jugador.CLASE_GUERRERO)
	con_escudo.escudo = 30.0
	var nuevo := CombateATB.new(AzarGuion.new())
	nuevo.anadir_personaje(con_escudo)
	Registro.registrar_clase(Jugador.CLASE_GUERRERO, crear_guerrero)
	_igual(vistas, ["empezar con escudo 30", "limpiar"] as Array[String], "al_empezar_el_combate(), y luego 清空战斗状态")
	_igual(con_escudo.escudo, 0.0, "que le quita el escudo")
	_cierto(Registro.crear_clase(Jugador.CLASE_GUERRERO) is Guerrero and not Registro.crear_clase(Jugador.CLASE_GUERRERO) is GuerreroDeCriticos,
			"el 战士 del Registro, como estaba")

	# Lo que gana de crítico el propio líder: a él, a su critico_de_equipo y dano_critico_de_equipo (la base los suma); a
	# los compañeros, nada; con su estado; se quita al acabar.
	var l := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 5), false,
			[Vector2i(0, 2), Vector2i(0, 3)] as Array[Vector2i])
	l.enemigos[0].velocidad = 5.0
	var lider := GuerreroDeCriticos.new()
	lider.critico_por_caido = 5.0
	lider.dano_critico_por_caido = 20.0
	l.guerrero.clase = lider
	l.combate.elegir_lider(l.guerrero)
	l.jugador.efecto_de_lider_desbloqueado = true
	l.arrancar()
	_igual([lider.critico_de_equipo, lider.dano_critico_de_equipo], [0.0, 0.0], "sin caídos, nada")
	l.personajes[1].jugador.vida = 0.0
	l.esperar(0.05)
	_igual([lider.critico_de_equipo, lider.dano_critico_de_equipo], [5.0, 20.0], "con un caído: +5 y +20")
	_igual(lider.prob_critico_en_combate(l.jugador), 10.0, "su crítico de combate: 5 + 5")
	_igual(lider.dano_critico_en_combate(l.jugador), 190.0, "y su daño crítico: 170 + 20")
	_igual([l.personajes[2].clase.critico_de_equipo, l.personajes[2].clase.dano_critico_de_equipo], [0.0, 0.0], "al compañero en pie, nada")
	_igual(Idioma.unir(l.combate.textos_estado(l.guerrero), " | ")[Idioma.ZH], "队长效果:暴击率+5,暴击伤害+20", "su estado lo dice")
	_igual(Idioma.unir(l.combate.textos_estado(l.guerrero), " | ")[Idioma.ES], "Efecto de líder: prob. de crítico +5, daño crítico +20", "en español")
	_igual(Idioma.unir(l.combate.textos_estado(l.guerrero), " | ")[Idioma.EN], "Leader effect: crit rate +5, crit damage +20", "y en inglés")
	_cierto(_efecto_de_lider_imposible(l.combate).is_empty(), "el reparto que miran los combates simulados, bien")
	l.personajes[2].jugador.vida = 0.0
	l.esperar(0.05)
	_igual([lider.critico_de_equipo, lider.dano_critico_de_equipo], [10.0, 40.0], "con dos: +10 y +40")
	l.enemigos[0].enemigo.vida = 0.0
	l.esperar(0.05)
	_cierto(l.combate.fase == CombateATB.Fase.TERMINADO, "gana")
	_igual([lider.critico_de_equipo, lider.dano_critico_de_equipo], [0.0, 0.0], "y al acabar se quita")

	# El tiempo lento: el reloj de juego corre a multiplicador × el menor ritmo que pida un personaje en pie.
	var r := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(0, 3)] as Array[Vector2i])
	r.enemigos[0].velocidad = 5.0
	var lento := GuerreroDeCriticos.new()
	r.guerrero.clase = lento
	r.arrancar()
	_igual(r.combate.ritmo_del_tiempo(), 1.0, "sin nadie que lo pida, 1")
	lento.ritmo = 0.25
	_igual(r.combate.ritmo_del_tiempo(), 0.25, "uno pide ¼")
	r.combate.multiplicador = 1.0
	r.combate.avanzar(1.0)
	_igual(r.combate.tiempo, 0.25, "1 s de reloj a ×1: 0,25 s de juego")
	r.combate.multiplicador = 2.0
	r.combate.avanzar(1.0)
	_igual(r.combate.tiempo, 0.75, "a ×2, 0,5 s más")
	var otro_lento := GuerreroDeCriticos.new()
	otro_lento.ritmo = 0.25
	r.personajes[1].clase = otro_lento
	_igual(r.combate.ritmo_del_tiempo(), 0.25, "dos que piden ¼: ¼, sin multiplicarse")
	otro_lento.ritmo = 0.5
	_igual(r.combate.ritmo_del_tiempo(), 0.25, "con ¼ y ½, el menor")
	r.jugador.vida = 0.0
	_igual(r.combate.ritmo_del_tiempo(), 0.5, "el que cae ya no cuenta")
	lento.ritmo = 1.0
	otro_lento.ritmo = 1.0
	r.combate.multiplicador = 1.0
	r.combate.avanzar(1.0)
	_igual(r.combate.tiempo, 1.75, "sin nadie, a su ritmo: 1 s más")

	# El enemigo obligado: solo se ofrece ese, y una orden contra otro no se cumple (ni gasta nada).
	var o := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS], [Vector2i(1, 2), Vector2i(0, 3)] as Array[Vector2i],
			Vector2i(0, 2), false)
	for enemigo in o.enemigos:
		enemigo.velocidad = 5.0
	var con_obligado := GuerreroDeCriticos.new()
	o.guerrero.clase = con_obligado
	o.arrancar()
	o.esperar(5.0)
	_igual(o.combate.objetivos_al_alcance(o.guerrero).size(), 2, "sin obligado, los dos al alcance")
	con_obligado.obligado = o.enemigos[1].enemigo
	_igual(o.combate.objetivos_al_alcance(o.guerrero), [o.enemigos[1]] as Array[Unidad], "con uno obligado, solo ese")
	_cierto(not o.combate.ordenar(o.guerrero, Duelo.Accion.BASICO, o.enemigos[0]), "una orden contra el otro no se cumple")
	_cierto(o.combate.puede_actuar(o.guerrero), "y no gasta la acción")
	o.azar.guion([100], [])
	_cierto(o.combate.ordenar(o.guerrero, Duelo.Accion.BASICO, o.enemigos[1]), "contra el obligado, sí")
	_cierto(o.sin_tiradas_pendientes(), "enemigo obligado: las tiradas justas")

	# La acción que se acaba sola (Duelo.gastar_la_accion): empieza el enfriamiento entero en ese paso; si ya se está
	# enfriando, nada.
	var g := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false)
	g.enemigos[0].velocidad = 5.0
	var de_toques := GuerreroDeCriticos.new()
	g.guerrero.clase = de_toques
	g.arrancar()
	g.esperar(5.0)
	_cierto(g.combate.puede_actuar(g.guerrero), "listo")
	de_toques.acabar_al_avanzar = true
	g.esperar(0.05)
	_igual(g.guerrero.enfriamiento, 4.95, "se acaba sola: su enfriamiento entero (5 s), y ya corre ese paso")
	de_toques.acabar_al_avanzar = true
	g.esperar(0.05)
	_igual(g.guerrero.enfriamiento, 4.9, "enfriándose, nada")
	# Si al acabarse sola acaba el combate (su enemigo era el último), ya no se le cuenta tiempo a nadie más.
	var f := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(0, 3)] as Array[Vector2i])
	f.enemigos[0].velocidad = 5.0
	var acaba := GuerreroDeCriticos.new()
	var detras := GuerreroDeCriticos.new()
	f.guerrero.clase = acaba
	f.personajes[1].clase = detras
	f.arrancar()
	f.esperar(5.0)
	f.enemigos[0].enemigo.vida = 0.0
	acaba.acabar_al_avanzar = true
	var pasos := detras.pasos_contados
	f.esperar(0.05)
	_cierto(f.combate.fase == CombateATB.Fase.TERMINADO and f.combate.victoria, "la acción que se acaba sola acaba el combate (gana)")
	_igual(detras.pasos_contados, pasos, "y al de detrás ya no se le cuenta ese paso")

	# El crítico del gagagugu, solo el base (rama 虎杖悠仁 de 更新最终数值()): ni amuletos ni pasiva pre-avanzada.
	var con_amuletos := Jugador.crear(Jugador.CLASE_GAGAGUGU)
	con_amuletos.extra_prob_critico = 20.0
	con_amuletos.extra_dano_critico = 50.0
	con_amuletos.pre_avanzada_desbloqueada = true
	con_amuletos.actualizar_stats_finales()
	_igual([con_amuletos.prob_critico, con_amuletos.dano_critico], [10.0, 150.0], "gagagugu: crítico 10 y daño crítico 150, sin los amuletos")
	var asesino := Jugador.crear(Jugador.CLASE_ASESINO)
	asesino.extra_prob_critico = 20.0
	asesino.actualizar_stats_finales()
	_igual(asesino.prob_critico, 40.0, "el 刺客, con ellos: 20 + 20")


## Fase 10: gagagugu (虎杖悠仁, avanzada del 刺客) en (0, 2) y un slime al lado, en (1, 2), tan lento que no actúa (100 s),
## con 100 de energía y listo (velocidad 110: a los 4,55 s). Con `companeros`, otros personajes detrás (de
## `clases_companeros`; si no, 战士) y, con `lider` ≥ 0, ese de líder con el efecto desbloqueado. Con `segundo_slime`, otro
## slime en (0, 3), también al alcance. Sin pasivas desbloqueadas.
func _banco_gagagugu(companeros: Array[Vector2i] = [], clases_companeros: Array[String] = [], lider: int = -1,
		segundo_slime: bool = false) -> BancoATB:
	var habilidades: Array = [HABILIDADES_BASICAS]
	var esquinas: Array[Vector2i] = [Vector2i(1, 2)]
	if segundo_slime:
		habilidades.append(HABILIDADES_BASICAS)
		esquinas.append(Vector2i(0, 3))
	var b := BancoATB.new(habilidades, esquinas, Vector2i(0, 2), false, companeros, Jugador.CLASE_GAGAGUGU, clases_companeros)
	for enemigo in b.enemigos:
		enemigo.velocidad = 5.0
	if lider >= 0:
		b.combate.elegir_lider(b.personajes[lider])
		b.personajes[lider].jugador.efecto_de_lider_desbloqueado = true
	b.arrancar()
	b.jugador.energia = 100.0
	b.esperar(4.55)
	b.leer(Idioma.ES)
	b.leer_depuracion(Idioma.ES)
	return b


## Deja pasar `segundos` de juego aunque el tiempo vaya lento (a ×1, con el ritmo de ahora; en trozos de un paso).
func _esperar_juego(b: BancoATB, segundos: float) -> void:
	b.combate.multiplicador = 1.0
	for i in roundi(segundos / CombateATB.PASO):
		b.combate.avanzar(CombateATB.PASO / b.combate.ritmo_del_tiempo())


## Fase 10: gagagugu en tiempo real: sus datos y su nombre, el 转职 en combate, el combate nuevo, el básico y el 右拳.
func _probar_gagagugu() -> void:
	_empezar("gagagugu (虎杖悠仁): datos, nombre, combate nuevo, el básico (左拳) y el 右拳")
	var fila := Datos.tabla_atb(Datos.A_HABILIDADES, Jugador.CLASE_GAGAGUGU)
	var esperados := {"普攻敌人当前生命值比例": 20.0, "技能1敌人已损失生命值比例": 20.0, "技能1获得能量": 10.0, "大招每次消耗能量": 20.0,
			"大招最多次数": 5.0, "大招点击秒数": 2.0, "大招时间流速": 0.25, "被动2间隔秒数": 5.0}
	for clave: String in esperados:
		_igual(float(fila.get(clave, -1000.0)), esperados[clave], "技能 / 虎杖悠仁 / %s" % clave)
	var del_lider := Datos.tabla_atb(Datos.A_LIDER, Jugador.CLASE_GAGAGUGU)
	_igual([float(del_lider.get("每倒下一个队友暴击率", -1.0)), float(del_lider.get("每倒下一个队友暴击伤害", -1.0)),
			float(del_lider.get("超出上限每点暴击伤害", -1.0))], [5.0, 20.0, 10.0], "efecto de líder: +5 / +20 por caído; 10 por punto de más")
	var fijos := Datos.tabla_atb(Datos.A_EVOLUCION, Jugador.CLASE_GAGAGUGU)
	_igual([float(fijos["最大生命值"]), float(fijos["基础攻击力"]), float(fijos["基础防御力"])], [125.0, 50.0, 50.0], "转职固定数值: 125 / 50 / 50 (S2)")
	for seccion: String in [Datos.A_HABILIDADES, Datos.A_LIDER, Datos.A_EVOLUCION, Datos.A_NOMBRES]:
		_cierto((Datos.atb[seccion]["出处"] as Dictionary).has(Jugador.CLASE_GAGAGUGU), "%s / 虎杖悠仁 tiene su referencia" % seccion)
	# descripciones_habilidades.json con G1 (todo su crítico) y G10 (con 20 o más), en los 6 niveles y los tres idiomas.
	for nivel in 6:
		var definitiva := Idioma.descripcion_habilidad(Jugador.CLASE_GAGAGUGU, nivel, 3)
		_cierto((definitiva[Idioma.ZH] as String).contains("能量≥20就可以使用") and (definitiva[Idioma.ES] as String).contains("con 20 de energía o más")
				and (definitiva[Idioma.EN] as String).contains("with 20 or more energy"), "definitiva del nivel %d: con 20 o más" % nivel)
		var avanzada := Idioma.descripcion_habilidad(Jugador.CLASE_GAGAGUGU, nivel, 6)
		_cierto((avanzada[Idioma.ZH] as String).begins_with("暴击率从10开始") and (avanzada[Idioma.ES] as String).begins_with("La prob. de crítico empieza en 10")
				and (avanzada[Idioma.EN] as String).begins_with("Crit rate starts at 10"), "pasiva avanzada del nivel %d: todo su crítico" % nivel)

	# En combate: 125 / 50 / 50, velocidad 110, movimiento 20; el combate nuevo le baja el crítico (10 × 0,8 = 8).
	var b := _banco_gagagugu()
	var u := b.guerrero
	var g := u.clase as Gagagugu
	_cierto(g != null, "el gagagugu del combate es un Gagagugu (Registro)")
	if g == null:
		return
	_igual(Idioma.nombre(b.jugador.clase, Idioma.ES), "gagagugu", "se llama gagagugu")
	_igual([b.jugador.vida_maxima(), b.jugador.ataque, b.jugador.defensa, b.jugador.precision], [125.0, 50.0, 50.0, 95.0],
			"vida 125, ataque 50, defensa 50 y la precisión del 刺客 (95)")
	_igual([b.jugador.prob_critico, b.jugador.dano_critico], [8.0, 150.0], "combate nuevo: crítico 10 × 0,8 = 8; daño crítico 150 (su mínimo)")
	_igual([u.velocidad, u.movimiento, u.alcance, u.odio_base], [110.0, 20.0, 10.0, 100.0], "velocidad, movimiento, alcance y odio del PDF")
	_cierto(b.eventos.has("lista 虎杖悠仁 4.55"), "su primer enfriamiento, a 110: listo a los 4,55 s (%s)" % [b.eventos])
	for accion: int in [Duelo.Accion.BASICO, Duelo.Accion.HABILIDAD_1, Duelo.Accion.DEFINITIVA]:
		_cierto(b.combate.necesita_objetivo(u, accion), "la acción %d va contra un enemigo" % accion)
	_cierto(not b.combate.necesita_objetivo(u, Duelo.Accion.HABILIDAD_2), "el 赝拳 es sobre sí mismo")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "", "sin nada, su estado vacío")

	# 左拳 (nivel 0): 50 % de 50 + 20 % de la vida que tiene el slime (200) = 65; × 0,75; +10 de energía.
	var slime := b.enemigos[0]
	b.jugador.energia = 0.0
	b.azar.guion([1], [99.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.BASICO, slime), "左拳")
	_igual(slime.enemigo.vida, 200.0 - 48.75, "(25 + 40) × 0,75 = 48,75")
	_igual(b.jugador.energia, 10.0, "+10 de energía")
	_igual(b.leer(Idioma.ZH), ["你使用了【左拳】！", "对史莱姆造成了49点伤害！"] as Array[String], "sus avisos")
	_igual(u.enfriamiento, 5.0 / 1.1, "y su enfriamiento, a 110")
	# 右拳 (nivel 0): 50 % de 50 + 20 % de la vida que le falta (48,75) = 34,75; × 0,75; +10 de energía; si falla, nada.
	b.esperar(4.55)
	b.azar.guion([1], [99.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1, slime), "右拳")
	_igual(slime.enemigo.vida, 151.25 - 34.75 * 0.75, "(25 + 9,75) × 0,75")
	_igual(b.jugador.energia, 20.0, "+10 de energía")
	_igual(b.leer(Idioma.ES), ["¡Usas【Puño Derecho】!", "¡Le haces 26 de daño a Slime!"] as Array[String], "sus avisos")
	b.esperar(4.55)
	b.azar.guion([100], [])
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_1, slime), "右拳 que falla")
	_igual(b.jugador.energia, 20.0, "no da energía")
	_cierto(b.sin_tiradas_pendientes(), "básico y 右拳: las tiradas justas")


## Fase 10: el 赝拳 del gagagugu, sus pasivas 1 y 2, la avanzada y el combate nuevo.
func _probar_gagagugu_finta_y_pasivas() -> void:
	_empezar("gagagugu: 赝拳, pasivas 1 y 2, pasiva avanzada y combate nuevo")
	var b := _banco_gagagugu()
	var u := b.guerrero
	var g := u.clase as Gagagugu
	if g == null:
		_cierto(false, "el gagagugu del combate es un Gagagugu")
		return
	var slime := b.enemigos[0]
	# 赝拳 (nivel 0: 20 de energía).
	b.jugador.energia = 19.0
	_cierto(not b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2), "sin 20 de energía no se usa")
	_igual(b.leer(Idioma.ZH), [">> 能量不足!（需要20点）"] as Array[String], "con el aviso del original")
	_cierto(b.combate.puede_actuar(u), "ni gasta la acción")
	b.jugador.energia = 50.0
	_cierto(b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2), "赝拳")
	_igual(b.jugador.energia, 30.0, "gasta 20")
	_cierto(g.finta_preparada, "prepara el próximo golpe")
	_igual(b.leer(Idioma.ES), ["¡Usas【Puño Fingido】! Tu próximo ataque acertará y será crítico seguro (solo activa la curación de la pasiva avanzada)"] as Array[String], "su aviso")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "赝拳:下次攻击一定暴击", "su estado")
	_igual(u.enfriamiento, 5.0 / 1.1, "gasta la acción")
	b.esperar(4.55)
	_cierto(not b.combate.ordenar(u, Duelo.Accion.HABILIDAD_2), "preparado, no se vuelve a usar")
	_igual(b.leer(Idioma.ES), [">> ¡El efecto de【Puño Fingido】sigue activo (tu próximo ataque será crítico seguro), ataca primero!"] as Array[String], "con su aviso")
	_igual(b.jugador.energia, 30.0, "sin gastar")
	# Con 25 de vida menos, el básico con tiradas de fallar (100) y de no criticar (99) acierta y es crítico: 65 × 1,5 × 0,75;
	# cura el 20 % de 25 (5); el crítico no sube y la energía es solo la del básico.
	b.jugador.vida = 100.0
	b.azar.guion([100], [99.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.BASICO, slime), "el básico tras el 赝拳")
	_igual(slime.enemigo.vida, 200.0 - 73.125, "crítico seguro: 65 × 1,5 × 0,75")
	_igual(b.jugador.vida, 105.0, "cura el 20 % de lo que le falta (25 → 5)")
	_igual([b.jugador.prob_critico_base, b.jugador.dano_critico_base], [8.0, 150.0], "el crítico del 赝拳 no sube nada")
	_igual(b.jugador.energia, 40.0, "solo la energía del básico")
	_cierto(not g.finta_preparada, "se gasta")
	_igual(b.leer(Idioma.ZH), ["你使用了【左拳】！", "暴击！", "对史莱姆造成了73点伤害！"] as Array[String], "en el registro, lo de siempre")
	_igual(b.leer_depuracion(Idioma.ES), [">> Pasiva avanzada: ¡Recuperas 5 de vida!"] as Array[String], "la curación, solo por depuración")

	# Un crítico de verdad (0 < 8): cura el 20 % de 20 (4), crítico 8 → 10, daño crítico 150 → 175 y +10 de energía.
	b.esperar(4.55)
	b.azar.guion([1], [0.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.BASICO, slime), "un básico crítico")
	_igual(slime.enemigo.vida, 126.875 - (25.0 + 126.875 * 0.2) * 1.5 * 0.75, "(25 + 25,375) × 1,5 × 0,75")
	_igual(b.jugador.vida, 109.0, "cura el 20 % de lo que le falta (20 → 4)")
	_igual([b.jugador.prob_critico_base, b.jugador.dano_critico_base], [10.0, 175.0], "crítico × 1,25 y daño crítico + 25, en los base")
	_igual([b.jugador.prob_critico, b.jugador.dano_critico], [10.0, 175.0], "y en los de combate")
	_igual(b.jugador.energia, 60.0, "+10 del crítico y +10 del básico")
	_igual(b.leer_depuracion(Idioma.ZH), [">> 进阶被动恢复了4点生命值！", ">> 进阶被动：暴击率 8 → 10，暴击伤害 150 → 175，能量+10"] as Array[String],
			"sus avisos, los del original, solo por depuración")
	# Con sus topes: 90 → 95 (no 112,5) y 390 → 400; ya en ellos, no suben.
	b.jugador.prob_critico_base = 90.0
	b.jugador.dano_critico_base = 390.0
	b.jugador.actualizar_stats_finales()
	for vez in 2:
		slime.enemigo.vida = 200.0
		b.esperar(4.55)
		b.azar.guion([1], [0.0])
		_cierto(b.combate.ordenar(u, Duelo.Accion.BASICO, slime), "básico crítico (%d)" % vez)
		_igual([b.jugador.prob_critico_base, b.jugador.dano_critico_base], [95.0, 400.0], "con sus topes, 95 y 400 (%d)" % vez)
	b.leer(Idioma.ES)
	b.leer_depuracion(Idioma.ES)

	# Pasiva 1 (nivel 1: 2 %): la tirada antes de la del acierto; por debajo, daño verdadero (sin la defensa del slime).
	b.jugador.prob_critico_base = 8.0
	b.jugador.dano_critico_base = 150.0
	b.jugador.actualizar_stats_finales()
	b.jugador.pasiva_1_desbloqueada = true
	b.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	slime.enemigo.vida = 200.0
	b.esperar(4.55)
	b.azar.guion([1], [1.0, 99.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.BASICO, slime), "básico con la pasiva 1 (1 < 2)")
	_igual(slime.enemigo.vida, 200.0 - 65.0, "daño verdadero: 65, sin defensa")
	_igual(b.leer(Idioma.ZH), ["你使用了【左拳】！", "直击灵魂：这一下变成了真实伤害！（无视敌人的防御力）", "对史莱姆造成了65点伤害！"] as Array[String],
			"con el aviso del original")
	slime.enemigo.vida = 200.0
	b.esperar(4.55)
	b.azar.guion([1], [2.0, 99.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.BASICO, slime), "básico con la pasiva 1 (2, no < 2)")
	_igual(slime.enemigo.vida, 200.0 - 48.75, "con defensa")
	b.leer(Idioma.ES)

	# Pasiva 2 (nivel 1: 1 % de 125 = 1,25 cada 5 s de juego desde que se tiene), si le falta vida; su aviso, por depuración.
	b.jugador.vida = 100.0
	b.jugador.pasiva_2_desbloqueada = true
	b.jugador.poner_nivel(Jugador.Ranura.PASIVA_2, 1)
	b.esperar(4.95)
	_igual(b.jugador.vida, 100.0, "a los 4,95 s, aún nada")
	b.esperar(0.05)
	_igual(b.jugador.vida, 101.25, "a los 5 s, +1,25")
	_igual(b.leer_depuracion(Idioma.ZH), [">> 喘口气恢复了1点生命值！"] as Array[String], "por depuración")
	b.esperar(5.0)
	_igual(b.jugador.vida, 102.5, "y otra vez a los 10 s")
	b.jugador.vida = 125.0
	b.leer_depuracion(Idioma.ES)
	b.esperar(5.0)
	_igual(b.jugador.vida, 125.0, "con la vida llena, nada")
	_igual(b.leer_depuracion(Idioma.ES), [] as Array[String], "ni aviso")
	_igual(b.leer(Idioma.ES), [] as Array[String], "y nada en el registro")
	_cierto(b.sin_tiradas_pendientes(), "赝拳 y pasivas: las tiradas justas")

	# Combate nuevo (虎杖悠仁新的战斗(), antes de 清空战斗状态): crítico × 0,8 (mínimo 1), daño crítico − 10 (mínimo 150).
	var j := Jugador.crear(Jugador.CLASE_GAGAGUGU)
	var avisos: Array[Dictionary] = []
	j.prob_critico_base = 50.0
	j.dano_critico_base = 175.0
	var c := CombateATB.new(AzarGuion.new())
	c.depuracion.connect(func(texto: Dictionary, _quien: Unidad) -> void: avisos.append(texto))
	c.anadir_personaje(j)
	_igual([j.prob_critico_base, j.dano_critico_base, j.prob_critico], [40.0, 165.0, 40.0], "50 → 40 y 175 → 165")
	_igual(avisos.size(), 1, "un aviso")
	if avisos.size() == 1:
		_igual(avisos[0][Idioma.ZH], ">> 进阶被动：新的战斗，暴击率 50 → 40，暴击伤害 175 → 165", "el del original, por depuración")
	j.prob_critico_base = 1.1
	j.dano_critico_base = 155.0
	avisos.clear()
	CombateATB.new(AzarGuion.new()).anadir_personaje(j)
	_igual([j.prob_critico_base, j.dano_critico_base], [1.0, 150.0], "1,1 × 0,8 = 0,88 → 1 y 155 − 10 → 150: sus mínimos")
	avisos.clear()
	var tercero := CombateATB.new(AzarGuion.new())
	tercero.depuracion.connect(func(texto: Dictionary, _quien: Unidad) -> void: avisos.append(texto))
	tercero.anadir_personaje(j)
	_igual([j.prob_critico_base, j.dano_critico_base], [1.0, 150.0], "en los mínimos no cambia")
	_igual(avisos.size(), 0, "y no avisa")


## Fase 10: la definitiva del gagagugu (轮拳上阵): golpe a golpe con el tiempo a ¼, la energía, el quinto golpe y cómo se
## acaba.
func _probar_gagagugu_definitiva() -> void:
	_empezar("gagagugu: la definitiva (轮拳上阵), con el tiempo a ¼")
	var b := _banco_gagagugu()
	var u := b.guerrero
	var g := u.clase as Gagagugu
	if g == null:
		_cierto(false, "el gagagugu del combate es un Gagagugu")
		return
	var slime := b.enemigos[0]
	b.jugador.energia = 19.0
	_cierto(not b.combate.accion_disponible(u, Duelo.Accion.DEFINITIVA), "con 19 de energía, no")
	b.jugador.energia = 100.0
	_cierto(b.combate.accion_disponible(u, Duelo.Accion.DEFINITIVA), "con 20 o más, sí")
	# Primer golpe al activarla (nivel 0: 37,5 % de 50 = 18,75; × 0,75 = 14,0625), con sus 20 de energía.
	b.azar.guion([1], [99.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.DEFINITIVA, slime), "轮拳上阵")
	_igual(slime.enemigo.vida, 200.0 - 14.0625, "el primer golpe")
	_igual(b.jugador.energia, 80.0, "gasta 20")
	_igual(b.leer(Idioma.ZH), ["你使用了【轮拳上阵】！时间变慢了，2秒内可以接着出拳（最多5下）", "【轮拳上阵】第1下！", "对史莱姆造成了14点伤害！"] as Array[String],
			"sus avisos")
	_cierto(b.combate.puede_actuar(u), "sigue listo, sin enfriamiento")
	_igual(b.combate.ritmo_del_tiempo(), 0.25, "el tiempo va a ¼")
	_igual(b.combate.objetivos_al_alcance(u), [slime] as Array[Unidad], "solo contra el mismo slime")
	for accion: int in [Duelo.Accion.BASICO, Duelo.Accion.HABILIDAD_1, Duelo.Accion.HABILIDAD_2]:
		_cierto(not b.combate.accion_disponible(u, accion), "mientras, la acción %d no" % accion)
	_igual(b.combate.destinos(u), [] as Array[Vector2i], "ni moverse")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "轮拳上阵:还能打4下(还剩2秒)", "su estado")
	var antes := b.combate.tiempo
	b.combate.multiplicador = 1.0
	b.combate.avanzar(1.0)
	_igual(b.combate.tiempo - antes, 0.25, "1 s de reloj son 0,25 s de juego")
	_igual(g.segundos_definitiva, 1.75, "y le quedan 1,75 s de juego")
	# El segundo falla: no gasta energía, pero cuenta.
	b.azar.guion([100], [])
	_cierto(b.combate.ordenar(u, Duelo.Accion.DEFINITIVA, slime), "el segundo golpe, que falla")
	_igual(b.jugador.energia, 80.0, "no gasta energía")
	_igual(g.golpes_de_la_definitiva, 2, "pero cuenta")
	_igual(g.segundos_definitiva, 1.75, "y no vuelve a empezar los 2 s (cuentan en total)")
	# El tercero es crítico (0 < 8): 18,75 × 1,5 × 0,75; la pasiva avanzada (sin vida que curar): crítico 8 → 10, daño
	# crítico 150 → 175, +10 de energía; luego gasta sus 20.
	b.azar.guion([1], [0.0])
	var vida_slime := slime.enemigo.vida
	_cierto(b.combate.ordenar(u, Duelo.Accion.DEFINITIVA, slime), "el tercero, crítico")
	_igual(vida_slime - slime.enemigo.vida, 18.75 * 1.5 * 0.75, "18,75 × 1,5 × 0,75")
	_igual(b.jugador.energia, 70.0, "80 + 10 − 20")
	_igual([b.jugador.prob_critico, b.jugador.dano_critico], [10.0, 175.0], "con la pasiva avanzada")
	# El cuarto, normal; el quinto acierta y es crítico aunque las tiradas digan que no, y la acaba.
	b.azar.guion([1, 100], [99.0, 99.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.DEFINITIVA, slime), "el cuarto")
	vida_slime = slime.enemigo.vida
	b.leer(Idioma.ES)
	_cierto(b.combate.ordenar(u, Duelo.Accion.DEFINITIVA, slime), "el quinto")
	_igual(vida_slime - slime.enemigo.vida, 18.75 * 1.75 * 0.75, "crítico seguro: 18,75 × 1,75 × 0,75")
	_igual(b.jugador.energia, 50.0 + 10.0 - 20.0, "su crítico da 10 y gasta 20")
	_igual(b.leer(Idioma.ZH), ["【轮拳上阵】第5下！", "暴击！", "对史莱姆造成了25点伤害！", ">> 【轮拳上阵】结束了（打了5下），时间恢复正常。"] as Array[String],
			"y se acaba")
	_cierto(not g.definitiva_en_curso(), "ya no está en curso")
	_igual(b.combate.ritmo_del_tiempo(), 1.0, "el tiempo vuelve a su ritmo")
	_igual(u.enfriamiento, 5.0 / 1.1, "y empieza su enfriamiento")
	_cierto(b.sin_tiradas_pendientes(), "la definitiva: las tiradas justas")

	# Se acaba sin energía para otro golpe: con 40, dos que aciertan.
	var e := _banco_gagagugu()
	var slime_e := e.enemigos[0]
	e.jugador.energia = 40.0
	e.azar.guion([1, 1], [99.0, 99.0])
	_cierto(e.combate.ordenar(e.guerrero, Duelo.Accion.DEFINITIVA, slime_e), "con 40: el primero")
	_cierto(e.combate.puede_actuar(e.guerrero), "le quedan 20: sigue")
	_cierto(e.combate.ordenar(e.guerrero, Duelo.Accion.DEFINITIVA, slime_e), "el segundo")
	_igual(e.jugador.energia, 0.0, "sin energía")
	_cierto(not (e.guerrero.clase as Gagagugu).definitiva_en_curso(), "se acaba")
	_igual(e.guerrero.enfriamiento, 5.0 / 1.1, "con su enfriamiento")
	var avisos_e := e.leer(Idioma.ES)
	_igual(avisos_e.back() if not avisos_e.is_empty() else "", ">> 【Relevo de Puños】se acaba (2 golpes) y el tiempo vuelve a su ritmo.", "con su aviso")

	# Se acaba con el tiempo: 2 s de juego (8 s de reloj a ×1) tras activarla; entonces empieza el enfriamiento.
	var t := _banco_gagagugu()
	t.azar.guion([1], [99.0])
	_cierto(t.combate.ordenar(t.guerrero, Duelo.Accion.DEFINITIVA, t.enemigos[0]), "otra vez, un golpe")
	t.leer(Idioma.ES)
	t.combate.multiplicador = 1.0
	t.combate.avanzar(7.8)
	_cierto((t.guerrero.clase as Gagagugu).definitiva_en_curso(), "a los 7,8 s de reloj (1,95 de juego) sigue")
	t.combate.avanzar(0.2)
	_cierto(not (t.guerrero.clase as Gagagugu).definitiva_en_curso(), "a los 8 s (2 de juego) se acaba")
	_igual(t.leer(Idioma.ZH), [">> 【轮拳上阵】结束了（打了1下），时间恢复正常。"] as Array[String], "con su aviso")
	_igual(t.guerrero.enfriamiento, 5.0 / 1.1 - 0.05, "su enfriamiento empezó en ese paso")
	_igual(t.combate.ritmo_del_tiempo(), 1.0, "y el tiempo vuelve a su ritmo")

	# Se acaba si cae su enemigo, por un golpe suyo o de otro: en el paso siguiente, cuando ya se sabe si cae de verdad.
	var m := _banco_gagagugu([], [], -1, true)
	var primero := m.enemigos[0]
	primero.enemigo.vida = 10.0
	m.azar.guion([1], [99.0])
	_cierto(m.combate.ordenar(m.guerrero, Duelo.Accion.DEFINITIVA, primero), "un golpe que lo tumba")
	_cierto(m.combate.fase == CombateATB.Fase.EN_CURSO and not primero.esta_en_el_campo(), "cae, y el combate sigue con el otro slime")
	_cierto((m.guerrero.clase as Gagagugu).definitiva_en_curso(), "la definitiva se acaba en el paso siguiente")
	_igual(m.combate.objetivos_al_alcance(m.guerrero), [] as Array[Unidad], "mientras, no hay a quién pegar")
	_esperar_juego(m, 0.05)
	_cierto(not (m.guerrero.clase as Gagagugu).definitiva_en_curso(), "se acaba")
	_igual(m.guerrero.enfriamiento, 5.0 / 1.1 - 0.05, "con su enfriamiento, que ya corre ese paso")
	_igual(m.combate.ritmo_del_tiempo(), 1.0, "y el tiempo vuelve a su ritmo")
	# El jefe de una derrota de guion (一定输) no cae: vuelve a 1 de vida y la definitiva sigue.
	var jefe := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false, [], Jugador.CLASE_GAGAGUGU)
	jefe.enemigos[0].velocidad = 5.0
	jefe.combate.forzar_derrota(jefe.enemigos[0])
	jefe.arrancar()
	jefe.jugador.energia = 100.0
	jefe.esperar(4.55)
	jefe.enemigos[0].enemigo.vida = 10.0
	jefe.azar.guion([1], [99.0])
	_cierto(jefe.combate.ordenar(jefe.guerrero, Duelo.Accion.DEFINITIVA, jefe.enemigos[0]), "contra el jefe de una derrota de guion")
	_igual(jefe.enemigos[0].enemigo.vida, 1.0, "no baja de 1")
	_esperar_juego(jefe, 0.05)
	_cierto((jefe.guerrero.clase as Gagagugu).definitiva_en_curso() and jefe.combate.puede_actuar(jefe.guerrero), "no cae: la definitiva sigue")
	var o := _banco_gagagugu([], [], -1, true)
	o.azar.guion([1], [99.0])
	_cierto(o.combate.ordenar(o.guerrero, Duelo.Accion.DEFINITIVA, o.enemigos[0]), "otra definitiva")
	_cierto(not o.combate.ordenar(o.guerrero, Duelo.Accion.DEFINITIVA, o.enemigos[1]), "contra el otro slime, no")
	o.enemigos[0].enemigo.vida = 0.0
	_esperar_juego(o, 0.05)
	_cierto(not (o.guerrero.clase as Gagagugu).definitiva_en_curso(), "si su enemigo cae por otro, se acaba en el paso siguiente")
	_igual(o.guerrero.enfriamiento, 5.0 / 1.1 - 0.05, "con su enfriamiento, que ya corre ese paso")
	_cierto(o.combate.fase == CombateATB.Fase.EN_CURSO, "y el combate sigue")


## Fase 10: el efecto de líder del gagagugu: crítico y daño crítico por cada compañero caído, con el tope de su pasiva.
func _probar_gagagugu_lider() -> void:
	_empezar("gagagugu: efecto de líder (crítico por cada compañero caído)")
	var b := _banco_gagagugu([Vector2i(0, 4), Vector2i(0, 5)] as Array[Vector2i], [], 0)
	var u := b.guerrero
	var g := u.clase as Gagagugu
	if g == null:
		_cierto(false, "el gagagugu del combate es un Gagagugu")
		return
	_igual([g.critico_de_equipo, g.dano_critico_de_equipo], [0.0, 0.0], "sin caídos, nada")
	b.personajes[1].jugador.vida = 0.0
	b.esperar(0.05)
	_igual([g.critico_de_equipo, g.dano_critico_de_equipo], [5.0, 20.0], "con un caído: +5 y +20")
	_igual([g.prob_critico_en_combate(b.jugador), g.dano_critico_en_combate(b.jugador)], [13.0, 170.0], "crítico 8 + 5 y daño crítico 150 + 20")
	_igual([b.jugador.prob_critico_base, b.jugador.dano_critico_base], [8.0, 150.0], "sus base, sin tocar")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "队长效果:暴击率+5,暴击伤害+20", "su estado lo dice")
	_igual(b.personajes[2].clase.critico_de_equipo, 0.0, "al compañero en pie, nada")
	# Lo que pasa del tope de su pasiva (95), +10 de daño crítico por punto.
	b.jugador.prob_critico_base = 93.75
	b.jugador.actualizar_stats_finales()
	_igual([g.prob_critico_en_combate(b.jugador), g.dano_critico_en_combate(b.jugador)], [95.0, 150.0 + 20.0 + 37.5],
			"93,75 + 5 → 95; los 3,75 de más, +37,5 de daño crítico")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ZH], "队长效果:暴击率+1.25,暴击伤害+57.5", "su estado, lo que gana de verdad")
	b.personajes[2].jugador.vida = 0.0
	b.esperar(0.05)
	_igual([g.critico_de_equipo, g.dano_critico_de_equipo], [10.0, 40.0], "con dos: +10 y +40")
	_igual([g.prob_critico_en_combate(b.jugador), g.dano_critico_en_combate(b.jugador)], [95.0, 150.0 + 40.0 + 87.5], "95; y 8,75 de más: +87,5")
	_cierto(_efecto_de_lider_imposible(b.combate).is_empty(), "el reparto que miran los combates simulados, bien")
	# Un crítico: la pasiva avanzada sube su crítico base sin contar lo del líder (93,75 × 1,25 → 95, su tope).
	var slime := b.enemigos[0]
	b.azar.guion([1], [0.0])
	_cierto(b.combate.ordenar(u, Duelo.Accion.BASICO, slime), "un básico crítico")
	_igual([b.jugador.prob_critico_base, b.jugador.dano_critico_base], [95.0, 175.0], "sus base: 95 (el tope) y 175")
	_igual([g.prob_critico_en_combate(b.jugador), g.dano_critico_en_combate(b.jugador)], [95.0, 175.0 + 40.0 + 100.0], "en combate, 95 y 315")
	_igual(Idioma.unir(b.combate.textos_estado(u), " | ")[Idioma.ES], "Efecto de líder: prob. de crítico +0, daño crítico +140",
			"en el tope, su estado: +0 de crítico y +140 de daño crítico")
	# Si cae él, se acaba lo suyo; al acabar el combate, también.
	slime.enemigo.vida = 0.0
	b.esperar(0.05)
	_igual([g.critico_de_equipo, g.dano_critico_de_equipo], [0.0, 0.0], "al acabar, nada")
	_cierto(b.sin_tiradas_pendientes(), "efecto de líder: las tiradas justas")

	# La curación de 喘口气 cambia una vida con el tiempo, fuera de una acción: el efecto de líder que depende de las vidas
	# (un 狂战士 líder: +1 de ataque y de velocidad por cada 20 que le falten a un compañero) se pone al día en ese paso.
	var k := _banco_gagagugu([Vector2i(0, 4)] as Array[Vector2i], [Jugador.CLASE_BERSERKER] as Array[String], 1)
	var berserker := k.personajes[1]
	k.jugador.pasiva_2_desbloqueada = true
	k.jugador.poner_nivel(Jugador.Ranura.PASIVA_2, 5)
	k.jugador.vida = 104.0
	k.esperar(0.05)
	_igual([berserker.clase.ataque_de_equipo, berserker.velocidad_de_equipo], [1.0, 1.0], "le faltan 21: el 狂战士 líder, +1 y +1")
	k.esperar(4.9)
	_igual(berserker.clase.ataque_de_equipo, 1.0, "a los 4,95 s, igual")
	k.esperar(0.05)
	_igual(k.jugador.vida, 104.0 + 3.125, "a los 5 s, 喘口气 (2,5 % de 125)")
	_igual([berserker.clase.ataque_de_equipo, berserker.velocidad_de_equipo], [0.0, 0.0], "le faltan 17,875: en ese mismo paso, nada")


## Fase 10: combates enteros (jugador automático) con gagagugu en equipos de 2–4, de clases al azar; y «misma semilla,
## mismo combate» con una definitiva (el tiempo lento).
func _probar_combates_atb_con_el_gagagugu() -> void:
	_empezar("Tiempo real: combates enteros con gagagugu en el equipo")
	var capitulos: Array = Datos.lista(Datos.S_CAPITULOS, "章节列表")
	var tipos: Array[int] = [Encuentros.Tipo.NORMAL, Encuentros.Tipo.ELITE, Encuentros.Tipo.JEFE, Encuentros.Tipo.JEFE_IMPROVISADO]
	var multiplicadores: Array = Datos.lista_atb(Datos.A_TIEMPO, "时间倍率")
	var clases: Array[String] = [Jugador.CLASE_GUERRERO, Jugador.CLASE_TANQUE, Jugador.CLASE_ASESINO, Jugador.CLASE_ESCUDERO_ESPINAS,
			Jugador.CLASE_BLINDADO, Jugador.CLASE_BERSERKER, Jugador.CLASE_CABALLERO, Jugador.CLASE_GAGAGUGU]
	var cuentas := {"combates": 0, "victorias": 0, "derrotas": 0, "mensajes": 0, "huecos": 0, "ordenes": 0, "de_lider": 0,
			"con_critico_de_lider": 0, "con_tiempo_lento": 0}
	var problemas: Array[String] = []
	var marcas := {
		"左拳": "你使用了【左拳】！",
		"右拳": "你使用了【右拳】！",
		"赝拳": "你使用了【赝拳】！",
		"赝拳 ya preparado": ">> 【赝拳】的效果还在",
		"definitiva": "你使用了【轮拳上阵】！",
		"quinto golpe": "【轮拳上阵】第5下！",
		"se acaba la definitiva": "】结束了（打了",
		"daño verdadero": "直击灵魂：这一下变成了真实伤害",
	}
	# Los avisos de números, solo por depuración (y nunca en el registro). El del combate nuevo sale al añadir al personaje,
	# antes de que _combate_atb_simulado() escuche: se prueba aparte (_probar_gagagugu_finta_y_pasivas()).
	var marcas_de_depuracion := {
		"crítico de la pasiva avanzada": ">> 进阶被动：暴击率",
		"curación del crítico": ">> 进阶被动恢复了",
		"喘口气": ">> 喘口气恢复了",
	}
	var vistas := {}
	var en_el_registro := 0
	var azar_de_clases := Azar.new(131)
	# 120 combates y, si algo suyo aún no ha salido, los que hagan falta hasta verlo todo, como mucho 480.
	for i in 480:
		if i >= 120 and (marcas.keys() + marcas_de_depuracion.keys()).all(func(nombre: String) -> bool: return vistas.has(nombre)):
			break
		var semilla := 6000 + i
		var equipo := 2 + i % 3
		var de_este: Array[String] = []
		for j in equipo:
			de_este.append(clases[azar_de_clases.entero(0, clases.size() - 1)])
		de_este[azar_de_clases.entero(0, equipo - 1)] = Jugador.CLASE_GAGAGUGU
		var registro := _combate_atb_simulado(semilla, capitulos[i % capitulos.size()], tipos[i % tipos.size()],
				float(multiplicadores[i % multiplicadores.size()]), 0.5, equipo, de_este)
		cuentas["combates"] += 1
		cuentas["mensajes"] += registro["mensajes"].size()
		cuentas["ordenes"] += registro["ordenes"]
		if registro["lider_activo"] == Jugador.CLASE_GAGAGUGU:
			cuentas["de_lider"] += 1
		if registro["critico_de_lider"] > 0.0:
			cuentas["con_critico_de_lider"] += 1
		if registro["trozos_lentos"] > 0:
			cuentas["con_tiempo_lento"] += 1
		for texto: Dictionary in registro["mensajes"] + registro["depuraciones"]:
			for codigo in Idioma.CODIGOS:
				if not texto.has(codigo) or (texto[codigo] as String).is_empty() or (texto[codigo] as String).contains("{"):
					cuentas["huecos"] += 1
		for texto: Dictionary in registro["mensajes"]:
			for nombre: String in marcas:
				if (texto[Idioma.ZH] as String).contains(marcas[nombre]):
					vistas[nombre] = vistas.get(nombre, 0) + 1
			for nombre: String in marcas_de_depuracion:
				if (texto[Idioma.ZH] as String).contains(marcas_de_depuracion[nombre]):
					en_el_registro += 1
		for texto: Dictionary in registro["depuraciones"]:
			for nombre: String in marcas_de_depuracion:
				if (texto[Idioma.ZH] as String).contains(marcas_de_depuracion[nombre]):
					vistas[nombre] = vistas.get(nombre, 0) + 1
		problemas.append_array(registro["problemas"])
		cuentas["victorias" if registro["victoria"] else "derrotas"] += 1
	_igual(problemas, [] as Array[String], "%d combates con gagagugu: terminan, sin estados imposibles" % cuentas["combates"])
	_cierto(cuentas["victorias"] > 0 and cuentas["derrotas"] > 0, "hubo victorias y derrotas (%d / %d)" % [cuentas["victorias"], cuentas["derrotas"]])
	_igual(cuentas["huecos"], 0, "ningún mensaje con huecos o sin algún idioma (de %d)" % cuentas["mensajes"])
	_cierto(cuentas["de_lider"] > 0, "gagagugu fue líder con su efecto (%d)" % cuentas["de_lider"])
	_cierto(cuentas["con_critico_de_lider"] > 0, "y ganó crítico por compañeros caídos (%d combates)" % cuentas["con_critico_de_lider"])
	_cierto(cuentas["con_tiempo_lento"] > 0, "el tiempo fue lento durante su definitiva (%d combates)" % cuentas["con_tiempo_lento"])
	_igual(en_el_registro, 0, "los avisos de números nunca salen en el registro")
	for nombre: String in marcas.keys() + marcas_de_depuracion.keys():
		_cierto(vistas.get(nombre, 0) > 0, "se vio: %s (%d)" % [nombre, vistas.get(nombre, 0)])
	print("    %d combates con gagagugu, %d victorias, %d órdenes, %d mensajes; vistos: %s; cuentas: %s" % [cuentas["combates"],
			cuentas["victorias"], cuentas["ordenes"], cuentas["mensajes"], vistas, cuentas])
	# La misma semilla da el mismo combate, vaya el reloj como vaya, también con el tiempo lento de su definitiva: la primera
	# semilla (desde 6500) en que la usa, con gagagugu, un 刺客 y un 坦克.
	var equipo_fijo: Array[String] = [Jugador.CLASE_GAGAGUGU, Jugador.CLASE_ASESINO, Jugador.CLASE_TANQUE]
	var elegida := -1
	for semilla in range(6500, 6600):
		var prueba := _combate_atb_simulado(semilla, "第二章", Encuentros.Tipo.NORMAL, 1.0, CombateATB.PASO, 3, equipo_fijo)
		if prueba["trozos_lentos"] > 0:
			elegida = semilla
			break
	_cierto(elegida >= 0, "hay una semilla en que gagagugu usa la definitiva (la %d)" % elegida)
	if elegida < 0:
		return
	var lento := _combate_atb_simulado(elegida, "第二章", Encuentros.Tipo.NORMAL, 1.0, 1.0 / 60.0, 3, equipo_fijo)
	var rapido := _combate_atb_simulado(elegida, "第二章", Encuentros.Tipo.NORMAL, 3.0, 1.0, 3, equipo_fijo)
	_cierto(lento["trozos_lentos"] > 0, "en pasos de 1/60 s se ve el tiempo lento")
	_igual(rapido["mensajes"], lento["mensajes"], "misma semilla, mismo combate (×1 en pasos de 1/60 s y ×3 en pasos de 1 s)")
	_igual(rapido["tiempo"], lento["tiempo"], "y acaba en el mismo segundo")


## Fase 10, 拳脚武师: lo compartido que añade (la defensa rota del enemigo, el gancho de los golpes del equipo para el líder
## y los enemigos al alcance, del más cercano al más lejano). Con clases de prueba: la suya va aparte.
func _probar_ganchos_del_artista_marcial() -> void:
	_empezar("Tiempo real: defensa rota del enemigo, golpes del equipo para el líder y enemigos al alcance")
	# Las capas: cada una quita su % de la defensa del enemigo (sumadas), sin pasar del tope; todas a la vez se van.
	var e := Banco.enemigo_de_prueba(HABILIDADES_BASICAS)
	_igual(e.defensa_en_combate(), 50.0, "sin capas, su defensa")
	e.romper_defensa(10.0, 3, 5.0)
	_igual([e.capas_defensa_rota, e.segundos_defensa_rota], [1, 5.0], "una capa, 5 s")
	_igual(e.defensa_en_combate(), 45.0, "50 × (1 − 10 %)")
	e.romper_defensa(10.0, 3, 5.0)
	_igual(e.defensa_en_combate(), 40.0, "dos capas: 50 × (1 − 20 %)")
	e.romper_defensa(10.0, 3, 5.0)
	e.romper_defensa(10.0, 3, 5.0)
	_igual([e.capas_defensa_rota, e.tope_defensa_rota], [3, 3], "una cuarta no pasa del tope de 3")
	_igual(e.defensa_en_combate(), 35.0, "tres capas: 50 × (1 − 30 %)")
	_igual(e.defensa, 50.0, "su defensa no cambia")
	_igual(e.escudo_maximo(), 52.5, "el tope del escudo de 变硬 (150 %) mira la de combate: 35 × 1,5")
	e.quitar_defensa_rota()
	_igual([e.capas_defensa_rota, e.segundos_defensa_rota, e.defensa_en_combate()], [0, 0.0, 50.0], "se van todas")

	# El daño mira la defensa de combate: un golpe (60 × 50 % = 30) y el daño extra, con dos capas (defensa 40).
	var j := Jugador.crear(Jugador.CLASE_GUERRERO)
	var azar := AzarGuion.new()
	var slime := Banco.enemigo_de_prueba(HABILIDADES_BASICAS)
	slime.romper_defensa(10.0, 3, 5.0)
	slime.romper_defensa(10.0, 3, 5.0)
	var duelo := Duelo.new(j, Guerrero.new(), slime, azar)
	azar.guion([1], [99.0])
	_igual(duelo.atacar_enemigo(50.0), 30.0 * 150.0 / 190.0, "golpe: 30 × (1 − 40 / 190)")
	_igual(duelo.dano_extra_al_enemigo(20.0, false, Idioma.igual("·")), 20.0 * 150.0 / 190.0, "daño extra: 20 × (1 − 40 / 190)")
	_igual(duelo.dano_extra_al_enemigo(20.0, true, Idioma.igual("·")), 20.0, "el verdadero, sin defensa")
	_cierto(azar.sin_guion == 0 and azar.enteros.is_empty() and azar.reales.is_empty(), "defensa rota: las tiradas justas")

	# El gancho del líder: cada golpe del equipo que acierta, en el acto (ya hecho el daño), también los del líder; ni los
	# que fallan ni el daño extra. El 战士 de detrás (en (1, 3)) también llega al slime de (1, 2).
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(1, 3)] as Array[Vector2i])
	b.enemigos[0].velocidad = 5.0
	var lider := GuerreroDeCriticos.new()
	b.guerrero.clase = lider
	b.combate.elegir_lider(b.guerrero)
	b.jugador.efecto_de_lider_desbloqueado = true
	b.arrancar()
	b.esperar(5.0)
	var objetivo := b.enemigos[0].enemigo
	b.azar.guion([1], [99.0])
	_cierto(b.combate.ordenar(b.personajes[1], Duelo.Accion.BASICO, b.enemigos[0]), "el compañero pega")
	_igual(lider.golpes_del_equipo.size(), 1, "el líder se entera de ese golpe")
	if lider.golpes_del_equipo.size() == 1:
		_cierto(lider.golpes_del_equipo[0][0] == b.personajes[1].jugador, "de quién es")
		_cierto(lider.golpes_del_equipo[0][1], "con el duelo del líder con ese enemigo")
		_igual(lider.golpes_del_equipo[0][2], 200.0 - 22.5, "ya hecho el daño (30 × 0,75)")
	b.azar.guion([1], [99.0])
	b.combate.ordenar(b.guerrero, Duelo.Accion.BASICO, b.enemigos[0])
	_igual(lider.golpes_del_equipo.size(), 2, "y de los suyos")
	if lider.golpes_del_equipo.size() == 2:
		_cierto(lider.golpes_del_equipo[1][0] == b.jugador, "él")
	b.esperar(5.0)
	b.azar.guion([100], [])
	b.combate.ordenar(b.personajes[1], Duelo.Accion.BASICO, b.enemigos[0])
	_igual(lider.golpes_del_equipo.size(), 2, "un golpe que falla, nada")
	b.combate.duelo_entre(b.personajes[1], b.enemigos[0]).dano_extra_al_enemigo(10.0, false, Idioma.igual("·"))
	_igual(lider.golpes_del_equipo.size(), 2, "el daño extra, nada")
	b.jugador.efecto_de_lider_desbloqueado = false
	b.azar.guion([1], [99.0])
	b.combate.ordenar(b.guerrero, Duelo.Accion.BASICO, b.enemigos[0])
	_igual(lider.golpes_del_equipo.size(), 2, "sin el efecto desbloqueado, nada")
	b.jugador.efecto_de_lider_desbloqueado = true
	b.jugador.vida = 0.0
	b.esperar(5.0)
	b.azar.guion([1], [99.0])
	b.combate.ordenar(b.personajes[1], Duelo.Accion.BASICO, b.enemigos[0])
	_igual(lider.golpes_del_equipo.size(), 2, "con el líder caído, nada")
	_cierto(objetivo.vida < 200.0 - 22.5 * 3.0 + TOLERANCIA, "los golpes que acertaron, hechos")
	_cierto(b.sin_tiradas_pendientes(), "gancho del líder: las tiradas justas")

	# CombateATB baja la cuenta de las capas: al acabarse se van todas, sin aviso; el estado del enemigo las enseña.
	var c := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false)
	c.enemigos[0].velocidad = 5.0
	c.guerrero.velocidad = 5.0
	c.arrancar()
	var rota := c.enemigos[0].enemigo
	rota.romper_defensa(10.0, 3, 5.0)
	rota.romper_defensa(10.0, 3, 5.0)
	var estado := Idioma.unir(TextoEstado.estados_enemigo(rota), " | ")
	_igual(estado[Idioma.ZH], "队长效果:防御力-20%(2/3层,还剩5秒)", "su estado")
	_igual(estado[Idioma.ES], "Efecto de líder: defensa -20% (2/3 capas, quedan 5 s)", "en español")
	_igual(estado[Idioma.EN], "Leader effect: defense -20% (2/3 stacks, 5 s left)", "y en inglés")
	c.esperar(4.95)
	_igual([rota.capas_defensa_rota, rota.defensa_en_combate()], [2, 40.0], "a los 4,95 s siguen")
	c.leer(Idioma.ZH)
	c.esperar(0.05)
	_igual([rota.capas_defensa_rota, rota.segundos_defensa_rota, rota.defensa_en_combate()], [0, 0.0, 50.0], "a los 5 s se van todas")
	_igual(c.leer(Idioma.ZH), [] as Array[String], "sin aviso")
	_igual(TextoEstado.estados_enemigo(rota), [] as Array[Dictionary], "y ya no salen en su estado")

	# Con dos capas (defensa 40), 变硬 gana 40 × 75 % = 30 (su tope, 40 × 150 % = 60); la IA de ahora cuenta el básico del 战士
	# (30, crítico medio 1 + 5 % × 0,7) con esa defensa; su bloque de estado la enseña. Un escudo que ya pasaba del tope de ahora
	# (70, de antes de las capas) ni 变硬 lo baja ni la cuenta de la IA.
	var duro := Banco.enemigo_de_prueba(CON_ENDURECERSE)
	duro.energia = 100.0
	duro.romper_defensa(10.0, 3, 5.0)
	duro.romper_defensa(10.0, 3, 5.0)
	var con_duro := Duelo.new(j, Guerrero.new(), duro, AzarGuion.new())
	HabilidadesEnemigo.ejecutar(con_duro, HabilidadesEnemigo.ENDURECERSE)
	_igual(duro.escudo, 30.0, "变硬 con dos capas: 40 × 75 %")
	var ia_con_capas := IAEnemigo.new(con_duro)
	_igual(ia_con_capas.dano_basico_del_jugador(), 30.0 * 1.035 * 150.0 / 190.0, "la IA de ahora, con la defensa en 40")
	_cierto((TextoEstado.enemigo(con_duro)[Idioma.ZH] as String).contains("防御力:【40】"), "el bloque del enemigo, con la defensa en 40")
	duro.escudo = 70.0
	_igual(ia_con_capas.vida_tras_salvarse(HabilidadesEnemigo.ENDURECERSE), 270.0, "la IA no cuenta que 变硬 le baje el escudo (200 + 70)")
	duro.energia = 100.0
	HabilidadesEnemigo.ejecutar(con_duro, HabilidadesEnemigo.ENDURECERSE)
	_igual(duro.escudo, 70.0, "y 变硬 no se lo baja")

	# Los enemigos al alcance, del más cercano al más lejano (a igualdad, el que salió antes); los de fuera, no. Con alcance
	# 30 (3 casillas) desde (0, 2): A en (3, 2) a 3, B en (1, 2) a 1, C en (0, 4) a 2, D en (0, 1) a 1 y E en (4, 2) a 4.
	var lejos := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS, HABILIDADES_BASICAS, HABILIDADES_BASICAS, HABILIDADES_BASICAS],
			[Vector2i(3, 2), Vector2i(1, 2), Vector2i(0, 4), Vector2i(0, 1), Vector2i(4, 2)] as Array[Vector2i], Vector2i(0, 2), false)
	lejos.guerrero.alcance = 30.0
	lejos.arrancar()
	var en_orden: Array[Enemigo] = []
	for de_uno in lejos.combate.duelo_propio(lejos.guerrero).duelos_al_alcance():
		en_orden.append(de_uno.enemigo)
	var esperado: Array[Enemigo] = [lejos.enemigos[1].enemigo, lejos.enemigos[3].enemigo, lejos.enemigos[2].enemigo, lejos.enemigos[0].enemigo]
	_cierto(en_orden == esperado, "B y D (a 1, en su orden), C (a 2) y A (a 3); E (a 4) no llega")
	lejos.enemigos[1].enemigo.vida = 0.0
	lejos.esperar(0.05)
	en_orden.clear()
	for de_uno in lejos.combate.duelo_propio(lejos.guerrero).duelos_al_alcance():
		en_orden.append(de_uno.enemigo)
	var quedan: Array[Enemigo] = [lejos.enemigos[3].enemigo, lejos.enemigos[2].enemigo, lejos.enemigos[0].enemigo]
	_cierto(en_orden == quedan, "el que cae ya no sale")
	_cierto(lejos.combate.duelo_propio(lejos.guerrero).duelos_al_alcance()[0] == lejos.combate.duelo_entre(lejos.guerrero, lejos.enemigos[3]),
			"son los duelos de siempre con cada enemigo")
	# Por turnos (sin campo), el propio duelo si su enemigo sigue vivo.
	var por_turnos := Duelo.new(j, Guerrero.new(), Banco.enemigo_de_prueba(HABILIDADES_BASICAS), AzarGuion.new())
	var solo_el_suyo: Array[Duelo] = [por_turnos]
	_cierto(por_turnos.duelos_al_alcance() == solo_el_suyo, "por turnos, el propio duelo")
	por_turnos.enemigo.vida = 0.0
	_cierto(por_turnos.duelos_al_alcance().is_empty(), "con su enemigo caído, ninguno")


## Fase 10: el 拳脚武师 (avanzada del 刺客) en (0, 2) y un slime al lado, en (1, 2), tan lento que no actúa (100 s), ya listo
## (velocidad 120: enfriamiento de 5 / 1,2 s, a los 4,2 s). Con `companeros`, otros personajes (de `clases_companeros`; si
## no, 战士) y, con `lider` ≥ 0, ese de líder con el efecto desbloqueado. Con `otros_slimes`, más slimes en esas casillas.
## Sin pasivas desbloqueadas. Con 30 de ataque, 95 de precisión, 20 de crítico y 150 de daño crítico, un golpe de un X % le
## hace al slime (defensa 50) 30 × X % × 0,75, y × 1,5 si es crítico.
func _banco_artista(companeros: Array[Vector2i] = [], clases_companeros: Array[String] = [], lider: int = -1,
		otros_slimes: Array[Vector2i] = []) -> BancoATB:
	var habilidades: Array = [HABILIDADES_BASICAS]
	var esquinas: Array[Vector2i] = [Vector2i(1, 2)]
	for esquina in otros_slimes:
		habilidades.append(HABILIDADES_BASICAS)
		esquinas.append(esquina)
	var b := BancoATB.new(habilidades, esquinas, Vector2i(0, 2), false, companeros, Jugador.CLASE_ARTISTA_MARCIAL, clases_companeros)
	for enemigo in b.enemigos:
		enemigo.velocidad = 5.0
	if lider >= 0:
		b.combate.elegir_lider(b.personajes[lider])
		b.personajes[lider].jugador.efecto_de_lider_desbloqueado = true
	b.arrancar()
	b.esperar(4.2)
	b.leer(Idioma.ES)
	b.leer_depuracion(Idioma.ES)
	return b


## Fase 10: el 拳脚武师 en tiempo real: sus datos, lo que se ofrece en cada postura, el 寸拳, 拳打 / 脚踢 con y sin crítico, el
## combo hasta el tope y el 拳脚并用.
func _probar_artista_marcial() -> void:
	_empezar("拳脚武师: datos, el 寸拳, 拳打 / 脚踢, el combo hasta el tope y el 拳脚并用")
	var fila := Datos.tabla_atb(Datos.A_HABILIDADES, Jugador.CLASE_ARTISTA_MARCIAL)
	_igual([float(fila.get("连招时间流速", -1.0)), float(fila.get("连招点击秒数", -1.0))], [0.25, 2.0], "技能 / 拳脚武师: ¼ y 2 s")
	var de_lider := Datos.tabla_atb(Datos.A_LIDER, Jugador.CLASE_ARTISTA_MARCIAL)
	_igual([float(de_lider.get("每层防御力降低", -1.0)), float(de_lider.get("持续秒数", -1.0)), float(de_lider.get("最多层数", -1.0))],
			[10.0, 5.0, 3.0], "队长效果 / 拳脚武师: 10 %, 5 s, 3 capas")
	_cierto(Registro.crear_clase(Jugador.CLASE_ARTISTA_MARCIAL) is ArtistaMarcial, "dado de alta en el Registro")
	_igual(Registro.clases().find(Jugador.CLASE_ARTISTA_MARCIAL), 8, "en la posición 8")
	_igual(ArtistaMarcial.capas_maximas(), 4, "tope de 4 capas (拳脚武师_最多连招)")

	var b := _banco_artista()
	var artista := b.guerrero.clase as ArtistaMarcial
	var j := b.jugador
	var slime := b.enemigos[0].enemigo
	_igual([j.vida, j.ataque, j.defensa, j.precision, j.prob_critico, j.dano_critico], [70.0, 30.0, 65.0, 95.0, 20.0, 150.0],
			"el 转职: 70 / 30 / 65, crítico 20 y 150; la precisión del 刺客")
	_cierto(not artista.usa_energia() and j.energia_por_basico == 0.0, "no usa energía")
	_igual([b.guerrero.velocidad, b.guerrero.movimiento, b.guerrero.alcance, b.guerrero.odio_base], [120.0, 10.0, 10.0, 90.0],
			"velocidad 120, movimiento 10, alcance 10, odio 90")
	_cierto(b.combate.puede_actuar(b.guerrero), "listo a los 4,2 s")
	_igual(artista.postura, ArtistaMarcial.PUNO, "empieza en【拳】")
	_igual(_disponibles(b), [true, true, false, false], "en【拳】y sin capas: 寸拳 y 拳打")
	var contra_enemigo := true
	for accion: int in Duelo.Accion.values():
		contra_enemigo = contra_enemigo and b.combate.necesita_objetivo(b.guerrero, accion)
	_cierto(contra_enemigo, "los cuatro van contra un enemigo")
	_igual(Idioma.unir(b.combate.textos_estado(b.guerrero), " | ")[Idioma.ZH], "【拳】(只能用【拳打】)", "su estado: la postura")
	_igual(Idioma.unir(b.combate.textos_estado(b.guerrero), " | ")[Idioma.ES], "【Puño】(solo【Puñetazo】)", "en español")

	# 寸拳: 30 × 75 % = 22,5 → 16,875; no puede ser crítico (la tirada sale igual) y no da energía.
	var antes := slime.vida
	b.azar.guion([1], [0.0])
	_cierto(b.combate.ordenar(b.guerrero, Duelo.Accion.BASICO, b.enemigos[0]), "寸拳")
	_igual(antes - slime.vida, 16.875, "22,5 × 0,75, sin crítico aunque la tirada sea 0")
	_igual(j.energia, 0.0, "sin energía")
	_igual(b.guerrero.enfriamiento, 5.0 / 1.2, "su enfriamiento: 5 / 1,2")
	_igual(b.leer(Idioma.ZH), ["你使用了【寸拳】！", "对史莱姆造成了17点伤害！"] as Array[String], "sus avisos")
	_cierto(b.sin_tiradas_pendientes(), "寸拳: las tiradas justas")

	# 拳打 sin crítico: 30 × 50 % = 15 → 11,25; se acaba (enfriamiento) y sigue en【拳】.
	b.esperar(4.2)
	antes = slime.vida
	b.azar.guion([1], [99.0])
	_cierto(b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, b.enemigos[0]), "拳打")
	_igual(antes - slime.vida, 11.25, "15 × 0,75")
	_igual(b.leer(Idioma.ZH), ["你使用了【拳打】！", "对史莱姆造成了11点伤害！", ">> 没暴击，进入冷却。"] as Array[String],
			"sin crítico: se acaba, con el aviso en tiempo real")
	_igual([artista.capas_combo, artista.postura], [0, ArtistaMarcial.PUNO], "sin capas y en【拳】")
	_igual(b.guerrero.enfriamiento, 5.0 / 1.2, "enfriándose")
	_igual(b.combate.ritmo_del_tiempo(), 1.0, "el tiempo, a su ritmo")
	b.esperar(4.2)
	b.azar.guion([100], [])
	b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, b.enemigos[0])
	_igual(b.leer(Idioma.ZH), ["你使用了【拳打】！", "……但是落空了！", ">> 没暴击，进入冷却。"] as Array[String], "fallar también lo acaba")
	_igual(artista.capas_combo, 0, "sin capas")
	_cierto(not b.combate.puede_actuar(b.guerrero), "y se enfría")

	# 拳打 crítico: 15 × 1,5 × 0,75 = 16,875; una capa, pasa a【脚】, sigue listo, el tiempo a ¼ y 2 s para seguir.
	b.esperar(4.2)
	antes = slime.vida
	b.azar.guion([1], [0.0])
	_cierto(b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, b.enemigos[0]), "拳打 crítico")
	_igual(antes - slime.vida, 16.875, "15 × 1,5 × 0,75")
	_igual(b.leer(Idioma.ZH), ["你使用了【拳打】！", "暴击！", "对史莱姆造成了17点伤害！",
			">> 连招！【连招】1/4，换成【脚】（时间变慢了，2秒内接着出招）"] as Array[String], "el combo sigue")
	_igual([artista.capas_combo, artista.postura, artista.segundos_combo], [1, ArtistaMarcial.PIE, 2.0], "una capa, en【脚】, 2 s")
	_cierto(b.combate.puede_actuar(b.guerrero) and b.guerrero.enfriamiento == 0.0, "sigue listo, sin enfriamiento")
	_igual(b.combate.ritmo_del_tiempo(), 0.25, "el tiempo, a ¼")
	_cierto(b.combate.destinos(b.guerrero).is_empty(), "no se puede mover")
	_igual(_disponibles(b), [true, false, true, true], "en【脚】con una capa: 寸拳, 脚踢 y 拳脚并用")
	var estado := Idioma.unir(b.combate.textos_estado(b.guerrero), " | ")
	_igual(estado[Idioma.ZH], "【脚】(只能用【脚踢】) | 【连招】1/4(还剩2秒)", "su estado")
	_igual(estado[Idioma.ES], "【Pie】(solo【Patada】) | 【Combo】1/4 (quedan 2 s)", "en español")
	_igual(estado[Idioma.EN], "【Foot】(only【Kick】) | 【Combo】1/4 (2 s left)", "y en inglés")
	_cierto(not b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, b.enemigos[0]), "拳打 en【脚】no sale")
	_cierto(b.combate.puede_actuar(b.guerrero) and b.sin_tiradas_pendientes(), "ni gasta nada")

	# Hasta el tope: 脚踢 → 拳打 → 脚踢, tres críticos más (cada uno, 16,875); con 4 capas, solo 寸拳 y 拳脚并用.
	for posicion in 3:
		var accion: int = Duelo.Accion.HABILIDAD_2 if posicion % 2 == 0 else Duelo.Accion.HABILIDAD_1
		b.azar.guion([1], [0.0])
		_cierto(b.combate.ordenar(b.guerrero, accion, b.enemigos[0]), "crítico %d" % (posicion + 2))
	var al_tope := b.leer(Idioma.ZH)
	_igual(al_tope.slice(-1), [">> 连招！【连招】4/4（满了，用【拳脚并用】收尾吧!）"] as Array[String], "el aviso del tope, el del original")
	_igual(al_tope[3] if al_tope.size() > 3 else "", ">> 连招！【连招】2/4，换成【拳】（时间变慢了，2秒内接着出招）",
			"el de la segunda capa (sin tiempo pasado, 2 s)")
	_igual([artista.capas_combo, artista.postura], [4, ArtistaMarcial.PUNO], "4 capas y otra vez en【拳】")
	_igual(_disponibles(b), [true, false, false, true], "con el tope: 寸拳 y 拳脚并用")
	_cierto(not b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, b.enemigos[0]), "拳打 no sale")

	# 拳脚并用 con 4 capas: 30 × 50 % × 4 = 60 → 45 (sin crítico); el combo vuelve a 0 sin aviso de más, se enfría y el tiempo vuelve.
	antes = slime.vida
	b.azar.guion([1], [99.0])
	_cierto(b.combate.ordenar(b.guerrero, Duelo.Accion.DEFINITIVA, b.enemigos[0]), "拳脚并用")
	_igual(antes - slime.vida, 45.0, "60 × 0,75")
	_igual(b.leer(Idioma.ZH), ["你使用了【拳脚并用】！（【连招】4层）", "对史莱姆造成了45点伤害！"] as Array[String], "sus avisos")
	_igual([artista.capas_combo, artista.segundos_combo, artista.postura], [0, 0.0, ArtistaMarcial.PUNO], "sin capas; la postura se queda")
	_igual(b.guerrero.enfriamiento, 5.0 / 1.2, "se enfría")
	_igual(b.combate.ritmo_del_tiempo(), 1.0, "el tiempo, a su ritmo")
	_cierto(b.sin_tiradas_pendientes(), "combo: las tiradas justas")


## Lo que el 拳脚武师 del banco puede usar ahora: [寸拳, 拳打, 脚踢, 拳脚并用].
func _disponibles(b: BancoATB) -> Array[bool]:
	var disponibles: Array[bool] = []
	for accion: int in Duelo.Accion.values():
		disponibles.append(b.combate.accion_disponible(b.guerrero, accion))
	return disponibles


## Fase 10: el combo del 拳脚武师 en tiempo real: los 2 s en total (de juego), el remate automático (al último, al más cercano,
## sin nadie), otro enemigo en mitad del combo, el 寸拳 y un golpe sin crítico en medio, y si cae él o se acaba el combate.
func _probar_artista_marcial_combo() -> void:
	_empezar("拳脚武师: el combo en tiempo real (2 s en total, remate automático, otro enemigo, el 寸拳 en medio)")
	# Los 2 s son de juego y en total: 1 s de reloj a ×1 con el tiempo a ¼ son 0,25 s; otro crítico no los alarga.
	var b := _banco_artista()
	var artista := b.guerrero.clase as ArtistaMarcial
	var slime := b.enemigos[0].enemigo
	b.azar.guion([1], [0.0])
	b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, b.enemigos[0])
	var tiempo := b.combate.tiempo
	b.combate.multiplicador = 1.0
	b.combate.avanzar(1.0)
	_igual(b.combate.tiempo - tiempo, 0.25, "1 s de reloj: 0,25 s de juego")
	_igual(artista.segundos_combo, 1.75, "le quedan 1,75 s")
	_esperar_juego(b, 0.75)
	_igual(artista.segundos_combo, 1.0, "tras 1 s de juego, 1 s")
	b.azar.guion([1], [0.0])
	b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_2, b.enemigos[0])
	_igual(artista.capas_combo, 2, "otro crítico: 2 capas")
	_igual(artista.segundos_combo, 1.0, "y el mismo 1 s")
	_igual(b.leer(Idioma.ZH).slice(-1), [">> 连招！【连招】2/4，换成【拳】（时间变慢了，1秒内接着出招）"] as Array[String], "el aviso dice lo que queda")
	_esperar_juego(b, 0.95)
	_igual(artista.capas_combo, 2, "a los 1,95 s sigue")
	_cierto(b.combate.puede_actuar(b.guerrero), "y listo")
	# Al acabarse: sale solo el 拳脚并用 contra el último enemigo al que pegó (30 × 50 % × 2 = 30 → 22,5) y empieza el enfriamiento.
	var antes := slime.vida
	b.azar.guion([1], [99.0])
	_esperar_juego(b, 0.05)
	_igual(antes - slime.vida, 22.5, "a los 2 s, el remate: 30 × 0,75")
	_igual(b.leer(Idioma.ZH), [">> 时间到了，自动用【拳脚并用】收尾！", "你使用了【拳脚并用】！（【连招】2层）", "对史莱姆造成了22点伤害！"] as Array[String],
			"con su aviso (sin el del combo: ya está a 0; 22,5 se enseña 22, como round() de Python)")
	_igual([artista.capas_combo, artista.segundos_combo], [0, 0.0], "sin capas")
	_igual(b.guerrero.enfriamiento, 5.0 / 1.2 - 0.05, "su enfriamiento entero, y ya corre ese paso")
	_igual(b.combate.ritmo_del_tiempo(), 1.0, "el tiempo, a su ritmo")
	_cierto(b.sin_tiradas_pendientes(), "remate: las tiradas justas")
	var en_ingles := b.combate.textos_estado(b.guerrero)
	_igual(Idioma.unir(en_ingles, " | ")[Idioma.EN], "【Fist】(only【Punch】)", "en【拳】, sin combo")

	# Si el último al que pegó ya no está, al más cercano a su alcance (a igualdad, el que salió antes): con slimes en (0, 3)
	# y (0, 1), a 1 los dos, el de (0, 3).
	var c := _banco_artista([], [], -1, [Vector2i(0, 3), Vector2i(0, 1)] as Array[Vector2i])
	var artista_c := c.guerrero.clase as ArtistaMarcial
	c.azar.guion([1], [0.0])
	c.combate.ordenar(c.guerrero, Duelo.Accion.HABILIDAD_1, c.enemigos[0])
	c.enemigos[0].enemigo.vida = 0.0
	_esperar_juego(c, 0.05)
	_cierto(not c.enemigos[0].viva(), "el primero cae")
	_igual(artista_c.capas_combo, 1, "el combo sigue")
	c.leer(Idioma.ZH)
	c.azar.guion([1], [99.0])
	_esperar_juego(c, 1.95)
	_igual(c.enemigos[1].enemigo.vida, 200.0 - 11.25, "el remate, al de (0, 3): 30 × 50 % × 1 → 11,25")
	_igual(c.enemigos[2].enemigo.vida, 200.0, "el de (0, 1), nada")
	_igual(artista_c.capas_combo, 0, "y se acaba")
	_cierto(c.sin_tiradas_pendientes(), "remate al más cercano: las tiradas justas")
	# El remate va al último al que pegó: con los tres slimes a 1 (en (1, 2), (0, 3) y (0, 1)), críticos al de (0, 3) y al de
	# (0, 1): el remate, al de (0, 1), aunque el primero de la lista sea el de (1, 2) y el combo empezara con el de (0, 3).
	var u := _banco_artista([], [], -1, [Vector2i(0, 3), Vector2i(0, 1)] as Array[Vector2i])
	u.azar.guion([1, 1], [0.0, 0.0])
	u.combate.ordenar(u.guerrero, Duelo.Accion.HABILIDAD_1, u.enemigos[1])
	u.combate.ordenar(u.guerrero, Duelo.Accion.HABILIDAD_2, u.enemigos[2])
	u.azar.guion([1], [99.0])
	_esperar_juego(u, 2.0)
	_igual([u.enemigos[0].enemigo.vida, u.enemigos[1].enemigo.vida, u.enemigos[2].enemigo.vida], [200.0, 200.0 - 16.875, 200.0 - 16.875 - 22.5],
			"el remate (30 × 50 % × 2 → 22,5), al último")
	_cierto(u.sin_tiradas_pendientes(), "remate al último: las tiradas justas")
	# Es un golpe normal: puede ser crítico y, con él de líder, pone su capa de defensa rota (también la usa: defensa 45).
	var w := _banco_artista([], [], 0)
	w.azar.guion([1], [0.0])
	w.combate.ordenar(w.guerrero, Duelo.Accion.HABILIDAD_1, w.enemigos[0])
	var antes_del_remate := w.enemigos[0].enemigo.vida
	w.leer(Idioma.ZH)
	w.azar.guion([1], [0.0])
	_esperar_juego(w, 2.0)
	_igual(antes_del_remate - w.enemigos[0].enemigo.vida, 15.0 * 1.5 * 150.0 / 195.0, "el remate crítico: 15 × 1,5 contra la defensa en 45")
	_cierto(w.leer(Idioma.ZH).has("暴击！"), "con su «暴击！»")
	_igual(w.enemigos[0].enemigo.capas_defensa_rota, 2, "y su capa: dos")
	_cierto(w.sin_tiradas_pendientes(), "remate crítico: las tiradas justas")
	# La postura se queda donde esté al acabarse el combo: crítico de 拳打 (pasa a【脚】) y 脚踢 sin crítico → sigue en【脚】.
	var x := _banco_artista()
	var artista_x := x.guerrero.clase as ArtistaMarcial
	x.azar.guion([1, 1], [0.0, 99.0])
	x.combate.ordenar(x.guerrero, Duelo.Accion.HABILIDAD_1, x.enemigos[0])
	x.combate.ordenar(x.guerrero, Duelo.Accion.HABILIDAD_2, x.enemigos[0])
	_igual([artista_x.capas_combo, artista_x.postura], [0, ArtistaMarcial.PIE], "acabado el combo, sigue en【脚】")
	x.esperar(4.2)
	_igual(_disponibles(x), [true, false, true, false], "y la vez siguiente, 寸拳 y 脚踢")
	_cierto(x.sin_tiradas_pendientes(), "postura: las tiradas justas")
	# A cualquiera a su alcance en mitad del combo: un 脚踢 al de (0, 1).
	c.esperar(5.0)
	c.azar.guion([1], [0.0])
	c.combate.ordenar(c.guerrero, Duelo.Accion.HABILIDAD_2 if artista_c.postura == ArtistaMarcial.PIE else Duelo.Accion.HABILIDAD_1, c.enemigos[1])
	_igual(artista_c.capas_combo, 1, "un crítico al de (0, 3)")
	c.azar.guion([1], [0.0])
	_cierto(c.combate.ordenar(c.guerrero, Duelo.Accion.HABILIDAD_2 if artista_c.postura == ArtistaMarcial.PIE else Duelo.Accion.HABILIDAD_1,
			c.enemigos[2]), "y el siguiente, al de (0, 1)")
	_igual([artista_c.capas_combo, artista_c.enemigo_del_combo == c.enemigos[2].enemigo], [2, true], "el combo sigue contra él")
	# El 寸拳 en mitad: acaba el combo sin remate, con el aviso del combo y el enfriamiento.
	c.leer(Idioma.ZH)
	c.azar.guion([1], [99.0])
	_cierto(c.combate.ordenar(c.guerrero, Duelo.Accion.BASICO, c.enemigos[2]), "寸拳 en mitad del combo")
	_igual(c.leer(Idioma.ZH), ["你使用了【寸拳】！", "对史莱姆造成了17点伤害！", ">> 连招结束，【连招】归0。"] as Array[String], "acaba el combo")
	_igual([artista_c.capas_combo, artista_c.segundos_combo], [0, 0.0], "sin capas")
	_igual(c.guerrero.enfriamiento, 5.0 / 1.2, "y se enfría")
	# Un golpe sin crítico en mitad: los dos avisos, como en eljuego.py (sin crítico y 回合结束()).
	c.esperar(5.0)
	c.azar.guion([1], [0.0])
	c.combate.ordenar(c.guerrero, Duelo.Accion.HABILIDAD_2 if artista_c.postura == ArtistaMarcial.PIE else Duelo.Accion.HABILIDAD_1, c.enemigos[1])
	c.leer(Idioma.ZH)
	c.azar.guion([1], [99.0])
	c.combate.ordenar(c.guerrero, Duelo.Accion.HABILIDAD_2 if artista_c.postura == ArtistaMarcial.PIE else Duelo.Accion.HABILIDAD_1, c.enemigos[1])
	var sin_critico := c.leer(Idioma.ZH)
	_igual(sin_critico.slice(-2), [">> 没暴击，进入冷却。", ">> 连招结束，【连招】归0。"] as Array[String], "sin crítico en mitad: los dos avisos")
	_cierto(c.sin_tiradas_pendientes(), "otro enemigo y el 寸拳: las tiradas justas")

	# Sin nadie a su alcance al acabarse los 2 s: el combo se pierde (con su aviso) y empieza el enfriamiento. El otro slime, en
	# (5, 2), no llega.
	var d := _banco_artista([], [], -1, [Vector2i(5, 2)] as Array[Vector2i])
	var artista_d := d.guerrero.clase as ArtistaMarcial
	d.azar.guion([1], [0.0])
	d.combate.ordenar(d.guerrero, Duelo.Accion.HABILIDAD_1, d.enemigos[0])
	d.enemigos[0].enemigo.vida = 0.0
	_esperar_juego(d, 0.05)
	d.leer(Idioma.ZH)
	_esperar_juego(d, 1.95)
	_igual(d.leer(Idioma.ZH), [">> 时间到了，身边没有敌人，连招结束，【连招】归0。"] as Array[String], "sin nadie, el combo se pierde")
	_igual(artista_d.capas_combo, 0, "sin capas")
	_igual(d.guerrero.enfriamiento, 5.0 / 1.2 - 0.05, "y empieza el enfriamiento")
	_igual(d.enemigos[1].enemigo.vida, 200.0, "el de lejos, nada")
	_cierto(d.sin_tiradas_pendientes(), "sin nadie: las tiradas justas")

	# Si cae él en mitad del combo, el tiempo vuelve a su ritmo; si se acaba el combate, todo a cero (y en【拳】).
	var e := _banco_artista([Vector2i(0, 3)] as Array[Vector2i])
	var artista_e := e.guerrero.clase as ArtistaMarcial
	e.azar.guion([1], [0.0])
	e.combate.ordenar(e.guerrero, Duelo.Accion.HABILIDAD_1, e.enemigos[0])
	_igual(e.combate.ritmo_del_tiempo(), 0.25, "a ¼")
	e.jugador.vida = 0.0
	_igual(e.combate.ritmo_del_tiempo(), 1.0, "cae él: a su ritmo")
	e.leer(Idioma.ZH)
	e.esperar(3.0)
	_cierto(artista_e.en_combo() and artista_e.segundos_combo == 2.0, "el caído ni cuenta sus segundos ni remata (avanzar_tiempo(), solo los de en pie)")
	_cierto(not "\n".join(e.leer(Idioma.ZH)).contains("时间到了"), "sin remate")
	var f := _banco_artista()
	var artista_f := f.guerrero.clase as ArtistaMarcial
	f.enemigos[0].enemigo.vida = 10.0
	f.azar.guion([1], [0.0])
	f.combate.ordenar(f.guerrero, Duelo.Accion.HABILIDAD_1, f.enemigos[0])
	_cierto(f.combate.fase == CombateATB.Fase.TERMINADO and f.combate.victoria, "un crítico que gana el combate")
	_igual([artista_f.capas_combo, artista_f.postura, artista_f.segundos_combo], [0, ArtistaMarcial.PUNO, 0.0], "清空战斗状态: sin combo, en【拳】")


## Fase 10: las pasivas del 拳脚武师: la 1 (拳打 y 脚踢, % del ataque × las capas de antes del golpe) y la 2 (拳脚并用, % de la vida
## que le falta al enemigo antes del golpe), solo desbloqueadas.
func _probar_artista_marcial_pasivas() -> void:
	_empezar("拳脚武师: pasivas 1 (借力打力) y 2 (谢幕)")
	var b := _banco_artista()
	var artista := b.guerrero.clase as ArtistaMarcial
	var j := b.jugador
	var slime := b.enemigos[0].enemigo
	j.poner_nivel(Jugador.Ranura.PASIVA_1, 1)
	j.poner_nivel(Jugador.Ranura.PASIVA_2, 1)
	_igual([j.valores_habilidad[ArtistaMarcial.V_PASIVA_1], j.valores_habilidad[ArtistaMarcial.V_PASIVA_2]], [25.0, 8.0], "nivel 1: 25 % y 8 %")
	# Bloqueadas, nada: 拳打 crítico (16,875) y 脚踢 sin crítico con una capa, 15 → 11,25.
	b.azar.guion([1], [0.0])
	b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, b.enemigos[0])
	var antes := slime.vida
	b.azar.guion([1], [99.0])
	b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_2, b.enemigos[0])
	_igual(antes - slime.vida, 11.25, "sin la pasiva 1: 15 → 11,25")
	# Desbloqueadas: con dos capas, 拳打 = 15 + 30 × 25 % × 2 = 30 → 22,5 (sin crítico); la primera, sin capas, 15.
	j.pasiva_1_desbloqueada = true
	j.pasiva_2_desbloqueada = true
	b.esperar(4.2)
	antes = slime.vida
	b.azar.guion([1], [0.0])
	b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_2, b.enemigos[0])
	_igual(antes - slime.vida, 16.875, "脚踢 sin capas: sin extra (15 × 1,5 × 0,75)")
	antes = slime.vida
	b.azar.guion([1], [0.0])
	b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, b.enemigos[0])
	_igual(antes - slime.vida, (15.0 + 7.5) * 1.5 * 0.75, "拳打 con una capa: (15 + 7,5) × 1,5 × 0,75")
	antes = slime.vida
	b.azar.guion([1], [99.0])
	b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_2, b.enemigos[0])
	_igual(antes - slime.vida, (15.0 + 15.0) * 0.75, "脚踢 con dos capas: (15 + 15) × 0,75")
	# 拳脚并用: 30 × 50 % × capas + 8 % de la vida que le falta al slime antes del golpe.
	b.esperar(4.2)
	slime.vida = 150.0
	b.azar.guion([1], [0.0])
	b.combate.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1 if artista.postura == ArtistaMarcial.PUNO else Duelo.Accion.HABILIDAD_2, b.enemigos[0])
	antes = slime.vida
	var le_falta := slime.vida_max - slime.vida
	b.azar.guion([1], [99.0])
	b.combate.ordenar(b.guerrero, Duelo.Accion.DEFINITIVA, b.enemigos[0])
	_igual(antes - slime.vida, (15.0 + le_falta * 0.08) * 0.75, "拳脚并用 con una capa: (15 + 8 % de lo que le falta) × 0,75")
	_cierto(b.sin_tiradas_pendientes(), "pasivas: las tiradas justas")


## Fase 10: el efecto de líder del 拳脚武师: cada golpe del equipo que acierta, los suyos también, pone una capa de defensa rota
## (−10 % por capa, hasta 3, 5 s que vuelven a empezar con cada golpe); si cae, las que hay siguen hasta acabarse.
func _probar_artista_marcial_lider() -> void:
	_empezar("拳脚武师: efecto de líder (defensa rota)")
	# El 拳脚武师 de líder y un 战士 en (1, 3), al lado del slime.
	var b := _banco_artista([Vector2i(1, 3)] as Array[Vector2i], [], 0)
	var slime := b.enemigos[0].enemigo
	b.esperar(0.8)
	_cierto(b.combate.puede_actuar(b.personajes[1]), "el 战士, listo")
	var antes := slime.vida
	b.azar.guion([1], [99.0])
	b.combate.ordenar(b.personajes[1], Duelo.Accion.BASICO, b.enemigos[0])
	_igual(antes - slime.vida, 22.5, "el golpe que pone la capa no la aprovecha: 30 × 0,75")
	_igual([slime.capas_defensa_rota, slime.segundos_defensa_rota, slime.defensa_en_combate()], [1, 5.0, 45.0], "una capa: defensa 45, 5 s")
	_igual(b.leer(Idioma.ZH).size(), 2, "sin aviso en el registro (los dos del golpe)")
	_igual(Idioma.unir(TextoEstado.estados_enemigo(slime), " | ")[Idioma.ZH], "队长效果:防御力-10%(1/3层,还剩5秒)", "sale en el estado del enemigo")
	# Sus golpes también, y valen ya: 寸拳, 22,5 × (1 − 45 / 195).
	b.esperar(1.0)
	antes = slime.vida
	b.azar.guion([1], [99.0])
	b.combate.ordenar(b.guerrero, Duelo.Accion.BASICO, b.enemigos[0])
	_igual(antes - slime.vida, 22.5 * 150.0 / 195.0, "su 寸拳, con la defensa en 45")
	_igual([slime.capas_defensa_rota, slime.segundos_defensa_rota], [2, 5.0], "dos capas, y los 5 s vuelven a empezar")
	# Un golpe que falla, nada; el daño extra, tampoco.
	b.esperar(4.2)
	b.azar.guion([100], [])
	b.combate.ordenar(b.guerrero, Duelo.Accion.BASICO, b.enemigos[0])
	b.combate.duelo_entre(b.personajes[1], b.enemigos[0]).dano_extra_al_enemigo(10.0, false, Idioma.igual("·"))
	_igual(slime.capas_defensa_rota, 2, "ni el fallo ni el daño extra ponen capas")
	_cierto(slime.segundos_defensa_rota < 1.0, "ni renuevan (le queda %.2f s)" % slime.segundos_defensa_rota)
	# Al acabarse los 5 s desde el último golpe que acertó (el 寸拳, a los 6 s), se van todas.
	b.esperar(0.75)
	_igual(slime.capas_defensa_rota, 2, "a los 4,95 s siguen")
	b.esperar(0.05)
	_igual([slime.capas_defensa_rota, slime.defensa_en_combate()], [0, 50.0], "a los 5 s se van todas")
	_igual(TextoEstado.estados_enemigo(slime), [] as Array[Dictionary], "y su estado ya no las enseña")
	_cierto(b.sin_tiradas_pendientes(), "líder: las tiradas justas")
	# Tres capas con un combo: 3 críticos seguidos → 3 capas (la cuarta no pasa del tope).
	var c := _banco_artista([], [], 0)
	var otro := c.enemigos[0].enemigo
	for posicion in 4:
		c.azar.guion([1], [0.0])
		c.combate.ordenar(c.guerrero, Duelo.Accion.HABILIDAD_1 if posicion % 2 == 0 else Duelo.Accion.HABILIDAD_2, c.enemigos[0])
	_igual([otro.capas_defensa_rota, otro.defensa_en_combate()], [3, 35.0], "cuatro golpes, tres capas: defensa 35")
	antes = otro.vida
	c.azar.guion([1], [99.0])
	c.combate.ordenar(c.guerrero, Duelo.Accion.DEFINITIVA, c.enemigos[0])
	_igual(antes - otro.vida, 30.0 * 0.5 * 4.0 * 150.0 / 185.0, "拳脚并用 con 4 capas contra la defensa en 35: 60 × (1 − 35 / 185)")
	# Si cae el líder, las que hay siguen hasta acabarse, y los golpes ya no ponen ni renuevan.
	# Dos 战士, en (1, 3) y (1, 1), al lado del slime.
	var d := _banco_artista([Vector2i(1, 3), Vector2i(1, 1)] as Array[Vector2i], [], 0)
	var rota := d.enemigos[0].enemigo
	d.esperar(0.8)
	d.azar.guion([1], [99.0])
	d.combate.ordenar(d.personajes[1], Duelo.Accion.BASICO, d.enemigos[0])
	_igual(rota.capas_defensa_rota, 1, "una capa")
	d.jugador.vida = 0.0
	d.esperar(1.0)
	_igual([rota.capas_defensa_rota, rota.defensa_en_combate()], [1, 45.0], "cae el líder: la capa sigue")
	d.azar.guion([1], [99.0])
	_cierto(d.combate.ordenar(d.personajes[2], Duelo.Accion.BASICO, d.enemigos[0]), "el otro 战士 pega")
	_igual(rota.capas_defensa_rota, 1, "ya no pone otra")
	_igual(rota.segundos_defensa_rota, 4.0, "ni la renueva (le quedan 4 s)")
	d.esperar(4.0)
	d.azar.guion([1], [99.0])
	_cierto(d.combate.ordenar(d.personajes[1], Duelo.Accion.BASICO, d.enemigos[0]), "el primero vuelve a pegar")
	_igual(rota.capas_defensa_rota, 0, "a los 5 s se fue, y su golpe ya no pone otra")
	# Sin el efecto desbloqueado, o si el 拳脚武师 no es el líder, nada.
	var g := _banco_artista([Vector2i(1, 3)] as Array[Vector2i])
	g.azar.guion([1], [99.0])
	g.combate.ordenar(g.guerrero, Duelo.Accion.BASICO, g.enemigos[0])
	_igual(g.enemigos[0].enemigo.capas_defensa_rota, 0, "sin líder, nada")
	var h := _banco_artista([Vector2i(1, 3)] as Array[Vector2i], [], 1)
	h.azar.guion([1], [99.0])
	h.combate.ordenar(h.guerrero, Duelo.Accion.BASICO, h.enemigos[0])
	_igual(h.enemigos[0].enemigo.capas_defensa_rota, 0, "con el 战士 de líder, nada")
	_cierto(d.sin_tiradas_pendientes() and g.sin_tiradas_pendientes() and h.sin_tiradas_pendientes(), "las tiradas justas")



## Fase 10: combates enteros con el 拳脚武师 en equipos de 2–4 (clases al azar entre las nueve), con el piloto que a veces deja
## pasar el tiempo del combo: sin estados imposibles, y sale todo lo suyo; «misma semilla, mismo combate» con un combo.
func _probar_combates_atb_con_el_artista() -> void:
	_empezar("Tiempo real: combates enteros con el 拳脚武师 en el equipo")
	var capitulos: Array = Datos.lista(Datos.S_CAPITULOS, "章节列表")
	var tipos: Array[int] = [Encuentros.Tipo.NORMAL, Encuentros.Tipo.ELITE, Encuentros.Tipo.JEFE, Encuentros.Tipo.JEFE_IMPROVISADO]
	var multiplicadores: Array = Datos.lista_atb(Datos.A_TIEMPO, "时间倍率")
	var clases: Array[String] = [Jugador.CLASE_GUERRERO, Jugador.CLASE_TANQUE, Jugador.CLASE_ASESINO, Jugador.CLASE_ESCUDERO_ESPINAS,
			Jugador.CLASE_BLINDADO, Jugador.CLASE_BERSERKER, Jugador.CLASE_CABALLERO, Jugador.CLASE_GAGAGUGU, Jugador.CLASE_ARTISTA_MARCIAL]
	var cuentas := {"combates": 0, "victorias": 0, "derrotas": 0, "mensajes": 0, "huecos": 0, "ordenes": 0, "de_lider": 0,
			"con_defensa_rota": 0, "con_tres_capas": 0, "con_tiempo_lento": 0, "esperas": 0}
	var problemas: Array[String] = []
	var marcas := {
		"寸拳": "你使用了【寸拳】！",
		"拳打": "你使用了【拳打】！",
		"脚踢": "你使用了【脚踢】！",
		"combo": ">> 连招！【连招】",
		"拳脚并用": "你使用了【拳脚并用】！",
		"sin crítico": ">> 没暴击，进入冷却。",
		"se acaba el combo": ">> 连招结束，【连招】归0。",
		"remate automático": ">> 时间到了，自动用【拳脚并用】收尾！",
	}
	# Lo que puede no salir en unos cientos de combates (se cuenta, y se prueba a mano en _probar_artista_marcial_combo()).
	# El tope de 4 capas pide cuatro críticos seguidos con el piloto eligiendo cada vez el golpe de la postura.
	var marcas_raras := {"combo al tope": "（满了，用【拳脚并用】收尾吧!）", "remate sin nadie al alcance": ">> 时间到了，身边没有敌人"}
	var vistas := {}
	var azar_de_clases := Azar.new(149)
	# 120 combates y, si algo suyo aún no ha salido, los que hagan falta hasta verlo todo, como mucho 480.
	for i in 480:
		if i >= 120 and marcas.keys().all(func(nombre: String) -> bool: return vistas.has(nombre)) and cuentas["con_tres_capas"] > 0:
			break
		var semilla := 7000 + i
		var equipo := 2 + i % 3
		var de_este: Array[String] = []
		for j in equipo:
			de_este.append(clases[azar_de_clases.entero(0, clases.size() - 1)])
		de_este[azar_de_clases.entero(0, equipo - 1)] = Jugador.CLASE_ARTISTA_MARCIAL
		var registro := _combate_atb_simulado(semilla, capitulos[i % capitulos.size()], tipos[i % tipos.size()],
				float(multiplicadores[i % multiplicadores.size()]), 0.5, equipo, de_este, true)
		cuentas["combates"] += 1
		cuentas["mensajes"] += registro["mensajes"].size()
		cuentas["ordenes"] += registro["ordenes"]
		cuentas["esperas"] += registro["esperas"]
		if registro["lider_activo"] == Jugador.CLASE_ARTISTA_MARCIAL:
			cuentas["de_lider"] += 1
		if registro["capas_defensa_rota"] > 0:
			cuentas["con_defensa_rota"] += 1
		if registro["capas_defensa_rota"] >= 3:
			cuentas["con_tres_capas"] += 1
		if registro["trozos_lentos"] > 0:
			cuentas["con_tiempo_lento"] += 1
		for texto: Dictionary in registro["mensajes"] + registro["depuraciones"]:
			for codigo in Idioma.CODIGOS:
				if not texto.has(codigo) or (texto[codigo] as String).is_empty() or (texto[codigo] as String).contains("{"):
					cuentas["huecos"] += 1
		for texto: Dictionary in registro["mensajes"]:
			for nombre: String in marcas:
				if (texto[Idioma.ZH] as String).contains(marcas[nombre]):
					vistas[nombre] = vistas.get(nombre, 0) + 1
			for nombre: String in marcas_raras:
				if (texto[Idioma.ZH] as String).contains(marcas_raras[nombre]):
					vistas[nombre] = vistas.get(nombre, 0) + 1
		problemas.append_array(registro["problemas"])
		cuentas["victorias" if registro["victoria"] else "derrotas"] += 1
	_igual(problemas, [] as Array[String], "%d combates con el 拳脚武师: terminan, sin estados imposibles" % cuentas["combates"])
	_cierto(cuentas["victorias"] > 0 and cuentas["derrotas"] > 0, "hubo victorias y derrotas (%d / %d)" % [cuentas["victorias"], cuentas["derrotas"]])
	_igual(cuentas["huecos"], 0, "ningún mensaje con huecos o sin algún idioma (de %d)" % cuentas["mensajes"])
	for nombre: String in marcas:
		_cierto(vistas.get(nombre, 0) > 0, "sale «%s»" % nombre)
	_cierto(cuentas["de_lider"] > 0 and cuentas["con_defensa_rota"] > 0, "de líder con su efecto (%d) y con capas de defensa rota (%d)" % [
			cuentas["de_lider"], cuentas["con_defensa_rota"]])
	_cierto(cuentas["con_tres_capas"] > 0, "alguna vez con las 3 capas (%d)" % cuentas["con_tres_capas"])
	_cierto(cuentas["con_tiempo_lento"] > 0 and cuentas["esperas"] > 0, "con el tiempo lento (%d) y dejándolo pasar (%d)" % [
			cuentas["con_tiempo_lento"], cuentas["esperas"]])
	print("    %s; %s" % [cuentas, vistas])

	# Misma semilla, mismo combate, con un combo: ×1 en pasos de 1/60 s y ×3 en pasos de 1 s.
	var equipo_fijo: Array[String] = [Jugador.CLASE_ARTISTA_MARCIAL, Jugador.CLASE_TANQUE, Jugador.CLASE_GUERRERO]
	var elegida := -1
	for semilla in range(7600, 7640):
		var prueba := _combate_atb_simulado(semilla, "第二章", Encuentros.Tipo.NORMAL, 1.0, 0.5, 3, equipo_fijo, true)
		if prueba["mensajes"].any(func(texto: Dictionary) -> bool: return (texto[Idioma.ZH] as String).contains(">> 连招！【连招】")):
			elegida = semilla
			break
	_cierto(elegida >= 0, "hay una semilla en que el 拳脚武师 hace un combo (la %d)" % elegida)
	if elegida < 0:
		return
	var lento := _combate_atb_simulado(elegida, "第二章", Encuentros.Tipo.NORMAL, 1.0, 1.0 / 60.0, 3, equipo_fijo, true)
	var rapido := _combate_atb_simulado(elegida, "第二章", Encuentros.Tipo.NORMAL, 3.0, 1.0, 3, equipo_fijo, true)
	_cierto(lento["trozos_lentos"] > 0, "en pasos de 1/60 s se ve el tiempo lento")
	_igual(rapido["mensajes"], lento["mensajes"], "misma semilla, mismo combate (×1 en pasos de 1/60 s y ×3 en pasos de 1 s)")
	_igual(rapido["tiempo"], lento["tiempo"], "y acaba en el mismo segundo")


## Un jugador automático para los combates simulados del 拳脚武师: en mitad de un combo, con cada capa nueva tira su dado y,
## una vez de cada tres, deja pasar el tiempo hasta que se acaba (así sale el remate automático). Con los demás, y fuera del
## combo, como PilotoATB. Las tiradas son las suyas: no cambian las del combate.
class PilotoQueDuda extends PilotoATB:
	## Cuántas veces dejó pasar el tiempo.
	var esperas: int = 0
	var _capas_vistas := {}  # Unidad → las capas del combo con las que decidió
	var _esperando := {}  # Unidad → si deja pasar el tiempo en lo que queda de este combo

	func actuar(personaje: Unidad) -> void:
		var artista := personaje.clase as ArtistaMarcial
		if artista != null and artista.en_combo():
			if _capas_vistas.get(personaje, -1) != artista.capas_combo:
				_capas_vistas[personaje] = artista.capas_combo
				_esperando[personaje] = azar.entero(1, 3) == 1
				if _esperando[personaje]:
					esperas += 1
			if _esperando[personaje]:
				return
		elif artista != null:
			_capas_vistas.erase(personaje)
			_esperando.erase(personaje)
		super(personaje)


## Juega un combate entero con el jugador automático y devuelve lo que pasó y los estados imposibles
## que se vieron por el camino (cada `trozo` segundos reales, a `multiplicador`). Con `equipo` > 1 lleva
## además otros personajes (sus tiradas van detrás de las del primero: con 1 sale el combate de siempre),
## uno de ellos de líder, con el efecto desbloqueado en dos de cada tres semillas. La clase de cada uno sale
## de `clases` (en orden; los que falten, 战士: sin `clases`, los combates de las fases 7 y 8).
func _combate_atb_simulado(semilla: int, capitulo: String, tipo: int, multiplicador: float, trozo: float, equipo: int = 1,
		clases: Array[String] = [], piloto_que_duda: bool = false) -> Dictionary:
	var azar := Azar.new(semilla)
	var piso := azar.entero(Encuentros.primer_piso(capitulo), Encuentros.ultimo_piso(capitulo))
	var jugador := _personaje_al_azar(azar, clases[0] if not clases.is_empty() else Jugador.CLASE_GUERRERO, semilla)
	var combate := CombateATB.new(azar)
	# La bolsa del equipo: la usan el 悬赏 y el efecto de líder del 商人 (los demás no tiran ni gastan nada con ella).
	combate.monedas = 200
	var guerrero := combate.anadir_personaje(jugador)
	# Algunos combates de jefe, con derrota de guion (como la decidirá la sala: al jefe no le toca 自爆).
	var forzada := semilla % 15 == 7 and (tipo == Encuentros.Tipo.JEFE or tipo == Encuentros.Tipo.JEFE_IMPROVISADO)
	var encuentro := Encuentros.generar(azar, capitulo, piso, tipo, forzada)
	combate.anadir_enemigos(encuentro.enemigos, piso)
	var sitios := combate.casillas_de_colocacion(guerrero)
	combate.colocar(guerrero, sitios[azar.entero(0, sitios.size() - 1)])
	for i in equipo - 1:
		var de_clase := clases[i + 1] if i + 1 < clases.size() else Jugador.CLASE_GUERRERO
		var companero := combate.anadir_personaje(_personaje_al_azar(azar, de_clase, semilla + i + 1))
		sitios = combate.casillas_de_colocacion(companero)
		combate.colocar(companero, sitios[azar.entero(0, sitios.size() - 1)])
	if equipo > 1:
		combate.elegir_lider(combate.personajes[azar.entero(0, equipo - 1)])
		combate.lider.jugador.efecto_de_lider_desbloqueado = semilla % 3 != 0
	if forzada:
		combate.forzar_derrota(combate.enemigos[encuentro.jefe])
	var mensajes: Array[Dictionary] = []
	var quienes: Array[Unidad] = []
	var depuraciones: Array[Dictionary] = []
	combate.mensaje.connect(func(texto: Dictionary, personaje: Unidad) -> void:
		mensajes.append(texto)
		quienes.append(personaje))
	combate.depuracion.connect(func(texto: Dictionary, _personaje: Unidad) -> void: depuraciones.append(texto))
	var piloto: PilotoATB = PilotoQueDuda.new(combate, semilla) if piloto_que_duda else PilotoATB.new(combate, semilla)
	var niveles: Array[int] = []
	for unidad in combate.enemigos:
		niveles.append(unidad.enemigo.nivel_ia)
	var problemas: Array[String] = []
	var donde := "semilla %d, %s piso %d, tipo %d, equipo %d" % [semilla, capitulo, piso, tipo, equipo]
	# Lo que se ve con un equipo: si siguió tras caer alguien, si llegó el efecto de líder y a cuántos
	# personajes distintos fueron los enemigos.
	var siguio_con_caidos := false
	var bono_de_lider := 0.0
	var odio_de_equipo := 0.0
	# Lo que gana el propio líder (el 狂战士), cuánto subió la velocidad de alguien y cuántas veces quedó pendiente de
	# ajustar un enfriamiento que corría (se ajusta en el paso siguiente).
	var propio_del_lider := 0.0
	var velocidad_de_mas := 0.0
	var ajustes := 0
	# El daño de más y de menos que reparte el líder (el 重装骑士, según su forma) y, por clase, quién fue más deprisa o más
	# despacio que su velocidad de la tabla y cuántas veces quedó pendiente de ajustar un enfriamiento suyo que corría (para
	# saber de quién es: un 狂战士 y un 重装骑士 la cambian los dos).
	var bono_dano_de_lider := 0.0
	var reduccion_dano_de_lider := 0.0
	var mas_deprisa_por_clase := {}
	var mas_despacio_por_clase := {}
	var ajustes_por_clase := {}
	# El tiempo lento (la definitiva del gagagugu): en cuántos trozos iba lento; y el crítico que ganó el propio líder.
	var trozos_lentos := 0
	var critico_de_lider := 0.0
	# Las capas de defensa rota (el efecto de líder del 拳脚武师): las más que llegó a tener un enemigo.
	var capas_defensa_rota := 0
	# Lo del 商人: el aturdimiento más largo que llegó a tener un enemigo y si alguno tuvo su 悬赏.
	var aturdido_mas := 0.0
	var con_recompensa := false
	var objetivos := {}
	var lider_activo := ""
	if combate.lider != null and combate.lider.jugador.efecto_de_lider_desbloqueado:
		lider_activo = combate.lider.jugador.clase
	combate.empezar()
	combate.avanzar(Datos.num_atb(Datos.A_TIEMPO, "开场倒计时"))
	combate.multiplicador = multiplicador
	var vueltas := 0
	while combate.fase == CombateATB.Fase.EN_CURSO and combate.tiempo < 1200.0 and vueltas < 200000:
		vueltas += 1
		combate.avanzar(trozo)
		var problema := _estado_imposible_atb(combate)
		if not problema.is_empty():
			problemas.append("%s, a los %.2f s: %s" % [donde, combate.tiempo, problema])
			break
		if combate.fase == CombateATB.Fase.EN_CURSO and combate.personajes_en_pie().size() < equipo:
			siguio_con_caidos = true
		if combate.fase == CombateATB.Fase.EN_CURSO and combate.ritmo_del_tiempo() < 1.0:
			trozos_lentos += 1
		for personaje in combate.personajes:
			critico_de_lider = maxf(critico_de_lider, personaje.clase.critico_de_equipo)
			if personaje == combate.lider:
				propio_del_lider = maxf(propio_del_lider, personaje.clase.ataque_de_equipo)
			else:
				bono_de_lider = maxf(bono_de_lider, personaje.clase.ataque_de_equipo)
			odio_de_equipo = minf(odio_de_equipo, personaje.odio_de_equipo)
			bono_dano_de_lider = maxf(bono_dano_de_lider, personaje.clase.bono_dano_de_equipo)
			reduccion_dano_de_lider = maxf(reduccion_dano_de_lider, personaje.clase.reduccion_dano_de_equipo)
			if personaje.viva():
				velocidad_de_mas = maxf(velocidad_de_mas, personaje.velocidad_actual() - personaje.velocidad)
				if personaje.velocidad_actual() > personaje.velocidad + TOLERANCIA:
					mas_deprisa_por_clase[personaje.jugador.clase] = true
				elif personaje.velocidad_actual() < personaje.velocidad - TOLERANCIA:
					mas_despacio_por_clase[personaje.jugador.clase] = true
		for unidad in combate.personajes + combate.enemigos:
			if unidad.viva() and unidad.enfriamiento > 0.0 and unidad.velocidad_actual() != unidad.velocidad_del_enfriamiento:
				ajustes += 1
				if unidad.es_personaje():
					ajustes_por_clase[unidad.jugador.clase] = ajustes_por_clase.get(unidad.jugador.clase, 0) + 1
		for unidad in combate.enemigos:
			if combate.objetivo_de(unidad) != null:
				objetivos[unidad.objetivo] = true
			capas_defensa_rota = maxi(capas_defensa_rota, unidad.enemigo.capas_defensa_rota)
			aturdido_mas = maxf(aturdido_mas, unidad.segundos_aturdida)
			con_recompensa = con_recompensa or unidad.enemigo.tiene_recompensa()
	if combate.fase != CombateATB.Fase.TERMINADO:
		problemas.append("%s: no termina (%.0f s)" % [donde, combate.tiempo])
	elif combate.victoria == combate.personajes_en_pie().is_empty():
		problemas.append("%s: gana sin nadie en pie, o pierde con alguien en pie" % donde)
	elif forzada and (combate.victoria or combate.tiempo > Datos.num_atb(Datos.A_TIEMPO, "剧情杀秒数") + 0.06):
		# Antes de los 30 s puede caer por los golpes normales; nunca gana ni pasa de ahí.
		problemas.append("%s: derrota de guion que no acaba a los 30 s (%.2f, victoria %s)" % [donde, combate.tiempo, combate.victoria])
	if combate.fase == CombateATB.Fase.TERMINADO:
		for personaje in combate.personajes:
			if not _sin_estado_de_clase(personaje.jugador, personaje.clase) or personaje.velocidad_de_equipo != 0.0:
				problemas.append("%s: al acabar le queda estado de combate a un %s" % [donde, personaje.jugador.clase])
	for quien in quienes:
		if quien != null and not combate.personajes.has(quien):
			problemas.append("%s: una línea de alguien que no es del combate" % donde)
			break
	var hasta_el_final := forzada and absf(combate.tiempo - Datos.num_atb(Datos.A_TIEMPO, "剧情杀秒数")) <= 0.06
	return {"mensajes": mensajes, "problemas": problemas, "victoria": combate.victoria, "forzada": hasta_el_final,
			"tiempo": combate.tiempo, "ordenes": piloto.ordenes, "niveles": niveles, "siguio_con_caidos": siguio_con_caidos,
			"bono_de_lider": bono_de_lider, "objetivos": objetivos.size(), "odio_de_equipo": odio_de_equipo, "lider_activo": lider_activo,
			"propio_del_lider": propio_del_lider, "velocidad_de_mas": velocidad_de_mas, "ajustes": ajustes, "depuraciones": depuraciones,
			"bono_dano_de_lider": bono_dano_de_lider, "reduccion_dano_de_lider": reduccion_dano_de_lider,
			"mas_deprisa_por_clase": mas_deprisa_por_clase, "mas_despacio_por_clase": mas_despacio_por_clase, "ajustes_por_clase": ajustes_por_clase,
			"trozos_lentos": trozos_lentos, "critico_de_lider": critico_de_lider, "capas_defensa_rota": capas_defensa_rota,
			"esperas": (piloto as PilotoQueDuda).esperas if piloto_que_duda else 0, "aturdido_mas": aturdido_mas,
			"con_recompensa": con_recompensa, "monedas": combate.monedas, "revividos": piloto.revividos}


## Un personaje de `clase` con pasivas, niveles y energía al azar (siete tiradas), como los de los combates
## simulados.
func _personaje_al_azar(azar: Azar, clase: String, marca: int) -> Jugador:
	var jugador := Jugador.crear(clase)
	jugador.pasiva_1_desbloqueada = marca % 2 == 0
	jugador.pasiva_2_desbloqueada = marca % 3 == 0
	jugador.pasiva_avanzada_comprada = marca % 2 == 1
	for ranura in 6:
		jugador.poner_nivel(ranura, azar.entero(0, 5))
	jugador.energia = azar.entero(0, 100)
	return jugador


## Lo que nunca puede pasar en el campo; "" si todo está en orden.
func _estado_imposible_atb(combate: CombateATB) -> String:
	var todas: Array[Unidad] = []
	todas.append_array(combate.personajes)
	todas.append_array(combate.enemigos)
	var ocupadas := {}
	if combate.monedas < 0:
		return "la bolsa en %d" % combate.monedas
	# Lo del 商人: aturdir, el 悬赏 (uno por 商人, solo en enemigos en pie) y los caídos que se pueden revivir.
	var recompensas := {}
	for unidad in todas:
		if unidad.segundos_aturdida < 0.0 or (not unidad.viva() and unidad.segundos_aturdida > 0.0):
			return "%s: aturdida %s s (en pie: %s)" % [unidad.nombre_original(), unidad.segundos_aturdida, unidad.viva()]
		if not unidad.es_personaje() and unidad.enemigo.tiene_recompensa():
			if not unidad.viva():
				return "%s: caído con 悬赏" % unidad.nombre_original()
			if recompensas.has(unidad.enemigo.recompensa_de):
				return "dos 悬赏 del mismo 商人"
			recompensas[unidad.enemigo.recompensa_de] = true
	for caida in combate.revivibles():
		if caida.personaje.viva() or caida.personaje == combate.lider or caida.segundos <= 0.0 or caida.precio <= 0:
			return "revivir imposible: %s (en pie %s, %s s, %d G)" % [caida.personaje.nombre_original(), caida.personaje.viva(), caida.segundos, caida.precio]
	for unidad in todas:
		if unidad.viva() != unidad.esta_en_el_campo():
			return "%s: %s pero %s" % [unidad.nombre_original(), "viva" if unidad.viva() else "caída", "en el campo" if unidad.esta_en_el_campo() else "fuera"]
		if unidad.vida() < 0.0 or unidad.vida() > unidad.vida_maxima() + TOLERANCIA or unidad.enfriamiento < 0.0:
			return "%s: vida %s / %s, enfriamiento %s" % [unidad.nombre_original(), unidad.vida(), unidad.vida_maxima(), unidad.enfriamiento]
		for casilla in (unidad.casillas() if unidad.esta_en_el_campo() else [] as Array[Vector2i]):
			if not combate.campo.dentro(casilla) or ocupadas.has(casilla) or combate.campo.ocupante(casilla) != unidad:
				return "%s: casilla %s mal" % [unidad.nombre_original(), casilla]
			ocupadas[casilla] = true
		if not unidad.es_personaje():
			var e := unidad.enemigo
			# El tope del escudo, sin las capas de defensa rota: bajan el tope de 变硬, no el escudo que ya tenía.
			var tope_del_escudo := e.defensa * Datos.num(Datos.S_HABILIDADES_ENEMIGO, "敌人_变硬护盾上限") / 100.0
			if e.energia < 0.0 or e.energia > e.energia_max or e.escudo > tope_del_escudo + TOLERANCIA:
				return "%s: energía %s, escudo %s" % [e.nombre, e.energia, e.escudo]
		elif unidad.jugador.energia < 0.0 or unidad.jugador.energia > unidad.jugador.energia_max:
			return "energía del personaje %s" % unidad.jugador.energia
	# El 前线装甲: o el golpe de la 1 pendiente, o cargas, o la definitiva preparada (nunca dos a la vez).
	for personaje in combate.personajes:
		var blindado := personaje.clase as BlindadoDeVanguardia
		if blindado == null:
			continue
		var a_la_vez := int(blindado.golpe_pendiente) + int(blindado.cargas > 0) + int(blindado.segundos_definitiva > 0.0)
		if a_la_vez > 1 or blindado.cargas < 0 or blindado.capas_pasiva_1 > Datos.entero(Datos.S_CLASES, "前线装甲_被动1最多层数"):
			return "前线装甲 imposible: pendiente %s, cargas %d, definitiva %s, capas %d" % [blindado.golpe_pendiente, blindado.cargas,
					blindado.segundos_definitiva, blindado.capas_pasiva_1]
	# El 狂战士: la habilidad 1 da ataque justo mientras le quedan segundos, y nunca más de los 15 s.
	var duracion_habilidad_1 := ClaseJugador.dato_de_tiempo_real(Jugador.CLASE_BERSERKER, "技能1持续秒数")
	for personaje in combate.personajes:
		var berserker := personaje.clase as Berserker
		if berserker == null:
			continue
		if berserker.segundos_habilidad_1 < 0.0 or berserker.segundos_habilidad_1 > duracion_habilidad_1 + TOLERANCIA \
				or (berserker.segundos_habilidad_1 > 0.0) != (berserker.ataque_habilidad_1 > 0.0):
			return "狂战士 imposible: habilidad 1 de %s con %s s" % [berserker.ataque_habilidad_1, berserker.segundos_habilidad_1]
	# El 重装骑士: una de sus dos formas, con su velocidad; 转守为攻 preparada y 不倒城墙, solo en 防御形态 y justo mientras les
	# quedan segundos (nunca más de los suyos); 专一, nunca más de los suyos.
	for personaje in combate.personajes:
		var caballero := personaje.clase as CaballeroAcorazado
		if caballero == null or not personaje.viva():
			continue
		var problema_del_caballero := _caballero_imposible(personaje, caballero)
		if not problema_del_caballero.is_empty():
			return problema_del_caballero
	# El gagagugu: con la definitiva en curso, listo, con 1–4 golpes y 0–2 s; sin ella, nada; su crítico y su daño crítico
	# base, entre sus mínimos y sus topes; la pasiva 2, por debajo de su intervalo. El 拳脚武师: ver _artista_imposible(). El
	# tiempo, lento solo si alguno pulsa (la definitiva del gagagugu, el combo del 拳脚武师).
	var alguno_pulsa := false
	for personaje in combate.personajes:
		var gagagugu := personaje.clase as Gagagugu
		if gagagugu == null:
			continue
		var problema_del_gagagugu := _gagagugu_imposible(personaje, gagagugu)
		if not problema_del_gagagugu.is_empty():
			return problema_del_gagagugu
		alguno_pulsa = alguno_pulsa or (personaje.viva() and gagagugu.definitiva_en_curso())
	for personaje in combate.personajes:
		var artista := personaje.clase as ArtistaMarcial
		if artista == null:
			continue
		var problema_del_artista := _artista_imposible(personaje, artista)
		if not problema_del_artista.is_empty():
			return problema_del_artista
		alguno_pulsa = alguno_pulsa or (personaje.viva() and artista.en_combo())
	if alguno_pulsa != (combate.ritmo_del_tiempo() < 1.0):
		return "tiempo a %s con alguien pulsando la definitiva: %s" % [combate.ritmo_del_tiempo(), alguno_pulsa]
	# El efecto de líder lo lleva al día CombateATB mientras dura el combate; al acabar se quita (清空战斗状态), y eso lo
	# miran las comprobaciones del final de _combate_atb_simulado().
	if combate.fase == CombateATB.Fase.EN_CURSO:
		var mal_repartido := _efecto_de_lider_imposible(combate)
		if not mal_repartido.is_empty():
			return mal_repartido
	# El enfriamiento que le queda a cada uno nunca pasa del entero con la velocidad con la que se cuenta (si cambia la
	# velocidad, lo que queda se ajusta en el paso siguiente).
	for unidad in todas:
		if unidad.viva() and unidad.enfriamiento > unidad.enfriamiento_total() + TOLERANCIA:
			return "%s: le quedan %s s de un enfriamiento de %s" % [unidad.nombre_original(), unidad.enfriamiento, unidad.enfriamiento_total()]
	# El odio, entre el mínimo (50 % de la base) y el tope (3 × base), con la base que le deja el líder; cada
	# enemigo va a por uno del combate.
	var minimo := Datos.num_atb(Datos.A_ODIO, "下限比例") / 100.0
	var tope := Datos.num_atb(Datos.A_ODIO, "上限倍数")
	for unidad in combate.enemigos:
		if not unidad.esta_en_el_campo():
			continue
		for personaje in combate.personajes_en_pie():
			var valor := combate.odio_de(personaje, unidad)
			var base := personaje.odio_base_actual()
			if valor < base * minimo - TOLERANCIA or valor > base * tope + TOLERANCIA:
				return "odio %s de un personaje para %s" % [valor, unidad.enemigo.nombre]
		if unidad.objetivo != null and not combate.personajes.has(unidad.objetivo):
			return "%s va a por alguien que no es del combate" % unidad.enemigo.nombre
	# Las capas de defensa rota: entre 0 y su tope, con su cuenta en marcha (como mucho, 持续秒数) y la defensa que dicen.
	var segundos_de_capas := ClaseJugador.dato_de_lider(Jugador.CLASE_ARTISTA_MARCIAL, "持续秒数")
	for unidad in combate.enemigos:
		var rota := unidad.enemigo
		if rota.capas_defensa_rota < 0 or rota.capas_defensa_rota > maxi(rota.tope_defensa_rota, 0) \
				or (rota.capas_defensa_rota > 0 and (rota.segundos_defensa_rota <= 0.0 or rota.segundos_defensa_rota > segundos_de_capas + TOLERANCIA)) \
				or (rota.capas_defensa_rota == 0 and rota.segundos_defensa_rota != 0.0) \
				or absf(rota.defensa_en_combate() - rota.defensa * (1.0 - rota.capas_defensa_rota * rota.defensa_rota_por_capa / 100.0)) > TOLERANCIA:
			return "defensa rota imposible en %s: %d capas (tope %d), %s s, defensa %s de %s" % [rota.nombre, rota.capas_defensa_rota,
					rota.tope_defensa_rota, rota.segundos_defensa_rota, rota.defensa_en_combate(), rota.defensa]
	return ""


## Lo que nunca puede pasar con un gagagugu (ver _estado_imposible_atb()); "" si está bien.
func _gagagugu_imposible(personaje: Unidad, gagagugu: Gagagugu) -> String:
	var jugador := personaje.jugador
	var maximo := roundi(ClaseJugador.dato_de_tiempo_real(Jugador.CLASE_GAGAGUGU, "大招最多次数"))
	var segundos := ClaseJugador.dato_de_tiempo_real(Jugador.CLASE_GAGAGUGU, "大招点击秒数")
	var en_curso := gagagugu.definitiva_en_curso()
	var mal_la_definitiva := (en_curso and personaje.viva() and (not personaje.lista() or gagagugu.golpes_de_la_definitiva < 1
			or gagagugu.golpes_de_la_definitiva >= maximo or gagagugu.segundos_definitiva <= 0.0 or gagagugu.segundos_definitiva > segundos + TOLERANCIA)) \
			or (not en_curso and (gagagugu.golpes_de_la_definitiva != 0 or gagagugu.segundos_definitiva != 0.0))
	var mal_el_critico := jugador.prob_critico_base < Datos.num(Datos.S_CLASES, "虎杖悠仁_暴击率最低") - TOLERANCIA \
			or jugador.prob_critico_base > Datos.num(Datos.S_CLASES, "虎杖悠仁_暴击率上限") + TOLERANCIA \
			or jugador.dano_critico_base < Datos.num(Datos.S_CLASES, "虎杖悠仁_基础暴击伤害") - TOLERANCIA \
			or jugador.dano_critico_base > Datos.num(Datos.S_CLASES, "虎杖悠仁_暴击伤害上限") + TOLERANCIA \
			or jugador.prob_critico != jugador.prob_critico_base or jugador.dano_critico != jugador.dano_critico_base
	var mal_la_pasiva_2 := gagagugu.segundos_pasiva_2 < 0.0 \
			or gagagugu.segundos_pasiva_2 >= ClaseJugador.dato_de_tiempo_real(Jugador.CLASE_GAGAGUGU, "被动2间隔秒数")
	if mal_la_definitiva or mal_el_critico or mal_la_pasiva_2:
		return "gagagugu imposible: definitiva %s (%d golpes, %s s, listo %s), crítico %s / %s (final %s / %s), pasiva 2 %s s" % [
				en_curso, gagagugu.golpes_de_la_definitiva, gagagugu.segundos_definitiva, personaje.lista(), jugador.prob_critico_base,
				jugador.dano_critico_base, jugador.prob_critico, jugador.dano_critico, gagagugu.segundos_pasiva_2]
	return ""



## Lo que nunca puede pasar con un 拳脚武师 (ver _estado_imposible_atb()); "" si está bien: su postura es 【拳】 o 【脚】; sus
## capas, entre 0 y el tope; en pie y en mitad del combo, listo, con 0–2 s para seguir y el enemigo del combo; sin combo, ni
## segundos ni enemigo.
func _artista_imposible(personaje: Unidad, artista: ArtistaMarcial) -> String:
	var segundos := ClaseJugador.dato_de_tiempo_real(Jugador.CLASE_ARTISTA_MARCIAL, "连招点击秒数")
	var mal_la_postura := artista.postura != ArtistaMarcial.PUNO and artista.postura != ArtistaMarcial.PIE
	var mal_las_capas := artista.capas_combo < 0 or artista.capas_combo > ArtistaMarcial.capas_maximas()
	var mal_el_combo := (artista.en_combo() and personaje.viva() and (not personaje.lista() or artista.segundos_combo <= 0.0
			or artista.segundos_combo > segundos + TOLERANCIA or artista.enemigo_del_combo == null)) \
			or (not artista.en_combo() and (artista.segundos_combo != 0.0 or artista.enemigo_del_combo != null))
	if mal_la_postura or mal_las_capas or mal_el_combo:
		return "拳脚武师 imposible: postura %s, %d capas, %s s, enemigo del combo %s, listo %s" % [artista.postura, artista.capas_combo,
				artista.segundos_combo, artista.enemigo_del_combo != null, personaje.lista()]
	return ""


## Lo que nunca puede pasar con un 重装骑士 en pie (ver _estado_imposible_atb()); "" si está bien.
func _caballero_imposible(personaje: Unidad, caballero: CaballeroAcorazado) -> String:
	var en_defensa := caballero.forma_actual == CaballeroAcorazado.FORMA_DEFENSA
	if not en_defensa and caballero.forma_actual != CaballeroAcorazado.FORMA_ATAQUE:
		return "重装骑士 imposible: forma «%s»" % caballero.forma_actual
	var de_la_forma := personaje.velocidad * (1.0 + ClaseJugador.dato_de_tiempo_real(Jugador.CLASE_CABALLERO,
			caballero.forma_actual + "速度") / 100.0)
	var segundos_2 := ClaseJugador.dato_de_tiempo_real(Jugador.CLASE_CABALLERO, "技能2持续秒数")
	var segundos_3 := ClaseJugador.dato_de_tiempo_real(Jugador.CLASE_CABALLERO, "大招持续秒数")
	var segundos_p1 := ClaseJugador.dato_de_tiempo_real(Jugador.CLASE_CABALLERO, "被动1持续秒数")
	if absf(personaje.velocidad_actual() - personaje.velocidad_de_equipo - de_la_forma) > TOLERANCIA \
			or (caballero.reduccion_proximo_golpe > 0.0) != (caballero.segundos_habilidad_2 > 0.0) \
			or caballero.segundos_habilidad_2 > segundos_2 + TOLERANCIA or (caballero.reduccion_proximo_golpe > 0.0 and not en_defensa) \
			or (caballero.reduccion_definitiva > 0.0) != (caballero.segundos_definitiva > 0.0) \
			or caballero.segundos_definitiva > segundos_3 + TOLERANCIA or (caballero.segundos_definitiva > 0.0 and not en_defensa) \
			or caballero.segundos_pasiva_1 < 0.0 or caballero.segundos_pasiva_1 > segundos_p1 + TOLERANCIA:
		return "重装骑士 imposible: %s a %s, 转守为攻 %s (%s s), 不倒城墙 %s (%s s), 专一 %s s" % [caballero.forma_actual,
				personaje.velocidad_actual(), caballero.reduccion_proximo_golpe, caballero.segundos_habilidad_2,
				caballero.reduccion_definitiva, caballero.segundos_definitiva, caballero.segundos_pasiva_1]
	return ""

## El efecto de líder en pleno combate (si el líder sigue en pie y lo tiene desbloqueado): cada compañero en pie, justo
## lo que da el líder ahora; el líder, lo que gana él por cómo están sus compañeros (el 狂战士: ataque y velocidad); los
## caídos, y todos sin líder activo, nada. "" si está bien repartido.
func _efecto_de_lider_imposible(combate: CombateATB) -> String:
	var lider := combate.lider
	var da_ataque := 0.0
	var da_defensa := 0.0
	var da_odio := 0.0
	var da_bono := 0.0
	var da_reduccion := 0.0
	var gana_ataque := 0.0
	var gana_velocidad := 0.0
	var gana_critico := 0.0
	var gana_dano_critico := 0.0
	if lider != null and lider.viva() and lider.jugador.efecto_de_lider_desbloqueado:
		da_ataque = lider.clase.ataque_para_companeros(lider.jugador)
		da_defensa = lider.clase.defensa_para_companeros(lider.jugador)
		da_odio = lider.clase.odio_para_companeros(lider.jugador)
		da_bono = lider.clase.bono_dano_para_companeros(lider.jugador)
		da_reduccion = lider.clase.reduccion_dano_para_companeros(lider.jugador)
		var companeros := combate.companeros_del_lider()
		gana_ataque = lider.clase.ataque_del_propio_lider(lider.jugador, companeros)
		gana_velocidad = lider.clase.velocidad_del_propio_lider(lider.jugador, companeros)
		gana_critico = lider.clase.critico_del_propio_lider(lider.jugador, companeros)
		gana_dano_critico = lider.clase.dano_critico_del_propio_lider(lider.jugador, companeros)
	for personaje in combate.personajes:
		var es_lider := personaje == lider
		var recibe := not es_lider and personaje.viva()
		var ataque := gana_ataque if es_lider else (da_ataque if recibe else 0.0)
		var defensa := da_defensa if recibe else 0.0
		var odio := da_odio if recibe else 0.0
		var bono := da_bono if recibe else 0.0
		var reduccion := da_reduccion if recibe else 0.0
		var velocidad := gana_velocidad if es_lider else 0.0
		var critico := gana_critico if es_lider else 0.0
		var dano_critico := gana_dano_critico if es_lider else 0.0
		var clase := personaje.clase
		if absf(clase.critico_de_equipo - critico) > TOLERANCIA or absf(clase.dano_critico_de_equipo - dano_critico) > TOLERANCIA:
			return "crítico del líder mal repartido a un %s%s: %s / %s (le toca %s / %s)" % [personaje.jugador.clase,
					" (el líder)" if es_lider else "", clase.critico_de_equipo, clase.dano_critico_de_equipo, critico, dano_critico]
		if absf(clase.ataque_de_equipo - ataque) > TOLERANCIA or absf(clase.defensa_de_equipo - defensa) > TOLERANCIA \
				or absf(personaje.odio_de_equipo - odio) > TOLERANCIA or absf(personaje.velocidad_de_equipo - velocidad) > TOLERANCIA \
				or absf(clase.bono_dano_de_equipo - bono) > TOLERANCIA or absf(clase.reduccion_dano_de_equipo - reduccion) > TOLERANCIA:
			return "efecto de líder mal repartido a un %s%s: %s / %s / %s / %s / %s / %s (le toca %s / %s / %s / %s / %s / %s)" % [
					personaje.jugador.clase, " (el líder)" if es_lider else "", clase.ataque_de_equipo, clase.defensa_de_equipo,
					personaje.odio_de_equipo, personaje.velocidad_de_equipo, clase.bono_dano_de_equipo, clase.reduccion_dano_de_equipo,
					ataque, defensa, odio, velocidad, bono, reduccion]
	return ""


func _probar_textos_sin_huecos() -> void:
	_empezar("Textos pedidos")
	_igual(Idioma.claves_desconocidas, [] as Array[String], "todas las claves de texto usadas existen en textos.json")
	_igual(Idioma.expresiones_sin_resolver, [] as Array[String], "todas las expresiones de los textos se resolvieron")


## Comprobación estática: toda clave de texto escrita en los scripts de res://combate y res://atb
## (el primer argumento de decir()/formatear(), el segundo de CombateATB._decir_del_enemigo() y las
## constantes privadas con plantillas) existe en textos.json o entre los textos nuevos de datos_atb.json,
## aunque ninguna prueba pase por esa línea.
func _probar_claves_del_codigo() -> void:
	_empezar("Claves de texto escritas en el código")
	var llamada := RegEx.new()
	llamada.compile("(?:decir|depurar|formatear)\\(\\s*\"((?:[^\"\\\\]|\\\\.)*)\"")
	# CombateATB._decir_del_enemigo(unidad, "clave", …): la clave es el segundo argumento.
	var del_enemigo := RegEx.new()
	del_enemigo.compile("_decir_del_enemigo\\([^,\"]*,\\s*\"((?:[^\"\\\\]|\\\\.)*)\"")
	var constante := RegEx.new()
	constante.compile("(?m)^const _\\w+ := \"((?:[^\"\\\\]|\\\\.)*)\"$")
	var total := 0
	var de_enemigos := 0
	var rutas := _scripts_de("res://combate")
	rutas.append_array(_scripts_de("res://atb"))
	for ruta in rutas:
		var codigo := FileAccess.get_file_as_string(ruta)
		var claves: Array[String] = []
		for hallazgo in llamada.search_all(codigo):
			claves.append(hallazgo.get_string(1).c_unescape())
		for hallazgo in del_enemigo.search_all(codigo):
			claves.append(hallazgo.get_string(1).c_unescape())
			de_enemigos += 1
		for hallazgo in constante.search_all(codigo):
			var valor := hallazgo.get_string(1).c_unescape()
			if valor.contains("{"):
				claves.append(valor)
		for clave in claves:
			total += 1
			_cierto(Idioma.existe(clave), "%s usa «%s», que no está en textos.json" % [ruta, clave])
	_cierto(total >= 40, "se encontraron las claves del código (%d)" % total)
	_cierto(de_enemigos >= 5, "también las de CombateATB._decir_del_enemigo() (%d)" % de_enemigos)
	print("    %d claves de texto en el código" % total)


func _scripts_de(carpeta: String) -> Array[String]:
	var rutas: Array[String] = []
	for nombre in DirAccess.get_files_at(carpeta):
		if nombre.ends_with(".gd"):
			rutas.append(carpeta.path_join(nombre))
	for subcarpeta in DirAccess.get_directories_at(carpeta):
		rutas.append_array(_scripts_de(carpeta.path_join(subcarpeta)))
	return rutas


# ---------------------------------------------------------------------------------------------
# Fase 10: el 商人 (el nuevo del usuario, 2026-12-05)
# ---------------------------------------------------------------------------------------------

## Fase 10 (商人), para probar lo compartido sin el 商人: un 战士 cuya habilidad 1 va a un compañero (él incluido): le cura 10
## y le quita el 50 % de lo que le queda de enfriamiento. Con `bloquear_cura`, su habilidad 1 no se puede usar.
class GuerreroQueCura extends Guerrero:
	var bloquear_cura: bool = false

	func accion_con_companero(accion: int) -> bool:
		return accion == Duelo.Accion.HABILIDAD_1

	func accion_disponible(_duelo: Duelo, accion: int) -> bool:
		return not bloquear_cura or accion != Duelo.Accion.HABILIDAD_1

	func usar_habilidad_con_companero(duelo: Duelo, accion: int, companero: Duelo) -> bool:
		if accion != Duelo.Accion.HABILIDAD_1:
			return false
		companero.jugador.vida += 10.0
		companero.acortar_enfriamiento.call(50.0, companero.jugador == duelo.jugador)
		return true


## Fase 10 (商人): lo que cambia en los datos (Jugador): sus stats de eljuego.py, la energía del básico (15), la tabla de niveles
## nueva (N2) y los nombres nuevos (N13); las demás clases, igual que antes.
func _probar_mercader_en_los_datos() -> void:
	_empezar("商人: stats, energía del básico, tabla de niveles y nombres nuevos (datos_atb.json)")
	var m := Jugador.crear(Jugador.CLASE_MERCADER)
	_igual([m.vida_max_base, m.ataque_base, m.defensa_base, m.precision_base, m.prob_critico_base, m.dano_critico_base, m.suerte_base],
			[80.0, 45.0, 45.0, 85.0, 5.0, 150.0, 3.0], "los stats de 商人() de eljuego.py")
	_igual([m.extra_monedas, m.monedas], [25.0, 20], "oro extra 25 % y 20 monedas")
	_igual(m.energia_por_basico, 15.0, "el básico da 15 de energía (en eljuego.py, 25)")
	_igual(m.valores_habilidad, [40.0, 15.0, 10.0, 50.0, 1.0, 10.0, 10.0, 0.0, 0.0] as Array[float], "nivel 0 (las pasivas, 0)")
	for ranura in Jugador.Ranura.values():
		m.poner_nivel(ranura, 5)
	_igual(m.valores_habilidad, [80.0, 40.0, 20.0, 100.0, 2.0, 20.0, 25.0, 50.0, 0.5] as Array[float], "nivel 5")
	m.poner_nivel(Jugador.Ranura.PASIVA_1, 2)
	m.poner_nivel(Jugador.Ranura.HABILIDAD_2, 3)
	m.poner_nivel(Jugador.Ranura.DEFINITIVA, 1)
	_igual(m.valores_habilidad, [80.0, 40.0, 20.0, 80.0, 1.6, 12.0, 13.0, 31.25, 0.5] as Array[float],
			"cada posición, con el nivel de su ranura (技能2 a 3: 80 % y 1,6 s; 大招 a 1: 12 % y 13; 被动1 a 2: 31,25 %)")
	_igual(m.nivel_maximo(), 5, "seis niveles")
	var nombres: Array[String] = []
	for ranura in range(1, 6):
		nombres.append(m.nombre_habilidad(ranura))
	_igual(nombres, ["人身保险", "砸钱", "悬赏令", "快速理赔", "赏金猎人"] as Array[String], "los nombres nuevos (N13)")
	_igual(m.nombre_habilidad(0), String(Datos.lista(Datos.S_GENERAL, "技能槽名字")[0]), "el básico, sin nombre propio")
	_igual([Idioma.nombre("悬赏令", Idioma.ZH), Idioma.nombre("悬赏令", Idioma.ES), Idioma.nombre("悬赏令", Idioma.EN)],
			["悬赏令", "Se Busca", "Wanted"], "悬赏令 en los tres idiomas")
	_igual([Idioma.nombre("快速理赔", Idioma.ES), Idioma.nombre("快速理赔", Idioma.EN)], ["Pago Exprés", "Fast Payout"], "快速理赔")
	_igual([Idioma.nombre("赏金猎人", Idioma.ES), Idioma.nombre("赏金猎人", Idioma.EN)], ["Cazarrecompensas", "Bounty Hunter"], "赏金猎人")
	_igual([Idioma.nombre("人身保险", Idioma.ES), Idioma.nombre("砸钱", Idioma.EN)], ["Seguro de Vida", "Make It Rain"], "los viejos, los de siempre")
	_cierto(not m.pasiva_avanzada_comprada, "su 进阶 no viene comprado")
	# Las demás clases, con lo de datos_juego.json.
	var g := Jugador.crear(Jugador.CLASE_GUERRERO)
	_igual(g.energia_por_basico, float(Datos.tabla(Datos.S_STATS_INICIALES, Jugador.CLASE_GUERRERO)["普攻获得能量"]), "el 战士, su energía de siempre")
	_igual(g.valores_habilidad.size(), Datos.lista(Datos.S_GENERAL, "技能位置_战士").size(), "y su tabla de siempre")
	_igual(g.nombre_habilidad(1), String(Datos.tabla(Datos.S_GENERAL, "技能名字表")[Jugador.CLASE_GUERRERO]["1"]), "y sus nombres")


## Fase 10 (商人), lo compartido: aturdir (en la Unidad, para los dos bandos), el 悬赏 en el enemigo (daño de más, aturdir con
## cada daño y su oro al caer) y la bolsa del equipo con el oro extra del líder.
func _probar_ganchos_del_mercader() -> void:
	_empezar("Tiempo real: aturdir, el 悬赏 en el enemigo y la bolsa del equipo")
	var u := Unidad.new()
	_cierto(u.lista() and not u.aturdida(), "sin aturdir, lista")
	_cierto(u.aturdir(1.0), "aturdida 1 s")
	_cierto(u.aturdida() and not u.lista() and u.segundos_aturdida == 1.0, "aturdida no está lista")
	_cierto(not u.aturdir(0.5) and u.segundos_aturdida == 1.0, "uno más corto no cambia nada: no se suman")
	_cierto(u.aturdir(1.5) and u.segundos_aturdida == 1.5, "uno más largo se queda")

	# Un enemigo que se está enfriando: su enfriamiento se para mientras dura (el slime del piso 0, 10 s).
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false)
	b.arrancar()
	var slime := b.enemigos[0]
	_cierto(b.combate.duelo_entre(b.guerrero, slime).aturdir.call(2.0), "el duelo aturde a su enemigo")
	_igual(slime.segundos_aturdida, 2.0, "2 s")
	b.esperar(1.0)
	_igual(slime.enfriamiento, 10.0, "aturdido, su enfriamiento no baja")
	_igual(slime.segundos_aturdida, 1.0, "le queda 1 s")
	var estado := Idioma.unir(b.combate.textos_estado_enemigo(slime), " | ")
	_igual([estado[Idioma.ZH], estado[Idioma.ES], estado[Idioma.EN]], ["眩晕(还剩1秒)", "Aturdido (quedan 1 s)", "Stunned (1 s left)"],
			"su estado, en los tres idiomas")
	b.esperar(0.55)
	_igual(Idioma.unir(b.combate.textos_estado_enemigo(slime), " | ")[Idioma.ZH], "眩晕(还剩0.5秒)", "con décimas, hacia arriba (0,45 → 0,5)")
	b.esperar(0.45)
	_igual(slime.segundos_aturdida, 0.0, "a los 2 s se acaba")
	_igual(slime.enfriamiento, 10.0, "y el enfriamiento sigue donde estaba")
	_igual(b.combate.textos_estado_enemigo(slime), [] as Array[Dictionary], "ya no sale en su estado")
	b.esperar(1.0)
	_igual(slime.enfriamiento, 9.0, "y vuelve a bajar")
	# Un personaje listo (el 战士, a los 5 s): no puede hacer nada mientras dura, y al acabarse vuelve a estar listo, con aviso.
	b.esperar(2.0)
	_cierto(b.combate.puede_actuar(b.guerrero), "el 战士, listo a los 5 s")
	b.guerrero.aturdir(1.0)
	_cierto(not b.combate.puede_actuar(b.guerrero) and not b.combate.ordenar(b.guerrero, Duelo.Accion.BASICO, slime),
			"aturdido, ni órdenes")
	var textos := Idioma.unir(b.combate.textos_estado(b.guerrero), " | ")
	_cierto((textos[Idioma.ES] as String).contains("Aturdido (quedan 1 s)"), "su estado lo dice")
	b.eventos.clear()
	b.esperar(0.95)
	_cierto(not b.combate.puede_actuar(b.guerrero) and b.eventos.is_empty(), "a los 0,95 s, aún no")
	b.esperar(0.05)
	_cierto(b.combate.puede_actuar(b.guerrero), "a 1 s, otra vez listo")
	_igual(b.eventos, ["lista 战士 6.00"] as Array[String], "con su aviso")
	# Al caer se le quita.
	slime.aturdir(3.0)
	slime.enemigo.vida = 0.0
	b.esperar(0.05)
	_igual(slime.segundos_aturdida, 0.0, "al caer se le quita")

	# Un enemigo listo y aturdido no actúa hasta que se le acaba (aquí, 1 s); luego, sí.
	var listo := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false)
	listo.guerrero.velocidad = 5.0
	listo.arrancar()
	listo.leer(Idioma.ZH)
	var quieto := listo.enemigos[0]
	quieto.enfriamiento = 0.05
	quieto.aturdir(1.0)
	listo.esperar(1.0)
	_cierto(quieto.enfriamiento == 0.05 and listo.leer(Idioma.ZH).is_empty(), "aturdido, no actúa")
	listo.esperar(0.05)
	_cierto(not listo.leer(Idioma.ZH).is_empty() and quieto.enfriamiento > 9.0, "al acabarse, actúa y empieza otro enfriamiento")

	# El 悬赏 en el enemigo: lo que recibe de más (golpes, daño extra, verdadero; con el tope del bono) y lo ve la IA.
	var j := Jugador.crear(Jugador.CLASE_GUERRERO)
	var azar := AzarGuion.new()
	var e := Banco.enemigo_de_prueba(HABILIDADES_BASICAS)
	var d := Duelo.new(j, Guerrero.new(), e, azar)
	_cierto(not e.tiene_recompensa() and e.dano_recibido_de_mas() == 0.0 and d.bono_del_enemigo() == 0.0, "sin 悬赏, nada")
	e.poner_recompensa(j, 20.0, 0.5, 25.0)
	_cierto(e.tiene_recompensa() and e.recompensa_de == j, "con 悬赏, de quién es")
	_igual([e.recompensa_dano_de_mas, e.recompensa_aturdimiento, e.recompensa_oro], [20.0, 0.5, 25.0], "sus números")
	_igual([e.dano_recibido_de_mas(), d.bono_del_enemigo(), d.bono_dano_al_enemigo()], [20.0, 20.0, 20.0], "recibe un 20 % más")
	azar.guion([1], [99.0])
	_igual(d.atacar_enemigo(50.0), 30.0 * 0.75 * 1.2, "golpe: 30 × 0,75 × 1,2")
	_igual(d.dano_extra_al_enemigo(20.0, false, Idioma.igual("·")), 20.0 * 0.75 * 1.2, "el daño extra también (sin los bonos del personaje)")
	_igual(d.dano_extra_al_enemigo(20.0, true, Idioma.igual("·")), 24.0, "y el verdadero: 20 × 1,2")
	j.bono_dano_hecho = 90.0
	_igual(d.bono_dano_al_enemigo(), 110.0, "se suma al bono del personaje")
	azar.guion([1], [99.0])
	_igual(d.atacar_enemigo(50.0), 30.0 * 0.75 * 2.0, "con el tope de siempre (100 %)")
	j.bono_dano_hecho = 0.0
	_igual(IAEnemigo.new(d).dano_basico_del_jugador(), 30.0 * 1.035 * 0.75 * 1.2, "la IA de ahora lo ve")
	_igual(EscuderoDeEspinas.new()._dano_extra_previsto(IAEnemigo.new(d), 20.0), 20.0 * 0.75 * 1.2,
			"también en lo que calcula del daño extra del 荆棘盾兵")
	var de_estado := Idioma.unir(TextoEstado.estados_enemigo(e), " | ")
	_igual([de_estado[Idioma.ZH], de_estado[Idioma.ES], de_estado[Idioma.EN]],
			["悬赏:受到的伤害+20%", "Recompensa: daño recibido +20%", "Bounty: damage taken +20%"], "su estado")
	e.quitar_recompensa()
	_cierto(not e.tiene_recompensa() and e.dano_recibido_de_mas() == 0.0 and e.recompensa_oro == 0.0, "se le quita")
	_cierto(azar.sin_guion == 0 and azar.enteros.is_empty() and azar.reales.is_empty(), "悬赏: las tiradas justas")

	# En el combate: ponerlo (Duelo.poner_recompensa) lo quita del enemigo que lo tuviera de ese personaje, no del de otro.
	var r := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS], [Vector2i(1, 2), Vector2i(1, 3)] as Array[Vector2i],
			Vector2i(0, 2), false, [Vector2i(0, 3)] as Array[Vector2i])
	for enemigo in r.enemigos:
		enemigo.velocidad = 5.0
	r.arrancar()
	r.esperar(5.0)
	var primero := r.enemigos[0]
	var segundo := r.enemigos[1]
	_cierto(r.combate.duelo_entre(r.guerrero, primero).poner_recompensa.call(20.0, 0.5, 25.0) == null, "el primero: no había otro")
	_cierto(primero.enemigo.recompensa_de == r.jugador and primero.enemigo.recompensa_oro == 25.0, "lo tiene el primero")
	_cierto(r.combate.duelo_entre(r.guerrero, segundo).poner_recompensa.call(20.0, 0.5, 25.0) == primero.enemigo, "en otro: devuelve el de antes")
	_cierto(not primero.enemigo.tiene_recompensa() and segundo.enemigo.recompensa_de == r.jugador, "y pasa al nuevo")
	_cierto(r.combate.duelo_entre(r.personajes[1], primero).poner_recompensa.call(10.0, 0.0, 10.0) == null, "otro personaje, el suyo")
	_cierto(primero.enemigo.recompensa_de == r.personajes[1].jugador and segundo.enemigo.recompensa_de == r.jugador, "cada uno con el suyo")
	# Cada daño al del 悬赏 lo aturde (se queda el más largo): un golpe que acierta, aunque lo pare su escudo, y el daño extra; uno
	# fallado, no. Un 悬赏 sin aturdimiento (el del otro), nada.
	var con_segundo := r.combate.duelo_entre(r.guerrero, segundo)
	r.azar.guion([1], [99.0])
	con_segundo.atacar_enemigo(50.0)
	_igual(segundo.segundos_aturdida, 0.5, "un golpe que acierta lo aturde 0,5 s")
	r.esperar(0.2)
	r.azar.guion([100], [])
	con_segundo.atacar_enemigo(50.0)
	_igual(segundo.segundos_aturdida, 0.3, "uno fallado, nada")
	r.combate.duelo_entre(r.personajes[1], segundo).dano_extra_al_enemigo(5.0, false, Idioma.igual("·"))
	_igual(segundo.segundos_aturdida, 0.5, "el daño extra, sí (y vuelve a 0,5: el más largo)")
	r.esperar(0.2)
	segundo.enemigo.escudo = 100.0
	r.azar.guion([1], [99.0])
	con_segundo.atacar_enemigo(50.0)
	_cierto(segundo.segundos_aturdida == 0.5 and segundo.enemigo.escudo < 100.0, "aunque se lo pare su escudo")
	r.azar.guion([1], [99.0])
	r.combate.duelo_entre(r.guerrero, primero).atacar_enemigo(50.0)
	_igual(primero.segundos_aturdida, 0.0, "un 悬赏 sin aturdimiento, nada")
	# Al caer, paga su oro a la bolsa del equipo con el oro extra (sin líder, el del primero: 25 × 1,25 = 31,25 → 31), en el
	# registro como del que lo puso.
	r.combate.monedas = 100
	r.jugador.extra_monedas = 25.0
	r.personajes[1].jugador.extra_monedas = 80.0
	_igual(r.combate.oro_extra_del_equipo(), 25.0, "sin líder, el oro extra del primero")
	segundo.enemigo.escudo = 0.0
	segundo.enemigo.vida = 1.0
	r.leer(Idioma.ZH)
	r.eventos.clear()
	r.azar.guion([1], [99.0])
	con_segundo.atacar_enemigo(50.0)
	r.esperar(0.05)
	_igual(r.combate.monedas, 131, "100 + 31")
	_cierto(not segundo.enemigo.tiene_recompensa(), "y se le quita")
	var lineas := r.leer(Idioma.ZH)
	_igual(lineas.slice(-2), [">> 悬赏完成！", ">> 获得了31枚金币！（当前持有金币: 131G）"] as Array[String], "sus líneas")
	_cierto(r.eventos.has("monedas 131"), "avisa de la bolsa")
	# El redondeo es el de Python: 10 × 1,25 = 12,5 → 12. Lo paga aunque ya no esté en pie el que lo puso.
	r.personajes[1].jugador.vida = 0.0
	primero.enemigo.vida = 0.0
	r.esperar(0.05)
	_igual(r.combate.monedas, 143, "el del otro, 12,5 → 12 (aunque haya caído el que lo puso)")
	var en_ingles := r.leer(Idioma.EN)
	_igual(en_ingles.slice(-2), [">> Bounty collected!", ">> You get 12 coins! (Coins: 143G)"] as Array[String], "en inglés")
	# Muere por daño extra (devolver, estallidos): también paga.
	var x := BancoATB.new([HABILIDADES_BASICAS, HABILIDADES_BASICAS], [Vector2i(1, 2), Vector2i(1, 3)] as Array[Vector2i], Vector2i(0, 2), false)
	for enemigo in x.enemigos:
		enemigo.velocidad = 5.0
	x.arrancar()
	x.combate.monedas = 0
	x.jugador.extra_monedas = 0.0
	x.combate.duelo_entre(x.guerrero, x.enemigos[0]).poner_recompensa.call(10.0, 0.0, 15.0)
	x.enemigos[0].enemigo.vida = 1.0
	x.combate.duelo_entre(x.guerrero, x.enemigos[0]).dano_extra_al_enemigo(50.0, false, Idioma.igual("·"))
	x.esperar(0.05)
	_igual(x.combate.monedas, 15, "muerto por daño extra, paga (15, sin oro extra)")
	# El combate se acaba (perdido) con un enemigo aturdido y con 悬赏 que sigue en pie: se le quitan.
	x.combate.duelo_entre(x.guerrero, x.enemigos[1]).poner_recompensa.call(10.0, 0.5, 15.0)
	x.enemigos[1].aturdir(3.0)
	x.jugador.vida = 0.0
	x.esperar(0.05)
	_cierto(x.combate.fase == CombateATB.Fase.TERMINADO and not x.enemigos[1].enemigo.tiene_recompensa()
			and x.enemigos[1].segundos_aturdida == 0.0 and x.combate.monedas == 15, "al acabar el combate, sin 悬赏 ni aturdimiento (y sin pagar)")

	# Con líder, el oro extra es el suyo (no el del primero), también si ha caído; y en una derrota, nada.
	var l := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(1, 2)] as Array[Vector2i], Vector2i(0, 2), false, [Vector2i(0, 3)] as Array[Vector2i])
	l.enemigos[0].velocidad = 5.0
	l.combate.elegir_lider(l.personajes[1])
	l.jugador.extra_monedas = 25.0
	l.personajes[1].jugador.extra_monedas = 50.0
	l.arrancar()
	_igual(l.combate.oro_extra_del_equipo(), 50.0, "con líder, el suyo")
	l.personajes[1].jugador.vida = 0.0
	l.esperar(0.05)
	_igual(l.combate.oro_extra_del_equipo(), 50.0, "aunque haya caído")
	l.combate.duelo_entre(l.guerrero, l.enemigos[0]).poner_recompensa.call(20.0, 0.0, 20.0)
	l.combate.monedas = 0
	l.enemigos[0].enemigo.vida = 0.0
	l.jugador.vida = 0.0
	l.esperar(0.05)
	_cierto(l.combate.fase == CombateATB.Fase.TERMINADO and not l.combate.victoria and l.combate.monedas == 0, "en una derrota no paga")


## Fase 10 (商人), lo compartido: las acciones que van a un compañero (el 技能1 del 商人) y acortar el enfriamiento de uno.
func _probar_companeros_del_mercader() -> void:
	_empezar("Tiempo real: acciones sobre un compañero (el 技能1 del 商人)")
	# El que cura, en (0, 2), alcance 10; compañeros en (0, 3) (al lado), (0, 5) (lejos) y (1, 1) (en diagonal: a 2, no llega).
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(6, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(0, 3), Vector2i(0, 5), Vector2i(1, 1)] as Array[Vector2i])
	b.enemigos[0].velocidad = 5.0
	var cura := GuerreroQueCura.new()
	b.guerrero.clase = cura
	# Su duelo propio ya existe (lo crea anadir_personaje()): con la clase nueva también.
	b.combate.duelo_propio(b.guerrero).clase = cura
	b.arrancar()
	var c := b.combate
	var cerca := b.personajes[1]
	var lejos := b.personajes[2]
	_cierto(c.necesita_companero(b.guerrero, Duelo.Accion.HABILIDAD_1) and not c.necesita_objetivo(b.guerrero, Duelo.Accion.HABILIDAD_1),
			"su habilidad 1 va a un compañero")
	_cierto(not c.necesita_companero(b.guerrero, Duelo.Accion.BASICO) and not c.necesita_companero(cerca, Duelo.Accion.HABILIDAD_1),
			"el básico no; la de un 战士, tampoco")
	var al_alcance: Array[Unidad] = [b.guerrero, cerca]
	_cierto(c.companeros_al_alcance(b.guerrero) == al_alcance, "él y el de al lado (el de lejos y el de la diagonal, no)")
	b.esperar(4.0)
	_cierto(not c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, cerca), "sin estar listo, no")
	b.esperar(1.0)
	cerca.jugador.vida = 50.0
	cerca.enfriamiento = 4.0
	_cierto(not c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, null), "sin compañero, no")
	_cierto(not c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, b.enemigos[0]), "a un enemigo, no")
	_cierto(not c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, lejos), "fuera de su alcance, no")
	cura.bloquear_cura = true
	_cierto(not c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, cerca), "si su clase no la deja usar, no")
	cura.bloquear_cura = false
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, cerca), "al de al lado, sí")
	_igual(cerca.jugador.vida, 60.0, "le cura")
	_igual(cerca.enfriamiento, 2.0, "y le quita la mitad de lo que le quedaba (4 → 2 s)")
	_igual(b.guerrero.enfriamiento, 5.0, "él empieza su enfriamiento entero")
	# A sí mismo: el % es del enfriamiento que empieza al acabar la acción (5 → 2,5 s).
	b.esperar(5.0)
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, b.guerrero), "a sí mismo")
	_igual(b.guerrero.enfriamiento, 2.5, "su enfriamiento, la mitad: 5 → 2,5")
	# A uno que ya está listo, el % no hace nada.
	b.esperar(2.5)
	_cierto(c.puede_actuar(cerca), "el de al lado, listo")
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, cerca) and cerca.enfriamiento == 0.0, "listo, sigue listo")
	_cierto(not c.duelo_propio(cerca).acortar_enfriamiento.call(50.0, false), "y acortarlo no le quita nada (false)")
	# Un caído no se puede elegir.
	cerca.jugador.vida = 0.0
	b.esperar(0.05)
	var solo_el: Array[Unidad] = [b.guerrero]
	_cierto(c.companeros_al_alcance(b.guerrero) == solo_el, "un caído, no")


## Fase 10: el 商人 en (0, 2) y un slime a dos casillas, en (2, 2) (le llega: alcance 20), tan lento que no actúa (100 s), ya
## listo (velocidad 90: enfriamiento de 5 / 0,9 s, a los 5,6 s). Con `companeros`, otros personajes (de `clases_companeros`; si
## no, 战士) y, con `lider` ≥ 0, ese de líder con el efecto desbloqueado. Con `otros_slimes`, más slimes en esas casillas. Sin
## pasivas desbloqueadas ni el 进阶 comprado. Con 45 de ataque, 85 de precisión, 5 de crítico y 150 de daño crítico, un golpe de
## un X % le hace al slime (defensa 50) 45 × X % × 0,75, y × 1,5 si es crítico.
func _banco_mercader(companeros: Array[Vector2i] = [], clases_companeros: Array[String] = [], lider: int = -1,
		otros_slimes: Array[Vector2i] = []) -> BancoATB:
	var habilidades: Array = [HABILIDADES_BASICAS]
	var esquinas: Array[Vector2i] = [Vector2i(2, 2)]
	for esquina in otros_slimes:
		habilidades.append(HABILIDADES_BASICAS)
		esquinas.append(esquina)
	var b := BancoATB.new(habilidades, esquinas, Vector2i(0, 2), false, companeros, Jugador.CLASE_MERCADER, clases_companeros)
	for enemigo in b.enemigos:
		enemigo.velocidad = 5.0
	if lider >= 0:
		b.combate.elegir_lider(b.personajes[lider])
		b.personajes[lider].jugador.efecto_de_lider_desbloqueado = true
	b.arrancar()
	b.esperar(5.6)
	b.leer(Idioma.ES)
	b.leer_depuracion(Idioma.ES)
	return b


## Fase 10: el 商人: el Registro, el básico a distancia, lo que se ofrece según la energía y el 砸钱 (golpe que aturde).
func _probar_mercader() -> void:
	_empezar("商人: el Registro, el básico a distancia, lo que se ofrece y 砸钱 (golpe que aturde)")
	_igual(Registro.clases().find(Jugador.CLASE_MERCADER), 9, "posición 9 del Registro")
	_cierto(Registro.crear_clase(Jugador.CLASE_MERCADER) is Mercader, "su clase")
	# Slimes: A en (2, 2) (a 2 en línea), B en (1, 3) (en diagonal: a 2) y C en (3, 2) (a 3: no le llega).
	var b := _banco_mercader([], [], -1, [Vector2i(1, 3), Vector2i(3, 2)])
	var c := b.combate
	var a := b.enemigos[0]
	var d := b.enemigos[1]
	var lejos := b.enemigos[2]
	var al_alcance: Array[Unidad] = [a, d]
	_cierto(c.objetivos_al_alcance(b.guerrero) == al_alcance, "a dos casillas en línea y en diagonal, sí; a tres, no")
	_cierto(not c.necesita_objetivo(b.guerrero, Duelo.Accion.HABILIDAD_1) and c.necesita_companero(b.guerrero, Duelo.Accion.HABILIDAD_1),
			"la habilidad 1 va a un compañero")
	_cierto(c.necesita_objetivo(b.guerrero, Duelo.Accion.HABILIDAD_2) and c.necesita_objetivo(b.guerrero, Duelo.Accion.DEFINITIVA),
			"la 2 y la definitiva, a un enemigo")
	var ofrecidas := func(energia: float) -> Array[bool]:
		b.jugador.energia = energia
		var cuales: Array[bool] = []
		for accion: int in Duelo.Accion.values():
			cuales.append(c.accion_disponible(b.guerrero, accion))
		return cuales
	_igual(ofrecidas.call(0.0), [true, false, false, false] as Array[bool], "sin energía, solo el básico")
	_igual(ofrecidas.call(24.0), [true, false, false, false] as Array[bool], "con 24, tampoco la 1")
	_igual(ofrecidas.call(25.0), [true, true, false, false] as Array[bool], "con 25, la 1")
	_igual(ofrecidas.call(30.0), [true, true, true, false] as Array[bool], "con 30, también la 2")
	_igual(ofrecidas.call(100.0), [true, true, true, true] as Array[bool], "con 100, también la definitiva")
	_cierto(not c.ordenar(b.guerrero, Duelo.Accion.BASICO, lejos), "al de tres casillas, no")
	# Básico: 45 × 40 % × 0,75 = 13,5 y 15 de energía; si falla, nada.
	b.jugador.energia = 0.0
	b.azar.guion([1], [99.0])
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.BASICO, d), "pega en diagonal")
	_igual(d.enemigo.vida, 200.0 - 13.5, "básico: 45 × 40 % × 0,75")
	_igual(b.jugador.energia, 15.0, "y 15 de energía")
	b.esperar(5.6)
	b.azar.guion([100], [])
	c.ordenar(b.guerrero, Duelo.Accion.BASICO, a)
	_cierto(a.enemigo.vida == 200.0 and b.jugador.energia == 15.0, "si falla, ni daño ni energía")
	# 砸钱: 45 × 50 % × 0,75 = 16,875; acierta: gasta los 30 y aturde 1 s (nivel 0).
	b.esperar(5.6)
	b.leer(Idioma.ZH)
	b.jugador.energia = 30.0
	b.azar.guion([1], [99.0])
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_2, a), "砸钱")
	_igual(a.enemigo.vida, 200.0 - 16.875, "45 × 50 % × 0,75")
	_igual([b.jugador.energia, a.segundos_aturdida], [0.0, 1.0], "gasta los 30 y lo aturde 1 s")
	var lineas := b.leer(Idioma.ZH)
	_igual([lineas[0], lineas[-1]], ["你使用了【砸钱】！", ">> 史莱姆被砸晕了，1秒内无法行动！"], "sus líneas")
	# Si falla: ni gasta ni aturde.
	b.esperar(5.6)
	b.jugador.energia = 30.0
	b.azar.guion([100], [])
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_2, d), "falla: gasta la acción")
	_cierto(b.jugador.energia == 30.0 and d.segundos_aturdida == 0.0 and not b.combate.puede_actuar(b.guerrero),
			"ni la energía ni aturde (la acción, sí)")
	# Nivel 5, crítico: 45 × 100 % × 0,75 × 1,5 = 50,625, y 2 s; aunque su escudo pare el golpe entero, aturde.
	b.esperar(5.6)
	b.jugador.poner_nivel(Jugador.Ranura.HABILIDAD_2, 5)
	b.jugador.energia = 30.0
	var antes := a.enemigo.vida
	b.azar.guion([1], [0.0])
	c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_2, a)
	_igual(antes - a.enemigo.vida, 50.625, "nivel 5, crítico: 45 × 100 % × 0,75 × 1,5")
	_igual(a.segundos_aturdida, 2.0, "y 2 s")
	b.esperar(5.6)
	b.jugador.energia = 30.0
	d.enemigo.escudo = 500.0
	b.azar.guion([1], [99.0])
	c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_2, d)
	_cierto(d.enemigo.vida == 200.0 - 13.5 and d.enemigo.escudo < 500.0 and d.segundos_aturdida == 2.0, "con el escudo, aturde igual")
	# Si ya estaba aturdido más tiempo, se queda el más largo y no sale su línea.
	b.esperar(5.6)
	d.aturdir(5.0)
	b.leer(Idioma.ZH)
	b.jugador.energia = 30.0
	b.azar.guion([1], [99.0])
	c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_2, d)
	_cierto(d.segundos_aturdida == 5.0 and not b.leer(Idioma.ZH).any(func(linea: String) -> bool: return linea.contains("被砸晕了")),
			"ya aturdido 5 s: se queda en 5 y sin su línea")
	_cierto(b.sin_tiradas_pendientes(), "商人: las tiradas justas")


## Fase 10: el 商人: 人身保险 (cura a un compañero a su alcance o a sí mismo) y 快速理赔 (le quita parte del enfriamiento).
func _probar_mercader_curar() -> void:
	_empezar("商人: 人身保险 (curar a un compañero o a sí mismo) y 快速理赔")
	# El 战士, al lado (0, 3); el 狂战士, en (1, 2) (al lado); otro 战士, en (0, 5) (a 3: no le llega).
	var b := _banco_mercader([Vector2i(0, 3), Vector2i(1, 2), Vector2i(0, 5)],
			[Jugador.CLASE_GUERRERO, Jugador.CLASE_BERSERKER, Jugador.CLASE_GUERRERO])
	var c := b.combate
	var guerrero := b.personajes[1]
	var berserker := b.personajes[2]
	var lejos := b.personajes[3]
	var al_alcance: Array[Unidad] = [b.guerrero, guerrero, berserker]
	_cierto(c.companeros_al_alcance(b.guerrero) == al_alcance, "él y los de al lado")
	var odio_antes := c.odio_de(b.guerrero, b.enemigos[0])
	b.jugador.energia = 25.0
	guerrero.jugador.vida = 50.0
	guerrero.enfriamiento = 4.0
	_cierto(not c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, lejos), "al de lejos, no")
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, guerrero), "al de al lado, sí")
	_igual(guerrero.jugador.vida, 73.0, "15 + 10 % de 80 = 23")
	_igual(b.jugador.energia, 0.0, "gasta los 25")
	_igual(guerrero.enfriamiento, 4.0, "sin la pasiva 1, su enfriamiento no cambia")
	_igual(c.odio_de(b.guerrero, b.enemigos[0]), odio_antes, "no es un golpe: el odio no sube")
	_igual(b.leer(Idioma.ZH), ["你对战士使用了【人身保险】！"] as Array[String], "su línea")
	_igual(b.leer_depuracion(Idioma.ZH), [">> 人身保险：战士恢复了23点生命值！"] as Array[String], "lo curado, en depuración")
	_cierto(b.sin_tiradas_pendientes(), "no tira dados")
	# Sin pasar de su vida máxima.
	b.esperar(5.6)
	b.jugador.energia = 25.0
	guerrero.jugador.vida = guerrero.jugador.vida_maxima() - 5.0
	c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, guerrero)
	_igual(guerrero.jugador.vida, guerrero.jugador.vida_maxima(), "le cura lo que le falta, 5")
	_igual(b.leer_depuracion(Idioma.ES), [">> Seguro de Vida: ¡Guerrero recupera 5 de vida!"] as Array[String], "en español")
	# El bono de curación del que la recibe (la pasiva 2 del 狂战士 a nivel 5: +25 %): 23 × 1,25.
	b.esperar(5.6)
	berserker.jugador.pasiva_2_desbloqueada = true
	berserker.jugador.poner_nivel(Jugador.Ranura.PASIVA_2, 5)
	berserker.jugador.vida = 100.0
	b.jugador.energia = 25.0
	c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, berserker)
	_igual(berserker.jugador.vida, 100.0 + 23.0 * 1.25, "con el bono de curación del 狂战士")
	# Nivel 5 (40 + 20 % de 80 = 56) y la pasiva 1 a nivel 5 (50 %): 4 → 2 s.
	b.esperar(5.6)
	b.leer_depuracion(Idioma.ZH)
	for ranura: int in [Jugador.Ranura.HABILIDAD_1, Jugador.Ranura.PASIVA_1]:
		b.jugador.poner_nivel(ranura, 5)
	b.jugador.pasiva_1_desbloqueada = true
	b.jugador.energia = 25.0
	guerrero.jugador.vida = 10.0
	guerrero.enfriamiento = 4.0
	c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, guerrero)
	_igual(guerrero.jugador.vida, 66.0, "nivel 5: 40 + 20 % de 80")
	_igual(guerrero.enfriamiento, 2.0, "快速理赔 a nivel 5: le quita la mitad (4 → 2 s)")
	_igual(b.leer_depuracion(Idioma.ZH), [">> 人身保险：战士恢复了56点生命值！", ">> 快速理赔：战士的冷却减少了50%。"] as Array[String],
			"en depuración")
	# A sí mismo, con la pasiva 1 a nivel 2 (31,25 %): el enfriamiento que empieza, 5 / 0,9 × 0,6875.
	b.esperar(5.6)
	b.leer(Idioma.ES)
	b.jugador.poner_nivel(Jugador.Ranura.PASIVA_1, 2)
	b.jugador.vida = 30.0
	b.jugador.energia = 25.0
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, b.guerrero), "a sí mismo")
	_igual(b.jugador.vida, 80.0, "le cura lo que le falta (30 + 56 → 80)")
	_igual(b.guerrero.enfriamiento, 5.0 / 0.9 * 0.6875, "y su enfriamiento: 31,25 % menos")
	_igual(b.leer(Idioma.ES), ["¡Usas【Seguro de Vida】contigo!"] as Array[String], "su línea")
	# A uno listo, el 快速理赔 no le quita nada: sin su línea.
	b.esperar(5.6)
	b.leer_depuracion(Idioma.ZH)
	b.jugador.energia = 25.0
	guerrero.jugador.vida = guerrero.jugador.vida_maxima()
	c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, guerrero)
	_igual(b.leer_depuracion(Idioma.ZH), [">> 人身保险：战士恢复了0点生命值！"] as Array[String], "a uno listo, sin la línea del 快速理赔")
	# Sin energía, no.
	b.esperar(5.6)
	b.jugador.energia = 24.0
	_cierto(not c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_1, guerrero) and c.puede_actuar(b.guerrero), "con 24, no (y no gasta nada)")


## Fase 10: el 商人: 悬赏令 (el 悬赏), 赏金猎人 (aturde con cada daño) y el oro que paga al caer.
func _probar_mercader_recompensa() -> void:
	_empezar("商人: 悬赏令, 赏金猎人 y el oro del 悬赏")
	# Slimes: A en (2, 2) y B en (1, 3).
	var b := _banco_mercader([], [], -1, [Vector2i(1, 3)])
	var c := b.combate
	var a := b.enemigos[0]
	var d := b.enemigos[1]
	c.monedas = 0
	var odio_antes := c.odio_de(b.guerrero, a)
	b.jugador.energia = 100.0
	_cierto(c.ordenar(b.guerrero, Duelo.Accion.DEFINITIVA, a), "悬赏令")
	_cierto(a.enemigo.recompensa_de == b.jugador, "el 悬赏 es suyo")
	_igual([a.enemigo.recompensa_dano_de_mas, a.enemigo.recompensa_aturdimiento, a.enemigo.recompensa_oro], [10.0, 0.0, 10.0],
			"nivel 0: +10 %, 10 de oro; sin la pasiva 2, sin aturdir")
	_igual(b.jugador.energia, 0.0, "gasta la energía llena")
	_cierto(b.sin_tiradas_pendientes() and c.odio_de(b.guerrero, a) == odio_antes, "no tira dados ni es un golpe (el odio no sube)")
	_igual(b.leer(Idioma.ZH), ["你使用了【悬赏令】！", ">> 悬赏史莱姆：受到的伤害+10%，倒下时赏金10G！"] as Array[String], "sus líneas")
	# En otro, con la pasiva 2 a nivel 1 (0,1 s por daño): se lo quita al de antes.
	b.esperar(5.6)
	b.jugador.pasiva_2_desbloqueada = true
	b.jugador.poner_nivel(Jugador.Ranura.PASIVA_2, 1)
	b.jugador.energia = 100.0
	c.ordenar(b.guerrero, Duelo.Accion.DEFINITIVA, d)
	_cierto(not a.enemigo.tiene_recompensa() and d.enemigo.recompensa_de == b.jugador, "pasa al nuevo")
	_igual(d.enemigo.recompensa_aturdimiento, 0.1, "con la pasiva 2: 0,1 s")
	_igual(b.leer(Idioma.ES), ["¡Usas【Se Busca】!", ">> Se retira la recompensa de antes.",
			">> ¡Se busca a Slime: recibe +10% de daño y, si cae, paga 10 G!"] as Array[String], "en español")
	# Cada golpe que le da lo aturde 0,1 s y le hace un 10 % más: 13,5 × 1,1.
	b.esperar(5.6)
	b.azar.guion([1], [99.0])
	c.ordenar(b.guerrero, Duelo.Accion.BASICO, d)
	_igual(d.enemigo.vida, 200.0 - 13.5 * 1.1, "básico: 13,5 × 1,1")
	_igual(d.segundos_aturdida, 0.1, "y lo aturde 0,1 s")
	_igual(Idioma.unir(c.textos_estado_enemigo(d), " | ")[Idioma.ZH], "悬赏:受到的伤害+10% | 眩晕(还剩0.1秒)", "su estado")
	# 砸钱 al del 悬赏: el 被动2 (0,1 s) y el suyo (1 s) en el mismo golpe: se queda el más largo.
	b.esperar(5.6)
	b.jugador.energia = 30.0
	b.azar.guion([1], [99.0])
	c.ordenar(b.guerrero, Duelo.Accion.HABILIDAD_2, d)
	_igual(d.segundos_aturdida, 1.0, "砸钱 al del 悬赏: se queda el más largo (1 s)")
	# Al caer paga a la bolsa: sin líder, con el oro extra del primero (el 商人, 25 %): 10 × 1,25 = 12,5 → 12.
	b.esperar(5.6)
	d.enemigo.vida = 1.0
	b.leer(Idioma.ZH)
	b.azar.guion([1], [99.0])
	c.ordenar(b.guerrero, Duelo.Accion.BASICO, d)
	_igual(c.monedas, 12, "12,5 → 12")
	_igual(b.leer(Idioma.ZH).slice(-2), [">> 悬赏完成！", ">> 获得了12枚金币！（当前持有金币: 12G）"] as Array[String], "sus líneas")
	# En el mismo, lo vuelve a poner (gasta igual).
	b.esperar(5.6)
	b.jugador.energia = 100.0
	c.ordenar(b.guerrero, Duelo.Accion.DEFINITIVA, a)
	b.esperar(5.6)
	b.jugador.energia = 100.0
	c.ordenar(b.guerrero, Duelo.Accion.DEFINITIVA, a)
	_cierto(a.enemigo.recompensa_de == b.jugador and b.jugador.energia == 0.0, "en el mismo: sigue con él y gasta")
	_cierto(not b.leer(Idioma.ZH).has(">> 之前的悬赏撤销了。"), "sin decir que quita otro")
	_cierto(b.sin_tiradas_pendientes(), "悬赏: las tiradas justas")


## Fase 10: el 商人: el 进阶被动 (5 de energía cada 3 s de juego desde que empieza la batalla, si está comprado).
func _probar_mercader_avanzada() -> void:
	_empezar("商人: el 进阶被动 (energía cada 3 s, si está comprado)")
	var b := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(2, 2)] as Array[Vector2i], Vector2i(0, 2), false, [] as Array[Vector2i],
			Jugador.CLASE_MERCADER)
	b.enemigos[0].velocidad = 5.0
	b.jugador.pasiva_avanzada_comprada = true
	b.arrancar()
	b.esperar(2.95)
	_igual(b.jugador.energia, 0.0, "a los 2,95 s, nada")
	b.esperar(0.05)
	_igual(b.jugador.energia, 5.0, "a los 3 s, 5")
	b.guerrero.aturdir(3.0)
	b.esperar(3.0)
	_igual(b.jugador.energia, 10.0, "a los 6 s, otros 5 (también aturdido)")
	b.jugador.energia = 100.0
	b.esperar(3.0)
	_igual(b.jugador.energia, 100.0, "llena, no pasa de 100")
	_igual(b.leer_depuracion(Idioma.ZH), [] as Array[String], "sin avisos")
	# Sin comprar, nada.
	var sin := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(2, 2)] as Array[Vector2i], Vector2i(0, 2), false, [] as Array[Vector2i],
			Jugador.CLASE_MERCADER)
	sin.enemigos[0].velocidad = 5.0
	sin.arrancar()
	sin.esperar(6.0)
	_igual(sin.jugador.energia, 0.0, "sin comprar, nada")
	# Caído, no cuenta (otro 商人 en pie para que siga el combate).
	var caido := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(2, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(0, 4)] as Array[Vector2i], Jugador.CLASE_MERCADER)
	caido.enemigos[0].velocidad = 5.0
	caido.jugador.pasiva_avanzada_comprada = true
	caido.arrancar()
	caido.jugador.vida = 0.0
	caido.esperar(3.0)
	_igual(caido.jugador.energia, 0.0, "caído, no le da energía")


## Fase 10: el efecto de líder del 商人 (revivir pagando de la bolsa del equipo durante 3 s tras caer un compañero).
func _probar_mercader_revivir() -> void:
	_empezar("商人: efecto de líder (revivir pagando)")
	# El 商人 de líder en (0, 2); el 战士 en (0, 3) y el 拳脚武师 en (0, 1).
	var b := _banco_mercader([Vector2i(0, 3), Vector2i(0, 1)], [Jugador.CLASE_GUERRERO, Jugador.CLASE_ARTISTA_MARCIAL], 0)
	var c := b.combate
	var guerrero := b.personajes[1]
	var artista := b.personajes[2]
	c.monedas = 300
	# Cae el 战士: 3 s para pagar 50 (ninguna caída de antes).
	guerrero.jugador.energia = 40.0
	guerrero.clase.limpiar_estado()
	(guerrero.clase as Guerrero).capas = 2
	guerrero.jugador.vida = 0.0
	b.esperar(0.05)
	var caidas := c.revivibles()
	_igual(caidas.size(), 1, "al caer el 战士, se le puede revivir")
	if caidas.size() == 1:
		_cierto(caidas[0].personaje == guerrero and caidas[0].precio == 50, "por 50 G (ninguna caída de antes)")
		_igual(caidas[0].segundos, 3.0, "durante 3 s")
	_cierto(not b.quienes().is_empty() and b.quienes().back() == 0, "la del líder")
	_igual(b.leer(Idioma.ZH).slice(-2), ["你倒下了……", ">> 队长效果：3秒内花50G可以复活战士。"] as Array[String], "sus líneas")
	b.esperar(1.0)
	_cierto(c.revivir(guerrero), "se paga")
	var al_volver: Array = []
	for aviso: Array in b.vidas:
		if aviso[0] == guerrero and aviso[1] > 0.0:
			al_volver = aviso
	_cierto(not al_volver.is_empty() and al_volver[2] and al_volver[3] == 5.0,
			"cuando avisa de su vida, ya está en el campo y con el enfriamiento entero")
	_igual(c.monedas, 250, "300 − 50")
	_cierto(b.eventos.has("monedas 250"), "avisa de la bolsa")
	_cierto(guerrero.viva() and guerrero.esquina == Vector2i(0, 3), "vuelve a su casilla")
	_igual(guerrero.jugador.vida, guerrero.jugador.vida_maxima() * 0.5, "con la mitad de su vida")
	_igual(guerrero.jugador.energia, 40.0, "con la energía que tenía")
	_igual(guerrero.enfriamiento, 5.0, "con el enfriamiento entero")
	_igual((guerrero.clase as Guerrero).capas, 0, "con su estado limpio")
	_cierto(c.revivibles().is_empty(), "ya no se le puede revivir")
	_igual(b.leer(Idioma.ES), [">> Efecto de líder: ¡pagas 50 G y Guerrero revive! (Monedas: 250G)"] as Array[String], "su línea")
	_cierto(b.eventos.has("revive 战士"), "avisa de que vuelve")
	# Vuelve a caer: 75 (una caída de antes); a la tercera, ya no (como mucho dos veces cada uno).
	guerrero.jugador.vida = 0.0
	b.esperar(0.05)
	_igual(c.revivibles()[0].precio if not c.revivibles().is_empty() else -1, 75, "la segunda vez, 50 + 25")
	_cierto(c.revivir(guerrero) and c.monedas == 175, "250 − 75")
	guerrero.jugador.vida = 0.0
	b.esperar(0.05)
	_cierto(c.revivibles().is_empty(), "a la tercera, no: dos veces como mucho")
	# El 拳脚武师 a mitad de combo: cae con 2 capas; 3 caídas de antes: 125. Sin oro bastante, no; a los 3 s se acaba.
	var marcial := artista.clase as ArtistaMarcial
	marcial.capas_combo = 2
	marcial.segundos_combo = 1.5
	artista.jugador.vida = 0.0
	b.esperar(0.05)
	_igual(c.revivibles()[0].precio if not c.revivibles().is_empty() else -1, 125, "3 caídas de antes: 50 + 75")
	c.monedas = 124
	_cierto(not c.revivir(artista) and c.monedas == 124 and c.revivibles().is_empty(), "sin oro bastante, no se ofrece ni se paga")
	c.monedas = 300
	b.esperar(1.0)
	_igual(c.revivibles().size(), 1, "si llega oro antes de los 3 s, sí se ofrece")
	_cierto(c.revivir(artista), "y se paga")
	_cierto(not marcial.en_combo() and c.ritmo_del_tiempo() == 1.0, "vuelve sin el combo y el tiempo, a su ritmo")
	artista.jugador.vida = 0.0
	b.esperar(0.05)
	b.esperar(2.95)
	_igual(c.revivibles().size(), 1, "a los 2,95 s, aún se puede")
	b.esperar(0.05)
	_cierto(c.revivibles().is_empty() and not c.revivir(artista), "a los 3 s, ya no")

	# Su casilla, ocupada: a la libre más cercana (a igualdad, la de más a la izquierda y luego la de más arriba).
	var o := _banco_mercader([Vector2i(0, 3)], [Jugador.CLASE_GUERRERO], 0)
	o.combate.monedas = 100
	var tapado := o.personajes[1]
	tapado.jugador.vida = 0.0
	o.esperar(0.05)
	o.combate.mover_unidad(o.guerrero, Vector2i(0, 3))
	_cierto(o.combate.revivir(tapado) and tapado.esquina == Vector2i(0, 2), "su casilla, ocupada: a la libre de al lado")
	# Si cae el líder, se acaban; sin el efecto desbloqueado, no hay; el líder no se revive a sí mismo; dos a la vez, el primero
	# del equipo cuenta antes.
	var l := _banco_mercader([Vector2i(0, 3), Vector2i(0, 4)], [Jugador.CLASE_GUERRERO, Jugador.CLASE_GUERRERO], 0)
	l.combate.monedas = 300
	l.personajes[1].jugador.vida = 0.0
	l.personajes[2].jugador.vida = 0.0
	l.esperar(0.05)
	var precios: Array[int] = []
	for caida in l.combate.revivibles():
		precios.append(caida.precio)
	_igual(precios, [50, 75] as Array[int], "dos a la vez: 50 el primero del equipo y 75 el segundo")
	l.jugador.vida = 0.0
	l.esperar(0.05)
	_cierto(l.combate.fase == CombateATB.Fase.TERMINADO and not l.combate.victoria, "caen todos: se pierde en el acto")
	var s := _banco_mercader([Vector2i(0, 3), Vector2i(0, 4)], [Jugador.CLASE_GUERRERO, Jugador.CLASE_GUERRERO], 0)
	s.combate.monedas = 300
	s.jugador.vida = 0.0
	s.esperar(0.05)
	_cierto(s.combate.revivibles().is_empty(), "el líder no se revive a sí mismo")
	s.personajes[1].jugador.vida = 0.0
	s.esperar(0.05)
	_cierto(s.combate.revivibles().is_empty(), "con el líder caído, a nadie")
	var v := _banco_mercader([Vector2i(0, 3), Vector2i(0, 4)], [Jugador.CLASE_GUERRERO, Jugador.CLASE_GUERRERO], 0)
	v.combate.monedas = 300
	v.personajes[1].jugador.vida = 0.0
	v.esperar(0.05)
	v.jugador.vida = 0.0
	v.esperar(0.05)
	_cierto(v.combate.revivibles().is_empty() and not v.combate.revivir(v.personajes[1]), "si cae el líder, se acaba")
	var sin := _banco_mercader([Vector2i(0, 3), Vector2i(0, 4)], [Jugador.CLASE_GUERRERO, Jugador.CLASE_GUERRERO], 0)
	sin.jugador.efecto_de_lider_desbloqueado = false
	sin.combate.monedas = 300
	sin.personajes[1].jugador.vida = 0.0
	sin.esperar(0.05)
	_cierto(sin.combate.revivibles().is_empty(), "sin el efecto desbloqueado, nada")
	var otro := _banco_mercader([Vector2i(0, 3), Vector2i(0, 4)], [Jugador.CLASE_GUERRERO, Jugador.CLASE_GUERRERO], 1)
	otro.combate.monedas = 300
	otro.personajes[2].jugador.vida = 0.0
	otro.esperar(0.05)
	_cierto(otro.combate.revivibles().is_empty(), "con otro líder (un 战士), nada")
	# Sin oro bastante al caer: ni se ofrece ni se avisa.
	var pobre := _banco_mercader([Vector2i(0, 3)], [Jugador.CLASE_GUERRERO], 0)
	pobre.combate.monedas = 10
	pobre.personajes[1].jugador.vida = 0.0
	pobre.esperar(0.05)
	_cierto(pobre.combate.revivibles().is_empty() and not pobre.leer(Idioma.ZH).any(func(linea: String) -> bool: return linea.contains("可以复活")),
			"sin oro bastante al caer: ni se ofrece ni se avisa")
	# Cae en el mismo paso en que se gana: no se ofrece (no se avisa).
	var gana := _banco_mercader([Vector2i(0, 3)], [Jugador.CLASE_GUERRERO], 0)
	gana.combate.monedas = 100
	gana.personajes[1].jugador.vida = 0.0
	gana.enemigos[0].enemigo.vida = 0.0
	gana.esperar(0.05)
	_cierto(gana.combate.victoria and not gana.leer(Idioma.ZH).any(func(linea: String) -> bool: return linea.contains("可以复活")),
			"cae en el paso en que se gana: no se ofrece")
	# El líder (el 商人, segundo del equipo) y un compañero caen en el mismo paso: no se apunta nada.
	var juntos := BancoATB.new([HABILIDADES_BASICAS], [Vector2i(2, 2)] as Array[Vector2i], Vector2i(0, 2), false,
			[Vector2i(0, 3), Vector2i(0, 4)] as Array[Vector2i], Jugador.CLASE_GUERRERO, [Jugador.CLASE_MERCADER, Jugador.CLASE_GUERRERO])
	juntos.enemigos[0].velocidad = 5.0
	juntos.combate.elegir_lider(juntos.personajes[1])
	juntos.personajes[1].jugador.efecto_de_lider_desbloqueado = true
	juntos.arrancar()
	juntos.combate.monedas = 300
	juntos.guerrero.jugador.vida = 0.0
	juntos.personajes[1].jugador.vida = 0.0
	juntos.esperar(0.05)
	_cierto(juntos.combate.revivibles().is_empty(), "el líder y uno de antes en el equipo, en el mismo paso: nada")
	# Revivido: el odio vuelve a empezar; no gasta la acción del líder; el precio, fijado al caer; el 重装骑士 vuelve en 防御形态 y el
	# gagagugu a mitad de definitiva, con el tiempo a su ritmo.
	var m := _banco_mercader([Vector2i(0, 3), Vector2i(2, 3), Vector2i(1, 2)],
			[Jugador.CLASE_CABALLERO, Jugador.CLASE_GAGAGUGU, Jugador.CLASE_GUERRERO], 0)
	m.combate.monedas = 500
	var caballero := m.personajes[1]
	var gaga := m.personajes[2]
	m.azar.guion([1], [99.0])
	m.combate.ordenar(m.personajes[3], Duelo.Accion.BASICO, m.enemigos[0])
	var odio_con_golpe := m.combate.odio_de(m.personajes[3], m.enemigos[0])
	m.azar.guion([1], [99.0])
	m.combate.ordenar(m.guerrero, Duelo.Accion.BASICO, m.enemigos[0])
	var enfriamiento_lider := m.guerrero.enfriamiento
	(caballero.clase as CaballeroAcorazado).forma_actual = CaballeroAcorazado.FORMA_ATAQUE
	caballero.jugador.vida = 0.0
	m.esperar(0.05)
	m.personajes[3].jugador.vida = 0.0
	m.esperar(0.05)
	var precios_m: Array[int] = []
	for caida in m.combate.revivibles():
		precios_m.append(caida.precio)
	_igual(precios_m, [50, 75] as Array[int], "cada uno con su precio fijado al caer (el primero, 50, aunque cayera otro después)")
	_cierto(m.combate.revivir(caballero) and m.combate.monedas == 450, "el primero, por 50")
	_igual((caballero.clase as CaballeroAcorazado).forma_actual, CaballeroAcorazado.FORMA_DEFENSA, "el 重装骑士 vuelve en 防御形态")
	_cierto(m.combate.revivir(m.personajes[3]), "el otro, por 75")
	_cierto(m.combate.odio_de(m.personajes[3], m.enemigos[0]) < odio_con_golpe, "su odio vuelve a empezar (sin los golpes de antes)")
	_igual(m.guerrero.enfriamiento, enfriamiento_lider - 0.1, "pagar no gasta la acción del líder (su enfriamiento sigue igual)")
	var definitiva := gaga.clase as Gagagugu
	gaga.jugador.energia = 100.0
	m.esperar(1.0)
	m.azar.guion([1], [99.0])
	_cierto(m.combate.ordenar(gaga, Duelo.Accion.DEFINITIVA, m.enemigos[0]) and definitiva.definitiva_en_curso()
			and m.combate.ritmo_del_tiempo() < 1.0, "el gagagugu empieza su definitiva (el tiempo, lento)")
	gaga.jugador.vida = 0.0
	m.esperar(0.05)
	_cierto(m.combate.revivir(gaga) and gaga.viva() and not definitiva.definitiva_en_curso() and m.combate.ritmo_del_tiempo() == 1.0,
			"el gagagugu, revivido a mitad de definitiva: sin ella y el tiempo a su ritmo")
	# Si el combate se acaba (aquí, ganado) con alguno por revivir, ya no se puede.
	var fin := _banco_mercader([Vector2i(0, 3)], [Jugador.CLASE_GUERRERO], 0)
	fin.combate.monedas = 100
	fin.personajes[1].jugador.vida = 0.0
	fin.esperar(0.05)
	fin.enemigos[0].enemigo.vida = 0.0
	fin.esperar(0.05)
	_cierto(fin.combate.fase == CombateATB.Fase.TERMINADO and fin.combate.victoria and fin.combate.revivibles().is_empty()
			and not fin.combate.revivir(fin.personajes[1]), "al acabar el combate, ya no se puede revivir a nadie")


## Fase 10: combates enteros con el 商人 en equipos de 2–4 (clases al azar entre las diez): sin estados imposibles, y sale
## todo lo suyo (las dos habilidades, la definitiva y el oro, el aturdimiento, la curación, revivir); «misma semilla, mismo
## combate» con aturdimientos y una revivida.
func _probar_combates_atb_con_el_mercader() -> void:
	_empezar("Tiempo real: combates enteros con el 商人 en el equipo")
	var capitulos: Array = Datos.lista(Datos.S_CAPITULOS, "章节列表")
	var tipos: Array[int] = [Encuentros.Tipo.NORMAL, Encuentros.Tipo.ELITE, Encuentros.Tipo.JEFE, Encuentros.Tipo.JEFE_IMPROVISADO]
	var multiplicadores: Array = Datos.lista_atb(Datos.A_TIEMPO, "时间倍率")
	# Las diez del juego (no Registro.clases(): en la pasada entera ya tiene también la clase de prueba de los mods).
	var clases: Array[String] = [Jugador.CLASE_GUERRERO, Jugador.CLASE_TANQUE, Jugador.CLASE_ASESINO, Jugador.CLASE_ESCUDERO_ESPINAS,
			Jugador.CLASE_BLINDADO, Jugador.CLASE_BERSERKER, Jugador.CLASE_CABALLERO, Jugador.CLASE_GAGAGUGU, Jugador.CLASE_ARTISTA_MARCIAL,
			Jugador.CLASE_MERCADER]
	var cuentas := {"combates": 0, "victorias": 0, "derrotas": 0, "mensajes": 0, "huecos": 0, "ordenes": 0, "de_lider": 0,
			"con_aturdidos": 0, "con_recompensa": 0, "revividos": 0}
	var problemas: Array[String] = []
	var marcas := {
		"人身保险": "使用了【人身保险】！",
		"人身保险 a sí mismo": "你对自己使用了【人身保险】！",
		"砸钱": "你使用了【砸钱】！",
		"aturde": "被砸晕了",
		"悬赏令": "你使用了【悬赏令】！",
		"pasa a otro": ">> 之前的悬赏撤销了。",
		"悬赏完成": ">> 悬赏完成！",
		"se puede revivir": "秒内花",
		"revive": "复活了！",
	}
	var marcas_de_depuracion := {"curado": ">> 人身保险：", "快速理赔": "的冷却减少了", "赏金猎人": "眩晕了"}
	var vistas := {}
	var azar_de_clases := Azar.new(151)
	for i in 480:
		var todo_visto := marcas.keys().all(func(nombre: String) -> bool: return vistas.has(nombre)) \
				and marcas_de_depuracion.keys().all(func(nombre: String) -> bool: return vistas.has(nombre))
		if i >= 120 and todo_visto:
			break
		var semilla := 9000 + i
		var equipo := 2 + i % 3
		var de_este: Array[String] = []
		for j in equipo:
			de_este.append(clases[azar_de_clases.entero(0, clases.size() - 1)])
		de_este[azar_de_clases.entero(0, equipo - 1)] = Jugador.CLASE_MERCADER
		var registro := _combate_atb_simulado(semilla, capitulos[i % capitulos.size()], tipos[i % tipos.size()],
				float(multiplicadores[i % multiplicadores.size()]), 0.5, equipo, de_este)
		cuentas["combates"] += 1
		cuentas["mensajes"] += registro["mensajes"].size()
		cuentas["ordenes"] += registro["ordenes"]
		cuentas["revividos"] += registro["revividos"]
		if registro["lider_activo"] == Jugador.CLASE_MERCADER:
			cuentas["de_lider"] += 1
		if registro["aturdido_mas"] > 0.0:
			cuentas["con_aturdidos"] += 1
		if registro["con_recompensa"]:
			cuentas["con_recompensa"] += 1
		for texto: Dictionary in registro["mensajes"] + registro["depuraciones"]:
			for codigo in Idioma.CODIGOS:
				if not texto.has(codigo) or (texto[codigo] as String).is_empty() or (texto[codigo] as String).contains("{"):
					cuentas["huecos"] += 1
		for texto: Dictionary in registro["mensajes"]:
			for nombre: String in marcas:
				if (texto[Idioma.ZH] as String).contains(marcas[nombre]):
					vistas[nombre] = vistas.get(nombre, 0) + 1
		for texto: Dictionary in registro["depuraciones"]:
			for nombre: String in marcas_de_depuracion:
				if (texto[Idioma.ZH] as String).contains(marcas_de_depuracion[nombre]):
					vistas[nombre] = vistas.get(nombre, 0) + 1
		problemas.append_array(registro["problemas"])
		cuentas["victorias" if registro["victoria"] else "derrotas"] += 1
	_igual(problemas, [] as Array[String], "%d combates con el 商人: terminan, sin estados imposibles" % cuentas["combates"])
	_cierto(cuentas["victorias"] > 0 and cuentas["derrotas"] > 0, "hubo victorias y derrotas (%d / %d)" % [cuentas["victorias"], cuentas["derrotas"]])
	_igual(cuentas["huecos"], 0, "ningún mensaje con huecos o sin algún idioma (de %d)" % cuentas["mensajes"])
	for nombre: String in marcas:
		_cierto(vistas.get(nombre, 0) > 0, "sale «%s»" % nombre)
	for nombre: String in marcas_de_depuracion:
		_cierto(vistas.get(nombre, 0) > 0, "sale «%s» (depuración)" % nombre)
	_cierto(cuentas["de_lider"] > 0 and cuentas["revividos"] > 0, "de líder con su efecto (%d) y reviviendo (%d)" % [
			cuentas["de_lider"], cuentas["revividos"]])
	_cierto(cuentas["con_aturdidos"] > 0 and cuentas["con_recompensa"] > 0, "con enemigos aturdidos (%d) y con 悬赏 (%d)" % [
			cuentas["con_aturdidos"], cuentas["con_recompensa"]])
	print("    %s; %s" % [cuentas, vistas])

	# Misma semilla, mismo combate, con aturdimientos y una revivida: ×1 en pasos de 1/60 s y ×3 en pasos de 1 s.
	var equipo_fijo: Array[String] = [Jugador.CLASE_MERCADER, Jugador.CLASE_GUERRERO, Jugador.CLASE_ASESINO]
	var elegida := -1
	for semilla in range(9600, 9700):
		var prueba := _combate_atb_simulado(semilla, "第二章", Encuentros.Tipo.JEFE, 1.0, 0.5, 3, equipo_fijo)
		if prueba["revividos"] > 0 and prueba["aturdido_mas"] > 0.0:
			elegida = semilla
			break
	_cierto(elegida >= 0, "hay una semilla con aturdimientos y una revivida (la %d)" % elegida)
	if elegida < 0:
		return
	var lento := _combate_atb_simulado(elegida, "第二章", Encuentros.Tipo.JEFE, 1.0, 1.0 / 60.0, 3, equipo_fijo)
	var rapido := _combate_atb_simulado(elegida, "第二章", Encuentros.Tipo.JEFE, 3.0, 1.0, 3, equipo_fijo)
	_igual(rapido["mensajes"], lento["mensajes"], "misma semilla, mismo combate (×1 en pasos de 1/60 s y ×3 en pasos de 1 s)")
	_igual([rapido["tiempo"], rapido["monedas"]], [lento["tiempo"], lento["monedas"]], "y acaba en el mismo segundo, con la misma bolsa")

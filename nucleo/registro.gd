extends Node
## Autoload «Registro»: el contenido del juego se da de alta aquí por su nombre original, en vez de
## estar en listas cerradas dentro del código del combate. Hoy son las clases del jugador y las
## habilidades de los enemigos. Así, en el futuro, un mod podrá añadir una clase o una habilidad
## llamando a registrar_clase() / registrar_habilidad_enemigo() sin tocar el núcleo; sus números irán
## en los datos (Datos), con las mismas claves que los del juego.
##
## El contenido del juego base se da de alta al arrancar (_registrar_contenido_base()).

## nombre original de la clase → Callable() -> ClaseJugador
var _clases: Dictionary = {}
## nombre original de la habilidad → {ejecutar, con_multiplicador, con_coste, da_energia}
var _habilidades_enemigo: Dictionary = {}


func _init() -> void:
	_registrar_contenido_base()


# ---------------------------------------------------------------------------------------------
# Clases del jugador
# ---------------------------------------------------------------------------------------------

## Da de alta una clase: `crear` es una función sin argumentos que devuelve su ClaseJugador nueva
## (el estado de combate de un personaje: capas, escudos preparados…). Sus números van en Datos
## (datos_juego.json: 职业初始数值, 等级表_X…; datos_atb.json: 角色).
func registrar_clase(nombre_zh: String, crear: Callable) -> void:
	_clases[nombre_zh] = crear


func tiene_clase(nombre_zh: String) -> bool:
	return _clases.has(nombre_zh)


## Las clases dadas de alta, en el orden en que se dieron.
func clases() -> Array[String]:
	var nombres: Array[String] = []
	nombres.assign(_clases.keys())
	return nombres


## La ClaseJugador nueva de una clase. Si no está dada de alta, avisa y devuelve una clase sin nada
## especial (sin habilidades), para que el combate pueda seguir.
func crear_clase(nombre_zh: String) -> ClaseJugador:
	var crear: Variant = _clases.get(nombre_zh)
	if crear == null:
		push_error("Registro: la clase «%s» no está dada de alta; se usa una clase sin habilidades" % nombre_zh)
		return ClaseJugador.new()
	return (crear as Callable).call()


# ---------------------------------------------------------------------------------------------
# Habilidades de los enemigos
# ---------------------------------------------------------------------------------------------

## Da de alta una habilidad de enemigo.
##   · `ejecutar`: lo que hace, func(duelo: Duelo, habilidad: String, golpe: float) -> void, donde
##     `golpe` es su daño según el ataque del enemigo (0 si no tiene multiplicador). Antes de
##     llamarla, HabilidadesEnemigo.ejecutar() ya ha anunciado la habilidad.
##   · Qué números suyos hay en la sección 敌人技能 de los datos: `con_multiplicador` →
##     敌人_<nombre>倍率 (% del ataque), `con_coste` → 敌人_<nombre>消耗能量, `da_energia` →
##     敌人_<nombre>获得能量 (al acertar). Las de la casilla de la definitiva piden además la
##     energía llena. La casilla y los pesos del sorteo van en las listas 敌人技能列表,
##     敌人技能所在格 y 敌人技能概率 de los datos.
func registrar_habilidad_enemigo(nombre_zh: String, ejecutar: Callable, con_multiplicador: bool,
		con_coste: bool, da_energia: bool) -> void:
	_habilidades_enemigo[nombre_zh] = {
		"ejecutar": ejecutar,
		"con_multiplicador": con_multiplicador,
		"con_coste": con_coste,
		"da_energia": da_energia,
	}


func tiene_habilidad_enemigo(nombre_zh: String) -> bool:
	return _habilidades_enemigo.has(nombre_zh)


## Las habilidades de enemigo dadas de alta, en el orden en que se dieron.
func habilidades_enemigo() -> Array[String]:
	var nombres: Array[String] = []
	nombres.assign(_habilidades_enemigo.keys())
	return nombres


## Lo que se dio de alta de una habilidad (ver registrar_habilidad_enemigo()); {} si no está.
func habilidad_enemigo(nombre_zh: String) -> Dictionary:
	return _habilidades_enemigo.get(nombre_zh, {})


# ---------------------------------------------------------------------------------------------
# El juego base
# ---------------------------------------------------------------------------------------------

## Las clases ya portadas y las 13 habilidades enemigas del original. Un mod haría lo mismo con las
## suyas.
func _registrar_contenido_base() -> void:
	registrar_clase(Jugador.CLASE_GUERRERO, func() -> ClaseJugador: return Guerrero.new())
	registrar_clase(Jugador.CLASE_TANQUE, func() -> ClaseJugador: return Tanque.new())
	registrar_clase(Jugador.CLASE_ASESINO, func() -> ClaseJugador: return Asesino.new())
	registrar_clase(Jugador.CLASE_ESCUDERO_ESPINAS, func() -> ClaseJugador: return EscuderoDeEspinas.new())
	registrar_clase(Jugador.CLASE_BLINDADO, func() -> ClaseJugador: return BlindadoDeVanguardia.new())
	registrar_clase(Jugador.CLASE_BERSERKER, func() -> ClaseJugador: return Berserker.new())
	registrar_clase(Jugador.CLASE_CABALLERO, func() -> ClaseJugador: return CaballeroAcorazado.new())
	registrar_clase(Jugador.CLASE_GAGAGUGU, func() -> ClaseJugador: return Gagagugu.new())
	registrar_clase(Jugador.CLASE_ARTISTA_MARCIAL, func() -> ClaseJugador: return ArtistaMarcial.new())
	registrar_clase(Jugador.CLASE_MERCADER, func() -> ClaseJugador: return Mercader.new())
	HabilidadesEnemigo.registrar_las_del_juego(self)

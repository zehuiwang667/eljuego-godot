extends Node
## Autoload «Datos»: lee una sola vez los JSON de res://datos y da acceso a sus tablas.
##
## Los tres JSON del original son la fuente de verdad (salen de eljuego.py con extraer_datos.py /
## extraer_textos.py) y conservan las claves en chino del original. Aquí no se copia ningún número:
## quien necesita un valor lo pide por sección y clave, así que regenerar los JSON basta para
## rebalancear el juego.
##
## datos_atb.json guarda lo nuevo del combate en tiempo real (números y textos que no están en
## eljuego.py, cada número con su referencia en «出处»). Se lee con las funciones *_atb().

const RUTA_JUEGO := "res://datos/datos_juego.json"
const RUTA_DESCRIPCIONES := "res://datos/descripciones_habilidades.json"
const RUTA_TEXTOS := "res://datos/textos.json"
const RUTA_ATB := "res://datos/datos_atb.json"

# Secciones de datos_juego.json (son los títulos de sección de eljuego.py).
const S_GENERAL := "颜色（新加）"  ## Colores, nombres, variables del jugador y tablas de niveles.
const S_IDIOMA := "语言（新加）"
const S_STATS_INICIALES := "职业初始数值"
const S_CLASES := "转职"  ## Constantes propias de cada clase y de los cambios de clase.
const S_HABILIDADES_ENEMIGO := "敌人技能（新加）"
const S_IA := "敌人智能"
const S_RUTAS := "路线和结局（第四步）"  ## Rutas, finales y el jefe final.
const S_EVENTOS := "关卡事件"
const S_CAPITULOS := "章节"

# Secciones de datos_atb.json.
const A_CAMPO := "战场"  ## La rejilla: columnas, filas, distancia por casilla, dónde sale cada bando.
const A_TIEMPO := "时间"  ## Enfriamiento, cuenta atrás, segundos por turno, 剧情杀, multiplicadores.
const A_PERSONAJES := "角色"  ## Velocidad, movimiento, alcance y odio de cada clase.
const A_ENEMIGOS := "敌人"  ## Velocidad, movimiento, alcance y casillas que ocupan los enemigos.
const A_ENCUENTROS := "遭遇"  ## Cuántos enemigos salen en cada tipo de combate.
const A_ODIO := "嘲讽"  ## Odio: subida por golpes, su bajada con el tiempo, distancia, tope y mínimo.
const A_EQUIPO := "队伍"  ## El equipo del jugador: cuántos personajes como mucho.
const A_LIDER := "队长效果"  ## Los números del efecto de líder de cada clase (una fila por clase).
const A_HABILIDADES := "技能"  ## Lo que duran en segundos y el área de las habilidades de cada clase (una fila por clase).
const A_EVOLUCION := "转职固定数值"  ## Vida, ataque y defensa base fijos que da el 转职 a una avanzada (una fila por clase).
## Lo que cambia de la fila de 职业初始数值 de una clase base (una fila por clase: el 商人 nuevo, la energía del básico).
const A_INICIALES := "初始数值改动"
## La tabla de niveles nueva de una clase (技能位置 y 等级表), en vez de la de datos_juego.json (el 商人 nuevo).
const A_NIVELES := "技能等级"
## Los nombres de las habilidades de una clase por ranura ("1"–"5"), en vez de los de 技能名字表 (el 商人 nuevo).
const A_NOMBRES_HABILIDADES := "技能名字"
## Nombres que el usuario cambió en lo que ve el jugador (虎杖悠仁 → gagagugu): por nombre del original, [zh, es, en]. Idioma
## los pone encima de 名字翻译表 y 中文显示名字表.
const A_NOMBRES := "名字"
const A_TEXTOS := "文本"  ## Textos nuevos {zh, es, en} (los lee Idioma junto con textos.json).

var juego: Dictionary = {}
var descripciones: Dictionary = {}
var textos: Array = []
var atb: Dictionary = {}


func _init() -> void:
	juego = _leer(RUTA_JUEGO, TYPE_DICTIONARY)
	descripciones = _leer(RUTA_DESCRIPCIONES, TYPE_DICTIONARY)
	textos = _leer(RUTA_TEXTOS, TYPE_ARRAY)
	atb = _leer(RUTA_ATB, TYPE_DICTIONARY)


## Valor crudo de datos_juego.json. Pedir algo que no existe es un error de programación:
## se avisa con push_error y se devuelve null.
func valor(seccion: String, clave: String) -> Variant:
	return _de(juego, "datos_juego.json", seccion, clave)


func num(seccion: String, clave: String) -> float:
	return _como_num(valor(seccion, clave), seccion, clave)


func entero(seccion: String, clave: String) -> int:
	return roundi(num(seccion, clave))


func booleano(seccion: String, clave: String) -> bool:
	var v: Variant = valor(seccion, clave)
	if v is bool:
		return v
	if v != null:
		push_error("Datos: «%s» / «%s» no es un booleano" % [seccion, clave])
	return false


func cadena(seccion: String, clave: String) -> String:
	var v: Variant = valor(seccion, clave)
	if v is String:
		return v
	if v != null:
		push_error("Datos: «%s» / «%s» no es un texto" % [seccion, clave])
	return ""


func lista(seccion: String, clave: String) -> Array:
	return _como_lista(valor(seccion, clave), seccion, clave)


func tabla(seccion: String, clave: String) -> Dictionary:
	return _como_tabla(valor(seccion, clave), seccion, clave)


## Valor crudo de datos_atb.json (secciones A_…). Como valor(): lo que falta es un error.
func valor_atb(seccion: String, clave: String) -> Variant:
	return _de(atb, "datos_atb.json", seccion, clave)


func num_atb(seccion: String, clave: String) -> float:
	return _como_num(valor_atb(seccion, clave), seccion, clave)


func entero_atb(seccion: String, clave: String) -> int:
	return roundi(num_atb(seccion, clave))


func lista_atb(seccion: String, clave: String) -> Array:
	return _como_lista(valor_atb(seccion, clave), seccion, clave)


func tabla_atb(seccion: String, clave: String) -> Dictionary:
	return _como_tabla(valor_atb(seccion, clave), seccion, clave)


## Si datos_atb.json tiene `clave` en `seccion` (para lo que puede no estar, como el tamaño de un
## enemigo que ocupa una sola casilla).
func hay_atb(seccion: String, clave: String) -> bool:
	var tabla_seccion: Variant = atb.get(seccion)
	return tabla_seccion is Dictionary and (tabla_seccion as Dictionary).has(clave)


## Los textos nuevos de datos_atb.json: entradas {zh, es, en} como las de textos.json.
func textos_atb() -> Array:
	var v: Variant = atb.get(A_TEXTOS, [])
	if v is Array:
		return v
	push_error("Datos: «%s» de datos_atb.json no es una lista" % A_TEXTOS)
	return []


func _de(fuente: Dictionary, archivo: String, seccion: String, clave: String) -> Variant:
	var tabla_seccion: Variant = fuente.get(seccion)
	if not (tabla_seccion is Dictionary) or not (tabla_seccion as Dictionary).has(clave):
		push_error("Datos: falta «%s» en la sección «%s» de %s" % [clave, seccion, archivo])
		return null
	return (tabla_seccion as Dictionary)[clave]


func _como_num(v: Variant, seccion: String, clave: String) -> float:
	if v is float or v is int:
		return float(v)
	if v != null:
		push_error("Datos: «%s» / «%s» no es un número" % [seccion, clave])
	return 0.0


func _como_lista(v: Variant, seccion: String, clave: String) -> Array:
	if v is Array:
		return v
	if v != null:
		push_error("Datos: «%s» / «%s» no es una lista" % [seccion, clave])
	return []


func _como_tabla(v: Variant, seccion: String, clave: String) -> Dictionary:
	if v is Dictionary:
		return v
	if v != null:
		push_error("Datos: «%s» / «%s» no es una tabla" % [seccion, clave])
	return {}


func _leer(ruta: String, tipo_esperado: int) -> Variant:
	var vacio: Variant = [] if tipo_esperado == TYPE_ARRAY else {}
	var archivo := FileAccess.open(ruta, FileAccess.READ)
	if archivo == null:
		push_error("Datos: no se puede abrir %s (%s)" % [ruta, error_string(FileAccess.get_open_error())])
		return vacio
	var json := JSON.new()
	if json.parse(archivo.get_as_text()) != OK:
		push_error("Datos: %s no es JSON válido (línea %d: %s)" % [ruta, json.get_error_line(), json.get_error_message()])
		return vacio
	if typeof(json.data) != tipo_esperado:
		push_error("Datos: %s no tiene la forma esperada" % ruta)
		return vacio
	return json.data

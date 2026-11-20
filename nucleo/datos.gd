extends Node
## Autoload «Datos»: lee una sola vez los JSON de res://datos y da acceso a sus tablas.
##
## Los JSON son la fuente de verdad (salen de eljuego.py con extraer_datos.py / extraer_textos.py)
## y conservan las claves en chino del original. Aquí no se copia ningún número: quien necesita un
## valor lo pide por sección y clave, así que regenerar los JSON basta para rebalancear el juego.

const RUTA_JUEGO := "res://datos/datos_juego.json"
const RUTA_DESCRIPCIONES := "res://datos/descripciones_habilidades.json"
const RUTA_TEXTOS := "res://datos/textos.json"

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

var juego: Dictionary = {}
var descripciones: Dictionary = {}
var textos: Array = []


func _init() -> void:
	juego = _leer(RUTA_JUEGO, TYPE_DICTIONARY)
	descripciones = _leer(RUTA_DESCRIPCIONES, TYPE_DICTIONARY)
	textos = _leer(RUTA_TEXTOS, TYPE_ARRAY)


## Valor crudo de datos_juego.json. Pedir algo que no existe es un error de programación:
## se avisa con push_error y se devuelve null.
func valor(seccion: String, clave: String) -> Variant:
	var tabla_seccion: Variant = juego.get(seccion)
	if not (tabla_seccion is Dictionary) or not (tabla_seccion as Dictionary).has(clave):
		push_error("Datos: falta «%s» en la sección «%s» de datos_juego.json" % [clave, seccion])
		return null
	return (tabla_seccion as Dictionary)[clave]


func num(seccion: String, clave: String) -> float:
	var v: Variant = valor(seccion, clave)
	if v is float or v is int:
		return float(v)
	if v != null:
		push_error("Datos: «%s» / «%s» no es un número" % [seccion, clave])
	return 0.0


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
	var v: Variant = valor(seccion, clave)
	if v is Array:
		return v
	if v != null:
		push_error("Datos: «%s» / «%s» no es una lista" % [seccion, clave])
	return []


func tabla(seccion: String, clave: String) -> Dictionary:
	var v: Variant = valor(seccion, clave)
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

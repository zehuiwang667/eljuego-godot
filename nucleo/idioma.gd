extends Node
## Autoload «Idioma»: idioma actual y todo lo que depende de él (textos, nombres, colores).
##
## TEXTOS. textos.json guarda cada texto del original en zh/es/en (y datos_atb.json, los nuevos del
## combate en tiempo real, con la misma forma); las partes variables van entre
## llaves con la expresión Python original, p. ej. "对{敌人名字}造成了{上色(round(扣生命值), '伤害')}点伤害！".
## La clave de un texto es su plantilla en chino. formatear() resuelve las llaves con un «entorno»
## (un diccionario que hace de variables locales de la función Python de la que sale el texto) y
## devuelve el texto en los TRES idiomas, {zh, es, en}: la lógica emite ese diccionario y la interfaz
## enseña el del idioma actual, así que cambiar de idioma no obliga a repetir nada.
##
## Qué puede haber en el entorno, por orden de búsqueda de cada (sub)expresión:
##   1. La expresión tal cual como clave: {"扣生命值": 12.5}, {"每层增益攻击力()": 6.0},
##      {"敌人_嗜血持续回合 - 1": 2}. El valor puede ser un número, un texto crudo, o un diccionario
##      {zh, es, en} (un texto ya formateado, que se inserta sin tocar).
##   2. Literales de Python: 'texto', 12, 1.5.
##   3. Llamadas: las funciones de presentación del original están aquí (上色, round, 名, 数值文字,
##      生命值文字, 生命值护盾文字, min, max); cualquier otra se busca en el entorno como Callable
##      con la firma func(argumentos: Array, codigo: String) -> Variant.
## Lo que no se puede resolver se deja como «{expresión}» y se avisa una vez.

signal idioma_cambiado(codigo: String)

const ZH := "zh"
const ES := "es"
const EN := "en"
const CODIGOS: Array[String] = [ZH, ES, EN]
## Cómo llama el original a cada idioma (variable 语言 y claves de descripciones_habilidades.json).
const NOMBRE_ORIGINAL: Dictionary = {ZH: "中文", ES: "西班牙语", EN: "英语"}

## Colores básicos de xterm (índices 0–15), para las entradas de 颜色表 que son un número ANSI.
const _XTERM_BASICOS: Array[String] = [
	"#000000", "#800000", "#008000", "#808000", "#000080", "#800080", "#008080", "#c0c0c0",
	"#808080", "#ff0000", "#00ff00", "#ffff00", "#0000ff", "#ff00ff", "#00ffff", "#ffffff",
]
const _XTERM_NIVELES: Array[int] = [0, 95, 135, 175, 215, 255]

var actual: String = ZH:
	set(codigo):
		if not CODIGOS.has(codigo):
			push_error("Idioma: código de idioma desconocido «%s»" % codigo)
			return
		if codigo == actual:
			return
		actual = codigo
		idioma_cambiado.emit(actual)

## Si es true, los números que el original colorea salen envueltos en BBCode ([color=#rrggbb])
## y los «[» del texto se escapan; pensado para RichTextLabel. Con false sale texto plano.
var marcar_colores: bool = true

## Claves pedidas que no están en textos.json y expresiones sin resolver (para las pruebas).
var claves_desconocidas: Array[String] = []
var expresiones_sin_resolver: Array[String] = []

var _preparado: bool = false
var _textos: Dictionary = {}  # plantilla zh -> entrada {zh, es, en, ...}
var _nombres: Dictionary = {}  # nombre zh -> fila [zh, es, en] de 名字翻译表
var _nombres_zh: Dictionary = {}  # 中文显示名字表: nombre zh -> nombre que se enseña en chino
var _colores: Dictionary = {}  # tipo de 颜色表 -> "#rrggbb"


## Un float de Python: al escribirlo conserva el «.0» (round(6.0, 1) se escribe "6.0").
class Decimal extends RefCounted:
	var valor: float

	func _init(valor_inicial: float) -> void:
		valor = valor_inicial


## Texto que ya está formateado (puede llevar marcas de color): no se vuelve a escapar.
class Marcado extends RefCounted:
	var texto: String

	func _init(texto_inicial: String) -> void:
		texto = texto_inicial


func _ready() -> void:
	_preparar()
	var original: String = Datos.cadena(Datos.S_IDIOMA, "语言")
	for codigo in CODIGOS:
		if NOMBRE_ORIGINAL[codigo] == original:
			actual = codigo


# ---------------------------------------------------------------------------------------------
# Nombres
# ---------------------------------------------------------------------------------------------

## 名(): traduce un nombre del juego (clase, habilidad, enemigo…) al idioma pedido (o al actual).
## Lo que no esté en 名字翻译表 se devuelve tal cual, como en el original.
func nombre(nombre_zh: String, codigo: String = "") -> String:
	_preparar()
	if codigo.is_empty():
		codigo = actual
	if codigo == ZH:
		return _nombres_zh.get(nombre_zh, nombre_zh)
	var fila: Variant = _nombres.get(nombre_zh)
	if fila == null:
		return nombre_zh
	return (fila as Array)[1] if codigo == ES else (fila as Array)[2]


## El nombre en los tres idiomas, listo para usar como texto ya formateado.
func nombre_tres(nombre_zh: String) -> Dictionary:
	var resultado := {}
	for codigo in CODIGOS:
		resultado[codigo] = _escapar(nombre(nombre_zh, codigo))
	return resultado


# ---------------------------------------------------------------------------------------------
# Textos
# ---------------------------------------------------------------------------------------------

## Resuelve el texto de clave `clave` (su plantilla en chino) en los tres idiomas.
func formatear(clave: String, entorno: Dictionary = {}) -> Dictionary:
	_preparar()
	var resultado := {}
	var entrada: Variant = _textos.get(clave)
	if entrada == null:
		if not claves_desconocidas.has(clave):
			claves_desconocidas.append(clave)
			push_error("Idioma: el texto «%s» no está en textos.json ni en datos_atb.json" % clave)
		for codigo in CODIGOS:
			resultado[codigo] = _escapar(clave)
		return resultado
	for codigo in CODIGOS:
		resultado[codigo] = _resolver((entrada as Dictionary)[codigo], entorno, codigo)
	return resultado


## Como formatear(), pero con las tres plantillas dadas en vez de una clave de textos.json: para lo
## que el original escribe a mano en cada idioma sin pasar por 文() (y por eso no está en el JSON).
func formatear_tres(zh: String, es: String, en: String, entorno: Dictionary = {}) -> Dictionary:
	_preparar()
	return {ZH: _resolver(zh, entorno, ZH), ES: _resolver(es, entorno, ES), EN: _resolver(en, entorno, EN)}


## Atajo: el texto ya en el idioma actual.
func t(clave: String, entorno: Dictionary = {}) -> String:
	return formatear(clave, entorno)[actual]


## Si `clave` es la plantilla en chino de algún texto de textos.json.
func existe(clave: String) -> bool:
	_preparar()
	return _textos.has(clave)


## De un texto {zh, es, en}, el del idioma actual.
func elegir(texto: Dictionary) -> String:
	return texto.get(actual, "")


## Texto que el original escribe a mano en cada idioma fuera de 文() (no está en textos.json).
func tres(zh: String, es: String, en: String) -> Dictionary:
	return {ZH: _escapar(zh), ES: _escapar(es), EN: _escapar(en)}


## El mismo texto en los tres idiomas (separadores, símbolos…).
func igual(texto: String) -> Dictionary:
	return tres(texto, texto, texto)


## Une varios textos {zh, es, en} con un separador, idioma por idioma.
func unir(textos: Array, separador: String = "") -> Dictionary:
	var resultado := {}
	for codigo in CODIGOS:
		var partes := PackedStringArray()
		for texto: Dictionary in textos:
			partes.append(texto.get(codigo, ""))
		resultado[codigo] = _escapar(separador).join(partes)
	return resultado


func esta_vacio(texto: Dictionary) -> bool:
	for codigo in CODIGOS:
		if not (texto.get(codigo, "") as String).is_empty():
			return false
	return true


## Descripción de una habilidad tal como viene en descripciones_habilidades.json.
## `posicion`: 0 básico, 1–2 habilidades, 3 definitiva, 4–5 pasivas, 6 pasiva (pre)avanzada.
func descripcion_habilidad(clase_zh: String, nivel: int, posicion: int) -> Dictionary:
	var de_la_clase: Dictionary = Datos.descripciones.get(clase_zh, {})
	var resultado := {}
	for codigo in CODIGOS:
		var texto := ""
		var niveles: Array = de_la_clase.get(NOMBRE_ORIGINAL[codigo], [])
		if nivel >= 0 and nivel < niveles.size():
			var del_nivel: Array = niveles[nivel]
			if posicion >= 0 and posicion < del_nivel.size():
				texto = del_nivel[posicion]
		resultado[codigo] = _escapar(texto)
	return resultado


# ---------------------------------------------------------------------------------------------
# Funciones de presentación del original (también útiles para la interfaz)
# ---------------------------------------------------------------------------------------------

## round(x) de Python: al entero más cercano; los «,5» exactos van al par.
static func redondear(x: float) -> int:
	var abajo := floorf(x)
	var resto := x - abajo
	if resto > 0.5:
		return int(abajo) + 1
	if resto < 0.5:
		return int(abajo)
	return int(abajo) if int(abajo) % 2 == 0 else int(abajo) + 1


## round(x, decimales) de Python (decimales ≥ 0). Python redondea el valor EXACTO del float: 13.65
## vale en realidad 13,6500000000000003…, así que round(13.65, 1) es 13.7, y 2.675 vale
## 2,67499999…, así que round(2.675, 2) es 2.67. Solo los empates de verdad (1.625) van al par.
## Multiplicar por 10^n sin más pierde esa diferencia; aquí se recupera con el error exacto del producto.
static func redondear_decimales(x: float, decimales: int) -> float:
	var factor := pow(10.0, decimales)
	var producto := x * factor
	if not is_finite(producto) or absf(producto) >= 4503599627370496.0:  # 2^52: ya no hay decimales
		return x
	var error := _error_del_producto(x, factor, producto)
	var abajo := floorf(producto)
	var resto := producto - abajo
	var redondeado := abajo
	if resto > 0.5 or (resto == 0.5 and error > 0.0):
		redondeado = abajo + 1.0
	elif resto == 0.5 and error == 0.0 and fmod(abajo, 2.0) != 0.0:
		redondeado = abajo + 1.0
	return redondeado / factor


## Lo que le falta a `producto` para ser exactamente a × b (producto de Dekker, sin pérdida).
static func _error_del_producto(a: float, b: float, producto: float) -> float:
	const PARTIDOR := 134217729.0  # 2^27 + 1
	var auxiliar := PARTIDOR * a
	var a_alta := auxiliar - (auxiliar - a)
	var a_baja := a - a_alta
	auxiliar = PARTIDOR * b
	var b_alta := auxiliar - (auxiliar - b)
	var b_baja := b - b_alta
	return ((a_alta * b_alta - producto) + a_alta * b_baja + a_baja * b_alta) + a_baja * b_baja


## 数值文字(): los enteros sin punto decimal (10.0 → "10"); el resto con dos decimales como mucho.
func texto_valor(x: float) -> String:
	if _es_entero(x):
		return str(int(x))
	return _escribir_decimal(redondear_decimales(x, 2))


## 生命值文字(): vida redondeada, pero mientras quede algo de vida se enseña 1 como mínimo.
func texto_vida(vida: float) -> String:
	if vida > 0.0:
		return str(maxi(1, redondear(vida)))
	return "0"


## 生命值护盾文字(): «vida/máximo», o «vida+escudo/máximo» si hay escudo. Devuelve texto formateado.
func texto_vida_y_escudo(vida: float, escudo: float, vida_max: float) -> String:
	var texto := _a_texto(_colorear(texto_vida(vida), "生命"))
	if escudo > 0.0:
		texto += "+" + _a_texto(_colorear(texto_vida(escudo), "护盾"))
	return texto + "/" + _a_texto(_colorear(redondear(vida_max), "生命"))


## Color «#rrggbb» de un tipo de 颜色表 ("伤害", "生命", "能量"…); "" si no tiene.
func color(tipo: String) -> String:
	_preparar()
	return _colores.get(tipo, "")


# ---------------------------------------------------------------------------------------------
# Interno: índices
# ---------------------------------------------------------------------------------------------

func _preparar() -> void:
	if _preparado:
		return
	_preparado = true
	# Los del original (textos.json) y los nuevos del combate en tiempo real (datos_atb.json).
	for fuente: Array in [Datos.textos, Datos.textos_atb()]:
		for entrada: Dictionary in fuente:
			var clave: String = entrada[ZH]
			if not _textos.has(clave):
				_textos[clave] = entrada
	for fila: Array in Datos.lista(Datos.S_GENERAL, "名字翻译表"):
		_nombres[fila[0]] = fila
	for par: Array in Datos.lista(Datos.S_GENERAL, "中文显示名字表"):
		_nombres_zh[par[0]] = par[1]
	# Los que cambió el usuario (名字 de datos_atb.json: gagagugu), encima de los del original.
	var cambiados: Variant = Datos.atb.get(Datos.A_NOMBRES, {})
	if cambiados is Dictionary:
		for original: String in cambiados:
			if original == "出处":
				continue
			var nuevos: Array = (cambiados as Dictionary)[original]
			_nombres[original] = [original, nuevos[1], nuevos[2]]
			_nombres_zh[original] = nuevos[0]
	var tabla_colores: Dictionary = Datos.tabla(Datos.S_GENERAL, "颜色表")
	for tipo: String in tabla_colores:
		var hex := _a_hex(tabla_colores[tipo])
		if not hex.is_empty():
			_colores[tipo] = hex


## Un color de 颜色表 es "#rrggbb" o un índice de la paleta ANSI de 256 colores.
static func _a_hex(valor_color: Variant) -> String:
	if valor_color is String:
		return valor_color if (valor_color as String).begins_with("#") else ""
	if not (valor_color is float or valor_color is int):
		return ""
	var indice := int(valor_color)
	if indice < 0 or indice > 255:
		return ""
	if indice < 16:
		return _XTERM_BASICOS[indice]
	if indice >= 232:
		var gris := 8 + 10 * (indice - 232)
		return "#%02x%02x%02x" % [gris, gris, gris]
	var cubo := indice - 16
	@warning_ignore("integer_division")
	var rojo := _XTERM_NIVELES[cubo / 36]
	@warning_ignore("integer_division")
	var verde := _XTERM_NIVELES[(cubo / 6) % 6]
	var azul := _XTERM_NIVELES[cubo % 6]
	return "#%02x%02x%02x" % [rojo, verde, azul]


# ---------------------------------------------------------------------------------------------
# Interno: plantillas
# ---------------------------------------------------------------------------------------------

func _resolver(plantilla: String, entorno: Dictionary, codigo: String) -> String:
	var salida := ""
	var posicion := 0
	while posicion < plantilla.length():
		var abre := plantilla.find("{", posicion)
		var cierra := -1 if abre == -1 else _pareja(plantilla, abre, "{", "}")
		if cierra == -1:
			salida += _escapar(plantilla.substr(posicion))
			break
		salida += _escapar(plantilla.substr(posicion, abre - posicion))
		var expresion := plantilla.substr(abre + 1, cierra - abre - 1)
		salida += _a_texto(_evaluar(expresion, entorno, codigo))
		posicion = cierra + 1
	return salida


func _evaluar(expresion: String, entorno: Dictionary, codigo: String) -> Variant:
	var e := expresion.strip_edges()
	if entorno.has(e) and not (entorno[e] is Callable):
		var valor: Variant = entorno[e]
		if valor is Dictionary and (valor as Dictionary).has(codigo):
			return Marcado.new((valor as Dictionary)[codigo])
		return valor
	if e.length() >= 2 and (e[0] == "'" or e[0] == "\"") and e[e.length() - 1] == e[0] and e.count(e[0]) == 2:
		return e.substr(1, e.length() - 2)
	if e.is_valid_int():
		return e.to_int()
	if e.is_valid_float():
		return e.to_float()
	var abre := e.find("(")
	if abre > 0 and _pareja(e, abre, "(", ")") == e.length() - 1 and _es_nombre(e.substr(0, abre)):
		var argumentos: Array = []
		for trozo in _separar_argumentos(e.substr(abre + 1, e.length() - abre - 2)):
			argumentos.append(_evaluar(trozo, entorno, codigo))
		var resultado: Variant = _llamar(e.substr(0, abre), argumentos, entorno, codigo)
		if resultado != null:
			return resultado
	if not expresiones_sin_resolver.has(e):
		expresiones_sin_resolver.append(e)
		push_warning("Idioma: no sé resolver «%s» (falta en el entorno del texto)" % e)
	return "{%s}" % e


## Devuelve null si la función no existe o los argumentos no encajan.
func _llamar(funcion: String, argumentos: Array, entorno: Dictionary, codigo: String) -> Variant:
	var cuantos := argumentos.size()
	match funcion:
		"上色":
			if cuantos == 2:
				return _colorear(argumentos[0], _texto_plano(argumentos[1]))
		"round":
			if cuantos == 1 and _es_numero(argumentos[0]):
				return redondear(_a_float(argumentos[0]))
			if cuantos == 2 and _es_numero(argumentos[0]) and _es_numero(argumentos[1]):
				return Decimal.new(redondear_decimales(_a_float(argumentos[0]), int(_a_float(argumentos[1]))))
		"名":
			if cuantos == 1:
				return nombre(_texto_plano(argumentos[0]), codigo)
		"数值文字":
			if cuantos == 1 and _es_numero(argumentos[0]):
				return texto_valor(_a_float(argumentos[0]))
		"生命值文字":
			if cuantos == 1 and _es_numero(argumentos[0]):
				return texto_vida(_a_float(argumentos[0]))
		"生命值护盾文字":
			if cuantos == 3 and _es_numero(argumentos[0]) and _es_numero(argumentos[1]) and _es_numero(argumentos[2]):
				return Marcado.new(texto_vida_y_escudo(_a_float(argumentos[0]), _a_float(argumentos[1]), _a_float(argumentos[2])))
		"min", "max":
			if cuantos >= 1 and argumentos.all(_es_numero):
				var elegido := _a_float(argumentos[0])
				for argumento: Variant in argumentos:
					var candidato := _a_float(argumento)
					elegido = minf(elegido, candidato) if funcion == "min" else maxf(elegido, candidato)
				return elegido
	if entorno.has(funcion) and entorno[funcion] is Callable:
		return (entorno[funcion] as Callable).call(argumentos, codigo)
	return null


## 上色(): colorea un número según su tipo (颜色表). Lo que no es un número, o un tipo sin color,
## se deja como está.
func _colorear(valor: Variant, tipo: String) -> Variant:
	if not marcar_colores or not _colores.has(tipo) or not _parece_numero(valor):
		return valor
	return Marcado.new("[color=%s]%s[/color]" % [_colores[tipo], _escapar(_texto_plano(valor))])


func _a_texto(valor: Variant) -> String:
	if valor is Marcado:
		return (valor as Marcado).texto
	return _escapar(_texto_plano(valor))


## Cómo escribiría Python el valor dentro de un f-string.
func _texto_plano(valor: Variant) -> String:
	if valor is Marcado:
		return (valor as Marcado).texto
	if valor is Decimal:
		return _escribir_decimal((valor as Decimal).valor)
	if valor is float:
		# Los números de los JSON llegan como float aunque en el original sean enteros (5 → 5.0):
		# un float sin decimales se escribe como entero.
		var numero: float = valor
		return str(int(numero)) if _es_entero(numero) else String.num(numero)
	return str(valor)


func _escapar(texto: String) -> String:
	return texto.replace("[", "[lb]") if marcar_colores else texto


static func _escribir_decimal(x: float) -> String:
	return "%d.0" % int(x) if _es_entero(x) else String.num(x)


static func _es_entero(x: float) -> bool:
	return x == floorf(x) and absf(x) < 1e15


static func _es_numero(valor: Variant) -> bool:
	return valor is int or valor is float or valor is Decimal


static func _a_float(valor: Variant) -> float:
	if valor is Decimal:
		return (valor as Decimal).valor
	return float(valor)


## 是数字(): números, y textos que son un número ("96", "+50", "-20").
static func _parece_numero(valor: Variant) -> bool:
	if _es_numero(valor):
		return true
	return valor is String and (valor as String).strip_edges().is_valid_float()


## Un nombre de función o variable: sin espacios, operadores ni signos de puntuación de código.
static func _es_nombre(texto: String) -> bool:
	if texto.is_empty():
		return false
	for caracter in texto:
		if " \t+-*/%,.:=<>!()[]{}'\"".contains(caracter):
			return false
	return true


## Posición del cierre que hace pareja con la apertura de `desde` (saltándose comillas); -1 si no hay.
static func _pareja(texto: String, desde: int, apertura: String, cierre: String) -> int:
	var nivel := 0
	var comilla := ""
	for i in range(desde, texto.length()):
		var caracter := texto[i]
		if not comilla.is_empty():
			if caracter == comilla:
				comilla = ""
		elif caracter == "'" or caracter == "\"":
			comilla = caracter
		elif caracter == apertura:
			nivel += 1
		elif caracter == cierre:
			nivel -= 1
			if nivel == 0:
				return i
	return -1


## Parte los argumentos de una llamada por las comas de primer nivel.
static func _separar_argumentos(texto: String) -> PackedStringArray:
	var partes := PackedStringArray()
	if texto.strip_edges().is_empty():
		return partes
	var nivel := 0
	var comilla := ""
	var inicio := 0
	for i in texto.length():
		var caracter := texto[i]
		if not comilla.is_empty():
			if caracter == comilla:
				comilla = ""
		elif caracter == "'" or caracter == "\"":
			comilla = caracter
		elif "([{".contains(caracter):
			nivel += 1
		elif ")]}".contains(caracter):
			nivel -= 1
		elif caracter == "," and nivel == 0:
			partes.append(texto.substr(inicio, i - inicio).strip_edges())
			inicio = i + 1
	partes.append(texto.substr(inicio).strip_edges())
	return partes

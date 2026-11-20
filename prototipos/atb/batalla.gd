extends RefCounted
## Simulación del prototipo ATB. No toca nodos: la pantalla la lee cada fotograma y le da órdenes.
## Reglas (boceto del usuario, 2026-11-15): cada unidad tiene su propio enfriamiento tras cada orden
## y nadie espera a nadie; para atacar hay que estar a distancia, y andar también es una orden.
## Los enemigos van a por quien más daño les ha hecho (odio); si nadie les ha pegado, al más cercano.
## PROTOTIPO DESECHABLE: no forma parte del port.

const Unidad := preload("res://unidad.gd")
const N := preload("res://numeros.gd")

signal mensaje(texto: String)
signal texto_flotante(posicion: Vector2, texto: String, color: Color)
signal terminada(victoria: bool)

const PIXELES_POR_PASO := 50.0  ## 1 格 = 1 cuadro del papel

## Números nuevos, que el juego no tiene: provisionales, se cambian en «设置».
const AJUSTES_INICIALES := {
	"tiempo": 1.0,  # 时间倍数 (más bajo = más fácil)
	"enfriamiento_jugador": 5.0,  # segundos; el ejemplo del usuario
	"enfriamiento_enemigo": 5.0,
	"enfriamiento_mover": 5.0,  # moverse «消耗回合» como cualquier acción
	"velocidad": 4.0,  # 格 por segundo
	"paso_max": 6.0,  # 格 por orden de mover
	"alcance": 1.5,  # 格, cuerpo a cuerpo
	"cuenta_atras": 3.0,  # segundos
	"guerreros": 2,
	"enemigos": 3,
	"piso": 0,
	"pociones": 3,
}

const COLOR_A_ENEMIGO := Color("c62828")
const COLOR_A_JUGADOR := Color("4a148c")
const COLOR_FALLO := Color("757575")
const COLOR_CURA := Color("2e7d32")
const COLOR_MEJORA := Color("1565c0")

var ajustes: Dictionary = AJUSTES_INICIALES.duplicate()
var unidades: Array[Unidad] = []
var campo := Rect2()
var pociones: int = 0  ## el背包 es de todo el equipo
var cuenta_atras: float = 0.0  ## segundos reales; mientras dura, el tiempo de juego no corre
var terminado := false
var victoria := false
var tiempo_de_juego := 0.0
var rng := RandomNumberGenerator.new()


func empezar(rect_campo: Rect2, semilla: int = -1) -> void:
	campo = rect_campo
	if semilla >= 0:
		rng.seed = semilla
	else:
		rng.randomize()
	unidades.clear()
	terminado = false
	victoria = false
	tiempo_de_juego = 0.0
	pociones = int(ajustes["pociones"])
	cuenta_atras = float(ajustes["cuenta_atras"])
	var cuantos_guerreros := int(ajustes["guerreros"])
	var cuantos_enemigos := int(ajustes["enemigos"])
	for i in cuantos_guerreros:
		var guerrero := _crear_guerrero(i + 1)
		guerrero.posicion = Vector2(campo.position.x + PIXELES_POR_PASO, _altura_en_fila(i, cuantos_guerreros))
		_anadir(guerrero)
	for i in cuantos_enemigos:
		var enemigo := _crear_enemigo(i, int(ajustes["piso"]))
		enemigo.posicion = Vector2(campo.end.x - PIXELES_POR_PASO, _altura_en_fila(i, cuantos_enemigos))
		_anadir(enemigo)


func _anadir(u: Unidad) -> void:
	u.id = unidades.size()
	u.destino = u.posicion
	unidades.append(u)


func _altura_en_fila(indice: int, total: int) -> float:
	return campo.position.y + campo.size.y * (indice + 1) / (total + 1)


func _crear_guerrero(numero: int) -> Unidad:
	var u := Unidad.new()
	u.bando = Unidad.Bando.JUGADOR
	u.nombre = "战士%d" % numero
	u.vida_max = N.GUERRERO_VIDA
	u.vida = u.vida_max
	u.ataque = N.GUERRERO_ATAQUE
	u.defensa = N.GUERRERO_DEFENSA
	u.precision = N.GUERRERO_PRECISION
	u.prob_critico = N.GUERRERO_PROB_CRITICO
	u.dano_critico = N.GUERRERO_DANO_CRITICO
	return u


## 刷新敌人(): mismos rangos y escalas por piso que el juego; solo usa su 普攻.
func _crear_enemigo(indice: int, piso: int) -> Unidad:
	var e := Unidad.new()
	e.bando = Unidad.Bando.ENEMIGO
	e.nombre = "敌" + "ABCDEFGH"[indice]
	var cuerpo := 1.0 + piso / 8.0
	var punteria := 1.0 + piso / 10.0
	e.vida_max = rng.randi_range(N.ENEMIGO_VIDA.x, N.ENEMIGO_VIDA.y) * cuerpo
	e.vida = e.vida_max
	e.ataque = rng.randi_range(N.ENEMIGO_ATAQUE.x, N.ENEMIGO_ATAQUE.y) * cuerpo
	e.defensa = rng.randi_range(N.ENEMIGO_DEFENSA.x, N.ENEMIGO_DEFENSA.y) * cuerpo
	e.precision = minf(rng.randi_range(N.ENEMIGO_PRECISION.x, N.ENEMIGO_PRECISION.y) * punteria, 100.0)
	e.prob_critico = rng.randi_range(N.ENEMIGO_PROB_CRITICO.x, N.ENEMIGO_PROB_CRITICO.y) * punteria
	e.dano_critico = rng.randi_range(N.ENEMIGO_DANO_CRITICO.x, N.ENEMIGO_DANO_CRITICO.y) * punteria
	return e


# ---------------------------------------------------------------------------------------------
# El paso del tiempo
# ---------------------------------------------------------------------------------------------

func avanzar(delta_real: float) -> void:
	if terminado:
		return
	if cuenta_atras > 0.0:
		cuenta_atras -= delta_real
		return
	var dt := delta_real * float(ajustes["tiempo"])
	tiempo_de_juego += dt
	for u in unidades:
		_avanzar_unidad(u, dt)
	_separar()
	for e in unidades:
		if not e.vivo() or e.es_jugador():
			continue
		var objetivo := _objetivo_de(e)
		e.objetivo_id = objetivo.id if objetivo != null else -1
		if e.listo() and objetivo != null:
			_decidir_enemigo(e, objetivo)
	_comprobar_fin()


func _avanzar_unidad(u: Unidad, dt: float) -> void:
	if not u.vivo():
		return
	if u.moviendose:
		var paso := float(ajustes["velocidad"]) * PIXELES_POR_PASO * dt
		var hacia := u.destino - u.posicion
		u.tiempo_para_llegar -= dt
		if hacia.length() <= paso:
			u.posicion = u.destino
			u.moviendose = false
		elif u.tiempo_para_llegar <= 0.0:
			u.moviendose = false
		else:
			u.posicion += hacia.normalized() * paso
	if u.estado == Unidad.Estado.ENFRIANDO:
		u.enfriamiento -= dt
		if u.enfriamiento <= 0.0:
			u.enfriamiento = 0.0
			u.estado = Unidad.Estado.LISTO


func _empezar_enfriamiento(u: Unidad, clave: String) -> void:
	u.enfriamiento_total = float(ajustes[clave])
	u.enfriamiento = u.enfriamiento_total
	u.estado = Unidad.Estado.ENFRIANDO if u.enfriamiento > 0.0 else Unidad.Estado.LISTO


func _enfriamiento_de_accion(u: Unidad) -> String:
	return "enfriamiento_jugador" if u.es_jugador() else "enfriamiento_enemigo"


## Que nadie se monte encima de nadie: se empujan un poco hasta tocarse sin solaparse.
func _separar() -> void:
	var minimo := Unidad.RADIO * 2.0
	for i in unidades.size():
		var a := unidades[i]
		if not a.vivo():
			continue
		for j in range(i + 1, unidades.size()):
			var b := unidades[j]
			if not b.vivo():
				continue
			var entre := b.posicion - a.posicion
			var distancia := entre.length()
			if distancia >= minimo:
				continue
			var direccion := entre / distancia if distancia > 0.001 else Vector2.RIGHT.rotated(rng.randf() * TAU)
			var empuje := direccion * (minimo - distancia) * 0.5
			a.posicion -= empuje
			b.posicion += empuje
	for u in unidades:
		u.posicion = _dentro_del_campo(u.posicion)


func _dentro_del_campo(punto: Vector2) -> Vector2:
	return Vector2(
		clampf(punto.x, campo.position.x + Unidad.RADIO, campo.end.x - Unidad.RADIO),
		clampf(punto.y, campo.position.y + Unidad.RADIO, campo.end.y - Unidad.RADIO))


func _comprobar_fin() -> void:
	var guerreros_vivos := 0
	var enemigos_vivos := 0
	for u in unidades:
		if u.vivo():
			if u.es_jugador():
				guerreros_vivos += 1
			else:
				enemigos_vivos += 1
	if guerreros_vivos > 0 and enemigos_vivos > 0:
		return
	terminado = true
	victoria = enemigos_vivos == 0
	mensaje.emit("胜利！" if victoria else "全军覆没……")
	terminada.emit(victoria)


# ---------------------------------------------------------------------------------------------
# Enemigos
# ---------------------------------------------------------------------------------------------

## El de más odio; si empatan (al principio, todos a 0), el más cercano.
func _objetivo_de(e: Unidad) -> Unidad:
	var mejor: Unidad = null
	var mejor_odio := -1.0
	var mejor_distancia := INF
	for u in unidades:
		if not u.vivo() or not u.es_jugador():
			continue
		var odio: float = e.odio.get(u.id, 0.0)
		var distancia := e.posicion.distance_to(u.posicion)
		if odio > mejor_odio + 0.001 or (absf(odio - mejor_odio) <= 0.001 and distancia < mejor_distancia):
			mejor = u
			mejor_odio = odio
			mejor_distancia = distancia
	return mejor


## Con el enfriamiento listo: si llega, 普攻; si no, anda hacia su objetivo (también es una orden).
func _decidir_enemigo(e: Unidad, objetivo: Unidad) -> void:
	if en_alcance(e, objetivo):
		e.moviendose = false
		_golpear(e, objetivo, N.ENEMIGO_BASICO_PCT, true, "普攻")
		_empezar_enfriamiento(e, _enfriamiento_de_accion(e))
		return
	_mover_hacia(e, punto_para_alcanzar(e, objetivo))


# ---------------------------------------------------------------------------------------------
# Órdenes del jugador. Devuelven "" si se hizo; si no, por qué no (para enseñarlo).
# ---------------------------------------------------------------------------------------------

func puede_actuar(u: Unidad) -> String:
	if terminado:
		return "战斗已经结束了"
	if cuenta_atras > 0.0:
		return "还在倒计时，先观察战场"
	if u == null or not u.vivo():
		return "这个角色倒下了"
	if not u.es_jugador():
		return "那是敌人"
	if not u.listo():
		return "%s 还在冷却（%.1f 秒）" % [u.nombre, u.enfriamiento]
	return ""


## 普攻: golpe que puede ser crítico; si acierta da energía.
func ordenar_basico(u: Unidad, objetivo: Unidad) -> String:
	var no := _comprobar_objetivo(u, objetivo)
	if no != "":
		return no
	u.moviendose = false
	var dano := _golpear(u, objetivo, N.BASICO_PCT, true, "普攻")
	if dano > 0.0:
		u.energia = minf(u.energia + N.GUERRERO_ENERGIA_POR_BASICO, N.ENERGIA_MAX)
	_empezar_enfriamiento(u, _enfriamiento_de_accion(u))
	return ""


## 技能1 自我鼓励: una capa más de【增益】; no falla ni gasta energía.
func ordenar_habilidad_1(u: Unidad) -> String:
	var no := puede_actuar(u)
	if no != "":
		return no
	if u.capas >= N.CAPAS_MAX:
		return "【增益】已经叠满 %d 层了" % N.CAPAS_MAX
	u.moviendose = false
	u.capas += 1
	mensaje.emit("%s【自我鼓励】→ 增益 %d/%d 层" % [u.nombre, u.capas, N.CAPAS_MAX])
	texto_flotante.emit(u.posicion, "增益 %d/%d" % [u.capas, N.CAPAS_MAX], COLOR_MEJORA)
	_empezar_enfriamiento(u, _enfriamiento_de_accion(u))
	return ""


## 技能2 自信一击: el % crece con las capas; si acierta las gasta. Sin capas no se puede (cambio del
## usuario del 2026-11-15; en el juego no avisa: aquí el botón ya sale apagado).
func ordenar_habilidad_2(u: Unidad, objetivo: Unidad) -> String:
	if u != null and u.capas == 0:
		return "没有【增益】，不能用【自信一击】"
	var no := _comprobar_objetivo(u, objetivo)
	if no != "":
		return no
	u.moviendose = false
	var capas_usadas := u.capas
	var dano := _golpear(u, objetivo, N.GOLPE_PCT + N.GOLPE_POR_CAPA_PCT * u.capas, false, "自信一击")
	if dano > 0.0:
		u.capas = 0
		mensaje.emit("  （消耗了 %d 层【增益】）" % capas_usadas)
	_empezar_enfriamiento(u, _enfriamiento_de_accion(u))
	return ""


## 大招 无畏: con la energía llena; cada capa da más ataque durante todo el combate. No falla.
func ordenar_definitiva(u: Unidad) -> String:
	var no := puede_actuar(u)
	if no != "":
		return no
	if u.energia < N.ENERGIA_MAX:
		return "能量不够（%d/%d），放不了【无畏】" % [roundi(u.energia), roundi(N.ENERGIA_MAX)]
	u.moviendose = false
	u.energia = 0.0
	u.bono_definitiva += N.DEFINITIVA_PUNTOS
	mensaje.emit("%s【无畏】→ 每层增益攻击 +%d（共 +%d）" % [
		u.nombre, roundi(N.DEFINITIVA_PUNTOS), roundi(u.bono_definitiva)])
	texto_flotante.emit(u.posicion, "无畏！", COLOR_MEJORA)
	_empezar_enfriamiento(u, _enfriamiento_de_accion(u))
	return ""


## Beber del背包: solo quien está listo, y cuenta como su acción.
func ordenar_pocion(u: Unidad) -> String:
	var no := puede_actuar(u)
	if no != "":
		return no
	if pociones <= 0:
		return "背包里没有药水了"
	if u.vida >= u.vida_max - 0.5:
		return "%s 的生命值是满的" % u.nombre
	u.moviendose = false
	var antes := u.vida
	u.vida = minf(u.vida + N.POCION_CURA, u.vida_max)
	pociones -= 1
	mensaje.emit("%s 喝药：生命 +%d（剩 %d 瓶）" % [u.nombre, roundi(u.vida - antes), pociones])
	texto_flotante.emit(u.posicion, "+%d" % roundi(u.vida - antes), COLOR_CURA)
	_empezar_enfriamiento(u, _enfriamiento_de_accion(u))
	return ""


## Andar hasta `punto` (como mucho paso_max 格). También es una orden: tiene su enfriamiento.
func ordenar_mover(u: Unidad, punto: Vector2) -> String:
	var no := puede_actuar(u)
	if no != "":
		return no
	var destino := destino_de_movimiento(u, punto)
	if u.posicion.distance_to(destino) < 4.0:
		return "已经在这里了"
	_mover_hacia(u, destino)
	return ""


func _mover_hacia(u: Unidad, punto: Vector2) -> void:
	var destino := destino_de_movimiento(u, punto)
	var velocidad := maxf(float(ajustes["velocidad"]) * PIXELES_POR_PASO, 1.0)
	u.destino = destino
	u.moviendose = true
	u.tiempo_para_llegar = u.posicion.distance_to(destino) / velocidad + 0.5
	_empezar_enfriamiento(u, "enfriamiento_mover")


func _comprobar_objetivo(u: Unidad, objetivo: Unidad) -> String:
	var no := puede_actuar(u)
	if no != "":
		return no
	if objetivo == null or not objetivo.vivo() or objetivo.es_jugador():
		return "要选一个活着的敌人"
	if not en_alcance(u, objetivo):
		return "%s 够不着 %s，先走过去（点地面）" % [u.nombre, objetivo.nombre]
	return ""


## 伤害计算公式(): acierto (entero 1–100 ≤ precisión) → crítico (real 0–100 < probabilidad) →
## defensa. Sin bonos ni escudos (no hay nada que los dé en el prototipo).
func _golpear(atacante: Unidad, objetivo: Unidad, porcentaje: float, puede_criticar: bool, accion: String) -> float:
	var dano := 0.0
	var critico := false
	if rng.randi_range(1, 100) <= atacante.precision:
		var factor := 1.0
		if puede_criticar and rng.randf_range(0.0, 100.0) < atacante.prob_critico:
			critico = true
			factor = atacante.dano_critico / 100.0
		var defensa := objetivo.defensa_en_combate()
		dano = atacante.ataque_en_combate() * porcentaje / 100.0 * factor \
				* (1.0 - defensa / (defensa + N.SUAVIZADO_DEFENSA))
	if dano <= 0.0:
		mensaje.emit("%s【%s】→ %s：落空" % [atacante.nombre, accion, objetivo.nombre])
		texto_flotante.emit(objetivo.posicion, "落空", COLOR_FALLO)
		return 0.0
	objetivo.vida = maxf(objetivo.vida - dano, 0.0)
	mensaje.emit("%s【%s】→ %s：%s%d 伤害" % [
		atacante.nombre, accion, objetivo.nombre, "暴击 " if critico else "", roundi(dano)])
	var color := COLOR_A_JUGADOR if objetivo.es_jugador() else COLOR_A_ENEMIGO
	texto_flotante.emit(objetivo.posicion, ("暴击 -%d" if critico else "-%d") % roundi(dano), color)
	if atacante.es_jugador():
		objetivo.odio[atacante.id] = float(objetivo.odio.get(atacante.id, 0.0)) + dano
	if objetivo.vida <= 0.0:
		objetivo.estado = Unidad.Estado.MUERTO
		objetivo.moviendose = false
		mensaje.emit("%s 倒下了" % objetivo.nombre)
	return dano


# ---------------------------------------------------------------------------------------------
# Consultas (para la pantalla y el piloto automático)
# ---------------------------------------------------------------------------------------------

func unidad(id: int) -> Unidad:
	if id < 0 or id >= unidades.size():
		return null
	return unidades[id]


func alcance_px() -> float:
	return float(ajustes["alcance"]) * PIXELES_POR_PASO


func paso_max_px() -> float:
	return float(ajustes["paso_max"]) * PIXELES_POR_PASO


func en_alcance(a: Unidad, b: Unidad) -> bool:
	return a.posicion.distance_to(b.posicion) <= alcance_px() + 0.5


## Adónde llegaría si le mandan andar hacia `punto`: como mucho paso_max 格 y sin salir del campo.
func destino_de_movimiento(u: Unidad, punto: Vector2) -> Vector2:
	var hacia := punto - u.posicion
	if hacia.length() > paso_max_px():
		hacia = hacia.normalized() * paso_max_px()
	return _dentro_del_campo(u.posicion + hacia)


## Un poco dentro de la distancia de ataque de `objetivo`, por el lado de `u`.
func punto_para_alcanzar(u: Unidad, objetivo: Unidad) -> Vector2:
	var hacia := objetivo.posicion - u.posicion
	var distancia := hacia.length()
	if distancia < 0.001:
		return u.posicion
	var recorrido := maxf(distancia - alcance_px() * 0.8, 1.0)
	return u.posicion + hacia / distancia * recorrido


func enemigo_mas_cercano(u: Unidad) -> Unidad:
	var mejor: Unidad = null
	var mejor_distancia := INF
	for e in unidades:
		if e.vivo() and not e.es_jugador():
			var distancia := u.posicion.distance_to(e.posicion)
			if distancia < mejor_distancia:
				mejor = e
				mejor_distancia = distancia
	return mejor

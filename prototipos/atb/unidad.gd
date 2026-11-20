extends RefCounted
## Una unidad del prototipo ATB: un guerrero del jugador o un enemigo.
## PROTOTIPO DESECHABLE: no forma parte del port.

const N := preload("res://numeros.gd")

enum Bando { JUGADOR, ENEMIGO }
enum Estado { LISTO, ENFRIANDO, MUERTO }

const RADIO := 18.0  ## px: para dibujar, separar unidades y acertar con el clic

var id: int = 0  ## posición en Batalla.unidades
var nombre: String = ""
var bando: Bando = Bando.JUGADOR

var vida_max: float = 0.0
var vida: float = 0.0
var ataque: float = 0.0
var defensa: float = 0.0
var precision: float = 0.0
var prob_critico: float = 0.0
var dano_critico: float = 0.0

## Solo guerreros (战士): energía, capas de【增益】y lo que suma la definitiva (增益大招加成).
var energia: float = 0.0
var capas: int = 0
var bono_definitiva: float = 0.0

## Tras cada orden, `enfriamiento` segundos de juego sin poder actuar.
var estado: Estado = Estado.LISTO
var enfriamiento: float = 0.0
var enfriamiento_total: float = 0.0

## Posición en el campo (px). Andar sigue mientras se enfría; si algo lo empuja y no llega a
## tiempo, se para donde esté.
var posicion: Vector2 = Vector2.ZERO
var destino: Vector2 = Vector2.ZERO
var moviendose: bool = false
var tiempo_para_llegar: float = 0.0

## Solo enemigos: odio (仇恨) por id de guerrero = daño que le ha hecho; y a quién va ahora.
var odio: Dictionary = {}
var objetivo_id: int = -1


func vivo() -> bool:
	return estado != Estado.MUERTO


func listo() -> bool:
	return estado == Estado.LISTO


func es_jugador() -> bool:
	return bando == Bando.JUGADOR


## 每层增益攻击力(): ataque × % de la habilidad 1 + puntos de la definitiva (pasivas sin desbloquear).
func ataque_por_capa() -> float:
	return ataque * N.CAPA_PCT / 100.0 + bono_definitiva


## 每层增益防御力()
func defensa_por_capa() -> float:
	return defensa * N.CAPA_PCT / 100.0


## Los enemigos no tienen capas: les queda el ataque y la defensa de siempre.
func ataque_en_combate() -> float:
	return ataque + capas * ataque_por_capa()


func defensa_en_combate() -> float:
	return defensa + capas * defensa_por_capa()

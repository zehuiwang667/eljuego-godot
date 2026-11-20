class_name Formulas
extends RefCounted
## Fórmulas del golpe básico (REGLAS.md, «Golpe básico»). Jugador y enemigo usan las mismas.
## Sin estado: solo funciones estáticas.

## Constante de la curva de defensa: 防御减伤倍率() usa defensa / (defensa + 150).
const SUAVIZADO_DEFENSA := 150.0
## Tope del bono de daño en 加成减免倍率() («加成最多100»).
const BONO_MAXIMO := 100.0


## 有没有命中(): entero al azar 1–100 ≤ precisión.
static func acierta(azar: Azar, precision: float) -> bool:
	return azar.entero(1, 100) <= precision


## 有没有暴击(): real al azar 0–100 < probabilidad. Con probabilidad 0 el golpe no puede ser crítico,
## pero la tirada se hace igual (como en el original).
static func es_critico(azar: Azar, probabilidad: float) -> bool:
	return azar.real(0.0, 100.0) < probabilidad


## 防御减伤倍率(): parte del daño que queda después de la defensa. Nunca llega a 0.
static func resto_tras_defensa(defensa: float) -> float:
	return 1.0 - defensa / (defensa + SUAVIZADO_DEFENSA)


## 加成减免倍率(): bono y reducción son porcentajes que se suman y restan directamente.
## El bono se limita a 0–100 y la reducción a 0–伤害减免上限.
static func factor_bono_reduccion(bono: float, reduccion: float) -> float:
	var bono_limitado := clampf(bono, 0.0, BONO_MAXIMO)
	var reduccion_limitada := clampf(reduccion, 0.0, reduccion_maxima())
	return 1.0 + (bono_limitado - reduccion_limitada) / 100.0


## 伤害减免上限: por mucha reducción que se junte, un golpe que acierta siempre hace algo de daño.
static func reduccion_maxima() -> float:
	return Datos.num(Datos.S_GENERAL, "伤害减免上限")


## 平均暴击倍率(): multiplicador medio de crítico tras muchos golpes (lo usa la IA para estimar).
static func critico_medio(probabilidad: float, dano_critico: float) -> float:
	return 1.0 + clampf(probabilidad, 0.0, 100.0) / 100.0 * (dano_critico / 100.0 - 1.0)

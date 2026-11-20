extends RefCounted
## Números del juego (datos_juego.json y REGLAS.md) que usa el prototipo ATB. Los números nuevos del
## ATB (enfriamientos, distancias, velocidad…) no están aquí: son ajustes provisionales que se cambian
## en «设置» (Batalla.AJUSTES_INICIALES).
## PROTOTIPO DESECHABLE: no forma parte del port.

# 职业初始数值 → 战士
const GUERRERO_VIDA := 100.0
const GUERRERO_ATAQUE := 60.0
const GUERRERO_DEFENSA := 45.0
const GUERRERO_PRECISION := 90.0
const GUERRERO_PROB_CRITICO := 5.0
const GUERRERO_DANO_CRITICO := 170.0
const GUERRERO_ENERGIA_POR_BASICO := 25.0  # 普攻获得能量 (solo si acierta, como 玩家普攻())
const ENERGIA_MAX := 100.0  # 能量上限; la definitiva del Guerrero pide la energía llena

# 等级表_战士, fila del nivel 0 (así empiezan todas las habilidades; pasivas sin desbloquear)
const BASICO_PCT := 50.0  # 普攻: % del ataque
const CAPA_PCT := 10.0  # 技能1 自我鼓励: cada capa suma este % del ataque y de la defensa
const GOLPE_PCT := 75.0  # 技能2 自信一击: % base
const GOLPE_POR_CAPA_PCT := 10.0  # 技能2: % extra por capa
const DEFINITIVA_PUNTOS := 5.0  # 大招 无畏: puntos de ataque más por capa, para todo el combate
const CAPAS_MAX := 3  # 战士_增益最多层数

# 刷新敌人() (REGLAS.md, «Enemigos»): rangos al azar, luego × (1 + piso/8) o × (1 + piso/10)
const ENEMIGO_VIDA := Vector2i(50, 100)
const ENEMIGO_ATAQUE := Vector2i(40, 60)
const ENEMIGO_DEFENSA := Vector2i(30, 50)
const ENEMIGO_PRECISION := Vector2i(70, 80)
const ENEMIGO_PROB_CRITICO := Vector2i(5, 10)
const ENEMIGO_DANO_CRITICO := Vector2i(150, 200)
const ENEMIGO_BASICO_PCT := 30.0  # 敌人_平A倍率 (puede ser crítico)

# 当前持有消耗品的列表 al empezar la partida: 3 × «中级 普通 恢复生命值».
# Efecto = 30 × (1 + (tipo 普通 1 − 1) + (calidad 中级 1.5 − 1)) = 45, al momento.
const POCION_CURA := 45.0

const SUAVIZADO_DEFENSA := 150.0  # 防御减伤倍率(): daño × (1 − defensa / (defensa + 150))

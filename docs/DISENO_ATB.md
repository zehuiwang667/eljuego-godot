# Diseño nuevo: combate ATB, equipo y odio — ANOTADO, NO IMPLEMENTADO

Origen: PDF del usuario «角色故事和更多内容.pdf» (2026-11-20), páginas 4–9; copia en
`docs/diseno/2026-11-20_角色故事和更多内容.pdf`. El usuario lo titula «新玩法：ATB（应该）».
Continúa la idea del 2026-11-15 (memoria «idea-combate-atb») y el prototipo desechable `prototipos/atb/`
(posiciones continuas en píxeles; el diseño nuevo usa casillas, así que su movimiento ya no sirve).

Lo de abajo es lo que dice el PDF, con sus números tal cual. Lo que es interpretación mía va marcado
**(mío)**; las dudas, numeradas al final. No implementar nada de esto sin las respuestas de las que dependa.

Relacionados: `DISENO_MOCHILA.md` (mochila y joyas), `DISENO_CAMPAMENTO.md` (banco, almacén, venta),
`DISENO_PROGRESION.md` (flujo de la partida, equipo, logros, DLC).

## Campo de batalla

- Visto desde arriba («从Z轴观察»): **8 casillas en X (largo) × 6 en Y (ancho)**. El dibujo del PDF lleva
  «*仅供参考» (solo de referencia).
- El jugador aparece en la columna de más a la izquierda y los enemigos en la de más a la derecha.
- Cada unidad ocupa 1 casilla. **Todos los 魔神 y 天神 ocupan 2×2.**
- La rejilla no se dibuja en pantalla («为了观赏性没画»).

## Acciones

- **Gastan la acción** (después viene el enfriamiento): usar una habilidad, beber una poción, moverse.
- **No la gastan**: mirar la mochila, los ajustes, los detalles.
- **Siempre a mano**: mochila y ajustes.

Cómo se juega (战斗流程):
1. Clic izquierdo en un personaje.
2. Elegir habilidad:
   a. si es sobre sí mismo, sale en el acto, empieza el enfriamiento y el personaje se deselecciona;
   b. si es sobre un enemigo, clic izquierdo en el enemigo; sale, enfriamiento y se deselecciona.
3. Elegir la mochila: beber una poción y enfriamiento.

De la idea del 2026-11-15 (memoria): cuenta atrás al empezar el combate para mirar el campo; el tiempo
sigue corriendo mientras se elige; un personaje en enfriamiento no puede beber pociones; un multiplicador
de la velocidad del tiempo sirve para bajar la dificultad.

## Pantalla de combate (boceto de la p. 5)

| Nº | Qué |
|---|---|
| 1 | Vida (rectángulo) y energía (círculo) de los personajes del jugador (arriba a la izquierda) |
| 2 | Vida y energía de los enemigos (arriba a la derecha) |
| 3 | Los personajes en el campo |
| 4 | Los enemigos en el campo |
| 5 | Habilidades del personaje (abajo a la izquierda; botones 普攻, 技能1, 大招, 技能2). Ocultas si no hay personaje elegido; con uno elegido salen sus nombres. La frase sigue «如果未达到技能解锁条件（能量不够、拳脚武师机制）» y queda sin acabar: qué se ve cuando no se puede usar está sin decidir |
| 6 | Mochila y ajustes (abajo, en medio). Se pueden usar siempre; sin personaje elegido, la mochila solo se mira |
| 7 | Retratos de personajes y de enemigos (abajo a la derecha, 2×2 en el boceto). Cuando el campo está muy lioso, un clic en el retrato elige al personaje o al enemigo |
| 8 | Reloj (arriba en medio). En algunos niveles es cuenta atrás |
| 9 | El campo (con casillas, sin dibujarlas) |

## Números nuevos

### Velocidad (速度)

- Enfriamiento por defecto de **todas** las unidades: **5 s**. Más velocidad, menos enfriamiento.
- Fórmula: `enfriamiento = 5 s / (速度 / 100)`. Ejemplo del PDF: `5 / (90 / 100) = 5 / 0.9 = 5.556 s`;
  «坦克的冷却是5.6秒».

### Distancia de movimiento (移动距离)

- Solo en 4 direcciones (arriba, abajo, izquierda, derecha); no en diagonal.
- Cada 10 de distancia = 1 casilla. Con más de 10 (p. ej. 20) se pueden andar hasta 2 casillas de una
  vez («遵循四个方向»), o solo 1 si se quiere.

### Distancia de ataque (攻击距离)

- «截至目前为止所有角色都是近战类型» (hoy todos son cuerpo a cuerpo), así que casi no se usa.
- Igual que la de movimiento: con 20 se pega desde una casilla de por medio; con 10 el objetivo tiene que
  estar en una de las 4 casillas vecinas, nunca en diagonal.
- Ojo: el 商人 tiene 攻击距离 = 20 (ver la tabla de personajes).

### Odio (嘲讽值)

- Es la probabilidad de que un enemigo elija a ese personaje como objetivo: probabilidad = su odio /
  odio total del equipo.
- Ejemplo del PDF, equipo de 4: 狂战士 130, 荆棘盾兵 200, 刺客 80, 商人 110 → total 520 →
  25 %, 39 %, 15 %, 21 %.
- **Distancia**: cada 10 de distancia (= 1 casilla) entre el enemigo y el personaje, el odio de ese
  personaje para ese enemigo baja 5. Ejemplo: 狂战士 a 3 casillas = 30 de distancia → 30 / 10 × 5 = 15 →
  130 − 15 = 115, y el total del equipo pasa a 505. Cada enemigo está en otro sitio, así que cada
  personaje tiene un odio distinto para cada enemigo.
- **Golpes**: pegar a un enemigo sube el odio del atacante solo para ese enemigo. La subida por defecto
  es 10. Si un personaje pega seguido al mismo enemigo, la subida crece: `提升值 × f(受击次数)`, con
  `f(x) = x^1.1` → `10 × 1^1.1` el primer golpe. El PDF trae la gráfica de `10 × x^1.1` (1584,9 en x = 100).
- El número de golpes (受击次数, por pareja atacante–enemigo) baja 1 cada **7,5 s**. Un golpe nuevo de ese
  personaje suma 1 y vuelve a empezar la cuenta de los 7,5 s.
- **Tope**: el odio de un personaje no pasa de **3 × su odio base**.

## Personajes (角色改动)

«—» = el PDF no dice nada (se queda el valor de ahora). Vida, ataque y defensa nuevos de las avanzadas
**no coinciden** con lo que da hoy el 转职 (porcentajes de 转职数值改动): ver la duda S1.

| Personaje | Vida | Ataque | Defensa | Velocidad | Movimiento | Alcance | Odio |
|---|---|---|---|---|---|---|---|
| 战士 | — | — | — | 100 | 10 | 10 | 100 |
| 狂战士 | 200 | 50 | 30 | 100 | 10 | 10 | 130 |
| 重装骑士 | 80 | 100 | 100 | 100 | 10 | 10 | 100 |
| 坦克 | — | — | — | 90 | 10 | 10 | 150 |
| 荆棘盾兵 | 150 | 35 | 90 | 80 | 10 | 10 | 200 |
| 前线装甲 | 100 | 45 | 100 | 90 | 10 | 10 | 130 |
| 刺客 | — | — | — | 120 | 20 | 10 | 80 |
| 虎杖悠仁 | 125 | — | — | 110 | 20 | 10 | 100 |
| 拳脚武师 | — | — | — | 120 | 10 | 10 | 90 |
| 商人 | — | — | — | 90 | 10 | 20 | 110 |

Lo que da hoy el 转职 con los datos actuales (para comparar): 狂战士 200 / 75 / 22,5; 重装骑士 75 / 78 / 58,5;
荆棘盾兵 144 / 32 / 100; 前线装甲 96 / 32 / 120; 虎杖悠仁 vida 100.

### Pasivas avanzadas que cambian (进阶被动)

- **狂战士**: «每缺少10点生命值增加1点攻击力和1点速度» (antes solo ataque).
- **重装骑士**: dos formas. 防御形态: ataque −50 %, defensa **+75 %**, velocidad −20 %, odio +20 % |
  攻击形态: ataque +50 %, defensa −50 %, velocidad +20 %, odio −20 %. (Hoy los datos y
  descripciones_habilidades.json dicen defensa +50 %.)
- **前线装甲**: «防御力超过150的部分，每15点防御力 造成的伤害+1%» (hoy: por encima de 200, cada 10).

### Efectos de líder (队长效果, «解锁及满级»)

| Líder | Efecto |
|---|---|
| 战士 | Todos los efectos de mejora de sus habilidades se comparten con todo el equipo al 50 % |
| 狂战士 | Por cada 20 de vida que les falte a sus compañeros, el 狂战士 gana 1 de ataque y 1 de velocidad |
| 重装骑士 | En 防御形态: el equipo (menos él) hace +15 % de daño. En 攻击形态: el equipo (menos él) recibe −15 % de daño |
| 坦克 | Se queda el 25 % del daño que reciben los compañeros. Ejemplo del PDF: el enemigo hace 100 → el compañero recibe (75 − fórmula de defensa) y el 坦克 (25 − fórmula de defensa) |
| 荆棘盾兵 | Odio del equipo (menos él) −20 % |
| 前线装甲 | Por cada 10 de defensa por encima de 150, el equipo (menos él) gana +1 de defensa |
| 刺客 | Cuando un compañero hace un crítico, el 刺客 le hace a ese enemigo un 30 % de su ataque (puede ser crítico). Sin enfriamiento |
| 虎杖悠仁 | Por cada compañero caído: crítico +5 y daño crítico +20; cada punto de crítico que pase del tope se convierte en 10 de daño crítico. Esta subida no cuenta para su pasiva avanzada |
| 拳脚武师 | Cada ataque del equipo baja la defensa del objetivo un 10 % durante 5 s, hasta 3 capas; volver a darle renueva la duración |
| 商人 | Hasta 3 s después de caer un compañero se puede pagar (50 + (caídas del equipo × 25)) G para revivirlo con el 50 % de la vida. Sin enfriamiento; cada compañero, como mucho 2 veces |

## Fórmula de los stats (数值计算公式)

- **基础加成** (subida base, permanente): bendiciones (祝福), poción irreversible (不可逆药水) y pasiva avanzada
  (进阶被动). Un porcentaje se aplica sobre el valor base; los puntos se suman tal cual.
  Ejemplo del PDF: ataque base 50 + (30 % de 成神祝福 + 10 de 不可逆药水 + 50 % de la pasiva del 重装骑士) =
  50 + 15 + 10 + 25 = 100; los 50 que suben son el 基础加成.
- **额外加成** (subida extra, temporal): amuletos, efectos de habilidades, pasivas… Se pierde al acabar el
  combate (los amuletos se pueden quitar).
- **Regla**: cuando una habilidad sube un stat en porcentaje (p. ej. la habilidad 1 del 战士), el
  porcentaje se calcula sobre **base + 基础加成**, nunca con el 额外加成 (amuletos, otras mejoras), para que
  las subidas no se alimenten unas a otras sin fin.
- **(mío)** Hoy el port, como el original, calcula la capa del 战士 sobre el ataque final, que ya
  incluye los amuletos (`Guerrero.ataque_por_capa()` = 每层增益攻击力()). Con esta regla cambia: duda S6.

## IA enemiga (敌人智商)

| Nivel | Qué hace |
|---|---|
| 0 | Se deja llevar del todo por el odio; carne de cañón |
| 1 | Con poca vida se retira y se cura primero |
| 2 | Lo del 1, y ataca primero al que tiene menos vida |
| 3 | El odio le influye algo menos; se retira y cura; ataca al de menos vida |
| 4 | El odio le influye menos; ataca al de menos vida; se retira y cura; sabe «拉扯» (kitear) y colocarse |
| 5 | Casi no le influye el odio; ataca al de menos vida (en puntos, no en %); kitea y se coloca; se retira y cura; entiende las mecánicas de las habilidades de los personajes |

### Etiquetas de enemigo (afectan a su IA)

| Etiqueta | Efecto |
|---|---|
| 无 | Ninguno |
| 勇敢 | Probabilidad de atacar mayor que la de retirarse |
| 怕死 | Probabilidad de atacar menor que la de retirarse |
| 凶猛 | Probabilidad de atacar «绝对» mayor que la de retirarse |
| 灵活 | Probabilidad de atacar «绝对» menor que la de retirarse |

## Dudas abiertas

Agrupadas por la fase que bloquean (ver el plan en MIGRACION.md). Ninguna tiene respuesta todavía.

**Para el núcleo ATB (tiempo, campo, movimiento)**
- C1. Enemigos: ¿velocidad, movimiento y alcance? (¿fijos, o al azar por piso y tipo como la vida?)
  ¿Cuántos enemigos por combate según capítulo y piso, y en qué filas aparecen?
- C2. Cuenta atrás del principio: ¿cuántos segundos? ¿Al empezar todos tienen el enfriamiento a 0 (listos)
  o lleno?
- C3. Multiplicador del tiempo: ¿qué valores se pueden elegir?
- C4. «计时器（某些关卡则为倒计时）»: ¿qué niveles llevan cuenta atrás, cuánto dura y qué pasa al llegar a 0?
- C5. Números que siguen en turnos y no tienen segundos: 变硬 (3 turnos de enfriamiento), 嗜血 (3 turnos),
  pociones (药水持续回合 3, 持续型多几回合 +1), 剧情杀 (3 turnos), IA 最多忍几回合 (2). ¿Pasan a segundos
  (cuántos) o vale para todos la regla del comentario del 前线装甲 («等冷却好了就算一回合»: un turno de una
  unidad = hasta que se le acaba el enfriamiento)?
- C6. Energía de los enemigos: ¿la ganan igual que ahora (por acción)?
- C7. Moverse 2 casillas: ¿siempre en línea recta o también en L (1 + 1 girando)? ¿Se puede atravesar o
  compartir casilla con otra unidad?
- C8. Alcance 20: ¿2 casillas en línea recta, o cualquier casilla a 2 pasos (lo que incluye las
  diagonales vecinas)?
- C9. 2×2 de 魔神 y 天神: ¿cómo cuentan la distancia y el alcance (desde su casilla más cercana)?

**Para el odio y el equipo**
- T1. La subida por golpes: ¿se suma en cada golpe (`10·1^1.1 + 10·2^1.1 + …`, que se queda aunque baje
  el número de golpes) o es el bono total según los golpes actuales (`10·x^1.1`, que baja cada 7,5 s)?
  Con 3 golpes: 64,9 frente a 33,5.
- T2. Distancia del odio: ¿casillas en 4 direcciones (|dx| + |dy|)?
- T3. El tope ×3 y la bajada por distancia: ¿en qué orden? ¿El odio puede llegar a 0 o hay mínimo?
- T4. ¿El enemigo elige objetivo cada vez que actúa (al acabar su enfriamiento)?
- E1. «队长效果（解锁及满级）»: ¿解锁 y 满级 de qué (el personaje, la pasiva avanzada, todas sus habilidades)?
- E2. ¿Pueden ir en el mismo equipo dos personajes del mismo linaje (战士 y 狂战士)? ¿Las avanzadas son
  personajes aparte en la lista o siguen saliendo del 转职 dentro de una partida?
- E3. Antes de acabar el capítulo 1 se juega con un solo personaje: ¿el elegido en el paso «选择角色»?

**Para los personajes**
- S1. Vida, ataque y defensa nuevos de 狂战士, 重装骑士, 荆棘盾兵, 前线装甲 y 虎杖悠仁: ¿son valores fijos
  (como hoy 虎杖 y 拳脚武师) que sustituyen a los porcentajes de 转职数值改动?
- S2. 虎杖悠仁: vida 125 (PDF) frente a 100 (datos_juego.json, cambiado el 2026-11-16). ¿Manda el PDF?
- S3. 前线装甲 (150 / 15) y 重装骑士 (defensa +75 %) contradicen a descripciones_habilidades.json (200 / 10,
  +50 %). ¿Manda el PDF y se corrige el JSON?
- S4. ¿Los enemigos tienen también velocidad y la usa alguna habilidad enemiga?
- S5. Ralentizar el tiempo (definitiva del 虎杖, combos del 拳脚武师): ¿a qué velocidad? (Se pregunta al
  portar esas clases.)
- S6. La regla «los % se calculan sobre base + 基础加成»: cambia la capa del 战士 (hoy se calcula sobre el
  ataque con amuletos). ¿Se aplica ya a todas las habilidades en %?

**Para la IA**
- A1. ¿La IA nueva (0–5) sustituye a la de ahora (1–5, `combate/ia_enemigo.gd`: elige entre curarse,
  golpe fuerte, definitiva, guardar energía…) o se suma (la de ahora decide qué hace; la nueva, a quién
  y adónde va)?
- A2. Números de la IA nueva: ¿cuánta vida es «poca» para retirarse?, ¿cuánto menos le influye el odio en
  los niveles 3, 4 y 5?, ¿qué es exactamente «拉扯» y «走位»?, ¿«理解角色的技能机制» es lo que hace hoy el
  nivel 5 (contramedidas)?
- A3. Etiquetas: ¿qué probabilidades son «mayor», «menor», «绝对 mayor», «绝对 menor»? ¿Cómo se reparten
  entre los enemigos? ¿Cómo se cura un enemigo que se retira (el 吃草 de ahora)?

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
  descripciones_habilidades.json dicen defensa +50 %.) **2026-12-01**: manda el PDF (+75 % de defensa) y el usuario
  sube además el ataque del 攻击形态 a **+75 %** (ver «重装骑士 en tiempo real (fase 10)»).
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

- **基础加成** (subida base, permanente): bendiciones (祝福), poción irreversible (不可逆药水), pasiva avanzada
  (进阶被动) y, desde el 2026-11-20, **los amuletos**. Un porcentaje se aplica sobre el valor base; los puntos
  se suman tal cual.
  Ejemplo del PDF: ataque base 50 + (30 % de 成神祝福 + 10 de 不可逆药水 + 50 % de la pasiva del 重装骑士) =
  50 + 15 + 10 + 25 = 100; los 50 que suben son el 基础加成.
- **额外加成** (subida extra, temporal): efectos de habilidades, pasivas… Se pierde al acabar el combate.
  (El PDF ponía aquí también los amuletos, «护符可以取下来»; el usuario los pasó al 基础加成 el 2026-11-20.)
- **Regla**: cuando una habilidad sube un stat en porcentaje (p. ej. la habilidad 1 del 战士), el
  porcentaje se calcula sobre **base + 基础加成**, nunca con el 额外加成 (otras mejoras de combate), para que
  las subidas no se alimenten unas a otras sin fin.
- Con los amuletos en el 基础加成, esto es lo que ya hace el port: la capa del 战士 se calcula sobre el ataque
  con amuletos y sin las subidas de combate (`Guerrero.ataque_por_capa()` = 每层增益攻击力()).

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

### Rediseño de los niveles 0–5 (encargo del usuario del 2026-12-06; diseño de Claude, con libertad total)

El encargo, tal cual: «la parte de ia de enemigo lv 0 - lv 5, haz la distribucion de inteligencia que en el lv5 el enemigo sepa todo
lo anterior + 和其他魔物打配合（根据每个单位的技能），可以命令其他智商比自己低的魔物。redistribuyelo con lo nuevo, tienes total libertad
para rediseñar la inteligencia del enemigo, con el fin de que el lv5 sea similar a una IA casi independiente.»

Lo de abajo sustituye a la tabla de arriba (que se queda como origen) y contesta, como propuesta, A2 y A4. Todo es **(mío)**: el
usuario corrige lo que quiera; los números se ajustarán al probarlo (fase 11).

**Principios**
- **Cada nivel sabe todo lo del anterior** y añade algo. Decide cada vez que se le acaba el enfriamiento, como ahora, con cuatro
  preguntas: **a quién** (objetivo), **qué** (habilidad), **adónde** (casilla) y **si se salva** (retirarse o defenderse). El nivel 5
  añade dos: **con quién** (配合) y **a quién manda** (命令).
- **Solo usa lo que el jugador también ve**: vida, escudo, energía, enfriamientos (las barras), estados, posiciones y alcances.
  Nunca las tiradas que van a salir.
- **El odio pesa menos cuanto más listo**: en la elección del objetivo, el sorteo por odio vale el 100 % en los niveles 0 y 1, el
  80 % en el 2, el 60 % en el 3, el 30 % en el 4 y el 10 % en el 5; el resto es su propio criterio. Así el 嘲讽 de los tanques sigue
  sirviendo, menos contra los listos.
- **Errores**: el nivel 4 decide a veces como el 3 (el 10 % de 敌人智能_失误率, como en eljuego.py) y el 5 como el 4 (el 5 %).
- **Etiquetas** (勇敢, 怕死, 凶猛, 灵活): desde el nivel 1 cambian cuándo se retira y cuándo vuelve (sus números siguen en A3).

| Nivel | Nombre | Lo nuevo que sabe (además de lo de los niveles de abajo) |
|---|---|---|
| 0 | Instinto | Va a por el que le toca por odio, por el camino más corto, y le pega. De sus habilidades usa al azar una de las que puede; el 大招, en cuanto lo tiene. No se retira nunca. «Carne de cañón». |
| 1 | Supervivencia | **No desperdicia**: no renueva lo que ya está puesto, no cura a quien está lleno, no usa un área sin nadie dentro, no pega a quien no le hace nada (un 虚体). **Con poca vida** (30 % o menos) **se salva**: se cura o se protege si tiene con qué (变硬, 反击…); si no, se aparta fuera del alcance de los personajes, detrás de un compañero si lo hay, y vuelve a pelear a la acción siguiente (sin curarse no se esconde para siempre: A3). |
| 2 | Oportunista | **Prefiere a los heridos** (el % de vida, mezclado con el odio). **Remata**: si puede tumbar a alguien a su alcance en esta acción, lo hace. Usa la habilidad que más daño hace a su objetivo; **guarda el 大招** si el básico ya basta para tumbarlo. |
| 3 | Táctico | **Áreas**: espera a tener 2 o más personajes dentro (o la usa si no va a haber mejor momento). **Aprovecha los estados**: pega al que tiene la defensa rota, al aturdido, al marcado por un compañero (咬痕), y pone sus 咒 y marcas a quien aún no las tiene. **Primer 走位**: busca una casilla desde la que pega sin quedarse al alcance de varios personajes; los de a distancia no se acercan más de lo necesario. |
| 4 | Calculador | **Objetivo con su propio criterio**: el daño que le hace, si lo tumba y lo que ese personaje le hace a él. **拉扯**: los de a distancia pegan y, cuando les toca moverse, se apartan fuera del alcance de su objetivo; los cuerpo a cuerpo no se dejan rodear. **Lee las barras**: pega al que no tiene escudo; se aparta del que está a punto de estar listo o de soltar su definitiva (energía llena); aprovecha al que acaba de gastar su acción. **Guarda energía** para el 大招 si viene un buen momento (como 该攒能量了 de eljuego.py). |
| 5 | Independiente | **Objetivo por puntos de vida** (no %), por amenaza y por el plan del equipo; casi sin odio. **Conoce las mecánicas de las 10 clases** (abajo). **配合** con los demás monstruos según las habilidades de cada uno y **命令** a los que tienen menos inteligencia que él (abajo). Con esto, un grupo con un nivel 5 juega como un equipo con un plan. |

**Nivel 5: 配合 (jugar en equipo según las habilidades de cada uno)**
- **Foco**: el plan elige un objetivo principal (el que antes pueden tumbar entre todos o el más peligroso: el que cura o revive —el
  商人—, el que tiene la definitiva llena, el que más daño les hace) y los que le llegan van a por él; los demás, al segundo.
- **Proteger**: los frágiles o importantes (el que cura, el que lanza 咒, el del 大招 lleno) se quedan detrás; los duros, delante,
  tapando el paso (las unidades no se atraviesan, C7).
- **Tiempos**: lo que sube o acelera a los demás (号令, 军令, 嚎叫, 暴君, 怂恿, los 强咒) se usa justo antes de que actúen los
  compañeros que más pegan; las áreas grandes (跳一下, 横扫, 跳远, 陨石) esperan a que los personajes estén juntos, y los que frenan
  o aturden (扔泥巴, 虚速咒, 黏液, 眩晕) ayudan a juntarlos.
- **Combos que reconoce** con las habilidades que hay en el campo: 可燃 + 助燃 + 引火 en el mismo personaje (火种); los 虚咒 en varios
  y luego 邪恶祈祷; los 强咒 en varios y luego 邪恶祝福; capas de 病状 y luego 死亡呼唤; 咬痕 en el objetivo del foco; 黑死缠身 en un
  compañero rodeado de personajes y luego 黑死爆发; 投掷 de un 史莱姆 que tenga al lado; 附身 en el compañero más fuerte; 进食 de uno
  que va a caer igual; 号召 cuando quedan pocos y 返生 cuando han caído muchos; 分裂 para rodear y 合并 para aguantar.

**Nivel 5: 命令 (mandar a los de menos inteligencia)**
- **Quién manda**: un monstruo de nivel 5 manda a todos los del campo con menos inteligencia que él, de cualquier tipo. Con varios
  de nivel 5, manda el de más rango (jefe > élite > normal; a igualdad, el que salió antes); los otros de nivel 5 no reciben
  órdenes: siguen el mismo plan como iguales.
- **Qué manda**: a quién atacar (el foco), qué papel tiene cada uno (delante, detrás, rodear, quedarse protegiendo a alguien) y qué
  habilidad usar ya o guardar (un trozo de combo, el 号令 antes de un ataque en grupo, guardar un área hasta que se junten).
- **Cómo obedecen**: al actuar, el mandado hace lo que dice su orden con sus propias habilidades; si no puede (no le llega, no le da
  la energía), decide con su nivel. Lo que no le mandan (y sus errores) lo sigue decidiendo con su nivel: un nivel 0 mandado ataca
  al foco y se pone donde le dicen, pero sigue sin retirarse nunca.
- **Cuándo**: el que manda rehace el plan cada vez que actúa él y cada vez que cae alguien (personaje o monstruo); las órdenes valen
  hasta el plan siguiente.
- **Si cae el que manda**, manda el siguiente de nivel 5 por la misma regla; si no queda ninguno, cada uno vuelve a su nivel (para el
  jugador, tumbar primero al que manda es una estrategia).
- **Se ve**: el que manda lleva una marca en la pantalla; las órdenes van por la señal de depuración, como las contramedidas de ahora.

**Nivel 5: lo que sabe de cada clase** (las contramedidas de eljuego.py, 主动对策 y 对策检查, pasadas a tiempo real y a las 10 clases;
se detallan en la fase 11 con lo apuntado en cada «Fase 10, … — hecho»):
- 战士: con muchas capas de【增益】, lo frena o lo aturde antes de que las gaste en 自信一击 (eljuego.py: se guardaba la definitiva).
- 坦克: no pega a un escudo si puede pegar a otro; con la definitiva lista y mucho escudo, se aparta de su 3×3; con su habilidad 2
  preparada, va a por otro.
- 荆棘盾兵: no le pega con golpes fuertes que le devuelvan más de lo que hacen; se aparta del 3×3 cuando su escudo va a estallar.
- 前线装甲: con el golpe cargado, se aparta o lo aturde para que no lo suelte; con cargas de la habilidad 2, va a por otro.
- 刺客: va a por él pronto (frágil y con mucho daño).
- 狂战士: o lo tumba o lo deja: no le baja la vida a medias (con poca vida pega más y va más deprisa).
- 重装骑士: en 防御形态 va a por otro; en 攻击形态 lo frena; con 转守为攻 preparada, no le pega.
- gagagugu: se aparta o lo aturde durante su definitiva; teme su 赝拳 preparado.
- 拳脚武师: tras su primer crítico se aparta o lo aturde para cortar el combo.
- 商人: va a por él el primero (cura y revive); si le han puesto el 悬赏, se protege más.

**¿Quién tiene cada nivel?** **(mío)** Se queda el sorteo por piso de eljuego.py (del 1 al 5, con su centro que sube con el piso, y el
最终头目智能等级 del jefe final); los invocados y revividos (号召, 返生) salen con nivel 0. Si el usuario quiere más niveles 5 (por ejemplo,
todos los jefes), se cambia aquí.

**Para la fase 11**: la IA de ahora (`IAEnemigo`, los niveles 1–5 de eljuego.py) se queda solo para el combate por turnos y la
diferencial; la del tiempo real se hace nueva sobre esto (un plan del equipo, órdenes y una puntuación por cada pregunta), junto con
las habilidades enemigas nuevas.

## Respuestas del usuario (2026-11-20)

- **ATB confirmado** («ahora haremos ATB»): se para el port por turnos.
- **Enemigos** (C1): velocidad **50 × (1 + piso/8)**, con el piso del juego como la vida, el ataque y la
  defensa (50 en el piso 0, 112,5 en el 10, 181,25 en el 21, último del 第八章); movimiento al azar:
  **10 (50 %), 20 (30 %), 30 (20 %)**; alcance **10** de momento. Salen **de 1 a 8**, en cualquier casilla de
  **las 2 últimas columnas**; cuántos, según el tipo de combate y el piso: ver «Encuentros».
- **Inicio** (C2, C10): los enemigos ya están en el campo; **el jugador elige la casilla de cada personaje** en
  la columna izquierda y **luego** empieza una **cuenta atrás de 3 s**. Al acabar, **todos empiezan con el
  enfriamiento** (nadie está listo).
- **Multiplicador del tiempo** (C3): **0.25×, 0.5×, 1×, 1.5×, 2×, 3×**.
- **Cuenta atrás** (C4): «solo las de batalla». **(mío)** La cuenta atrás del principio está en todos los
  combates y solo en ellos.
- **Turnos del original** (C5): **N turnos = 5·N segundos** («si pone 2 rondas, 10 segundos; si pone 3, 15»):
  变硬 se enfría 15 s, 嗜血 dura 15 s, las pociones duran 15 s (+5 s las de tipo 持续). **剧情杀: a los 30 s.**
  Aguantar la definitiva (敌人智能_最多忍几回合) se resuelve con la IA nueva, no con segundos.
- **Energía de los enemigos** (C6): como ahora.
- **Moverse** (C7): también en L; **no se atraviesan unidades**.
- **Alcance** (C8): con 20 sí se pega en diagonal, «cada 20 se pega solo una en diagonal». **(mío)** Equivale a
  contar la distancia en pasos de 4 direcciones (|dx| + |dy|) × 10 ≤ alcance: la casilla diagonal vecina
  cuesta 20 y dos casillas en línea, también 20.
- **IA** (A1): «puedes hacer una mezcla»; Claude decide qué se queda de la de ahora y qué se usa de la nueva.
- **% de las habilidades** (S6): los amuletos pasan al 基础加成 (ver «Fórmula de los stats»).
- **Enemigos con habilidades propias**: el usuario las pensará para cada enemigo; la lista de nombres por
  capítulo y piso está en `docs/ENEMIGOS.md`. Hasta entonces se usan las 13 habilidades enemigas de ahora.
- **Código flexible** (opcional): pensado para que en el futuro se puedan añadir personajes y demás con mods.

### Odio y equipo (fase 8), respuestas del 2026-11-21

- **Odio por golpes** (T1): es un **bono según los golpes de ahora**: odio extra = `10 · x^1.1`, con `x` = los
  golpes seguidos que lleva ese personaje a ese enemigo **ahora mismo**. Con 3 golpes, +33,5; al bajar a 2,
  +21,4; a 1, +10; a 0, nada. Baja solo con el tiempo (x baja 1 cada 7,5 s; un golpe nuevo suma 1 y vuelve a
  empezar los 7,5 s).
- **Distancia del odio** (T2): en **4 direcciones (|dx| + |dy|)**, como el movimiento y el alcance: la casilla de
  al lado cuenta 1 (−5) y la diagonal vecina, 2 (−10). Con los 2×2, desde su casilla más cercana.
- **Orden** (T3): **primero el tope, luego la distancia**: `odio = min(base + golpes, 3 · base) − distancia`
  (estar lejos siempre baja el odio). Ejemplo: 战士 (100) con +250 por golpes a 3 casillas → min(350, 300) − 15 =
  285.
- **Cuándo sortea el enemigo** (T4): **cada vez que actúa** (al acabar su enfriamiento), así que puede cambiar de
  objetivo a medio camino. Si espera sin poder moverse ni pegar, se queda con el que sorteó hasta que pueda
  actuar.
- **Mínimo** (T3): el odio **nunca baja del 50 % de su odio base** («minimo 50% del odio base»). Queda así:
  `odio = max(min(base + golpes, 3 · base) − distancia, 50 % · base)`. Con los números de hoy ya se nota: un
  战士 (100) a 11 casillas o más se queda en 50; un 刺客 (80) a 9 o más, en 40.
- **«解锁及满级»** (E1): «和准进阶被动一样，解锁了就是满级。无法继续升级。»: como la pasiva pre-avanzada del original
  («准进阶被动(解锁即满级)»), el efecto de líder no tiene niveles: desbloqueado, ya está al máximo, y es el de la
  tabla.
- **Mismo linaje** (E2): **no**: un personaje por linaje. Hay un personaje por clase base (阿尔纳维克 = 战士,
  海姆斯 = 坦克, 缇奥克娜 = 刺客, 安卡卢登 = 商人) y su avanzada sale del 转职 dentro de la partida; el equipo de 4
  son esos 4.
- **Capítulo 1** (E3): «como al comenzar solo está disponible 战士, solo 战士. Pero si el jugador logra desbloquear
  刺客 y 商人 sin pasarse el capítulo 1, posteriormente los puede añadir en su equipo (iniciando una run nueva)».
  **(mío)** O sea: el equipo se arma con los personajes desbloqueados al empezar la partida; no hace falta acabar el
  capítulo 1 (el 坦克 sí llega al acabarlo: logro 0001).
- **Cómo se desbloquea el efecto de líder**: «de momento déjalo sin manera de desbloquear, más adelante te diré cómo
  se desbloquea». En el juego no se puede desbloquear todavía (solo las pruebas y la escena de prueba lo encienden).
  **2026-11-27**: con los logros 1001–1010 (PDF nuevo; tabla en `DISENO_PROGRESION.md`, «Logros de líder»): ganar a
  «曾经的自己» en el 魔界 con ese personaje o forma de líder; uno por cada forma. Se hará con los logros (fase 13).
- **Efecto de líder del 战士**: cuentan como «efectos de mejora» **las capas de【增益】** (el ataque y la defensa que da
  cada capa de la habilidad 1, con lo que multiplican las pasivas 1 y 2) **y los puntos de la definitiva** (无畏, que
  suben el ataque de cada capa); **no** la pasiva pre-avanzada. Cada compañero recibe **la mitad de lo que gana
  él, en puntos** (calculado con los stats del 战士): con 3 capas a nivel 0 (ataque 60, defensa 45) él gana +18 / +13,5
  y cada compañero +9 / +6,75. Va con sus capas: si las gasta (自信一击), los compañeros también lo pierden. A él no
  le suma otro 50 %.
- **Qué es un golpe para el odio**: solo **los golpes que aciertan** (los de un ataque del personaje que le hacen
  daño, aunque se lo pare su escudo). Un golpe que falla no cuenta, ni el daño sin golpe (devolver el daño, el
  escudo que estalla…).
- **Si cae el líder**: **su efecto se acaba** en el acto (los compañeros pierden lo que les daba); el combate sigue
  y se pierde cuando caen todos.
- **Equipo para probar en la fase 8** (solo el 战士 funciona en tiempo real hasta la fase 9): **varios 战士, solo
  para probar** (escena y pruebas, hasta 4), aunque en el juego no se podrá: la regla de uno por linaje (E2) se
  aplicará al elegir el equipo (fase 13), no en el combate.

### Efectos de líder y tiempo real de 坦克, 荆棘盾兵 y 刺客 (fase 9), respuestas del 2026-11-21

- **坦克, efecto de líder** (L1): el golpe a un compañero se parte **tras el acierto y el crítico**; luego cada parte
  pasa por la defensa, las reducciones y el escudo de quien la recibe (el 75 % por los del compañero, el 25 % por los
  del 坦克), como en el ejemplo del PDF. Su parte es **solo daño**: no cuenta como un golpe que recibe él (ni gasta
  su habilidad 2 preparada ni hace saltar su pasiva 2). Si su parte lo deja a 0, **cae como con cualquier golpe** (se
  acaba su efecto de líder; el compañero solo recibe su 75 %). Vale **esté donde esté** en el campo. La reducción de
  su habilidad 2 preparada (−35 %) **no se aplica** a su parte (ni la reduce ni se gasta: sigue esperando a un golpe
  de verdad).
- **荆棘盾兵, efecto de líder** (L2): el −20 % es **sobre el odio base** de cada compañero (el 嘲讽值 de la tabla): su
  base pasa a ser el 80 %, así que bajan con ella su tope (×3) y su mínimo (50 %); los golpes suman lo de siempre.
  Ejemplo: un 战士 (100) a 3 casillas y sin golpes, 80 − 15 = 65.
- **刺客, efecto de líder** (L3): lo hace **siempre**, esté donde esté, listo o enfriándose; no gasta su acción ni
  cambia su enfriamiento. Ese golpe del 30 % **no falla** (acierta siempre), **sube su odio** con ese enemigo (cuenta
  como un golpe suyo que acierta), **cuenta para sus pasivas** (capas de la pasiva 1, la pasiva 2 y gastar la subida
  de la habilidad 2) y **para su 突破** (la racha de críticos seguidos).
- **Pasiva 2 del 刺客 en tiempo real** («触发暴击时,敌人5秒内造成的伤害-15%»): **el enemigo al que le hizo el crítico**
  hace ese % menos de daño **a cualquier personaje** durante 5 s.
- **Estallido del escudo del 荆棘盾兵** (玻璃脆盾): «de cualquier manera que se rompa el escudo, hace daño a todos los
  enemigos cercanos de un área de 3×3, con centro en el personaje». Vale cuando se lo rompe un golpe, cuando lo gasta
  la definitiva y cuando se acaba por tiempo (entonces, a la mitad, como dice la descripción).
- **Escudos de 15 s** (坦克 y 荆棘盾兵): **cualquier escudo que ganen** (también el de la pasiva 1 del 荆棘盾兵, 应激)
  vuelve a empezar los 15 s de todo el escudo, como volver a usar la habilidad 1.
- **Definitiva del 坦克** (护盾冲击): **en área de 3×3** alrededor de él ya en esta fase, como dice la descripción
  («以自身为中心的3x3范围伤害»). **No falla** (acierta a todos los del área); **siempre gasta** el escudo y la energía;
  si no hay ningún enemigo en esas 9 casillas, **se usa igual** y gasta el escudo, la energía y la acción. (Es sobre
  sí mismo: no hay que elegir enemigo.)
- **Contraataque de la pasiva avanzada del 荆棘盾兵** (golpe de más del 30 % de la vida): **solo al enemigo que pegó**
  (no es un estallido del escudo).

### 前线装甲 en tiempo real (fase 10), respuestas del 2026-11-22

- **Stats** (S1, solo para el 前线装甲): **fijos, los del PDF**: al hacer el 转职, vida, ataque y defensa base pasan a
  ser **100 / 45 / 100** (como 虎杖 y 拳脚武师), en vez de los % de 转职数值改动 (−20 / −20 / +50 %). Los extras
  (amuletos…) se quedan. El 荆棘盾兵 y los demás, cuando toque cada uno.
- **Pasiva avanzada** (S3): **manda el PDF**: por encima de **150** de defensa, **cada 15** → +1 % de daño hecho
  (en eljuego.py y descripciones_habilidades.json, 200 / 10).
- **Efecto de líder**: cuenta **su defensa de combate** en ese momento (con las capas de su pasiva 1), así que sube y
  baja durante el combate; solo las decenas completas por encima de 150.
- **Escudo**: **15 s, como el 坦克**: cualquier escudo que gane vuelve a empezar los 15 s; al acabarse se va entero
  (en eljuego.py no se acaba).
- **Habilidad 1 sin carga** (蓄力冲击: escudo, 25 de energía y el golpe «el turno siguiente»): el turno siguiente es
  **al acabar su enfriamiento** («等冷却好了就算一回合»). Entonces queda listo y **el golpe se suelta eligiendo un
  enemigo al alcance** (no es automático; no gasta energía); soltarlo gasta la acción y empieza otro enfriamiento.
  Mientras no lo suelta, **puede dejarlo cargado** (esperar sin límite) **o moverse, y entonces pierde la carga**. No
  puede hacer otra cosa (ni básico, ni habilidad 2, ni definitiva, ni pociones).
- **Con cargas de la habilidad 2** (勾践式): solo la 1 (soltarlas contra un enemigo al alcance) o la 2 (seguir
  cargando), como en eljuego.py: ni básico, ni definitiva, ni pociones, y **tampoco moverse**.
- **Definitiva** (憋坨大的): **no entra en enfriamiento**; durante **7 s** la habilidad 1 golpea al momento sin gastar
  energía y la 2 carga 2 veces de golpe (después de cualquiera de las dos, enfriamiento). En esos 7 s **puede hacer
  cualquier cosa** (básico, moverse…), pero entonces **pierde el efecto**. Si pasan los 7 s sin usar nada, **se pierde
  el efecto y sigue listo** (sin enfriamiento).
- **Escudo de la definitiva**: **sustituye al que tenga** (descripción nueva: «护盾不叠加,重新使用会覆盖之前的护盾»; en
  eljuego.py se suma). El de la habilidad 1 sí se suma.
- **格挡** (pasiva 2): vale **mientras haya carga**: desde que usa la habilidad 1 hasta que suelta (o pierde) su golpe
  —enfriamiento y espera incluidos— y mientras tenga cargas de la 2. No durante los 7 s de la definitiva.

### 狂战士 en tiempo real (fase 10), respuestas del 2026-11-23

- **Stats** (S1, para el 狂战士): **fijos, los del PDF**: al hacer el 转职, vida, ataque y defensa base pasan a ser
  **200 / 50 / 30** (como el 前线装甲), en vez de los % de 转职数值改动 (+100 / +25 / −50 %: 200 / 75 / 22,5). Los extras
  (amuletos…) se quedan y la vida actual sube lo mismo que la máxima.
- **Pasiva avanzada**: **manda el PDF**: por cada **10 completos** de vida que le falten, **+1 de ataque y +1 de
  velocidad** (en eljuego.py y descripciones_habilidades.json, solo ataque: se corrige el JSON en los tres idiomas).
- **Habilidad 1** (燃起来了！): el +ataque dura **15 s** desde que la usa, con todos los ataques que quepan (manda la
  descripción, «持续15秒»; en eljuego.py, sus 2 ataques siguientes). Usarla otra vez **recalcula el bono y vuelve a
  empezar los 15 s** (no se acumula, como en eljuego.py).
- **Velocidad que cambia en pleno combate**: el enfriamiento que está corriendo **cambia al momento**: lo que le falta
  se ajusta a la velocidad nueva, como una barra que se llena más deprisa (con 2,5 s por delante a velocidad 100, si
  pasa a 125 le quedan 2 s).
- **Efecto de líder** («+1 de ataque y +1 de velocidad por cada 20 de vida que les falte a sus compañeros»): **cada
  compañero por separado**, en veintenas completas de lo que le falta ahora (15 y 15 → nada; 25 y 25 → +2 y +2), y
  **solo los que siguen en pie** (al caer, deja de contar). Sube y baja durante el combate.
- **Aviso del robo de vida** (definitiva, «>> 吸血恢复了X点生命值！»): «nunca saltará en la interfaz de usuario»; si se
  hace, **solo en modo de prueba (desarrollador)**, para comprobar que ha robado bien. Va por una señal de depuración,
  como la frase de contramedida de la IA, no por el registro del jugador.

### 重装骑士 en tiempo real (fase 10), respuestas del 2026-12-01

Tres contestadas con AskUserQuestion (专一, el % de la forma y la IA de nivel 5, con un cambio suyo en los valores); lo
demás, propuestas de Claude que el usuario no cambió.

- **Stats** (S1): **fijos, los del PDF**: al hacer el 转职, vida, ataque y defensa base pasan a ser **80 / 100 / 100**
  (como el 前线装甲 y el 狂战士), en vez de los % de 转职数值改动 (−25 / +30 / +30 %: 75 / 78 / 58,5 desde el 战士). Los
  extras se quedan y la vida actual baja lo mismo que la máxima (100 → 80; mínimo 1).
- **Formas** (S3): **防御形态**: ataque −50 %, defensa **+75 %** (el PDF; en eljuego.py, +50 %), velocidad −20 %, odio
  +20 %. **攻击形态**: ataque **+75 %** (cambio del usuario: en eljuego.py y en el PDF, +50 %), defensa −50 %, velocidad
  +20 %, odio −20 %. Se corrige descripciones_habilidades.json en los tres idiomas (la frase de la pasiva avanzada, en
  los 6 niveles, con la velocidad y el odio).
- **Sobre qué va el % de ataque y defensa de la forma**: **como eljuego.py**: sobre todo el ataque o la defensa (base +
  extras), con 专一 sumado al % de la forma: (base + extras) × (1 + %). Así van los otros % de clase del port (pasiva 1
  del 前线装甲, habilidad 2 del 荆棘盾兵); se revisarán todos juntos con la fórmula nueva de stats (基础加成 / 额外加成).
  (El ejemplo del PDF, en «Fórmula de los stats», lo calcula solo sobre la base.)
- **Velocidad y odio de la forma**: velocidad ×0,8 / ×1,2 (100 → 80 / 120); odio base ×1,2 / ×0,8 (100 → 120 / 80), con
  su tope (×3) y su mínimo (50 %), como el líder 荆棘盾兵 (L2). Con un 荆棘盾兵 líder, uno encima del otro (100 × 1,2 ×
  0,8 = 96). Si cambia de forma mientras se enfría, lo que le queda se ajusta al momento (como el 狂战士).
- **专一** (pasiva 1, «切换形态后的下一个回合», 20 s): los 20 s **empiezan al cambiar de forma** (como en eljuego.py, el
  bono cubre el turno siguiente de quien actúe). +X % al stat de la forma nueva (defensa al pasar a 防御形态, ataque al
  pasar a 攻击形态), sumado al % de la forma; volver a cambiar en esos 20 s vuelve a empezar la cuenta con el stat de la
  forma nueva.
- **举盾** (habilidad 1, 防御形态): como el 坦克: escudo con tope, 25 de energía y 15 s; cualquier escudo que gane vuelve a
  empezar los 15 s. Al cambiar de forma el escudo se queda (eljuego.py: «护盾保留») y sigue contando.
- **转守为攻** (habilidad 2, 防御形态): como la habilidad 2 del 坦克 en tiempo real, con **5 s**: el primer golpe de
  cualquier enemigo que le haga daño en esos 5 s lleva −X % (sumado a sus otras reducciones; tope 95 %) y, si sigue en
  pie, pasa a 攻击形态. Sin daño en 5 s, se pierde sin cambiar de forma (el aviso del original, en segundos). Sin coste;
  no se puede volver a usar mientras está preparada (como en eljuego.py).
- **不倒城墙** (definitiva, 防御形态): −X % de daño recibido durante **15 s** (en eljuego.py, 3 turnos del enemigo); gasta
  toda la energía; cambiar de forma la acaba (con su aviso); usarla otra vez mientras dura vuelve a empezar los 15 s.
- **Golpes del 攻击形态** (大力打击, 转攻为守, 全力打击): contra un enemigo al alcance, como en eljuego.py: 大力打击 necesita
  25 de energía y la gasta solo si acierta; 转攻为守 no cuesta nada y solo pasa a 防御形态 si acierta; 全力打击 deja la
  energía a 0 solo si acierta. En 防御形态, las tres habilidades son sobre sí mismo.
- **快充** (pasiva 2): el básico que acierta da +X de energía. **Cada combate empieza en 防御形态**, y las habilidades 1–3
  llevan el nombre de la forma de ahora (avisos y botones).
- **Efecto de líder**: en 防御形态, +15 % sumado al 造成伤害加成 de cada compañero en pie (tope de siempre, 100 %), en sus
  golpes (no en el daño extra —devolver, estallidos—, que no lleva bonos); en 攻击形态, −15 % sumado a su 受到伤害减免
  (tope 95 %). Cambia en el acto al cambiar él de forma (también en mitad del golpe de un enemigo). Él no lo recibe; si
  cae, se acaba. Estado de los compañeros: «队长效果:造成的伤害+15%» / «队长效果:受到的伤害-15%».
- **IA de nivel 5** contra él: **se deja para la fase 11** (la IA de ahora solo le ve el básico). Las reglas del original
  (玩家最强一击, 主动对策, 对策检查 y sus frases) quedan apuntadas en `MIGRACION.md` para cuando se rehaga la de todas las
  clases con las habilidades enemigas nuevas.

### 虎杖悠仁 (gagagugu) en tiempo real (fase 10), respuestas del 2026-12-02

El usuario aceptó todas las propuestas de Claude sin cambios (S2, P8, G1–G11) y contestó cuatro preguntas con AskUserQuestion
(en una no eligió la recomendada: los 2 s son de tiempo de juego). Lo de eljuego.py es del 虎杖 viejo (esquiva, energía, básico
con crítico seguro): manda la descripción nueva de descripciones_habilidades.json.

- **Stats** (S2): **manda el PDF**: al hacer el 转职, vida **125**, ataque 50 y defensa 50, fijos (转职固定数值 de datos_atb.json);
  crítico 10 y daño crítico 150, de datos_juego.json.
- **Nombre** (P8): **gagagugu**, igual en zh, es y en, en todo lo que ve el jugador, también en los textos que ya lo nombran con
  名(); las claves internas (虎杖悠仁_…) no cambian.
- **Críticos** (G1): todos sus golpes pueden ser críticos (básico, 右拳 y cada golpe de la definitiva) y todos activan la pasiva
  avanzada. descripciones_habilidades.json corregido: «暴击率从10开始».
- **El 20 % de la vida del enemigo** (G2): se suma al daño del golpe antes del crítico y de la defensa, con la vida de justo antes
  del golpe (la que tiene, en el básico; la que le falta, en el 右拳).
- **右拳** (G3): sin coste; sus +10 de energía, como los del básico, solo si acierta.
- **赝拳** (G4): gasta la acción y su energía; el próximo golpe (básico, 右拳 o el primero de la definitiva) acierta y es crítico
  seguro, y ese crítico solo cura; preparado, no se vuelve a usar (aviso, sin gastar nada); se pierde al acabar el combate.
- **Pasiva 1** (G5): en todos sus golpes, como en eljuego.py (la tirada antes de la del acierto; el aviso en el registro). Se
  salta solo la defensa: que el daño verdadero se salte también el escudo (R5) irá con todo el daño verdadero a la vez.
- **Pasiva 2** (G6): cada 5 s de juego desde que empieza la batalla, sin condiciones (en eljuego.py, solo si no le habían dado
  ese turno).
- **Pasiva avanzada** (G7): como en eljuego.py con los números nuevos (cura el 20 % de lo que le falta, crítico ×1,25 hasta 95,
  daño crítico +25 hasta 400, +10 de energía; para toda la partida); el combate nuevo (×0,8 con mínimo 1; −10 con mínimo 150)
  baja el crítico también en el primero tras el 转职 (10 → 8).
- **Avisos que solo dicen números** (G8): las curaciones y los cambios del crítico, solo en depuración.
- **Definitiva** (G9, G10 y las cuatro preguntas): activarla contra un enemigo al alcance ya da el primer golpe; cada toque
  siguiente, otro golpe al mismo enemigo. Se puede usar con **20 o más** (descripción corregida: «能量≥20»); cada golpe necesita
  tener 20 y los gasta **solo si acierta** (un golpe fallado cuenta igual como uno de los cinco); la energía de sus críticos de
  en medio cuenta para los siguientes; como mucho 5; el quinto acierta y es crítico seguro. Mientras se puede pulsar, el tiempo
  del combate va a **¼** de lo que iba (S5; sobre el multiplicador del jugador) durante **2 s de tiempo de juego, en total**
  desde que la activa (8 s de verdad a ×1). Se acaba al dar el quinto, al no tener energía para otro, al caer su enemigo o a los
  2 s; mientras dura, no se mueve ni hace otra cosa (a los demás personajes sí se les puede mandar); su enfriamiento empieza al
  acabar.
- **Efecto de líder** (G11): cuentan los compañeros de este combate desde que caen; el tope es el 95 de su pasiva y cada punto de
  crítico por encima da +10 de daño crítico; ese daño crítico de más no tiene el tope de 400 (va aparte de la pasiva). Su estado
  enseña lo que gana de verdad: «队长效果:暴击率+X,暴击伤害+Y».
- **IA de nivel 5** contra él: para la fase 11 (lo dijo el usuario en el prompt de la conversación); la de ahora le ve el básico
  con su 20 %.

### 拳脚武师 en tiempo real (fase 10), respuestas del 2026-12-04

El usuario contestó con AskUserQuestion cuatro preguntas (tres, distintas de la recomendada: los 2 s cuentan en total, si no
pulsa remata solo y las capas del líder se quedan si cae) y una de seguimiento. Lo demás son las propuestas de Claude (S1, Q1,
Q2, Q4, Q6–Q8, Q10, Q11), que el usuario contesta solo si las cambia. Lo de eljuego.py (拳脚武师出招(), 拳脚武师大招(),
拳脚武师锁住了(), 大招能用(), 回合结束(), 清空战斗状态(), 战斗状态文字()) coincide con descripciones_habilidades.json salvo
donde se dice.

- **Stats** (S1): los de eljuego.py, que ya eran fijos: al hacer el 转职, vida 70, ataque 30, defensa 65, crítico 20 y daño
  crítico 150; sin energía (el 转职 la deja a 0 y el básico no da). Velocidad 120, movimiento 10, alcance 10, odio 90.
- **Golpes** (Q1), como en eljuego.py: 寸拳 (básico), % del ataque, no puede ser crítico; 拳打 / 脚踢, % del ataque + la pasiva
  1 (% del ataque × las capas de【连招】de antes del golpe), pueden ser críticos; 拳脚并用, % del ataque × capas + la pasiva 2
  (% de la vida que le falta al enemigo antes del golpe), puede ser crítico. Nada gasta ni da energía.
- **El combo** (Q2, S5): un 拳打 / 脚踢 crítico (+1 capa, cambia de postura) lo deja listo, sin enfriamiento, y el tiempo del
  combate va a **¼**. Lo acaban, con el enfriamiento y el【连招】a 0: un 拳打 / 脚踢 sin crítico (fallar también cuenta), el
  拳脚并用, el 寸拳 y el remate automático.
- **Tiempo para pulsar** (Q3): **2 s de tiempo de juego en total**, desde el primer crítico (8 s de verdad a ×1). Si se acaban
  sin que haya acabado el combo, **sale solo el 拳脚并用** con las capas que tenga: contra el último enemigo al que pegó si
  sigue vivo y a su alcance; si no, contra el **más cercano a su alcance** (a igualdad, el que salió antes); sin nadie a su
  alcance, el combo se pierde. Luego, su enfriamiento.
- **En mitad del combo** (Q4): el golpe de su postura (con menos de 4 capas), el 拳脚并用 o el 寸拳 (este acaba el combo sin
  remate: el original deja el básico aunque la descripción diga «4层以后只能放【拳脚并用】»); no se mueve; a los demás
  personajes se les puede mandar.
- **Objetivo** (Q5): cada golpe del combo, a cualquier enemigo a su alcance; si cae al que pegaba, el combo sigue contra otro.
- **Posturas** (Q6): cada combate empieza en【拳】; solo cambia con un crítico de 拳打 / 脚踢; al acabarse el combo **no** vuelve
  a【拳】; solo se ofrece la habilidad de su postura (con 4 capas, ninguna de las dos).
- **Efecto de líder** (Q7, Q8): cada golpe que acierta de cualquiera del equipo, **él incluido**, pone una capa en el enemigo
  al que da (en un área, a cada uno; también si lo para entero su escudo); el daño que no es un golpe (devolver, estallidos),
  no. −10 % de la defensa por capa, sumadas, hasta 3 (−30 %); vale desde el golpe siguiente; una cuenta de 5 s por enemigo
  que vuelve a empezar con cada golpe, y al acabarse se van todas, sin aviso. La defensa baja para todo lo que la mira, y las
  capas salen en el estado del enemigo. **Si cae el líder** (Q9), las que ya hay **siguen hasta acabarse sus 5 s**; solo
  dejan de ponerse nuevas.
- **Números** (Q10): 技能 de datos_atb.json (连招时间流速 0,25 y 连招点击秒数 2) y 队长效果 (每层防御力降低 10, 持续秒数 5,
  最多层数 3). El tope de 4 capas ya tiene clave (拳脚武师_最多连招).
- **Textos** (Q11): los del original que hablan de turnos pasan a textos nuevos en tiempo real (zh/es/en); los demás, los del
  original. descripciones_habilidades.json gana los 2 s y el remate automático en la frase de la pasiva avanzada.
- **IA de nivel 5** contra él: para la fase 11; la de ahora solo le ve el 寸拳.

### 商人 nuevo y regla de la suerte y el oro extra del líder (mensaje del usuario del 2026-12-05)

El usuario los mandó por el chat el 2026-12-05, en chino, en el mismo mensaje; van tal cual. El 商人 nuevo sustituye al de
eljuego.py, como pasó con el gagagugu: sus habilidades viejas (pagar con oro, oro temporal, escudo de 10 s, pociones y
amuletos de más en la tienda, devolver oro) desaparecen; de eljuego.py quedan sus stats (职业初始数值), menos la energía del
básico (15 en vez de 25). Su fila de la tabla de personajes y su efecto de líder (arriba) no cambian. Las dudas y sus
respuestas irán en «商人 en tiempo real (fase 10)».

```text
新版的商人：
* 普通攻击：造成40~80%攻击力的远程伤害，获得15能量
* 技能1：对攻击距离内的一名队友造成15~40点生命值+自身10~20%最大生命值。消耗25能量
* 技能2：对攻击距离内的一名敌方单位造成50~100%攻击力的伤害并使其眩晕1~2秒（眩晕期间冷却暂停，无法行动）。消耗30能量
* 大招：对对攻击距离内的一名敌方单位施加“悬赏”效果，持续至目标死亡。拥有“悬赏”的目标受到的伤害+10~20%，死亡时获得10~25金币。再次释放会移除上一个拥有“悬赏”的“悬赏”效果并对最新目标施加“悬赏”。消耗100能量
* 被动1：对队友释放技能1时会减少其25~50%当前冷却。
* 被动2：拥有“悬赏”的目标每次受到伤害会眩晕0.1~0.5秒。
* 进阶被动：每3秒获得5能量
技能名字你可以重新取，或者合适的话使用之前的名字也可以。
```

Regla nueva para todo el juego (mismo mensaje):

```text
幸运 和 获得额外金币加成 这两个数值仅队长能拥有，其余角色无法触发。比如队伍里面战士时队长，商人是队员。尽管商人的幸运 和 获得额外金币加成数值更高，但还是会取战士的幸运 和 获得额外金币加成 数值。同样，幸运药水谁喝了都只会对队长生效。
```

O sea: la suerte (幸运) y el oro extra (获得额外金币加成) solo cuentan los del líder; los de los demás no valen para nada. Con
un 战士 de líder y un 商人 de compañero, aunque el 商人 tenga más, se usan los del 战士. La poción de suerte, la beba quien la
beba, solo le vale al líder. (En eljuego.py había un solo personaje, así que es un cambio del usuario.)

### 商人 en tiempo real (fase 10), respuestas del 2026-12-05

El usuario contestó las cuatro preguntas con AskUserQuestion (en las cuatro, distinto de la recomendada) y no cambió las
propuestas N1–N16. Lo que cambian sus respuestas va dentro de cada punto, marcado **(respuesta)**; arriba, sus cuatro respuestas:

- **进阶被动** (pregunta 1): «no tiene 准进阶，al comprarlo ya es 进阶。»: el 商人 no tiene 准进阶; su mejora se compra una vez y ya
  es el 进阶 (el 进阶被动 nuevo, +5 de energía cada 3 s). El 准进阶 viejo (oro +25 %, 30 G) y los efectos del 进阶 viejo (oro +25 %,
  suerte +7, calidades bajas ÷2) desaparecen. En combate vale solo si está comprado (en eljuego.py, 商人进阶被动解锁). Su precio,
  con el 锻炼 (fase 13): en eljuego.py eran 30 G el 准进阶 y luego 50 G el 进阶.
- **Aturdir** (pregunta 2): **se queda el más largo**: varios aturdimientos nunca se suman; uno nuevo solo cuenta si dura más
  que lo que le queda al de ahora, esté enfriándose o listo (no la regla del 石拳, H38, que suma en enfriamiento).
- **Revivir** (pregunta 3): **solo cuentan las caídas de antes**: 50 + (caídas del equipo en ese combate antes de la suya) × 25:
  la primera, 50 G; la segunda, 75 G…
- **技能1** (pregunta 4): **también a sí mismo, y con el 被动1 también para él** (escrito por el usuario en «Other»).


- **N1. Stats**: los de eljuego.py (`商人()`: vida 80, ataque 45, defensa 45, acierto 85, crítico 5, daño crítico 150, suerte 3,
  oro extra 25 %, 20 monedas), con **15 de energía por básico** (no 25); velocidad 90, movimiento 10, alcance 20, odio 110 (la
  tabla). Lo nuevo (los 15, la tabla de niveles, los nombres) va a `datos_atb.json`; `datos_juego.json` no se toca.
- **N2. Niveles 0–5**, con la regla del gagagugu (activas, en línea recta de X a Y; pasivas, 0 en el nivel 0 y de X a Y del 1
  al 5): básico 40 / 48 / 56 / 64 / 72 / 80 %; 技能1 15 / 20 / 25 / 30 / 35 / 40 + 10 / 12 / 14 / 16 / 18 / 20 % de la vida
  máxima del 商人; 技能2 50 / 60 / 70 / 80 / 90 / 100 % y 1 / 1,2 / 1,4 / 1,6 / 1,8 / 2 s; 大招 +10 / 12 / 14 / 16 / 18 / 20 % y
  10 / 13 / 16 / 19 / 22 / 25 de oro; 被动1 0 / 25 / 31,25 / 37,5 / 43,75 / 50 %; 被动2 0 / 0,1 / 0,2 / 0,3 / 0,4 / 0,5 s. Fijos:
  技能1 25 de energía, 技能2 30, 大招 100 (la energía llena, como las otras definitivas), 进阶被动 5 cada 3 s.
- **N3. Básico «远程»**: a lo que tenga a su alcance 20 (dos casillas en línea o la diagonal de al lado); puede ser crítico; sus
  15 de energía, solo si acierta (como todos los básicos); no pierde con la distancia (H12: no lo dice); y nada lo tapa: se
  puede pegar por encima de otra unidad (C11; el campo ya lo hace así).
- **N4. 技能1 = curar** («恢复» en el chino del JSON; «cura» / «heals»): 15~40 + 10~20 % de la vida máxima **del 商人**, sin
  pasar de la del compañero; la sube el bono de curación del que la recibe (la pasiva 2 del 狂战士). A un compañero en pie a su
  alcance (20), **él incluido (respuesta)**. No falla, no es crítico y no es un golpe (no sube el odio ni pone capas del 拳脚武师).
  Gasta 25 de energía (sin ellos no se ofrece) y la acción. Se puede usar aunque el compañero tenga la vida llena (por el 被动1).
  En el registro, la línea de usarla; lo curado, solo en depuración (como las curaciones del gagagugu, G8).
- **N5. 被动1**: le quita al compañero que cura el 25~50 % de lo que le queda de enfriamiento en ese momento (4 s por delante,
  con el 50 %, → 2 s); si ya está listo, nada. Solo con el 技能1. **Con él mismo también (respuesta)**: a él le quita ese % del enfriamiento que empieza al acabar la acción. Sin línea propia en el registro (en depuración, sí).
- **N6. 技能2**: golpe de 50~100 % a un enemigo a su alcance, que puede fallar y ser crítico; como los demás golpes con coste de
  eljuego.py (刺客技能1()), necesita 30 de energía y **solo los gasta si acierta**. Si acierta (aunque su escudo pare el golpe
  entero), lo aturde 1~2 s, con una línea en el registro; si falla, nada.
- **N7. Aturdir (眩晕)**, un solo mecanismo en la `Unidad`, para los dos bandos (el 石拳 lo usará en la fase 11):
  «冷却暂停，无法行动» = mientras dura, **su enfriamiento no baja y no puede hacer nada** (un enemigo no actúa; un personaje no
  recibe órdenes: ni habilidades, ni pociones, ni moverse). Lo demás que cuenta segundos sigue (嗜血, el enfriamiento de 变硬,
  las capas…). **Varios no se suman: se queda el más largo (respuesta)**. Es tiempo de juego fijo: no cambia con la velocidad (sí con el multiplicador y el tiempo lento, como todo). En
  su estado, «眩晕(还剩X秒)». Esto cambia una propuesta mía del 石拳 (`ENEMIGOS.md`: «el
  1,5 s que se suma al enfriamiento se ajusta con la velocidad»): parado, ya no se ajusta. Qué hace con las acciones de varios
  toques de los personajes (gagagugu, 拳脚武师, 前线装甲), con la fase 11.
- **N8. 大招 (悬赏)**: a un enemigo vivo a su alcance; no falla y no es un golpe (no hace daño, no sube el odio, no pone
  capas); gasta los 100. Un 悬赏 por 商人: usarla en otro se lo quita al de antes; en el mismo, lo deja igual y gasta. Dura
  hasta que muere el enemigo o acaba el combate. Mientras: **+10~20 % a todo el daño que le hacen los personajes** —golpes y
  daño extra (devolver, estallidos), también el verdadero—, sumado al bono de daño de cada golpe (tope de siempre, 100 %); lo
  ve también la IA de ahora (como la defensa rota). Estado del enemigo: «悬赏:受到的伤害+X%». Al morir, lo mate quien lo mate
  (también con daño extra): el oro a la bolsa del equipo (N14), con el oro extra del líder (N15), redondeado como 获得金币(),
  con una línea en el registro (es una recompensa, no un número de comprobación).
- **N9. Si cae el 商人**, su 悬赏 **sigue** hasta que muere el enemigo, con todo (daño de más, 被动2 y oro): lo ganado no se
  pierde (como las capas del 拳脚武师 líder). Sus números son los de sus niveles (no cambian en combate).
- **N10. Enemigos que no mueren «normal»** (fase 11): caer cuenta como morir aunque luego reviva (惧): se cobra el oro y se va el
  悬赏; el 恨 se parte en trozos sin 悬赏; a los 虚体 (影子怪, 怒, 哀) no se les puede elegir, así que no les llega. El jefe de
  una derrota de guion no baja de 1: no paga.
- **N11. 被动2**: cada vez que el enemigo con 悬赏 recibe daño de un personaje —cada golpe que acierta, aunque lo pare su
  escudo; cada golpe de una definitiva de varios; el daño extra (devolver, estallidos)— se aturde 0,1~0,5 s (N7). Un golpe
  fallado no. Sin línea en el registro (se ve en su estado; en depuración, sí).
- **N12. 进阶被动** (+5 de energía cada 3 s): es la línea 7 de su fila del JSON (la que hoy es su 准进阶, «获得的金币+25%»). Cuenta
  cada 3 s de juego desde que empieza la batalla (como la pasiva 2 del gagagugu), también enfriándose o aturdido; caído, no;
  sin aviso (se ve en la barra). **Se compra una vez y ya es el 进阶; no hay 准进阶 (respuesta)**.
- **N13. Nombres** (zh / es / en): 技能1 **人身保险** (el viejo de su habilidad 2: «Seguro de Vida» / «Life Insurance»); 技能2
  **砸钱** (el viejo de su habilidad 1: «Lluvia de Dinero» / «Make It Rain»); 大招 **悬赏令** («Se Busca» / «Wanted»; el efecto,
  悬赏: «Recompensa» / «Bounty»); 被动1 **快速理赔** («Pago Exprés» / «Fast Payout»); 被动2 **赏金猎人** («Cazarrecompensas» /
  «Bounty Hunter»). El básico y el 进阶被动, sin nombre, como en las demás. 贷款, 不限量供应 y 返点 desaparecen.
- **N14. El oro en combate: una bolsa para todo el equipo** (eljuego.py tenía una, con un solo personaje; el PDF no da una a cada
  uno): el del 悬赏 entra en ella y de ella se paga revivir. Hasta la partida (fase 13), el combate recibe la bolsa con la que
  empieza y avisa cuando cambia; las `monedas` de cada personaje se juntarán en la fase 13 (y entonces, con cuánto empieza la
  partida de un equipo).
- **N15. Regla del líder**: ya, lo que pide el combate: el oro extra que se aplica es el del líder (el del 悬赏). **Si cae el
  líder** en el combate, **siguen contando los suyos** (sigue siendo el líder; no es un efecto de líder que se apague). Sin líder
  (solo en las pruebas), los del primero del equipo. La suerte aún no la usa nada. A las fases 12–13, anotado en el «Plan» de
  `MIGRACION.md`: la poción de suerte (la beba quien la beba, al líder), joyas y talentos con suerte u oro extra (solo cuentan en
  el líder), los sorteos (幸运调整权重() con la suerte del líder), todo 获得金币() (recompensas, eventos: el oro extra del líder)
  y la pantalla (enseñar solo los del líder).
- **N16. Efecto de líder (revivir pagando)**:
  - durante **3 s de juego** tras caer un compañero (no el propio líder), si el líder 商人 sigue en pie y lo tiene desbloqueado,
    se puede pagar de la bolsa del equipo (50 + caídas del equipo **antes de la suya** × 25) G **(respuesta)** para revivirlo con el 50 % de su vida
    máxima; no gasta la acción del líder (aunque se esté enfriando o esté aturdido); cada compañero, como mucho 2 veces por
    combate; sin oro bastante, no se ofrece; si caen dos, cada uno con sus 3 s; si cae el líder en esos 3 s, ya no;
  - en la pantalla, un botón por cada uno («复活{队友}({X}G)», con los segundos que quedan); el tiempo no se para; si con una
    caída ya no queda nadie en pie, se pierde en el acto;
  - al caer, como hoy: sale del campo, se olvida su odio y se acaba lo que llevaba a medias (el combo del 拳脚武师, la definitiva
    del gagagugu). Al revivir vuelve a la casilla donde cayó o, si está ocupada, a la libre más cercana; con la energía que
    tenía; con su estado de clase limpio, como al empezar un combate (sin capas ni escudo; el 重装骑士, en 防御形态), pero sin lo
    que cambia de un combate a otro (el crítico del gagagugu no baja); y con el enfriamiento entero, como al empezar la batalla.
    Cuenta otra vez como en pie para todo (efectos de líder, odio). Una línea en el registro.
- **IA de nivel 5** contra él: para la fase 11, como con las otras clases (la de ahora solo le ve el básico).

### Reglas de combate que salen de las habilidades enemigas (respuestas del 2026-11-29 y del 2026-12-01)

El detalle está en `ENEMIGOS.md` («Habilidades propias»); aquí, solo lo que vale para todo el combate:

- **Daño verdadero** (H27, R5, R6): se salta la defensa **y el escudo**, en los dos bandos; las reducciones de daño sí
  le valen. Hasta ahora, como en eljuego.py, el escudo lo paraba: cambio anotado en `MIGRACION.md` («Cambios del usuario
  respecto a eljuego.py»), sin programar todavía.
- **Áreas y contagios de los monstruos** (H25, H26, R7; también 突刺): dan solo a personajes y no fallan.
- **Aturdir** (眩晕, del 魔将「石拳」; H37, H38): 1,5 s. En enfriamiento, se suman al que está corriendo; listo, 1,5 s sin
  poder hacer ninguna acción (otro golpe vuelve a empezar el 1,5 s). **Cambiado el 2026-12-05** con el 商人 (pregunta 2 y la
  estructura aprobada): un solo mecanismo para todo el juego, «冷却暂停，无法行动»: mientras dura, el enfriamiento se para y no se
  puede actuar; **varios no se suman, se queda el más largo**, esté enfriándose o listo. El 石拳 lo usará así en la fase 11.
- **Cómo se gana con 影子怪** (normal del capítulo 3; H45, R8, R10): no recibe daño (虚体) y cuenta como muerto en cuanto se
  mete en alguien (附身 en un monstruo, 潜入 en un personaje); sus efectos siguen. Si muere el último de los demás monstruos
  y quedan 影子怪 sueltos, mueren solos y se gana. Cambia la victoria de `CombateATB` (hoy: ningún enemigo vivo) y los
  encuentros (abajo). Sin programar.
- **Curaciones enemigas** (H2, H43): la regla es orientativa: pesan más desde el capítulo 6, pero antes también puede
  haberlas (la primera, el 邪恶祝福 del 魔神信徒, del capítulo 3).
- **Los 眷属** (jefes de los capítulos 3–5; H50–H59 de `ENEMIGOS.md`, 2026-12-02): el 怒 posee a un personaje, que pasa al
  bando de los monstruos y lo maneja la IA con todas sus habilidades (su efecto de líder se apaga); **si posee al último
  personaje que controla el jugador, se pierde el combate**. El 哀 posee monstruos y muere cuando no queda ningún otro. El
  惧 son cuatro unidades que reviven a los 15 s de caer si no están las cuatro muertas a la vez. El 恨 se parte al morir en
  trozos que, si siguen vivos a los 15 s, se juntan y lo reviven. Cambian la victoria y la derrota de `CombateATB` y los
  encuentros (el 惧 sale como cuatro). Sin programar.

## Encuentros: cuántos enemigos salen (respuestas del 2026-11-20)

Lo que dijo el usuario va tal cual. Lo que pasa entre el primer piso y el último lo dejó decidir a Claude
(«el progreso entre probabilidades y cantidad de aparición entre pisos decídelo tú»): va marcado **(mío)**.

- **(mío) Avance en el capítulo**: `t = (piso − primer piso del capítulo) / (último − primero)`, de 0 en el
  primer piso que se juega a 1 en el último. Vale igual para los capítulos que suben, los 第九章 (que bajan)
  y el 第八章 (pisos 11–21 del juego).
- **Combate normal**: en el primer piso, 1 (50 %), 2 (25 %), 3 (15 %), 4 (10 %), y nunca de 5 a 8; en el último,
  5 (50 %), 6 (25 %), 7 (15 %), 8 (10 %), y nunca de 1 a 4.
  **(mío)** Entre medias, los mismos % sobre cantidades que suben de una en una: desplazamiento = redondeo de
  4·t.

  | Pisos desde el primero | Cantidades (50 / 25 / 15 / 10 %) |
  |---|---|
  | 0–1 | 1, 2, 3, 4 |
  | 2–3 | 2, 3, 4, 5 |
  | 4–6 | 3, 4, 5, 6 |
  | 7–8 | 4, 5, 6, 7 |
  | 9–10 | 5, 6, 7, 8 |

- **Combate de élite**: como mucho 4. Cantidad en todos los pisos: 1 (50 %), 2 (25 %), 3 (15 %), 4 (10 %).
  Cada enemigo es élite con un % que depende de cuántos salen: en el primer piso, con 2 → 60 %, con 3 → 25 %,
  con 4 → 15 %; en el último, 2 → 15 %, 3 → 25 %, 4 → 60 %. Siempre hay al menos 1 élite (si sale 1, es élite).
  **(mío)** Entre medias, cada % en línea recta con t. Si en el sorteo no sale ninguna élite, una al azar pasa
  a serlo.
- **Combate de jefe** (todos los jefes: el de la sala 9, el jefe final del capítulo y el improvisado de la
  sala 3): el jefe y su escolta. En el primer piso, escolta normal (75 %) de 1 (50 %), 2 (25 %), 3 (15 %),
  4 (10 %), o de élite (25 %) de 1 (70 %), 2 (30 %). En el último, normal (25 %) de 1 (10 %), 2 (15 %),
  3 (25 %), 4 (50 %), o de élite (75 %) de 1 (30 %), 2 (70 %). **(mío)** Entre medias, cada % en línea recta.
- **(mío) Qué es cada uno**, como en el original: el normal es un 小怪 del capítulo al azar (sus nombres, en
  `ENEMIGOS.md`); la élite, «精英» + un normal, con la subida de élite (精英数值提升最少/最多) y sus habilidades
  sorteadas como 精英怪; el jefe, con la subida de jefe (y la del jefe final del capítulo) y su nivel de IA.
- Dónde: cualquier casilla libre de las 2 últimas columnas (2×2 para 魔神 y 天神).
- **影子怪** (2026-12-01, R8 de `ENEMIGOS.md`): nunca salen solos. Si el sorteo de un combate solo saca 影子怪, uno se cambia
  por otro normal del capítulo al azar (**(mío)** con el mismo papel: si era la élite, la élite es el nuevo). Sin
  programar (`atb/encuentros.gd`).

## Dudas abiertas

Agrupadas por la fase que bloquean (ver el plan en MIGRACION.md).

**Para el núcleo ATB (tiempo, campo, movimiento)**: ninguna bloquea la fase 7.
- C4. El reloj del PDF («某些关卡则为倒计时»): ¿hay combates con límite de tiempo? ¿Qué pasa al llegar a 0?
- C9. 2×2 de 魔神 y 天神: ¿cómo cuentan la distancia y el alcance (desde su casilla más cercana)?
- ~~C11. Con alcance 20, ¿se puede pegar por encima de una unidad que está en medio?~~ **Contestada el 2026-12-05** con el 商人 (N3):
  sí, nada lo tapa (como ya hacía el campo).

**Para el odio y el equipo**
- T1–T4 y E1–E3: contestadas el 2026-11-21 (ver «Respuestas del usuario»).

**Para los efectos de líder de la fase 9 (las clases que pasan a tiempo real: 坦克, 荆棘盾兵, 刺客)**: contestadas el
2026-11-21 (ver «Respuestas del usuario», «Efectos de líder y tiempo real… (fase 9)»).
- L1. 坦克 (se queda el 25 % del daño que reciben los compañeros; ejemplo del PDF: el enemigo hace 100 → el
  compañero recibe 75 − defensa y el 坦克 25 − defensa): ¿se reparte después del acierto y del crítico, y cada
  parte pasa por la defensa, las reducciones y el escudo de quien la recibe? ¿Su parte cuenta como «recibir
  daño» para sus habilidades (la 2, las pasivas, devolver el daño)? ¿Y si esa parte lo deja a 0? ¿Vale esté
  donde esté en el campo?
- L2. 荆棘盾兵 (odio del equipo, menos él, −20 %): ¿sobre el odio base (con lo que bajan también el tope ×3 y el
  mínimo del 50 %) o sobre el odio final (después de golpes, tope, distancia y mínimo)?
- L3. 刺客 (cuando un compañero hace un crítico, el 刺客 le hace a ese enemigo un 30 % de su ataque, que puede
  ser crítico, sin enfriamiento): ¿hace falta que tenga a ese enemigo a su alcance, o que esté listo? ¿Es un
  golpe suyo a todos los efectos (puede fallar, sube su odio, cuenta para sus pasivas y su 突破)?

**Para los personajes**
- S1. Vida, ataque y defensa nuevos de 狂战士, 重装骑士, 荆棘盾兵, 前线装甲 y 虎杖悠仁: ¿son valores fijos
  (como hoy 虎杖 y 拳脚武师) que sustituyen a los porcentajes de 转职数值改动? **Contestada para el 前线装甲**
  (2026-11-22), **el 狂战士** (2026-11-23) **y el 重装骑士** (2026-12-01): sí, fijos. **El 拳脚武师** (2026-12-04): los de
  eljuego.py, que ya eran fijos (70 / 30 / 65). Para las demás (荆棘盾兵), preguntar con cada una.
- ~~S2. 虎杖悠仁: vida 125 (PDF) frente a 100 (datos_juego.json, cambiado el 2026-11-16). ¿Manda el PDF?~~ **Contestada
  el 2026-12-02**: sí, 125 (ver «虎杖悠仁 (gagagugu) en tiempo real (fase 10)»).
- ~~S3. 前线装甲 (150 / 15) y 重装骑士 (defensa +75 %) contradicen a descripciones_habilidades.json (200 / 10,
  +50 %). ¿Manda el PDF y se corrige el JSON?~~ **Contestada**: para el 前线装甲 (2026-11-22), manda el PDF (JSON
  corregido); para el 重装骑士 (2026-12-01), también (+75 % de defensa en 防御形态), y el usuario sube además el ataque del
  攻击形态 a +75 %.
- ~~S4. ¿Los enemigos tienen también velocidad y la usa alguna habilidad enemiga?~~ Velocidad sí (C1: 50 × (1 + piso/8));
  y la usan sus habilidades nuevas (2026-11-27, `ENEMIGOS.md`): 人多势众, 狗仗人势, 孤狼, 入魔, 畏战, 黏液, y bajan la del
  personaje 扔泥巴 y 虚速咒.
- ~~S5. Ralentizar el tiempo (definitiva del 虎杖, combos del 拳脚武师): ¿a qué velocidad? (Se pregunta al
  portar esas clases.)~~ **Contestada el 2026-12-02** con el 虎杖: a ¼ de lo que iba; para los combos del 拳脚武师, lo
  mismo (2026-12-04, con 2 s de juego en total para pulsar).

**Para la IA**
- A2. Números de la IA nueva: ¿cuánta vida es «poca» para retirarse?, ¿cuánto menos le influye el odio en
  los niveles 3, 4 y 5?, ¿qué es exactamente «拉扯» y «走位»?, ¿«理解角色的技能机制» es lo que hace hoy el
  nivel 5 (contramedidas)?
  **2026-12-06**: propuesta en «Rediseño de los niveles 0–5» (30 % de vida; el odio, 100 / 100 / 80 / 60 / 30 / 10 %; 拉扯 y 走位
  definidos; el nivel 5 conoce las 10 clases), pendiente de que el usuario la corrija o la dé por buena.
- A3. Etiquetas: ¿qué probabilidades son «mayor», «menor», «绝对 mayor», «绝对 menor»? ¿Cómo se reparten
  entre los enemigos? ~~¿Cómo se cura un enemigo que se retira (el 吃草 de ahora)?~~ **Contestada el 2026-11-27**
  (duda H2 de `ENEMIGOS.md`): el 吃草 desaparece con las otras 12; en los capítulos 1–5 los enemigos no tienen
  habilidades de curar (solo robo de vida, 附身 y 进食) y llegan desde el capítulo 6, con los ángeles (2026-12-01: es
  orientativo; el 邪恶祝福 del 魔神信徒, del capítulo 3, ya cura: H43). Falta decidir
  qué hace la IA de los niveles 1–5 («se retira y se cura») cuando no tiene cómo curarse.
- A4. (2026-11-27) Con las habilidades nuevas, la IA tiene que decidir cuándo usar cada una de las 4 activas (6 por
  enemigo, sin casillas): el 大招 con la energía llena, como hoy; ¿y el 技能1 y el 技能2? Se verá con la fase 11.
  **2026-12-06**: propuesta en «Rediseño de los niveles 0–5» (qué usa cada nivel y cuándo).

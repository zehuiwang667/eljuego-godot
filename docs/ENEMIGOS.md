# Enemigos por capítulo y piso — para darles habilidades propias

Pedido del usuario (2026-11-20): cada enemigo tendrá sus propias habilidades, para que no sean genéricos. Esta
es la lista de los que salen hoy, sacada de los datos del original (sección 章节 de datos_juego.json y las
funciones 普通战斗, 临时战斗, 精英怪, 头目事件, 临时头目 y 本层头目名字 de eljuego.py). La columna «Habilidades»
está vacía para rellenarla. Hasta entonces el combate usa las 13 habilidades enemigas de ahora: cada
enemigo saca 4 al azar según su tipo (普怪, 精英怪, 头目, 终章头目).

**2026-11-27**: el usuario mandó la primera tanda (PDF nuevo, pp. 15–17; copia en
`docs/diseno/2026-11-27_角色故事和更多内容.pdf`): las habilidades de 14 enemigos de los capítulos 1 y 2 y un tipo
(类型) para cada uno. Están en «Habilidades propias», al final, con las respuestas del usuario a las dudas H1–H24
(mismo día) y el 魔王 ya rellenado. Aún sin implementar.

**2026-11-27, 2.ª versión** (18 pp.; copia en `docs/diseno/2026-11-27b_角色故事和更多内容.pdf`): trae los tres 魔将
que faltaban del capítulo 2 (se pasan en otra conversación) y cambia las filas del 断角 y del 鸦羽 (ya metidas).

## Cómo salen en una partida (original)

- Un capítulo tiene 11 pisos y cada piso 10 salas.
  - Salas 1, 2, 4, 6 y 8: combate normal, con un enemigo normal del capítulo al azar.
  - Sala 3 (evento neutral): dos de sus opciones son pelea; el combate improvisado trae un normal al azar y
    el jefe improvisado, uno de los jefes de piso del capítulo al azar.
  - Sala 5: tienda (pasa a ser el campamento).
  - Sala 7 (evento especial): una opción es la élite, que es «精英» + un normal al azar, con más vida, ataque
    y defensa.
  - Sala 9: el jefe del piso. Van por turno (1.º, 2.º, 3.º, 4.º y vuelta a empezar). En el último piso, el
    jefe final.
  - Sala 10: bendición.
- Los pisos, como los ve el jugador: los capítulos 1–7 suben de 0 a 10; los 第九章 bajan de 10 a 0; el
  第八章 va de 0 a −10 (se juega seguido del 第九章 和).
- Con el ATB un combate tiene de 1 a 8 enemigos: cuántos por tipo de combate y piso, y la escolta de los jefes,
  en «Encuentros» de `DISENO_ATB.md` (hecho en `atb/encuentros.gd`, fase 7).
- **魔神 y 天神 ocupan 2×2 casillas** (PDF).

En total hay **66 enemigos distintos**: 27 normales, 31 jefes de piso y 8 jefes finales o especiales.
Algunos capítulos comparten lista (se dice en cada uno).

## 第一章「讨伐魔王」

| Enemigo | En español | Dónde | Habilidades |
|---|---|---|---|
| 史莱姆 | Slime | normal | hechas (史莱姆) |
| 哥布林 | Goblin | normal | hechas (哥布林) |
| 骷髅兵 | Soldado Esqueleto | normal | hechas (不死族) |
| 野狼 | Lobo Salvaje | normal | hechas (狼族) |
| 哥布林王 | Rey Goblin | jefe, pisos 0, 4, 8 | hechas (哥布林) |
| 骷髅将军 | General Esqueleto | jefe, pisos 1, 5, 9 | hechas (不死族) |
| 狼人队长 | Capitán Hombre Lobo | jefe, pisos 2, 6 | hechas (狼族) |
| 黑骑士 | Caballero Negro | jefe, pisos 3, 7 | hechas (人族) |
| 魔王 | Rey Demonio | jefe final, piso 10 | fila vacía (魔族) |

## 第二章「魔王残党」

| Enemigo | En español | Dónde | Habilidades |
|---|---|---|---|
| 残党哥布林 | Goblin Rezagado | normal | hechas (哥布林) |
| 逃兵骷髅 | Esqueleto Desertor | normal | hechas (不死族) |
| 魔狼 | Lobo Demoníaco | normal | hechas (狼族) |
| 邪教徒 | Sectario | normal | hechas (人族) |
| 魔将「断角」 | General Demonio «Cuerno Roto» | jefe, pisos 0, 4, 8 | hechas (魔族) |
| 魔将「鸦羽」 | General Demonio «Pluma de Cuervo» | jefe, pisos 1, 5, 9 | hechas (魔族) |
| 魔将「毒牙」 | General Demonio «Colmillo Venenoso» | jefe, pisos 2, 6 | |
| 魔将「石拳」 | General Demonio «Puño de Piedra» | jefe, pisos 3, 7 | |
| 最后的魔将「黑焰」 | Último General Demonio «Llama Negra» | jefe final, piso 10 | |

## 第三章「魔神苏醒」

| Enemigo | En español | Dónde | Habilidades |
|---|---|---|---|
| 魔神信徒 | Seguidor del Dios Demonio | normal | |
| 深渊犬 | Perro del Abismo | normal | |
| 影子怪 | Monstruo Sombra | normal | |
| 眷属「哀」 | Siervo «Pena» | jefe, pisos 0, 4, 8 (también en los capítulos 4 y 5) | |
| 眷属「怒」 | Siervo «Rabia» | jefe, pisos 1, 5, 9 (también en 4 y 5) | |
| 眷属「惧」 | Siervo «Miedo» | jefe, pisos 2, 6 (también en 4 y 5) | |
| 眷属「恨」 | Siervo «Rencor» | jefe, pisos 3, 7 (también en 4 y 5) | |
| 魔神 | Dios Demonio | jefe final, piso 10 (2×2) | |

## 第四章「天神降临」 y 第五章「既视感」 (misma lista)

| Enemigo | En español | Dónde | Habilidades |
|---|---|---|---|
| 魔神残兵 | Soldado Rezagado del Dios Demonio | normal | |
| 被天光烧伤的魔兽 | Bestia Quemada por la Luz Celestial | normal | |
| 黑雾怪 | Monstruo de Niebla Negra | normal | |

Jefes de piso: los cuatro 眷属 del capítulo 3, en los mismos pisos. Jefe final (piso 10), según la ruta:
天使 → 魔神, 恶魔 → 天神, 成神 → 魔神, sin ruta (没达成) → 魔神.

## 第六章「弑神」

| Enemigo | En español | Dónde | Habilidades |
|---|---|---|---|
| 天兵 | Soldado Celestial | normal | |
| 光之精灵 | Espíritu de Luz | normal | |
| 守门天使 | Ángel Guardián de la Puerta | normal | |
| 大天使「审判」 | Arcángel «Juicio» | jefe, pisos 0, 4, 8 | |
| 大天使「光辉」 | Arcángel «Resplandor» | jefe, pisos 1, 5, 9 | |
| 大天使「圣歌」 | Arcángel «Himno» | jefe, pisos 2, 6 | |
| 大天使「守望」 | Arcángel «Vigía» | jefe, pisos 3, 7 | |
| 天神 | Dios Celestial | jefe final, piso 10, en todas las rutas (2×2) | |

## 第七章「另一边」 y 第八章「魔界」 (misma lista)

| Enemigo | En español | Dónde | Habilidades |
|---|---|---|---|
| 魔界原住民 | Nativo del Reino Demoníaco | normal | |
| 深渊魔物 | Monstruo del Abismo | normal | |
| 多眼怪 | Monstruo de Muchos Ojos | normal | |
| 骨王 | Rey de los Huesos | jefe, pisos 0, 4, 8 (第八章: 0, −4, −8) | |
| 沼泽女巫 | Bruja del Pantano | jefe, pisos 1, 5, 9 (第八章: −1, −5, −9) | |
| 双头犬 | Perro de Dos Cabezas | jefe, pisos 2, 6 (第八章: −2, −6) | |
| 影之君 | Señor de las Sombras | jefe, pisos 3, 7 (第八章: −3, −7) | |
| 人类 | Humano | jefe final del 第七章, piso 10 | |

Jefe final del 第八章 (piso −10): 魔神 (2×2).

## 第九章 阴「镇北」

| Enemigo | En español | Dónde | Habilidades |
|---|---|---|---|
| 堕落的天兵 | Soldado Celestial Caído | normal | |
| 黑羽乌鸦 | Cuervo de Plumas Negras | normal | |
| 冰原魔物 | Monstruo de la Tundra | normal | |
| 黑羽骑士 | Caballero de Plumas Negras | jefe, pisos 10, 6, 2 | |
| 冰原女巫 | Bruja de la Tundra | jefe, pisos 9, 5, 1 | |
| 堕落祭司 | Sacerdote Caído | jefe, pisos 8, 4 | |
| 寒鸦队长 | Capitán Grajilla | jefe, pisos 7, 3 | |
| 堕天使 | Ángel Caído | jefe final, piso 0 | |

## 第九章 阳「镇南」

| Enemigo | En español | Dónde | Habilidades |
|---|---|---|---|
| 魔王军士兵 | Soldado del Ejército del Rey Demonio | normal | |
| 火山魔物 | Monstruo del Volcán | normal | |
| 熔岩军团长 | Comandante de Lava | jefe, pisos 10, 6, 2 | |
| 火焰军团长 | Comandante de Fuego | jefe, pisos 9, 5, 1 | |
| 骸骨军团长 | Comandante de Huesos | jefe, pisos 8, 4 | |
| 毒雾军团长 | Comandante de Niebla Tóxica | jefe, pisos 7, 3 | |

Jefe final (piso 0): 魔王. Según el texto del capítulo, aquí es «el antiguo 魔神».

## 第九章 和「希望」

| Enemigo | En español | Dónde | Habilidades |
|---|---|---|---|
| 裂缝魔兽 | Bestia de la Grieta | normal | |
| 裂缝魔物 | Monstruo de la Grieta | normal | |
| 裂缝巨兽 | Coloso de la Grieta | jefe, pisos 10, 7, 4 | |
| 多头裂缝魔兽 | Bestia Multicabeza de la Grieta | jefe, pisos 9, 6, 3 | |
| 裂缝吞噬者 | Devorador de la Grieta | jefe, pisos 8, 5, 2 | |
| 北方来的陌生人 | Desconocido del Norte | jefe especial, piso 1 | |
| 南方来的陌生人 | Desconocido del Sur | jefe final, piso 0 | |

## Dudas para cuando se diseñen (todas contestadas el 2026-11-27)

- ~~¿Un enemigo que sale en varios sitios lleva las mismas habilidades en todos?~~ **Sí** (H4). Son el 魔王 (capítulo 1
  y 第九章 阳), el 魔神 (capítulos 3, 4/5 según la ruta y 8), el 天神 (4/5 según la ruta y 6), los 眷属 (capítulos 3, 4 y
  5) y las listas compartidas de 4/5 y 7/8.
- ~~¿La élite («精英» + normal) tiene las mismas habilidades que el normal, más fuertes, o alguna más?~~ **La misma
  lista** (H3); quizá se le añada un 被动2, sin decidir.
- ~~¿Cuántas habilidades tiene cada enemigo?~~ **Contestada el 2026-11-27**: 6, una de cada grupo (abajo). Hoy
  son 4, una por casilla, y cuál toca en cada una es por sorteo: básico (平A格: 平A, 至尊平A), golpe fuerte
  (重击格: 重击, 蛮横重击, 嗜血), curarse o protegerse (吃草格: 吃草, 霸气吃草, 变硬, 汲取) y definitiva con la
  energía llena (大招格: 大招, 究极大招, 自爆, 俱焚). La IA de nivel 5 razona por casillas.

## Habilidades propias (PDF del 2026-11-27, pp. 15–17, y respuestas del usuario del mismo día)

Lo que dicen el PDF y el usuario va tal cual; lo mío va marcado **(mío)**. Sin implementar. Las respuestas a las dudas
H1–H24 están metidas en las reglas y en cada habilidad (la referencia «(H7)» dice de qué duda sale), y también las de
R1–R4, que salieron al meterlas (al final). No queda ninguna duda abierta del capítulo 1 ni de lo hecho del 2.

### Reglas generales

- **Seis por enemigo**: «每个敌人总共6个技能，从自身技能池随机获得一个（平分权重）». De cada grupo (普攻, 技能1, 技能2, 大招,
  被动1, 被动2) saca **una** al azar de su lista, todas con el mismo peso. Las pasivas van siempre; las otras 4 se usan
  (como las 4 casillas de hoy: 普攻 ≈ 平A格, 大招 ≈ 大招格). Si su lista de 被动2 está vacía, se queda con 5.
- **Las 13 de ahora desaparecen** (H1): 平A, 至尊平A, 重击, 蛮横重击, 吃草, 霸气吃草, 大招, 究极大招, 变硬, 嗜血, 汲取, 自爆
  y 俱焚, con sus casillas. 重击, 变硬, 嗜血 y 汲取 siguen existiendo, pero como se dice abajo (otros números; 汲取 pasa a
  ser pasiva).
- **Élite** (H3): la misma lista que el normal. Quizá se le añada un 被动2 (el usuario aún no lo ha decidido).
- **Un enemigo que sale en varios capítulos lleva la misma lista en todos** (H4: «sí, parcialmente contestada
  anteriormente (habilidades de 魔王、魔神)»).
- **Tipo (类型)**: 史莱姆, 哥布林, 不死族, 狼族, 人族 o 魔族 (los capítulos 3–9 pueden traer más). «Iguales que él»
  (与自身相同的魔物, en 嚎叫 y 咬痕) quiere decir **de su tipo** (H6: el 嚎叫 del 狼人队长 sube a todo el 狼族, a los 野狼 y a
  los otros 狼人队长).
- **Él mismo no cuenta** (H16) en lo que habla de los monstruos del campo: 怂恿 sortea entre los demás monstruos (solo
  monstruos); 号令 y 暴君 no le afectan; 人多势众 no se cuenta a sí mismo; 狗仗人势 no vale si la élite o el jefe es él.
  **(mío)** Igual en 嚎叫, 咬痕 y 乌合之众 (军令 ya lo dice).
- **Monstruos básicos** (号召 y 返生; H5): el de cada tipo, el mismo en todos los capítulos: 哥布林 (tipo 哥布林; también en el
  capítulo 2, nada de 残党哥布林), 骷髅兵 (不死族), 野狼 (狼族) y **(mío)** 史莱姆 (史莱姆). 人族 y 魔族 no tienen: los suyos
  (黑骑士, 邪教徒, los 魔将, el 魔王) invocan y reviven **básicos al azar entre 哥布林, 骷髅兵 y 野狼**, nunca un 史莱姆 (R1).
- **Curarse** (H2): en los capítulos 1–5 no hay habilidades enemigas de curar; llegan **desde el capítulo 6, con los
  ángeles**. (Sí recuperan vida 撕咬 y 汲取 —robo de vida—, 附身 —al huésped— y 进食.)
- **Energía** (H24): los básicos dan su energía **solo si aciertan** (como hoy); las que gastan, **gastan aunque fallen**.
- **Daño a distancia** (H12): pierde con la distancia **solo donde se dice** (扔石头 y 扔泥巴); si no dice nada, no pierde.
- **Acción** (para 流血 y 窒息): lo que gasta el enfriamiento según el PDF: usar una habilidad, beber una poción o moverse.
- **Al lado (相邻)**: **(mío)** las 4 casillas vecinas, como define el PDF el alcance 10 («相邻于自身的四个方向»); donde dice
  3×3 (进食), las 8 de alrededor.
- **投掷 solo donde hay 史莱姆** (H7): sin un 史莱姆 al lado no se puede usar. En el capítulo 2 no salen 史莱姆: quitada de
  残党哥布林 y 逃兵骷髅 (pedido del usuario: «elimina la habilidad 投掷 o baja su probabilidad de aparición a 0»).
  **(mío)** Regla general: peso 0 en los capítulos que no tienen 史莱姆 entre sus normales (hoy, todos menos el 1); por
  eso el 魔王 no la saca en 第九章 阳.

### Las listas de cada enemigo

| 类型 | Enemigo | 普攻 | 技能1 | 技能2 | 大招 | 被动1 | 被动2 |
|---|---|---|---|---|---|---|---|
| 史莱姆 | 史莱姆 | 撞击 | 分裂, 附身, 合并, 扑 | 腐蚀, 黏液 | 窒息 | 柔软 | — |
| 哥布林 | 哥布林 | 打击, 撞击 | 扔石头, 扔泥巴, 投掷 | 怂恿, 噪音 | 报仇, 号令 | 乌合之众, 人多势众, 狗仗人势 | — |
| 不死族 | 骷髅兵 | 打击, 劈 | 投掷, 二连击, 连续打击 | 变硬, 反击 | 报仇, 号令 | 脆硬, 乌合之众, 人多势众 | — |
| 狼族 | 野狼 | 撕咬, 撞击 | 嚎叫, 扑 | 变硬, 嗜血 | 咬痕 | 流血, 孤狼 | — |
| 哥布林 | 哥布林王 | 打击, 重击 | 扔石头, 投掷, 跳一下 | 变硬, 嗜血, 噪音, 横扫 | 号令, 号召 | 乌合之众, 人多势众, 暴君 | — |
| 不死族 | 骷髅将军 | 打击, 劈, 砍 | 二连击, 突刺 | 变硬, 反击, 军令 | 号令, 返生 | 暴君, 孤狼 | — |
| 狼族 | 狼人队长 | 打击, 重击, 撕咬 | 投掷, 嚎叫, 扑 | 变硬, 嗜血, 怂恿 | 号令, 号召 | 流血, 孤狼, 高傲 | — |
| 人族 | 黑骑士 | 打击, 劈, 砍, 重击 | 投掷, 二连击, 连续打击 | 变硬, 反击, 军令, 横扫 | 号令, 号召 | 暴君, 孤狼, 高傲 | — |
| 魔族 | 魔王 | 打击, 劈, 砍, 重击, 撕咬 | 投掷, 二连击, 连续打击, 嚎叫, 扑, 突刺, 扔石头, 跳一下 | 变硬, 反击, 军令, 横扫, 嗜血, 怂恿, 噪音 | 号令, 号召, 返生 | 暴君, 孤狼, 高傲, 流血, 乌合之众, 人多势众 | — |
| 哥布林 | 残党哥布林 | 打击, 撞击 | 扔石头, 扔泥巴 | 怂恿, 噪音 | 报仇, 号令 | 乌合之众, 人多势众, 狗仗人势 | 畏战 |
| 不死族 | 逃兵骷髅 | 打击, 劈 | 二连击, 连续打击 | 变硬, 反击 | 报仇, 号令 | 脆硬, 乌合之众, 人多势众 | 畏战 |
| 狼族 | 魔狼 | 撕咬, 撞击 | 嚎叫, 扑 | 变硬, 嗜血 | 咬痕, 号召 | 流血, 孤狼 | 汲取 |
| 人族 | 邪教徒 | 巫毒咒 | 虚弱咒, 虚体咒 | 虚速咒, 虚视咒 | 邪恶祈祷 | 狗仗人势, 入魔 | — |
| 魔族 | 魔将「断角」 | 劈, 砍 | 突刺, 二连击 | 反击, 横扫 | 号令, 号召, 进食 | 暴君, 流血, 疯狂 | 孤狼 |
| 魔族 | 魔将「鸦羽」 | 打击 | 连续打击, 二连击 | 变硬, 嗜血 | 返生 | 流血, 孤狼, 暴君 | 容器 |

Cambios respecto al PDF, pedidos por el usuario:
- **黑骑士**: un solo 投掷 (el segundo era errata, H9).
- **残党哥布林 y 逃兵骷髅**: sin 投掷 (capítulo 2, sin 史莱姆).
- **嚎叫 = 狼嚎** (H8; «arréglalo»): **(mío)** se queda 嚎叫, el nombre de las listas. Los nombres se repasarán todos al
  final, con todas las habilidades escritas.
- **魔王** (fila vacía en el PDF, H10): «en la historia 魔王 es el jugador del pasado, como en la primera vez no se ha
  guardado, ponle habilidades de la pool de 黑骑士, 狼人队长, 骷髅将军, 哥布林王». **(mío)** Cada habilidad que esté en
  alguna de esas 4 listas entra una vez, con el mismo peso que las demás (repetir no da más peso: el 投掷 doble del 黑骑士
  era errata). En el capítulo 1 no hay otros 魔族, así que allí 嚎叫, 军令 y 乌合之众 no le hacen nada.
  En eljuego.py hay jefes «以前的你» (快照头目: el 魔神 del 第八章, el 人类 del 第七章 y los dos 陌生人 del 第九章 和): toman los
  números de una partida anterior del jugador (clase, vida máxima, ataque, defensa, acierto, crítico, daño crítico), pero
  «只存数值，不存技能：快照头目用的还是敌人的招式和智能». El 魔王 no es uno de ellos en el original; si pasa a serlo, sus
  habilidades seguirían siendo estas (duda P9 de `DISENO_PROGRESION.md`).

**2.ª versión del PDF** (mismo día; copia en `docs/diseno/2026-11-27b_角色故事和更多内容.pdf`, pp. 15–18): cambia dos
filas, a propósito («esto está bien»): **断角** gana 孤狼 de 被动2 y **鸦羽** se queda solo con 打击 de 普攻 (pierde 重击).
Del **石拳** ya contestó lo que no cuadraba: su 大招 es **陨石** (la tabla ponía 石墙林立, que no está descrito: «石墙林立
替换成 陨石») y su 被动1 es **坚硬**, con lo que el PDF describe como 坚毅 («坚毅 替换成 坚硬»).

Faltan 51: 魔将「毒牙」, 魔将「石拳」 y 最后的魔将「黑焰」 (ya hechos en la 2.ª versión del PDF; se pasan aquí en otra
conversación) y los 48 de los capítulos 3–9.

### Qué hace cada una

Los % son del ataque del que la usa, salvo que se diga otra cosa. «A distancia» = 远程伤害. Alcance en las unidades
del PDF (10 = una casilla). Energía: + la que da (solo si acierta), − la que gasta (aunque falle); la llena es 100.

**普攻** (básico)

| Habilidad | Qué hace | Energía |
|---|---|---|
| 撞击 | 35 % | +20 |
| 打击 | 50 % | +15 |
| 劈 | 70 % | +10 |
| 砍 | 50 %; con un 50 % de probabilidad, defensa del objetivo −10 % durante 10 s (no se acumula) | +15 |
| 撕咬 | 45 %; con un 20 % de probabilidad, roba el 30 % del daño hecho | +15 |
| 重击 | 80 % | +15 |
| 巫毒咒 | 25 % a distancia, alcance 50 | +15 |

**技能1**

| Habilidad | Qué hace | Energía |
|---|---|---|
| 分裂 | Se parte en dos. Cada mitad, con la mitad de la vida máxima, del ataque y de la defensa, y con la mitad de la vida que tenía antes de partirse (H13). La mitad nueva sale en la casilla libre más cercana, a cualquier distancia; si no queda ninguna libre, no se puede usar (H13) | −40 |
| 附身 | Posee a un monstruo que tenga al lado («需为不同于自身的敌人»): el huésped se cura el 50 % de la vida actual del 史莱姆 y gana +20 % de ataque y defensa (H11: «del huésped»; «自生» era errata de «自身»). No se puede poseer a uno ya poseído. El 史莱姆 queda dentro: no se le puede pegar, no actúa (R2) y muere cuando muere el huésped (H13) | −30 |
| 合并 | Se junta con otro monstruo igual que él que tenga al lado (H13): el resultado suma vida máxima y actual, ataque y defensa; lo demás, el valor más alto de los dos. Puede volver a juntarse con otro ya juntado | −10 |
| 扔石头 | 65 % a distancia, alcance 40; pierde un 10 % por cada 10 de distancia, mínimo 25 %: 65 − ((distancia / 10 − 1) × 10). Ejemplo del PDF: a 30, 45 % | −15 |
| 扔泥巴 | 15 % a distancia, alcance 20; velocidad del objetivo −15 (puntos) durante 5 s. «距离减少3%远程伤害，最低5%» | −5 |
| 投掷 | Lanza a un 史莱姆 que tenga al lado (sin él no se puede usar): 60 % del ataque **del 史莱姆**, a distancia, alcance 30, sin perder por la distancia. El 史莱姆 no sufre daño y se queda en la casilla libre más cercana al objetivo (H7). Solo en capítulos con 史莱姆 (ver «Reglas generales») | 0 |
| 二连击 | Dos golpes de 35 %; acierto y crítico de cada uno por separado | −20 |
| 连续打击 | Golpes de 20 % cada uno («最多» era errata, H15). El primero acierta seguro y cada golpe acertado baja un 10 % la probabilidad del siguiente (100, 90, 80…); el primero que falla acaba la habilidad. Pueden ser críticos | −40 |
| 嚎叫 | (狼嚎 en la definición del PDF) Los demás monstruos de su tipo del campo: +20 % de ataque y +10 de movimiento durante 10 s (no se acumula; usarla otra vez renueva) | −40 |
| 扑 | Este ataque, alcance +20: 55 % al objetivo y se mueve a una casilla vecina de él | −25 |
| 跳一下 | 70 % en el 3×3 a su alrededor | −40 |
| 突刺 | Este ataque, alcance +10: 70 % a la primera casilla en la dirección de su objetivo y 50 % a la segunda (H19: con el objetivo arriba, las dos casillas de arriba) | −50 |
| 虚弱咒 | 15 % a distancia, alcance 50; ataque del objetivo −15 % durante 20 s (otra vez solo renueva) | −25 |
| 虚体咒 | 15 % a distancia, alcance 50; defensa del objetivo −15 % durante 20 s (otra vez solo renueva) | −25 |

**技能2**

| Habilidad | Qué hace | Energía |
|---|---|---|
| 腐蚀 | 10 % a distancia, alcance 30, sin perder por la distancia; el objetivo pierde 10 de defensa para todo el combate, y 5 más cada vez que vuelva a darle | −30 |
| 黏液 | Deja un charco en su casilla para todo el combate (H17: «toda la partida»; puede haber varios). Quien esté en un charco, monstruo o personaje, velocidad −20; todos los 史莱姆, +20, también el que lo deja (R3) | −20 |
| 怂恿 | Otro monstruo al azar a 5×5 de él (H16) actúa ya, con +20 % de daño en esa acción | −30 |
| 噪音 | 10 % a distancia, alcance 20, sin perder por la distancia; acierto del objetivo −10 (puntos) durante 5 s (no se acumula, renueva) | −25 |
| 变硬 | Escudo del 20 % de su defensa durante 15 s (no se acumula; usarla otra vez renueva el tiempo) | −30 |
| 反击 | Durante 5 s, el daño que reciba se lo devuelve entero (100 %) a quien se lo hizo; lo devuelto pasa por la defensa de ese (H18) | −30 |
| 嗜血 | +25 % de ataque durante 15 s (no se acumula, renueva) | −30 |
| 横扫 | 50 % a 5 casillas en forma de U invertida hacia su objetivo (H19; el PDF decía 3×3): las 3 de delante y las 2 de los lados (dibujo abajo) | −40 |
| 军令 | Los demás monstruos de su tipo del campo: enfriamiento −1,5 s | −50 |
| 虚速咒 | 15 % a distancia, alcance 50; velocidad del objetivo −15 % durante 20 s (otra vez solo renueva) | −30 |
| 虚视咒 | 15 % a distancia, alcance 50; acierto del objetivo −15 (puntos) durante 20 s (otra vez solo renueva) | −30 |

横扫 con el objetivo arriba (E = el que la usa, X = casillas golpeadas); en las otras 3 direcciones, girado:

```
X X X
X E X
```

**大招** (definitiva; todas cuestan 100)

| Habilidad | Qué hace |
|---|---|
| 窒息 | Se pega a un personaje. Cada vez que ese personaje hace una acción, recibe un 30 % del ataque del 史莱姆; mientras dure, el personaje recibe +15 % de daño y tiene +30 de odio con todos los enemigos (H23). El 史莱姆 recibe +25 % de daño; se le puede pegar (H13) y, si lo derrotan, se suelta. Mientras está pegado no actúa: solo hace ese 30 % (R2) |
| 报仇 | Daño de 75 % + el 30 % del odio que el objetivo tiene hacia él; ese odio se queda a 0 |
| 号令 | Los demás monstruos a 5×5 de él (H16): +20 % de ataque durante 10 s y su enfriamiento actual −50 % (usarla otra vez solo renueva el tiempo) |
| 咬痕 | 100 % al objetivo y le pone la marca «咬痕»: los demás monstruos de su tipo (H6) lo atacan solo a él durante 20 s (otra vez renueva) |
| 号召 | Invoca 2 básicos de su tipo (人族 y 魔族, al azar: ver «Reglas generales»); como mucho 2 invocados suyos a la vez |
| 返生 | Revive a los caídos que no sean ni 史莱姆 ni 不死族 (H21) como básicos de su tipo (人族 y 魔族, al azar), donde cayeron (si la casilla está ocupada, ese no); como mucho 3; el que ya revivió una vez no vuelve |
| 邪恶祈祷 | A todos los que tengan algún 咒 (虚弱咒, 虚体咒, 虚速咒, 虚视咒): daño verdadero de 10 % + 5 % por cada tipo de 咒 que tenga, y renueva todos sus 咒, aunque no los pusiera él |
| 进食 | Mata a un monstruo de su 3×3 que no sea élite ni jefe (H20) y se cura la vida actual de ese + el 15 % de la vida que le falta |

**被动1 y 被动2** (siempre activas)

| Habilidad | Qué hace |
|---|---|
| 柔软 | Ningún golpe le quita más del 25 % de su vida máxima |
| 乌合之众 | Por cada otro monstruo vivo de su tipo: +5 % de ataque y +3 % de defensa, hasta 5 veces |
| 人多势众 | Por cada otro monstruo vivo (de cualquier tipo): +5 % de velocidad, hasta 3 veces |
| 狗仗人势 | Si hay en el campo una élite o un jefe que no sea él: +15 % de ataque, +10 % de defensa y +10 % de velocidad (no se acumula) |
| 脆硬 | Defensa +50 %; si un solo golpe le quita más del 50 % de su vida máxima, muere |
| 流血 | Cada vez que hace daño, con un 30 % de probabilidad pone «流血»: el objetivo pierde el 2 % de su vida máxima **cada vez que hace una acción** (H14). Volver a ponerlo suma un 1 %, hasta el 5 %. Se quita la primera vez que se cura, cure lo que cure (H14). Es vida perdida directamente: no la paran ni la defensa ni el escudo (R4) |
| 暴君 | Cuando actúa, los demás monstruos del campo (H16): enfriamiento actual −33 % |
| 孤狼 (en el 断角, 被动2) | Si es el único monstruo vivo: +100 % de ataque y +30 % de velocidad |
| 高傲 | Por cada monstruo vivo de otro tipo: +10 % de ataque, hasta 3 veces |
| 入魔 | Ataque −15 %, defensa −15 %, velocidad +20 % |
| 疯狂 | Ataque +25 %, defensa −25 % |
| 畏战 (被动2) | Ataque −20 %, defensa −20 %, velocidad +20 %, movimiento +10 |
| 汲取 (被动2) | Sus habilidades activas roban el 15 % del daño que hacen (las pasivas, como 流血, no) |
| 容器 (被动2) | Al morir, revive dentro de un monstruo vivo al azar (H22), que hereda todas sus habilidades (容器 incluida) y sus números (la vida, en la misma proporción) |

### Dudas R1–R4 (salieron al meter las respuestas; contestadas el 2026-11-27)

- R1. Los básicos al azar de 人族 y 魔族 (号召, 返生): ¿también el 史莱姆? → **No: solo 哥布林, 骷髅兵 y 野狼.**
- R2. El 史莱姆 pegado a un personaje (窒息) o dentro de un monstruo (附身): ¿sigue actuando? → **No, en ninguno.**
- R3. 黏液: el 史莱姆 que lo deja está encima. ¿+20 como los demás 史莱姆? → **Sí, +20 también él.**
- R4. 流血: ¿la paran la defensa o el escudo? → **No: vida perdida directamente.**

### Para cuando se implementen (propuestas mías, se decidirán con esa fase)

- La mitad nueva de 分裂: una copia (mismo tipo y mismas habilidades); su energía y su enfriamiento, en la propuesta.
- 合并: el resultado se queda en la casilla del que la usa.
- 窒息: el 史莱姆 no ocupa casilla propia; va con el personaje (para pegarle hay que tener a ese personaje al alcance).
- Invocados y revividos: como un normal del piso en que se está, con sus habilidades sorteadas.
- 突刺 solo con el objetivo en línea recta (si no, no le daría); 横扫, con el objetivo en una de las 4 casillas vecinas.
- Las 13 de ahora se quitan del todo al implementarlas: `HabilidadesEnemigo`, las casillas de `Enemigo` y la IA de ahora
  (`IAEnemigo`, con la parte de «IA de nivel 5» de cada clase) se rehacen con la IA nueva.

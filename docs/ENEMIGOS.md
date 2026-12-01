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

**2026-11-27, 2.ª versión** (18 pp.; copia en `docs/diseno/2026-11-27b_角色故事和更多内容.pdf`; es la que vale): trae
los tres 魔将 que faltaban del capítulo 2 (metidos el 2026-11-29, con sus dudas H25–H40 y R5–R7, ya contestadas) y
cambia las filas del 断角 y del 鸦羽 (ya metidas).

**2026-12-01, 3.ª versión** (19 pp.; copia en `docs/diseno/2026-12-01_角色故事和更多内容.pdf`): solo cambia la parte de
enemigos (pp. 15–19). Trae los 3 normales del capítulo 3 (魔神信徒, 深渊犬 y 影子怪, metidos el mismo día con sus dudas
H41–H49 y R8–R10, ya contestadas), las 9 habilidades nuevas que usan, un tipo nuevo (魔魂) y las filas de los 4 眷属,
todavía vacías.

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
| 魔将「毒牙」 | General Demonio «Colmillo Venenoso» | jefe, pisos 2, 6 | hechas (魔族) |
| 魔将「石拳」 | General Demonio «Puño de Piedra» | jefe, pisos 3, 7 | hechas (魔族) |
| 最后的魔将「黑焰」 | Último General Demonio «Llama Negra» | jefe final, piso 10 | hechas (魔族) |

## 第三章「魔神苏醒」

| Enemigo | En español | Dónde | Habilidades |
|---|---|---|---|
| 魔神信徒 | Seguidor del Dios Demonio | normal | hechas (人族) |
| 深渊犬 | Perro del Abismo | normal | hechas (魔族) |
| 影子怪 | Monstruo Sombra | normal | hechas (魔魂) |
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

## Habilidades propias (PDF del 2026-11-27, 2.ª versión, pp. 15–18; del 2026-12-01, pp. 15–19; y respuestas del usuario)

Lo que dicen el PDF y el usuario va tal cual; lo mío va marcado **(mío)**. Sin implementar. Las respuestas a las dudas
H1–H40 están metidas en las reglas y en cada habilidad (la referencia «(H7)» dice de qué duda sale), y también las de
R1–R7, que salieron al meterlas. Al final están las preguntas de R1–R7 y H25–H40 con su respuesta (las de H1–H24, en
el commit dc5b994). No queda ninguna duda abierta de los capítulos 1 y 2 ni de los normales del capítulo 3 (H41–H49 y
R8–R10, contestadas el 2026-12-01).

### Reglas generales

- **Seis por enemigo**: «每个敌人总共6个技能，从自身技能池随机获得一个（平分权重）». De cada grupo (普攻, 技能1, 技能2, 大招,
  被动1, 被动2) saca **una** al azar de su lista, todas con el mismo peso. Las pasivas van siempre; las otras 4 se usan
  (como las 4 casillas de hoy: 普攻 ≈ 平A格, 大招 ≈ 大招格). Si su lista de 被动2 está vacía, se queda con 5. **(mío)** Igual
  con cualquier grupo vacío («-» en el PDF): el 影子怪, sin 普攻 ni 大招, tiene 4.
- **Las 13 de ahora desaparecen** (H1): 平A, 至尊平A, 重击, 蛮横重击, 吃草, 霸气吃草, 大招, 究极大招, 变硬, 嗜血, 汲取, 自爆
  y 俱焚, con sus casillas. 重击, 变硬, 嗜血 y 汲取 siguen existiendo, pero como se dice abajo (otros números; 汲取 pasa a
  ser pasiva).
- **Élite** (H3): la misma lista que el normal. Quizá se le añada un 被动2 (el usuario aún no lo ha decidido).
- **Un enemigo que sale en varios capítulos lleva la misma lista en todos** (H4: «sí, parcialmente contestada
  anteriormente (habilidades de 魔王、魔神)»).
- **Tipo (类型)**: 史莱姆, 哥布林, 不死族, 狼族, 人族, 魔族 o 魔魂 (nuevo en el capítulo 3: el del 影子怪; los capítulos 3–9
  pueden traer más). «Iguales que él»
  (与自身相同的魔物, en 嚎叫 y 咬痕) quiere decir **de su tipo** (H6: el 嚎叫 del 狼人队长 sube a todo el 狼族, a los 野狼 y a
  los otros 狼人队长).
- **Él mismo no cuenta** (H16) en lo que habla de los monstruos del campo: 怂恿 sortea entre los demás monstruos (solo
  monstruos); 号令 y 暴君 no le afectan; 人多势众 no se cuenta a sí mismo; 狗仗人势 no vale si la élite o el jefe es él.
  **(mío)** Igual en 嚎叫, 咬痕 y 乌合之众 (军令 ya lo dice). Los 强咒 del 魔神信徒, tampoco a sí mismo (H42).
- **Monstruos básicos** (号召 y 返生; H5): el de cada tipo, el mismo en todos los capítulos: 哥布林 (tipo 哥布林; también en el
  capítulo 2, nada de 残党哥布林), 骷髅兵 (不死族), 野狼 (狼族) y **(mío)** 史莱姆 (史莱姆). 人族 y 魔族 no tienen: los suyos
  (黑骑士, 邪教徒, los 魔将, el 魔王) invocan y reviven **básicos al azar entre 哥布林, 骷髅兵 y 野狼**, nunca un 史莱姆 (R1).
- **Curarse** (H2, H43): las habilidades enemigas de curar llegan **sobre todo desde el capítulo 6, con los ángeles**, con
  más peso; antes también puede haberlas: «la regla h2 es orientativa […] si antes del c6 aparece curación no pasa nada»
  (H43). La primera es el 邪恶祝福 del 魔神信徒 (capítulo 3). (También recuperan vida 撕咬 y 汲取 —robo de vida—, 附身 —al
  huésped— y 进食.)
- **影子怪 y cómo se gana** (H45, R8, R10): el 影子怪 (虚体: no recibe daño) **cuenta como muerto en cuanto se mete en
  alguien** (附身 o 潜入) y aplica sus efectos, que siguen hasta que muere el huésped; en ese huésped no puede entrar otro.
  Si muere el último de los demás monstruos y quedan 影子怪 sueltos, **mueren solos** («como no poseen ninguna manera
  efectiva de realizar daño») y se gana. **Nunca salen solos** (R8): si el sorteo de un combate solo saca 影子怪, uno se
  cambia por otro normal del capítulo al azar. **(mío)** El que entra hace el mismo papel (si era la élite, la élite es
  él); y el 影子怪 que se ha metido tampoco cuenta para lo que cuenta monstruos vivos (人多势众, 乌合之众, 孤狼…).
- **Energía** (H24): los básicos dan su energía **solo si aciertan** (como hoy); las que gastan, **gastan aunque fallen**.
- **Daño a distancia** (H12): pierde con la distancia **solo donde se dice** (扔石头 y 扔泥巴); si no dice nada, no pierde.
- **Acción** (para 流血 y 窒息): lo que gasta el enfriamiento según el PDF: usar una habilidad, beber una poción o moverse.
- **Al lado (相邻)**: **(mío)** las 4 casillas vecinas, como define el PDF el alcance 10 («相邻于自身的四个方向»); donde dice
  3×3 (进食), las 8 de alrededor.
- **投掷 solo donde hay 史莱姆** (H7): sin un 史莱姆 al lado no se puede usar. En el capítulo 2 no salen 史莱姆: quitada de
  残党哥布林 y 逃兵骷髅 (pedido del usuario: «elimina la habilidad 投掷 o baja su probabilidad de aparición a 0»).
  **(mío)** Regla general: peso 0 en los capítulos que no tienen 史莱姆 entre sus normales (hoy, todos menos el 1); por
  eso el 魔王 no la saca en 第九章 阳.
- **Áreas y contagios** (H25): dan solo a personajes; nunca a monstruos ni al que la usa. Son 跳一下, 横扫, 突刺 (R7), 跳远, 陨石,
  el 黑死咒 que salta y el que suelta un 黑死载体.
- **Las que dan a varios a la vez no fallan** (H26), como la definitiva del 坦克: las de arriba, 死亡呼唤 y 邪恶祈祷. El
  crítico, cada uno el suyo, como en 二连击. (El 黑死咒 al primer objetivo es un 普攻 normal: ese sí tira acierto, H28.)
- **Daño verdadero** (H27, R5, R6): «daño verdadero ignora defensa y escudo», en los dos bandos; las reducciones de daño
  sí le valen. Cambia lo de eljuego.py y del port de ahora, donde el escudo lo para (`MIGRACION.md`, «Cambios del usuario
  respecto a eljuego.py»).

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
| 魔族 | 魔将「毒牙」 | 黑死咒 | 黑死缠身 | 黑死爆发 | 死亡呼唤 | 暴君 | 病根 |
| 魔族 | 魔将「石拳」 | 重击 | 扔石头, 跳远 | 变硬, 横扫 | 陨石 | 坚硬 | 眩晕 |
| 魔族 | 最后的魔将「黑焰」 | 可燃 | 助燃 | 引火 | 焚 | 入魔 | 火种 |
| 人族 | 魔神信徒 | 巫毒咒 | 强攻咒, 强体咒 | 强速咒, 强视咒 | 邪恶祝福 | 狗仗人势, 入魔 | — |
| 魔族 | 深渊犬 | 撕咬 | 扑 | 嗜血 | 号召 | 流血 | 狂犬 |
| 魔魂 | 影子怪 | — | 附身 | 潜入 | — | 无成本 | 虚体 |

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
- **石拳**: su 大招 es **陨石** (la tabla ponía 石墙林立, que no está descrito: «石墙林立 替换成 陨石») y su 被动1 es **坚硬**,
  con lo que el PDF describe como 坚毅 («坚毅 替换成 坚硬»).
- **眩晕** (石拳): en enfriamiento, +1,5 s, como cuando está listo (el PDF ponía +1 s): «en los dos casos 1.5s» (H37).

**Respecto a la 1.ª versión del PDF** (`docs/diseno/2026-11-27_角色故事和更多内容.pdf`), la 2.ª trae los tres 魔将 que
faltaban y cambia dos filas, a propósito («esto está bien»): **断角** gana 孤狼 de 被动2 y **鸦羽** se queda solo con 打击 de
普攻 (pierde 重击).

**3.ª versión del PDF** (`docs/diseno/2026-12-01_角色故事和更多内容.pdf`):
- **强体咒 y 强视咒**: el PDF describe dos veces «强攻咒» (ataque y defensa) y dos veces «强速咒» (velocidad y acierto).
  La segunda de cada par es la que nombra la tabla, como en 虚弱咒/虚体咒/虚速咒/虚视咒 (errata, H41).
- **邪恶祈祷**: la última frase dice ahora «尽管不是自身施加的**虚咒**同样生效»: sus 咒 son los 虚咒 (los cuatro 虚…咒);
  los 强咒 son los del 邪恶祝福. Lo demás, igual.
- **眷属**: las 4 filas están, sin tipo ni habilidades (la del 「恨」 pone «眷属「恨f」», errata).

Faltan 45: los de los capítulos 3–9, menos los 3 normales del capítulo 3.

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
| 黑死咒 | 10 % a distancia, alcance 40. Si en el 3×3 del objetivo hay otros personajes (H25), a cada uno le hace también un 黑死咒, y se va contagiando así de uno a otro («一直传染») hasta que en el 3×3 no quede nadie que no lo haya recibido. Al primero puede fallarle (es un 普攻 normal), y entonces no hay contagio (H28); los saltos no fallan (H26). **(mío)** No es uno de los 咒 del 邪恶祈祷: este nombra los cuatro, y el 黑死咒 no deja nada puesto | +15, una vez, si acierta al primero (H28) |
| 可燃 | Le pone «可燃物» a un personaje al alcance de su ataque; no falla: «100% acierta» (H39). Dura «持续至自身死亡»: **(mío)** hasta que muere el 黑焰, el que la pone (en la práctica da igual: sin él ya no hay 火种). No se acumula. No hace daño | 0 (ni da ni gasta) |

**技能1**

| Habilidad | Qué hace | Energía |
|---|---|---|
| 分裂 | Se parte en dos. Cada mitad, con la mitad de la vida máxima, del ataque y de la defensa, y con la mitad de la vida que tenía antes de partirse (H13). La mitad nueva sale en la casilla libre más cercana, a cualquier distancia; si no queda ninguna libre, no se puede usar (H13) | −40 |
| 附身 | Posee a un monstruo que tenga al lado, de otra clase que él («需为不同于自身的敌人»: ni un 史莱姆 en otro 史莱姆 ni un 影子怪 en otro 影子怪; élites y jefes, sí; H48): el huésped se cura el 50 % de la vida actual del que lo posee y gana +20 % de ataque y defensa (H11: «del huésped»; «自生» era errata de «自身»). No se puede poseer a uno ya poseído. El 史莱姆 queda dentro: no se le puede pegar, no actúa (R2) y muere cuando muere el huésped (H13). El 影子怪, al meterse, cuenta ya como muerto (H45); el huésped se queda con lo ganado hasta que muere, y nadie más puede poseerlo (R10) | −30 (el 影子怪, 0: 无成本) |
| 合并 | Se junta con otro monstruo igual que él que tenga al lado (H13): el resultado suma vida máxima y actual, ataque y defensa; lo demás, el valor más alto de los dos. Puede volver a juntarse con otro ya juntado | −10 |
| 扔石头 | 65 % a distancia, alcance 40; pierde un 10 % por cada 10 de distancia, mínimo 25 %: 65 − ((distancia / 10 − 1) × 10). Ejemplo del PDF: a 30, 45 % | −15 |
| 扔泥巴 | 15 % a distancia, alcance 20; velocidad del objetivo −15 (puntos) durante 5 s. «距离减少3%远程伤害，最低5%» | −5 |
| 投掷 | Lanza a un 史莱姆 que tenga al lado (sin él no se puede usar): 60 % del ataque **del 史莱姆**, a distancia, alcance 30, sin perder por la distancia. El 史莱姆 no sufre daño y se queda en la casilla libre más cercana al objetivo (H7). Solo en capítulos con 史莱姆 (ver «Reglas generales») | 0 |
| 二连击 | Dos golpes de 35 %; acierto y crítico de cada uno por separado | −20 |
| 连续打击 | Golpes de 20 % cada uno («最多» era errata, H15). El primero acierta seguro y cada golpe acertado baja un 10 % la probabilidad del siguiente (100, 90, 80…); el primero que falla acaba la habilidad. Pueden ser críticos | −40 |
| 嚎叫 | (狼嚎 en la definición del PDF) Los demás monstruos de su tipo del campo: +20 % de ataque y +10 de movimiento durante 10 s (no se acumula; usarla otra vez renueva) | −40 |
| 扑 | Este ataque, alcance +20: 55 % al objetivo y se mueve a una casilla vecina de él | −25 |
| 跳一下 | 70 % en el 3×3 a su alrededor, solo a personajes y sin fallar (H25, H26) | −40 |
| 突刺 | Este ataque, alcance +10: 70 % a la primera casilla en la dirección de su objetivo y 50 % a la segunda (H19: con el objetivo arriba, las dos casillas de arriba). Solo a personajes y sin fallar, como las áreas (R7) | −50 |
| 虚弱咒 | 15 % a distancia, alcance 50; ataque del objetivo −15 % durante 20 s (otra vez solo renueva) | −25 |
| 虚体咒 | 15 % a distancia, alcance 50; defensa del objetivo −15 % durante 20 s (otra vez solo renueva) | −25 |
| 黑死缠身 | A otro monstruo, élites incluidas, nunca a sí mismo, alcance 30, sin tirada de acierto (H29): le pone «黑死载体» hasta que muere (no se acumula). Cuando ese monstruo muere, suelta un 黑死咒 (el 10 % de **su** ataque, el del portador) a todos los personajes del 3×3 de alrededor, y se contagia como el del 普攻; cada personaje recibe como mucho uno. Vale aunque el 毒牙 ya haya muerto, y no le da energía (H25, H26, H30) | −30 |
| 跳远 | Salta, por encima de lo que haya en medio, a una casilla libre a 3 o menos (contadas como el movimiento, en 4 direcciones), y hace 65 % en el 3×3 con centro en la casilla donde cae (H25, H26). Se puede usar aunque no haya nadie, solo para moverse (H35) | −45 |
| 助燃 | Como 可燃, pero con «助燃物» | 0 |
| 强攻咒 | Ataque +15 % a otro monstruo (élites y jefes incluidos, nunca a sí mismo), alcance 50, sin tirada de acierto (H42), durante 20 s; otra vez solo renueva, y el mismo 强咒 no se acumula aunque se lo pongan dos (H42). No hace daño | −25 |
| 强体咒 | Como 强攻咒, pero defensa +15 % (el PDF lo llama otra vez «强攻咒»; errata, H41) | −25 |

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
| 横扫 | 50 % a 5 casillas en forma de U invertida hacia su objetivo (H19; el PDF decía 3×3): las 3 de delante y las 2 de los lados (dibujo abajo); solo a personajes y sin fallar (H25, H26) | −40 |
| 军令 | Los demás monstruos de su tipo del campo: enfriamiento −1,5 s | −50 |
| 虚速咒 | 15 % a distancia, alcance 50; velocidad del objetivo −15 % durante 20 s (otra vez solo renueva) | −30 |
| 虚视咒 | 15 % a distancia, alcance 50; acierto del objetivo −15 (puntos) durante 20 s (otra vez solo renueva) | −30 |
| 黑死爆发 | Todos los monstruos con 黑死载体 sueltan su 黑死咒 como si murieran, pero sin morir: se quedan con el 黑死载体, que dura hasta que mueren. Un personaje en el 3×3 de dos portadores recibe dos, uno de cada uno. Sin ningún 黑死载体 en el campo, no se puede usar (H31) | −50 |
| 引火 | Como 可燃, pero con «引火源» | 0 |
| 强速咒 | Como 强攻咒, pero velocidad +15 % | −30 |
| 强视咒 | Como 强攻咒, pero acierto +15 (puntos) (el PDF lo llama otra vez «强速咒»; errata, H41) | −30 |
| 潜入 | Se mete en un personaje que tenga al lado, el huésped, sin fallar (H47): le hace un daño verdadero del 20 % de la vida máxima **del huésped**, una vez, al entrar (H47), y le baja un 20 % el ataque y la defensa hasta que muere. No se puede meter en uno que ya tenga otro dentro. Al meterse cuenta ya como muerto (H45; el PDF: «宿主死亡后自己也死亡»); sus efectos siguen y en ese personaje no puede entrar otro (R10) | −30 (el 影子怪, 0: 无成本) |

横扫 con el objetivo arriba (E = el que la usa, X = casillas golpeadas); en las otras 3 direcciones, girado:

```
X X X
X E X
```

**大招** (definitiva; todas cuestan 100, salvo 焚)

| Habilidad | Qué hace |
|---|---|
| 窒息 | Se pega a un personaje. Cada vez que ese personaje hace una acción, recibe un 30 % del ataque del 史莱姆; mientras dure, el personaje recibe +15 % de daño y tiene +30 de odio con todos los enemigos (H23). El 史莱姆 recibe +25 % de daño; se le puede pegar (H13) y, si lo derrotan, se suelta. Mientras está pegado no actúa: solo hace ese 30 % (R2) |
| 报仇 | Daño de 75 % + el 30 % del odio que el objetivo tiene hacia él; ese odio se queda a 0 |
| 号令 | Los demás monstruos a 5×5 de él (H16): +20 % de ataque durante 10 s y su enfriamiento actual −50 % (usarla otra vez solo renueva el tiempo) |
| 咬痕 | 100 % al objetivo y le pone la marca «咬痕»: los demás monstruos de su tipo (H6) lo atacan solo a él durante 20 s (otra vez renueva) |
| 号召 | Invoca 2 básicos de su tipo (人族 y 魔族, al azar: ver «Reglas generales»); como mucho 2 invocados suyos a la vez |
| 返生 | Revive a los caídos que no sean ni 史莱姆 ni 不死族 (H21) como básicos de su tipo (人族 y 魔族, al azar), donde cayeron (si la casilla está ocupada, ese no); como mucho 3; el que ya revivió una vez no vuelve |
| 邪恶祈祷 | A todos los que tengan algún 虚咒 (虚弱咒, 虚体咒, 虚速咒, 虚视咒; «虚咒» desde la 3.ª versión del PDF): daño verdadero de 10 % + 5 % por cada tipo de 咒 que tenga, y renueva todos sus 咒, aunque no los pusiera él. No falla (H26); el daño verdadero se salta defensa y escudo (H27) |
| 进食 | Mata a un monstruo de su 3×3 que no sea élite ni jefe (H20) y se cura la vida actual de ese + el 15 % de la vida que le falta |
| 死亡呼唤 | A todos los del campo que tengan «病状» (de 病根): 20 % + 5 % por cada capa de 病状. A los que tengan «病入膏肓»: daño verdadero (H27) de 10 % + 5 % por cada segundo entero que le quede al 病入膏肓 («每剩1秒造成的伤害+5%»: puntos de % del ataque, con los segundos hacia abajo; con 20 s, 110 %; H33), y se lo quita. Con los dos efectos, recibe los dos daños, y las capas de 病状 se quedan (H34). No falla (H26) |
| 陨石 | Hace caer al momento un meteorito en cualquier casilla del 5×5 con él en el centro, aunque no haya nadie (dónde, lo decide la IA; H36): 100 % en el 3×3 con centro en esa casilla (H25, H26) |
| 焚 | Velocidad +50 % y movimiento +20 durante 20 s; usarlo otra vez con él activo renueva los 20 s (no se acumula). Cuesta **0 de energía y el 25 % de su vida actual**: vida perdida directamente, como el 流血 (sin defensa ni escudo, y no cuenta como golpe recibido); nunca lo mata. Como no gasta energía (y el 黑焰 nunca la gana: su 普攻 no da), lo puede usar cuando quiera; cuándo, lo decide la IA (H40) |
| 邪恶祝福 | A todos los del campo que tengan algún 强咒 (强攻咒, 强体咒, 强速咒, 强视咒): cada uno se cura el 10 % + 5 % por cada tipo de 强咒 que tenga de **su** vida máxima («魔物最大生命值», R9), y renueva todos sus 强咒, aunque no los pusiera él. Él también, si tiene alguno (se lo puede poner otro 魔神信徒); no falla (H43, H26). Es una curación antes del capítulo 6: vale (H43) |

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
| 坚硬 | Ataque +15 %, defensa +25 %, velocidad −30 % (lo que el PDF describe como 坚毅) |
| 畏战 (被动2) | Ataque −20 %, defensa −20 %, velocidad +20 %, movimiento +10 |
| 汲取 (被动2) | Sus habilidades activas roban el 15 % del daño que hacen (las pasivas, como 流血, no) |
| 容器 (被动2) | Al morir, revive dentro de un monstruo vivo al azar (H22), que hereda todas sus habilidades (容器 incluida) y sus números (la vida, en la misma proporción) |
| 病根 (被动2) | Cada vez que un personaje recibe daño de su 普攻 (el 黑死咒, también los saltos; no el de los portadores ni el 普攻 de otros monstruos; H32), gana una capa de «病状»: dura 30 s, cada capa nueva renueva el tiempo, hasta 3. Al llegar a 3 se le quitan todas y gana «病入膏肓» (no se acumula): durante 20 s, el daño de 普攻 que le haga el que le puso los 病状 («也就是自己»: él) es daño verdadero (H27). Volver a llegar a 3 capas renueva los 20 s |
| 眩晕 (被动2) | Cuando cualquiera de sus habilidades («任意技能»: también el 普攻, 重击, y el 大招, 陨石) le hace daño a un personaje, aunque el escudo lo pare entero, lo aturde 1,5 s (H37): si está en enfriamiento, su enfriamiento actual +1,5 s (el PDF ponía +1 s: «en los dos casos 1.5s», H37), y cada golpe suma el suyo; si ya lo tiene acabado, no puede actuar durante 1,5 s, y otro golpe mientras tanto vuelve a empezar el 1,5 s, sin sumarse (H38). **(mío)** No puede hacer ninguna acción: ni habilidad, ni poción, ni moverse |
| 火种 (被动2) | Cuando un objetivo tiene a la vez «可燃物», «助燃物» y «引火源», muere al momento. **(mío)** Es una muerte como cualquier otra: si algo lo revive (el efecto de líder del 商人, cuando se haga), vuelve sin las marcas |
| 无成本 | Ninguna de sus habilidades gasta energía. (El 影子怪 no tiene 普攻, así que nunca gana energía: sin esto no podría usar 附身 ni 潜入) |
| 狂犬 (被动2) | Daño que hace +10 %: a todo el de sus habilidades, no al 流血 (vida perdida, R4; H44). Las unidades que invoca también ganan «狂犬»: los 2 básicos de su 号召, como una pasiva más, y se la quedan aunque él muera (H44) |
| 虚体 (被动2) | No recibe ningún daño: no se le puede elegir como objetivo y las áreas de los personajes no le hacen nada, pero ocupa su casilla (H49). Sale del campo al meterse en alguien (附身, 潜入), y entonces cuenta como muerto; si quedan sueltos cuando mueren los demás monstruos, mueren solos (H45; ver «Reglas generales») |

### Dudas R1–R10 (salieron al meter las respuestas; R1–R4 contestadas el 2026-11-27, R5–R7 el 2026-11-29, R8–R10 el 2026-12-01)

- R1. Los básicos al azar de 人族 y 魔族 (号召, 返生): ¿también el 史莱姆? → **No: solo 哥布林, 骷髅兵 y 野狼.**
- R2. El 史莱姆 pegado a un personaje (窒息) o dentro de un monstruo (附身): ¿sigue actuando? → **No, en ninguno.**
- R3. 黏液: el 史莱姆 que lo deja está encima. ¿+20 como los demás 史莱姆? → **Sí, +20 también él.**
- R4. 流血: ¿la paran la defensa o el escudo? → **No: vida perdida directamente.**
- R5. El daño verdadero que se salta el escudo (H27), ¿también el de los personajes contra el escudo de los monstruos? →
  **Sí, en los dos bandos.** Cambia lo ya programado (hoy, como en eljuego.py, el escudo lo para): anotado en
  `MIGRACION.md`, «Cambios del usuario respecto a eljuego.py».
- R6. El daño verdadero, ¿con las reducciones de daño (p. ej. el −35 % de la habilidad 2 del 坦克)? → **Sí: solo se salta
  la defensa y el escudo.**
- R7. 突刺 (dos casillas a la vez), ¿cuenta como área para H25 y H26? → **Sí: solo a personajes y sin fallar.**
- R8. Con la respuesta a H45 (los 影子怪 sueltos mueren solos cuando acaba la batalla), ¿y un combate que empieza solo con
  影子怪?: ¿se juega hasta que se meten, se gana al empezar o no salen solos? → **Nunca salen solos: si el sorteo de un
  combate solo saca 影子怪, uno se cambia por otro normal del capítulo al azar.**
- R9. 邪恶祝福, «10%魔物最大生命值 + 咒种类数量 x 5%魔物最大生命值»: ¿la vida máxima del que se cura o la del 魔神信徒? →
  **La del que se cura.**
- R10. Un 影子怪 que se mete cuenta ya como muerto (H45): ¿siguen sus efectos?, ¿puede entrar otro en ese huésped? →
  **Siguen hasta que muere el huésped, y no puede entrar otro.**

### Dudas H25–H40 (los 3 魔将 del capítulo 2; contestadas el 2026-11-29)

Valen las propuestas, salvo en H27, H37 (b) y H39 (b), que el usuario cambió (lo suyo va entre comillas). Las
respuestas están metidas en las reglas y en cada habilidad.

- H25. ¿A quién dan las áreas y los contagios (跳一下, 横扫, 跳远, 陨石, el 黑死咒 que salta y el de un 黑死载体)? → **Solo a
  personajes; nunca a monstruos ni al que la usa.**
- H26. Las que dan a varios a la vez (las de H25, 死亡呼唤 y 邪恶祈祷), ¿tiran acierto con cada uno? → **No fallan, como la
  definitiva del 坦克; el crítico, cada uno el suyo.** El 黑死咒 al primer objetivo sí tira acierto (H28).
- H27. Daño verdadero de un monstruo contra el escudo de un personaje (propuesta: que el escudo lo parara, como hoy en
  el port) → **«daño verdadero ignora defensa y escudo».** De aquí salen R5 y R6.
- H28. 黑死咒: si falla al primero, ¿se contagia? ¿La energía, por uso o por golpe? → **No se contagia; +15 una vez, si
  acierta al primero.**
- H29. 黑死缠身: ¿a qué monstruos? → **A cualquier otro, élites incluidas; nunca a sí mismo; sin tirada de acierto.**
- H30. El 黑死咒 de un 黑死载体: ¿con el ataque de quién?, ¿aunque el 毒牙 haya muerto?, ¿se contagia?, ¿da energía al 毒牙?
  → **Con el del portador; sí; sí, y cada personaje recibe como mucho uno; no.**
- H31. 黑死爆发: ¿en el 3×3 de dos portadores, dos golpes? ¿Sin portadores? → **Sí, uno por portador; sin portadores no se
  puede usar.**
- H32. 病根: ¿qué 普攻 cuenta? → **Solo el 黑死咒 del 毒牙, con sus saltos.**
- H33. 死亡呼唤, «每剩1秒造成的伤害+5%»: ¿5 puntos de % del ataque por segundo (con 20 s, 110 %) o un 5 % más de ese 10 %
  (con 20 s, 20 %)? → **Puntos del ataque: 10 % + 5 % por segundo entero, hacia abajo.**
- H34. 死亡呼唤 a uno con 病状 y 病入膏肓 a la vez → **Los dos daños; las capas de 病状 se quedan.**
- H35. 跳远: ¿3 casillas como el movimiento, por encima de lo que haya?, ¿casilla libre?, ¿sin nadie, solo para moverse?
  → **Sí, sí y sí.**
- H36. 陨石: ¿al momento o con aviso?, ¿cualquier casilla del 5×5 con él en el centro? → **Al momento; sí (dónde, lo
  decide la IA).**
- H37. 眩晕: ¿«任意技能» incluye 重击 y 陨石?, ¿+1 s en enfriamiento frente a 1,5 s listo?, ¿cuenta un golpe que el escudo
  para entero? → **Sí; «en los dos casos 1.5s»; sí.**
- H38. 眩晕 otra vez → **En enfriamiento, cada golpe suma su 1,5 s; aturdido, otro golpe vuelve a empezar el 1,5 s.**
- H39. 可燃, 助燃 y 引火: ¿alcance?, ¿hay que acertar?, ¿a quién? → **Su alcance de ataque; «100% acierta»; solo a
  personajes.**
- H40. 焚: ¿renueva o se acumula?, ¿el 25 % de vida es un coste?, ¿cuando quiera? → **Renueva; sí, vida perdida
  directamente; sí (cuándo, lo decide la IA).**

### Dudas H41–H49 (los 3 normales del capítulo 3; contestadas el 2026-12-01)

Valen las propuestas, salvo en H43 y H45, que el usuario contestó con lo suyo (va entre comillas); H46 se decidió en R8,
que salió de la respuesta a H45. Las respuestas están metidas en las reglas y en cada habilidad.

- H41. El PDF describe dos veces «强攻咒» (+15 % de ataque y +15 % de defensa) y dos veces «强速咒» (+15 % de velocidad y
  +15 de acierto). → **Errata: la segunda de cada par es 强体咒 y 强视咒, como en la tabla.**
- H42. 强咒: ¿a quién?, ¿hay que acertar?, ¿se acumula el mismo si se lo ponen dos 魔神信徒? → **A otro monstruo al
  alcance, élites y jefes incluidos, nunca a sí mismo; sin tirada de acierto; el mismo no se acumula (solo renueva los
  20 s); distintos sí se juntan.**
- H43. 邪恶祝福 cura, y el 魔神信徒 sale en el capítulo 3 (H2: «curar, solo desde el capítulo 6»); propuesta: una
  excepción a H2 → **«la regla h2 es orientativa, en el cap 6 los enemigos tendrán habilidades de curación con más peso.
  si antes del c6 aparece curación no pasa nada».** Lo demás, como la propuesta: él también se cura si tiene algún 强咒, y
  no falla. De quién es la vida máxima, en R9.
- H44. 狂犬: ¿a qué daño?, ¿qué invocados la ganan? → **+10 % a todo el daño de sus habilidades, no al 流血; la ganan los 2
  básicos de su 号召, como una pasiva más, y se la quedan aunque él muera.**
- H45. 虚体: el 影子怪 no recibe daño y solo muere con su huésped, y hoy un combate se gana cuando no queda ningún enemigo
  vivo: uno suelto, o dentro de un personaje, haría imposible ganar (propuesta: se gana cuando solo quedan 影子怪) →
  **«en el momento que el 影子怪 se mete en un enemigo o personaje cuenta ya como muerto tras aplicar sus efectos,
  teóricamente no puede quedar ninguno en campo después de 20s aprox ya que en ese momento ya habrán metido en algún
  objetivo, si llegase a ser el caso de terminar la batalla con 影子怪 vivos, como no poseen ninguna manera efectiva de
  realizar daño se morirán automáticamente».**
- H46. Con H45, un combate de solo 影子怪 se ganaría al empezar → **Nunca salen solos: si el sorteo solo saca 影子怪, uno se
  cambia por otro normal del capítulo al azar** (R8).
- H47. 潜入: ¿a quién?, ¿hay que acertar?, ¿el 20 % es una vez? → **Solo a personajes; no falla, como 附身 y 窒息; el 20 %,
  una vez, al entrar (daño verdadero); el −20 % de ataque y defensa dura hasta que el personaje cae.**
- H48. 附身 («需为不同于自身的敌人»): ¿un 影子怪 puede meterse en otro 影子怪? → **No: «不同于自身» = de otra clase que él
  (tampoco un 史莱姆 en otro 史莱姆). En élites y jefes, sí.**
- H49. Un 影子怪 suelto: ¿se le puede atacar? → **No se le puede elegir como objetivo y las áreas de los personajes no le
  hacen nada, pero ocupa su casilla.**

### Para cuando se implementen (propuestas mías, se decidirán con esa fase)

- La mitad nueva de 分裂: una copia (mismo tipo y mismas habilidades); su energía y su enfriamiento, en la propuesta.
- 合并: el resultado se queda en la casilla del que la usa.
- 窒息: el 史莱姆 no ocupa casilla propia; va con el personaje (para pegarle hay que tener a ese personaje al alcance).
- Invocados y revividos: como un normal del piso en que se está, con sus habilidades sorteadas.
- 突刺 solo con el objetivo en línea recta (si no, no le daría); 横扫, con el objetivo en una de las 4 casillas vecinas.
- Las 13 de ahora se quitan del todo al implementarlas: `HabilidadesEnemigo`, las casillas de `Enemigo` y la IA de ahora
  (`IAEnemigo`, con la parte de «IA de nivel 5» de cada clase) se rehacen con la IA nueva.
- 眩晕: el 1,5 s que se suma al enfriamiento que corre cuenta desde ahí como el resto (si cambia la velocidad, se ajusta
  con él, como dice «Velocidad que cambia en pleno combate» en `DISENO_ATB.md`); el 1,5 s sin actuar de uno que estaba
  listo es tiempo fijo (solo lo cambia el multiplicador del tiempo).

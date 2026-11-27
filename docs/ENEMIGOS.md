# Enemigos por capítulo y piso — para darles habilidades propias

Pedido del usuario (2026-11-20): cada enemigo tendrá sus propias habilidades, para que no sean genéricos. Esta
es la lista de los que salen hoy, sacada de los datos del original (sección 章节 de datos_juego.json y las
funciones 普通战斗, 临时战斗, 精英怪, 头目事件, 临时头目 y 本层头目名字 de eljuego.py). La columna «Habilidades»
está vacía para rellenarla. Hasta entonces el combate usa las 13 habilidades enemigas de ahora: cada
enemigo saca 4 al azar según su tipo (普怪, 精英怪, 头目, 终章头目).

**2026-11-27**: el usuario mandó la primera tanda (PDF nuevo, pp. 15–17; copia en
`docs/diseno/2026-11-27_角色故事和更多内容.pdf`): las habilidades de 14 enemigos de los capítulos 1 y 2 y un tipo
(类型) para cada uno. Están en «Habilidades propias», al final, con sus dudas (H1–H24). Aún sin implementar.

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

## Dudas para cuando se diseñen

- ¿Un enemigo que sale en varios sitios lleva las mismas habilidades en todos? Son el 魔王 (capítulo 1 y
  第九章 阳), el 魔神 (capítulos 3, 4/5 según la ruta y 8), el 天神 (4/5 según la ruta y 6), los 眷属
  (capítulos 3, 4 y 5) y las listas compartidas de 4/5 y 7/8.
- ¿La élite («精英» + normal) tiene las mismas habilidades que el normal, más fuertes, o alguna más?
- ~~¿Cuántas habilidades tiene cada enemigo?~~ **Contestada el 2026-11-27**: 6, una de cada grupo (abajo). Hoy
  son 4, una por casilla, y cuál toca en cada una es por sorteo: básico (平A格: 平A, 至尊平A), golpe fuerte
  (重击格: 重击, 蛮横重击, 嗜血), curarse o protegerse (吃草格: 吃草, 霸气吃草, 变硬, 汲取) y definitiva con la
  energía llena (大招格: 大招, 究极大招, 自爆, 俱焚). La IA de nivel 5 razona por casillas.

## Habilidades propias (PDF del 2026-11-27, pp. 15–17)

Lo que dice el PDF va tal cual; lo mío va marcado **(mío)**. Sin implementar.

**Regla**: «每个敌人总共6个技能，从自身技能池随机获得一个（平分权重）» — cada enemigo tiene 6 habilidades: de cada
grupo (普攻, 技能1, 技能2, 大招, 被动1, 被动2) saca **una** al azar de su lista, todas con el mismo peso. Las
pasivas van siempre; las otras 4 se usan (como las 4 casillas de hoy: 普攻 ≈ 平A格, 大招 ≈ 大招格).
Cada enemigo tiene además un **tipo (类型)**: 史莱姆, 哥布林, 不死族, 狼族, 人族 o 魔族. Lo usan las habilidades
que hablan de «monstruos del mismo tipo».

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
| 人族 | 黑骑士 | 打击, 劈, 砍, 重击 | 投掷, 投掷, 二连击, 连续打击 | 变硬, 反击, 军令, 横扫 | 号令, 号召 | 暴君, 孤狼, 高傲 | — |
| 魔族 | 魔王 | *(fila vacía)* | | | | | |
| 哥布林 | 残党哥布林 | 打击, 撞击 | 扔石头, 扔泥巴, 投掷 | 怂恿, 噪音 | 报仇, 号令 | 乌合之众, 人多势众, 狗仗人势 | 畏战 |
| 不死族 | 逃兵骷髅 | 打击, 劈 | 投掷, 二连击, 连续打击 | 变硬, 反击 | 报仇, 号令 | 脆硬, 乌合之众, 人多势众 | 畏战 |
| 狼族 | 魔狼 | 撕咬, 撞击 | 嚎叫, 扑 | 变硬, 嗜血 | 咬痕, 号召 | 流血, 孤狼 | 汲取 |
| 人族 | 邪教徒 | 巫毒咒 | 虚弱咒, 虚体咒 | 虚速咒, 虚视咒 | 邪恶祈祷 | 狗仗人势, 入魔 | — |
| 魔族 | 魔将「断角」 | 劈, 砍 | 突刺, 二连击 | 反击, 横扫 | 号令, 号召, 进食 | 暴君, 流血, 疯狂 | — |
| 魔族 | 魔将「鸦羽」 | 打击, 重击 | 连续打击, 二连击 | 变硬, 嗜血 | 返生 | 流血, 孤狼, 暴君 | 容器 |

Faltan 52: el 魔王, 魔将「毒牙」, 魔将「石拳」, 最后的魔将「黑焰」 y todos los de los capítulos 3–9.
Los 3 primeros normales del capítulo 2 copian a uno del 1 y le añaden algo: 残党哥布林 y 逃兵骷髅 = 哥布林 y 骷髅兵 +
畏战; 魔狼 = 野狼 + 号召 (大招) + 汲取.

### Qué hace cada una

Los % son del ataque del que la usa, salvo que se diga otra cosa. «A distancia» = 远程伤害. Alcance en las unidades
del PDF (10 = una casilla). Energía: + la que da, − la que gasta (la llena es 100).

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
| 分裂 | Se parte en dos; cada mitad, con la mitad de vida máxima, ataque y defensa | −40 |
| 附身 | Posee a un monstruo de una casilla vecina («需为不同于自身的敌人»): le cura el 50 % de su propia vida actual y sube un 20 % el ataque y la defensa «自生» (¿自身?). Si el huésped muere, él también. No se puede poseer a uno ya poseído | −30 |
| 合并 | Se junta con otro monstruo igual que él: el resultado suma vida máxima y actual, ataque y defensa; lo demás, el valor más alto de los dos. Puede volver a juntarse con otro ya juntado | −10 |
| 扔石头 | 65 % a distancia, alcance 40; pierde un 10 % por cada 10 de distancia, mínimo 25 %: 65 − ((distancia / 10 − 1) × 10). Ejemplo del PDF: a 30, 45 % | −15 |
| 扔泥巴 | 15 % a distancia, alcance 20; velocidad del objetivo −15 (puntos) durante 5 s. «距离减少3%远程伤害，最低5%» | −5 |
| 投掷 | Lanza a un 史莱姆 vecino: 60 % del ataque **del 史莱姆**, a distancia, alcance 30, sin perder por la distancia | 0 |
| 二连击 | Dos golpes de 35 %; acierto y crítico de cada uno por separado | −20 |
| 连续打击 | Golpes seguidos de «最多20%»; el primero acierta seguro y cada uno siguiente un 10 % menos (100, 90, 80…); pueden ser críticos | −40 |
| 嚎叫 / 狼嚎 | Los monstruos «iguales que él» del campo: +20 % de ataque y +10 de movimiento durante 10 s (no se acumula; usarla otra vez renueva) | −40 |
| 扑 | Este ataque, alcance +20: 55 % al objetivo y se mueve a una casilla vecina de él | −25 |
| 跳一下 | 70 % en el 3×3 a su alrededor | −40 |
| 突刺 | Este ataque, alcance +10: 70 % a la primera casilla de delante y 50 % a la segunda | −50 |
| 虚弱咒 | 15 % a distancia, alcance 50; ataque del objetivo −15 % durante 20 s (otra vez solo renueva) | −25 |
| 虚体咒 | 15 % a distancia, alcance 50; defensa del objetivo −15 % durante 20 s (otra vez solo renueva) | −25 |

**技能2**

| Habilidad | Qué hace | Energía |
|---|---|---|
| 腐蚀 | 10 % a distancia, alcance 30, sin perder por la distancia; el objetivo pierde 10 de defensa para todo el combate, y 5 más cada vez que vuelva a darle | −30 |
| 黏液 | Deja un charco en su casilla: quien esté en él (monstruo o personaje), velocidad −20; los demás 史莱姆, +20 | −20 |
| 怂恿 | Un «单位» al azar a 5×5 de él actúa ya, con +20 % de daño en esa acción | −30 |
| 噪音 | 10 % a distancia, alcance 20, sin perder por la distancia; acierto del objetivo −10 (puntos) durante 5 s (no se acumula, renueva) | −25 |
| 变硬 | Escudo del 20 % de su defensa durante 15 s (no se acumula; usarla otra vez renueva el tiempo) | −30 |
| 反击 | Durante 5 s, el daño que reciba se lo devuelve entero (100 %) «给目标» | −30 |
| 嗜血 | +25 % de ataque durante 15 s (no se acumula, renueva) | −30 |
| 横扫 | 50 % en un 3×3 a un lado de él, hacia donde la lanza | −40 |
| 军令 | Los monstruos de su mismo tipo del campo (él no): enfriamiento −1,5 s | −50 |
| 虚速咒 | 15 % a distancia, alcance 50; velocidad del objetivo −15 % durante 20 s (otra vez solo renueva) | −30 |
| 虚视咒 | 15 % a distancia, alcance 50; acierto del objetivo −15 (puntos) durante 20 s (otra vez solo renueva) | −30 |

**大招** (definitiva; todas cuestan 100)

| Habilidad | Qué hace |
|---|---|
| 窒息 | Se pega a un personaje: cada vez que este actúa, recibe un 30 % del ataque (del 史莱姆); «嘲讽值+30点，受到的伤害+15%». El 史莱姆 recibe +25 % de daño; si lo derrotan, se suelta |
| 报仇 | Daño de 75 % + el 30 % del odio que el objetivo tiene hacia él; ese odio se queda a 0 |
| 号令 | Los monstruos a 5×5: +20 % de ataque durante 10 s y su enfriamiento actual −50 % (usarla otra vez solo renueva el tiempo) |
| 咬痕 | 100 % al objetivo y le pone la marca «咬痕»: los monstruos «iguales que él» lo atacan solo a él durante 20 s (otra vez renueva) |
| 号召 | Invoca 2 «monstruos básicos» de su tipo; como mucho 2 invocados suyos a la vez |
| 返生 | Revive a los caídos «非史莱姆、不死族» como monstruos básicos de su tipo, donde cayeron (si la casilla está ocupada, ese no); como mucho 3; el que ya revivió una vez no vuelve |
| 邪恶祈祷 | A todos los que tengan algún 咒 (虚弱咒, 虚体咒, 虚速咒, 虚视咒): daño verdadero de 10 % + 5 % por cada tipo de 咒 que tenga, y renueva todos sus 咒, aunque no los pusiera él |
| 进食 | Mata a un monstruo de su 3×3 y se cura la vida actual de ese + el 15 % de la vida que le falta |

**被动1 y 被动2** (siempre activas)

| Habilidad | Qué hace |
|---|---|
| 柔软 | Ningún golpe le quita más del 25 % de su vida máxima |
| 乌合之众 | Por cada monstruo vivo de su tipo: +5 % de ataque y +3 % de defensa, hasta 5 veces |
| 人多势众 | Por cada monstruo vivo (de cualquier tipo): +5 % de velocidad, hasta 3 veces |
| 狗仗人势 | Si hay una élite o un jefe en el campo: +15 % de ataque, +10 % de defensa y +10 % de velocidad (no se acumula) |
| 脆硬 | Defensa +50 %; si un solo golpe le quita más del 50 % de su vida máxima, muere |
| 流血 | Cada vez que hace daño, con un 30 % de probabilidad pone «流血»: el objetivo pierde el 2 % de su vida máxima «每轮» hasta que lo curen; volver a ponerlo suma un 1 %, hasta el 5 % |
| 暴君 | Cuando actúa, todos los monstruos del campo: enfriamiento actual −33 % |
| 孤狼 | Si es el único monstruo vivo: +100 % de ataque y +30 % de velocidad |
| 高傲 | Por cada monstruo vivo de otro tipo: +10 % de ataque, hasta 3 veces |
| 入魔 | Ataque −15 %, defensa −15 %, velocidad +20 % |
| 疯狂 | Ataque +25 %, defensa −25 % |
| 畏战 (被动2) | Ataque −20 %, defensa −20 %, velocidad +20 %, movimiento +10 |
| 汲取 (被动2) | Sus habilidades activas roban el 15 % del daño que hacen (las pasivas, como 流血, no) |
| 容器 (被动2) | Al morir, revive dentro de cualquier monstruo vivo, que hereda todas sus habilidades (容器 incluida) y sus números (la vida, en la misma proporción) |

### Dudas (H)

Las que conviene contestar **antes de diseñar los 52 que faltan** (cambian cómo se diseñan):
- H1. **Lo viejo y lo nuevo**: ¿las 13 de ahora (平A, 吃草, 大招, 自爆…) desaparecen cuando todos tengan las suyas?
  4 nombres ya existen con otros números y otra función: 重击 (hoy golpe fuerte de 60 % que gasta 10; ahora básico de
  80 % que da 15), 变硬 (hoy escudo del 75 % de la defensa, con tope de 150, y 15 s de espera para repetir; ahora 20 %
  que dura 15 s, gasta 30), 嗜血 (hoy +30 % y gasta 10; ahora +25 % y gasta 30) y 汲取 (hoy golpe que cura; ahora pasiva).
- H2. **Curarse**: ninguna de las nuevas es un 吃草, y la IA de los niveles 1–5 «se retira y se cura» (duda A3 de
  `DISENO_ATB.md`). ¿Cómo se cura ahora un enemigo?
- H3. ¿La élite («精英» + normal) usa la misma lista que el normal?
- H4. ¿Un enemigo que sale en varios capítulos lleva la misma lista en todos (魔王, 魔神, 天神, los 眷属, las
  listas compartidas de 4/5 y 7/8)? (Ya estaba arriba.)
- H5. **«Básico de su tipo»** (号召, 返生): ¿cuál es? 哥布林 → ¿哥布林 o 残党哥布林 según el capítulo? 人族 (黑骑士,
  capítulo 1) y 魔族 (los 魔将, capítulo 2) no tienen un normal de su tipo en su capítulo.
- H6. **Tipo o igual**: 嚎叫 y 咬痕 dicen «与自身相同的魔物» (iguales que él) y 乌合之众, 军令 y 号召, «相同类型» (su
  tipo). ¿El 嚎叫 del 狼人队长 sube solo a otros 狼人队长 o a todo el 狼族?
- H7. **投掷 sin 史莱姆**: en el capítulo 2 no salen 史莱姆, y 残党哥布林 y 逃兵骷髅 la tienen en su 技能1 (1 de 3).
  ¿Se queda así? Sin un 史莱姆 al lado, ¿no se puede usar? ¿Qué le pasa al 史莱姆 lanzado (sufre daño, se queda junto
  al objetivo)?

Nombres y erratas:
- H8. 嚎叫 (en la tabla) y 狼嚎 (en la definición): ¿la misma?
- H9. 黑骑士: 投掷 sale dos veces en su 技能1. ¿Errata o pesa el doble?
- H10. 魔王: fila vacía (sale en el capítulo 1 y en 第九章 阳).
- H11. 附身: «提升20%自生攻击力与防御力»: ¿el ataque y la defensa del que posee (自身) o del huésped?

Para implementarlas (se pueden contestar más adelante):
- H12. **Distancia**: ¿el daño a distancia pierde con la distancia por regla general? 扔石头 lo dice (−10 % cada 10),
  扔泥巴 «−3 %» (¿cada 10?), y 投掷, 腐蚀 y 噪音 dicen que no. ¿Y 巫毒咒 y los cuatro 咒?
- H13. **Dónde queda cada uno en la rejilla**: la segunda mitad de 分裂 (¿casilla vecina libre?, ¿y si no hay?), el
  resultado de 合并 (¿tienen que estar al lado?), el que posee con 附身, el 史莱姆 pegado con 窒息. ¿Se les puede pegar?
  ¿Con cuánta vida actual queda cada mitad de 分裂?
- H14. 流血 «每轮»: en tiempo real no hay rondas. ¿Cada 5 s (la regla de N turnos = 5·N s)?
- H15. 连续打击 «最多20%»: ¿cada golpe hace un 20 % o es un 20 % en total? ¿Cuántos golpes como mucho?
- H16. ¿Cuenta él mismo? 怂恿 («随机一名单位»: ¿solo monstruos?, ¿él puede salir?), 号令 y 暴君 (él acaba de actuar),
  人多势众 y 狗仗人势 (¿vale si la élite o el jefe es él?).
- H17. 黏液: ¿cuánto dura el charco? ¿Puede haber varios?
- H18. 反击 «反弹给目标»: ¿a quien le pegó? ¿Lo devuelto pasa por la defensa?
- H19. 横扫 y 突刺: ¿«delante» es hacia su objetivo (en las 4 direcciones)?
- H20. 进食: ¿cualquier monstruo, élite o jefe incluidos?
- H21. 返生 «非史莱姆、不死族»: ¿los que no son ni 史莱姆 ni 不死族, o los 不死族 que no son 史莱姆?
- H22. 容器: ¿en qué monstruo revive (al azar, el más fuerte…)?
- H23. 窒息: «嘲讽值+30点，受到的伤害+15%» ¿son del personaje? ¿El odio sube hacia todos los enemigos o solo hacia el
  史莱姆?
- H24. Energía: ¿los básicos la dan solo si aciertan (como hoy)? ¿Las que gastan, gastan aunque fallen? (Hoy depende
  de la habilidad.)

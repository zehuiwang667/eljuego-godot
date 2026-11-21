# Enemigos por capítulo y piso — para darles habilidades propias

Pedido del usuario (2026-11-20): cada enemigo tendrá sus propias habilidades, para que no sean genéricos. Esta
es la lista de los que salen hoy, sacada de los datos del original (sección 章节 de datos_juego.json y las
funciones 普通战斗, 临时战斗, 精英怪, 头目事件, 临时头目 y 本层头目名字 de eljuego.py). La columna «Habilidades»
está vacía para rellenarla. Hasta entonces el combate usa las 13 habilidades enemigas de ahora: cada
enemigo saca 4 al azar según su tipo (普怪, 精英怪, 头目, 终章头目).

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
| 史莱姆 | Slime | normal | |
| 哥布林 | Goblin | normal | |
| 骷髅兵 | Soldado Esqueleto | normal | |
| 野狼 | Lobo Salvaje | normal | |
| 哥布林王 | Rey Goblin | jefe, pisos 0, 4, 8 | |
| 骷髅将军 | General Esqueleto | jefe, pisos 1, 5, 9 | |
| 狼人队长 | Capitán Hombre Lobo | jefe, pisos 2, 6 | |
| 黑骑士 | Caballero Negro | jefe, pisos 3, 7 | |
| 魔王 | Rey Demonio | jefe final, piso 10 | |

## 第二章「魔王残党」

| Enemigo | En español | Dónde | Habilidades |
|---|---|---|---|
| 残党哥布林 | Goblin Rezagado | normal | |
| 逃兵骷髅 | Esqueleto Desertor | normal | |
| 魔狼 | Lobo Demoníaco | normal | |
| 邪教徒 | Sectario | normal | |
| 魔将「断角」 | General Demonio «Cuerno Roto» | jefe, pisos 0, 4, 8 | |
| 魔将「鸦羽」 | General Demonio «Pluma de Cuervo» | jefe, pisos 1, 5, 9 | |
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
- ¿Cuántas habilidades tiene cada enemigo? Hoy son 4, una por casilla, y cuál toca en cada una es por sorteo:
  básico (平A格: 平A, 至尊平A), golpe fuerte (重击格: 重击, 蛮横重击, 嗜血), curarse o protegerse (吃草格: 吃草,
  霸气吃草, 变硬, 汲取) y definitiva con la energía llena (大招格: 大招, 究极大招, 自爆, 俱焚). La IA de nivel 5
  razona por casillas.

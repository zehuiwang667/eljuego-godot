# Diseño nuevo: flujo de la partida, equipo, logros y DLC — ANOTADO, NO IMPLEMENTADO

Origen: PDF del usuario «角色故事和更多内容.pdf» (2026-11-20), pp. 1–4 y 13; copia en `docs/diseno/`. La versión
del 2026-11-27 (misma carpeta) repite esas páginas (solo corrige «一下» → «以下» en la p. 10) y añade las pp. 14–17
(«从这里开始是新内容»): el nombre nuevo del 虎杖悠仁, los logros 1001–1010 y las habilidades enemigas (`ENEMIGOS.md`).
Lo de abajo es lo que dice el PDF; lo mío va marcado **(mío)**. El combate y el equipo en combate están en
`DISENO_ATB.md`.

El original ya tiene casi todo el esqueleto: capítulos (sección 章节 de datos_juego.json: 11 capítulos con
enemigos, jefes, textos), rutas y finales (路线和结局: 10 finales + medio), 28 logros (结局、成就, todos
ocultos: 9 de clase, 10 de capítulo, 9 de talento) y partidas guardadas (存档). Lo nuevo de abajo los cambia.

## Flujo de la partida

- **La primera vez**: abrir el juego → elegir idioma → elegir partida guardada → elegir capítulo → elegir
  personaje → combate…
- **Después**: abrir el juego → elegir partida guardada → «continuar», que lleva directamente al combate,
  o elegir capítulo → elegir personaje → combate…

Texto exacto del PDF para «después»: «(1)打开游戏 - (2)选择存档 - (3)继续游戏-->跳到(5)/(3)选择章节 - (4)选择角色
- (5)对战...».

## Modo equipo (组队模式)

- Se desbloquea al acabar el capítulo 1. Desde entonces, en cada capítulo se elige un personaje desbloqueado
  como **líder** (cada líder da un efecto distinto: tabla en `DISENO_ATB.md`) y **hasta 3 compañeros**
  (equipo de 4 como mucho).
  - Matiz del usuario (2026-11-21, duda E3 de `DISENO_ATB.md`): al empezar solo está el 战士, así que el
    capítulo 1 se juega con él; pero si el jugador desbloquea 刺客 y 商人 sin acabar el capítulo 1, puede
    meterlos en el equipo al empezar una partida nueva. Un personaje por linaje (E2).
- El jugador tiene que repartir las joyas y subir las habilidades con cabeza: **el nivel de las
  habilidades y el efecto de los amuletos son de cada personaje**, no se comparten.

## Nombres de los personajes

Salen en los logros (no en DLC): 阿尔纳维克 (战士), 海姆斯 (坦克), 缇奥克娜 (刺客), 安卡卢登 (商人).
Sus historias son DLC (abajo). Las formas avanzadas son del mismo personaje: 阿尔纳维克 (狂战士, 重装骑士), 海姆斯
(荆棘盾兵, 前线装甲), 缇奥克娜 (拳脚武师, 虎杖悠仁); el 商人 no tiene.

**虎杖悠仁 → gagagugu** (2026-11-27): «刺客：虎杖悠仁 游戏内名称全改为：gagagugu» — en el juego, la forma avanzada
del 刺客 se llama gagagugu en todas partes. **Hecho en la fase 10 (2026-12-02)**: igual en chino, español e inglés, en
todo lo que ve el jugador (sección 名字 de datos_atb.json, que `Idioma` pone encima de 名字翻译表 y 中文显示名字表; también en
los textos que ya lo nombran con 名()); las claves internas (虎杖悠仁_…, el nombre de la clase en los datos) se quedan como
están. Respuesta P8.

## Logros (成就)

### Rareza (cómo se ven antes de desbloquearlos)

| | Icono | Nombre | Cómo se consigue | Recompensa |
|---|---|---|---|---|
| 普通成就 | sí | sí | sí | sí |
| 隐藏成就 | sí | sí | «？？？» | sí |
| 超级隐藏成就 | «？» | «？？？» | «？？？» | sí |

### Tipos

必定解锁 (se consiguen jugando normal), 进行指定行为解锁 (hay que hacer algo concreto) y 综合解锁 (el resto).
**(mío)** El PDF no dice de qué tipo es cada logro; la lista va bajo el título «通关解锁».

### Lista

| Nº | 名称 | Cómo se consigue | Desbloquea | Rareza |
|---|---|---|---|---|
| 0001 | 初生勇者不怕魔王 | Acabar el capítulo 1 por primera vez | 第二章, 海姆斯 | 普通 |
| 0002 | 打了小的，来了老的 | Acabar el capítulo 2 por primera vez | 第三章 | 普通 |
| 0003 | 我回来了！ | Llegar por primera vez al piso 10 del capítulo 3 | talentos 恶魔的低语 y 天使的馈赠, 第四章 | 普通 |
| 0004 | 传颂者 | Ver el 结局1 | pociones de tipo «持续» | 普通 |
| 0005 | 反目成仇 | Ver el 结局2 | pociones de tipo «强效» | 普通 |
| 0006 | 血肉之躯 钢铁之心 | Ver el 结局3 | pociones de tipo «不可逆» | 普通 |
| 0007 | 事不过三 | Tener los 结局1, 结局2 y 结局3 | 第五章 | 普通 |
| 0008 | 以人之力 比肩神明 | Acabar el capítulo 5 por primera vez | 第六章; 魔神的血刃, 魔神铠, 魔神的恶念 | 普通 |
| 0009 | 你这个老6 | Acabar el capítulo 6 por primera vez | 第九章 阴, 第九章 阳; 天使的光环, 天使的羽翼, 天使的垂怜 | 普通 |
| 0010 | 斩暗日 | Acabar 第九章 阴 por primera vez | 天魂 | 普通 |
| 0011 | 劈明月 | Acabar 第九章 阳 por primera vez | 人魂 | 普通 |
| 0012 | 日月无辉 | Acabar 第九章 阳 y 第九章 阴 | 第九章 和 | 普通 |
| 0013 | 还有第二关？ | Acabar 第九章 和 por primera vez | nada | 普通 |
| 0014 | 你是谁？ | Perder contra el 魔神 en el 魔界 | 第七章 | 普通 |
| 0015 | 假如... | Perder contra el humano desconocido (陌生的人类) en el 魔界 | nada | 普通 |
| 0016 | 我命由我不由天 | Acabar el capítulo 3 por primera vez | 地魂 | 隐藏 |
| 0017 | 结束...了吗？ | Ganar al 魔神 en el 魔界 | nada | 隐藏 |
| 0018 | 没有假如 | Ganar al humano desconocido en el 魔界 | nada | 隐藏 |
| 0019 | 三连胜 | Ganar 3 apuestas seguidas en el casino | 缇奥克娜 | 普通 |
| 0020 | 迟来的财富 | Comprar todo lo de la tienda de una vez | 安卡卢登 | 普通 |
| … | «先空着，还没想好» | | | |

**Logros de líder** (2026-11-27, tipo 进行指定行为解锁): cada uno desbloquea el efecto de líder (队长效果) de un
personaje o forma. Todos: «以 X 为队长在魔界打败曾经的自己» — ganar a «tu yo de antes» en el 魔界 con X de líder.
Contestan lo que quedó pendiente en la fase 8 («más adelante te diré cómo se desbloquea»; `DISENO_ATB.md`).

| Nº | 名称 | Líder (X) | Desbloquea | Rareza |
|---|---|---|---|---|
| 1001 | 以旧影迈向新生 | 阿尔纳维克 (forma básica: 战士) | su efecto de líder | 超级隐藏 |
| 1002 | 守护的初心 | 海姆斯 (forma básica: 坦克) | su efecto de líder | 超级隐藏 |
| 1003 | 真金难买贱命 | 缇奥克娜 (forma básica: 刺客) | su efecto de líder | 超级隐藏 |
| 1004 | 贪婪的本质是... | 安卡卢登 (forma básica: 商人) | su efecto de líder | 超级隐藏 |
| 1005 | 世界以痛吻我 | 阿尔纳维克 (狂战士) | el de esa forma | 超级隐藏 |
| 1006 | 坚硬的外壳，脆弱的内心 | 阿尔纳维克 (重装骑士) | el de esa forma | 超级隐藏 |
| 1007 | 带刺“玫瑰” | 海姆斯 (荆棘盾兵) | el de esa forma | 超级隐藏 |
| 1008 | 我不入地狱... | 海姆斯 («前锋装甲») | el de esa forma | 超级隐藏 |
| 1009 | 还是我的回合 | 缇奥克娜 (拳脚武师) | el de esa forma | 超级隐藏 |
| 1010 | 一拳一个小朋友 | 缇奥克娜 (gagagugu) | el de esa forma | 超级隐藏 |

El PDF escribe «天赋恶魔的低于»: en el original el talento se llama 恶魔的低语.

## Dudas abiertas

- P1. Las 6 clases avanzadas (狂战士, 重装骑士, 荆棘盾兵, 前线装甲, 虎杖悠仁, 拳脚武师) no tienen logro en la
  lista. ¿Se siguen desbloqueando como en el original (logros de clase al encontrar el 突破 en el
  entrenamiento) o van en los logros «por pensar»?
- P2. Los 28 logros del original son todos ocultos y desbloquean clases, capítulos y talentos. ¿La lista
  nueva los sustituye entera (con sus condiciones nuevas, p. ej. 地魂 al acabar el capítulo 3)?
- P3. Las pociones 持续 / 强效 / 不可逆 se desbloquean con los finales 1, 2 y 3. ¿Hasta entonces no salen en
  la tienda? (Hoy salen siempre.)
- P4. 0014, 0015, 0017 y 0018 dicen «在魔界». En el original, 第八章 es «魔界» (jefe final 魔神) y 第七章
  es «另一边» (jefe final 人类). ¿«陌生的人类» es el 人类 del 第七章, y «在魔界» vale para los dos capítulos?
- P5. ¿De qué tipo (必定 / 指定行为 / 综合) es cada logro? ¿Hacen falta iconos (arte)? (Los 1001–1010 ya lo dicen:
  进行指定行为解锁.)
- P6. «曾经的自己» de los logros 1001–1010: ¿qué combate es? En eljuego.py hay 4 jefes «以前的你» (快照头目: toman los
  números —no las habilidades— de una partida anterior del jugador): el 魔神 del 第八章 (= tú en el 第六章, ruta 恶魔), el
  人类 del 第七章 (= tú en el 第八章) y los dos 陌生人 del 第九章 和. ¿Es el 魔神 del 第八章, el 人类 del 第七章 (duda P4), los
  dos, o un combate nuevo contra una copia del propio líder?
- P7. El logro 1008 dice «前锋装甲»; en todo lo demás es 前线装甲. ¿Errata?
- ~~P8. gagagugu: ¿igual en chino, español e inglés? ¿Se cambia también en los textos que ya hablan de 虎杖悠仁 (la
  pasiva pre-avanzada del 刺客: «可转职：【虎杖悠仁】【拳脚武师】»)? (Con 名() sale solo al cambiar la fila.)~~ **Contestada el
  2026-12-02**: igual en los tres idiomas, y también en esos textos (aceptó la propuesta). Hecho en la fase 10.
- P9. (2026-11-27) El usuario: «en la historia 魔王 es el jugador del pasado, como en la primera vez no se ha
  guardado» (por eso sus habilidades salen de las listas de 4 jefes; `ENEMIGOS.md`). En eljuego.py el 魔王 no es un
  快照头目. ¿Pasa a serlo (con los números de una partida anterior, cuando la haya)? ¿De qué partida se guarda?

## DLC (no se hace ahora; se deja vacío a propósito)

- **Historias de los personajes (角色故事)**: «因其包含的内容以后当作DLC推出，先不做». Texto en la p. 1 del PDF.
- **Casino nuevo**: tres juegos (dados, ruleta, tragaperras), «待完善». «先不做，仅保留原版赌场»: se queda el
  casino del original (赌场(): apuestas 10 / 25 / 50, probabilidad de ganar 50 / 25 / 10 %, paga ×2).

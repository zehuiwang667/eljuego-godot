# Diseño nuevo: flujo de la partida, equipo, logros y DLC — ANOTADO, NO IMPLEMENTADO

Origen: PDF del usuario «角色故事和更多内容.pdf» (2026-11-20), pp. 1–4 y 13; copia en `docs/diseno/`.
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
Sus historias son DLC (abajo).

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
- P5. ¿De qué tipo (必定 / 指定行为 / 综合) es cada logro? ¿Hacen falta iconos (arte)?

## DLC (no se hace ahora; se deja vacío a propósito)

- **Historias de los personajes (角色故事)**: «因其包含的内容以后当作DLC推出，先不做». Texto en la p. 1 del PDF.
- **Casino nuevo**: tres juegos (dados, ruleta, tragaperras), «待完善». «先不做，仅保留原版赌场»: se queda el
  casino del original (赌场(): apuestas 10 / 25 / 50, probabilidad de ganar 50 / 25 / 10 %, paga ×2).

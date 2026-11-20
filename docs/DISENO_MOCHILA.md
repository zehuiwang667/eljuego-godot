# Diseño nuevo: mochila de casillas y joyería (饰品) — SOLO ANOTADO, NO IMPLEMENTADO

Origen:
- 2026-11-14: texto del usuario (documento «eljuego.py 新版 Godot 引擎») pegado en la conversación, y sus
  respuestas a mis dudas ese mismo día.
- 2026-11-20: PDF del usuario «角色故事和更多内容.pdf», pp. 9–10 (copia en `docs/diseno/`). La parte
  «以下内容改编自 eljuego.py 新版 Godot 引擎 文档» es una versión nueva del texto del 2026-11-14.

Este diseño **sustituye** al sistema de amuletos del Python original (`护符槽`, `最大持有护符的数量`,
`当前持有护符的数量/列表`). Mientras no se diga lo contrario, el port sigue el original; esto se aplicará
cuando el usuario pida la fase de mochila/amuletos. No portar los amuletos «a la antigua».
El banco, el almacén, la venta y la ampliación de mochila están en `DISENO_CAMPAMENTO.md`.

## Lo que hay ahora (2026-11-20)

### Dos rejillas por personaje

- **Casillas de amuleto (护符格子)**: 2×5 por personaje, fijas, no se amplían. Solo los amuletos puestos
  aquí hacen efecto.
- **Mochila (背包)**: 3×3 por personaje, propia, no se comparte, se puede ampliar (en la tienda, hasta 4×4).
  Un amuleto en la mochila **no** hace efecto.
- En el campamento se pueden pasar cosas de la mochila de un personaje a la de otro; en combate, no.
- **(mío)** Sustituye a las mochilas por clase del 2026-11-14 (战士 4x5, 坦克 4x4, 刺客 4x3, 商人 5x5),
  que ya no salen en el PDF; con eso deja de hacer falta la mochila de las otras 6 clases. Duda M1.

### Joyas (饰品): forma y multiplicador de valor

Un amuleto es siempre una joya con una gema (护符即为饰品; no hay joya sin amuleto ni amuleto suelto,
decisión del 2026-11-14). Ejemplos de nombre del PDF: 玛瑙戒指, 翡翠项链, 黄玉手环.

| 饰品 | Forma | Casillas | Valor base (2026-11-14) | 价值倍率 (2026-11-14) | 价值倍率 (PDF 2026-11-20) |
|---|---|---|---|---|---|
| 戒指 | 1x1 | 1 | 3 | 1.2 | 2.2 |
| 项链 | 3x2 −1, en U | 5 | 10 | 1.3 | 1.1 |
| 手环 | 1x1 | 1 | 2 | 1.1 | 2.0 |
| 发簪 | 2x1 | 2 | 6 | 1.5 | 1.7 |
| 怀表 | 2x3 −1, en b | 5 | 7 | 1.3 | 1.0 |
| 吊坠 | 2x2 −1, en L | 3 | 4 | 1.2 | 1.2 |
| 耳坠 | 2x1 | 2 | 3 | 1.0 | 1.7 |
| 胸针 | 2x2 | 4 | 5 | 1.4 | 1.6 |

Los multiplicadores del PDF siguen la decisión del 2026-11-14 «cuanto más pequeña, más cara». El PDF ya
no trae el valor base de cada joya (duda M2).

Casillas exactas de las formas con hueco (propuesta mía, sin confirmar; se pueden girar):

```
项链 (U)    怀表 (b)   吊坠 (L)
X.X         X.         X.
XXX         XX         XX
            XX
```

### Pociones (药水)

También van en la mochila y ocupan casillas. **No cambian el precio.**

| Forma | Casillas |
|---|---|
| 圆瓶 | 1x1 |
| 长瓶 | 2x1 |

### Estado (状态) y calidad (品质) de la joya

Solo afectan al precio, no al efecto del amuleto (decisión del 2026-11-14).

| 状态 | 倍率 | | 品质 | 倍率 |
|---|---|---|---|---|
| 残缺 | ×0.5 | | 赝品 | ×0.5 |
| 瑕疵 | ×1 | | 寻常 | ×1 |
| 完好 | ×1.5 | | 珍贵 | ×1.5 |
| | | | 名匠 | ×2 |
| | | | 王室 | ×5 |

Son distintas de las calidades del **amuleto/gema** que ya existen en datos_juego.json
(平凡 1 · 罕见 2 · 稀有 3 · 史诗 4 · 传奇 5 · 唯一 10; precio en tienda 10/20/30/40/50/60).

### Precio total

Fórmula **confirmada por el usuario el 2026-11-14** (el PDF dice «在以前的对话中出现过公式，我忘了»):

> 总价 = (护符价值 + 饰品价值) × (1 + Σ(m − 1)), donde m son los tres multiplicadores: 价值倍率 de la
> joya, 状态 y 品质 (se suman respecto a 1, no se multiplican).

Ejemplo del usuario, 残缺的名匠戒指【唯一玛瑙】, con los números del 2026-11-14:
(60 + 3) × (1 + (1.2 − 1) + (0.5 − 1) + (2 − 1)) = 63 × 1.7 = 107.1 → **107 G**.

El PDF repite este ejemplo con 价值倍率 = 1.2 (戒指), pero su tabla nueva dice 2.2. Con 2.2 sale
63 × 2.7 = 170.1 → 170 G; y si ya no hay valor base, 60 × 2.7 = 162 G (duda M2).

## Problemas del documento ya resueltos antes (2026-11-14)

El texto del 2026-11-14 tenía estos problemas; el usuario los contestó entonces y valen también para el PDF:

1. **Fórmula y ejemplo no cuadraban**: «护符价值 + 饰品价值 x 价值倍率 + 倍率 - 1» da 64,1, no 107. Vale la
   lectura (护符价值 + 饰品价值) × (1 + Σ(m − 1)) («按你说的»). Es la fórmula que el PDF dice haber olvidado.
2. **Joyas sin amuleto**: eliminadas; solo hay joyas con amuleto. El PDF ya lo recoge («护符即为饰品»).
3. **¿Estado y calidad cambian el efecto del amuleto?** No, solo el precio («只影响价格»).
4. **Las joyas grandes no tenían razón de ser** (la gema vale 10–60 G; la joya, 2–10 G): cuanto más pequeña,
   menos probable que salga y más cara, para que el jugador elija entre muchos amuletos pequeños o uno
   grande de mucha calidad. Las cifras de probabilidad siguen pendientes; los multiplicadores del PDF
   ya son más altos en las pequeñas.
5. **¿Hacen efecto todos los amuletos de la mochila?** No: solo los de una zona de equipado aparte. El PDF
   la concreta: las casillas de amuleto 2×5.
6. **¿Se pueden girar las piezas?** Sí.
7. **Mochila llena al recoger**: dos pantallas, la mochila del jugador y los amuletos de alrededor, para
   reorganizar y elegir qué se lleva.
8. **Tienda**: lo que se compra también son joyas con amuleto, con la misma regla de precio.

Lo que entonces quedó «para después» y sigue abierto está abajo (M3–M6).

## Dudas abiertas

- M1. ¿La mochila 3×3 + casillas de amuleto 2×5 del PDF sustituye a las mochilas por clase del
  2026-11-14 (战士 4x5, 坦克 4x4, 刺客 4x3, 商人 5x5)?
- M2. El PDF ya no trae el valor base (饰品价值) de cada joya y su ejemplo usa 价值倍率 1.2 para el 戒指
  (la tabla dice 2.2). ¿Se quitan los valores base (precio = 护符价值 × (1 + Σ(m − 1)))? ¿El ejemplo
  debe usar 2.2?
- M3. Casillas exactas de las formas U, b y L (propuesta de arriba).
- M4. Redondeo del precio. El usuario escribe «四舍五入»; el original redondea los precios de la tienda con
  `round()` de Python (商店价格()), que lleva el .5 al par (2.5 → 2), aunque su comentario diga 四舍五入.
  En lo nuevo, ¿四舍五入 de verdad (.5 hacia arriba)?
- M5. Probabilidad de que salga cada joya según su tamaño; pesos de 状态 y 品质. (Observación: el 胸针, de
  4 casillas, multiplica más que el 吊坠, de 3: ¿a propósito?)
- M6. Economía: comprar al precio total y vender con el 20 % de comisión (`DISENO_CAMPAMENTO.md`). La joya
  más cara (王室, 完好, 戒指 con 唯一) vale hoy 63 × 6.7 ≈ 422 G (≈ 338 G al venderla) frente a los 60 G de
  un amuleto 唯一 en la tienda actual. Falta compararlo con el oro que da una partida.
- M7. ¿Qué pociones son 圆瓶 y cuáles 长瓶? ¿Los nombres de gema (玛瑙, 翡翠, 黄玉…) dependen del tipo de
  amuleto?

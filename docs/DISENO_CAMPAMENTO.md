# Diseño nuevo: campamento (营地事件) — banco, almacén, venta y ampliar la mochila — ANOTADO, NO IMPLEMENTADO

Origen: PDF del usuario «角色故事和更多内容.pdf» (2026-11-20), pp. 10–12, parte «以下内容改编自 eljuego.py
新版 Godot 引擎 文档»; copia en `docs/diseno/`. Lo de abajo es lo que dice el PDF; lo mío va marcado **(mío)**.
Joyas, precio total y mochila: `DISENO_MOCHILA.md`.

## Qué cambia

- El evento de tienda (商店事件; 商店() en el original) pasa a llamarse **evento de campamento (营地事件)**.
- Cada vez que se llega a la sala de la tienda salen tres opciones nuevas: **banco (银行)**, **almacén
  (仓库)** y **vender (变卖)**.
- La tienda vende algo nuevo: **ampliar la mochila (背包扩展)**.

## Banco (银行)

Sirve para guardar el oro que sobra. **Vale para todas las partidas** (run): el oro de una partida se puede
usar en la siguiente. Al llegar el depósito a ciertas cantidades se desbloquean servicios **permanentes**
(si luego el depósito baja de esa cantidad, el nivel no baja).

Opciones:
- **Ingresar (存钱)**: «每次可以存一次» una de estas cantidades: 10, 25, 50, 100 G (pero las tablas de abajo
  usan 10, 20, 50, 100: duda B1).
- **Sacar (取钱)**: sin límite de veces, 10, 25, 50 o 100 G. Se saca primero el 【利息】.
- **Ver el nivel de servicio**: nivel actual, ventajas de todos los niveles y cuánto falta para el siguiente.
- **Ver el depósito**.

| Nivel | Se desbloquea con | Ingresar 10 / 20 / 50 / 100 G deja en el depósito |
|---|---|---|
| 0 | — | 7 / 16 / 42 / 90 (comisión 3 / 4 / 8 / 10) |
| 1 | 100 G | 8 / 17 / 43 / 92 (comisión 2 / 3 / 7 / 8) |
| 2 | 200 G | 10 / 20 / 50 / 100 (sin comisión) |
| 3 | 350 G | 11 / 22 / 55 / 110 (regala 1 / 2 / 5 / 10) |
| 4 | 500 G | 12 / 24 / 60 / 120 (regala 2 / 4 / 10 / 20) |
| 5 | 700 G | 14 / 28 / 70 / 140 (regala 4 / 8 / 20 / 40) |

Desde el nivel 6 se conservan las ventajas anteriores y además hay **interés**. El depósito se divide en
【实存】 (lo ingresado) y 【利息】 (el interés). Por cada 10 G de 【实存】, al entrar en el piso siguiente:

| Nivel | Se desbloquea con | Gana | Interés compuesto |
|---|---|---|---|
| 6 | 1.000 G | 1 G de 【利息】 | no |
| 7 | 1.500 G | 2 G de 【利息】 | no |
| 8 | 2.000 G | 3 G de 【利息】 | no |
| 9 | 2.000 G (igual que el 8: duda B2) | 3 G de 【利息】 + 1 G de 【实存】 | sí |
| 10 | 3.000 G | 3 G de 【利息】 + 2 G de 【实存】 | sí |

**(mío)** «利滚利» se entiende como que el 【实存】 que gana (1 o 2 G por cada 10) vuelve a dar interés.

## Almacén (仓库)

- Se desbloquea pagando **50 G**.
- Guarda cosas de la mochila (joyas, pociones) para sacarlas después. Como el banco, **vale para todas las
  partidas**.
- Empieza con 3×3 casillas; se amplía subiendo de nivel:

| Nivel | Tamaño | Precio de subir |
|---|---|---|
| 1 (al desbloquearlo) | 3×3 | 50 (desbloqueo) |
| 2 | 4×4 | 100 |
| 3 | 5×5 | 300 |
| 4 | 6×6 | 666 |
| 5 | 7×7 | 1.000 |

## Vender (变卖)

- Se venden joyas de la mochila; el comerciante se queda un **20 %** de comisión. Ejemplo del PDF: joya de
  precio total 84 → 84 × 0.8 = 67.2 → **67 G** («四舍五入»).
- Las pociones también: «药水也可以买，同样收20%手续费» (¿quiere decir 卖? duda V1).
- También se pueden vender joyas que estén en el almacén.

## Ampliar la mochila (背包扩展, en la tienda)

- Cada compra añade **1 casilla** a la mochila de un personaje; el precio sube con cada compra:
  «1格 = 10G + 购买次数 × 10G». Como mucho hasta 4×4 (la mochila empieza en 3×3: 7 compras).

## Dudas abiertas

- B1. Cantidades del banco: ¿10, 25, 50, 100 (lista de opciones) o 10, 20, 50, 100 (tablas)?
- B2. ¿El nivel 9 se desbloquea con 2.000 G como el 8? (¿Errata, p. ej. 2.500?)
- B3. «存款达到»: ¿cuenta solo el 【实存】 o 【实存】 + 【利息】? ¿Y el regalo de los niveles 3–5?
- B4. «每次可以存一次»: ¿una vez por visita al campamento?
- B5. Sacar 25 G con menos de 25 en el depósito: ¿no se puede, o se saca lo que haya?
- B6. El interés: ¿solo al pasar de piso dentro de una partida? ¿Se paga con el oro que haya en ese
  momento (en una partida, el depósito no se puede tocar fuera del campamento)?
- W1. El almacén, ¿es una rejilla con formas como la mochila (las joyas ocupan sus casillas) o una lista?
- W2. Desbloquear y subir el almacén: ¿con el oro que se lleva encima o con el del banco?
- V1. «药水也可以买»: ¿se refiere a vender pociones? ¿A qué precio (el de compra, ×0.8)?
- X1. Precio de ampliar la mochila: la primera compra, ¿10 G (购买次数 = compras anteriores) o 20 G?
- X2. ¿Cómo crece una mochila 3×3 casilla a casilla hasta 4×4 (dónde va cada casilla nueva)?
- X3. La ampliación, ¿es de un personaje concreto y dura para siempre, o solo esa partida?

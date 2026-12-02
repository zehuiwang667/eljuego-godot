#!/usr/bin/env python3
"""Prueba diferencial: el eljuego.py original contra el port de Godot.

Carga las funciones REALES de eljuego.py (sin arrancar el juego), juega con ellas una tanda de
combates generados al azar (de cada una de las clases portadas, CLASES) y hace que Godot juegue
los mismos combates con el port (pruebas/diferencial/traza_godot.gd). Los dos lados sacan sus
tiradas de la misma secuencia (AzarComun), así que cualquier diferencia de fórmula, de orden o de
número de tiradas, o de texto en cualquiera de los tres idiomas, aparece como una diferencia
entre las dos trazas.

Al portar una clase nueva: añadirla a CLASES (con su reparto de acciones en PESOS_POR_CLASE), sus
números de balance a REBALANCEO_CLASES, su estado de combate a estado() y a _estado() de
traza_godot.gd, y sus pasos a contar_decisiones(). Una clase avanzada se crea como en el juego: su
clase original y luego 转职() (preparar(); en Godot, Jugador.evolucionar()).

Uso (desde la carpeta del proyecto de Godot):
    python pruebas/diferencial/comparar.py --godot RUTA\\Godot.exe --original RUTA\\eljuego.py
    opcionales: --escenarios 250  --semilla 1  --trabajo CARPETA (donde dejar los JSON)

Qué se compara en cada combate:
  - el enemigo generado por 刷新敌人() (stats, nivel de IA sorteado, habilidades) y los stats del jugador;
  - tras cada acción del jugador: resultado (sigue / rechazada / victoria / derrota), vida, escudo,
    energía, capas, ataque y defensa de combate, y el estado del enemigo (incluido lo que «piensa»:
    敌人_吃草概率, 敌人_重击占比 y 敌人_忍住大招);
  - justo antes de cada turno del enemigo, las «sondas» de la IA: lo que devuelven las funciones del
    original que calculan sin tirar dados (玩家威胁, 敌人技能期望伤害, 敌人斩杀, 敌人保命, 对策检查…), para
    los niveles 4 y 5, se usen o no en ese turno;
  - los textos en zh/es/en: mensajes del turno, 战斗状态文字(), 敌人状态文字(), 敌人技能说明() y la
    frase con la que la IA de nivel 5 explica su contramedida.

El enemigo piensa con el nivel de IA que le tocó en el sorteo o con el que fija el escenario (como el
parámetro 智能等级 de 战斗事件()), para que los cinco niveles salgan a menudo. 敌人智能_显示对策 se
enciende en el original para que la frase de la contramedida se imprima y se pueda comparar.

Lo único que este guion reescribe del original es el esqueleto del bucle de 战斗事件() (la función
paso() de abajo), porque el bucle real pide las acciones por teclado, y los cambios de reglas que el
usuario ha pedido para el port (aplicar_cambios_del_usuario()): eljuego.py está congelado y no los va a
tener nunca.

Parte de los escenarios se juegan «rebalanceados»: con varios números de balance de la IA y de las
habilidades enemigas cambiados, igual en los dos lados (en el original, sus variables; en Godot, los
datos de `Datos` en memoria). Hoy muchos de esos números valen lo mismo (cuatro parámetros valen 20,
tres valen 30…), así que leer uno por otro no se notaría con los valores de siempre; rebalanceados, sí.

Al final se enseña cuántas veces decidió cada paso de la IA del original (recuento hecho envolviendo
sus funciones): si un paso sale con 0, los escenarios no lo han probado.

Código de salida: 0 si las trazas coinciden, 1 si hay diferencias, 2 si algo no se pudo ejecutar.
"""

import argparse
import ast
import contextlib
import io
import json
import os
import random
import subprocess
import sys
import tempfile

IDIOMAS = {"zh": "中文", "es": "西班牙语", "en": "英语"}
TOLERANCIA = 1e-6

# Nivel de IA de cada escenario: 0 = el que le toca en el sorteo de 刷新敌人(); 1–5 = fijado.
NIVELES_IA = [0, 0, 0, 1, 2, 2, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5]
# Reparto de acciones del jugador que «acumula»: muchas capas de 【增益】 (lo que mira el nivel 5).
PESOS_ACUMULADOR = [30, 45, 10, 15]
PARTE_ACUMULADORES = 0.35
# Energía con la que empieza el enemigo. En el juego siempre empieza con 0 y los combates del
# Guerrero suelen acabar antes de que la llene; empezar con más (un estado al que también se llega
# jugando) hace que la definitiva, 嗜血, 俱焚, 自爆… se decidan a menudo.
ENERGIAS_ENEMIGO = [0, 0, 0, 0, 50, 85, 95, 100, 100]
# Parte de los combates que se alargan: jugador con mucha vida y las habilidades sin subir.
PARTE_LARGOS = 0.3
# Cómo llama la traza a las casillas: como Enemigo.Casilla en Godot (y -1 = ninguna).
SIN_CASILLA = -1

# Números que se cambian en los escenarios rebalanceados, por sección de datos_juego.json (en el
# original son variables globales con el mismo nombre que la clave).
REBALANCEO = {
    "敌人智能": [
        "智能等级衰减", "敌人智能_吃草系数", "敌人智能_基础重击占比", "敌人智能_玩家残血加成", "敌人智能_自身残血减成",
        "敌人智能_同比例加成", "敌人智能_同比例范围", "敌人智能_每分吃草变化", "敌人智能_每分重击变化", "敌人智能_防大招加成",
        "敌人智能_失误率", "敌人智能_玩家大招倍数", "敌人智能_变硬威胁线", "敌人智能_健康变硬概率", "敌人智能_汲取概率",
        "敌人智能_追杀线", "敌人智能_俱焚生命线", "敌人智能_嗜血大招倍数", "敌人智能_回血浪费线", "敌人智能_最多忍几回合",
    ],
    "敌人技能（新加）": [
        "敌人_平A倍率", "敌人_平A获得能量", "敌人_重击倍率", "敌人_重击消耗能量", "敌人_吃草最少", "敌人_吃草最多",
        "敌人_吃草消耗能量", "敌人_大招倍率", "敌人_至尊平A倍率", "敌人_至尊平A获得能量", "敌人_蛮横重击倍率",
        "敌人_蛮横重击消耗能量", "敌人_霸气吃草最少", "敌人_霸气吃草最多", "敌人_霸气吃草消耗能量", "敌人_究极大招倍率",
        "敌人_变硬", "敌人_变硬护盾上限", "敌人_变硬消耗能量", "敌人_变硬冷却回合", "敌人_嗜血攻击力增加", "敌人_嗜血持续回合",
        "敌人_嗜血消耗能量", "敌人_汲取倍率", "敌人_汲取消耗能量", "敌人_汲取恢复", "敌人_自爆倍率", "敌人_俱焚倍率",
        "敌人_俱焚消耗生命值",
    ],
}
# Los que van de dos en dos (mínimo y máximo de un mismo rango) se cambian con el mismo factor.
PAREJAS = {"敌人_吃草最多": "敌人_吃草最少", "敌人_霸气吃草最多": "敌人_霸气吃草最少"}
FACTORES = [0.5, 0.75, 1.5, 2.0]
PARTE_REBALANCEADOS = 0.4
# Tope de algunos números para no salirse de lo que el juego sabe hacer (俱焚 que quema toda la vida, una
# definitiva del Asesino que costara más que la energía máxima y no se pudiera usar nunca).
TOPES = {"敌人_俱焚消耗生命值": 90, "刺客_大招消耗能量": 100}

# Clases que se juegan. Cada escenario sortea la suya con un generador aparte (ver
# generar_escenarios()): así los escenarios de una semilla conservan lo que tenían antes.
CLASES = ["战士", "坦克", "刺客", "荆棘盾兵"]
# Las de CLASES que son avanzadas (进阶职业): se crean con su clase original y 转职().
AVANZADAS = ["荆棘盾兵"]
# Repartos de las acciones [1] básico, [2] habilidad 1, [3] habilidad 2, [4] definitiva de las
# clases que no son el Guerrero (el Guerrero conserva el suyo de siempre): (parte de los escenarios
# de la clase, pesos). Además del normal, los que llevan a lo que mira la IA de nivel 5.
#   Tanque: básicos y definitiva (la energía llega a 100 con escudo: 坦克大招 y 主动对策) y la
#   habilidad 2 turno tras turno (对策检查, hasta que ya aguantó bastante la definitiva).
#   Asesino: básicos y definitiva (la energía pasa de 40 y de 80: la habilidad 1 y la definitiva
#   cuentan en 玩家最强一击) y la habilidad 2 a menudo (subida puesta, rechazada por ya subida, y el
#   crítico que la gasta). Sus críticos ponen la pasiva 2, que es lo que mira 对策检查.
#   荆棘盾兵: básicos y definitiva (con y sin escudo; el escudo estalla) y la habilidad 2 a menudo
#   (capas hasta el tope, que se acaban a los dos turnos del enemigo).
PESOS_POR_CLASE = {
    "坦克": [(0.4, [40, 20, 25, 15]), (0.3, [55, 15, 5, 25]), (0.3, [10, 10, 65, 15])],
    "刺客": [(0.4, [40, 25, 20, 15]), (0.3, [55, 15, 5, 25]), (0.3, [30, 20, 40, 10])],
    "荆棘盾兵": [(0.4, [40, 25, 20, 15]), (0.3, [50, 20, 5, 25]), (0.3, [25, 15, 45, 15])],
}
# Energía inicial del jugador de esas clases (el Guerrero conserva la suya de siempre).
ENERGIAS_POR_CLASE = {
    "坦克": [0, 25, 60, 100, 100],
    "刺客": [0, 10, 40, 80, 100],
    "荆棘盾兵": [0, 25, 60, 100, 100],
}
# Clases avanzadas: con qué parte de su vida máxima hace la clase original el 转职 (en el juego es en
# el entrenamiento, con la vida que tenga; la vida sube o baja lo mismo que la máxima), y en qué parte
# de sus escenarios se enciende 转职后保留准进阶加成 (la pasiva pre-avanzada de la clase original
# sigue sumando; en el juego está apagado). Las avanzadas tienen siempre la pre-avanzada desbloqueada:
# sin ella no hay 转职.
VIDA_AL_EVOLUCIONAR = [1.0, 1.0, 1.0, 0.6, 0.3]
PARTE_CONSERVA_PRE_AVANZADA = 0.25
# Prob. de crítico extra (como la de los amuletos, 额外暴击率加成) en parte de los escenarios de esas
# clases. Al Asesino le hace encadenar críticos: la pasiva 2 (que solo dura el turno siguiente del
# enemigo) está puesta a menudo cuando piensa el nivel 5 (对策检查), también varios turnos seguidos
# (hasta que ya aguantó bastante la definitiva), y su 突破 se apunta a veces al recalcular los stats.
CRITICO_EXTRA_POR_CLASE = {
    "刺客": [0, 0, 0, 30, 60],
}
# Parte de los escenarios del Asesino que van «a por la pasiva 2»: 60 de crítico extra, la pasiva 2
# desbloqueada, IA de nivel 5 y el enemigo con la energía llena. El Asesino encadena críticos, así que
# la pasiva 2 está puesta casi cada vez que el enemigo piensa, y este quiere su definitiva desde el
# primer turno: 对策检查 se la hace aguantar turno tras turno, hasta que ya aguantó bastante. Contra
# un enemigo normal no sale: con tanto crítico lo amenaza con matarlo (y entonces se salva, sin
# revisar nada) y el combate dura uno o dos turnos. Por eso aquí el enemigo es el más duro de
# ENCUENTROS, el Asesino tiene vida extra y sus habilidades van a nivel 0 (menos la pasiva 2, que
# a nivel 0 no quita nada).
PARTE_ASESINO_PASIVA_2 = 0.2
ENCUENTRO_ASESINO_PASIVA_2 = ("终章头目", "魔王", 65, 80)
# Números de balance de las clases que se cambian en los escenarios rebalanceados (como
# REBALANCEO, pero sorteados con el generador de las clases).
REBALANCEO_CLASES = {
    "转职": ["坦克_技能1消耗能量", "坦克_技能2减伤", "坦克_技能2消耗能量", "护盾挡住算几成",
           "刺客_技能1消耗能量", "刺客_技能2消耗能量", "刺客_大招消耗能量", "刺客_被动1最多层数",
           "准进阶被动_暴击率提升", "刺客突破_暴击率", "刺客突破_连续暴击",
           "荆棘盾兵_生命值改动", "荆棘盾兵_攻击力改动", "荆棘盾兵_防御力改动", "荆棘盾兵_技能1消耗能量",
           "荆棘盾兵_技能2最多层数", "荆棘盾兵_技能2持续", "荆棘盾兵_被动1触发线", "荆棘盾兵_被动1冷却回合",
           "荆棘盾兵_进阶触发线", "荆棘盾兵_进阶伤害比例"],
}
# Interruptores que algunos escenarios encienden (no se rebalancean: valen True o False).
INTERRUPTORES = {"转职": ["转职后保留准进阶加成"]}

# Recuento de decisiones de la IA del original (ver contar_decisiones()): qué paso decidió, y qué
# habilidad acabó usando cada nivel.
CONTADORES = {}
USOS = {}

# Combinaciones de enemigo que monta cada evento del original: (tipo, nombre, mejora mín., máx.).
ENCUENTROS = [
    ("普怪", "史莱姆", 0, 0),
    ("普怪", "野狼", 0, 0),
    ("精英怪", "精英史莱姆", 10, 20),
    ("精英怪", "精英骷髅兵", 10, 20),
    ("头目", "哥布林王", 15, 30),
    ("终章头目", "魔王", 65, 80),
]


class AzarComun:
    """La misma secuencia de tiradas que AzarComun de traza_godot.gd. Sustituye al módulo random."""

    def __init__(self, semilla):
        self.estado = semilla

    def _siguiente(self):
        self.estado = (self.estado * 1103515245 + 12345) % 2147483648
        return self.estado >> 8

    def randint(self, minimo, maximo):
        return minimo + self._siguiente() % (maximo - minimo + 1)

    def uniform(self, minimo, maximo):
        return minimo + (maximo - minimo) * (self._siguiente() / 8388608.0)

    def choice(self, opciones):
        return opciones[self.randint(0, len(opciones) - 1)]


def cargar_original(ruta):
    """Ejecuta eljuego.py hasta la primera llamada interactiva de nivel superior (选择语言())."""
    fuente = open(ruta, encoding="utf-8").read()
    arbol = ast.parse(fuente)
    funciones = {nodo.name for nodo in arbol.body if isinstance(nodo, ast.FunctionDef)}
    corte = None
    for nodo in arbol.body:
        if (isinstance(nodo, ast.Expr) and isinstance(nodo.value, ast.Call)
                and isinstance(nodo.value.func, ast.Name) and nodo.value.func.id in funciones):
            corte = nodo.lineno
            break
    if corte is None:
        raise SystemExit("No encuentro dónde empieza la parte interactiva de eljuego.py")
    lineas = fuente.split("\n")
    juego = {"__name__": "eljuego_original", "__file__": ruta}
    with contextlib.redirect_stdout(io.StringIO()):
        exec(compile("\n".join(lineas[:corte - 1]), ruta, "exec"), juego)
    juego["显示颜色"] = False
    # Las dos frases de fin de combate están dentro del bucle de 战斗事件(): se ejecutan tal cual.
    juego["_victoria"] = next(l.strip() for l in lineas if "倒下了！你赢下了这场战斗！" in l and l.strip().startswith("print("))
    juego["_derrota"] = next(l.strip() for l in lineas if "你倒下了……" in l and l.strip().startswith("print("))
    return juego


def aplicar_cambios_del_usuario(juego):
    """Cambios de reglas que el usuario ha pedido para el port. eljuego.py está congelado (decisión del
    usuario, 2026-11-15: ya no se modifica, solo se consulta), así que se aplican siempre al original EN
    MEMORIA: la diferencial compara el port con «eljuego.py + estos cambios». Cada cambio de reglas
    nuevo se añade aquí y en MIGRACION.md («Cambios del usuario respecto a eljuego.py») y se queda.
    Devuelve la lista de los aplicados."""
    aplicados = []

    # 2026-11-15: la habilidad 2 del Guerrero (战士技能2) necesita al menos una capa de【增益】. Sin
    # capas no se usa ni gasta el turno, y no se avisa con ningún mensaje (como el port; decisión del
    # usuario).
    tecnica_2 = juego["战士技能2"]

    def tecnica_2_con_capas():
        if juego["增益层数"] == 0:
            return False
        return tecnica_2()
    juego["战士技能2"] = tecnica_2_con_capas
    aplicados.append("战士技能2 necesita al menos una capa de【增益】 (2026-11-15)")

    # 2026-11-15: y la IA de nivel 5 no la cuenta sin capas (rama 战士 de 玩家最强一击). Sin capas, de
    # esa rama solo queda el básico: es lo que devuelve el original si se le quita la habilidad 2.
    golpe_mas_fuerte = juego["玩家最强一击"]

    def golpe_mas_fuerte_sin_tecnica_2_vacia():
        if juego["行动详情_角色"] == "战士" and juego["增益层数"] == 0:
            basico = juego["战斗攻击力"]() * juego["当前技能等级"][0] / 100 + juego["坦克普攻额外伤害"]()
            return juego["玩家出手伤害"](basico, juego["普攻能暴击"]())
        return golpe_mas_fuerte()
    juego["玩家最强一击"] = golpe_mas_fuerte_sin_tecnica_2_vacia
    aplicados.append("玩家最强一击 no cuenta la habilidad 2 del Guerrero sin capas (2026-11-15)")

    # 2026-11-16: números nuevos de 虎杖悠仁, los de descripciones_habilidades.json (decisión del usuario:
    # el básico da 10 de energía y el crítico sigue la versión nueva). 虎杖悠仁_暴击率最低 (1) es una clave
    # nueva que el original no tiene: en él, el mínimo era el propio 虎杖悠仁_基础暴击率. El 虎杖悠仁 nuevo
    # (gagagugu, fase 10) solo existe en tiempo real y no se compara: no hace falta parchear su 虎杖悠仁新的战斗()
    # ni su vida de 125 (respuesta S2).
    juego["进阶职业_普攻获得能量"] = [20, 20, 15, 20, 10, 0]
    juego["虎杖悠仁_基础暴击率"] = 10
    juego["虎杖悠仁_暴击率倍率"] = 1.25
    juego["虎杖悠仁_暴击率上限"] = 95
    juego["虎杖悠仁_暴击伤害上限"] = 400
    juego["虎杖悠仁_暴击能量"] = 10
    juego["虎杖悠仁_新战斗暴击率倍率"] = 0.8
    aplicados.append("虎杖悠仁: básico 10 de energía y números de crítico nuevos (2026-11-16)")

    # 2026-12-02: 虎杖悠仁 se llama «gagagugu» en todo lo que ve el jugador, igual en los tres idiomas (PDF del 2026-11-27,
    # respuesta P8; en el port, la sección 名字 de datos_atb.json). 名() lee las dos tablas en cada llamada: basta con
    # cambiar sus filas.
    for fila in juego["名字翻译表"]:
        if fila[0] == "虎杖悠仁":
            fila[1] = fila[2] = "gagagugu"
    for par in juego["中文显示名字表"]:
        if par[0] == "虎杖悠仁":
            par[1] = "gagagugu"
    aplicados.append("虎杖悠仁 se llama gagagugu en lo que ve el jugador (2026-12-02)")

    return aplicados


def rebalancear(azar, originales, tabla=REBALANCEO):
    """Números de balance cambiados para un escenario: {sección: {clave: valor nuevo}}. Cada número
    de `tabla` cambia la mitad de las veces, multiplicado por uno de FACTORES (los enteros siguen
    siendo enteros)."""
    ajustes = {}
    factores = {}
    for seccion, claves in tabla.items():
        for clave in claves:
            factor = azar.choice(FACTORES)
            cambia = azar.random() < 0.5
            if clave in PAREJAS:
                factor = factores.get(PAREJAS[clave])
                cambia = factor is not None
            if not cambia:
                continue
            factores[clave] = factor
            original = originales[clave]
            valor = original * factor
            if isinstance(original, int):
                valor = max(1, round(valor))
            valor = min(valor, TOPES.get(clave, valor))
            ajustes.setdefault(seccion, {})[clave] = valor
    return ajustes


def generar_escenarios(cuantos, semilla, originales):
    azar = random.Random(semilla)
    # Lo añadido con los niveles 2–5 sale de otros generadores: así los escenarios de una semilla
    # conservan el enemigo y el jugador que tenían cuando solo existía el nivel 1.
    azar_ia = random.Random(semilla * 1000003 + 17)
    azar_datos = random.Random(semilla * 7919 + 101)
    # Lo añadido con las clases, de otro más (la clase, el reparto de acciones de las que no son el
    # Guerrero y sus números rebalanceados).
    azar_clase = random.Random(semilla * 104729 + 31)
    escenarios = []
    for numero in range(cuantos):
        tipo, nombre, mejora_min, mejora_max = azar.choice(ENCUENTROS)
        escenarios.append({
            "id": numero,
            "semilla": azar.randrange(1, 2147483647),
            "piso": azar.randint(0, 10),
            "tipo": tipo,
            "nombre": nombre,
            "mejora": azar.randint(mejora_min, mejora_max),
            "niveles": [azar.randint(0, 5) for _ in range(6)],
            "pasiva_1": azar.random() < 0.5,
            "pasiva_2": azar.random() < 0.5,
            "pre_avanzada": azar.random() < 0.3,
            "energia": azar.choice([0, 0, 25, 60, 100]),
            # Vida extra (como la de los amuletos) en parte de los escenarios, para que haya combates largos.
            "vida_extra": azar.choice([0, 0, 300, 2000]),
            "acciones": azar.choices([1, 2, 3, 4], weights=[40, 25, 20, 15], k=60),
        })
        escenario = escenarios[-1]
        escenario["nivel_ia"] = azar_ia.choice(NIVELES_IA)
        acumulador = azar_ia.random() < PARTE_ACUMULADORES
        acciones_acumulador = azar_ia.choices([1, 2, 3, 4], weights=PESOS_ACUMULADOR, k=60)
        if acumulador:
            escenario["acciones"] = acciones_acumulador
        escenario["energia_enemigo"] = azar_ia.choice(ENERGIAS_ENEMIGO)
        if azar_ia.random() < PARTE_LARGOS:
            escenario["vida_extra"] = 2000
            escenario["niveles"] = [0] * 6
        ajustes = rebalancear(azar_datos, originales)
        escenario["ajustes"] = ajustes if azar_datos.random() < PARTE_REBALANCEADOS else {}
        escenario["clase"] = azar_clase.choice(CLASES)
        if escenario["clase"] in PESOS_POR_CLASE:
            repartos = PESOS_POR_CLASE[escenario["clase"]]
            tirada = azar_clase.random()
            pesos = repartos[-1][1]
            for parte, candidatos in repartos:
                if tirada < parte:
                    pesos = candidatos
                    break
                tirada -= parte
            escenario["acciones"] = azar_clase.choices([1, 2, 3, 4], weights=pesos, k=60)
        if escenario["clase"] in ENERGIAS_POR_CLASE:
            escenario["energia"] = azar_clase.choice(ENERGIAS_POR_CLASE[escenario["clase"]])
        if escenario["clase"] in CRITICO_EXTRA_POR_CLASE:
            escenario["critico_extra"] = azar_clase.choice(CRITICO_EXTRA_POR_CLASE[escenario["clase"]])
        if escenario["clase"] == "刺客" and azar_clase.random() < PARTE_ASESINO_PASIVA_2:
            tipo, nombre, mejora_min, mejora_max = ENCUENTRO_ASESINO_PASIVA_2
            escenario.update({"critico_extra": 60, "pasiva_2": True, "nivel_ia": 5, "energia_enemigo": 100,
                              "tipo": tipo, "nombre": nombre, "mejora": azar_clase.randint(mejora_min, mejora_max),
                              "vida_extra": 2000, "niveles": [0, 0, 0, 0, 0, azar_clase.randint(1, 5)]})
        if escenario["ajustes"]:
            for seccion, cambios in rebalancear(azar_clase, originales, REBALANCEO_CLASES).items():
                escenario["ajustes"].setdefault(seccion, {}).update(cambios)
        if escenario["clase"] in AVANZADAS:
            escenario["pre_avanzada"] = True
            escenario["vida_al_evolucionar"] = azar_clase.choice(VIDA_AL_EVOLUCIONAR)
            if azar_clase.random() < PARTE_CONSERVA_PRE_AVANZADA:
                escenario["ajustes"].setdefault("转职", {})["转职后保留准进阶加成"] = True
    return escenarios


def valores_originales(juego):
    """Los números de REBALANCEO y REBALANCEO_CLASES (y los INTERRUPTORES) tal como los tiene el original."""
    return {clave: juego[clave] for tabla in (REBALANCEO, REBALANCEO_CLASES, INTERRUPTORES)
            for claves in tabla.values() for clave in claves}


def preparar(juego, escenario, idioma):
    """Partida nueva (新游戏()) de la clase del escenario, con sus ajustes, y enemigo recién generado."""
    juego["重置所有数值"]()
    # Números de balance: primero los del original (por si el escenario anterior los cambió) y luego
    # los de este escenario.
    juego.update(juego["_originales"])
    for cambios in escenario.get("ajustes", {}).values():
        juego.update(cambios)
    juego["语言"] = IDIOMAS[idioma]
    clase = escenario.get("clase", "战士")
    base = clase
    if clase in juego["进阶职业"]:
        base = juego["进阶职业的原职业"][juego["进阶职业"].index(clase)]
    juego[base]()                           # 战士() / 坦克()…: los stats iniciales de la clase (la original, si es avanzada)
    juego["行动详情_角色"] = base
    (juego["普攻等级"], juego["技能1等级"], juego["技能2等级"],
     juego["大招等级"], juego["被动1等级"], juego["被动2等级"]) = escenario["niveles"]
    juego["被动1解锁"] = escenario["pasiva_1"]
    juego["被动2解锁"] = escenario["pasiva_2"]
    juego["准进阶被动解锁"] = escenario["pre_avanzada"]
    juego["层数"] = escenario["piso"]
    juego["额外生命值加成"] = escenario["vida_extra"]
    juego["额外暴击率加成"] = escenario.get("critico_extra", 0)
    juego["当前生命值"] = juego["生命值上限"]()
    juego["更新最终数值"]()
    juego["更新技能"]()
    if clase != base:
        # El 转职, como en el entrenamiento (满级再升级 → 转职(新职业, False)): con la vida que tenga.
        juego["当前生命值"] = juego["生命值上限"]() * escenario.get("vida_al_evolucionar", 1.0)
        juego["转职"](clase, False)
    juego["当前能量"] = escenario["energia"]
    juego["敌人名字"] = escenario["nombre"]
    juego["敌人智能_显示对策"] = True
    juego["random"] = AzarComun(escenario["semilla"])
    juego["刷新敌人"](escenario["mejora"], escenario["tipo"])
    generado = {
        "vida_max": juego["敌人_最大生命值"],
        "ataque": juego["敌人_当前攻击力"],
        "defensa": juego["敌人_当前防御力"],
        "precision": juego["敌人_当前命中率"],
        "prob_critico": juego["敌人_当前暴击率"],
        "dano_critico": juego["敌人_当前暴击伤害"],
        "energia_max": juego["敌人_能量上限"],
        "nivel_ia": juego["敌人_智能等级"],
        "habilidades": list(juego["敌人技能"]),
        "valores_habilidad": list(juego["当前技能等级"]),
        "ataque_jugador": juego["当前攻击力"],
        "defensa_jugador": juego["当前防御力"],
        "vida_jugador": juego["当前生命值"],
        "clase_jugador": juego["行动详情_角色"],
        "vida_max_jugador": juego["生命值上限"](),
        "energia_por_basico": juego["普攻获得能量"],
    }
    if escenario.get("nivel_ia", 0) > 0:
        juego["敌人_智能等级"] = escenario["nivel_ia"]
    juego["敌人_当前能量"] = escenario.get("energia_enemigo", 0)
    # Lo que «piensa» la IA queda del combate anterior (刷新敌人() no lo borra); cada decisión lo
    # recalcula antes de usarlo, así que ponerlo a 0 no cambia nada y deja la traza comparable.
    juego["敌人_吃草概率"] = 0
    juego["敌人_重击占比"] = 0
    juego["敌人对策说明"] = ""
    juego["战斗中"] = True
    juego["清空战斗状态"]()
    return generado


def paso(juego, accion, sondas):
    """Una vuelta del bucle de 战斗事件() con la acción ya elegida ([1] básico … [4] definitiva).
    Si el enemigo llega a jugar su turno, deja en `sondas` lo que su IA calculaba justo antes."""
    juego["敌人_当前生命值"] = min(max(juego["敌人_当前生命值"], 0), juego["敌人_最大生命值"])
    juego["敌人_基础命中率"] = min(max(juego["敌人_基础命中率"], 0), 100)
    juego["敌人_基础暴击率"] = min(max(juego["敌人_基础暴击率"], 0), 100)
    juego["敌人_当前能量"] = min(max(juego["敌人_当前能量"], 0), juego["敌人_能量上限"])
    juego["当前生命值"] = min(max(juego["当前生命值"], 0), juego["生命值上限"]())
    juego["基础命中率"] = min(max(juego["基础命中率"], 0), 100)
    juego["基础暴击率"] = min(max(juego["基础暴击率"], 0), 100)
    juego["当前能量"] = min(max(juego["当前能量"], 0), juego["能量上限"])

    if accion == 1:
        juego["玩家普攻"]()
        termina_turno = True
    else:
        termina_turno = juego["玩家用技能"](accion)
    if not termina_turno:
        return "rechazada"
    juego["回合结束"]("玩家")
    if juego["敌人_当前生命值"] <= 0:
        return ganar(juego)
    sondas.update(sondear(juego))
    juego["_contando"] = True
    juego["敌人回合"]()
    juego["_contando"] = False
    juego["回合结束"]("敌人")
    if juego["当前生命值"] <= 0:
        juego["当前生命值"] = 0
        exec(juego["_derrota"], juego)
        terminar(juego)
        return "derrota"
    if juego["敌人_当前生命值"] <= 0:
        return ganar(juego)
    return "sigue"


def casilla(texto):
    """Casilla del original ("1" a "4") → 0 a 3, como Enemigo.Casilla; "" → SIN_CASILLA."""
    return int(texto) - 1 if texto else SIN_CASILLA


def sondear(juego):
    """Lo que calcula la IA del original en este momento, con sus funciones sin tiradas. Se llama
    justo antes del turno del enemigo; no cambia nada del combate."""
    amenazas = {"nivel_4": (juego["玩家威胁"](False), False), "nivel_5": (juego["玩家威胁"](True), True)}
    sondas = {
        "golpe_basico": juego["玩家打敌人伤害"](),
        "cargando": juego["正在攒大招"](),
        "esperar_un_turno": casilla(juego["敌人等一回合"]()),
        "esperar_o_golpear": casilla(juego["等一回合或者平A"]()),
        "por_habilidad": [{
            "puede": juego["敌人能用"](habilidad),
            "dano": juego["敌人技能打玩家伤害"](habilidad),
            "acierto": juego["敌人技能命中率"](habilidad),
            "esperado_4": juego["敌人技能期望伤害"](habilidad, False),
            "esperado_5": juego["敌人技能期望伤害"](habilidad, True),
            "tras_salvarse": juego["敌人保命后生命"](habilidad),
            "desperdicio": juego["回血会浪费"](habilidad),
            "es_ataque": juego["是打人的招"](habilidad),
            "es_pesado": juego["是重的招"](habilidad),
        } for habilidad in juego["敌人技能"]],
    }
    for nivel, (amenaza, mira_clase) in amenazas.items():
        sondas[nivel] = {
            "amenaza": amenaza,
            "compensa_arder": juego["俱焚划算"](amenaza),
            "mas_danina": casilla(juego["伤害最高的格子"](mira_clase, False)),
            "mas_danina_con_autodestruccion": casilla(juego["伤害最高的格子"](mira_clase, True)),
            "rematar": casilla(juego["敌人斩杀"](mira_clase)),
            "salvarse": casilla(juego["敌人保命"](amenaza, mira_clase)),
            "toca_definitiva": juego["该放大招了"](amenaza),
            "toca_guardar_energia": juego["该攒能量了"](mira_clase),
            "conviene_parar": juego["该挡一下"](amenaza),
            "toca_sed_de_sangre": juego["该嗜血了"](amenaza, mira_clase),
            "ataque_mas_doloroso": casilla(juego["敌人最痛的攻击"](amenaza)),
        }
    if juego["行动详情_角色"] == "荆棘盾兵":
        # Lo que la IA de nivel 5 calcula de las espinas (sus funciones solo sirven contra él).
        sondas["espinas"] = {
            "coste": [juego["荆棘反击代价"](habilidad) for habilidad in juego["敌人技能"]],
            "provoca": [juego["会被荆棘反击"](habilidad) for habilidad in juego["敌人技能"]],
            "sin_espinas": casilla(juego["不会被荆棘反击的最痛攻击"](amenazas["nivel_5"][0])),
            "estallido": juego["荆棘盾兵破盾伤害"](),
        }
    # 对策检查() de cada casilla: qué jugaría el nivel 5 en su lugar y con qué frase lo explica.
    # La frase depende del idioma, así que se aparta ("_frases") y acaba con los textos.
    explicacion = juego["敌人对策说明"]
    sondas["revision"] = []
    sondas["_frases"] = []
    for pensada in "1234":
        juego["敌人对策说明"] = ""
        sondas["revision"].append(casilla(juego["对策检查"](pensada, amenazas["nivel_5"][0])))
        sondas["_frases"].append(juego["敌人对策说明"])
    juego["敌人对策说明"] = explicacion
    return sondas


def contar_decisiones(juego):
    """Envuelve los pasos de la IA del original para contar cuántas veces decide cada uno durante los
    turnos del enemigo (no durante las sondas). Solo cuenta: cada función envuelta devuelve lo mismo."""
    juego["_contando"] = False

    def envolver(nombre, clasificar):
        original = juego[nombre]

        def envuelta(*argumentos):
            resultado = original(*argumentos)
            if juego["_contando"]:
                clave = clasificar(resultado, *argumentos)
                if clave:
                    CONTADORES[clave] = CONTADORES.get(clave, 0) + 1
            return resultado
        juego[nombre] = envuelta

    def habilidad_de(casilla_original):
        return juego["敌人技能"][int(casilla_original) - 1]

    def al_decidir(resultado):
        usos = USOS.setdefault(juego["敌人_智能等级"], {})
        usos[habilidad_de(resultado)] = usos.get(habilidad_de(resultado), 0) + 1
        return ""

    def al_pensar(resultado, mira_clase):
        nivel = 5 if mira_clase else 4
        return f"聪明的敌人: nivel {nivel}, fallo (juega sin calcular)" if resultado == "" else f"聪明的敌人: nivel {nivel}, calcula"

    def al_salvarse(resultado, amenaza, mira_clase):
        if resultado == "":
            return ""
        if resultado == "3":
            return f"敌人保命: aguanta con {habilidad_de(resultado)}"
        return f"敌人保命: a la desesperada con {habilidad_de(resultado)}"

    def al_revisar(resultado, pensada, amenaza):
        clase = juego["行动详情_角色"]
        if resultado != pensada:
            return f"对策检查 ({clase}): cambia {habilidad_de(pensada)} por {habilidad_de(resultado)}"
        habilidad = habilidad_de(pensada)
        en_definitiva = juego["敌人技能所在格"][juego["敌人技能列表"].index(habilidad)] == "大招格"
        # Casos en que la rama de la clase quería cambiar la jugada y no la cambió.
        if clase == "战士" and juego["增益层数"] >= 2 and en_definitiva:
            return "对策检查 (战士): ya aguantó bastante y usa la definitiva"
        if clase == "坦克" and juego["坦克_下次受伤减免"] > 0 and juego["是打人的招"](habilidad):
            if en_definitiva:
                return "对策检查 (坦克): ya aguantó bastante y usa la definitiva"
            return "对策检查 (坦克): ya pensaba en el golpe más flojo"
        # (Con el Asesino, lo que pone en vez de un golpe pesado nunca es pesado: solo puede quedarse
        # igual por haber aguantado ya bastante la definitiva.)
        if clase == "刺客" and juego["刺客_被动2减伤"] > 0 and juego["是重的招"](habilidad) and en_definitiva:
            return "对策检查 (刺客): ya aguantó bastante y usa la definitiva"
        if clase == "荆棘盾兵" and juego["会被荆棘反击"](habilidad):
            segura = juego["不会被荆棘反击的最痛攻击"](amenaza)
            if segura == "":
                return "对策检查 (荆棘盾兵): no hay ataque sin espinas y se queda"
            pensado = juego["敌人技能期望伤害"](habilidad, True) - juego["荆棘反击代价"](habilidad)
            if juego["敌人技能期望伤害"](habilidad_de(segura), True) > pensado:
                return "对策检查 (荆棘盾兵): ya aguantó bastante y usa la definitiva"
            return "对策检查 (荆棘盾兵): lo pensado compensa las espinas y se queda"
        return ""

    def al_tocar_definitiva(resultado, amenaza):
        if resultado:
            return f"该放大招了: sí ({juego['敌人技能'][3]})"
        if juego["敌人技能"][3] == "俱焚" and juego["敌人能用"]("俱焚"):
            return "该放大招了: 俱焚 lista, pero no compensa"
        return ""

    envolver("敌人决定行动", al_decidir)
    envolver("聪明的敌人", al_pensar)
    envolver("敌人斩杀", lambda r, mira: f"敌人斩杀: remata con {habilidad_de(r)}" if r else "")
    envolver("敌人保命", al_salvarse)
    envolver("主动对策", lambda r, amenaza: f"主动对策 ({juego['行动详情_角色']}): decide {habilidad_de(r)}" if r else "")
    envolver("该放大招了", al_tocar_definitiva)
    envolver("该嗜血了", lambda r, amenaza, mira: "该嗜血了: sí" if r else "")
    envolver("该变硬了", lambda r, amenaza: "该变硬了: sí" if r else "")
    envolver("该汲取了", lambda r, mira: "该汲取了: sí" if r else "")
    envolver("该攒能量了", lambda r, mira: "该攒能量了: sí (cuenta también las consultas de 该嗜血了)" if r else "")
    envolver("对策检查", al_revisar)
    envolver("按概率选行动", lambda r, listo=False: f"按概率选行动({'聪明' if listo else '普通'}): casilla {r}")
    envolver("敌人智能_等级2", lambda r: "敌人智能_等级2: llamadas")
    envolver("敌人智能_等级3", lambda r: "敌人智能_等级3: llamadas")
    contar_clases(juego)


def contar_clases(juego):
    """Recuento de lo que hacen las clases del jugador (no solo en el turno del enemigo): cada
    función envuelta devuelve lo mismo que la original."""

    def apuntar(clave):
        CONTADORES[clave] = CONTADORES.get(clave, 0) + 1

    def envolver_antes(nombre, clasificar):
        """`clasificar` mira el estado ANTES de la llamada (con sus mismos argumentos)."""
        original = juego[nombre]

        def envuelta(*argumentos):
            clave = clasificar(*argumentos)
            resultado = original(*argumentos)
            if clave:
                apuntar(clave)
            return resultado
        juego[nombre] = envuelta

    def envolver_antes_varias(nombre, clasificar):
        """Como envolver_antes(), pero `clasificar` devuelve una lista de claves."""
        original = juego[nombre]

        def envuelta(*argumentos):
            claves = clasificar(*argumentos)
            resultado = original(*argumentos)
            for clave in claves:
                apuntar(clave)
            return resultado
        juego[nombre] = envuelta

    def al_sufrir(vida_quitada, parado, roto, vida_antes, paro_la_habilidad_2):
        if juego["行动详情_角色"] != "坦克":
            return ""
        if paro_la_habilidad_2:
            return "坦克系受伤以后 (坦克): devuelve con la habilidad 2" + (" (golpe con escudo)" if parado > 0 else "")
        if juego["被动2解锁"]:
            return "坦克系受伤以后 (坦克): devuelve con la pasiva 2" + (" (golpe con escudo)" if parado > 0 else "")
        return "坦克系受伤以后 (坦克): sin nada que devolver"

    original_extra = juego["玩家额外伤害"]

    def dano_extra(dano, verdadero, origen):
        """玩家额外伤害(): se apunta después, para saber si mató al enemigo."""
        tenia_escudo = juego["敌人_当前护盾"] > 0
        estaba_vivo = juego["敌人_当前生命值"] > 0
        resultado = original_extra(dano, verdadero, origen)
        if dano > 0 and estaba_vivo:
            partes = []
            if verdadero:
                partes.append("daño verdadero")
            if tenia_escudo:
                partes.append("contra su escudo")
            if 0 < resultado < 1:
                partes.append("menos de 1 punto")
            if juego["敌人_当前生命值"] <= 0:
                partes.append("lo mata")
            apuntar("玩家额外伤害: " + (", ".join(partes) if partes else "normal"))
        return resultado

    def al_acabar_turno(quien):
        if quien == "敌人" and juego["坦克_下次受伤减免"] > 0:
            return "回合结束 (坦克): la habilidad 2 se pierde"
        if quien == "敌人" and juego["刺客_被动2减伤"] > 0:
            return "回合结束 (刺客): se acaba la pasiva 2"
        return ""

    def al_usar_definitiva():
        if juego["当前护盾"] <= 0:
            return "坦克大招: sin escudo (rechazada)"
        return "坦克大招: la lanza"

    def al_usar_escudo():
        if juego["当前能量"] < juego["坦克_技能1消耗能量"]:
            return "坦克技能1: sin energía (rechazada)"
        if juego["当前护盾"] >= juego["战斗防御力"]() * juego["当前技能等级"][2] / 100:
            return "坦克技能1: escudo lleno (rechazada)"
        return "坦克技能1: gana escudo"

    envolver_antes("坦克系受伤以后", al_sufrir)
    juego["玩家额外伤害"] = dano_extra
    envolver_antes("回合结束", al_acabar_turno)
    envolver_antes("坦克大招", al_usar_definitiva)
    envolver_antes("坦克技能1", al_usar_escudo)
    contar_asesino(juego, apuntar, envolver_antes, envolver_antes_varias)
    contar_escudero(juego, apuntar, envolver_antes, envolver_antes_varias)


def contar_asesino(juego, apuntar, envolver_antes, envolver_antes_varias):
    """Recuento de los casos del Asesino (parte de contar_clases())."""

    # 玩家攻击(): apunta el daño del último golpe (y la vida que le deja al enemigo), para saber si
    # 刺客技能1 / 刺客大招 / 荆棘盾兵大招 acertaron.
    original_ataque = juego["玩家攻击"]

    def ataque(*argumentos, **nombrados):
        resultado = original_ataque(*argumentos, **nombrados)
        juego["_ultimo_golpe"] = resultado
        juego["_vida_enemigo_tras_golpe"] = juego["敌人_当前生命值"]
        return resultado
    juego["玩家攻击"] = ataque

    def golpe_del_asesino(nombre, clave_coste):
        original = juego[nombre]

        def envuelto():
            if clave_coste and juego["当前能量"] < juego[clave_coste]:
                apuntar(f"{nombre}: sin energía (rechazada)")
                return original()
            juego["_ultimo_golpe"] = None
            resultado = original()
            if juego["_ultimo_golpe"] is not None:
                como = "falla" if juego["_ultimo_golpe"] <= 0 else ("acierta, crítico" if juego["玩家刚才暴击了"] else "acierta, sin crítico")
                apuntar(f"{nombre}: {como}")
            return resultado
        juego[nombre] = envuelto

    golpe_del_asesino("刺客技能1", "刺客_技能1消耗能量")
    golpe_del_asesino("刺客大招", "")

    def al_concentrarse():
        if juego["刺客_技能2暴击伤害"] > 0:
            return "刺客技能2: ya subida (rechazada)"
        if juego["当前能量"] < juego["刺客_技能2消耗能量"]:
            return "刺客技能2: sin energía (rechazada)"
        return "刺客技能2: sube el daño crítico"

    def al_usar_habilidad(accion):
        clase = juego["行动详情_角色"]
        if clase in ("刺客", "荆棘盾兵") and accion == 4 and not juego["大招能用"]():
            return f"玩家用技能 ({clase}): definitiva sin energía (rechazada)"
        return ""

    def tras_el_golpe(暴击了):
        """刺客攻击以后(): el estado ANTES de la llamada."""
        if 暴击了:
            claves = ["刺客攻击以后: crítico"]
            if juego["刺客_技能2暴击伤害"] > 0:
                claves.append("刺客攻击以后: crítico que gasta la habilidad 2")
            if juego["刺客_被动1层数"] > 0:
                claves.append("刺客攻击以后: crítico que quita capas")
            if juego["被动2解锁"]:
                # (Nunca está puesta de antes: dura hasta el final del turno del enemigo, y el Asesino
                # solo golpea una vez por turno.)
                claves.append("刺客攻击以后: crítico que pone la pasiva 2")
            return claves
        if not juego["被动1解锁"]:
            return ["刺客攻击以后: sin crítico, sin pasiva 1"]
        if juego["刺客_被动1层数"] >= juego["刺客_被动1最多层数"]:
            return ["刺客攻击以后: sin crítico, capas en el tope"]
        return ["刺客攻击以后: sin crítico, gana una capa"]

    def al_prever():
        """玩家最强一击() (también en las sondas): qué golpes del Asesino cuenta."""
        if juego["行动详情_角色"] != "刺客":
            return []
        claves = []
        if juego["当前能量"] >= juego["刺客_技能1消耗能量"]:
            claves.append("玩家最强一击 (刺客): cuenta la habilidad 1")
        if juego["大招能用"]():
            claves.append("玩家最强一击 (刺客): cuenta la definitiva")
        return claves

    def al_danar(造成的伤害):
        if juego["行动详情_角色"] == "刺客" and juego["刺客_被动2减伤"] > 0:
            return "敌人对玩家造成伤害 (刺客): golpe reducido por la pasiva 2"
        return ""

    envolver_antes("刺客技能2", al_concentrarse)
    envolver_antes("玩家用技能", al_usar_habilidad)
    envolver_antes_varias("刺客攻击以后", tras_el_golpe)
    envolver_antes_varias("玩家最强一击", al_prever)
    envolver_antes("敌人对玩家造成伤害", al_danar)

    # 检查刺客突破(): cuándo apunta el 突破, y si fue tras un golpe o al recalcular los stats.
    original_brecha = juego["检查刺客突破"]
    original_stats = juego["更新最终数值"]
    juego["_en_更新最终数值"] = False

    def brecha():
        antes = juego["刺客突破"]
        resultado = original_brecha()
        if antes == "" and juego["刺客突破"] != "":
            donde = "al recalcular los stats" if juego["_en_更新最终数值"] else "tras un golpe"
            apuntar(f"检查刺客突破: apunta {juego['刺客突破']} ({donde})")
        return resultado

    def stats():
        juego["_en_更新最终数值"] = True
        try:
            return original_stats()
        finally:
            juego["_en_更新最终数值"] = False
    juego["检查刺客突破"] = brecha
    juego["更新最终数值"] = stats


def contar_escudero(juego, apuntar, envolver_antes, envolver_antes_varias):
    """Recuento de los casos del 荆棘盾兵 (parte de contar_clases()). Usa el envoltorio de 玩家攻击 de
    contar_asesino() (_ultimo_golpe, _vida_enemigo_tras_golpe)."""

    def es_escudero():
        return juego["行动详情_角色"] == "荆棘盾兵"

    def al_ganar_escudo():
        if juego["当前能量"] < juego["荆棘盾兵_技能1消耗能量"]:
            return "荆棘盾兵技能1: sin energía (rechazada)"
        if juego["当前护盾"] >= juego["战斗防御力"]() * juego["当前技能等级"][2] / 100:
            return "荆棘盾兵技能1: escudo lleno (rechazada)"
        return "荆棘盾兵技能1: gana escudo"

    def al_alzarse():
        capas = juego["荆棘盾兵_技能2层数"]
        if capas >= juego["荆棘盾兵_技能2最多层数"]:
            return "荆棘盾兵技能2: capas en el tope (solo vuelve a contar los turnos)"
        if capas == 0:
            return "荆棘盾兵技能2: pone la primera capa"
        return "荆棘盾兵技能2: sube una capa"

    original_definitiva = juego["荆棘盾兵大招"]

    def definitiva():
        con_escudo = juego["当前护盾"] > 0
        juego["_ultimo_golpe"] = None
        resultado = original_definitiva()
        if juego["_ultimo_golpe"] is not None and juego["_ultimo_golpe"] <= 0:
            como = "falla"
        elif not con_escudo:
            como = "acierta sin escudo"
        elif juego["_vida_enemigo_tras_golpe"] <= 0:
            como = "acierta con escudo y lo mata con el golpe (el estallido ya no hace nada)"
        else:
            como = "acierta con escudo (estalla)"
        apuntar(f"荆棘盾兵大招: {como}" + (" (con escudo)" if como == "falla" and con_escudo else ""))
        return resultado
    juego["荆棘盾兵大招"] = definitiva

    def al_sufrir(vida_quitada, parado, roto, vida_antes, paro_la_habilidad_2):
        """坦克系受伤以后(): lo que va a pasar, mirado ANTES (el escudo ya tiene restado el golpe)."""
        if not es_escudero():
            return []
        valores = juego["当前技能等级"]
        sufrido = vida_quitada + parado * juego["护盾挡住算几成"] / 100
        claves = []
        if parado > 0:
            claves.append("坦克系受伤以后 (荆棘盾兵): golpe parado en parte por el escudo")
        if roto:
            claves.append("坦克系受伤以后 (荆棘盾兵): le rompe el escudo (estalla)")
        if juego["被动2解锁"]:
            claves.append("坦克系受伤以后 (荆棘盾兵): " + ("devuelve con la pasiva 2" if valores[8] > 0 else "pasiva 2 a nivel 0 (no devuelve nada)"))
        if juego["被动1解锁"] and sufrido > vida_antes * juego["荆棘盾兵_被动1触发线"] / 100:
            if juego["荆棘盾兵_被动1冷却"] > 0:
                claves.append("坦克系受伤以后 (荆棘盾兵): golpe fuerte con la pasiva 1 enfriándose")
            else:
                defensa = juego["战斗防御力"]()
                escudo = defensa * valores[1] / 100 * valores[7] / 100
                hueco = defensa * valores[2] / 100 - juego["当前护盾"]
                if escudo <= 0:
                    claves.append("坦克系受伤以后 (荆棘盾兵): golpe fuerte con la pasiva 1 a nivel 0 (no salta)")
                elif hueco <= 0:
                    claves.append("坦克系受伤以后 (荆棘盾兵): golpe fuerte con el escudo en el tope (la pasiva 1 no salta)")
                else:
                    claves.append("坦克系受伤以后 (荆棘盾兵): salta la pasiva 1" + (" (recortada por el tope)" if hueco < escudo else ""))
        if sufrido > vida_antes * juego["荆棘盾兵_进阶触发线"] / 100:
            claves.append("坦克系受伤以后 (荆棘盾兵): contraataca la pasiva avanzada")
        return claves

    def al_acabar_turno(quien):
        if quien != "敌人" or not es_escudero():
            return []
        claves = []
        if juego["荆棘盾兵_技能2剩余回合"] == 1:
            claves.append("回合结束 (荆棘盾兵): se acaba la habilidad 2")
        elif juego["荆棘盾兵_技能2剩余回合"] > 1:
            claves.append("回合结束 (荆棘盾兵): la habilidad 2 sigue")
        if juego["荆棘盾兵_被动1冷却"] > 0:
            claves.append("回合结束 (荆棘盾兵): baja el enfriamiento de la pasiva 1")
        return claves

    def al_prever():
        """玩家最强一击() (también en las sondas): si cuenta la definitiva."""
        if not es_escudero() or not juego["大招能用"]():
            return []
        if juego["当前护盾"] > 0:
            return ["玩家最强一击 (荆棘盾兵): cuenta la definitiva con escudo (y el estallido)"]
        return ["玩家最强一击 (荆棘盾兵): cuenta la definitiva sin escudo"]

    envolver_antes("荆棘盾兵技能1", al_ganar_escudo)
    envolver_antes("荆棘盾兵技能2", al_alzarse)
    envolver_antes_varias("坦克系受伤以后", al_sufrir)
    envolver_antes_varias("回合结束", al_acabar_turno)
    envolver_antes_varias("玩家最强一击", al_prever)


def ganar(juego):
    juego["敌人_当前生命值"] = 0
    exec(juego["_victoria"], juego)
    juego["打赢以后"]()
    terminar(juego)
    return "victoria"


def terminar(juego):
    juego["清空战斗状态"]()
    juego["战斗中"] = False


def estado(juego):
    return {
        "vida": juego["当前生命值"],
        "escudo": juego["当前护盾"],
        "energia": juego["当前能量"],
        "ataque": juego["当前攻击力"],
        "defensa": juego["当前防御力"],
        "ataque_combate": juego["战斗攻击力"](),
        "defensa_combate": juego["战斗防御力"](),
        # Estado de cada clase (las variables de las demás clases tienen que seguir a 0).
        "capas": juego["增益层数"],
        "bono_definitiva": juego["增益大招加成"],
        "reduccion_tanque": juego["坦克_下次受伤减免"],
        "capas_asesino": juego["刺客_被动1层数"],
        "bono_critico_asesino": juego["刺客_技能2暴击伤害"],
        "reduccion_asesino": juego["刺客_被动2减伤"],
        "capas_escudero": juego["荆棘盾兵_技能2层数"],
        "turnos_escudero": juego["荆棘盾兵_技能2剩余回合"],
        "enfriamiento_escudero": juego["荆棘盾兵_被动1冷却"],
        "prob_critico_combate": juego["战斗暴击率"](),
        "dano_critico_combate": juego["战斗暴击伤害"](),
        # Lo que dura toda la partida (el 突破 del Asesino).
        "criticos_seguidos": juego["刺客连续暴击"],
        "evolucion_asesino": juego["刺客突破"],
        "vida_enemigo": juego["敌人_当前生命值"],
        "escudo_enemigo": juego["敌人_当前护盾"],
        "energia_enemigo": juego["敌人_当前能量"],
        "ataque_enemigo": juego["敌人战斗攻击力"](),
        "sed_de_sangre": juego["敌人_嗜血剩余回合"],
        "enfriamiento": juego["敌人_变硬冷却"],
        "prob_recuperarse": juego["敌人_吃草概率"],
        "proporcion_golpe_fuerte": juego["敌人_重击占比"],
        "definitiva_aguantada": juego["敌人_忍住大招"],
    }


def jugar_original(juego, escenario):
    """Juega el escenario una vez por idioma (el original solo escribe en el idioma actual)."""
    resultado = None
    for idioma in IDIOMAS:
        generado = preparar(juego, escenario, idioma)
        pasos = []
        en_curso = True
        for accion in escenario["acciones"]:
            if not en_curso:
                break
            salida = io.StringIO()
            sondas = {}
            with contextlib.redirect_stdout(salida):
                como_acaba = paso(juego, accion, sondas)
            en_curso = como_acaba in ("sigue", "rechazada")
            frases = sondas.pop("_frases", [])
            pasos.append({
                "resultado": como_acaba,
                "estado": estado(juego),
                "sondas": sondas,
                "textos": {
                    "mensajes": salida.getvalue().rstrip("\n"),
                    "estado_jugador": juego["战斗状态文字"](),
                    "estado_enemigo": juego["敌人状态文字"](),
                    "habilidades": [juego["敌人技能说明"](habilidad) for habilidad in juego["敌人技能"]],
                    "revision": frases,
                },
            })
        if en_curso:
            # Se acabaron las acciones a medio combate: se cierra como en el juego (清空战斗状态), para que
            # su estado de clase no llegue al escenario (o idioma) siguiente: el 更新最终数值() de
            # preparar() lo leería (检查刺客突破 mira las capas de la pasiva 1 del Asesino).
            with contextlib.redirect_stdout(io.StringIO()):
                terminar(juego)
        if resultado is None:
            resultado = {"id": escenario["id"], "generado": generado, "nivel_ia": juego["敌人_智能等级"],
                         "pasos": [{"resultado": p["resultado"], "estado": p["estado"], "sondas": p["sondas"], "textos": {}} for p in pasos]}
        else:
            # El idioma no puede cambiar lo que pasa en el combate.
            assert generado == resultado["generado"], "el idioma cambió el enemigo generado"
            assert [p["resultado"] for p in pasos] == [p["resultado"] for p in resultado["pasos"]], "el idioma cambió el combate"
            assert all(p["estado"] == q["estado"] for p, q in zip(pasos, resultado["pasos"])), "el idioma cambió el estado"
            assert all(p["sondas"] == q["sondas"] for p, q in zip(pasos, resultado["pasos"])), "el idioma cambió lo que calcula la IA"
        for p, destino in zip(pasos, resultado["pasos"]):
            destino["textos"][idioma] = p["textos"]
    return resultado


def diferencias(original, godot, ruta, encontradas, limite=40):
    """Compara dos valores JSON; apunta en `encontradas` dónde difieren."""
    if len(encontradas) >= limite:
        return
    numero = (int, float)
    if isinstance(original, bool) or isinstance(godot, bool):
        if original is not godot:
            encontradas.append((ruta, original, godot))
    elif isinstance(original, numero) and isinstance(godot, numero):
        if abs(original - godot) > TOLERANCIA * max(1.0, abs(original)):
            encontradas.append((ruta, original, godot))
    elif isinstance(original, dict) and isinstance(godot, dict):
        for clave in sorted(set(original) | set(godot)):
            if clave not in original or clave not in godot:
                encontradas.append((f"{ruta}.{clave}", original.get(clave, "<falta>"), godot.get(clave, "<falta>")))
            else:
                diferencias(original[clave], godot[clave], f"{ruta}.{clave}", encontradas, limite)
    elif isinstance(original, list) and isinstance(godot, list):
        if len(original) != len(godot):
            encontradas.append((f"{ruta} (longitud)", len(original), len(godot)))
        for posicion, (a, b) in enumerate(zip(original, godot)):
            diferencias(a, b, f"{ruta}[{posicion}]", encontradas, limite)
    elif original != godot:
        encontradas.append((ruta, original, godot))


def contar(valor):
    if isinstance(valor, dict):
        return sum(contar(v) for v in valor.values())
    if isinstance(valor, list):
        return sum(contar(v) for v in valor)
    return 1


def main():
    analizador = argparse.ArgumentParser(description="Prueba diferencial eljuego.py / port de Godot")
    analizador.add_argument("--godot", required=True, help="ejecutable de Godot 4")
    analizador.add_argument("--original", required=True, help="ruta de eljuego.py")
    analizador.add_argument("--proyecto", default=os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")))
    analizador.add_argument("--escenarios", type=int, default=250)
    analizador.add_argument("--semilla", type=int, default=1)
    analizador.add_argument("--trabajo", default=None, help="carpeta donde dejar los JSON (por defecto, una temporal)")
    opciones = analizador.parse_args()

    trabajo = opciones.trabajo or tempfile.mkdtemp(prefix="diferencial_")
    os.makedirs(trabajo, exist_ok=True)
    ruta_escenarios = os.path.join(trabajo, "escenarios.json")
    ruta_original = os.path.join(trabajo, "traza_original.json")
    ruta_godot = os.path.join(trabajo, "traza_godot.json")

    juego = cargar_original(os.path.abspath(opciones.original))
    for cambio in aplicar_cambios_del_usuario(juego):
        print(f"Cambio del usuario aplicado al original en memoria: {cambio}")
    juego["_originales"] = valores_originales(juego)
    escenarios = generar_escenarios(opciones.escenarios, opciones.semilla, juego["_originales"])
    with open(ruta_escenarios, "w", encoding="utf-8") as archivo:
        json.dump(escenarios, archivo, ensure_ascii=False)

    contar_decisiones(juego)
    traza_original = [jugar_original(juego, escenario) for escenario in escenarios]
    with open(ruta_original, "w", encoding="utf-8") as archivo:
        json.dump(traza_original, archivo, ensure_ascii=False)

    if os.path.exists(ruta_godot):
        os.remove(ruta_godot)
    orden = [opciones.godot, "--headless", "--path", opciones.proyecto, "--quit-after", "100000",
             "res://pruebas/diferencial/traza_godot.tscn", "--",
             "--escenarios=" + ruta_escenarios.replace("\\", "/"), "--salida=" + ruta_godot.replace("\\", "/")]
    proceso = subprocess.run(orden, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=900)
    if not os.path.exists(ruta_godot):
        print("Godot no escribió su traza. Salida de Godot:")
        print(proceso.stdout[-3000:])
        print(proceso.stderr[-3000:])
        return 2
    with open(ruta_godot, encoding="utf-8") as archivo:
        traza_godot = json.load(archivo)

    encontradas = []
    diferencias(traza_original, traza_godot, "escenario", encontradas)
    pasos = sum(len(e["pasos"]) for e in traza_original)
    finales = {}
    for e in traza_original:
        final = e["pasos"][-1]["resultado"] if e["pasos"] else "sin pasos"
        finales[final] = finales.get(final, 0) + 1
    habilidades = sorted({h for e in traza_original for h in e["generado"]["habilidades"]})
    niveles = {}
    for e in traza_original:
        niveles[e["nivel_ia"]] = niveles.get(e["nivel_ia"], 0) + 1
    turnos_enemigo = sum(1 for e in traza_original for p in e["pasos"] if p["sondas"])
    rebalanceados = sum(1 for e in escenarios if e["ajustes"])
    por_clase = {}
    for e in escenarios:
        por_clase[e["clase"]] = por_clase.get(e["clase"], 0) + 1
    print(f"Escenarios: {len(escenarios)} {por_clase} | acciones jugadas: {pasos} | valores comparados: {contar(traza_original)}")
    print(f"Cómo acaban (original): {finales} | habilidades enemigas distintas: {len(habilidades)}")
    print(f"Combates por nivel de IA: {dict(sorted(niveles.items()))} | turnos del enemigo (con sondas): {turnos_enemigo}"
          f" | combates rebalanceados: {rebalanceados}")
    print("Decisiones de la IA del original (cada escenario se juega una vez por idioma: salen ×3):")
    for nivel in sorted(USOS):
        usos = "  ".join(f"{habilidad}×{veces}" for habilidad, veces in sorted(USOS[nivel].items(), key=lambda par: -par[1]))
        print(f"    nivel {nivel} usa: {usos}")
    for clave in sorted(CONTADORES):
        print(f"    {CONTADORES[clave]:7d}  {clave}")
    print(f"Trazas en: {trabajo}")
    if not encontradas:
        print("RESULTADO: el port de Godot coincide con el original en todo lo comparado")
        return 0
    print(f"RESULTADO: {len(encontradas)} DIFERENCIAS (se enseñan las primeras)")
    for ruta, original, godot in encontradas:
        print(f"  {ruta}\n      original: {original!r}\n      godot:    {godot!r}")
    return 1


if __name__ == "__main__":
    sys.exit(main())

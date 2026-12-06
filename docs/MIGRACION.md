# Migración de eljuego.py a Godot 4.7 — estado

- Motor: Godot 4.7 (GL Compatibility). Ejecutable usado para probar: `C:\Users\Admin\Documents\Godot_v4.7.2-stable_win64.exe`.
- Original: `C:\Users\Admin\Documents\LearningPython\python_work\juego\eljuego.py` (~9.500 líneas, identificadores en chino).
  Congelado desde el 2026-11-15: solo se consulta; los cambios de reglas del usuario van al port (ver
  «Cambios del usuario respecto a eljuego.py»).
- Material preparado: `...\juego\godot_datos\` (REGLAS.md + 3 JSON + los scripts que los generan).
- **Desde el 2026-11-20 el combate pasa a ATB** (tiempo real, equipo, odio): ver «Cambio de rumbo», «Plan» y
  «Forma de trabajar» al final, y los `docs/DISENO_*.md`. Las fases 1–5 de abajo son el port 1:1 por turnos;
  la 7 (núcleo ATB), la 8 (equipo y odio) y la 9 (坦克, 刺客 y 荆棘盾兵 en tiempo real, con sus efectos de líder)
  están hechas. De la 10 (las 6 clases que faltan, directamente en tiempo real, una por conversación) están hechos el
  前线装甲 (2026-11-22), el 狂战士 (2026-11-27), el 重装骑士 (2026-12-02), el 虎杖悠仁 (que el jugador ve como «gagagugu»,
  2026-12-02), el 拳脚武师 (2026-12-04) y el 商人 (el nuevo del usuario, 2026-12-05): **la fase 10 está acabada**;
  **siguiente: la fase 11** (IA nueva con las habilidades enemigas; la eligió el usuario el 2026-12-05). Habilidades propias de los enemigos (solo
  diseño, en `ENEMIGOS.md`): hechas las de los capítulos 1 y 2 (2026-11-29), los 3 normales del 3 (2026-12-01) y los 4
  眷属 (2026-12-02); los 41 que faltan llegarán en el PDF del usuario, a la vez que se siguen haciendo las clases (ver
  «Habilidades enemigas (2026-11-27)», en «Plan»).

## Estructura del proyecto

```
res://
├─ datos/      los 3 JSON del original copiados tal cual (fuente de verdad; no se editan a mano)
│   └─ datos_atb.json  lo nuevo del combate en tiempo real: números (cada uno con su referencia en «出处»)
│                      y textos {zh, es, en} («文本»); este sí se edita a mano
├─ nucleo/     sin nodos de UI
│   ├─ datos.gd      autoload «Datos»: carga los JSON, acceso por sección/clave (los de datos_atb.json, *_atb())
│   ├─ idioma.gd     autoload «Idioma»: zh/es/en, textos de textos.json y de datos_atb.json, nombres, colores
│   ├─ registro.gd   autoload «Registro»: clases y habilidades enemigas dadas de alta por nombre (para mods)
│   ├─ azar.gd       azar con semilla (entero, real, sorteo por pesos)
│   └─ formulas.gd   acierto, crítico, defensa, bonos/reducciones
├─ combate/
│   ├─ jugador.gd              stats base/extra/finales, energía, niveles de habilidad
│   ├─ enemigo.gd              generación por piso/tipo, 4 habilidades, nivel de IA
│   ├─ habilidades_enemigo.gd  las 13 habilidades enemigas (números y efectos)
│   ├─ ia_enemigo.gd           decisión de la IA, niveles 1–5 (sección 敌人智能)
│   ├─ duelo.gd                lo de cada golpe entre un personaje y un enemigo (lo comparten los dos combates)
│   ├─ combate.gd              el combate por turnos: máquina de turnos + señales, montada sobre el Duelo
│   ├─ texto_estado.gd         barra de estado en texto (状态栏), para las escenas de prueba
│   └─ clases/
│       ├─ clase_jugador.gd    base con los «ganchos» de clase (combate, lo que dura segundos en tiempo real,
│       │                      efecto de líder y lo que la IA sabe de la clase)
│       ├─ guerrero.gd         战士
│       ├─ tanque.gd           坦克
│       ├─ asesino.gd          刺客
│       ├─ escudero_de_espinas.gd  荆棘盾兵 (avanzada del Tanque)
│       ├─ blindado_de_vanguardia.gd  前线装甲 (avanzada del Tanque; solo en tiempo real)
│       ├─ berserker.gd        狂战士 (avanzada del Guerrero; solo en tiempo real)
│       ├─ caballero_acorazado.gd  重装骑士 (avanzada del Guerrero, con dos formas; solo en tiempo real)
│       ├─ gagagugu.gd         虎杖悠仁, que el jugador ve como «gagagugu» (avanzada del Asesino; solo en tiempo real)
│       ├─ artista_marcial.gd  拳脚武师 (avanzada del Asesino, con posturas y combo; solo en tiempo real)
│       └─ mercader.gd         商人 (el nuevo del usuario, 2026-12-05: cura, aturde, 悬赏 y revivir; solo en tiempo real)
├─ atb/        el combate en tiempo real (fases 7 y 8), sin nodos de UI
│   ├─ campo.gd        rejilla 8×6: casillas, distancias, alcance, movimiento, colocación
│   ├─ unidad.gd       un personaje o un enemigo en el campo: casilla, tamaño, velocidad (la de ahora), movimiento, alcance,
│   │                  odio base, enfriamiento (que se ajusta si cambia la velocidad)
│   ├─ combate_atb.gd  equipo (hasta 4) y líder, colocación, cuenta atrás, reloj con multiplicador y paso fijo, órdenes,
│   │                  efecto de líder, victoria y derrota, señales
│   ├─ odio.gd         el odio (嘲讽值): golpes seguidos y su bajada, distancia, tope, mínimo, probabilidades, sorteo
│   ├─ ia_atb.gd       cómo actúa un enemigo: a quién (por odio), qué (la IA de ahora), adónde
│   └─ encuentros.gd   qué enemigos salen según el tipo de combate y el piso
└─ pruebas/
    ├─ escena_atb.tscn/.gd     escena fea del combate en tiempo real (es la escena principal)
    ├─ escena_prueba.tscn/.gd  escena fea del combate por turnos, con una de las clases portadas
    ├─ piloto_atb.gd           jugador automático del tiempo real (pruebas y escena_atb con --auto)
    ├─ prueba_logica.tscn/.gd  comprobaciones automáticas (números calculados a mano)
    └─ diferencial/            el Python original contra el port, con las mismas tiradas
        ├─ comparar.py         carga las funciones reales de eljuego.py, lanza Godot y compara
        └─ traza_godot.tscn/.gd  lado Godot: juega los mismos escenarios y escribe su traza
```

## Convenciones

- Los JSON conservan las claves en chino del original. El código GDScript usa nombres en español y cita
  en los comentarios la función Python de la que sale cada cosa (p. ej. `## 战斗攻击力()`), para portar
  función por función.
- Ningún número de balance vive en el código: sale de `Datos` (datos_juego.json). Las únicas constantes
  numéricas escritas en GDScript son las que el original tiene como literales dentro de sus funciones
  (rangos de 刷新敌人(), el 150 de la defensa, el tope 100 del bono, las 2 capas de 对策检查()), con su
  referencia.
- Textos: la clave de un texto es su plantilla en chino tal como está en textos.json.
  `Idioma.formatear(clave, entorno)` resuelve las llaves `{expresión Python}` con el entorno (las
  «variables locales» de la función original) y devuelve `{zh, es, en}`. La lógica emite ese diccionario y
  la interfaz enseña el del idioma actual. Los números que el original colorea salen en BBCode
  (`Idioma.marcar_colores`).
- Lo que el original escribe a mano en cada idioma sin pasar por `文()` no está en textos.json (el extractor
  solo recoge las llamadas a `文()`): se copia del Python al código y se resuelve con
  `Idioma.formatear_tres(zh, es, en, entorno)`. Hoy son los nombres de élite y las frases de contramedida
  de la IA de nivel 5.
- La lógica no toca nodos: `Combate` y `CombateATB` (RefCounted) avisan con señales (`mensaje`,
  `vida_cambiada`, `energia_cambiada`, `combate_terminado`…).
- Lo de cada golpe es del `Duelo` (un personaje contra un enemigo): los ganchos de `ClaseJugador`,
  `HabilidadesEnemigo.ejecutar()`, `IAEnemigo` y `TextoEstado` reciben el duelo. Lo que el personaje se hace
  a sí mismo va por un duelo sin enemigo. `Duelo.segundos_por_turno` dice si las duraciones del original
  cuentan turnos (0, por turnos) o segundos (5 por turno, tiempo real).
- Contenido por nombre en el `Registro` (petición del usuario, para mods): una clase nueva se da de alta
  con `registrar_clase()`; una habilidad enemiga, con `registrar_habilidad_enemigo()` (qué hace y qué números
  suyos hay en los datos: 倍率, 消耗能量, 获得能量). Nada de `match` por nombre de clase en el núcleo
  (`Registro.crear_clase()`). **Todavía por nombre**, porque el usuario dejó las habilidades de personajes y
  enemigos para más adelante («están medio sin terminar», 2026-11-21): si una habilidad enemiga pega y hay que
  estar al alcance (`IAEnemigo.es_ataque()`, que usa IAATB para decidir si acercarse), cuándo se puede usar
  (`Enemigo.puede_usar()`), que el 一定输 no saque 自爆 (`Enemigo.generar()`), sus textos de estado
  (`TextoEstado`), lo que la IA de niveles 4–5 sabe de cada habilidad (y la revisión del 荆棘盾兵) y los 转职 de
  `Jugador` (`evolucionar()`, el 突破 del Asesino). Una habilidad enemiga de un mod que pegue sin 倍率 (como
  自爆) o que tenga condiciones para usarse no funcionaría bien sin tocar eso, y tampoco le puede tocar a ningún
  enemigo mientras el sorteo lea solo las listas de datos_juego.json.
- Textos nuevos (los que no están en eljuego.py): en `datos_atb.json` («文本»), con la misma forma que los
  de textos.json; `Idioma.formatear()` los encuentra igual. La comprobación de claves de `prueba_logica`
  mira también `res://atb`.
- Ataque y defensa de combate (fase 8): una clase que los cambia sobrescribe `ataque_de_la_clase()` /
  `defensa_de_la_clase()` (el 战斗攻击力() / 计算防御力() del original), no `ataque_en_combate()` /
  `defensa_en_combate()`: estas suman lo que da el líder del equipo (`ClaseJugador.ataque_de_equipo`,
  `defensa_de_equipo`; por turnos, 0) y son las que usan el daño, la IA y los textos. Un % de una habilidad
  sobre la defensa (la habilidad 2 del 荆棘盾兵) no multiplica lo del líder.
- Efectos de líder (para mods, sin `match` por clase): cada clase dice lo que hace si es el líder, con sus
  números en 队长效果 de datos_atb.json (`ClaseJugador.dato_de_lider()`). Los de valores los reparte `CombateATB`
  tras cada acción a cada compañero en pie: `ataque_para_companeros()` / `defensa_para_companeros()` (战士) y
  `odio_para_companeros()` (荆棘盾兵, % del odio base: `Unidad.odio_de_equipo`, `odio_base_actual()`). Los otros
  dos se miran en el momento: `parte_de_dano_de_companeros()` (坦克: `Duelo.atacar_jugador()` parte el golpe y
  el líder recibe lo suyo con `Duelo.recibir_parte_de_un_golpe()`, pidiéndoselo a `CombateATB` por el Callable
  `Duelo.lider_que_reparte`) y `tras_critico_de_companero()` (刺客: `CombateATB` apunta los críticos de los
  compañeros —`Duelo.golpe_acertado` dice si fue crítico— y el líder responde al acabar la acción, en
  `_gastar_accion()`). Los efectos de la fase 10 que no encajen en estos necesitarán ganchos nuevos.
- Tiempo real en las clases (fase 9): lo que por turnos cuenta `fin_de_turno()` cuenta segundos en
  `ClaseJugador.avanzar_tiempo(duelo, segundos)`, que `CombateATB._paso()` llama en cada paso para cada personaje
  en pie (con su duelo sin enemigo). Cada clase guarda sus segundos junto a sus turnos (`segundos_habilidad_2`
  junto a `turnos_habilidad_2`…) y elige con `duelo.en_tiempo_real()`; los textos en segundos son nuevos
  (datos_atb.json). El escudo que dura lo lleva la base: `duracion_escudo()` (0 = no se acaba, como en eljuego.py),
  `escudo_ganado()` (llamarlo al ganar escudo: vuelve a empezar la cuenta) y `al_acabarse_el_escudo()`. Sus
  números, en la sección 技能 de datos_atb.json (`ClaseJugador.dato_de_tiempo_real()`), sacados de
  descripciones_habilidades.json.
- Áreas (fase 9): `Campo.en_area(centro, otra, lado)` (el cuadrado de lado × lado casillas, diagonales incluidas;
  un 2×2 cuenta si alguna casilla cae dentro) y `Duelo.duelos_alrededor(lado)`, que pide a `CombateATB` (Callable
  `Duelo.alrededor`) los duelos del personaje con los enemigos del área; por turnos devuelve el propio duelo.
- Golpes que «no fallan» en tiempo real (fase 9): `Duelo.atacar_enemigo(…, acierto_seguro = true)` acierta sin
  tirar el dado del acierto y deja el crítico como esté (el `critico_seguro` del original tira los dos dados).
- Con equipo, `CombateATB.mensaje(texto, personaje)` dice de qué personaje es cada línea: el del duelo del que
  sale (lo que hace él, lo que le hace un enemigo y lo que hace con una habilidad un enemigo que va a por él,
  aunque sea sobre sí mismo, como 嗜血); null en las generales y en las que solo hablan de un enemigo (se
  mueve, se le acaba el 嗜血, cae). La pantalla pone el nombre.
- Ganchos de la fase 10 (前线装甲), neutros por defecto: `ClaseJugador.accion_disponible()` (更新可选行动(): lo que no se
  puede no se ofrece; `Duelo.usar()` lo rechaza sin aviso y `CombateATB.accion_disponible()` se lo dice a la pantalla),
  `bloqueo()` (格挡: `Duelo._danar_jugador()` lo resta tras las reducciones y antes del escudo; lo ve la IA),
  `puede_moverse()` (`CombateATB.destinos()`), `sigue_lista_tras()` (una acción sin enfriamiento) y
  `al_gastar_la_accion()` (justo después de cada acción del personaje en tiempo real; `ClaseJugador.MOVERSE` para
  moverse). `accion_con_objetivo()` puede depender del estado de la clase; `CombateATB.ordenar()` no cumple una orden con
  enemigo para una acción que ya no va contra nadie.
- Clases nuevas solo en tiempo real (fase 10 en adelante): no hace falta que funcionen por turnos (no entran en
  `escena_prueba` ni en la diferencial). El 转职 con stats fijos lo dicen los datos: sección 转职固定数值 de datos_atb.json,
  que `Jugador.evolucionar()` usa si la clase tiene fila.
- Ganchos de la fase 10 (狂战士), neutros por defecto:
  - **Velocidad que cambia**: `ClaseJugador.velocidad_de_la_clase(jugador, base)` (la pasiva avanzada del 狂战士) y
    `Unidad.velocidad_de_equipo` (lo que da el efecto de líder; lo pone `CombateATB`, junto a `odio_de_equipo`, y lo quita
    al acabar). `Unidad.velocidad_actual()` lo junta; el enfriamiento se llena con ella (`Unidad.empezar_enfriamiento()`,
    que apunta `velocidad_del_enfriamiento`) y, si cambia mientras se enfría, en el paso siguiente lo que queda se
    multiplica por apuntada / actual (`ajustar_enfriamiento_a_la_velocidad()`, «cambia al momento», respuesta del usuario
    del 2026-11-23). La barra de la pantalla usa `enfriamiento_total()` (con la velocidad apuntada). Los enemigos y las
    clases que no la cambian no hacen ni una multiplicación. Servirá para las formas del 重装骑士 (±20 % de velocidad).
  - **Lo que gana el propio líder**: `ataque_del_propio_lider(jugador, companeros)` y `velocidad_del_propio_lider()`
    (reciben los Jugador de todos los compañeros, en pie o caídos: cada clase decide; el 狂战士 cuenta los que siguen en
    pie). `CombateATB` lo reparte con lo demás (también antes de los primeros enfriamientos): al líder, a su
    `ataque_de_equipo` y a su `velocidad_de_equipo`. Su estado lo decide `CombateATB` según quién es el líder.
    Servirá para el 虎杖悠仁 (crítico por compañero caído).
  - **Curación**: `bono_curacion(jugador)` (治疗加成(), parte de clase): depende solo del Jugador, para que también lo
    pregunten el descanso y las aguas termales fuera del combate (fase 13). Hoy lo usa el robo de vida del 狂战士.
  - **Depuración**: `Duelo.depurar()` → señal `Duelo.depuracion` → `CombateATB.depuracion(texto, personaje)`, como
    `contramedida_ia`: avisos para quien prueba el juego que **no van al registro del jugador** (decisión del usuario
    del 2026-11-23: el robo de vida «nunca saltará en la interfaz de usuario»). `escena_atb` los enseña solo en modo
    desarrollador (`--depuracion` o «Ver depuración»), marcados.
- Ganchos de la fase 10 (重装骑士), neutros por defecto:
  - **Formas**: `ClaseJugador.forma()` ("" = sin formas) y `Jugador.nombre_habilidad(ranura, forma)` (技能中文名() con 形态:
    los nombres por forma de 技能名字表). El 技能名 de los textos del Duelo y los botones de la escena usan la de ahora. Un
    texto que nombra la habilidad de otra forma (技能名(2, 形态='防御形态') del original) lleva la expresión entera como
    variable: `Idioma` no sabe de argumentos con nombre.
  - **Odio de la clase**: `ClaseJugador.odio_de_la_clase(jugador, base)`, como `velocidad_de_la_clase()`;
    `Unidad.odio_base_actual()` le aplica encima lo del líder (los dos multiplican; con la base cambian el tope y el mínimo).
  - **Energía del básico**: `ClaseJugador.energia_extra_basico(duelo)` (`Duelo._ataque_basico()`, si acierta).
  - **Daño de más o de menos del líder**: `bono_dano_para_companeros()` y `reduccion_dano_para_companeros()` (en %);
    `CombateATB` los reparte con los demás a `ClaseJugador.bono_dano_de_equipo` / `reduccion_dano_de_equipo`, que el Duelo
    suma en 玩家造成伤害加成() / 玩家受到伤害减免() (topes de siempre; la IA los lee de ahí), y los quita 清空战斗状态.
  - **Repartir en el acto**: una clase cuyo efecto de líder cambia en mitad de una acción (el cambio de forma del
    重装骑士, también con el golpe de un enemigo) avisa con `Jugador.stats_cambiados`, y `CombateATB` reparte con esa señal.
- Ganchos de la fase 10 (gagagugu), neutros por defecto:
  - **Daño verdadero y crítico seguro de la clase**: `ClaseJugador.golpe_verdadero(duelo)` (`Duelo.atacar_enemigo()` lo pregunta
    antes de la tirada del acierto, como 虎杖悠仁真实伤害(): la clase tira ahí su dado; si sale, sin la defensa del enemigo y
    con el aviso del original) y `critico_seguro_del_golpe(duelo)` (el golpe que puede ser crítico que va a dar acierta y es
    crítico seguro, como el 一定暴击 del original; la clase lo gasta en `tras_decidir_critico()`).
  - **Combate nuevo**: `ClaseJugador.al_empezar_el_combate(duelo)`, que `CombateATB.anadir_personaje()` llama justo antes de
    清空战斗状态, como 虎杖悠仁新的战斗() en 战斗事件().
  - **El crítico del propio líder**: `critico_del_propio_lider()` y `dano_critico_del_propio_lider()` → `critico_de_equipo` /
    `dano_critico_de_equipo` de `ClaseJugador` (la base los suma en `prob_critico_en_combate()` / `dano_critico_en_combate()`;
    el gagagugu aplica además su tope). Estado del líder: «队长效果:暴击率+X,暴击伤害+Y».
  - **Tiempo lento**: `ClaseJugador.ritmo_del_tiempo(duelo)` (1 = normal). `CombateATB.ritmo_del_tiempo()` es el menor de los
    personajes en pie (sin multiplicarse) y `avanzar()` corre a multiplicador × ritmo; las duraciones siguen en segundos de
    juego, así que la misma semilla da el mismo combate vaya el reloj como vaya. Servirá para los combos del 拳脚武师 (S5).
  - **Acciones de varios toques**: `ClaseJugador.enemigo_obligado(duelo)` (la acción en curso va contra ese enemigo:
    `objetivos_al_alcance()` solo ofrece ese y `ordenar()` no cumple otra) con `sigue_lista_tras()` para seguir lista, y el
    Callable `Duelo.gastar_la_accion`, con el que la clase empieza su enfriamiento si la acción se acaba sola (desde
    `avanzar_tiempo()`). La escena pega al obligado con cada pulsación del botón.
  - **El efecto de líder, también tras el tiempo**: `CombateATB._paso()` lo reparte tras el `avanzar_tiempo()` de las clases
    (la pasiva 2 del gagagugu cura fuera de una acción y el 狂战士 líder depende de las vidas). Con las pociones (fase 12),
    lo mismo.
  - **Nombres cambiados**: sección 名字 de datos_atb.json (gagagugu), que `Idioma` pone encima de 名字翻译表 y 中文显示名字表.
- Ganchos de la fase 10 (拳脚武师), neutros por defecto:
  - **Defensa rota del enemigo**: capas en el `Enemigo` (`romper_defensa()`, `quitar_defensa_rota()`: cada una quita un % de su
    defensa, hasta un tope, con una cuenta de segundos que vuelve a empezar con cada capa; las baja `CombateATB._paso()` y se van
    todas a la vez) y `Enemigo.defensa_en_combate()`, que es la que miran todos los que usan la defensa del enemigo en combate
    (golpes y daño extra del `Duelo`, `IAEnemigo`, la IA del 荆棘盾兵, 变硬 y su tope, `TextoEstado`, con su línea de estado). Sin
    capas da la defensa de siempre: por turnos no cambia nada.
  - **Lo que hace el líder con cada golpe del equipo**: `ClaseJugador.tras_golpe_del_equipo(duelo, quien)`, que
    `CombateATB._al_acertar()` le pide al líder en el acto con cada golpe del equipo que acierta (los suyos también; ya hecho su
    daño), mientras el efecto de líder valga. No el daño extra (no es un golpe).
  - **Enemigos al alcance**: el Callable `Duelo.al_alcance` y `Duelo.duelos_al_alcance()`: los duelos del personaje con los
    enemigos vivos a su alcance, del más cercano al más lejano (a igualdad, el que salió antes). Lo usa el remate automático.
  - Su combo usa los ganchos de antes: `sigue_lista_tras()`, `al_gastar_la_accion()` (lo que no sigue el combo lo acaba),
    `ritmo_del_tiempo()`, `puede_moverse()` y `Duelo.gastar_la_accion` desde `avanzar_tiempo()`.
- Ganchos de la fase 10 (商人), neutros por defecto (sin 悬赏, sin aturdir y sin acciones sobre compañeros, todo da lo de antes):
  - **Aturdir** (眩晕, para los dos bandos): `Unidad.segundos_aturdida`, `aturdir(s)` (varios no se suman: se queda el más largo;
    respuesta del usuario del 2026-12-05) y `lista()`, que no lo está mientras dura; `CombateATB._paso()` no le baja el enfriamiento
    («冷却暂停»), baja el aturdimiento y, si se acaba ya sin enfriamiento, avisa con `unidad_lista`; al caer se quita. Estado:
    `CombateATB.textos_estado()` / `textos_estado_enemigo()` (la escena usa este para los enemigos), en décimas
    (`TextoEstado.decimas_que_quedan()`). Con la fase 11 lo usará el 石拳 (con la misma regla: ver `ENEMIGOS.md`).
  - **Lo que un enemigo recibe de más** (el 悬赏 del 商人): `Enemigo.recompensa_*` y `dano_recibido_de_mas()`; el `Duelo` lo suma al bono
    de cada golpe (`bono_dano_al_enemigo()`) y del daño extra (`bono_del_enemigo()`, que antes no llevaba bono), con el tope de siempre;
    también la IA de ahora (`IAEnemigo` y la estimación del 荆棘盾兵). Señal nueva `Duelo.dano_extra_hecho` (el daño sin golpe; los
    golpes ya avisaban con `golpe_acertado`): con las dos, `CombateATB` aturde al del 悬赏. Al caer (salvo en una derrota) cobra su oro.
  - **La bolsa del equipo**: `CombateATB.monedas` (una para todos; la pone quien crea el combate) con la señal `monedas_cambiadas`;
    `ganar_monedas()` es 获得金币() (redondeo de Python, la línea del original) con `oro_extra_del_equipo()`: **solo el del líder**
    (regla del usuario del 2026-12-05), aunque haya caído; sin líder (solo en las pruebas), el del primero.
  - **Acciones sobre un compañero**: `ClaseJugador.accion_con_companero()` y `usar_habilidad_con_companero(duelo, accion, companero)`
    (el duelo propio del compañero), `Duelo.usar_con_companero()`, `CombateATB.companeros_al_alcance()` (en pie y a su alcance, él
    incluido), `necesita_companero()` y `ordenar()` con un personaje de objetivo. Callables nuevos del `Duelo`: `acortar_enfriamiento`
    (porcentaje, del_que_empieza → si quitó algo: un % de lo que le queda o, al que está actuando, del enfriamiento que empieza al
    acabar la acción, `Unidad.recorte_del_proximo_enfriamiento`), `aturdir` (al enemigo del duelo) y `poner_recompensa` (quita el 悬赏
    de ese personaje del enemigo que lo tuviera y lo pone en el del duelo).
  - **Revivir** (efecto de líder): ganchos `segundos_para_revivir()`, `precio_de_revivir(caídas de antes)`, `vida_al_revivir()` y
    `veces_que_revive_a_cada_uno()`; `CombateATB` apunta cada caída de un compañero del líder mientras quedan enemigos (`Caida`, con el
    precio fijado al caer y los segundos que quedan); `revivibles()` da las que se pueden pagar ahora (sin oro bastante no se ofrecen);
    `revivir()` paga de la bolsa y lo vuelve a poner (`Campo.esquina_libre_cercana()`), primero en el campo y con el enfriamiento
    entero, luego con `Duelo.limpiar_estado()` (no `al_empezar_el_combate()`), la vida, el oro y la señal `unidad_revivida`. Al acabar
    el combate no queda nada por revivir y se quitan el 悬赏 y los aturdimientos.
  - **Datos de una clase que cambia lo de eljuego.py** (datos_atb.json): `初始数值改动` (encima de 职业初始数值: el básico del 商人 da 15),
    `技能等级` (su tabla de niveles, en vez de 等级表_X / 技能位置_X) y `技能名字` (sus nombres, en vez de 技能名字表; las traducciones
    nuevas, en `名字`). `Jugador.pasiva_avanzada_comprada`: el 进阶 del 商人, que se compra (商人进阶被动解锁 de eljuego.py).
- El azar pasa siempre por `Azar` (semilla opcional); las pruebas lo sustituyen por tiradas escritas a mano.

## Cómo probar

```
Godot --headless --path . --import                                              (solo tras añadir scripts con class_name)
Godot --headless --path . --quit-after 60000 res://pruebas/prueba_logica.tscn  (comprobaciones; mirar la línea RESULTADO)
        mientras se programa: ... prueba_logica.tscn -- --solo=berserker,lider  (solo las secciones cuyo nombre de función
        contiene alguno; la línea RESULTADO lo dice con «SOLO»; la pasada que vale es la entera, unos 5–9 minutos)
Godot --path . -- --captura=C:/ruta/imagen.png --segundos=12 --semilla=7 --idioma=es   (captura de escena_atb)
Godot --headless --path . -- --auto --semilla=7 --idioma=es                     (escena_atb jugada sola hasta el final)
        opcionales de escena_atb: --capitulo=第三章  --piso=10 (del juego)  --tipo=2 (0 normal, 1 élite,
        2 jefe, 3 jefe improvisado)  --nivel=1  --multiplicador=2
        equipo: --clases=坦克,刺客,荆棘盾兵,战士 (la clase de cada puesto, por nombre o posición en el Registro:
        0 战士, 1 坦克, 2 刺客, 3 荆棘盾兵, 4 前线装甲, 5 狂战士, 6 重装骑士, 7 虎杖悠仁 = gagagugu, 8 拳脚武师, 9 商人; se pueden repetir)  --equipo=4 (4 战士, lo de la fase 8)
        --lider=1 (1–4; 0 = sin líder)  --efecto-lider (desbloqueado)
        --filas=1,2,4 (fila de cada uno en la columna de la izquierda; --fila=2, la del primero)
        --depuracion (modo desarrollador: los avisos de depuración, como el robo de vida, en el registro y en las
        líneas REGISTRO)  --energia=100 (energía con la que empieza cada personaje: para probar las definitivas)
        ejemplo de la fase 8: --segundos=32 --semilla=1 --equipo=4 --lider=1 --efecto-lider --tipo=2 --capitulo=第二章
        ejemplo de la fase 9: --segundos=24 --semilla=1 --clases=荆棘盾兵,坦克,刺客,战士 --lider=1 --efecto-lider --tipo=2 --capitulo=第二章
        ejemplo del 前线装甲 (fase 10): --segundos=24 --semilla=1 --clases=前线装甲,坦克,刺客,荆棘盾兵 --lider=1 --efecto-lider --tipo=2 --capitulo=第二章
        ejemplo del 狂战士 (fase 10): --segundos=24 --semilla=1 --clases=狂战士,坦克,刺客,荆棘盾兵 --lider=1 --efecto-lider --tipo=2 --capitulo=第二章 --depuracion
        (con --auto --semilla=2 --energia=100 usa la definitiva y, con --depuracion, sale su robo de vida)
        ejemplo del 重装骑士 (fase 10): --segundos=8 --semilla=1 --clases=重装骑士,坦克,刺客 --lider=1 --efecto-lider --tipo=2 --capitulo=第二章
        (los compañeros con «队长效果:造成的伤害+15%» y los botones con los nombres de 防御形态)
        ejemplo del gagagugu (fase 10): --segundos=10 --semilla=3 --clases=虎杖悠仁,坦克,刺客 --lider=1 --efecto-lider --tipo=2 --capitulo=第二章 --energia=100
        (con --auto se ve su definitiva golpe a golpe; con --depuracion, sus avisos de números: curaciones y crítico)
        ejemplo del 拳脚武师 (fase 10): --auto --semilla=5 --clases=拳脚武师,坦克,刺客 --lider=1 --efecto-lider --tipo=2 --capitulo=第二章
        (un combo que acaba el 寸拳; su estado, la postura y «energía —»; las capas de defensa rota, en el estado de los enemigos)
        --monedas=200 (la bolsa del equipo al empezar; de entrada, la suma de las monedas de los personajes)  --pasivas (las pasivas
        1 y 2 de todos y el 进阶 del 商人)
        ejemplo del 商人 (fase 10): --auto --semilla=2 --clases=商人,战士,刺客 --lider=1 --efecto-lider --tipo=2 --capitulo=第二章 --pasivas --energia=100 --depuracion
        (cura a un compañero —lo curado, en depuración—, pone el 悬赏 y cobra su oro; el 技能1 se ordena con clic en un compañero)
Godot --path . res://pruebas/escena_prueba.tscn -- --captura=C:/ruta/imagen.png --semilla=7 --idioma=es   (turnos)
        opcionales de la captura por turnos: --acciones=2,2,1,3  --piso=8  --nivel-ia=5  --contramedidas
        --clase=1 (posición en CLASES_PORTADAS de escena_prueba.gd: 0 Guerrero, 1 Tanque, 2 Asesino, 3 荆棘盾兵)
```

Ojo: si un script no compila, la escena de pruebas no llega a su `quit()` y el código de salida es 0 igual:
mirar siempre la línea `RESULTADO` (y que no haya `SCRIPT ERROR`: un error a mitad de una sección la corta sin
que falle nada —sus comprobaciones no llegan a contar y sale «TODO BIEN» igual—; estas cuatro líneas `ERROR:` sí tienen que
salir, son pruebas de errores de uso: `CombateATB.anadir_personaje(): el equipo ya tiene 4 personajes…`,
`…anadir_personaje(): ese personaje ya está en el equipo`, `CombateATB.anadir_enemigos()…` y
`CombateATB.forzar_derrota()…`). Por eso el `--quit-after`, que con los
combates en tiempo real tiene que ser grande. Con `--log-file ruta` la salida queda en un archivo. Las
capturas y `--auto` escriben además el registro del combate por la salida (líneas `REGISTRO`), que es más
barato de revisar que la imagen. Si sale «resources still in use at exit», hay un ciclo de referencias
(una lambda que usa miembros de un RefCounted conectada a una señal suya, o una unidad atada a las señales
de su Jugador): buscarlo con `--verbose`.

### Prueba diferencial contra el original (la comprobación de fidelidad)

```
python pruebas/diferencial/comparar.py --godot RUTA\Godot.exe --original RUTA\eljuego.py [--escenarios 3000] [--semilla 1]
```

Con la salida llevada a un archivo, poner antes `PYTHONIOENCODING=utf-8`: si no, en esta consola (GBK) se
cae al escribir el recuento, antes de la línea `RESULTADO` (con 3.000 escenarios tarda unos 6–7 minutos:
en segundo plano).

`comparar.py` ejecuta eljuego.py hasta justo antes de su parte interactiva, sustituye `random` por una
secuencia de tiradas fija (`AzarComun`, idéntica en Python y en GDScript) y juega combates de las clases
portadas (lista `CLASES`: hoy Guerrero, Tanque, Asesino y 荆棘盾兵, sorteada por escenario; las avanzadas,
`AVANZADAS`, se crean como en el juego: su clase original y luego 转职) con las funciones reales
(刷新敌人, 玩家普攻, 玩家用技能, 敌人回合, 回合结束, 战斗状态文字, 敌人技能说明…). Godot
juega los mismos combates con el port y se comparan las dos trazas: enemigo generado, estado tras cada
acción y textos en zh/es/en. Como las tiradas salen de la misma secuencia, una tirada de más, de menos o en
otro orden también se detecta. Lo único que el guion reescribe del original es el esqueleto del bucle de
战斗事件() (función `paso()`).

Para la IA compara además:
- lo que «piensa» el enemigo tras cada turno (敌人_吃草概率, 敌人_重击占比, 敌人_忍住大招);
- las **sondas**: justo antes de cada turno del enemigo, lo que devuelven las funciones de la IA que
  calculan sin tirar dados (玩家威胁, 敌人技能期望伤害, 敌人斩杀, 敌人保命, 对策检查…), para los niveles 4 y
  5, se usen o no en ese turno;
- la frase de contramedida del nivel 5 (el original se ejecuta con 敌人智能_显示对策 encendido).

Cada escenario fija el nivel de IA (o deja el del sorteo), la energía inicial del enemigo y el estilo del
jugador, para que los cinco niveles y todos los pasos salgan a menudo. Al final enseña un **recuento** de
cuántas veces decidió cada paso de la IA del original (los de 主动对策 y 对策检查, por clase) y de los casos
de cada clase (para el Tanque: escudo ganado o rechazado, definitiva lanzada, daño devuelto con la
habilidad 2 o la pasiva 2, contra el escudo del enemigo, de menos de 1 punto, que lo mata, habilidad 2
perdida…): un caso que salga con 0 no ha sido probado. Todo sale ×3 (cada escenario se juega una vez por
idioma). La salida lleva nombres en chino: desde bash, `PYTHONIOENCODING=utf-8` para leerla.

El 40 % de los escenarios se juegan **rebalanceados**: con números de balance de la IA y de las
habilidades enemigas cambiados, igual en los dos lados (en el original, sus variables; en Godot, `Datos`
en memoria; lista `REBALANCEO` de comparar.py). Muchos de esos números valen hoy lo mismo (cuatro
parámetros valen 20, tres valen 30…): leer uno por otro no se notaría con los valores de siempre y así sí.
Al portar algo que lea números nuevos de `Datos`, añadir sus claves a `REBALANCEO`.

Al portar una clase nueva (lo dice también la cabecera de `comparar.py`): añadirla a `CLASES` (y, si es
avanzada, a `AVANZADAS`), darle sus repartos de acciones (`PESOS_POR_CLASE`, uno normal y los que llevan
a lo que mira la IA de nivel 5) y su
energía inicial (`ENERGIAS_POR_CLASE`), sus números de balance a `REBALANCEO_CLASES`, su estado de
combate (y lo que dure toda la partida) a `estado()` y a `_estado()` de `traza_godot.gd`, y sus casos a
`contar_decisiones()` / `contar_clases()`. Lo de las clases sale de un generador aparte: un escenario al
que le toca el Guerrero es el mismo que salía antes con esa semilla (los demás pasan a ser de otras
clases). Exigir que siga saliendo «coincide con el original» y que el recuento enseñe todos los casos de la
clase. Si un caso no sale, mirar en la traza por qué (para el Asesino hizo falta un perfil propio, ver la
fase 4) en vez de darlo por imposible.

Un combate que se queda sin acciones a medias se cierra al final como en el juego (清空战斗状态 vía
`terminar()`): si no, su estado de clase pasaría al escenario o idioma siguiente, y el `更新最终数值()` de
`preparar()` lo leería (检查刺客突破 mira las capas de la pasiva 1 del Asesino).

## Fase 1 — hecha

- JSON copiados y autoloads `Datos` e `Idioma` (los tres idiomas desde el principio).
- Fórmulas del golpe básico, stats del jugador (更新最终数值, 更新技能, pasiva pre-avanzada), generación de
  enemigos (刷新敌人, 抽取智能等级, 抽取敌人技能).
- Combate por turnos (战斗事件 como máquina de estados) con señales.
- Guerrero completo: habilidad 1 (capas), habilidad 2, definitiva, pasivas 1 y 2, pasiva pre-avanzada.
- Las 13 habilidades enemigas y la IA de nivel 1 (敌人智能_等级1 + 按概率选行动 + 敌人决定行动).
- Barra de estado en texto y descripciones de las habilidades enemigas (敌人技能说明).
- Escena de prueba y comprobaciones automáticas (incluye 210 combates completos al azar).
- Prueba diferencial contra el Python real: 3.000 combates sin ninguna diferencia. Encontró y dejó
  corregido un único fallo: `round(x, 1)` de Python redondea el valor exacto del float (13.65 → 13.7); ver
  `Idioma.redondear_decimales()`.

## Fase 2 — IA enemiga de niveles 2 a 5 — hecha (2026-11-13)

Toda la sección 敌人智能 está en `combate/ia_enemigo.gd`, función por función y en el orden del original.

- **Niveles 2 y 3** (敌人智能_等级2 / 等级3): ajustan `prob_recuperarse` y `proporcion_golpe_fuerte` sobre
  las del nivel 1.
- **Niveles 4 y 5** (聪明的敌人): fallo del 10 % (敌人智能_失误率) → rematar (敌人斩杀) → salvarse (敌人保命) →
  [nivel 5] contramedida activa (主动对策) → definitiva (该放大招了, con 俱焚划算) → 嗜血 / 变硬 / 汲取
  (敌人新技能的时机) → guardar energía (该攒能量了) → probabilidades del nivel 3 con el sorteo «listo»
  (按概率选行动(聪明)) → [nivel 5] revisión (对策检查). Cuando falla, juega por el camino de los niveles 1–3.
- **La clase del jugador** (solo la mira el nivel 5) entra por tres ganchos de `ClaseJugador`:
  `golpes_previstos()` (玩家最强一击), `contramedida_activa()` (主动对策) y `contramedida_al_revisar()`
  (对策检查). El Guerrero rellena el primero (la habilidad 2 con sus capas) y el tercero (con 2 capas o más
  el enemigo se guarda la definitiva, como mucho 敌人智能_最多忍几回合 turnos seguidos). Los ganchos usan las
  funciones públicas de `IAEnemigo` (`esperar_o_golpear()`, `ataque_mas_doloroso()`, `conviene_parar()`…).
- **La frase de contramedida** (看穿了) no va al registro del jugador: sale por la señal de depuración
  `Combate.contramedida_ia`, una vez por frase y combate. Decisión del usuario (2026-11-12): «no se verá
  hacia el jugador; puede quedar como log». Por eso el dato 敌人智能_显示对策 no se consulta en la lógica; la
  escena de prueba lo usa solo como valor inicial de su casilla «Ver contramedidas».
- **Escena de prueba**: selector «IA enemiga: automática / 1–5». Automática = lo que hacen los eventos del
  original (sorteo por piso; jefe final, 最终头目智能等级). Un nivel fijo vale también para el enemigo que
  ya está en pantalla (como `/iq` en la consola del original, que no está portada).
- **Verificación**: 21.810 comprobaciones de lógica (cada nivel y cada paso, con números a mano) y
  diferencial sin ninguna diferencia en 7.000 combates: 3.000 con la semilla 1 (30.475 acciones, 21.951
  turnos del enemigo con sondas, ~3 millones de valores, 1.145 rebalanceados), 3.000 con la semilla 2
  (30.468 acciones, 22.138 turnos, 1.191 rebalanceados) y 1.000 con la semilla 3. En cada tanda salen los
  cinco niveles y deciden todos los pasos de la IA (ver el recuento que imprime `comparar.py`).
  Intercambiar a propósito dos parámetros que valen 20 (玩家残血加成 / 自身残血减成) hace fallar la
  diferencial: los rebalanceados detectan ese tipo de error.

Lo que queda señalado para cuando se porten las otras clases (las ramas del Guerrero, el Tanque y el
Asesino ya están):

| Dónde (original) | Clases que faltan | Qué hacer al portarlas |
|---|---|---|
| 玩家最强一击() | las que faltan (前线装甲 y 狂战士, hechos en la fase 10) | sobrescribir `golpes_previstos()` (拳脚武师 usa 拳脚武师一回合伤害()) |
| 主动对策() | 重装骑士, 拳脚武师 (前线装甲 y 狂战士, hechos) | sobrescribir `contramedida_activa()` |
| 对策检查() | 重装骑士, 虎杖悠仁, 商人 | sobrescribir `contramedida_al_revisar()`. La frase de 重装骑士 es la misma que la del Tanque (`Tanque.FRASE_HABILIDAD_2_VISTA`, con 技能名(2, 形态="防御形态")) |
| 更新最终数值(), rama 虎杖悠仁 | 虎杖悠仁 | su crítico y su daño crítico finales son solo los base (ni amuletos, ni pociones, ni talentos): añadirlo a `Jugador.actualizar_stats_finales()`. Sin eso, `Jugador.evolucionar()` ya le pone bien los stats base |
| 玩家闪避概率() | 虎杖悠仁 | `IAEnemigo._esquiva_del_jugador()` devuelve 0: pasarlo a un gancho junto con la esquiva real en `Combate.atacar_jugador()` |
| 前线装甲格挡() | — | **hecho en la fase 10**: gancho `ClaseJugador.bloqueo()`, en `Duelo._danar_jugador()` y en `IAEnemigo._bloqueo_del_jugador()` |
| 大招能用() / 大招要多少能量() | 拳脚武师 (前线装甲, hecho) | ya son ganchos (`definitiva_disponible()`, `coste_definitiva()`; el Asesino ya usa el segundo) |
| 普攻能暴击() | 拳脚武师 | ya es gancho (`basico_puede_criticar()`) |
| 暴击判定以后() | 虎杖悠仁 (虎杖悠仁暴击了()) | ya es gancho (`tras_decidir_critico()`, lo usa el Asesino) |

Las frases de contramedida de esas clases tampoco están en textos.json: copiarlas del Python (líneas
3132–3226) como se hizo con las del Guerrero, el Tanque, el Asesino y el 荆棘盾兵 (`Guerrero.FRASE_DEFINITIVA_GUARDADA`,
`Tanque.FRASE_ROMPER_ESCUDO`, `Tanque.FRASE_HABILIDAD_2_VISTA`, `Asesino.FRASE_RITMO_ROTO`,
`EscuderoDeEspinas.FRASE_ESPINAS`, `BlindadoDeVanguardia.FRASE_CARGANDO`, `Berserker.FRASE_ACABAR_RAPIDO`).

## Fase 3 — Tanque (坦克) — hecha (2026-11-15)

Primera de las clases que faltaban (una por conversación). Orden propuesto para las siguientes: 刺客 →
荆棘盾兵 → 前线装甲 → 狂战士 → 重装骑士 → 虎杖悠仁 → 拳脚武师 → 商人 (al final: toca monedas). Las
avanzadas necesitarán además crear al jugador con los stats de 突破 (sección 转职); eso no está portado.

- **`combate/clases/tanque.gd`**, función por función: 坦克技能1 (escudo: % de la defensa de combate,
  con tope; 坦克_技能1消耗能量), 坦克技能2 (坦克_技能2减伤 % menos al próximo golpe y devolver un % del
  daño; 坦克_技能2消耗能量), 坦克大招 (escudo × %; solo si acierta gasta escudo y energía), pasiva 1
  (坦克普攻额外伤害, por `dano_extra_basico()`), pasiva 2 (devolver un %, salvo en el golpe que para la
  habilidad 2), su línea de 战斗状态文字 y sus ramas de 玩家受到伤害减免, 回合结束 y 敌人对玩家造成伤害. La
  pasiva pre-avanzada (defensa base +%) ya estaba en `Jugador`.
- **Ganchos nuevos de `ClaseJugador`** (neutros por defecto):
  - `al_recibir_dano(combate, golpe: DanoRecibido)`: lo que 敌人对玩家造成伤害() hace tras quitar la vida.
    Se llama si el golpe hizo daño (aunque lo parase el escudo) y también si mató al jugador (lo que se
    gasta al recibir daño se gasta igual); lo de 坦克系受伤以后() solo si sigue vivo. `DanoRecibido` lleva
    los argumentos de 坦克系受伤以后() (a la vida, parado por el escudo, escudo roto, vida de antes) y
    `dano_sufrido()` (受到的伤害: lo parado cuenta 护盾挡住算几成 %). Lo usarán 荆棘盾兵, 前线装甲 y 重装骑士.
  - `fin_de_turno(combate, quien)`: la parte de clase de 回合结束(), antes de las cuentas atrás del
    enemigo. 重装骑士 tiene partes DESPUÉS de las del enemigo (su definitiva y su habilidad 2): necesitará
    otro gancho.
- **`Combate.dano_extra_al_enemigo()`** = 玩家额外伤害(): no falla ni es crítico, sin bonos de daño hecho
  (sí las reducciones), defensa del enemigo salvo daño verdadero, primero su escudo; si a la vida llega
  menos de 1, lo enseña con un decimal. **`Tanque.ganar_escudo()`** = 坦克系加护盾() (la usará 荆棘盾兵).
- **IA de nivel 5**: `golpes_previstos()` (la definitiva si está lista y hay escudo), `contramedida_activa()`
  (le rompe el escudo con su ataque más doloroso antes de la definitiva) y `contramedida_al_revisar()` (con
  la habilidad 2 preparada no le pega: espera o da el golpe más flojo).
- **Escena de prueba**: selector de clase (y `--clase=` para las capturas).
- Lo único del Tanque que el juego no puede alcanzar es el aviso «已经准备好了…» de la habilidad 2: cada
  turno del enemigo la gasta o la cancela. Solo lo prueba `prueba_logica`.
- **Verificación**: `prueba_logica` 22.812 comprobaciones (secciones «Tanque», «Daño extra al enemigo»,
  «IA de nivel 5 contra el Tanque» y combates al azar de las dos clases). Diferencial sin ninguna diferencia
  en 6.000 combates: semilla 1 (1.538 del Tanque y 1.462 del Guerrero; 61.806 acciones, 32.284 turnos del
  enemigo con sondas, 5,1 millones de valores, 1.145 rebalanceados) y semilla 2 (1.507 / 1.493; 61.879
  acciones, 33.117 turnos, 5,2 millones de valores, 1.191 rebalanceados). En las dos salen todos los casos
  del Tanque (cuentas ya divididas entre los tres idiomas): definitiva lanzada (49 / 41 veces), 主动对策
  contra él (63 / 72), 对策检查 cambiando jugadas de todo tipo y aguantando la definitiva hasta que ya no
  espera (3 / 2), daño devuelto con la habilidad 2 y con la pasiva 2, contra el escudo del enemigo, de
  menos de 1 punto y que lo mata (80 / 67).

## Fase 4 — Asesino (刺客) — hecha (2026-11-15)

- **`combate/clases/asesino.gd`**, función por función: 刺客技能1 (特攻: golpe que puede ser crítico; gasta
  刺客_技能1消耗能量 solo si acierta), 刺客技能2 (专注: +暴击伤害 hasta el próximo crítico; mientras está
  puesta se rechaza con su aviso, antes que el de energía; 刺客_技能2消耗能量), 刺客大招 (超攻: golpe que
  puede ser crítico; se puede usar con 刺客_大招消耗能量, sin la energía llena, y solo la gasta si acierta),
  刺客攻击以后 (tras cada golpe que podía ser crítico, acierte o no: el crítico gasta la subida de la
  habilidad 2, quita las capas de la pasiva 1 y pone la pasiva 2; sin crítico, una capa más de la pasiva 1
  hasta 刺客_被动1最多层数), sus ramas de 战斗暴击率, 战斗暴击伤害, 玩家受到伤害减免 (la pasiva 2), 回合结束
  (la pasiva 2 se pierde al acabar el turno del enemigo, sin aviso) y 大招要多少能量, y su parte de
  战斗状态文字. La pasiva pre-avanzada (+20 de crítico) ya estaba en `Jugador`.
- **Gancho nuevo de `ClaseJugador`**: `tras_decidir_critico(combate, fue_critico)` = 暴击判定以后(). Lo
  llama `Combate.atacar_enemigo()` al final de todo golpe con `puede_criticar` o `critico_seguro`, también
  si falla, después de los mensajes del daño. Lo usará también 虎杖悠仁. (Al portar 狂战士: su
  狂战士攻击了一次() va justo antes.)
- **El 突破 del Asesino, en `Jugador`** (dura toda la partida; se guardará con ella): `asesino_criticos_seguidos`
  (刺客连续暴击) y `asesino_evolucion` (刺客突破), con `comprobar_evolucion_asesino()` (检查刺客突破): lo
  primero que cumpla en la partida, un crítico de combate de 刺客突破_暴击率 o más → 虎杖悠仁, o
  刺客突破_连续暴击 críticos seguidos → 拳脚武师. No avisa y, una vez apuntado, no cambia. Se comprueba tras
  cada golpe (con el crítico de combate) y en `actualizar_stats_finales()` (con `prob_critico`, que hoy es lo
  mismo: solo se llama fuera de combate o tras 清空战斗状态; ver la nota de las pociones en «Pendiente»).
  La cuenta de críticos sigue de un combate al siguiente. El 转职 que lo lee no está portado.
- **IA de nivel 5**: `golpes_previstos()` (además del básico, la habilidad 1 si hay energía para ella y la
  definitiva si está disponible, las dos con crítico medio) y `contramedida_al_revisar()` (con la pasiva 2
  puesta se guarda los golpes pesados, 是重的招: espera o da el golpe normal; frase `FRASE_RITMO_ROTO`). Sin
  主动对策, como el original. El nivel 4 ya veía la definitiva disponible con 80 de energía (por
  `definitiva_disponible()`).
- **Escena de prueba**: el Asesino en el selector de clase (`--clase=2`).
- **Diferencial**: lo de siempre (repartos de acciones, energías, rebalanceo de los 刺客_X, de
  准进阶被动_暴击率提升 y de los 刺客突破_X, su estado más el crítico de combate y el 突破) y dos cosas
  propias del Asesino:
  - crítico extra, como el de los amuletos (额外暴击率加成), en parte de sus escenarios (`CRITICO_EXTRA_POR_CLASE`);
  - un perfil «a por la pasiva 2» (`PARTE_ASESINO_PASIVA_2`): 60 de crítico extra, la pasiva 2, IA de nivel
    5, el enemigo con la energía llena, el 魔王, vida extra y las habilidades a nivel 0 (menos la pasiva 2).
    Sin él, el 对策检查 contra el Asesino casi no salía: la pasiva 2 solo dura el turno siguiente del
    enemigo y, con mucho crítico, el enemigo se ve amenazado de muerte y se salva (y entonces no revisa nada).
- **Verificación**: `prueba_logica` 23.806 comprobaciones (secciones «Asesino», «Asesino: 突破», «IA de
  nivel 5 contra el Asesino» y combates al azar de las tres clases). Diferencial sin ninguna diferencia en
  6.000 combates: semilla 1 (995 del Asesino, 974 del Tanque y 1.031 del Guerrero; 51.803 acciones, 27.236
  turnos del enemigo con sondas, 4,7 millones de valores, 1.145 rebalanceados) y semilla 2 (975 / 990 /
  1.035; 51.619 acciones, 27.036 turnos, 4,7 millones de valores, 1.191 rebalanceados). En las dos salen
  todos los casos del Asesino (cuentas ya divididas entre los tres idiomas): cada golpe acertando con y sin
  crítico y fallando, cada rechazo (sin energía; la habilidad 2 también por estar ya subida), cada rama de
  刺客攻击以后, la pasiva 2 que reduce un golpe (1.132 / 1.023) y la que se pierde, 对策检查 cambiando
  jugadas de todo tipo (324 / 294) y aguantando la definitiva hasta que ya no espera (9 / 5), y el 突破
  apuntado de las tres maneras: 拳脚武师 tras un golpe (124 / 98), 虎杖悠仁 al recalcular los stats
  (121 / 148) y 虎杖悠仁 tras un golpe (11 / 4).
- **Visto al probar la escena** (no es de esta fase): descripciones_habilidades.json dice que el básico da 25
  de energía en las cuatro clases base; en el juego son 25 el Guerrero y el Mercader, 15 el Tanque y 20 el
  Asesino (普攻获得能量). Se arreglará solo al generar las descripciones con los números actuales
  (更新行动详情). **Arreglado en el JSON el 2026-11-16** (ver «Cambios del usuario»).

## Fase 5 — Escudero de Espinas (荆棘盾兵) — hecha (2026-11-16)

La primera clase avanzada. El usuario (sabiendo ya lo del combate ATB) dejó decidir qué hacer
primero: se siguió con el 荆棘盾兵 (el ATB no está decidido), empezando por lo que vale igual en los
dos sistemas (el 转职) y anotando lo que depende de los turnos (sección siguiente).

- **El 转职, en `Jugador`**: `evolucionar(clase)` = 转职(新职业, 显示 = False) entero, con sus tres ramas
  (% de vida, ataque y defensa base para 狂战士 / 重装骑士 / 荆棘盾兵 / 前线装甲 —转职数值改动()—; stats
  fijos para 虎杖悠仁 y 拳脚武师, que además se queda sin energía), la energía del básico de
  进阶职业_普攻获得能量 y la vida actual subiendo o bajando lo mismo que la máxima (mínimo 1).
  `clase_original()` = 进阶职业的原职业. `crear(clase)` acepta una avanzada: crea la original y la
  evoluciona, como la orden `class` de la consola (控制台_转职; tampoco desbloquea la pre-avanzada). La
  pre-avanzada de la clase original deja de sumar tras el 转职 salvo con 转职后保留准进阶加成 (ya lo hacía
  `_es_del_linaje()`). Sin portar: lo del entrenamiento que lleva al 转职 (找突破, 能转职, 满级再升级: las
  condiciones secretas y el cobro) y los mensajes de 显示 = True (solo la consola).
- **`combate/clases/escudero_de_espinas.gd`** (`EscuderoDeEspinas extends ClaseJugador`, no del Tanque),
  función por función: 荆棘盾兵技能1 (`Tanque.ganar_escudo()` con sus números; el escudo sale de la defensa
  de combate, así que su tope sube con la habilidad 2), 荆棘盾兵技能2 (capas de defensa, la cuenta de
  turnos vuelve a empezar al usarla; nunca se rechaza), 荆棘盾兵大招 (escudo × % + defensa × %; solo si
  acierta gasta la energía y el escudo, que entonces estalla; se puede lanzar sin escudo),
  荆棘盾兵护盾被打没 / 荆棘盾兵破盾伤害 (el estallido), su rama de 坦克系受伤以后 en `al_recibir_dano()`
  (en orden: estallido si el golpe rompió el escudo, pasiva 2 con daño verdadero, pasiva 1 con su
  enfriamiento —no salta ni se enfría si no hay escudo que dar—, contraataque de la pasiva avanzada, sin
  enfriamiento), sus ramas de 计算防御力, 回合结束 y 战斗状态文字. No hizo falta ningún gancho nuevo.
- **IA de nivel 5**: `golpes_previstos()` (la definitiva disponible, más el estallido si hay escudo) y
  `contramedida_al_revisar()` (si lo pensado hace saltar las espinas y un ataque que no las hace saltar
  hace más de media que lo pensado menos lo que cuestan, cambia; frase `FRASE_ESPINAS`). Las tres
  funciones del original que solo sirven contra él son públicas en la clase: `coste_de_espinas()`
  (荆棘反击代价), `provoca_espinas()` (会被荆棘反击) y `ataque_sin_espinas()` (不会被荆棘反击的最痛攻击). Sin
  主动对策, como el original.
- **Escena de prueba**: el 荆棘盾兵 en el selector (`--clase=3`); en las avanzadas, la línea de la
  pasiva avanzada sale siempre.
- **Diferencial**: el 荆棘盾兵 en `CLASES` y en `AVANZADAS`: `preparar()` crea al Tanque y llama a
  转职(…, False) con la vida a medias en parte de los escenarios (`VIDA_AL_EVOLUCIONAR`); en Godot,
  `Jugador.evolucionar()`. Siempre con la pre-avanzada desbloqueada (sin ella no hay 转职) y, en el 25 %,
  con 转职后保留准进阶加成 encendido (`INTERRUPTORES`). Sus números (荆棘盾兵_X, también los del 转职) en
  `REBALANCEO_CLASES`; sus repartos de acciones y energías; su estado (`capas_escudero`,
  `turnos_escudero`, `enfriamiento_escudero`); en `generado`, la clase, la vida máxima y la energía del
  básico (comprueban el 转职); sondas propias («espinas»: 荆棘反击代价 y 会被荆棘反击 de cada habilidad,
  不会被荆棘反击的最痛攻击 y 荆棘盾兵破盾伤害); y sus casos en `contar_escudero()` y en `al_revisar()`.
- **Verificación**: `prueba_logica` 25.161 comprobaciones (secciones «Jugador: 转职» —las tres ramas, la
  vida mínima de 1, los extras, los niveles y la pre-avanzada—, «荆棘盾兵», «IA de nivel 5 contra el
  荆棘盾兵» y combates al azar de las cuatro clases). Diferencial sin ninguna diferencia en 6.000
  combates: semilla 1 (749 del 荆棘盾兵, 762 del Asesino, 735 del Tanque y 754 del Guerrero; 57.173
  acciones, 33.995 turnos del enemigo con sondas, 5,8 millones de valores, 1.254 rebalanceados) y
  semilla 2 (713 / 752 / 801 / 734; 55.004 acciones, 32.463 turnos, 5,5 millones de valores, 1.302
  rebalanceados). En las dos salen todos los casos del 荆棘盾兵 (cuentas ya divididas entre los tres
  idiomas): habilidad 1 (gana escudo, sin energía, escudo lleno), habilidad 2 (primera capa, otra, en el
  tope), definitiva (sin energía, falla con y sin escudo, acierta sin escudo, con escudo y estallido
  —14 / 14—, con escudo matándolo con el golpe —15 / 13—), escudo roto que estalla, pasiva 2, pasiva 1
  (salta —258 / 196, recortada por el tope 19 / 4—, enfriándose, a nivel 0, con el escudo por encima del
  tope —2 / 1—), contraataque (622 / 566), daño verdadero contra su escudo, de menos de 1 punto y que
  lo mata, y 对策检查 cambiando jugadas (29 / 30), quedándose porque compensa (44 / 44) o porque no hay
  ataque sin espinas (96 / 79) y aguantando la definitiva hasta que ya no espera (1 / 1).
- Con cuatro clases, al Tanque le tocan la mitad de escenarios que en la fase 3: su caso «对策检查 ya
  aguantó bastante» ya solo sale en la semilla 2 (2 veces). Los demás casos de las otras clases siguen
  saliendo en las dos.
- **Visto al probar** (no es de esta fase): descripciones_habilidades.json dice que el básico del
  荆棘盾兵 da 25 de energía; el juego da 15 (进阶职业_普攻获得能量). Mismo arreglo pendiente que el de
  las clases base (更新行动详情).

## Cambio de rumbo (2026-11-20): combate ATB

El usuario mandó un PDF de diseño (copia en `docs/diseno/`) con «新玩法：ATB（应该）»: combate en tiempo real
sobre una rejilla de 8×6, equipo de hasta 4 personajes con líder, odio, velocidad, campamento con banco y
almacén, logros nuevos. Está pasado a `DISENO_ATB.md`, `DISENO_MOCHILA.md`, `DISENO_CAMPAMENTO.md` y
`DISENO_PROGRESION.md`, cada uno con sus dudas abiertas. Las historias de los personajes y el casino nuevo
son DLC: no se hacen.

Decisión (el usuario dejó decidir las tareas y la forma de trabajar; el ATB lo confirmó el mismo día:
«ahora haremos ATB»):

- **Se para el port 1:1 por turnos.** Las 4 clases portadas se quedan; las 6 que faltan ya no se portan por
  turnos (luego habría que rehacer todo lo de turnos): se harán directamente en ATB.
- **Lo que se queda, ya verificado**: `nucleo/` (Datos, Idioma, Azar, Formulas), `Jugador` (stats, niveles,
  转职), `Enemigo` (generación), `HabilidadesEnemigo` (números y efectos), lo de cada golpe de las 4 clases y
  los textos. A `Jugador` y `Enemigo` se les añaden velocidad, movimiento, alcance y odio.
- **Lo que se sustituye**: la máquina de turnos de `Combate` (pasa a un combate por tiempo, con una función
  `avanzar(dt)` de paso fijo y azar con semilla, para poder probarlo sin pantalla), las cuentas atrás en
  turnos de 回合结束 y de las clases (pasan a segundos, sección siguiente) y, según la duda A1 de
  `DISENO_ATB.md`, la IA.
- **Pruebas**: `prueba_logica` sigue y crece; los ejemplos con números del PDF (enfriamiento 5,556 s, odio
  520 → 505, `10 × x^1.1`…) entran como comprobaciones. La diferencial contra eljuego.py se queda para lo
  compartido (generación, fórmulas, golpes de las clases): pasarla al tocar código compartido. El ATB no se
  puede comparar con el original, que es por turnos.
- Los cambios de personajes del PDF (stats nuevos, pasivas avanzadas) son «cambios del usuario» y se anotan
  en su sección al aplicarlos.

## Lo que depende de los turnos (pasa a tiempo con el ATB)

Lo demás (números, fórmulas, escudos, lo que pasa en cada golpe) no depende de que haya turnos.

**Ya en segundos** en descripciones_habilidades.json (lo cambió el usuario): escudo del Tanque 15 s y su
habilidad 2 «10秒内»; pasiva 2 del Asesino 5 s; (el escudo de 10 s del 商人 viejo ya no existe: 2026-12-05); habilidad 1 del 狂战士 15 s; 重装骑士:
escudo 15 s, habilidad 2 5 s, definitiva 15 s, pasiva 1 20 s; 荆棘盾兵: escudo 15 s, habilidad 2 15 s,
pasiva 1 con enfriamiento de 20 s; 虎杖悠仁: pasiva 2 cada 5 s y definitiva con 2 s para pulsar; 拳脚武师: combo con 2 s
para pulsar (2026-12-04).
**Regla del usuario** (comentario de descripciones_habilidades.json, 前线装甲): «等冷却好了就算一回合» — para
el 前线装甲, un turno es hasta que se le acaba el enfriamiento; su definitiva no entra en enfriamiento, deja
elegir la habilidad 1 o 2 y después sí. Lo mismo para el 拳脚武师: «不结束回合» = sigue sin enfriamiento.
**Regla general del usuario (2026-11-20)**: N turnos del original = 5·N segundos («2 rondas, 10 s; 3
rondas, 15 s»). Así: 变硬 se enfría 15 s (敌人_变硬冷却回合 3), 嗜血 dura 15 s (敌人_嗜血持续回合 3), las
pociones duran 15 s (药水持续回合 3) y las de tipo 持续, 5 s más (持续型多几回合 1). Excepción: el 剧情杀 llega a
los **30 s**. Aguantar la definitiva (敌人智能_最多忍几回合 2) no pasa a segundos: va con la IA nueva.
«切换形态后的下一个回合» de la pasiva 1 del 重装骑士 (respuesta del 2026-12-01): sus 20 s empiezan al cambiar de forma.

Lo que estaba anotado por clase:
- **Combate y enemigo** — **hecho en la fase 7**: el bucle 战斗事件 pasa a `CombateATB`; las cuentas atrás de
  变硬 y 嗜血, a segundos (`Enemigo.segundos_*`); la IA decide una vez por acción del enemigo (敌人_忍住大招
  cuenta esas decisiones hasta la IA nueva).
- **前线装甲** — **hecho en la fase 10**, directamente en tiempo real (sección «Fase 10, 前线装甲 — hecho»).
- **狂战士** — **hecho en la fase 10**, directamente en tiempo real (sección «Fase 10, 狂战士 — hecho»): su habilidad 1 dura
  15 s con los ataques que quepan (en eljuego.py, los 2 ataques siguientes: no hace falta 狂战士攻击了一次()).
- **商人** — **hecho en la fase 10**, directamente en tiempo real (sección «Fase 10, 商人 — hecho»): es el nuevo del usuario (otra clase
  que la de eljuego.py); su aturdimiento, el 进阶被动 (cada 3 s de juego) y revivir (3 s de juego) cuentan segundos de juego.
- **拳脚武师** — **hecho en la fase 10**, directamente en tiempo real (sección «Fase 10, 拳脚武师 — hecho»): «不结束回合» = sigue
  listo, sin enfriamiento, con el tiempo a ¼; 2 s de juego en total desde el primer crítico para seguir el combo y, si se acaban,
  remata solo; «结束回合» = empieza el enfriamiento y el combo vuelve a 0. Su efecto de líder dura 5 s por enemigo.
- **虎杖悠仁 (gagagugu)** — **hecho en la fase 10**, directamente en tiempo real (sección «Fase 10, 虎杖悠仁 (gagagugu) —
  hecho»): su pasiva 2 cura cada 5 s de juego; su definitiva da 2 s de juego en total para pulsar, con el tiempo a ¼.
- **重装骑士** — **hecho en la fase 10**, directamente en tiempo real (sección «Fase 10, 重装骑士 — hecho»): 转守为攻 vale 5 s
  (en eljuego.py, el turno siguiente del enemigo), 不倒城墙 15 s (3 turnos del enemigo) y 专一 20 s desde el cambio de forma
  (el turno del cambio y el siguiente); su escudo dura 15 s.
- **Tanque**, **Asesino** y **荆棘盾兵** — **hechos en la fase 9** (sección «Fase 9 — … — hecha»): la habilidad 2
  del Tanque vale 10 s; la pasiva 2 del Asesino, 5 s en el enemigo del crítico; la habilidad 2 del 荆棘盾兵, 15 s,
  y su pasiva 1 se enfría 20 s; los escudos de los dos duran 15 s; la revisión de la IA de nivel 5 va en cada
  decisión, justo antes de cada acción del enemigo.

## Cambios del usuario respecto a eljuego.py

eljuego.py está **congelado** desde el 2026-11-15 (decisión del usuario: «ya no se tocará más, solo se
verá»): es la referencia y no se modifica. Las reglas que el usuario cambie existen solo en el port.
`comparar.py` las aplica al original en memoria (`aplicar_cambios_del_usuario()`), así que la diferencial
compara el port con «eljuego.py + estos cambios». Cada cambio de reglas nuevo se añade aquí y allí, y se
queda para siempre.

- **2026-11-15 — Guerrero: la habilidad 2 (自信一击) necesita al menos una capa de【增益】.** Sin capas no se
  usa ni gasta el turno (`Guerrero._golpe_de_confianza()`), y la IA de nivel 5 no la cuenta entre sus
  golpes posibles (rama 战士 de 玩家最强一击 → `Guerrero.golpes_previstos()`; decisión del usuario:
  «不要算没有增益时的技能2»). Se rechaza sin ningún mensaje y no se añaden textos (decisión del usuario:
  «不用改文本» / «no lo conectes»); igual en el parche de `comparar.py`.
  - Verificado: `prueba_logica` 22.750 comprobaciones; diferencial con los dos cambios aplicados al
    original, sin ninguna diferencia en 6.000 combates: semilla 1 (1.462 del Guerrero; 63.526 acciones,
    32.644 turnos del enemigo, 5,2 millones de valores) y semilla 2 (1.493 del Guerrero; 63.867 acciones,
    33.557 turnos, 5,3 millones de valores). Sin aplicar la regla al original salen diferencias: la
    diferencial la detecta.
- **2026-11-16 — 虎杖悠仁: números nuevos, los de descripciones_habilidades.json** (decisión del usuario:
  «sigue el descripciones_habilidades.json, cambia datos_juego.json»; el básico da 10). Editado a mano
  `datos/datos_juego.json` (excepción a «no se editan a mano», pedida por el usuario):
  进阶职业_普攻获得能量[虎杖] 5 → 10, 虎杖悠仁_基础暴击率 1 → 10, 暴击率倍率 2.5 → 1.25, 暴击率上限
  75 → 95, 暴击伤害上限 300 → 400, 暴击能量 5 → 10, 新战斗暴击率倍率 0.75 → 0.8, y una clave nueva
  **虎杖悠仁_暴击率最低 = 1** (en el original el mínimo al empezar combate era el propio 基础暴击率; la
  descripción nueva separa «empieza en 10» y «mínimo 1»). Parche en `aplicar_cambios_del_usuario()` (los
  globales); al portar la clase hay que parchear también dónde el original usa 基础暴击率 como mínimo.
  **Tabla de niveles** (también pedido por el usuario): 等级表_虎杖悠仁 y 技能等级0-5_虎杖悠仁 pasan a la
  versión nueva, misma posición por habilidad [básico % ataque, habilidad 1 % ataque, habilidad 2 coste de
  energía, definitiva % ataque por golpe, pasiva 1 % daño verdadero, pasiva 2 % vida máx. cada 5 s]:
  nivel 0 [50, 50, 20, 37.5, 0, 0] … nivel 5 [100, 100, 10, 75, 10, 2.5] (antes: [50, 50, 10, 25, 0, 0] …
  con otro significado: esquiva, energía ganada, esquiva tras la definitiva). Las cifras fijas de la
  descripción nueva (20 % de vida del enemigo en básico y habilidad 1, definitiva de hasta 5 golpes a 20
  de energía cada uno, 2 s para pulsar, curación cada 5 s) no tenían clave en datos_juego.json: **desde el
  2026-12-02 están en la sección 技能 de datos_atb.json** (fila 虎杖悠仁). El 虎杖 nuevo es otra clase distinta
  de la del original, así que no se puede comparar con la diferencial; la tabla no se parchea en `comparar.py`.
  - Verificado: `prueba_logica` 25.161 comprobaciones (actualizada la de 转职 a 虎杖: crítico 10, básico
    10); diferencial semilla 1, 600 escenarios, sin diferencias.
- **2026-11-16 — descripciones_habilidades.json corregido** (a petición del usuario, tras una revisión):
  energía del básico en niveles 1-5 (刺客/狂战士/重装骑士/前线装甲 20, 荆棘盾兵 15; ponía 25), duración
  «3秒» → «15秒» en niveles 1-5 (狂战士 1, 重装骑士 3, 荆棘盾兵 2), 刷星 → 刷新, traducción de 前线装甲 6,
  fuera la nota «看 更新最终数值()», fuera «转职的时候:» (荆棘盾兵 6, 前线装甲 6), y frases partidas o
  aclaradas (坦克 5, 荆棘盾兵 1/5, 重装骑士 4, 虎杖 3, 拳脚武师 1/2/6 con «姿势/postura/stance»).

- **2026-11-22 — 前线装甲 en tiempo real** (respuestas del usuario, `DISENO_ATB.md`, «前线装甲 en tiempo real (fase 10)»;
  solo existe en el combate en tiempo real, así que no se parchea nada en `comparar.py`):
  - stats fijos al hacer el 转职 (S1): 100 / 45 / 100 (en eljuego.py, los % de 转职数值改动); sección 转职固定数值 de
    datos_atb.json. Solo el 前线装甲: el 荆棘盾兵 y los demás, cuando toque cada uno;
  - pasiva avanzada del PDF (S3): por encima de 150, cada 15 → +1 % (en eljuego.py, 200 / 10). **descripciones_habilidades.json
    corregido** en los tres idiomas (la frase de la pasiva avanzada, en los 6 niveles);
  - escudo de 15 s; el de la definitiva sustituye al que tuviera (en eljuego.py se suma);
  - las reglas del tiempo real: el golpe de la habilidad 1 se suelta eligiendo enemigo al acabar el enfriamiento
    (moverse lo pierde); con cargas no se mueve; la definitiva sin enfriamiento y con 7 s para la 1 o la 2.

- **2026-11-23 — 狂战士 en tiempo real** (respuestas del usuario, `DISENO_ATB.md`, «狂战士 en tiempo real (fase 10)»; solo
  existe en el combate en tiempo real, así que no se parchea nada en `comparar.py`):
  - stats fijos al hacer el 转职 (S1): 200 / 50 / 30 (en eljuego.py, los % de 转职数值改动: 200 / 75 / 22,5); sección
    转职固定数值 de datos_atb.json;
  - pasiva avanzada del PDF: por cada 10 completos de vida perdida, +1 de ataque **y +1 de velocidad** (en eljuego.py,
    solo ataque). **descripciones_habilidades.json corregido** en los tres idiomas (la frase de la pasiva avanzada, en
    los 6 niveles);
  - habilidad 1 de 15 s con todos los ataques que quepan (en eljuego.py, los 2 ataques siguientes); usarla otra vez
    recalcula el bono y vuelve a empezar los 15 s;
  - la velocidad que cambia en pleno combate cambia al momento el enfriamiento que corre;
  - efecto de líder: cada compañero en pie por separado, en veintenas completas;
  - el aviso del robo de vida («>> 吸血恢复了…») no sale nunca en la interfaz del jugador: solo por la señal de depuración.

- **2026-12-01 — 重装骑士 en tiempo real** (respuestas del usuario, `DISENO_ATB.md`, «重装骑士 en tiempo real (fase 10)»; solo
  existe en el combate en tiempo real, así que no se parchea nada en `comparar.py`):
  - stats fijos al hacer el 转职 (S1): 80 / 100 / 100 (en eljuego.py, los % de 转职数值改动: 75 / 78 / 58,5 desde el 战士);
    sección 转职固定数值 de datos_atb.json;
  - las formas: defensa de 防御形态 **+75 %** (el PDF, S3; en eljuego.py, +50 %) y ataque de 攻击形态 **+75 %** (cambio del
    usuario; en eljuego.py y en el PDF, +50 %); velocidad −20 % / +20 % y odio base +20 % / −20 % (el PDF; en eljuego.py
    no hay). **descripciones_habilidades.json corregido** en los tres idiomas (la frase de la pasiva avanzada, en los 6
    niveles). Los % van, como en eljuego.py, sobre todo el ataque o la defensa (base + extras);
  - escudo de 15 s (cambiar de forma no lo quita); 转守为攻 de 5 s; 不倒城墙 de 15 s; 专一 de 20 s desde el cambio de forma;
  - efecto de líder: +15 % de daño hecho (防御形态) o −15 % de daño recibido (攻击形态) a los compañeros en pie, sumados a
    sus bonos y reducciones, en el acto al cambiar de forma;
  - la IA de nivel 5 no sabe nada de él (se hará con la IA nueva, fase 11): en 攻击形态 no cuenta sus habilidades ni le
    aplica las contramedidas del original.

- **2026-12-02 — 虎杖悠仁 en tiempo real, «gagagugu»** (respuestas del usuario, `DISENO_ATB.md`, «虎杖悠仁 (gagagugu) en tiempo
  real (fase 10)»; solo existe en el combate en tiempo real):
  - vida 125 al hacer el 转职 (S2, el PDF; en datos_juego.json, 100): fila de 转职固定数值 de datos_atb.json, 125 / 50 / 50;
  - se llama **gagagugu** en los tres idiomas, en todo lo que ve el jugador (P8): sección 名字 de datos_atb.json; en
    `comparar.py`, `aplicar_cambios_del_usuario()` cambia igual las filas de 名字翻译表 y 中文显示名字表 del original (hoy
    ningún texto comparado lo nombra);
  - la clase es la de la descripción nueva (otra que la de eljuego.py; ver el cambio del 2026-11-16): todos sus golpes
    pueden ser críticos (G1), la definitiva se puede usar con 20 o más (G10); **descripciones_habilidades.json corregido** en
    los tres idiomas y los 6 niveles («普攻的暴击率从10开始» → «暴击率从10开始», «能量>20» → «能量≥20»);
  - el combate nuevo baja el crítico ya en el primero tras el 转职 (10 → 8: G7; en eljuego.py no se notaba);
  - su pasiva 2 cura cada 5 s sin condiciones (G6; en eljuego.py, solo si no le habían dado ese turno);
  - los avisos que solo dicen números (curaciones y crítico) van solo a depuración (G8).

- **2026-12-04 — 拳脚武师 en tiempo real** (respuestas del usuario, `DISENO_ATB.md`, «拳脚武师 en tiempo real (fase 10)»; solo
  existe en el combate en tiempo real, así que no se parchea nada en `comparar.py`):
  - stats: los de eljuego.py, que ya eran fijos (70 / 30 / 65, crítico 20, daño crítico 150; sin energía): nada nuevo;
  - «不结束回合» = sigue listo, sin enfriamiento, con el tiempo a ¼; 2 s de juego en total desde el primer crítico para seguir;
    si se acaban, **sale solo el 拳脚并用** (al último enemigo al que pegó o, si ya no está, al más cercano a su alcance; sin
    nadie, el combo se pierde); en mitad del combo, cualquier enemigo a su alcance, y no se mueve (en eljuego.py solo había un
    enemigo y no hay tiempo). **descripciones_habilidades.json corregido** en los tres idiomas y los 6 niveles (la frase de la
    pasiva avanzada gana los 2 s y el remate automático);
  - efecto de líder: cada golpe del equipo que acierta, él incluido, pone una capa de −10 % de defensa en ese enemigo (hasta
    3; 5 s que vuelven a empezar con cada golpe); si cae el líder, las capas que hay siguen hasta acabarse.

- **2026-12-05 — 商人 nuevo** (mensaje del usuario y respuestas, `DISENO_ATB.md`, «商人 nuevo…» y «商人 en tiempo real (fase 10)»; solo
  existe en el combate en tiempo real y no está en la diferencial):
  - sustituye al de eljuego.py, como el gagagugu: sus habilidades viejas (pagar con oro, oro temporal, escudo de 10 s, pociones y
    amuletos de más en la tienda, devolver oro), su 准进阶 (oro +25 %) y su 进阶 (oro +25 %, suerte +7, calidades bajas ÷2)
    desaparecen; quedan sus stats de `商人()`, con **15 de energía por básico** (no 25: `初始数值改动` de datos_atb.json). Habilidades
    nuevas (nombres N13: 人身保险, 砸钱, 悬赏令, 快速理赔, 赏金猎人), con su tabla de niveles en `技能等级` de datos_atb.json
    (datos_juego.json no se toca); **descripciones_habilidades.json, su fila entera nueva** en los tres idiomas y los 6 niveles;
  - **su 进阶被动** (+5 de energía cada 3 s) **se compra una vez y ya es el 进阶; no hay 准进阶** (cómo y por cuánto, fase 13);
  - **aturdir**: varios no se suman, se queda el más largo (también para el 石拳 de la fase 11, en vez de su H38);
  - su efecto de líder: **solo cuentan las caídas de antes** (la primera, 50 G).
- **2026-12-05 — la suerte y el oro extra solo cuentan los del líder** (regla general del usuario: en eljuego.py había un solo
  personaje). Hoy solo lo usa el combate (el oro del 悬赏: `CombateATB.oro_extra_del_equipo()`); lo demás, en las fases 12–13 (ver
  «Plan»).

- **2026-11-29 — daño verdadero: también se salta el escudo** (respuesta del usuario a las dudas H27 y R5 de
  `ENEMIGOS.md`: «daño verdadero ignora defensa y escudo», en los dos bandos; las reducciones de daño sí le valen, R6). En
  eljuego.py, y en el port de ahora, el escudo lo para (`Combate.dano_extra_al_enemigo()`: «primero su escudo»; p. ej.,
  la pasiva 2 del 荆棘盾兵 contra el escudo del enemigo). **Sin programar**: se hará con las habilidades enemigas, y
  entonces habrá que cambiar las pruebas del daño verdadero contra el escudo y añadir el parche en
  `aplicar_cambios_del_usuario()` de `comparar.py`.

## Diseño nuevo anotado, sin implementar

Origen de casi todo: `docs/diseno/2026-11-20_角色故事和更多内容.pdf` (copia del PDF del usuario). La versión del
2026-11-27 (misma carpeta) es la misma más las pp. 14–17: gagagugu (nombre nuevo del 虎杖悠仁) y los logros 1001–1010
que desbloquean los efectos de líder (`DISENO_PROGRESION.md`), y las habilidades de 14 enemigos (`ENEMIGOS.md`). Su
2.ª versión (`2026-11-27b_角色故事和更多内容.pdf`, 18 pp.), que es la que vale, trae además los tres 魔将 que faltaban del
capítulo 2 (pp. 16–18) y cambia dos filas (断角 y 鸦羽).

- `docs/DISENO_ATB.md` (2026-11-20): combate ATB (rejilla, velocidad, movimiento, alcance), odio, cambios
  de los personajes, efectos de líder, fórmula de stats, IA nueva y etiquetas de enemigo. Hay un
  prototipo desechable de la idea del 2026-11-15 en `prototipos/atb/` (proyecto Godot aparte; este
  proyecto no lo ve por `prototipos/.gdignore`; usa posiciones continuas, el diseño nuevo usa casillas).
- `docs/DISENO_MOCHILA.md` (2026-11-14, ampliado el 2026-11-20): mochila de casillas, casillas de amuleto y
  joyería (sustituye a los amuletos del original; solo existe la joya con amuleto). No portar `护符槽` ni
  `最大持有护符的数量`. Recoge también los problemas de ese texto que ya se resolvieron el 2026-11-14.
- `docs/DISENO_CAMPAMENTO.md` (2026-11-20): la tienda pasa a ser el campamento, con banco, almacén, venta y
  ampliar la mochila.
- `docs/DISENO_PROGRESION.md` (2026-11-20): flujo de la partida, modo equipo, nombres de los personajes,
  logros nuevos y DLC (vacío a propósito).
- `docs/ENEMIGOS.md` (2026-11-20): los 66 enemigos del original por capítulo y piso, con una columna vacía
  para las habilidades propias que el usuario va a pensar para cada uno. Hasta entonces, las 13 de ahora.
  2026-11-27: la primera tanda (14 enemigos de los capítulos 1 y 2, 54 habilidades, un tipo por enemigo) está en su
  sección «Habilidades propias», con las dudas H1–H24. 2026-11-29: los tres 魔将 que faltaban del capítulo 2 (14
  habilidades más), con las dudas H25–H40 y R5–R7: ya están los 17 enemigos de los capítulos 1 y 2, sin dudas abiertas;
  faltan los 48 de los capítulos 3–9.

## Plan (desde el 2026-11-20)

Una fase por conversación (en la 10, una clase por conversación). Antes de programar cada una: propuesta de
estructura y visto bueno del usuario. Cada fase necesita las respuestas a unas dudas de los DISENO_*.md:

| Fase | Qué | Necesita respuesta a |
|---|---|---|
| 6 | El PDF por escrito en los DISENO_*.md — **hecha (2026-11-20)** | — |
| 7 | Núcleo ATB con un solo personaje (战士) contra los enemigos del original: rejilla 8×6, colocación, cuenta atrás, enfriamiento por velocidad, multiplicador del tiempo, moverse, alcance, habilidades, encuentros por piso, victoria y derrota, señales; escena de prueba fea — **hecha (2026-11-21)**: sección «Fase 7 — núcleo ATB — hecha» | — |
| 8 | Equipo y odio: hasta 4 personajes, odio completo, efectos de líder de las clases que haya — **hecha (2026-11-21)**: sección «Fase 8 — equipo y odio — hecha» | T1–T4, E1–E3 |
| 9 | Las 3 clases ya portadas, a tiempo real (Tanque, Asesino, 荆棘盾兵), con las duraciones de descripciones_habilidades.json, y sus efectos de líder — **hecha (2026-11-22)**: sección «Fase 9 — … — hecha» | L1–L3 |
| 10 | Las 6 que faltan, directamente en ATB: 前线装甲 → 狂战士 → 重装骑士 → 虎杖悠仁 → 拳脚武师 → 商人 — **前线装甲 hecho (2026-11-22)**: sección «Fase 10, 前线装甲 — hecho»; **狂战士 hecho (2026-11-27)**: sección «Fase 10, 狂战士 — hecho»; **重装骑士 hecho (2026-12-02)**: sección «Fase 10, 重装骑士 — hecho»; **虎杖悠仁 (gagagugu) hecho (2026-12-02)**: sección «Fase 10, 虎杖悠仁 (gagagugu) — hecho»; **拳脚武师 hecho (2026-12-04)**: sección «Fase 10, 拳脚武师 — hecho»; **商人 hecho (2026-12-05)**: sección «Fase 10, 商人 — hecho». **Fase 10 acabada** | S1–S5 (S1 contestada para el 前线装甲, el 狂战士, el 重装骑士 y el 拳脚武师, que se queda con los de eljuego.py; S2, S3 y S5 contestadas: S5, el tiempo a ¼, también para los combos del 拳脚武师) |
| 11 | IA enemiga nueva (niveles 0–5 y etiquetas) | A1–A3 |
| 12 | Mochila, joyas y pociones | M1–M7 |
| 13 | Recorrido de la partida: salas, campamento (tienda, banco, almacén, venta), talentos, capítulos, rutas y finales, logros nuevos, guardado, flujo de pantallas | B1–B6, W1–W2, V1, X1–X3, P1–P5 |
| 14 | Interfaz definitiva (boceto de la p. 5 del PDF) con los retratos ya hechos | — |

**Habilidades enemigas (2026-11-27)**: el usuario las retomó (las había aparcado el 2026-11-21) con las de 14 enemigos y
dejó elegir entre seguir con el 重装骑士, seguir con las de los demás enemigos (él da las instrucciones) o mejorar los
nombres (sin prisa). Decisión: **primero las de los 52 enemigos que faltan, con sus instrucciones; luego el 重装骑士**.
Motivos: cambian la IA enemiga (sin 吃草, con 6 habilidades en vez de 4 casillas), y la parte de «IA de nivel 5» de cada
clase que se porta se apoya en las habilidades enemigas de ahora; y piden mecanismos nuevos en el combate (invocar,
partirse, juntarse, poseer, revivir, daño a distancia, charcos, marcas, cambiar enfriamientos ajenos) que conviene
diseñar de una vez con la lista entera. Los nombres, al final, con todas ya escritas (para no renombrar dos veces).
Implementarlas irá con la IA nueva (fase 11) o justo antes: se decide cuando estén todas.
El mismo día contestó las dudas H1–H24 (`ENEMIGOS.md`, metidas en las reglas y en cada habilidad): **las 13 de ahora
desaparecerán** (con ellas, las casillas de `Enemigo`, `HabilidadesEnemigo` y la IA de ahora, también la parte de «IA de
nivel 5» de cada clase); la élite usa la lista del normal; curar, solo desde el capítulo 6 (ángeles); el 魔王, con las
listas de 4 jefes del capítulo 1. Él diseña 魔将「毒牙」, 「石拳」 y 最后的魔将「黑焰」; los 48 de los capítulos 3–9 se diseñan en
una conversación nueva, a partir de las características de cada enemigo.

**2026-11-29**: pasados a `ENEMIGOS.md` los tres 魔将 que diseñó el usuario (2.ª versión del PDF, pp. 15–18), con sus 14
habilidades y las dudas H25–H40 y R5–R7, ya contestadas. Lo que más pesa al implementarlas: las áreas y los contagios de
los monstruos dan solo a personajes y no fallan (también 跳一下, 横扫 y 突刺); el daño verdadero se salta defensa y escudo
en los dos bandos (cambio respecto a eljuego.py: ver «Cambios del usuario»); hay un estado nuevo, aturdir (眩晕, 1,5 s:
`DISENO_ATB.md`); y piden efectos con capas y duración (病状, 病入膏肓), marcas que matan al juntarse (火种) y efectos que
estallan al morir (黑死载体). Siguiente: las habilidades de los 48 enemigos de los capítulos 3–9, a partir de las
características que dé el usuario de cada uno (conversación nueva); después, el 重装骑士.

**2026-12-01**: el usuario mandó la 3.ª versión del PDF (`docs/diseno/2026-12-01_角色故事和更多内容.pdf`, 19 pp.) con los 3
normales del capítulo 3 (魔神信徒, 深渊犬 y 影子怪: 9 habilidades nuevas y un tipo nuevo, 魔魂) y las filas de los 4 眷属,
aún vacías. Pasados a `ENEMIGOS.md` con sus dudas H41–H49 y R8–R10, ya contestadas. Lo que más pesa al implementarlas:
**la regla de no curar hasta el capítulo 6 era orientativa** (el 邪恶祝福 del 魔神信徒 ya cura en el 3), y el **影子怪** no
recibe daño (虚体): cuenta como muerto en cuanto se mete en alguien (附身 o 潜入), los que quedan sueltos mueren solos cuando
muere el último de los demás monstruos, y nunca sale solo en un combate. Eso cambia la victoria de `CombateATB` y
`atb/encuentros.gd` (anotado en `DISENO_ATB.md`). Luego pidió **seguir con las clases: siguiente, el 重装骑士**. Los 45
enemigos que faltan llegarán en su PDF, cuando los diseñe, y se meten igual (dudas desde H50 y R11). Implementar las
habilidades enemigas sigue yendo con todas, con la IA nueva (fase 11) o justo antes. Mientras tanto, la «IA de nivel 5»
de cada clase se apoya en la IA de ahora, que se tirará: con el 重装骑士, el usuario decidió **dejar la suya para la fase
11** (sus reglas del original, en «Fase 10, 重装骑士 — hecho»); con las clases que faltan, lo mismo salvo que diga otra cosa.

**2026-12-02**: el usuario mandó por el chat (captura de su documento y texto) los 4 眷属, jefes de los capítulos 3–5, de
tipo 魔魂. Pasados a `ENEMIGOS.md` («Los cuatro 眷属») con las dudas H50–H59, ya contestadas; las habilidades del 惧 y del
恨 las propuso Claude (una por casilla, de las que hay, más 积怨, pasiva nueva) y el usuario las aceptó. Lo que más pesa al
implementarlas: el **怒** posee personajes, que pasan a manejarlos la IA con todas sus habilidades (la IA tendrá que saber
usar las de las 10 clases: fase 11), y **si posee al último personaje que controla el jugador, se pierde** (un equipo de
uno pierde siempre contra él); el **哀** posee monstruos, les suma su ataque y su defensa y muere cuando no queda ningún
otro; el **惧** son cuatro unidades con ¼ de todo que reviven a los 15 s si no caen a la vez; el **恨** se parte al morir
en los cuartos que le quedan, que se juntan a los 15 s. Cambian otra vez la victoria y la derrota de `CombateATB` y los
encuentros (anotado en `DISENO_ATB.md`). Siguiente, sin cambios: **el 虎杖悠仁**; los 41 enemigos que faltan llegarán en
el PDF del usuario (dudas desde H60 y R11).

Para la fase 10, de lo anotado antes (el 前线装甲 y el 狂战士 ya están; para las demás valen además los ganchos que
añadieron: ver «Convenciones», «Ganchos de la fase 10» del uno y del otro —la velocidad que cambia, lo que gana el propio
líder, la curación, la depuración—, y las secciones «Fase 10, … — hecho»): lo que la IA de nivel 5 sabe de cada clase (tabla de la fase 2) solo
sirve si la IA de ahora se queda (duda A1); los ganchos `al_recibir_dano()` y `tras_decidir_critico()` siguen
valiendo; lo que cuenta turnos en `fin_de_turno()` se cuenta en segundos en `avanzar_tiempo()` (fase 9: ver
«Convenciones»), con las duraciones de descripciones_habilidades.json en la sección 技能 de datos_atb.json; un
escudo que dura usa `duracion_escudo()` / `escudo_ganado()` (重装骑士 15 s); un área, `duelos_alrededor()`;
las avanzadas se crean con `Jugador.evolucionar()` mientras no cambie el 转职 (duda S1); las del Asesino salen de
su 突破 (`Jugador.asesino_evolucion`). Efectos de líder que faltan y qué gancho podrían usar (a decidir con cada
clase): 前线装甲 (hecho: `defensa_para_companeros()`); 重装骑士 (hecho: `bono_dano_para_companeros()` y
`reduccion_dano_para_companeros()`, repartidos en el acto al cambiar de forma; sus formas cambian además la velocidad y el
odio: `velocidad_de_la_clase()`, `odio_de_la_clase()`); 狂战士 (hecho: `ataque_del_propio_lider()` y
`velocidad_del_propio_lider()`); 虎杖悠仁 (hecho: `critico_del_propio_lider()` y `dano_critico_del_propio_lider()`, con el
tope de su pasiva en la clase);
拳脚武师 (hecho: las capas de defensa rota en el `Enemigo`, puestas por `tras_golpe_del_equipo()`); 商人 (hecho: revivir pagando de
la bolsa del equipo en 3 s, `CombateATB.revivir()` con sus cuatro ganchos).

**2026-12-05 (regla del usuario): la suerte (幸运) y el oro extra (获得额外金币加成) solo cuentan los del líder**; los de los demás no
valen para nada, y la poción de suerte, la beba quien la beba, le vale al líder. Hecho ya lo que pide el combate (el oro del 悬赏, con
`CombateATB.oro_extra_del_equipo()`: el del líder aunque haya caído; sin líder, solo en las pruebas, el del primero). Para las fases
12–13: la poción de suerte (al líder), las joyas y talentos con suerte u oro extra (solo cuentan en el líder), los sorteos de joyas
y pociones (幸运调整权重() con la suerte del líder), todo 获得金币() (recompensas, eventos, cofres: el oro extra del líder), una sola
bolsa para el equipo (las `monedas` de cada `Jugador` se juntan: con cuánto empieza la partida de un equipo), la pantalla (enseñar
solo los del líder), qué pasa al acabar un combate con los caídos y el precio del 进阶 del 商人 en el 锻炼 (en eljuego.py, 30 G el 准进阶
y luego 50 G el 进阶; ahora es una sola compra).

Sigue pendiente de antes (irá en la fase que toque):
- Del 转职: lo del entrenamiento (锻炼) que lleva a él —找突破, 能转职, 满级再升级 (condiciones secretas, tres
  avisos de «ya al máximo» antes de descubrirlo, 50G) y 解锁职业—, con los eventos de sala.
- De 战斗状态文字(), la parte que no es de clase: los efectos de pociones y la línea «受到的伤害减免已到上限».
- De 战斗事件: derrota de guion (一定输 / 剧情杀), jefes «instantánea» (快照), talentos (打赢以后, 每回合恢复,
  吸血), recompensas. Al portar las pociones: hacen que 更新最终数值() se llame en pleno combate, y entonces
  el 突破 del Asesino se tiene que comprobar con el crítico de combate (capas de la pasiva 1 incluidas), no
  con `prob_critico` (nota en `Jugador.actualizar_stats_finales()`).
- Descripciones de las habilidades del jugador con sus números actuales (更新行动详情).
- Consola de desarrollo (`/iq` y compañía).

## Fase 7 — núcleo ATB: estructura propuesta (2026-11-20)

Enviada al usuario el 2026-11-20; contestó los datos que faltaban sin pedir cambios. Un 战士 contra 1–8
enemigos en la rejilla, en tiempo real, con una escena de prueba fea.

1. `combate/duelo.gd`: lo que resuelve cada golpe entre un personaje y un enemigo (acierto, crítico, defensa,
   escudos, energía, textos), sacado de `Combate`. Los ganchos de `ClaseJugador`, `HabilidadesEnemigo.ejecutar()`
   e `IAEnemigo.decidir()` pasan a recibir el duelo en vez del combate por turnos. El combate por turnos sigue,
   montado sobre el duelo, y la diferencial tiene que seguir dando 0 diferencias: es la prueba de que la
   separación no cambió nada.
2. `atb/campo.gd`: rejilla 8×6, quién ocupa cada casilla, distancia |dx| + |dy| (se llega si distancia × 10 ≤
   alcance), casillas a las que se puede mover (en L, sin atravesar unidades), colocación.
3. `atb/unidad.gd`: un personaje (Jugador + ClaseJugador) o un enemigo en el campo, con su casilla y tamaño
   (1×1; 2×2 para 魔神 y 天神), velocidad, movimiento, alcance y enfriamiento restante.
4. `atb/combate_atb.gd` (RefCounted, sin nodos): colocación (el jugador elige la casilla de cada personaje en la
   columna izquierda), cuenta atrás de 3 s, reloj con multiplicador y paso fijo (`avanzar(dt)`: la misma
   semilla da el mismo combate), enfriamiento = 5 s / (velocidad / 100) tras cada acción y lleno al empezar,
   órdenes (habilidad con o sin objetivo, moverse), efectos que duran segundos (5 s por turno del original;
   剧情杀 a los 30 s), victoria y derrota, y señales para la pantalla.
5. `atb/ia_atb.gd`, mezcla de IA (decisión de Claude, duda A1). Qué hace: la IA de ahora (niveles 1–5) cuando
   se le acaba el enfriamiento. A quién: al único personaje (en la fase 8, por odio). Adónde: si lo elegido es
   un golpe y no llega, se acerca por el camino más corto; si no puede ni moverse ni pegar, espera sin gastar
   el enfriamiento. 敌人_忍住大招 cuenta acciones del propio enemigo hasta la fase 11. Retirarse, kitear, el
   nivel 0 y las etiquetas van en la fase 11.
6. `atb/encuentros.gd`: qué enemigos salen en un combate normal, de élite o de jefe según el piso
   (`DISENO_ATB.md`, «Encuentros»), con los nombres de su capítulo (`ENEMIGOS.md`).
7. `nucleo/registro.gd` (autoload, para mods): las clases y las habilidades de enemigo se dan de alta por
   nombre; nada de listas cerradas en el código.
8. `datos/datos_atb.json`: los números nuevos (10 personajes, enemigos, tiempos, multiplicadores,
   encuentros), cada uno con su referencia. Los 3 JSON del original no se tocan.
9. `pruebas/escena_atb.tscn`: escena fea con la rejilla dibujada (colocar; clic en el personaje para ver sus
   botones; clic en un enemigo o una casilla; selector del multiplicador; registro de mensajes en el idioma
   elegido; `--captura` y `--auto` sin pantalla). Pasa a ser la escena principal.
10. Pruebas: `prueba_logica` con números a mano (5 / 0,9 = 5,556 s; 2 turnos = 10 s; a ×2, la mitad de tiempo
    real; alcance 20 = 12 casillas; movimiento en L y sin atravesar; nadie actúa antes de su primer
    enfriamiento; las tablas de encuentros en los pisos 0, 5 y 10), combates enteros simulados con semilla y la
    diferencial del combate por turnos sin diferencias.

Fuera de la fase 7: equipo y odio (8), las otras clases (9–10), la IA nueva (11), pociones y mochila (12),
salas y capítulos (13), interfaz definitiva (14) y las habilidades propias de cada enemigo (cuando el
usuario las diseñe).

## Fase 7 — núcleo ATB — hecha (2026-11-21)

Los 10 puntos de la estructura, tal cual; cuatro commits (uno por parte, 2026-11-20) más el de la revisión
(2026-11-21).

- **`combate/duelo.gd`** (parte 1): lo de cada golpe salió de `Combate` sin cambiar nada (acierto, crítico,
  defensa, escudos, energía, textos; `usar()` = 玩家普攻/玩家用技能 sin turnos; `decidir_jugada_enemigo()` +
  `ejecutar_jugada_enemigo()` = 敌人回合 partido en dos). El combate por turnos se monta encima (`Combate.duelo`,
  `Combate.Accion` es `Duelo.Accion`). Los ganchos de clase, `HabilidadesEnemigo.ejecutar()`, `IAEnemigo` y
  `TextoEstado` reciben el duelo.
- **`datos/datos_atb.json`** (parte 2): campo, tiempos, las 10 clases (velocidad, movimiento, alcance, odio),
  enemigos, encuentros y 7 textos nuevos, cada número con su referencia. **`nucleo/registro.gd`**: las 4
  clases y las 13 habilidades enemigas dadas de alta por nombre; `HabilidadesEnemigo` ya no tiene listas
  cerradas (cada habilidad dice qué números tiene: 倍率, 消耗能量, 获得能量). **`atb/campo.gd`**,
  **`atb/unidad.gd`**.
- **`atb/combate_atb.gd`**, **`atb/ia_atb.gd`**, **`atb/encuentros.gd`** (parte 3). Lo que se ve en el código y
  aquí no hace falta repetir; las decisiones que no venían escritas:
  - El reloj va en pasos fijos de 0,05 s de juego (`CombateATB.PASO`, técnico, no de balance);
    `avanzar(segundos_reales)` los gasta según el multiplicador. Las órdenes del jugador se cumplen en el
    acto; en cada paso: efectos con duración → enfriamientos (`unidad_lista`) → 剧情杀 si toca → enemigos
    listos, por orden → `reloj_avanzado`.
  - La cuenta atrás de 3 s es en tiempo real: el multiplicador no la acorta (es para mirar el campo).
  - 嗜血 y el enfriamiento de 变硬 cuentan segundos en tiempo real (`Enemigo.segundos_*`, 3 turnos = 15 s
    desde que se usan); por turnos, igual que antes. Sus textos en segundos son nuevos (datos_atb.json).
  - Derrota de guion (一定输, `CombateATB.forzar_derrota()`): el jefe no baja de 1 de vida (con el aviso del
    original tras una acción del personaje) y a los 30 s de batalla lanza el 剧情杀. El personaje puede caer
    antes por golpes normales. Quién la lleva lo decide la sala (fase 13).
  - IA (mezcla, A1): decide lo de siempre al acabar su enfriamiento; si pega y no llega, se acerca por el
    camino más corto (en anchura, vecinas en el orden izquierda, derecha, arriba, abajo) y se para en cuanto
    llega; si no puede ni moverse ni pegar, espera sin gastar el enfriamiento y guarda lo decidido (no
    vuelve a tirar dados). Si no hay camino hasta él, va a la casilla que más le acerque.
  - Distancia de un 2×2: desde su casilla más cercana (la duda C9 sigue abierta). Los golpes no miran si
    hay alguien en medio (C11 sigue abierta; hoy todos pegan a la casilla de al lado).
  - Qué acciones van contra un enemigo: gancho `ClaseJugador.accion_con_objetivo()` (las que pegan: el
    básico y, en el 战士, la habilidad 2; también rellenado para las otras tres clases).
  - Encuentros: cada élite con su propia subida; los nombres, uno al azar por enemigo; el jefe final con
    最终头目智能等级 (5); sin rutas (fase 13), el jefe final de los capítulos 4–6 es el de 章节最终头目, que es
    el de «sin ruta». Los enemigos se colocan al azar, primero los de 2×2.
- **`pruebas/escena_atb.tscn`** (parte 4), la escena principal: rejilla dibujada, colocar, clic en el
  personaje para sus botones, clic en un enemigo (los que están al alcance salen marcados) o en una casilla
  para moverse, multiplicador, registro en el idioma elegido, `--captura` y `--auto`.
- **Revisión** (code-reviewer sobre 4657cc4..c0fe648): nada crítico. Arreglado en el commit «Fase 7: arreglos
  de la revisión», cada cosa con su comprobación en «Tiempo real: lo que encontró la revisión» (vista primero
  en rojo):
  - Un tirón de la ventana (en Windows, al arrastrarla) jugaba de golpe varios segundos de batalla sin poder
    mandar nada: la escena recorta el delta a 0,1 s por fotograma (`acotar_delta()`, técnico) y
    `CombateATB.avanzar()` deja escrito que la interfaz tiene que hacerlo.
  - Un combate abandonado a medias dejaba una conexión en el Jugador (`stats_cambiados` →
    `estado_cambiado.emit`): ahora va a un método, que Godot suelta solo al liberar el combate.
  - Guardas: `anadir_enemigos()` y `forzar_derrota()` solo en la colocación (si no, `push_error`);
    `combate_terminado` sale una sola vez aunque una orden dada al enterarse de una caída acabe el combate.
  - El nombre del 剧情杀 sale de los datos (路线和结局（第四步） / 剧情杀招式名字), no del código.
  - `Combate.definitiva_disponible()` ya no falla antes del primer combate (duelo sin enemigo).
  - Las referencias «函数» de datos_atb.json apuntan a funciones que existen; la escena ya no rehace el
    registro entero en cada fotograma; pruebas nuevas de `Campo.paso_hacia()` con un 2×2 y sin camino.
- **Se queda como está, con su motivo**:
  - Las habilidades por nombre (ver «Convenciones»): decisión del usuario, 2026-11-21.
  - Los recortes que 战斗事件 hace en cada vuelta (precisión y crítico base entre 0 y 100, vida ≤ máxima) no
    se hacen en tiempo real: hoy no cambian nada (las curas ya se recortan en cada habilidad y el crítico de
    combate no se recalcula desde el base). Con pociones y talentos (fases 12–13), sacarlos a una función que
    usen los dos combates.
  - `ordenar()` y `mover_personaje()` emiten `estado_cambiado` también después de `combate_terminado`:
    inofensivo (el estado ya es el final).
  - Cada enfriamiento se redondea hacia arriba al paso de 0,05 s (5,556 → 5,60 s; en el piso 21, 2,759 → 2,80
    s, ~1,5 % más lento). Si se quiere exacto, pasar el sobrante a la acción siguiente.
  - El margen 0,000001 está en tres sitios y `TextoEstado._segundos_que_quedan()` repite
    `CombateATB._segundos_enteros()`: de forma, no de efecto.
  - `_probar_registro` deja dados de alta 测试职业 y 测试技能 en el Registro hasta que acaban las pruebas.
  - Sin juzgar por el revisor: ritmo y balance (en el piso 0 un enemigo tarda 10 s en actuar y unos 50 s en
    cruzar el campo; el piloto al azar gana 20 de 150), que 嗜血 (15 s) dure 1 acción del enemigo en el piso 0
    y unas 5 en el 21 (la regla de 5 s por turno), la IA de niveles 4–5 pensando en turnos (fase 11), C9 y
    C11, las otras clases (fase 9), los datos de mods sin tocar los JSON y el sobrante de la cuenta atrás
    (como mucho un fotograma).
- **Verificación**: `prueba_logica` 25.597 comprobaciones (secciones «Duelo», «Datos del combate en tiempo
  real», «Registro», «Campo», «Unidades», «Tiempo real: …» y «Encuentros por piso», con los números del
  diseño a mano: 5 / 0,9 = 5,556 s; 2 turnos = 10 s; a ×2, la mitad de tiempo real; alcance 20 = 12 casillas;
  movimiento en L sin atravesar; nadie actúa antes de su primer enfriamiento; las tablas de encuentros en los
  pisos 0, 5 y 10; y 150 combates enteros simulados con semilla, más uno repetido a otra velocidad que sale
  igual). Diferencial sin ninguna diferencia tras cada parte que tocó código compartido: semilla 1 × 3.000
  (tras sacar el duelo), semilla 2 × 3.000 (tras el registro), semilla 1 × 3.000 (tras los efectos en
  segundos y el gancho de objetivo) y semilla 3 × 3.000 (tras la revisión: 5.565.353 valores). Tras la
  revisión, además, captura con `--captura` (semilla 7) y un combate de jefe con `--auto` (第三章, piso 9),
  los dos sin errores.
- **Pendiente, para la fase que toque**: en tiempo real solo está preparado el 战士: el `fin_de_turno()` de
  las otras tres clases no se llama (fase 9). La escena no enseña las descripciones de las habilidades
  enemigas (dicen turnos) ni las de las del jugador. Las dudas C4, C9 y C11 siguen abiertas.

## Fase 8 — equipo y odio: estructura propuesta (2026-11-21)

Enviada al usuario el 2026-11-21; la aprobó sin cambios («Sí, adelante»). Con las respuestas a T1–T4, E1–E3 y
las de seguimiento (todas en `DISENO_ATB.md`, «Odio y equipo (fase 8)»). Hasta 4 personajes contra los
enemigos, cada enemigo eligiendo a quién va por odio, y el efecto de líder del 战士. Para probar, varios 战士
(respuesta del usuario).

1. **`datos/datos_atb.json`**, secciones nuevas con su 出处: 嘲讽 (subida 10, exponente 1,1, 7,5 s, −5 por
   casilla, tope ×3, mínimo 50 %; el odio base ya está en 角色), 队伍 (4 como mucho) y 队长效果 (战士: 50 %).
   Un texto nuevo en zh/es/en: la línea de estado del compañero que recibe el efecto de líder.
2. **`atb/odio.gd`** (`Odio`, sin nodos): los golpes seguidos de cada pareja personaje–enemigo con su cuenta de
   7,5 s; `odio = max(min(base + 10·x^1.1, 3·base) − 5·casillas, 50 %·base)`; las probabilidades; el sorteo.
3. **`atb/unidad.gd`**: el odio base del personaje (嘲讽值) y, en los enemigos, a quién van (`objetivo`).
4. **Lo compartido con el combate por turnos** (la diferencial tiene que seguir sin diferencias):
   - `ClaseJugador`: ataque y defensa de combate = lo de la clase + lo que le da el líder (`ataque_de_equipo`,
     `defensa_de_equipo`; por turnos, siempre 0). Así lo ven el daño, la IA y los textos. Ganchos de líder
     nuevos: lo que la clase da a cada compañero si es el líder (por defecto, nada).
   - `Guerrero`: su efecto de líder = 50 % × capas × (ataque y defensa por capa, con las pasivas y los puntos
     de la definitiva).
   - `Duelo`: avisa cuando un golpe del personaje acierta (para el odio); 清空战斗状态 quita también lo del líder.
   - `Jugador`: `efecto_de_lider_desbloqueado` (como la pasiva pre-avanzada; nada lo desbloquea aún).
5. **`atb/combate_atb.gd`**: hasta 4 personajes (ni un 5.º ni el mismo dos veces; uno por linaje se mira al
   elegir equipo, fase 13), todos colocados en la columna izquierda; `elegir_lider()`; el odio corre con el
   reloj; el efecto de líder se reparte tras cada acción y se acaba en el acto si el líder cae; cuando cae un
   personaje, «你倒下了……» con su nombre y el combate sigue (derrota cuando caen todos); `mensaje` lleva el
   personaje del que habla cada línea (para el registro con equipo); odio y probabilidades para la pantalla.
6. **`atb/ia_atb.gd`**: sortea a quién va cada vez que actúa (T4); si espera, se queda con objetivo y decisión.
   **(mío)**: con un solo personaje en pie no se tira el dado (los combates de la fase 7 salen igual); si su
   objetivo cae mientras espera, sortea y decide otra vez; todos los niveles de IA sortean igual (cuánto les
   influye el odio según el nivel va con la IA nueva, fase 11).
7. **`pruebas/piloto_atb.gd`** y **`pruebas/escena_atb.gd`**: equipo de 1 a 4 战士, líder y efecto de líder
   desbloqueado elegibles (`--equipo=3 --lider=1 --efecto-lider --filas=1,2,3`), colocar a cada uno, el líder
   marcado, a quién va cada enemigo y el % de odio de cada personaje, el registro con el nombre de quien habla.
8. **Pruebas**: los números del PDF a mano (130/200/80/110 → 25/39/15/21 %; 3 casillas → 115 y total 505;
   10·x^1.1 = 10; 21,4; 33,5…; tope ×3; mínimo 50 %; la bajada cada 7,5 s; un fallo no cuenta), el sorteo, el
   efecto del 战士 (3 capas a nivel 0 → +9 / +6,75 a cada compañero, que se pierde al gastar las capas o al caer
   él), combates enteros simulados con 2–4 战士 y semilla, la diferencial y una captura con `--captura`.

Partes (un commit cada una): (1) datos y odio; (2) equipo, objetivo y líder; (3) escena y piloto; (4) arreglos
de la revisión; (5) docs.

## Fase 8 — equipo y odio — hecha (2026-11-21)

Los 8 puntos de la estructura, tal cual, en tres commits (e9327ce, e557283, b41677c) más el de la revisión
(7bd0886).
Las respuestas del usuario (T1–T4, E1–E3 y las de seguimiento) están en `DISENO_ATB.md`, «Odio y equipo
(fase 8)». Lo que se ve en el código no se repite aquí; las decisiones que no venían escritas:

- **Odio** (`atb/odio.gd`): los golpes seguidos de cada pareja bajan con el reloj de paso fijo, como los
  enfriamientos (lo que queda a menos de `CombateATB.MARGEN` cuenta como acabado). En el sorteo los pesos son los
  odios (una tirada entre 0 y su suma, `Azar.sorteo()`); con un solo personaje en pie no se tira el dado, así
  que los combates de un personaje salen idénticos a los de la fase 7 (comprobado: mismo resumen de los 150
  combates simulados y de los 874 por turnos con la versión e12f332). Si todos los odios fueran 0 (una clase sin
  su fila en 角色), a partes iguales. Para enseñarlos, % enteros que suman 100 por el mayor resto
  (`Odio.porcentajes_enteros()`): así salen los 25/39/15/21 del PDF (200/520 es un 38,46 %).
- **A quién va un enemigo** (`IAATB`): sortea cada vez que va a actuar y luego la IA de ahora decide en su duelo
  con ese personaje. Si espera se queda con objetivo y decisión; si su objetivo cae mientras espera, sortea y
  decide otra vez. Todos los niveles de IA sortean igual (lo que cambia con el nivel va con la IA nueva, fase 11).
- **Equipo** (`CombateATB`): `anadir_personaje()` no deja pasar de 4 ni añadir el mismo Jugador dos veces
  (push_error: son errores de uso); uno por linaje no se mira (fase 13). El líder es opcional
  (`elegir_lider()`, solo en la colocación). Cuando cae un personaje: sale del campo, se olvida su odio, «你倒下了……»
  con su nombre y el combate sigue; la derrota llega cuando caen todos (sin mensaje aparte).
- **Efecto de líder**: se reparte tras cada acción (también al empezar la batalla y cuando cambian los stats de
  alguien, `Jugador.stats_cambiados`) y se quita con 清空战斗状态. Lo que da el 战士 sale de su `ataque_por_capa()`
  y `defensa_por_capa()`, que se calculan con su ataque y su defensa (base + extras + pre-avanzada): la
  pre-avanzada no se comparte, pero con ella cada capa vale más y la mitad que reciben los compañeros también.
  `Jugador.efecto_de_lider_desbloqueado` no lo enciende nada del juego todavía (el usuario dirá cómo).
- **Registro**: `CombateATB.mensaje` lleva el personaje del que habla cada línea; las de un enemigo solo (se
  mueve, se calma, cae, el aviso del jefe de una derrota de guion) salen sin personaje. La escena pone
  «[Guerrero 2] …» delante cuando hay más de un personaje.
- **Escena** (`escena_atb`): 1–4 战士 (solo el 战士 funciona en tiempo real; la regla de uno por linaje irá al
  elegir equipo), líder con ★ y su efecto desbloqueable con una casilla; colocar uno a uno (clic en uno puesto
  para cambiarlo de sitio); una raya de cada enemigo a su objetivo y, en su estado, «va a por» y el % de odio
  de cada personaje; estado y registro se reparten el alto.
- **Revisión** (code-reviewer sobre e12f332..b41677c): ningún error de confianza media o alta. Arreglado en
  «Fase 8: arreglos de la revisión», con su comprobación en «lo que encontró la revisión de la fase 8» (vista
  primero en rojo):
  - Si al caer un personaje alguien daba una orden en el acto que acababa el combate, su «你倒下了……» no salía, y
    si el caído era el líder esa orden aún llevaba su efecto. Ahora `_tras_accion()` reparte el efecto de líder
    antes de avisar de nada y dice cada caída en el acto, antes de `unidad_caida` (lo mismo con los enemigos).
  - La comprobación estática de claves de texto había dejado de ver las de `_decir_del_enemigo()` (100 → 96
    claves; lo vi al repasar el arreglo de arriba): ahora las mira (101).
  - `Odio.porcentajes_enteros()`: los restos se redondean antes de ordenar (comparar con margen no es un orden).
  - La doc de `CombateATB.mensaje`: lo que hace un enemigo con una habilidad sale con el personaje al que va,
    aunque sea sobre sí mismo (嗜血).
- **Se queda como está, con su motivo**:
  - El nombre del personaje delante de cada línea va entre corchetes en un RichTextLabel con BBCode: una
    etiqueta que no existe se enseña tal cual (comprobado en la captura).
  - En la colocación, con un personaje puesto y elegido, el clic en una casilla libre lo cambia de sitio en vez de
    poner al siguiente (clic derecho para soltarlo): es lo que dice la ayuda de la escena.
  - `Guerrero._parte_compartida()` lee su fila de 队长效果 por `Jugador.CLASE_GUERRERO`. Si en la fase 9 las
    otras clases hacen lo mismo, sacar un ayudante común en `ClaseJugador`.
  - La pre-avanzada del 战士 entra en lo que vale cada capa (y por tanto en la mitad que reciben los
    compañeros), como en el original (每层增益攻击力() usa el ataque con ella); lo que no se comparte es su +30 %.
    Es la lectura de «la mitad de lo que gana él»; si el usuario quería otra cosa, cambia solo el gancho.
- **Verificación**: `prueba_logica` 25.789 comprobaciones (secciones «Odio (嘲讽值)», «el equipo (hasta 4), su
  colocación y el líder», «a quién va cada enemigo (odio)», «con equipo, el combate sigue cuando cae uno», «el
  efecto de líder del 战士», «combates enteros con equipo (2 a 4 战士) y semilla» —120 combates, más uno repetido
  a otra velocidad que sale igual— y «lo que encontró la revisión de la fase 8»), con los números del PDF a mano:
  130/200/80/110 → 25/39/15/21 %; 3 casillas → 115 y total 505; 10·x^1.1 = 10; 21,44; 33,48 y 1584,9 en x = 100;
  el tope (16 golpes → 300; a 3 casillas, 285); el mínimo (战士 a 11 casillas, 50; 刺客 a 9, 40); la bajada cada
  7,5 s; 3 capas a nivel 0 → +9 / +6,75 a cada compañero (+16,5 con la definitiva; 13,5 / 10,125 con las pasivas
  a nivel 1). Diferencial sin ninguna diferencia tras la parte 2 (la única que tocó lo compartido con el
  combate por turnos): semilla 4 × 3.000 (5.430.097 valores). Captura con `--captura` (semilla 1, 4 战士, líder
  con 2 capas a los 32 s: ver «Cómo probar») y `--auto` con 1, 2, 3 y 4 personajes, sin errores ni «resources
  still in use».
- **Pendiente, para la fase que toque**: las otras tres clases en tiempo real y sus efectos de líder (fase 9;
  dudas L1–L3 de `DISENO_ATB.md`); los efectos de líder que no son ataque o defensa necesitan ganchos nuevos
  (daño recibido del 坦克, odio del 荆棘盾兵, golpe extra del 刺客). Cómo se desbloquea el efecto de líder lo dirá el
  usuario. Uno por linaje, al elegir el equipo (fase 13). Cuánto influye el odio según el nivel de IA (fase 11).

## Fase 9 — 坦克, 刺客 y 荆棘盾兵 en tiempo real, con sus efectos de líder: estructura propuesta (2026-11-22)

Con las respuestas a L1–L3 y a las de seguimiento (todas en `DISENO_ATB.md`, «Efectos de líder y tiempo real de
坦克, 荆棘盾兵 y 刺客 (fase 9)»). El combate por turnos no cambia: lo nuevo solo pasa en tiempo real
(`Duelo.en_tiempo_real()`), y la diferencial lo vigila.

1. **`datos/datos_atb.json`**, cada número con su 出处:
   - sección nueva 技能, por clase: 坦克 (护盾持续秒数 15, 技能2持续秒数 10, 大招范围 3), 刺客 (被动2持续秒数 5),
     荆棘盾兵 (护盾持续秒数 15, 技能2持续秒数 15, 被动1冷却秒数 20, 护盾到时伤害比例 50, 破盾范围 3). La habilidad 2 y
     la pasiva 1 del 荆棘盾兵 salen de la descripción, no de la regla de 5 s por turno (con ella serían 10 s y 15 s);
   - 队长效果: 坦克 (承受比例 25), 荆棘盾兵 (嘲讽降低 20), 刺客 (攻击力比例 30);
   - textos nuevos en zh/es/en: la versión en segundos de los avisos y las líneas de estado que hoy dicen turnos, el
     escudo que se acaba, el estallido por tiempo y los de los tres efectos de líder.
2. **El tiempo en las clases**: gancho nuevo `ClaseJugador.avanzar_tiempo(duelo, segundos)`, que `CombateATB` llama en
   cada paso del reloj para cada personaje en pie (`fin_de_turno()` sigue sin llamarse en tiempo real). Cada clase
   lleva sus segundos junto a sus turnos, como `Enemigo.segundos_*`:
   - escudo con duración, en la base (sirve para toda clase cuyo escudo dure: hoy 坦克 y 荆棘盾兵): cualquier escudo
     que ganen vuelve a empezar los 15 s; al acabarse se va entero, con aviso, y llama a `al_acabarse_el_escudo()`
     (lo usa el 荆棘盾兵); su estado dice los segundos que le quedan;
   - 坦克: la habilidad 2 vale 10 s; la gasta el primer daño de cualquier enemigo y, si no llega, se pierde con aviso;
   - 刺客: la pasiva 2 se le pone al enemigo del crítico (en `Enemigo`, 5 s): hace ese % menos de daño a cualquiera
     (entra como reducción del daño que recibe cada uno, con el tope de siempre, como en el original); otro crítico al
     mismo enemigo vuelve a empezar los 5 s (no se acumula) y se acaba sin aviso, como en el original; sale en el
     estado del enemigo;
   - 荆棘盾兵: la habilidad 2 dura 15 s (usarla otra vez vuelve a empezar la cuenta) y la pasiva 1 se enfría 20 s.
3. **Áreas de 3×3** (`Campo`: las 9 casillas alrededor, diagonales incluidas; un 2×2 cuenta si alguna de sus casillas
   cae dentro). El duelo le pide a `CombateATB` los duelos del personaje con los enemigos del área
   (`Duelo.duelos_alrededor()`, con un Callable que no ata los objetos; por turnos, el único enemigo):
   - definitiva del 坦克: en tiempo real es sobre sí mismo; pega escudo × % a cada enemigo del área, no falla ni es
     crítica y siempre gasta escudo y energía (también sin nadie en el área); cada golpe sube su odio con ese enemigo;
   - estallido del escudo del 荆棘盾兵: a todos los del área, se lo rompa un golpe, lo gaste la definitiva o se acabe
     por tiempo (entonces, al 50 %). El contraataque de la pasiva avanzada sigue yendo solo al que pegó.
4. **Efectos de líder**: ganchos nuevos en `ClaseJugador`, neutros por defecto (nada de `match` por clase):
   - `parte_de_dano_de_companeros()` (坦克, 25 %): el golpe a un compañero se parte tras el acierto y el crítico; el
     compañero recibe su 75 % como siempre, y el 坦克 su 25 % por su defensa, sus reducciones generales (no las de su
     clase: la habilidad 2 ni la reduce ni se gasta) y su escudo, sin `al_recibir_dano()`. Puede tumbarlo. Esté donde
     esté;
   - `odio_para_companeros()` (荆棘盾兵, −20 %): el odio base de cada compañero, al 80 % (con él bajan el tope y el
     mínimo);
   - `tras_critico_de_companero(duelo)` (刺客): golpe del 30 % de su ataque, que no falla, puede ser crítico y cuenta
     para su odio, sus pasivas y su 突破; no gasta su acción;
   - `CombateATB` los reparte y los quita como los de ataque y defensa (si cae el líder, se acaban). El estado de cada
     compañero dice lo que le da el líder.
5. **Lo compartido con el combate por turnos** (`Duelo`, las tres clases, `Enemigo`): solo se añade lo que usa el
   tiempo real (un acierto seguro que no fuerza el crítico, que el aviso de golpe acertado diga si fue crítico, los
   duelos del área, el reparto del 坦克, la reducción que el 刺客 le pone al enemigo). Por turnos sale lo mismo.
6. **IA de nivel 5**: la revisión (`contramedida_al_revisar()`) va en cada decisión, que en tiempo real se toma justo
   antes de cada acción del enemigo. El 荆棘盾兵 mira su pasiva 1 en segundos; el 刺客, si el enemigo que decide lleva su
   pasiva 2. Si un enemigo espera con la jugada guardada (no puede ni moverse ni pegar), la hace sin volver a
   pensarla, como en las fases 7 y 8.
7. **Escena y piloto**: `escena_atb` deja elegir la clase de cada uno de los 4 puestos (战士, 坦克, 刺客, 荆棘盾兵 o
   nadie; se pueden repetir para probar; uno por linaje irá al elegir equipo, fase 13): `--clases=坦克,刺客,荆棘盾兵,战士`
   (o sus posiciones); `--equipo=N` sigue valiendo (N 战士). `PilotoATB` no necesita cambios: ya juega cualquier clase
   con los ganchos de siempre.
8. **Pruebas**: las duraciones en segundos y cada efecto de líder con números a mano; las áreas; combates enteros con
   equipos de varias clases y semilla; la diferencial; una captura de `escena_atb` con un equipo de varias clases.

Decisiones mías, para que el usuario las corrija:
- el golpe del 刺客 líder sale cuando acaba la acción del compañero (no a mitad de ella), no da energía y no sale si el
  enemigo ya cayó;
- con el reparto del 坦克, primero se dice el daño del compañero y luego el suyo; 汲取 cura de los dos; también se
  parten 自爆 y 俱焚 (el 剧情杀, no);
- la IA de ahora no sabe del reparto, de las áreas ni de la pasiva 2 del 刺客 cuando el enemigo va a por otro (irá con
  la IA nueva, fase 11).

Partes (un commit cada una): (1) datos y duraciones en segundos; (2) áreas de 3×3; (3) efectos de líder; (4) escena,
combates simulados con varias clases y captura; (5) arreglos de la revisión; (6) docs.

## Fase 9 — 坦克, 刺客 y 荆棘盾兵 en tiempo real — hecha (2026-11-22)

Los 8 puntos de la estructura, tal cual, en cuatro commits (6acc88e, 45561a2, 8d82bcc, b367446) más el de la
revisión (e8f76db). El usuario la aprobó sin cambios («Sí, adelante»). Sus respuestas (L1–L3 y las de seguimiento) están en
`DISENO_ATB.md`, «Efectos de líder y tiempo real de 坦克, 荆棘盾兵 y 刺客 (fase 9)». Lo que se ve en el código no
se repite aquí; las decisiones que no venían escritas:

- **Cuándo corre el tiempo de las clases**: en cada paso del reloj, después de lo de los enemigos (嗜血, 变硬, la
  pasiva 2 del 刺客) y antes de los enfriamientos. Si eso tumba a alguien (el escudo del 荆棘盾兵 que estalla al
  acabarse), se mira en el acto, como tras una acción (`_tras_accion(null)`).
- **Avisos**: se acaban con aviso el escudo (dice lo que se pierde), la habilidad 2 del 坦克 y la del 荆棘盾兵; la
  pasiva 2 del 刺客 se acaba sin aviso, como en el original. Los estados dicen los segundos que quedan, redondeados
  hacia arriba (`TextoEstado.segundos_que_quedan()`, ahora pública).
- **La pasiva 2 del 刺客 en el enemigo** entra como reducción del daño que recibe el personaje golpeado
  (`Duelo.reduccion_del_enemigo()`), con el tope de siempre: para el 刺客 es lo mismo que por turnos. Otro crítico
  al mismo enemigo vuelve a empezar los 5 s; a otro enemigo, se le pone a él. La IA de nivel 5 que la lleva se
  guarda los golpes pesados cuando va a por el 刺客 (su rama de 对策检查).
- **La definitiva del 坦克 en área**: sin nadie en el área, un aviso nuevo («周围3×3格内没有敌人。»). Cada golpe tira
  su dado de crítico (con probabilidad 0), como cualquier golpe que no puede ser crítico; el del acierto, no.
- **El estallido por tiempo del 荆棘盾兵** sin nadie en el área: solo el aviso del escudo que se acaba.
- **El reparto del 坦克**: primero lo del compañero (con su reacción, p. ej. las espinas) y luego lo del 坦克
  («你替…挡下了这一下的25%！» y sus avisos de escudo y daño). Lo que devuelve el golpe es lo de los dos (lo que cura
  汲取). Se reparten todos los golpes que pasan por `Duelo.atacar_jugador()` (también 自爆 y 俱焚); el 剧情杀, no.
- **La respuesta del 刺客**: al acabar la acción del compañero (no a mitad de su golpe), una por crítico y si el
  enemigo sigue en pie; no da energía. Su propio crítico no hace responder a nadie.
- **La IA de ahora** no sabe del reparto del 坦克, de las áreas ni de la pasiva 2 del 刺客 cuando el enemigo va a por
  otro personaje (irá con la IA nueva, fase 11). La revisión de nivel 5 va en cada decisión, que en tiempo real es
  justo antes de cada acción; si un enemigo espera con la jugada guardada, la hace sin volver a pensarla (fases 7 y 8).
- **Escena**: la clase de cada puesto (las del Registro; se pueden repetir). `PilotoATB` no ha cambiado: ya juega
  cualquier clase con los ganchos de siempre.
- **Verificación**: `prueba_logica` 26.103 comprobaciones (secciones «lo que duran las habilidades del 坦克, el 刺客
  y el 荆棘盾兵», «la IA de nivel 5 revisa su jugada contra el 荆棘盾兵 antes de cada acción», «áreas de 3×3», «los
  efectos de líder del 坦克, el 荆棘盾兵 y el 刺客» y «combates enteros con equipos de varias clases»), con los
  números a mano: escudo de 20 que dura 15 s y vuelve a empezar al ganar más; habilidad 2 del 坦克 perdida a los
  10 s o gastada por el primero de dos enemigos (−35 % y el 75 % devuelto: 15 × 0,652 × 0,65); 15 × 0,769 × 0,85
  del enemigo con el ritmo roto a un 战士; defensa del 荆棘盾兵 115 y 130, y 100 a los 15 s; su pasiva 1 (12,5 de
  escudo) enfriándose 20 s; definitiva en área (15 a cada uno de los tres del área, nada al de fuera, y tumbando a
  varios); estallidos de 26,25 (y 13,125 por tiempo); reparto 11,25 × 0,769 / 3,75 × 0,652 (y 15 / 5 de un golpe de
  20); odio 65, 40 y 225 con el 荆棘盾兵 de líder (85, 50 y 285 sin él, 280 al caer); respuesta del 刺客 de 15,75 y,
  crítica, 31,5. 160 combates simulados con equipos de 2–4 de las cuatro clases y semilla, sin estados imposibles
  y sin «resources still in use», en los que sale todo lo nuevo (escudos que se acaban 177 veces, reparto del 坦克
  129, estallidos 135…) menos la definitiva en área: el jugador al azar casi nunca junta 100 de energía y un escudo
  de menos de 15 s (la prueban las áreas, a mano). Las pruebas nuevas se vieron en rojo estropeando a propósito el
  área, el escudo y los tres efectos de líder (25 y 31 fallos). Diferencial sin ninguna diferencia tras cada parte
  que tocó lo compartido: semilla 5 × 3.000 tras la parte 1 (5.513.036 valores), semilla 6 × 3.000 tras la 2
  (5.505.233) y semilla 7 × 3.000 tras la 3 (5.624.448). `--auto` con las cuatro clases y cada una de líder, y
  captura con `--captura` (ejemplo de la fase 9 en «Cómo probar»), sin errores. Tras la revisión, `prueba_logica`
  26.107 comprobaciones (sección «lo que encontró la revisión de la fase 9»).
- **Revisión** (code-reviewer sobre 3c9dc68..b367446): ningún error crítico ni ninguna diferencia posible por
  turnos (repasó también el orden de las cuentas y de las tiradas). Arreglado en «Fase 9: arreglos de la revisión»:
  - El jefe de una derrota de guion (一定输) podía quedarse por debajo de 1 tras el estallido por tiempo del
    荆棘盾兵 si no llegaba a 0 (con 13,5 de vida, 0,375): lo que pasa con el tiempo se mira como tras una acción
    también entonces. Prueba vista primero en rojo.
  - La respuesta del 刺客 líder a los críticos no sigue si una orden dada desde una señal ha acabado el combate.
    Hoy no se puede dar (para acabar el combate con una orden hay que tumbar a todos los enemigos, también al del
    crítico): es una guarda, sin prueba.
- **Se queda como está, con su motivo**:
  - Si el crítico de un compañero deja al jefe de una derrota de guion a 0, el 刺客 no responde (ese enemigo ya «no
    está en pie»), aunque justo después vuelva a 1. Lo vio la revisión; es inocuo.
  - Un enemigo que se tumba a sí mismo con su acción (las espinas, el reparto…) avisa con `unidad_actuo` y recibe
    enfriamiento antes de que `_tras_accion()` lo saque del campo: ya pasaba antes de esta fase, sin efecto.
  - La definitiva en área no sale en los combates simulados (ver «Verificación»); la prueban las áreas, a mano.
  - El jugador automático y la escena dejan repetir clase: es para probar (uno por linaje, al elegir equipo).
- **Pendiente, para la fase que toque**: la IA nueva (fase 11) tendrá que saber del reparto del 坦克, de las áreas y
  de la pasiva 2 del 刺客 en otros personajes; cómo se desbloquea el efecto de líder (lo dirá el usuario); las 6
  clases que faltan, con sus efectos de líder y sus escudos que duran (fase 10: ver la nota tras el «Plan»).

## Fase 10, 前线装甲: estructura propuesta (2026-11-22)

Con las respuestas del usuario (S1, S3 y las del tiempo real, en `DISENO_ATB.md`, «前线装甲 en tiempo real (fase
10)»). Solo en tiempo real: no hace falta que funcione por turnos (no entra en `escena_prueba` ni en la diferencial).

1. **Datos** (`datos_atb.json`, cada número con su 出处): sección nueva **转职** con los stats fijos del 前线装甲
   (vida 100, ataque 45, defensa 100); en **技能**, 前线装甲: 护盾持续秒数 15, 大招选择秒数 7, 进阶防御力起点 150,
   进阶每多少防御力 15; en **队长效果**, 前线装甲: 起点 150, 每多少防御力 10, 每次加成 1. Textos nuevos en zh/es/en
   (los que hoy dicen «下个回合», los 7 s, perder la carga al moverse…). Y el texto de la pasiva avanzada de
   descripciones_habilidades.json, a 150 / 15 (cambio del usuario).
2. **El 转职 con stats fijos** (`Jugador.evolucionar()`, compartido): si la clase nueva tiene fila en 转职 de
   datos_atb.json, vida, ataque y defensa base pasan a ser esos (sin `match`: lo dicen los datos). Hoy solo el 前线装甲.
3. **Ganchos nuevos en `ClaseJugador`**, neutros por defecto:
   - `bloqueo(duelo)` (前线装甲格挡()): `Duelo._danar_jugador()` lo resta tras las reducciones y antes del escudo, con
     su aviso; si deja el golpe a 0 no cuenta como recibir daño. `IAEnemigo._bloqueo_del_jugador()` pasa a preguntarlo;
   - `accion_disponible(duelo, accion)` (更新可选行动()): qué botones se pueden usar ahora; lo miran `CombateATB.ordenar()`,
     la escena y el piloto;
   - `puede_moverse(duelo)`: con cargas de la habilidad 2, no; `CombateATB.destinos()` y `mover_personaje()` lo miran;
   - `sigue_lista_tras(duelo, accion)`: la definitiva no entra en enfriamiento;
   - `al_gastar_la_accion(duelo, accion)` (con una constante para «moverse»): moverse con el golpe de la habilidad 1
     pendiente lo pierde; usar otra cosa en los 7 s de la definitiva pierde su efecto.
4. **`combate/clases/blindado_de_vanguardia.gd`** (`BlindadoDeVanguardia extends ClaseJugador`), dado de alta en el
   Registro: habilidad 1 en sus tres formas (sin nada: escudo + 25 de energía + golpe pendiente; con cargas: soltarlas;
   en los 7 s de la definitiva: escudo y golpe al momento sin energía), habilidad 2 (cargas; 2 de golpe tras la
   definitiva), definitiva (escudo que sustituye al que hubiera, energía a 0, 7 s), pasiva 1 (capas de defensa todo
   el combate), pasiva 2 (格挡 mientras hay carga), pasiva avanzada (150 / 15), escudo de 15 s, efecto de líder
   (`defensa_para_companeros()`: decenas completas de su defensa de combate por encima de 150), estado y textos.
5. **IA de nivel 5**: `golpes_previstos()` (玩家最强一击: con el golpe pendiente, solo ese; con cargas, soltarlas, sin
   básico; en los 7 s, el golpe al momento con el escudo que ganaría), `contramedida_activa()` (主动对策: si carga,
   变硬 si conviene parar, si no el ataque más doloroso, y si ese es el golpe normal, esperar si puede; frase copiada
   del Python) y el 格挡 en lo que calcula de cada golpe.
6. **`CombateATB`**: `ordenar()` mira `accion_disponible()`; sin enfriamiento tras la definitiva (sí se mira quién cae
   y el efecto de líder); `accion_disponible(personaje, accion)` pública para la pantalla.
7. **Escena y piloto**: el 前线装甲 en `--clases=` (posición 4) y en los botones (los que no se pueden usar, apagados);
   el piloto prueba solo lo disponible.
8. **Pruebas** (`prueba_logica`, vistas en rojo antes): cada habilidad, pasiva, duración (15 s, 7 s) y el efecto de
   líder con números a mano; el 转职 a 100 / 45 / 100; combates simulados de varias clases con el 前线装甲; la
   diferencial (se toca Duelo, ClaseJugador, IAEnemigo, Jugador y CombateATB); captura con `--captura`.

Decisiones mías, para que el usuario las corrija:
- con el golpe de la habilidad 1 pendiente se puede mover haya o no enemigos al alcance (y pierde la carga y su 格挡;
  el escudo se queda);
- como en eljuego.py: si el golpe de la habilidad 1 falla, se pierde; si soltar las cargas falla, se quedan;
- el escudo de la definitiva también dura 15 s; si pasan los 7 s sin usar nada, un aviso;
- 不能喝药水: no hay pociones todavía; el gancho `accion_disponible()` servirá cuando lleguen (fase 12).

Partes (un commit cada una): (1) datos, 转职 y ganchos compartidos (diferencial); (2) la clase y su IA; (3) CombateATB,
escena, piloto, combates simulados y captura; (4) arreglos de la revisión; (5) docs.

## Fase 10, 前线装甲 — hecho (2026-11-22)

Los 8 puntos de la estructura, tal cual (el usuario la aprobó sin cambios: «Sí, adelante»), en dos commits (9d14f48,
29ada81) más el de la revisión (3ed81ae). Sus respuestas están en `DISENO_ATB.md`, «前线装甲 en tiempo real (fase 10)».
Lo que se ve en el código no se repite aquí; las decisiones que no venían escritas:

- **Solo en tiempo real.** `BlindadoDeVanguardia` no está preparado para el combate por turnos (allí nadie soltaría el
  golpe pendiente): no está en `escena_prueba` ni en la diferencial, y sus duraciones solo cuentan segundos.
- **El 转职 con stats fijos** lo dicen los datos (sección 转职固定数值 de datos_atb.json): `Jugador.evolucionar()` usa esa
  fila si la clase la tiene, sin `match`. La pre-avanzada del 坦克 (sin la cual no hay 转职) no suma después, salvo con
  转职后保留准进阶加成 (hoy `False`): el 前线装甲 tiene los 100 de defensa de la tabla.
- **Ganchos nuevos de `ClaseJugador`** (ver «Convenciones»). Ya no queda `_bloqueo_del_jugador()` como punto de
  extensión en `IAEnemigo` (solo `_esquiva_del_jugador()`, para 虎杖悠仁).
- **La habilidad 1** depende del estado: sin nada es sobre sí mismo (escudo, 25 de energía, golpe pendiente); con el golpe
  pendiente, con cargas o tras la definitiva va contra un enemigo (`accion_con_objetivo()` mira el estado).
- **Avisos**: los del original que dicen «下个回合» se quedan tal cual (con la regla «等冷却好了就算一回合» siguen siendo
  ciertos), salvo el de la habilidad 1 y su estado («由你选一个敌人出手»: ya no sale solo). Nuevos en datos_atb.json: la
  definitiva con sus 7 s, el escudo sustituido, el efecto perdido (por tiempo o por hacer otra cosa) y la carga perdida
  al moverse; y el estado de un compañero que solo recibe defensa del líder («队长效果:防御力+N», con 数值文字).
- **IA de nivel 5**: `golpes_previstos()` (玩家最强一击) y `contramedida_activa()` (主动对策, con la frase del original,
  `FRASE_CARGANDO`); el 格挡 entra en lo que calcula de cada golpe. Sin 对策检查, como el original.
- **Piloto y escena**: el piloto prueba solo lo que la clase deja (`accion_disponible()` de la clase, sin la condición de la
  definitiva, para no cambiar los combates de las otras clases); la escena apaga los botones que no se pueden usar y el de
  moverse si no hay adónde, y deja elegido al personaje que sigue listo tras actuar (la definitiva).
- **Revisión** (code-reviewer sobre 31c4db8..29ada81): nada de confianza alta; comprobó que por turnos no cambia nada ni
  ninguna tirada. Arreglado en «Fase 10 (前线装甲): arreglos de la revisión», con su comprobación en «lo que encontró la
  revisión de la fase 10» (vista primero en rojo: 10 fallos sin el arreglo):
  - una orden con enemigo para una acción que ya no va contra nadie se cumplía como la acción sobre sí mismo: si los 7 s
    de la definitiva se acababan mientras se elegía el enemigo, la habilidad 1 gastaba 25 de energía y empezaba a cargar.
    Ahora `CombateATB.ordenar()` no la cumple y la escena olvida la acción pendiente;
  - su duda sobre la pre-avanzada no era un fallo (ver arriba); queda una comprobación que lo dice.
- **Se queda como está, con su motivo**:
  - Con cargas y nadie al alcance solo puede seguir cargando, sin tope (lo vio la revisión): es la regla del usuario (no
    se mueve con cargas) y en eljuego.py las cargas tampoco tienen tope.
  - El efecto de líder no sale en los combates simulados: hace falta más de 150 de defensa de combate y el 前线装甲 tiene
    100 sin amuletos (140 con las 5 capas de su pasiva 1 a nivel 5). Lo prueban los números a mano.
  - 不能喝药水 (cargando no bebe pociones): no hay pociones todavía; con ellas (fase 12), mirar `accion_disponible()`.
- **Verificación**: `prueba_logica` 26.382 comprobaciones (secciones «前线装甲: 转职, datos y la habilidad 1», «la habilidad 2
  y el 格挡», «la definitiva», «pasiva 1, pasiva avanzada y efecto de líder», «IA de nivel 5 contra el 前线装甲», «combates
  enteros con el 前线装甲 en el equipo» y «lo que encontró la revisión de la fase 10»), con los números a mano: 转职 100 /
  45 / 100 (vida 120 → 100; con 60, 40; con la pre-avanzada, 100, y 130 con 转职后保留准进阶加成); escudo de 20 y 25 de
  energía; el golpe pendiente 100 × 25 % × 1,2 × 0,75 = 22,5; cargas 100 × 40 % × 0,75 = 30; 格挡 12 − 5 = 7 y un golpe de 3
  parado entero (la IA, 15 × 0,6 − 5 = 4); la definitiva con un escudo de 20 que sustituye a 30, y luego 35 × 0,75 = 26,25
  con el escudo a 40; los 7 s; la pasiva 1, 103 y 106; la pasiva avanzada 150 → 0, 165 → 1, 183 → 2, 225 → 5 (y el golpe con
  +2 %); el líder 159 → 0, 160 → 1, 168 → 1, 194,88 → 4. Vistas en rojo estropeando la clase a propósito (33 y 68 fallos).
  120 combates simulados con el 前线装甲 en equipos de 2–4, sin estados imposibles ni «resources still in use», en los que
  sale todo lo suyo (cargas 684 veces, golpes de la habilidad 1 57, definitiva 11, 格挡 34…). Diferencial sin ninguna
  diferencia: semilla 8 × 3.000 tras la parte 1 (5.400.068 valores) y semilla 9 × 3.000 tras la 2 (5.597.002); la revisión
  no tocó nada del combate por turnos. `--auto` con el 前线装甲 de líder en equipos de 2, 3 y 4, y captura con `--captura`
  (ejemplo en «Cómo probar»), sin errores.
- **Pendiente, para la fase que toque**: las otras 5 clases (siguiente, 狂战士); S1 para las otras avanzadas (¿también stats
  fijos?) y S3 para el 重装骑士; la IA nueva (fase 11) tendrá que saber de las cargas en tiempo real (hoy la de nivel 5
  piensa como por turnos); pociones (fase 12).

## Fase 10, 狂战士: estructura propuesta (2026-11-23)

Con las respuestas del usuario (`DISENO_ATB.md`, «狂战士 en tiempo real (fase 10)»). Solo en tiempo real, como el 前线装甲:
no hace falta que funcione por turnos (no entra en `escena_prueba` ni en la diferencial).

1. **Datos** (`datos_atb.json`, cada número con su 出处): en **转职固定数值**, 狂战士: vida 200, ataque 50, defensa 30; en
   **技能**, 狂战士: 技能1持续秒数 15, 进阶增加速度 1 (el «cada 10 de vida» y el +1 de ataque ya están en datos_juego.json:
   狂战士_进阶每缺少生命值, 狂战士_进阶增加攻击力); en **队长效果**, 狂战士: 每缺少生命值 20, 增加攻击力 1, 增加速度 1. Textos
   nuevos en zh/es/en: la habilidad 1 con sus 15 s y su estado en segundos, la pasiva avanzada con la velocidad y el
   estado del líder («队长效果:攻击力+N,速度+N»). Y la frase de la pasiva avanzada de descripciones_habilidades.json, con
   la velocidad, en los tres idiomas y los 6 niveles (cambio del usuario).
2. **La velocidad que cambia** (solo tiempo real; nada de esto lo usa el combate por turnos):
   - gancho nuevo en `ClaseJugador`, neutro: `velocidad_de_la_clase(jugador, base)` (la pasiva avanzada del 狂战士);
   - en `Unidad`: `velocidad_de_equipo` (lo que le da el efecto de líder; junto a `odio_de_equipo`, lo pone `CombateATB`),
     `velocidad_actual()` (la de la tabla 角色 con lo de la clase y lo del líder; la de los enemigos no cambia) y
     `velocidad_del_enfriamiento` (con qué velocidad se está contando lo que le queda: se apunta en los dos sitios que
     llenan el enfriamiento, al empezar la batalla y tras cada acción, nunca al crear la unidad);
   - «cambia al momento»: en cada paso, justo antes de bajar los enfriamientos, si la velocidad de una unidad no es la
     apuntada, lo que le queda se multiplica por apuntada / actual (2,5 s a 100 → 2 s a 125) y se apunta la nueva. Las
     unidades de hoy no cambian de velocidad: no hacen ni una multiplicación. La barra de la escena usa la velocidad
     apuntada (`Unidad.enfriamiento_total()`), para no saltar entre el golpe que la cambia y el paso siguiente.
3. **El efecto de líder sobre el propio líder**: ganchos nuevos en `ClaseJugador`, neutros,
   `ataque_del_propio_lider(jugador, companeros)` y `velocidad_del_propio_lider(jugador, companeros)` (reciben los Jugador
   de todos sus compañeros, en pie o caídos: cada clase decide; el 狂战士 cuenta solo los que siguen en pie).
   `CombateATB` los reparte con los demás (tras cada acción, al cambiar stats y, ahora también, antes de los primeros
   enfriamientos): al líder le van a su `ataque_de_equipo` (que ya entra en el daño, la IA y los textos) y a su
   `Unidad.velocidad_de_equipo`; a los compañeros, lo de siempre. El texto del estado lo decide `CombateATB` según quién
   es el líder: al líder, solo «队长效果:攻击力+N,速度+N»; a los compañeros, los de hoy. (Las vidas solo cambian dentro
   de una acción, así que tras cada acción está al día; cuando cambien con el tiempo —pociones de la fase 12— habrá que
   repartir también entonces.)
4. **`combate/clases/berserker.gd`** (`Berserker extends ClaseJugador`), dado de alta en el Registro (posición 5):
   - habilidad 1 (燃起来了！): gasta el 30 % de la vida actual y gana de ataque un % de la vida máxima durante 15 s; otra
     vez, recalcula y vuelve a empezar; al acabarse, el aviso del original («…的攻击力加成结束了。»);
   - habilidad 2 (破釜沉舟): ataque × % + vida perdida × %; gasta 30 de energía solo si acierta; sin ella, el aviso del
     original y no gasta la acción;
   - definitiva (虐待狂): ataque × % + vida perdida × %; si acierta, energía a 0 y se cura un % del daño del golpe (más
     lo de la pasiva 2; el daño es el del golpe entero, también lo que pare el escudo del enemigo y aunque lo remate, como
     en eljuego.py), sin pasar de la vida máxima; si falla, la energía se queda;
   - pasiva 1 (你惹到我了！: por debajo del 50 % de vida, +% de daño), pasiva 2 (身体健康: gancho nuevo
     `bono_curacion(jugador)`, el 治疗加成() del original, neutro; depende solo del Jugador, para que también lo puedan
     preguntar el descanso y las aguas termales fuera del combate, fase 13; hoy solo lo usa el robo de vida), pasiva
     avanzada (+1 de ataque y +1 de velocidad por cada 10 completos de vida perdida), efecto de líder (las veintenas
     completas de cada compañero en pie, por separado), estado y textos;
   - con los 15 s, 狂战士攻击了一次() no hace falta (los ataques no gastan nada): se quita la nota de
     `Duelo.atacar_enemigo()`.
5. **IA de nivel 5**: `golpes_previstos()` (玩家最强一击: el básico, la 2 si tiene 30 de energía y la definitiva si está
   lista, con la vida perdida de ahora) y `contramedida_activa()` (主动对策: por debajo del 50 % de vida, su ataque más
   doloroso; frase copiada del Python). Sin 对策检查, como el original.
6. **Escena y piloto**: el 狂战士 en `--clases=` (posición 5) y en el selector de cada puesto (lo da el Registro); la escena
   enseña la velocidad de ahora. El piloto no cambia.
7. **Pruebas** (`prueba_logica`, vistas en rojo antes): el 转职 a 200 / 50 / 30; cada habilidad, pasiva y duración y el
   efecto de líder con números a mano (también el estado del 狂战士 líder y el de un 狂战士 compañero de un 战士 líder);
   el robo de vida contra un enemigo con escudo y con el golpe que lo remata; la velocidad y el enfriamiento que se
   ajusta al momento; las comprobaciones de los combates simulados al día (lo que gana el propio líder, la velocidad,
   lo que no puede quedar al acabar un combate del 狂战士, las seis clases del Registro); combates simulados de varias
   clases con el 狂战士, y el de «misma semilla, mismo combate» con uno en que el 狂战士 líder cambia de velocidad
   mientras se enfría; la diferencial (se tocan `ClaseJugador` y una nota de `Duelo`); captura con `--captura`.

Decisiones mías, para que el usuario las corrija:
- la velocidad nueva cuenta desde el paso siguiente del reloj (0,05 s después de lo que la cambia);
- la habilidad 1 se puede usar con cualquier vida y no le tumba (gasta el 30 % de lo que tenga);
- ~~el aviso del robo de vida sale aunque esté a tope, como en eljuego.py~~ → **corregido por el usuario**: el aviso del
  robo de vida no sale nunca en la interfaz del jugador, solo en modo de prueba (desarrollador). Va por una señal de
  depuración nueva (`Duelo.depuracion` → `CombateATB.depuracion`, como `contramedida_ia`), que `escena_atb` enseña solo
  con `--depuracion` (o su casilla) y que las pruebas leen para comprobar lo que cura;
- la IA de nivel 5 cuenta el +ataque de la habilidad 1 mientras duren los 15 s, aunque se acabe antes de que el 狂战士
  vuelva a estar listo (en eljuego.py el bono siempre llega a su ataque siguiente); la IA de ahora tampoco sabe de la
  velocidad: las dos cosas irán con la IA nueva (fase 11).

Revisada antes de mandarla por dos críticos (fidelidad a eljuego.py y a las respuestas; integración con el port): de ahí
salen la velocidad de líder en `Unidad`, el texto del líder decidido por `CombateATB`, el bono de curación que no depende
del combate y las comprobaciones de las pruebas que había que poner al día.

Partes (un commit cada una): (1) datos, ganchos compartidos (velocidad, líder sobre sí mismo, curación), las
comprobaciones de las pruebas al día y la diferencial; (2) la clase, su IA y sus pruebas; (3) escena, combates simulados
y captura; (4) arreglos de la revisión; (5) docs.

## Fase 10, 狂战士 — hecho (2026-11-27)

Los 7 puntos de la estructura, en tres commits (e6ad9b4, 227d7cd, 8168edd) más los docs. El usuario la aprobó con un
cambio: el aviso del robo de vida «nunca saltará en la interfaz de usuario», solo en modo de prueba (desarrollador). Sus
respuestas están en `DISENO_ATB.md`, «狂战士 en tiempo real (fase 10)». La conversación se cortó una vez por el límite de
uso (con la diferencial a medias) y otra antes de la revisión; se retomó sin perder nada (todo estaba en commits).
Lo que se ve en el código no se repite aquí; las decisiones que no venían escritas:

- **Solo en tiempo real**, como el 前线装甲: la habilidad 1 cuenta segundos (por turnos no se acabaría). No está en
  `escena_prueba` ni en la diferencial. Con los 15 s, 狂战士攻击了一次() no hace falta: se quitó la nota de
  `Duelo.atacar_enemigo()`.
- **La velocidad que cambia** es de todos (`Unidad`, ver «Convenciones»): el ajuste se hace en el paso siguiente del reloj,
  justo antes de bajar los enfriamientos (todo lo que la cambia pasa antes o en el paso anterior, así que es como hacerlo
  en el acto), y solo si la velocidad no es la apuntada: las clases que ya estaban no hacen ni una multiplicación (sus
  combates simulados dan exactamente las mismas cuentas que antes). El primer enfriamiento ya cuenta lo que da el líder
  (se reparte antes de llenarlos).
- **Lo que gana el propio líder** va a su `ataque_de_equipo` (el daño, la IA y los textos ya lo usan) y a su
  `Unidad.velocidad_de_equipo`; se reparte tras cada acción y al cambiar stats (las vidas solo cambian dentro de una
  acción). Su texto de estado lo decide `CombateATB` («队长效果:攻击力+N,速度+N»); un 狂战士 compañero de otro líder lleva
  el texto de los compañeros.
- **Al acabar el combate** se quita también esa velocidad (`CombateATB._terminar()`), como su ataque. Lo encontraron los
  combates simulados: la comprobación del reparto se miraba justo después del trozo en que acaba el combate (ahora mira
  el reparto solo en pleno combate y, al final, que no quede nada).
- **Robo de vida**: del golpe entero (lo que devuelve `Duelo.atacar_enemigo()`: también lo que pare el escudo del enemigo y
  aunque lo remate, como en eljuego.py), × la pasiva 2, sin pasar de la vida que le falta. Su aviso, solo por la señal de
  depuración (también cuando cura 0).
- **IA de nivel 5**: cuenta el +ataque de la habilidad 1 mientras duren sus segundos; no sabe de la velocidad (fase 11).
- **Escena**: «Ver depuración» / `--depuracion` (los avisos de depuración, marcados «[depuración]», también en las líneas
  REGISTRO) y `--energia=N` (la energía inicial de cada personaje: sin ella el 狂战士 casi nunca llega a la definitiva en
  los combates automáticos).
- **Pruebas**: `prueba_logica -- --solo=…` para pasar solo unas secciones mientras se programa (la pasada entera tarda
  5–9 minutos y es la que vale). La comprobación de los simulados («efecto de líder mal repartido») sabe ya de lo que gana
  el propio líder y de la velocidad, y mira que el enfriamiento nunca pase del entero con su velocidad.
- **Revisión** (flujo de dos revisores independientes sobre 2aba7f4..8168edd —`code-reviewer`, y uno de fidelidad a
  eljuego.py y a las respuestas del usuario, de seguridad del combate por turnos y de determinismo— con un verificador para
  lo que encontraran): **ningún hallazgo**. El de fidelidad repasó las funciones del 狂战士 de eljuego.py, los diffs de lo
  compartido (Unidad, CombateATB, Duelo, ClaseJugador, Jugador), Idioma, la IA, la escena y las pruebas. Antes de programar,
  dos críticos de la propuesta (fidelidad e integración) encontraron lo que se cambió en ella: la velocidad de líder en
  `Unidad`, el texto del líder decidido por `CombateATB`, el bono de curación sin estado de combate y las comprobaciones de
  las pruebas que había que poner al día. El único fallo real de la fase lo encontraron los combates simulados (la
  velocidad de líder que no se quitaba al acabar; ver arriba).
- **Se queda como está, con su motivo**:
  - El piloto prueba la habilidad 2 y la definitiva aunque no haya energía (las dos van contra un enemigo y el piloto
    solo mira la energía de las que son sobre sí mismo): sale el aviso del original («能量不足» / «能量不够») y prueba otra
    cosa. Ya pasaba con el 刺客 y el 前线装甲; es del jugador automático, no del juego.
  - En los combates automáticos de la escena que se miraron, el efecto de líder del 狂战士 no llegó a verse en el estado
    (sus compañeros apenas perdieron vida); en los 120 simulados sí (36 combates), y lo prueban los números a mano.
- **Verificación**: `prueba_logica` 26.665 comprobaciones, sin `SCRIPT ERROR` (secciones «la velocidad que cambia, lo que
  gana el propio líder y la depuración», «狂战士: 转职, datos y la habilidad 1», «la habilidad 2 y la definitiva», «pasivas,
  velocidad y efecto de líder», «IA de nivel 5 contra el 狂战士» y «combates enteros con el 狂战士 en el equipo»), con los
  números a mano: 转职 200 / 50 / 30 (vida 100 → 200; con 60, 160; los extras se quedan; la pre-avanzada ya no suma);
  habilidad 1 −60 de vida y +20 de ataque (76 de ataque, velocidad 106, enfriamiento 5 / 1,06), otra vez a nivel 5 +60 (no
  80), 15 s justos; habilidad 2 63,5 × 0,75 = 47,625 y −30 de energía solo si acierta; definitiva 95,25 × 0,75 = 71,4375 con
  10,715625 de robo (× 1,25 con la pasiva 2), cura 1 con 199 de vida, roba de los 71,4375 aunque un escudo pare 30 o lo
  remate; pasiva 1 +5 % por debajo del 50 % (23,625); pasiva avanzada 0/0/1/1/7/19; un golpe de 50 a 2,5 s del final →
  2,381 s a 105 (lista a los 12,4 s y no a los 12,5); líder 15 y 15 → nada, 25 y 25 → +2/+2, su propia vida no cuenta, los
  caídos tampoco; IA: básico 19,40625, la 2 18,75, la definitiva 28,125, con 100 de menos 60 y 90, por debajo del 50 % el
  golpe fuerte con la frase del original. Vistas en rojo: la parte compartida con la API sin comportamiento (29 fallos) y la
  clase con un esqueleto vacío (88 fallos). 120 combates simulados con el 狂战士 en equipos de 2–4, sin estados imposibles
  ni «resources still in use», en los que sale todo lo suyo (habilidad 1 240 veces, se acaba 91, la 2 117, la definitiva
  12 y su robo de vida 11, solo por la depuración y nunca en el registro; el líder ganó en 36 combates; enfriamientos
  ajustados en 55), y «misma semilla, mismo combate» con un 狂战士 líder que gana velocidad mientras se enfría (×1 en
  pasos de 1/60 s y ×3 en pasos de 1 s). Diferencial sin ninguna diferencia: semilla 10 × 3.000 tras la parte 1
  (5.463.616 valores) y semilla 11 × 3.000 sobre 8168edd (5.569.661). Capturas con `--captura` (ejemplo en «Cómo probar»)
  y `--auto` con `--depuracion` y `--energia=100`, sin errores.
- **Pendiente, para la fase que toque**: las otras 4 clases (siguiente, 重装骑士: S1 y S3 para él, y sus formas, que
  cambian velocidad y odio); la IA nueva (fase 11) tendrá que saber de la velocidad y de si el bono de la habilidad 1
  llega a la próxima acción; con las pociones (fase 12), repartir el efecto de líder también cuando una vida cambie con
  el tiempo y usar `bono_curacion()`; el descanso y las aguas termales (fase 13), también `bono_curacion()`.

## Fase 10, 重装骑士: estructura propuesta (2026-12-01)

Con las respuestas del usuario (`DISENO_ATB.md`, «重装骑士 en tiempo real (fase 10)»). Solo en tiempo real, como el 前线装甲 y
el 狂战士: no entra en `escena_prueba` ni en la diferencial. Aprobada por el usuario sin cambios («Sí, adelante»).

1. **Datos** (`datos_atb.json`, cada número con su 出处):
   - en **转职固定数值**, 重装骑士: 80 / 100 / 100;
   - en **技能**, 重装骑士: 护盾持续秒数 15, 技能2持续秒数 5, 大招持续秒数 15, 被动1持续秒数 20; de las formas, lo que cambia
     respecto a datos_juego.json, 防御形态防御力 75 y 攻击形态攻击力 75 (los dos −50 siguen siendo 重装骑士_防御形态_攻击力 y
     重装骑士_攻击形态_防御力), y lo nuevo del PDF, en %: 防御形态速度 −20, 攻击形态速度 20, 防御形态嘲讽值 20, 攻击形态嘲讽值 −20;
   - en **队长效果**, 重装骑士: 防御形态造成伤害加成 15, 攻击形态受到伤害减免 15;
   - textos nuevos en zh/es/en: lo que el original dice en turnos, en segundos (专一 «接下来N秒», 转守为攻 y su fin sin daño,
     不倒城墙 y su estado, el estado de 转守为攻 y de 专一), y el estado de los compañeros con su efecto de líder;
   - descripciones_habilidades.json: la frase de la pasiva avanzada en los tres idiomas y los 6 niveles (防御形态 −50 / +75 /
     −20 / +20 | 攻击形态 +75 / −50 / +20 / −20: ataque, defensa, velocidad, odio).
2. **Ganchos nuevos**, neutros por defecto (código compartido: diferencial):
   - `ClaseJugador.forma()` (重装骑士形态; "" = la clase no tiene formas) y `Jugador.nombre_habilidad(ranura, forma)`
     (技能中文名() con 形态): las habilidades 1–3 se llaman según la forma; el 技能名 del Duelo y los botones de la escena le
     pasan la de ahora;
   - `ClaseJugador.odio_de_la_clase(jugador, base)`, como `velocidad_de_la_clase()`: `Unidad.odio_base_actual()` = lo de la
     clase × lo del líder (con él cambian el tope y el mínimo);
   - `ClaseJugador.energia_extra_basico(duelo)` (rama 重装骑士 de 玩家普攻(): 快充): `Duelo._ataque_basico()` la suma si acierta;
   - efecto de líder: `bono_dano_para_companeros(jugador)` y `reduccion_dano_para_companeros(jugador)` (en %). `CombateATB` los
     reparte con los demás a `ClaseJugador.bono_dano_de_equipo` / `reduccion_dano_de_equipo`, que el Duelo suma en
     玩家造成伤害加成() y 玩家受到伤害减免() (topes de siempre; la IA ya los lee de ahí); se quitan con 清空战斗状态; el estado
     de los compañeros, en `CombateATB.textos_estado()`. Para que cambie en el acto, la clase avisa con
     `Jugador.stats_cambiados` al cambiar de forma (cambian su ataque y su defensa de combate), y `CombateATB` ya reparte el
     efecto de líder con esa señal.
3. **`combate/clases/caballero_acorazado.gd`** (`CaballeroAcorazado extends ClaseJugador`), dado de alta en el Registro
   (posición 6):
   - la forma (防御形态 al empezar y al acabar cada combate) y 切换形态(): sus avisos, acaba 不倒城墙, empieza los 20 s de 专一 y
     avisa del cambio de stats;
   - ataque y defensa de la clase × (1 + % de la forma + 专一) (重装骑士形态加成()); velocidad y odio de la forma;
   - 防御形态: 举盾 (`Tanque.ganar_escudo()`, escudo de 15 s), 转守为攻 (5 s; lo gasta, y cambia de forma, el primer golpe que
     le hace daño: `al_recibir_dano()`), 不倒城墙 (15 s); 攻击形态: 大力打击, 转攻为守 y 全力打击 contra un enemigo
     (`accion_con_objetivo()` según la forma); 快充;
   - `reduccion_dano_recibido()` (转守为攻 + 不倒城墙) y `avanzar_tiempo()` (5, 15 y 20 s, con sus avisos);
   - estado (【forma】, 转守为攻, 不倒城墙 y 专一, en segundos) y efecto de líder;
   - IA de nivel 5: nada propio (la base cuenta solo el básico, que es lo que hace el original en 防御形态); las reglas del
     original, apuntadas en este documento para la fase 11.
4. **Escena y piloto**: el 重装骑士 en `--clases=` (posición 6) y en el selector de cada puesto (lo da el Registro); los botones
   con el nombre de la forma de ahora. El piloto no cambia.
5. **Pruebas** (`prueba_logica`, vistas en rojo antes), con números a mano: el 转职 y los datos; las seis habilidades, los dos
   cambios de forma (por 转攻为守 y por el golpe con 转守为攻) y 专一; las duraciones (5, 15 y 20 s); la velocidad (con el
   enfriamiento ajustado) y el odio de las formas (también con un 荆棘盾兵 líder); el efecto de líder (también cambiando en
   mitad del golpe de un enemigo); los nombres por forma; las comprobaciones de los combates simulados al día (el reparto
   nuevo del líder, lo que no puede quedar al acabar); combates simulados de varias clases con el 重装骑士; la diferencial;
   captura con `--captura`.

Decisiones mías, para que el usuario las corrija:
- tras un 转攻为守 que acierta, el enfriamiento de esa acción ya va con la velocidad de 防御形态 (5 / 0,8 = 6,25 s); si cambia
  por un golpe mientras se enfría, lo que le queda se ajusta en el paso siguiente del reloj (como el 狂战士);
- si el golpe que gasta 转守为攻 lo tumba, se gasta sin cambiar de forma (eljuego.py: «活着才切换形态»);
- 举盾 con el escudo lleno o 转守为攻 ya preparada: el aviso del original, sin gastar la acción (como eljuego.py y el 坦克).

Partes (un commit cada una): (1) datos, ganchos compartidos y diferencial; (2) la clase y sus pruebas; (3) escena, combates
simulados y captura; (4) arreglos de la revisión; (5) docs.

## Fase 10, 重装骑士 — hecho (2026-12-02)

Los 5 puntos de la estructura, tal cual (el usuario la aprobó sin cambios: «Sí, adelante»), en tres commits (e971655,
7447c8b, 67b8797) más el de la revisión y los docs. Sus respuestas están en `DISENO_ATB.md`, «重装骑士 en tiempo real (fase
10)»: contestó tres con AskUserQuestion, cambió un valor (el ataque de 攻击形态, +75 %) y aceptó lo demás. Lo que se ve en el
código no se repite aquí; las decisiones que no venían escritas:

- **Solo en tiempo real**, como el 前线装甲 y el 狂战士: no está en `escena_prueba` ni en la diferencial.
- **举盾 es la del 坦克** (`Tanque.ganar_escudo()`): el 坦克系加护盾 del original hace lo mismo, con los mismos textos.
- **Nombres por forma**: el 技能名 de los avisos y los botones va con la forma de ahora; los avisos que nombran 转守为攻 o
  不倒城墙 aunque ya haya cambiado (技能名(n, 形态='防御形态') del original) llevan esa expresión entera como variable (ver
  «Convenciones»).
- **El efecto de líder cambia en el acto**: el cambio de forma avisa con `Jugador.stats_cambiados` y `CombateATB` reparte
  con esa señal, también en mitad del golpe de un enemigo.
- **El enfriamiento tras 转攻为守** ya va con la velocidad de 防御形态; un cambio de forma por un golpe mientras se enfría
  ajusta lo que le queda en el paso siguiente (el mecanismo del 狂战士).
- **IA de nivel 5: no programada** (decisión del usuario: irá con la IA nueva, fase 11). La de ahora le ve solo el básico,
  que es lo que hace el original en 防御形态. Las reglas del original, para entonces:
  - 玩家最强一击 (líneas 2878–2883): en 攻击形态 añade 大力打击 (数值[5] % del ataque) si tiene 重装骑士_技能1消耗能量, 转攻为守
    (数值[6]) siempre y 全力打击 (数值[7]) si 大招能用().
  - 主动对策 (3135–3142): en 攻击形态, 敌人最痛的攻击(威胁), o la casilla 3 (变硬) si 该挡一下(威胁); frase «{敌人名字}趁你在
    攻击形态（防御力低），不跟你客气！» (en es y en, escrita a mano en el original).
  - 对策检查 (3185–3198): con 转守为攻 preparada (rama compartida con el 坦克, que ya está en
    `Tanque.contramedida_al_revisar()`), si la jugada pega → 等一回合或者平A(), «{敌人名字}看穿了你的【{技能2名字}】……»
    (技能名(2, 形态="防御形态")); si no, con 不倒城墙 activa y una jugada pesada (是重的招) → 等一回合或者平A(), «{敌人名字}在等你
    的【{大招名字}】减伤过去……». Es un elif: con las dos a la vez, solo vale la primera.
- **Revisión** (code-reviewer sobre 6a2fe0b..67b8797: fidelidad a eljuego.py y a las respuestas, combate por turnos,
  reparto del efecto de líder y pruebas): **nada de confianza alta**. Arreglado: las comprobaciones de velocidad y de
  ajustes de sus combates simulados podían salir de un 狂战士 del equipo; ahora los simulados las apuntan por clase. Se
  queda como está, con su motivo:
  - el efecto de líder se quita al acabar la acción en que cae el líder, no en el instante: hoy da igual (cada acción
    enemiga pega a uno solo); con las áreas enemigas (fase 11) habrá que quitarlo también en el acto;
  - la comprobación del reparto en los simulados pregunta a la propia clase lo que tiene que dar: no ve un número mal
    puesto en la clase (eso lo ven las comprobaciones con números a mano).
- **Visto en los combates simulados** (con el jugador automático; no es un fallo): 转守为攻 se pierde casi siempre sin daño
  en sus 5 s (186 de 228 veces), porque los enemigos actúan cada 2,8–10 s según el piso y no siempre van a por él; por eso
  llega poco a 攻击形态 (34 veces en 139 combates) y 全力打击 salió una sola vez. Se le comentó al usuario por si quiere
  tocar el balance.
- **Verificación**: `prueba_logica` 27.038 comprobaciones, sin `SCRIPT ERROR` (secciones «Tiempo real: nombres por forma,
  odio de la clase, energía del básico y daño que da el líder», «重装骑士: 转职, datos, formas y la habilidad 1», «转守为攻,
  转攻为守 y 专一», «不倒城墙, 全力打击, el básico y 快充», «velocidad, odio y efecto de líder» y «combates enteros con el
  重装骑士 en el equipo»), con los números a mano: 转职 80 / 100 / 100 (vida 100 → 80; con 60, 40; con 10, 1); en 防御形态,
  ataque 50, defensa 175, velocidad 80 y odio 120 (96 con un 荆棘盾兵 líder); en 攻击形态, 175 / 50 / 120 / 80 (64); 举盾
  43,75 hasta 131,25, con 25 de energía y 15 s; 大力打击 131,25 × 0,75; 转守为攻 −25 % (20 × 150 / 325 × 0,75), el cambio a
  攻击形态 y lo que le queda del enfriamiento, 5,25 s a 80 → 3,5 s a 120; 转攻为守 87,5 × 0,75 y su enfriamiento ya a 80
  (6,25 s); 专一 +30 % (205) durante 20 s y otra vez con el otro stat; 不倒城墙 −35 % (−60 % con 转守为攻) durante 15 s, que se
  acaba al cambiar de forma; 全力打击 175 × 0,75; 快充 +10; el líder, +15 % (25,875) y −15 % (× 0,85), en el acto al cambiar
  de forma. Vistas en rojo: los ganchos rotos (16 fallos) y la clase con un esqueleto vacío (124). 139 combates simulados
  con el 重装骑士 en equipos de 2–4 (120 y los que hicieron falta para verlo todo), sin estados imposibles ni «resources
  still in use», y «misma semilla, mismo combate» con un 重装骑士 que cambia de velocidad mientras se enfría. Diferencial
  sin ninguna diferencia: semilla 12 × 3.000 tras la parte 1 (5.531.918 valores) y semilla 13 × 3.000 sobre 67b8797
  (5.617.640). `--auto` con el 重装骑士 de líder y capturas con `--captura` (a los 8 s y a los 24 s), sin errores.
- **Pendiente, para la fase que toque**: las otras 3 clases (siguiente, 虎杖悠仁: las dudas S2, su vida, y S5, la velocidad
  de su definitiva; su efecto de líder, con lo que gana el propio líder); la IA nueva (fase 11), con lo del 重装骑士 (arriba)
  y el efecto de líder quitado en el acto cuando lleguen las áreas enemigas.

## Fase 10, 虎杖悠仁 (gagagugu): estructura propuesta (2026-12-02)

Con las respuestas del usuario (`DISENO_ATB.md`, «虎杖悠仁 (gagagugu) en tiempo real (fase 10)»: aceptó las propuestas S2, P8 y
G1–G11 y contestó las cuatro de la definitiva: tiempo a ¼, 2 s de juego en total, 20 de energía solo si acierta). Aprobada por
el usuario sin cambios («Sí, adelante»). Solo en tiempo real, como las otras tres de la fase 10. El 虎杖 de eljuego.py es el viejo: de él se toma la pasiva avanzada
(虎杖悠仁暴击了(), 虎杖悠仁新的战斗(), su rama de 更新最终数值()), la pasiva 1 (虎杖悠仁真实伤害()) y el 转职; lo demás, de la
descripción nueva.

1. **Datos** (`datos_atb.json`, cada número con su 出处):
   - **转职固定数值**, 虎杖悠仁: 125 / 50 / 50 (S2);
   - **技能**, 虎杖悠仁: 普攻敌人当前生命值比例 20, 技能1敌人已损失生命值比例 20, 技能1获得能量 10, 大招每次消耗能量 20,
     大招最多次数 5, 大招点击秒数 2 (de juego), 大招时间流速 0.25, 被动2间隔秒数 5 (las cifras fijas de la descripción nueva
     que no tenían clave);
   - **队长效果**, 虎杖悠仁: 每倒下一个队友暴击率 5, 每倒下一个队友暴击伤害 20, 超出上限每点暴击伤害 10 (el tope, el
     虎杖悠仁_暴击率上限 de datos_juego.json);
   - **名字** (nuevo): la fila de 虎杖悠仁 con «gagagugu» en zh, es y en (P8), que `Idioma` pone encima de 名字翻译表 y
     中文显示名字表;
   - textos nuevos en zh/es/en: 赝拳 (usarla, ya preparada, su estado), la definitiva (empieza con el tiempo lento, cada
     golpe, se acaba, su estado) y el estado del líder («队长效果:暴击率+X,暴击伤害+Y»); los avisos de números (G8) usan los
     del original por la señal de depuración;
   - descripciones_habilidades.json, en los tres idiomas y los 6 niveles, si G1 y G10 se quedan: «普攻的暴击率从10开始» →
     «暴击率从10开始» y «能量>20» → «能量≥20».
2. **Ganchos nuevos**, neutros por defecto (código compartido: diferencial):
   - `ClaseJugador.golpe_verdadero(duelo)` (虎杖悠仁真实伤害()): `Duelo.atacar_enemigo()` lo pregunta antes de la tirada del
     acierto (la clase tira el dado; las demás no tiran nada) y, si sale, quita la defensa y avisa tras acertar, como el
     original;
   - `ClaseJugador.critico_seguro_del_golpe(duelo)`: el golpe que va a dar acierta y es crítico seguro (赝拳);
   - `ClaseJugador.al_empezar_el_combate(duelo)` (虎杖悠仁新的战斗()): `CombateATB.anadir_personaje()` lo llama antes de
     清空战斗状态, como el original;
   - lo que gana el propio líder, ahora también en crítico: `critico_del_propio_lider()` y `dano_critico_del_propio_lider()`
     → `ClaseJugador.critico_de_equipo` / `dano_critico_de_equipo`, que `CombateATB` reparte con lo demás y quita al acabar;
     el tope y lo que pasa de él los aplica la clase; el estado del líder, en `CombateATB.textos_estado()`;
   - **tiempo lento**: `ClaseJugador.ritmo_del_tiempo(duelo)` (1 = normal): `CombateATB.avanzar()` multiplica el reloj por el
     menor de los personajes en pie (sin nadie que lo baje, por 1: las cuentas de siempre no cambian ni un bit);
   - **acción de varios toques**: `ClaseJugador.enemigo_obligado(duelo)` (la acción en curso tiene que ir contra ese
     enemigo: `CombateATB.objetivos_al_alcance()` solo ofrece ese) y el Callable `Duelo.gastar_la_accion`, con el que la
     clase empieza su enfriamiento cuando la acción se acaba sola (se le acaba el tiempo de pulsar o cae su enemigo);
     mientras tanto sigue lista con `sigue_lista_tras()`, como la definitiva del 前线装甲;
   - `Jugador`: la rama 虎杖 de 更新最终数值() (su crítico y su daño crítico, solo los base: sin amuletos ni pasiva
     pre-avanzada) y el 转职 con la fila de 转职固定数值 encima de lo suyo; `Jugador.CLASE_IDATORI` pasa a `CLASE_GAGAGUGU`.
3. **`combate/clases/gagagugu.gd`** (`Gagagugu extends ClaseJugador`), dado de alta en el Registro (posición 7):
   - básico: el 20 % de la vida que tiene el enemigo, como daño extra (`dano_extra_basico()`: la IA de ahora ya lo cuenta);
     右拳: % del ataque + 20 % de la vida que le falta al enemigo, +10 de energía si acierta;
   - 赝拳 (G4) y su crítico que solo cura; pasiva 1 (G5); pasiva 2 cada 5 s de juego (G6); pasiva avanzada (G7) en
     `tras_decidir_critico()`, sobre su crítico y daño crítico base, y el combate nuevo en `al_empezar_el_combate()`;
   - definitiva (G9, G10): contra un enemigo al alcance; cada orden, un golpe (el primero, al activarla); 2 s de juego en
     total con el tiempo a ¼; 20 de energía por golpe que acierta; el quinto, crítico seguro; se acaba al dar el quinto, sin
     20 de energía, al caer su enemigo o a los 2 s, y entonces empieza el enfriamiento; mientras dura, solo la definitiva y
     sin moverse;
   - crítico y daño crítico de combate con lo del líder (G11: tope 95, cada punto de más, +10 de daño crítico) y su efecto de
     líder (los compañeros caídos); estado (赝拳 preparada; la definitiva: golpes y segundos que quedan);
   - IA de nivel 5: nada propio (fase 11; la de ahora le ve el básico con su 20 %). La extensión pendiente de
     `IAEnemigo._esquiva_del_jugador()` (la esquiva del 虎杖 viejo) se queda en 0 y se anota que el nuevo no esquiva.
4. **Escena y piloto**: gagagugu en `--clases=` (posición 7) y en el selector; durante la definitiva el botón vuelve a pegar
   al mismo enemigo y el reloj enseña que va lento. El piloto no cambia (pulsa en cada paso mientras puede).
5. **Pruebas** (`prueba_logica`, vistas en rojo antes), con números a mano: el 转职 (125 / 50 / 50, crítico 10, daño crítico
   150; los amuletos no suben su crítico), el nombre en los tres idiomas, el básico y el 右拳 con su 20 %, 赝拳, la pasiva 1
   (orden de las tiradas), la pasiva 2, la avanzada (topes, energía, curación) y el combate nuevo (10 → 8, mínimos), la
   definitiva entera (energía, quinto golpe, los cuatro finales, el enfriamiento después, el reloj a ¼ en tiempo de verdad),
   el efecto de líder (con el tope y lo convertido, sin tocar su pasiva); las comprobaciones de los combates simulados al
   día; combates simulados de varias clases con gagagugu; «misma semilla, mismo combate» con una definitiva; la
   diferencial; captura con `--captura`.

Decisiones mías, para que el usuario las corrija:
- si su enemigo se le va del alcance en mitad de la definitiva, no puede seguir pegando y se acaba con los 2 s;
- si gagagugu cae en mitad de la definitiva, el tiempo vuelve a su ritmo (solo cuentan los personajes en pie); con dos
  definitivas a la vez (en las pruebas) el ritmo no se multiplica: vale el ¼;
- el ritmo nuevo vale desde la siguiente llamada a `avanzar()` (en la pantalla, el fotograma siguiente).

Partes (un commit cada una): (1) datos, ganchos compartidos, `Jugador`, `Idioma` y diferencial; (2) la clase y sus pruebas;
(3) escena, combates simulados y captura; (4) arreglos de la revisión; (5) docs.

## Fase 10, 虎杖悠仁 (gagagugu) — hecho (2026-12-02)

Los 5 puntos de la estructura, tal cual (el usuario la aprobó sin cambios: «Sí, adelante»), en tres commits (75fca97, 51536db,
efcfa1c) más el de la revisión (3cabe0e) y los docs. Sus respuestas están en `DISENO_ATB.md`, «虎杖悠仁 (gagagugu) en tiempo real
(fase 10)»: aceptó todas las propuestas y contestó cuatro con AskUserQuestion; en una no eligió la recomendada (los 2 s para
pulsar son de tiempo de juego, no de reloj). Lo que se ve en el código no se repite aquí; las decisiones que no venían escritas:

- **Solo en tiempo real**, como las otras tres de la fase 10: no está en `escena_prueba` ni en la diferencial (que sigue
  comparando lo compartido; el nombre gagagugu se parchea también en el original, `aplicar_cambios_del_usuario()`).
- **La definitiva, acción de varios toques**: la primera orden la activa y da el primer golpe; las siguientes pegan al mismo
  enemigo (`enemigo_obligado()`: la escena pega con cada pulsación sin elegirlo); sigue lista (`sigue_lista_tras()`); los 2 s los
  cuenta la clase en segundos de juego y el reloj va a ¼ (`ritmo_del_tiempo()`) para el trozo entero de `avanzar()` (en la
  pantalla, un fotograma). Se acaba en el acto al dar el quinto o sin energía para otro; si cae su enemigo (también por un golpe
  suyo) o se acaban los 2 s, en el paso siguiente, con `Duelo.gastar_la_accion` (lo encontró la revisión: el jefe de una derrota
  de guion vuelve a 1 de vida y no cae). La misma semilla da el mismo combate vaya el reloj como vaya.
- **La energía de cada golpe se gasta tras el golpe**, como las demás habilidades con coste del original: con la barra llena,
  los +10 de un crítico no caben antes de gastar los 20.
- **Avisos**: los que solo dicen números (las dos curaciones, los cambios del crítico al criticar y al empezar combate) van por
  la señal de depuración; el del daño verdadero, en el registro (es el del original y no es un número).
- **El efecto de líder se reparte también tras el tiempo** de las clases en cada paso (`CombateATB._paso()`): lo encontraron los
  combates simulados (un 狂战士 líder y la curación de 喘口气, que cambia una vida fuera de una acción). Para las clases de antes
  no cambia nada.
- **El estado del líder** enseña lo que gana de verdad (`critico_del_lider_en_combate()`: con el tope de 95, lo que pasa va al
  daño crítico; lo encontró la revisión).
- **Pasiva 2**: cuenta desde que se tiene (en combate, desde que empieza la batalla); con la vida llena no cura ni avisa.
- **El 20 % del básico** va por `dano_extra_basico()`: la IA de ahora lo ve con su básico. `IAEnemigo._esquiva_del_jugador()` (la
  esquiva del 虎杖 viejo) se queda en 0, anotado.
- **Revisión** (un revisor de encargo acotado sobre 074a471..efcfa1c: fidelidad, seguridad del código compartido, la definitiva y
  las pruebas, con los números a mano recalculados): nada de gravedad alta ni media; tres de gravedad baja, los tres arreglados en
  3cabe0e (el estado del líder con lo que gana de verdad; la definitiva contra el jefe de una derrota de guion; cortar el tiempo
  de las clases si una acción que se acaba sola acaba el combate) y los dos huecos de prueba que vio, cubiertos.
- **Verificación**: `prueba_logica` 27.358 comprobaciones, sin `SCRIPT ERROR` (secciones «Tiempo real: daño verdadero y crítico
  seguro de la clase, combate nuevo, crítico del líder, tiempo lento y acciones de varios toques», «gagagugu (虎杖悠仁): datos,
  nombre, combate nuevo, el básico (左拳) y el 右拳», «赝拳, pasivas 1 y 2, pasiva avanzada y combate nuevo», «la definitiva
  (轮拳上阵), con el tiempo a ¼», «efecto de líder» y «combates enteros con gagagugu en el equipo»), con los números a mano: el
  转职 125 / 50 / 50 con crítico 10 → 8 al empezar el combate; 左拳 (25 + 40) × 0,75 = 48,75; 右拳 (25 + 9,75) × 0,75; el 赝拳,
  crítico seguro con tiradas de fallar (73,125) que solo cura (5); la pasiva avanzada 8 → 10, 150 → 175, +10, con sus topes (95,
  400); la pasiva 1 a 65 sin defensa; la pasiva 2, 1,25 cada 5 s; el combate nuevo 50 → 40 y 175 → 165, 1,1 → 1 y 155 → 150; la
  definitiva 14,0625 por golpe, 1 s de reloj = 0,25 s de juego, el fallo que no gasta pero cuenta, el crítico de en medio (80 +
  10 − 20), el quinto con 1,75 y sus cuatro finales; el líder 8 + 5 = 13, 93,75 + 5 → 95 con 37,5 de daño crítico, y el 狂战士
  líder que ve en el acto la curación de 喘口气. Vistas en rojo: los ganchos sin comportamiento (29 fallos), la clase con un
  esqueleto vacío (84) y los arreglos de la revisión (6). 120 combates simulados con gagagugu en equipos de 2–4, sin estados
  imposibles ni «resources still in use», en los que sale todo lo suyo (左拳 417, 右拳 124, 赝拳 133 y ya preparado 33, la
  definitiva 99 con el quinto golpe 8 veces, daño verdadero 14; por depuración y nunca en el registro: curación del crítico 101,
  crítico de la pasiva avanzada 68, 喘口气 190; de líder con su efecto en 28 combates, crítico por caídos en 6, tiempo lento en
  13), y «misma semilla, mismo combate» con una definitiva (×1 en pasos de 1/60 s y ×3 en pasos de 1 s). Diferencial sin
  ninguna diferencia: semilla 14 × 3.000 tras la parte 1 (5.563.712 valores), semilla 15 × 3.000 sobre efcfa1c (5.529.424) y
  semilla 16 × 3.000 sobre 3cabe0e (5.426.932). `--auto` con gagagugu de líder (gana, con la definitiva golpe a golpe) y captura
  con `--captura`, sin errores.
- **Pendiente, para la fase que toque**: las otras 2 clases (siguiente, 拳脚武师: S1 para él; S5 ya contestada, el tiempo a ¼ en
  sus combos salvo que el usuario diga otra cosa; sus combos «不结束回合» pueden usar el tiempo lento y `sigue_lista_tras()`; su
  efecto de líder, capas de −10 % de defensa en el enemigo, como la pasiva 2 del 刺客); la IA nueva (fase 11) tendrá que saber de
  su definitiva y del tiempo lento; R5 (el daño verdadero que se salta el escudo), también para su pasiva 1; con las pociones (fase
  12), el reparto del efecto de líder en cada paso ya cubre las vidas que cambian con el tiempo.

## Fase 10, 拳脚武师: estructura propuesta (2026-12-04)

Aprobada por el usuario sin cambios («Sí, adelante»). Con las respuestas del usuario (`DISENO_ATB.md`, «拳脚武师 en tiempo real
(fase 10)»: 2 s de juego en total para pulsar; si no
pulsa, remata solo; el remate va al último enemigo al que pegó o, si no está, al más cercano a su alcance; las capas del líder
siguen si cae). Solo en tiempo real, como las otras cuatro de la fase 10. Del original: 拳脚武师出招(), 拳脚武师大招(),
拳脚武师锁住了(), 大招能用(), 大招要多少能量(), 普攻能暴击(), 拳脚武师被动1伤害() y 被动2伤害(), sus ramas de 回合结束(),
清空战斗状态() y 战斗状态文字(); el 转职 (stats fijos, sin energía) y el 突破 del 刺客 ya están portados.

1. **Datos** (`datos_atb.json`, cada número con su 出处):
   - **技能**, 拳脚武师: 连招时间流速 0.25 (S5), 连招点击秒数 2 (Q3);
   - **队长效果**, 拳脚武师: 每层防御力降低 10, 持续秒数 5, 最多层数 3;
   - textos nuevos en zh/es/en, los del original que hablan de turnos pasados a tiempo real: sin crítico «>> 没暴击，进入冷却。»;
     el combo sigue «>> 连招！【连招】{n}/{máx}，换成【{姿势文字}】（时间变慢了，{剩余秒数}秒内接着出招）»; el combo se acaba
     «>> 连招结束，【连招】归0。»; el remate automático «>> 时间到了，自动用【{技能名(3)}】收尾！» y, sin nadie a su alcance,
     «>> 时间到了，身边没有敌人，连招结束，【连招】归0。»; su estado «【连招】{n}/{máx}(还剩{s}秒)»; el del enemigo con capas
     «队长效果:防御力-X%(n/3层,还剩s秒)». Los demás, los del original (el de las 4 capas, las posturas, 拳脚并用…);
   - descripciones_habilidades.json, en los tres idiomas y los 6 niveles, la frase de la pasiva avanzada: «(连招的时候时间变慢,
     2秒内可以继续点击,不点击的话自动用【拳脚并用】收尾)».
2. **Código compartido** (neutro por turnos: diferencial):
   - `Enemigo`: las capas de defensa rota (capas, tope, % por capa, segundos) y `defensa_en_combate()`, la defensa con ellas,
     que pasan a usar todos los que miran la defensa del enemigo en combate (`Duelo.atacar_enemigo()` y
     `dano_extra_al_enemigo()`, `IAEnemigo`, la IA del 荆棘盾兵, 变硬 y su tope, el bloque del enemigo de `TextoEstado`);
     `CombateATB._paso()` baja su cuenta (al acabarse se van todas, sin aviso) y `TextoEstado.estados_enemigo()` las enseña;
   - gancho `ClaseJugador.tras_golpe_del_equipo(duelo, quien)`: lo que hace el líder cuando acierta un golpe de alguien de su
     equipo, él incluido (`duelo`: el del líder con ese enemigo); `CombateATB._al_acertar()` se lo pide en el acto, tras el
     daño de ese golpe, si el efecto de líder está activo;
   - Callable `Duelo.al_alcance`: los duelos del personaje con los enemigos vivos a su alcance, el más cercano primero (a
     igualdad, el que salió antes); lo usa el remate automático, que sale desde `avanzar_tiempo()`.
3. **`combate/clases/artista_marcial.gd`** (`ArtistaMarcial extends ClaseJugador`), dado de alta en el Registro (posición 8):
   - estado: postura (【拳】 / 【脚】), capas del combo, segundos que le quedan para pulsar y el último enemigo al que pegó;
   - sin energía (`usa_energia()`, coste 0), 寸拳 sin crítico (`basico_puede_criticar()`), los cuatro golpes contra un enemigo;
     lo que se ofrece (`accion_disponible()`: la habilidad de su postura con menos de 4 capas; 拳脚并用 con 1 o más, también
     en `definitiva_disponible()`; el 寸拳 siempre);
   - 拳打 / 脚踢 y 拳脚并用 con las pasivas 1 y 2, como en eljuego.py;
   - el combo, con los ganchos que ya hay: `sigue_lista_tras()` (tras un crítico), `al_gastar_la_accion()` (si se acaba: capas a
     0 con su aviso), `ritmo_del_tiempo()` (¼ mientras tenga capas), `puede_moverse()` (no con capas) y `avanzar_tiempo()` (los
     2 s y el remate automático, que luego empieza el enfriamiento con `Duelo.gastar_la_accion`);
   - su estado (postura; capas con los segundos que quedan) y su efecto de líder (`tras_golpe_del_equipo()`: una capa al
     enemigo de ese golpe);
   - IA de nivel 5: nada propio (fase 11); la de ahora le ve el 寸拳 sin crítico. Sus reglas del original, para entonces:
     拳脚武师一回合伤害() (lo que puede hacer en un turno: hasta 4 críticos seguidos, cada uno con su probabilidad, y el remate
     que más daño haga) y la rama de 主动对策() (变硬 si puede y no tiene escudo, «怕被你连招，先变硬！»; si no, el golpe que más
     duela, «知道你很脆，想速战速决！»); 对策检查() no tiene rama suya.
4. **Escena y piloto**: 拳脚武师 en `--clases=` (posición 8) y en el selector; los botones ya se apagan según
   `accion_disponible()` y el reloj ya enseña el tiempo lento. El piloto no cambia (pulsa en cuanto puede); si en los combates
   simulados no sale el remate automático, esa prueba usa un piloto que a veces deja pasar el tiempo.
5. **Pruebas** (`prueba_logica`, vistas en rojo antes), con números a mano: 寸拳 sin crítico ni energía; 拳打 / 脚踢 con la
   pasiva 1 y las capas de antes; el crítico que sigue (listo, cambia de postura, reloj a ¼, 2 s en total en tiempo de verdad);
   sin crítico (enfriamiento, capas a 0, la postura se queda); el tope de 4; 拳脚并用 con las capas y la pasiva 2; el 寸拳 en
   mitad del combo; sin moverse; otro enemigo tras caer el primero; el remate automático (al último, al más cercano, sin
   nadie); el efecto de líder (1–3 capas, −10 / −20 / −30 % de la defensa, renovar, acabarse a los 5 s, el golpe que la pone no
   la aprovecha, sus propios golpes, el daño extra no, el líder caído); el estado del enemigo; combates simulados con el
   拳脚武师; «misma semilla, mismo combate» con un combo; la diferencial; captura con `--captura`.

Decisiones mías, para que el usuario las corrija:
- los 2 s empiezan con el primer crítico y los siguientes no los alargan; el «último enemigo» es el del último crítico (un
  golpe sin crítico acaba el combo);
- el remate automático es un golpe normal (puede fallar o ser crítico, sube el odio, cuenta para los efectos de líder) y luego
  empieza su enfriamiento;
- las capas del líder no salen en el registro (solo en el estado del enemigo, como el 扰乱 del 刺客 al acabarse); si cae el
  líder, ni se ponen nuevas ni se renuevan las que hay;
- la defensa rota vale también para 变硬 (lo que gana y su tope) y para lo que ve la IA de ahora;
- si el 拳脚武师 cae en mitad del combo, el tiempo vuelve a su ritmo (solo cuentan los personajes en pie).

Partes (un commit cada una): (1) datos, código compartido y diferencial; (2) la clase y sus pruebas; (3) escena, combates
simulados y captura; (4) arreglos de la revisión; (5) docs.

## Fase 10, 拳脚武师 — hecho (2026-12-04)

Los 5 puntos de la estructura, tal cual (el usuario la aprobó sin cambios: «Sí, adelante»), en tres commits (76fbf37, 04f0cf4,
f0ad319) más el de la revisión (9c07419) y los docs. Sus respuestas están en `DISENO_ATB.md`, «拳脚武师 en tiempo real (fase 10)»:
aceptó la lista de propuestas y contestó cinco con AskUserQuestion; en tres no eligió la recomendada (los 2 s cuentan en total
desde el primer crítico; si no pulsa, remata solo; si cae el líder, las capas que hay siguen hasta acabarse). Lo que se ve en el
código no se repite aquí; las decisiones que no venían escritas:

- **Solo en tiempo real**, como las otras cuatro de la fase 10: no está en `escena_prueba` ni en la diferencial (que sigue
  comparando lo compartido). El 转职 (stats fijos de 拳脚武师_X, sin energía) y el 突破 del 刺客 ya estaban portados.
- **El combo con los ganchos que ya había**: un 拳打 / 脚踢 crítico deja al personaje listo (`sigue_lista_tras()`), con el tiempo
  a ¼ (`ritmo_del_tiempo()`) y sin moverse; cualquier otra acción que sale (también el 寸拳 y moverse) acaba el combo en
  `al_gastar_la_accion()`, con el aviso de 回合结束() pasado a tiempo real. Los 2 s los cuenta la clase en segundos de juego desde
  el primer crítico; al acabarse, el remate automático sale desde `avanzar_tiempo()` y pide el enfriamiento con
  `Duelo.gastar_la_accion`, como la definitiva del gagagugu.
- **El remate automático** busca a su enemigo con `Duelo.duelos_al_alcance()` (nuevo: los duelos con los enemigos vivos a su
  alcance, del más cercano al más lejano, a igualdad el que salió antes): el último al que pegó si está en la lista; si no, el
  primero; sin nadie, el combo se pierde con su aviso. Es un golpe normal (puede fallar o ser crítico, sube el odio, cuenta para
  los efectos de líder).
- **La defensa rota** (efecto de líder) vive en el `Enemigo` (capas, tope, % por capa, segundos) y la pone el gancho nuevo
  `ClaseJugador.tras_golpe_del_equipo()`, que `CombateATB._al_acertar()` le pide al líder en el acto con cada golpe que acierta
  (ya hecho su daño: la capa vale desde el siguiente). `Enemigo.defensa_en_combate()` la aplica en todo lo que mira la defensa del
  enemigo (golpes, daño extra, la IA de ahora, 变硬 y su tope, los textos); sin capas da la defensa de siempre (por turnos, nada
  cambia: diferencial sin diferencias). Las capas no salen en el registro, solo en el estado del enemigo; si cae el líder, ni se
  ponen nuevas ni se renuevan, y las que hay se acaban a sus 5 s.
- **La escena** enseña «—» de energía para una clase que no la usa (有能量条()).
- **Las pruebas** usan, para los combates simulados, un piloto que a veces deja pasar el tiempo del combo (`PilotoQueDuda`, una
  tirada suya por cada capa nueva: una de cada tres): con el de siempre, que pulsa en cuanto puede, el remate automático no
  saldría nunca.
- **Revisión** (un revisor de encargo acotado sobre 23ea4b3..f0ad319: fidelidad, seguridad del código compartido y las pruebas, con
  los números a mano recalculados): nada en la fidelidad de la clase ni en el código compartido por turnos. Uno de gravedad media:
  las capas bajan el tope del escudo de 变硬 pero no el escudo que ya tenía, y la comprobación de estados imposibles de los
  combates simulados lo habría dado por malo (ahora mira el tope sin capas; y la estimación de 变硬 de la IA de ahora ya no puede
  bajar un escudo que pase del tope de ahora). Un hueco de gravedad media: ninguna prueba distinguía que el remate fuese al
  *último* enemigo. Y varios de gravedad baja (la postura que se queda en【脚】, el caído que no cuenta sus segundos, 变硬, la IA y
  el bloque de estado con capas, el remate como golpe normal que puede ser crítico y pone su capa, el líder caído que no renueva
  las capas). Todo arreglado o cubierto en 9c07419 (vistas en rojo las dos que lo pedían).
- **Verificación**: `prueba_logica` 27.608 comprobaciones tras la revisión, sin `SCRIPT ERROR` (secciones «Tiempo real:
  defensa rota del enemigo, golpes del equipo para el líder y enemigos al alcance», «拳脚武师: datos, el 寸拳, 拳打 / 脚踢, el combo
  hasta el tope y el 拳脚并用», «… el combo en tiempo real», «… pasivas 1 (借力打力) y 2 (谢幕)», «… efecto de líder (defensa
  rota)» y «combates enteros con el 拳脚武师 en el equipo»), con los números a mano: 寸拳 22,5 × 0,75 = 16,875 sin crítico ni
  energía; 拳打 15 → 11,25 y su crítico 16,875; 拳脚并用 con 4 capas 60 → 45; la pasiva 1 (15 + 7,5) × 1,5 × 0,75 y (15 + 15) ×
  0,75; la pasiva 2 (15 + 8 % de lo que le falta) × 0,75; 1 s de reloj = 0,25 s de juego, los 2 s que no se alargan, el remate
  automático (22,5 al último; al más cercano a igualdad, el que salió antes; sin nadie, perdido) con el enfriamiento ya corriendo
  ese paso; la defensa rota 50 → 45 → 40 → 35 (y el tope de 变硬, 52,5), golpes con ella (30 × 150 / 190, 22,5 × 150 / 195, 60 ×
  150 / 185), a los 4,95 s siguen y a los 5 s se van, el líder caído. Vistas en rojo: lo compartido sin comportamiento (16
  fallos) y la clase con un esqueleto vacío (70). 120 combates simulados con el 拳脚武师 en equipos de 2–4, sin estados imposibles
  (寸拳 507, 拳打 150, 脚踢 23, combos 37, 拳脚并用 16, sin crítico 136, el combo que se acaba 18, remates automáticos 14 y 2 sin
  nadie; de líder con su efecto en 38 combates, con capas en 37 y con las 3 en 22; el tope de 4 capas no salió: se prueba a
  mano), y «misma semilla, mismo combate» con un combo (×1 en pasos de 1/60 s y ×3 en pasos de 1 s). Diferencial sin ninguna
  diferencia: semilla 17 × 3.000 tras la parte 1 (5.707.098 valores), semilla 18 × 3.000 sobre f0ad319 (5.653.623) y semilla 19 ×
  3.000 sobre 9c07419 (5.700.761). `--auto` con el 拳脚武师 de líder (semilla 5: un combo que acaba el 寸拳) y capturas con
  `--captura`, sin errores.
- **Pendiente, para la fase que toque**: la última clase (siguiente, el 商人: clase base, sin 转职; su efecto de líder, revivir
  pagando oro en 3 s, depende de las monedas y de cómo se revive; al revivir a alguien habrá que decidir qué pasa con el estado de
  clase que tenía al caer, como el combo de un 拳脚武师 que cayó en mitad: hoy se queda tal cual hasta que acaba el combate); la IA nueva (fase 11) tendrá que saber de su combo, del tiempo
  lento y de la defensa rota (las reglas de su IA de nivel 5 del original están en su estructura propuesta); con las pociones
  (fase 12), decidir si se pueden usar en mitad del combo.

## Fase 10, 商人: estructura propuesta (2026-12-05)

Aprobada por el usuario sin cambios («Sí, adelante»). Con las respuestas del usuario (`DISENO_ATB.md`, «商人 en tiempo real (fase 10)»: aceptó N1–N16 y contestó las cuatro preguntas,
las cuatro distintas de la recomendada: el 进阶被动 se compra una vez y ya es el 进阶, sin 准进阶; los aturdimientos no se suman,
se queda el más largo; revivir cuesta 50 + caídas de antes × 25; el 技能1 también le cura a él, con su 被动1). Es el 商人 nuevo
del 2026-12-05, no el de eljuego.py (de este solo quedan los stats de `商人()`). Solo en tiempo real, como las otras cinco de la
fase 10.

1. **Datos** (`datos_atb.json`, cada número con su 出处; `datos_juego.json` no se toca):
   - **初始数值改动** (nuevo), 商人: 普攻获得能量 15 (`Jugador.crear()` lo pone encima de 职业初始数值);
   - **技能等级** (nuevo), 商人: 技能位置 [0, 1, 1, 2, 2, 3, 3, 4, 5] y la tabla de N2 (básico %, cura fija, cura % de su vida
     máxima, 技能2 %, segundos de aturdimiento, 悬赏 % de daño, 悬赏 oro, 被动1 %, 被动2 s), que `Jugador` usa en vez de
     等级表_商人 / 技能位置_商人;
   - **技能**, 商人: 技能1消耗能量 25, 技能2消耗能量 30, 进阶被动间隔秒数 3, 进阶被动获得能量 5;
   - **队长效果**, 商人: 复活秒数 3, 复活基础花费 50, 每次阵亡加价 25, 复活生命值比例 50, 每人最多复活次数 2;
   - **技能名字** (nuevo), 商人: 1 人身保险, 2 砸钱, 3 悬赏令, 4 快速理赔, 5 赏金猎人 (`Jugador.nombre_habilidad()` lo pone
     encima de 技能名字表), y en **名字** los tres nuevos con es / en (N13);
   - textos nuevos en zh/es/en (文本): usar el 技能1 (en otro y en sí mismo), lo curado y el enfriamiento quitado (depuración), el
     aturdimiento del 技能2, el 悬赏 (ponerlo, pasarlo a otro, cobrarlo), el aturdimiento del 被动2 (depuración), revivir, y los
     estados «眩晕(还剩X秒)» y «悬赏:受到的伤害+X%»;
   - `descripciones_habilidades.json`, su fila 商人 entera, en los tres idiomas y los 6 niveles (manda el chino; es y en lo
     copian): las 7 líneas nuevas con los números de N2 («恢复» en el 技能1; la línea 7, el 进阶被动).
2. **Código compartido** (neutro por turnos: diferencial):
   - **Aturdir** en la `Unidad` (para los dos bandos): `segundos_aturdida`, `aturdir(s)` (se queda el más largo) y `lista()`, que
     ya no lo está mientras dura; `CombateATB._paso()` no le baja el enfriamiento mientras está aturdida (baja el aturdimiento y,
     si se acaba ya lista, avisa con `unidad_lista`); al caer se quita. Estado: «眩晕(还剩X秒)», también de los enemigos
     (`CombateATB.textos_estado_enemigo()`, que la escena usa en vez de `TextoEstado.estados_enemigo()`).
   - **El 悬赏 en el `Enemigo`** (quién lo puso, % de daño de más, aturdimiento por daño, oro) y `Enemigo.dano_recibido_de_mas()`:
     el `Duelo` lo suma al bono de daño de cada golpe (`bono_dano_al_enemigo()`) y del daño extra (que hasta ahora no llevaba
     bono), con el tope de siempre; también la IA de ahora (`IAEnemigo` y la estimación del 荆棘盾兵). Sin 悬赏 da 0: por turnos
     nada cambia.
   - **Daño al enemigo**: señal nueva del `Duelo` para el daño extra (los golpes ya avisan con `golpe_acertado`); con las dos,
     `CombateATB` aturde al enemigo del 悬赏 (被动2). Al caer un enemigo con 悬赏 (salvo en una derrota), cobra el oro.
   - **La bolsa del equipo**: `CombateATB.monedas` (la pone quien crea el combate; señal `monedas_cambiadas`),
     `oro_extra_del_equipo()` (el del líder; sin líder, el del primero; N15) y ganar oro como 获得金币() (con el redondeo de
     Python, `Idioma.redondear()`).
   - **Acciones sobre un compañero** (la primera: el 技能1): `ClaseJugador.accion_con_companero()` y
     `usar_habilidad_con_companero(duelo, accion, companero)` (el duelo propio del compañero), `Duelo.usar_con_companero()`,
     `CombateATB.companeros_al_alcance()` (en pie y a su alcance, él incluido), `necesita_companero()` y `ordenar()` con un
     personaje de objetivo. Callables nuevos del `Duelo`: `acortar_enfriamiento` (el % de lo que le queda; al que está actuando, del
     enfriamiento que empieza al acabar), `aturdir` (al enemigo del duelo) y `poner_recompensa` (quita el 悬赏 de antes de ese
     商人 y lo pone en el enemigo del duelo).
   - **Revivir** (efecto de líder; ganchos neutros de `ClaseJugador`: `segundos_para_revivir()`, `precio_de_revivir(caídas de
     antes)`, `vida_al_revivir()`, `veces_que_revive_a_cada_uno()`): `CombateATB` apunta cada caída de un compañero del líder
     (precio fijado al caer, con las caídas del equipo de antes) y la cuenta de 3 s; `revivibles()` para la pantalla y
     `revivir(personaje)`: paga de la bolsa; vuelve a su casilla o, si está ocupada, a la libre más cercana (`Campo`, nuevo); 50 %
     de la vida; energía que tenía; estado limpio (`Duelo.limpiar_estado()`, sin `al_empezar_el_combate()`); enfriamiento entero;
     señal `unidad_revivida`. Si cae el líder, se acaban todas las cuentas.
   - **`Jugador`**: `CLASE_MERCADER`, lo de datos de arriba (energía del básico, tabla de niveles, nombres) y
     `pasiva_avanzada_comprada` (商人进阶被动解锁 de eljuego.py: el 进阶 del 商人, que se compra; cómo y por cuánto, fase 13).
3. **`combate/clases/mercader.gd`** (`Mercader extends ClaseJugador`), dado de alta en el Registro (posición 9):
   - básico (40~80 %, 15 de energía) con lo de siempre; 技能1 (N4, N5) con `usar_habilidad_con_companero()`; 技能2 (N6): golpe que
     gasta los 30 solo si acierta y aturde; definitiva (N8): el 悬赏, sin tirada, gasta 100; 被动2 (N11): los segundos que lleva el
     悬赏; 进阶被动 (N12) en `avanzar_tiempo()`, si está comprado;
   - `accion_disponible()` (sin energía no se ofrecen); su efecto de líder (los cuatro ganchos de revivir);
   - IA de nivel 5: nada propio (fase 11); la de ahora le ve el básico.
4. **Escena y piloto**: 商人 en `--clases=` (posición 9) y en el selector; elegir compañero (tras el botón, clic en un compañero o
   en él); la bolsa a la vista y `--monedas=N` (por defecto, la suma de las monedas de los personajes); un botón por cada caído
   que se puede revivir (precio y segundos); `--pasivas` (desbloquea las pasivas 1 y 2 y el 进阶 del 商人, para verlas); el
   estado de los enemigos con el aturdimiento y el 悬赏. El piloto cura a un compañero al azar de su alcance (él incluido) y
   revive siempre que puede.
5. **Pruebas** (`prueba_logica`, vistas en rojo antes), con números a mano: stats y 15 de energía; tabla y nombres en los tres
   idiomas; básico a 2 casillas y en diagonal; 技能1 (cantidad, tope, bono del 狂战士, a sí mismo, sin energía, sin odio); 被动1
   (4 → 2 s; a sí mismo, el enfriamiento que empieza; listo, nada); 技能2 (acierta, crítico, falla: sin gasto ni aturdir; parado
   por el escudo: aturde); aturdir (para el enfriamiento, no actúa, el más largo, listo, se acaba y avisa, al caer, estado); 悬赏
   (golpes, daño extra, verdadero, tope, la IA, cambiar de enemigo, el oro con el oro extra del líder y el redondeo, muerte por
   daño extra, el 商人 caído, derrota); 被动2; 进阶被动; la regla del líder; revivir (3 s, 50 / 75…, 2 veces, sin oro, el líder
   que cae, casilla, vida, energía, estado limpio —un combo del 拳脚武师 a medias—, enfriamiento, odio); combates simulados con el
   商人 en equipos de 2–4, sin estados imposibles; «misma semilla, mismo combate» con aturdimientos y revividas; la diferencial;
   captura con `--captura`.

Decisiones mías, para que el usuario las corrija:
- el precio de revivir se fija al caer (si cae otro mientras tanto, no cambia); con dos caídas a la vez, la primera de la lista
  del equipo cuenta antes;
- la casilla libre más cercana: la de menos pasos de 4 direcciones; a igualdad, la de más a la izquierda y luego la de más arriba;
- el 石拳 (fase 11) seguirá la regla nueva (se queda el más largo), para que todo el juego tenga una sola; su H38 decía «en
  enfriamiento, cada golpe suma»;
- un enemigo con 悬赏 que cae en una derrota no paga (de los enemigos caídos entonces no se dice nada);
- el oro del 悬赏 sale en el registro como del 商人 que lo puso;
- la bolsa de la escena empieza con la suma de las monedas de los personajes (solo para probar; con cuánto empieza la partida de
  un equipo, fase 13).

Partes (un commit cada una): (1) datos, código compartido sin revivir, `Jugador` y diferencial; (2) la clase y sus pruebas;
(3) revivir y sus pruebas; (4) escena, piloto, combates simulados y captura; (5) arreglos de la revisión; (6) docs.

## Fase 10, 商人 — hecho (2026-12-05)

Los 5 puntos de la estructura, tal cual (el usuario la aprobó sin cambios: «Sí, adelante»), en cuatro commits (c8e662a, bb43c95,
bc794d5, 1919e8d) más el de la revisión (52bb553) y los docs. Sus respuestas están en `DISENO_ATB.md`, «商人 en tiempo real (fase 10)»: aceptó la
lista N1–N16 y contestó las cuatro preguntas, las cuatro distintas de la recomendada (sin 准进阶: su 进阶 se compra una vez; aturdir,
el más largo; revivir, solo las caídas de antes; el 技能1 también a sí mismo, con el 被动1). **Con él se acaba la fase 10.** Lo que se
ve en el código no se repite aquí; las decisiones que no venían escritas:

- **Es el 商人 nuevo del usuario**, otra clase que la de eljuego.py (de este solo quedan los stats de `商人()`): solo en tiempo real; no
  está en `escena_prueba` ni en la diferencial (que sigue comparando lo compartido). La energía del básico va en `初始数值改动`, la tabla
  de niveles en `技能等级` y los nombres en `技能名字` / `名字` de datos_atb.json: datos_juego.json no se toca.
- **Aturdir** vive en la `Unidad`, para los dos bandos: «冷却暂停» = el enfriamiento no baja mientras dura (tiempo fijo de juego: no
  cambia con la velocidad) y no está lista; varios no se suman (el más largo). El 石拳 de la fase 11 lo usará igual (H38 cambiada).
- **El 悬赏** vive en el `Enemigo` y lo pone `CombateATB` (`Duelo.poner_recompensa`), que antes quita el del mismo 商人; el % va al bono
  de cada golpe y del daño extra (tope de siempre) y lo ve la IA de ahora; cada daño que le llega (un golpe que acierta, aunque lo pare
  su escudo, o daño extra) lo aturde si lleva la pasiva 2; al caer, salvo en una derrota, paga a la bolsa con el oro extra del líder y
  la línea de 获得金币() del original, como del 商人 que lo puso; si cae el 商人, sigue.
- **La bolsa del equipo** (`CombateATB.monedas`) la pone quien crea el combate: la escena, la suma de las monedas de los personajes o
  `--monedas`; los combates simulados, 200.
- **Acciones sobre un compañero**: el 技能1 se ordena con un personaje (él incluido) a su alcance; el 被动1 le corta al compañero lo que
  le queda en el acto o, a él mismo, el enfriamiento que empieza al acabar la acción.
- **Revivir**: cada caída de un compañero del líder (efecto activo, menos de 2 revividas) se apunta con su precio fijado al caer y 3 s
  de juego; dos a la vez, el primero del equipo cuenta antes; se paga con `CombateATB.revivir()` (la escena, un botón; el piloto,
  siempre que puede); vuelve a su casilla o a la libre más cercana (menos pasos; a igualdad, más a la izquierda y luego más arriba),
  con el 50 % de la vida, la energía que tenía, su estado de clase limpio (`Duelo.limpiar_estado()`, sin `al_empezar_el_combate()`) y
  el enfriamiento entero. Si cae el líder, se acaban; si con una caída no queda nadie en pie, se pierde en el acto.
- **Avisos**: lo curado, el enfriamiento quitado por el 被动1 y el aturdimiento del 被动2, solo en depuración; usar el 技能1, el
  aturdimiento del 技能2, el 悬赏 (ponerlo, pasarlo, cobrarlo) y revivir (se puede, se paga), en el registro.
- **Las pruebas de combates simulados toman listas fijas de clases**: con `--solo` no corre la sección del Registro, que da de alta la
  clase de prueba de los mods, y los combates del 商人 tomaban `Registro.clases()`: en la pasada entera cogían esa clase y un SCRIPT
  ERROR cortaba la sección dando «TODO BIEN». Arreglado antes del commit; mirar siempre que no haya SCRIPT ERROR.
- **Revisión** (un revisor de encargo acotado sobre f5d4be8..1919e8d: fallos, seguridad del código compartido, fidelidad y las pruebas,
  con los números a mano recalculados, todos bien): nada de gravedad alta ni media; nueve de gravedad baja, todos arreglados o
  cubiertos en el commit de la revisión. Una caída en el paso que gana el combate ya no ofrece revivir y al acabar el combate no queda
  nada por revivir; `revivir()` pone al personaje en el campo y con su enfriamiento antes de cualquier aviso; al acabar el combate se
  quitan el 悬赏 y los aturdimientos («hasta que muere o acaba el combate»); el estado del enemigo dice solo «悬赏:受到的伤害+X%», como
  se aprobó (el oro que enseñaba no era el que se cobra); sin oro bastante no se ofrece revivir (N16; si llega oro en esos 3 s, sí); la
  línea del 快速理赔 sale solo si quita algo (`Duelo.acortar_enfriamiento` devuelve si quitó); el recorte sobre sí mismo va en la
  `Unidad` (`recorte_del_proximo_enfriamiento`: un campo del combate lo podía borrar una orden dada desde una señal en mitad de la
  acción); «1 segundo» / «1 second» en las descripciones; y pruebas para lo que faltaba (la muerte por daño extra, el odio, el
  enfriamiento del líder que paga, el 重装骑士 y el gagagugu revividos, el precio fijado al caer, el líder y un compañero en el mismo
  paso, 砸钱 con un aturdimiento más largo ya puesto y con el 被动2 en el mismo golpe).
- **Verificación**: `prueba_logica` 27.927 comprobaciones tras la revisión, sin `SCRIPT ERROR` (secciones «商人: …», «Tiempo real:
  aturdir, el 悬赏 en el enemigo y la bolsa del equipo», «… acciones sobre un compañero …» y «… combates enteros con el 商人 en el
  equipo»), con los números a mano: el básico 45 × 40 % × 0,75 = 13,5; 砸钱 16,875 y, a nivel 5 y crítico, 50,625; 人身保险 15 + 10 %
  de 80 = 23, a nivel 5, 56, y con el bono del 狂战士, 28,75; el 快速理赔 4 → 2 s y, sobre sí mismo, 5 / 0,9 × 0,6875; el 悬赏 13,5 ×
  1,1 y 30 × 0,75 × 1,2 = 27 (45 con el tope); el oro 25 × 1,25 = 31,25 → 31 y 10 × 1,25 = 12,5 → 12 (redondeo de Python); revivir
  50 / 75 / 125. Vistas en rojo: lo compartido (60 fallos), revivir (21), al acabar el combate (1) y el orden de `revivir()` (1). 120
  combates simulados con el 商人 en equipos de 2–4, sin estados imposibles (砸钱 105, aturdidos 77, 人身保险 150 —95 a sí mismo—,
  快速理赔 69, 悬赏令 19 y cobrados 12, revividos 11; de líder con su efecto en 31 combates), y «misma semilla, mismo combate» con
  aturdimientos y una revivida (×1 en pasos de 1/60 s y ×3 en pasos de 1 s). Diferencial sin ninguna diferencia: semilla 20 × 3.000
  tras la parte 1 (5.361.874 valores), semilla 21 × 3.000 sobre 1919e8d (5.625.613) y semilla 22 × 3.000 tras la revisión
  (5.396.778). `--auto` con el 商人 de líder (semillas 1–5 del capítulo 2, sin errores: cura, pone el 悬赏 y cobra su oro) y captura
  con `--captura`, sin errores.
- **Pendiente, para la fase que toque**: la IA nueva (fase 11) tendrá que saber del 商人 (su cura, su 悬赏, aturdir), aturdir con el
  石拳 y qué le pasa a un personaje aturdido en mitad de una acción de varios toques (gagagugu, 拳脚武师, 前线装甲); la regla del líder,
  la bolsa de la partida, los caídos al acabar el combate y el precio del 进阶 del 商人, en las fases 12–13 (ver «Plan»).

## Forma de trabajar (desde el 2026-11-20)

- **Agentes** (el usuario los permite desde el 2026-11-20; antes no se usaban):
  - Explore, de solo lectura y con un modelo más barato: buscar y resumir en eljuego.py las funciones que
    necesita una fase. Devuelve nombres, líneas y reglas, no volcados.
  - Uno de implementación solo para piezas cerradas con archivos propios (p. ej. una clase, cuando el núcleo
    y sus ganchos ya existan), con un encargo que apunte a los DISENO_*.md. Su diff se revisa y las pruebas
    se pasan antes de darlo por bueno.
  - Uno de revisión (code-reviewer) al final de cada fase, antes de decir que está hecha.
  - Como mucho 2 a la vez, nunca dos en los mismos archivos; nada de flujos multiagente (Workflow) salvo que
    el usuario lo pida. (El 2026-11-12, 4 revisores en paralelo gastaron ~233 k tokens y murieron contra el
    límite sin devolver nada.)
- **Números**: ninguno inventado. Los nuevos salen de los DISENO_*.md y van a un archivo de datos aparte de los
  3 JSON del original (se decide en la propuesta de la fase 7), cada uno con su referencia. Un valor
  provisional solo si el usuario lo pide, y marcado como tal.
- **Dudas**: por tandas, en los DISENO_*.md, con la fase que bloquean.
- **Al acabar cada fase**: MIGRACION.md al día y el prompt para la conversación siguiente.
- **Git**: repositorio desde el 2026-11-20 (rama `main`; `wallpapers/` fuera, no es del juego). Un commit al acabar
  cada parte de una fase y cada encargo de un agente, para poder deshacerlo. Desde el 2026-11-22 tiene remoto
  (`origin`, en GitHub) y la autoría con el correo «noreply» de GitHub: lo hizo el usuario (reescribió los commits
  y dejó la rama `backup-antes-de-noreply`). Subir (`push`) solo si él lo pide.
- **Código pensado para mods** (petición opcional del usuario, 2026-11-20): el contenido (clases, enemigos,
  habilidades) se da de alta en un registro y sus números van en datos, sin listas cerradas en el código, para
  que en el futuro se puedan añadir personajes y enemigos sin tocar el núcleo.

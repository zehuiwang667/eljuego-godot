class_name ClaseJugador
extends RefCounted
## Lo que cambia de una clase a otra dentro de un combate. En el original son los
## `if 行动详情_角色 == "…"` repartidos por la sección 玩家战斗; aquí cada clase es una subclase
## que sobrescribe los «ganchos» que necesita y guarda su estado de combate (capas, formas…).
##
## Esta base es una clase sin nada especial. Los ganchos reciben el Duelo (el personaje contra un
## enemigo) en vez de guardarlo: el Duelo ya guarda la clase, y guardarse mutuamente dejaría los dos
## objetos sin liberar. Valen igual para el combate por turnos y para el de tiempo real.
##
## Para portar una clase nueva: crear la subclase, darla de alta en el Registro y, si
## necesita un gancho que aún no existe (los `if` de clase que quedan en 敌人对玩家造成伤害(),
## 回合结束(), 玩家普攻()…), añadirlo aquí con el comportamiento neutro y llamarlo desde el Duelo.
## Y rellenar los tres ganchos de la IA enemiga de nivel 5 (lo que sabe de la clase) y, para el combate
## en equipo, los del efecto de líder (los del final).

## Para al_gastar_la_accion(): la acción gastada fue moverse (las demás son las de Duelo.Accion, de 1 a 4).
const MOVERSE := 0

## Lo que le da el efecto de líder (队长效果) de su equipo en el combate en tiempo real: ataque y defensa de combate
## de más. A un compañero, lo que reparte el líder (ataque_para_companeros()…); al propio líder, lo que gana él por
## cómo están sus compañeros (ataque_del_propio_lider(); defensa, ninguna). Lo pone CombateATB tras cada acción; por
## turnos no hay equipo y es siempre 0. Se quita con 清空战斗状态 (Duelo.limpiar_estado()).
var ataque_de_equipo: float = 0.0
var defensa_de_equipo: float = 0.0
## Lo que le da el efecto de líder de su equipo al daño, en %: lo que hace de más (se suma a 玩家造成伤害加成()) y lo que
## recibe de menos (a 玩家受到伤害减免()). Solo a los compañeros del líder (el del 重装骑士, según su forma:
## bono_dano_para_companeros(), reduccion_dano_para_companeros()). Lo pone CombateATB al repartir el efecto de líder; por
## turnos es siempre 0. Se quita con 清空战斗状态.
var bono_dano_de_equipo: float = 0.0
var reduccion_dano_de_equipo: float = 0.0
## Lo que gana el propio líder en crítico por cómo están sus compañeros (critico_del_propio_lider(),
## dano_critico_del_propio_lider(): el gagagugu, por los caídos), en puntos de probabilidad y de daño crítico. Lo pone
## CombateATB al repartir el efecto de líder; a los compañeros, nunca; por turnos, 0. La base lo suma en
## prob_critico_en_combate() y dano_critico_en_combate(). Se quita con 清空战斗状态.
var critico_de_equipo: float = 0.0
var dano_critico_de_equipo: float = 0.0
## Tiempo real: los segundos que le quedan al escudo del personaje (0 = no tiene, o es de una clase cuyo
## escudo no se acaba). Lo pone escudo_ganado() y lo baja avanzar_tiempo(). Se quita con 清空战斗状态.
var segundos_escudo: float = 0.0


## Lo que sabe la clase de un golpe enemigo que le acaba de hacer daño (al_recibir_dano()): son los
## argumentos de 坦克系受伤以后() del original.
class DanoRecibido extends RefCounted:
	## 扣生命值: lo que quitó de vida (lo que quedó tras las reducciones y el escudo).
	var a_la_vida: float
	## 护盾抵消: lo que paró el escudo del jugador.
	var parado_por_escudo: float
	## 护盾破了: el jugador tenía escudo y este golpe se lo dejó a 0.
	var escudo_roto: bool
	## 挨打前的生命值: la vida del jugador antes del golpe.
	var vida_antes: float

	func _init(vida_quitada: float, parado: float, roto: bool, vida_previa: float) -> void:
		a_la_vida = vida_quitada
		parado_por_escudo = parado
		escudo_roto = roto
		vida_antes = vida_previa

	## 受到的伤害 de 坦克系受伤以后(): lo que quitó de vida más 护盾挡住算几成 % de lo que paró el
	## escudo. Es lo que cuentan las clases que devuelven el daño o reaccionan a los golpes fuertes.
	func dano_sufrido() -> float:
		return a_la_vida + parado_por_escudo * Datos.num(Datos.S_CLASES, "护盾挡住算几成") / 100.0


## Parte de clase de 清空战斗状态(): se llama al empezar y al acabar cada combate.
func limpiar_estado() -> void:
	pass


## La forma de ahora, para las clases que tienen varias (el 重装骑士: 防御形态 o 攻击形态; es el 重装骑士形态 del original);
## "" = la clase no tiene formas. Con ella se eligen los nombres de las habilidades que cambian con la forma
## (Jugador.nombre_habilidad(), el 技能中文名() del original con su 形态): el 技能名 de los textos del Duelo y los botones.
func forma() -> String:
	return ""


## Parte de clase de 敌人对玩家造成伤害(), después de quitarle la vida al jugador. Solo se llama si el
## golpe le hizo daño (quedó algo tras las reducciones, aunque lo parase el escudo), y también si lo
## ha matado: lo que se gasta al recibir daño se gasta igual. Lo de 坦克系受伤以后() (devolver el
## daño…) solo pasa si sigue vivo; eso lo mira cada clase (duelo.jugador.vida > 0).
func al_recibir_dano(_duelo: Duelo, _golpe: DanoRecibido) -> void:
	pass


## Parte de clase de 暴击判定以后(): tras cada golpe del jugador que podía ser crítico (los de
## Duelo.atacar_enemigo() con puede_criticar o critico_seguro), acierte o falle, después de los
## mensajes del daño. `fue_critico` es 玩家刚才暴击了 (si falló, false). Lo usan el Asesino
## (刺客攻击以后()) y el gagagugu (虎杖悠仁暴击了()).
func tras_decidir_critico(_duelo: Duelo, _fue_critico: bool) -> void:
	pass


## 虎杖悠仁真实伤害(): si el golpe que va a dar el personaje es daño verdadero por su clase (no cuenta la defensa del
## enemigo; Duelo.atacar_enemigo() lo avisa si acierta). Se pregunta en cada golpe, antes de la tirada del acierto, como en
## el original: la clase que tire un dado lo tira ahí. Por defecto, no (y sin tirar nada).
func golpe_verdadero(_duelo: Duelo) -> bool:
	return false


## Si el golpe que puede ser crítico que va a dar ahora el personaje acierta y es crítico seguro por su clase (el 赝拳 del
## gagagugu, «下次攻击必定暴击»), como el 一定暴击 del original. Duelo.atacar_enemigo() lo pregunta en cada golpe que puede
## ser crítico; la clase se apunta que lo ha dado y lo gasta en tras_decidir_critico(). Por defecto, no.
func critico_seguro_del_golpe(_duelo: Duelo) -> bool:
	return false


## Al entrar en un combate nuevo, justo antes de 清空战斗状态 (tiempo real: CombateATB.anadir_personaje()), como
## 虎杖悠仁新的战斗() en 战斗事件(): lo que la clase cambia de un combate al siguiente (el gagagugu baja su crítico y su daño
## crítico base). `duelo` es el del personaje consigo mismo. Por defecto, nada.
func al_empezar_el_combate(_duelo: Duelo) -> void:
	pass


## Parte de clase de 回合结束(): al acabar el turno de `quien` (Combate.JUGADOR / Combate.ENEMIGO).
## Va antes de las cuentas atrás del enemigo (变硬, 嗜血), como en el original. (El 重装骑士 de eljuego.py cuenta su
## definitiva y su habilidad 2 DESPUÉS de las del enemigo; aquí solo existe en tiempo real, donde no hace falta.)
## Solo por turnos: en tiempo real lo que cuenta turnos cuenta segundos, en avanzar_tiempo().
func fin_de_turno(_duelo: Duelo, _quien: StringName) -> void:
	pass


# ---------------------------------------------------------------------------------------------
# Tiempo real: lo que dura segundos (las duraciones de descripciones_habilidades.json, sus números en
# la sección 技能 de datos_atb.json). Por turnos nada de esto se usa.
# ---------------------------------------------------------------------------------------------

## Pasan `segundos` de juego. CombateATB lo llama en cada paso del reloj para cada personaje en pie, con
## su duelo sin enemigo: es lo que por turnos hace fin_de_turno(). Cada clase baja aquí sus cuentas
## (llamando a super()); la base lleva la del escudo, que al acabarse se va entero.
func avanzar_tiempo(duelo: Duelo, segundos: float) -> void:
	if segundos_escudo <= 0.0:
		return
	var jugador := duelo.jugador
	if jugador.escudo <= 0.0:
		# Se lo han roto o lo ha gastado: ya no hay nada que se acabe.
		segundos_escudo = 0.0
		return
	segundos_escudo = segundos_tras(segundos_escudo, segundos)
	if segundos_escudo > 0.0:
		return
	var perdido := jugador.escudo
	jugador.escudo = 0.0
	duelo.decir(">> 护盾的时间到了，{上色(round(护盾), '护盾')}点护盾消失了。", {"护盾": perdido})
	al_acabarse_el_escudo(duelo, perdido)


## Lo que dura el escudo de esta clase desde la última vez que gana escudo, en segundos (0 = no se acaba,
## como todos en eljuego.py). Las clases cuyo escudo dura lo sobrescriben con su número de 技能.
func duracion_escudo() -> float:
	return 0.0


## El personaje acaba de ganar escudo: en tiempo real, cualquier escudo que gane vuelve a empezar la
## duración de todo el escudo (respuesta del usuario del 2026-11-21). Por turnos, nada.
func escudo_ganado(duelo: Duelo) -> void:
	if duelo.en_tiempo_real() and duracion_escudo() > 0.0:
		segundos_escudo = duracion_escudo()


## El escudo se acaba de ir por tiempo (`perdido`: lo que tenía). Por defecto, nada más (lo usa el
## 荆棘盾兵, que estalla).
func al_acabarse_el_escudo(_duelo: Duelo, _perdido: float) -> void:
	pass


## Lo que queda de una cuenta de `quedan` segundos al pasar `pasan`: lo que queda a menos de
## CombateATB.MARGEN cuenta como acabado (0), como los enfriamientos.
static func segundos_tras(quedan: float, pasan: float) -> float:
	var resto := quedan - pasan
	return 0.0 if resto <= CombateATB.MARGEN else resto


## Un número de la fila de `clase` en la sección 技能 de datos_atb.json.
static func dato_de_tiempo_real(clase: String, clave: String) -> float:
	return float(Datos.tabla_atb(Datos.A_HABILIDADES, clase)[clave])


## La velocidad (速度) del personaje con lo que le cambia su clase; `base` es la de su fila en 角色 de datos_atb.json.
## Unidad.velocidad_actual() le suma lo que le da el efecto de líder, y si cambia mientras se enfría, lo que le queda
## se ajusta al momento. Por defecto, la de la tabla. (La pasiva avanzada del 狂战士 la sube con la vida que le falta.)
func velocidad_de_la_clase(_jugador: Jugador, base: float) -> float:
	return base


## El odio base (嘲讽值) del personaje con lo que le cambia su clase; `base` es el de su fila en 角色 de datos_atb.json.
## Unidad.odio_base_actual() le aplica encima lo que le cambia el efecto de líder, y con él cambian el tope y el mínimo
## del odio (Odio). Por defecto, el de la tabla. (Las formas del 重装骑士 lo suben o lo bajan un %.)
func odio_de_la_clase(_jugador: Jugador, base: float) -> float:
	return base


## 战斗攻击力(): ataque que cuenta para el daño dentro del combate: el de la clase más lo que le dé el
## líder del equipo. Es el que usan el daño, la IA y los textos.
func ataque_en_combate(jugador: Jugador) -> float:
	return ataque_de_la_clase(jugador) + ataque_de_equipo


## 战斗防御力(): defensa que cuenta dentro del combate: la de la clase más lo que le dé el líder.
func defensa_en_combate(jugador: Jugador) -> float:
	return defensa_de_la_clase(jugador) + defensa_de_equipo


## Lo que la clase hace con el ataque por su cuenta (capas, formas…; es el 战斗攻击力() del original).
## Las clases que lo cambian sobrescriben esta, no ataque_en_combate().
func ataque_de_la_clase(jugador: Jugador) -> float:
	return jugador.ataque


## Ídem con la defensa (战斗防御力() / 计算防御力() del original).
func defensa_de_la_clase(jugador: Jugador) -> float:
	return jugador.defensa


## 战斗暴击率(): con lo que gana de crítico si es el líder (critico_del_lider_en_combate(); 0 si no).
func prob_critico_en_combate(jugador: Jugador) -> float:
	return jugador.prob_critico + critico_del_lider_en_combate(jugador)


## 战斗暴击伤害(): ídem con el daño crítico.
func dano_critico_en_combate(jugador: Jugador) -> float:
	return jugador.dano_critico + dano_critico_del_lider_en_combate(jugador)


## Lo que suma de verdad a su crítico de combate lo que gana de líder (critico_de_equipo): por defecto, todo; una clase con
## tope lo recorta (el gagagugu). Es también lo que enseña su estado.
func critico_del_lider_en_combate(_jugador: Jugador) -> float:
	return critico_de_equipo


## Ídem con el daño crítico (el gagagugu le suma el crítico de líder que pasa de su tope).
func dano_critico_del_lider_en_combate(_jugador: Jugador) -> float:
	return dano_critico_de_equipo


## 普攻能暴击()
func basico_puede_criticar() -> bool:
	return true


## Parte de clase de 更新可选行动(): si ahora se puede usar la acción (Duelo.Accion). Lo que no se puede
## no se ofrece (Duelo.usar() lo rechaza sin decir nada, como el original, que no lo enseña). La
## definitiva tiene además su propia condición (definitiva_disponible(), con su aviso). Por defecto, todas.
func accion_disponible(_duelo: Duelo, _accion: int) -> bool:
	return true


## 前线装甲格挡(): puntos que el personaje para de cada golpe que recibe, después de las reducciones y
## antes del escudo (Duelo._danar_jugador()); lo mira también la IA (IAEnemigo). Por defecto, 0.
func bloqueo(_duelo: Duelo) -> float:
	return 0.0


## Tiempo real: si el personaje puede moverse ahora (CombateATB.destinos()). Por defecto, sí.
func puede_moverse(_duelo: Duelo) -> bool:
	return true


## Tiempo real: tras usar la acción (Duelo.Accion) el personaje sigue listo, sin enfriamiento (la definitiva
## del 前线装甲). Por defecto, no: toda acción gasta el turno.
func sigue_lista_tras(_duelo: Duelo, _accion: int) -> bool:
	return false


## Tiempo real: el personaje acaba de gastar una acción que salió (`accion`: una de Duelo.Accion, o MOVERSE).
## CombateATB lo llama justo después de la acción y antes de su enfriamiento. Por defecto, nada.
func al_gastar_la_accion(_duelo: Duelo, _accion: int) -> void:
	pass


## Tiempo real: a qué ritmo tiene que ir ahora el tiempo de todo el combate por este personaje (1 = el de siempre; la
## definitiva del gagagugu, ¼ mientras se puede pulsar). CombateATB.avanzar() usa el menor de los personajes en pie, sobre
## el multiplicador. Por defecto, 1.
func ritmo_del_tiempo(_duelo: Duelo) -> float:
	return 1.0


## Tiempo real: el enemigo contra el que tiene que ir la próxima acción del personaje (la definitiva del gagagugu va golpe a
## golpe contra el mismo); null = el que se elija. CombateATB.objetivos_al_alcance() solo ofrece ese y CombateATB.ordenar()
## no cumple una orden contra otro. Una acción así, que dura varios toques, deja al personaje listo con sigue_lista_tras()
## y, si se acaba sola, empieza su enfriamiento con Duelo.gastar_la_accion. Por defecto, null.
func enemigo_obligado(_duelo: Duelo) -> Enemigo:
	return null


## Daño que el ataque básico suma al del ataque (坦克普攻额外伤害()).
func dano_extra_basico(_duelo: Duelo) -> float:
	return 0.0


## Energía de más que da el ataque básico cuando acierta, además de Jugador.energia_por_basico (rama 重装骑士 de
## 玩家普攻(): su pasiva 2). Por defecto, nada.
func energia_extra_basico(_duelo: Duelo) -> float:
	return 0.0


## Parte de clase de 玩家造成伤害加成(), en %.
func bono_dano_hecho(_duelo: Duelo) -> float:
	return 0.0


## Parte de clase de 治疗加成(), en %: cuánto más le cura toda curación (en eljuego.py, el robo de vida, las pociones,
## el descanso y las aguas termales). Depende solo del Jugador, no del combate, para que también se pueda preguntar
## fuera de él (休息 y 温泉, fase 13, con la ClaseJugador de Registro.crear_clase()). Por defecto, nada. (Lo de los
## talentos, 天赋加成("治疗效果"), irá con ellos.)
func bono_curacion(_jugador: Jugador) -> float:
	return 0.0


## Parte de clase de 玩家受到伤害减免(), en %.
func reduccion_dano_recibido(_duelo: Duelo) -> float:
	return 0.0


## 有能量条(): si la clase usa energía (y por tanto se enseña).
func usa_energia() -> bool:
	return true


## 大招要多少能量()
func coste_definitiva(jugador: Jugador) -> float:
	return jugador.energia_max


## 大招能用()
func definitiva_disponible(duelo: Duelo) -> bool:
	return duelo.jugador.energia >= coste_definitiva(duelo.jugador)


## Si la acción (Duelo.Accion) va contra un enemigo (hay que elegirlo y tenerlo al alcance) o es algo
## que el personaje se hace a sí mismo (sale en el acto). Lo usa el combate en tiempo real («Cómo se
## juega», DISENO_ATB.md). El básico pega; cada clase dice cuáles de sus habilidades pegan.
func accion_con_objetivo(accion: int) -> bool:
	return accion == Duelo.Accion.BASICO


## 玩家用技能(): usa la habilidad 1, la 2 o la definitiva (Duelo.Accion). Devuelve true si se
## usó y el turno termina; false si no se pudo usar (el jugador elige otra cosa).
func usar_habilidad(_duelo: Duelo, _accion: int) -> bool:
	return false


## Tiempo real: si la acción (Duelo.Accion) va a un compañero del equipo en pie a su alcance, él incluido (hay que elegirlo; el
## 技能1 del 商人, que cura). Por defecto, ninguna.
func accion_con_companero(_accion: int) -> bool:
	return false


## Tiempo real: usa sobre un compañero (`companero`: el duelo propio de ese compañero, que puede ser él mismo) una acción de
## las de accion_con_companero(). Devuelve true si se usó; false si no se pudo (como usar_habilidad()).
func usar_habilidad_con_companero(_duelo: Duelo, _accion: int, _companero: Duelo) -> bool:
	return false


## Parte de clase de 战斗状态文字(): los efectos activos, cada uno como texto {zh, es, en}.
func textos_estado(_duelo: Duelo) -> Array[Dictionary]:
	return []


# ---------------------------------------------------------------------------------------------
# Lo que la IA enemiga de nivel 5 sabe de esta clase (sección 敌人智能 del original).
# En el original son las ramas `if 职业 == "…"` de 玩家最强一击(), 主动对策() y 对策检查(); cada
# clase rellena aquí las suyas con ayuda de las funciones públicas de IAEnemigo.
# ---------------------------------------------------------------------------------------------

## Parte de clase de 玩家最强一击(): el daño que la IA calcula para cada jugada con la que el
## jugador podría pegarle en su próximo turno, contando solo lo que se ve en la barra de estado
## (energía, capas, escudo…). Esta base pone el ataque básico; cada clase añade sus habilidades
## que pegan, o lo sustituye todo si en ese momento no puede usar el básico. Los daños se calculan
## con ia.dano_de_golpe_del_jugador() (玩家出手伤害()).
func golpes_previstos(ia: IAEnemigo) -> Array[float]:
	var jugador := ia.jugador
	var basico := ataque_en_combate(jugador) * jugador.valores_habilidad[0] / 100.0 + dano_extra_basico(ia.duelo)
	var golpes: Array[float] = [ia.dano_de_golpe_del_jugador(basico, basico_puede_criticar())]
	return golpes


## Parte de clase de 主动对策(): antes de pensar su jugada, la IA puede decidir una directamente
## para contrarrestar a esta clase. null = ahora no hay nada que contrarrestar.
func contramedida_activa(_ia: IAEnemigo, _amenaza: float) -> IAEnemigo.Contramedida:
	return null


## Parte de clase de 对策检查(): la IA ya pensó usar la habilidad de `casilla`; si contra esta
## clase eso es caer en su trampa, devuelve la jugada que hará en su lugar. null = la jugada vale.
func contramedida_al_revisar(_ia: IAEnemigo, _casilla: Enemigo.Casilla, _amenaza: float) -> IAEnemigo.Contramedida:
	return null


# ---------------------------------------------------------------------------------------------
# Efecto de líder (队长效果, DISENO_ATB.md): lo que da la clase cuando su personaje es el líder del equipo
# en el combate en tiempo real. Sus números van en 队长效果 de datos_atb.json. Valen mientras el líder siga
# en pie y lo tenga desbloqueado (Jugador.efecto_de_lider_desbloqueado). Los *_para_companeros(), solo para
# sus compañeros; los *_del_propio_lider(), para él (el 狂战士). Los de valores (ataque, defensa, odio,
# velocidad, bono y reducción de daño) los reparte CombateATB tras cada acción y cuando cambian los stats de alguien
# (ataque_de_equipo, defensa_de_equipo, bono_dano_de_equipo, reduccion_dano_de_equipo, critico_de_equipo,
# dano_critico_de_equipo, Unidad.odio_de_equipo, Unidad.velocidad_de_equipo); los otros tres, en el momento: el reparto de
# cada golpe a un compañero (Duelo.atacar_jugador()), la reacción a sus críticos y lo que hace cada golpe del equipo que
# acierta (tras_golpe_del_equipo()).
# ---------------------------------------------------------------------------------------------

## Ataque de combate que da a cada compañero. `jugador` es el del líder. Por defecto, nada.
func ataque_para_companeros(_jugador: Jugador) -> float:
	return 0.0


## Defensa de combate que da a cada compañero. Por defecto, nada.
func defensa_para_companeros(_jugador: Jugador) -> float:
	return 0.0


## En cuánto cambia el odio base de cada compañero, en % (−20 = un 20 % menos; con él cambian su tope y su
## mínimo). Por defecto, nada.
func odio_para_companeros(_jugador: Jugador) -> float:
	return 0.0


## Daño de más que hacen los compañeros, en % (se suma a su 玩家造成伤害加成(), con el tope de siempre). Por defecto, nada.
## (El 重装骑士 en 防御形态.)
func bono_dano_para_companeros(_jugador: Jugador) -> float:
	return 0.0


## Daño de menos que reciben los compañeros, en % (se suma a su 玩家受到伤害减免(), con el tope de siempre). Por defecto,
## nada. (El 重装骑士 en 攻击形态.)
func reduccion_dano_para_companeros(_jugador: Jugador) -> float:
	return 0.0


## El % de cada golpe de un enemigo a un compañero que se queda el líder: se parte tras el acierto y el
## crítico, y su parte la recibe él con Duelo.recibir_parte_de_un_golpe(). Por defecto, nada.
func parte_de_dano_de_companeros(_jugador: Jugador) -> float:
	return 0.0


## Lo que hace el líder cuando un compañero (`companero`) hace un crítico al enemigo de `duelo` (el duelo
## del líder con ese enemigo, que sigue vivo). CombateATB lo llama cuando acaba la acción del compañero,
## una vez por crítico. Por defecto, nada.
func tras_critico_de_companero(_duelo: Duelo, _companero: Jugador) -> void:
	pass


## Lo que hace el líder cuando acierta un golpe de alguien de su equipo, él incluido (`quien`), al enemigo de `duelo` (el
## duelo del líder con ese enemigo). Solo los golpes (Duelo.atacar_enemigo()), no el daño extra. CombateATB lo llama en el
## acto, ya hecho el daño de ese golpe (lo que cambie vale desde el siguiente), mientras el efecto de líder valga. Por
## defecto, nada. (El 拳脚武师: una capa de defensa rota en ese enemigo.)
func tras_golpe_del_equipo(_duelo: Duelo, _quien: Jugador) -> void:
	pass


## El ataque de combate que gana el propio líder por cómo están sus compañeros (`companeros`: los Jugador de todos los
## demás del equipo, en pie o caídos; cada clase decide a cuáles mira). Va a su ataque_de_equipo. Por defecto, nada.
## (El 狂战士: por la vida que les falta a los que siguen en pie.)
func ataque_del_propio_lider(_jugador: Jugador, _companeros: Array[Jugador]) -> float:
	return 0.0


## Ídem con la velocidad (va a su Unidad.velocidad_de_equipo). Por defecto, nada.
func velocidad_del_propio_lider(_jugador: Jugador, _companeros: Array[Jugador]) -> float:
	return 0.0


## Ídem con el crítico, en puntos de probabilidad (va a su critico_de_equipo). Por defecto, nada. (El gagagugu: por los
## compañeros caídos.)
func critico_del_propio_lider(_jugador: Jugador, _companeros: Array[Jugador]) -> float:
	return 0.0


## Ídem con el daño crítico (va a su dano_critico_de_equipo). Por defecto, nada.
func dano_critico_del_propio_lider(_jugador: Jugador, _companeros: Array[Jugador]) -> float:
	return 0.0


## Revivir (el efecto de líder del 商人): durante cuántos segundos de juego tras caer un compañero (no el propio líder) se puede
## pagar para revivirlo (CombateATB.revivir()). 0 = su efecto de líder no revive. Por defecto, 0.
func segundos_para_revivir(_jugador: Jugador) -> float:
	return 0.0


## Lo que cuesta revivir a un compañero, en oro de la bolsa del equipo, con `caidas_de_antes` caídas del equipo en este combate
## antes de la suya. Por defecto, nada.
func precio_de_revivir(_jugador: Jugador, _caidas_de_antes: int) -> int:
	return 0


## Con qué vida vuelve, en % de su vida máxima. Por defecto, nada.
func vida_al_revivir(_jugador: Jugador) -> float:
	return 0.0


## Cuántas veces como mucho puede revivir a cada compañero en un combate. Por defecto, ninguna.
func veces_que_revive_a_cada_uno(_jugador: Jugador) -> int:
	return 0


## Un número de la fila de `clase` en 队长效果 de datos_atb.json.
static func dato_de_lider(clase: String, clave: String) -> float:
	return float(Datos.tabla_atb(Datos.A_LIDER, clase)[clave])

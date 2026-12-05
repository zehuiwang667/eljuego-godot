class_name IAEnemigo
extends RefCounted
## Cómo decide el enemigo qué hacer en su turno: la sección 敌人智能 del original.
##
##     var casilla := IAEnemigo.decidir(duelo)   # la Enemigo.Casilla cuya habilidad va a usar
##
## Cada decisión crea un IAEnemigo, que es «lo que piensa el enemigo este turno»: solo recuerda de
## qué duelo habla. Lo que hay que conservar de un turno a otro vive en Enemigo
## (prob_recuperarse, definitiva_aguantada, explicacion_contramedida…).
##
## NIVELES (Enemigo.nivel_ia)
##   1–3  Dos números —ganas de recuperarse y qué parte de los ataques son golpes fuertes— y un
##        sorteo. El 1 solo mira su vida; el 2, también la del jugador; el 3 compara además los
##        stats de los dos y teme a la definitiva del jugador.
##   4    Calcula. Por orden: rematar → salvarse → definitiva → 嗜血 / 变硬 / 汲取 en su momento →
##        guardar energía; si nada de eso toca, el sorteo del nivel 3 con algo más de cabeza.
##        Una de cada diez veces (敌人智能_失误率) no calcula y juega como un nivel 3.
##   5    El 4 sabiendo qué clase tiene delante: cuenta su golpe más fuerte y le aplica
##        contramedidas (antes de pensar la jugada y al revisarla).
##
## LA CLASE DEL JUGADOR
## Lo que en el original son ramas `if 职业 == "…"` dentro de 玩家最强一击(), 主动对策() y 对策检查()
## aquí son tres ganchos de ClaseJugador: golpes_previstos(), contramedida_activa() y
## contramedida_al_revisar(). Portar una clase es rellenarlos; este archivo no cambia.
## Queda una lectura de clase sin gancho: _esquiva_del_jugador(), la esquiva del 虎杖悠仁 de eljuego.py, que el de ahora
## (gagagugu, descripción nueva) no tiene. El bloqueo (前线装甲) ya lo dice la clase (ClaseJugador.bloqueo()).
##
## Las funciones sin guion bajo no cambian nada (son cálculos y preguntas): las usan los ganchos
## de clase y las pruebas. Dos de ellas, toca_endurecerse() y toca_absorber(), tiran un dado.
## El orden de las condiciones y de las operaciones es el del original a propósito: de él depende
## cuántas tiradas se hacen y hacia dónde caen los empates.

## El "" del original: «este paso no decide ninguna casilla».
const NINGUNA := -1
## Las casillas en el orden en que el original las recorre ("1" a "4").
const CASILLAS: Array[Enemigo.Casilla] = [Enemigo.Casilla.GOLPE, Enemigo.Casilla.GOLPE_FUERTE, Enemigo.Casilla.RECUPERACION, Enemigo.Casilla.DEFINITIVA]

var duelo: Duelo
var enemigo: Enemigo
var jugador: Jugador
var clase: ClaseJugador


## Lo que decide una contramedida de clase (看穿了()): qué casilla usar y la frase que lo explica.
class Contramedida extends RefCounted:
	var casilla: Enemigo.Casilla
	## {zh, es, en}. Es un aviso de depuración: el jugador no lo ve (Duelo.contramedida_ia).
	var explicacion: Dictionary

	func _init(casilla_elegida: Enemigo.Casilla, por_que: Dictionary) -> void:
		casilla = casilla_elegida
		explicacion = por_que


## Devuelve la Enemigo.Casilla cuya habilidad va a usar el enemigo de `duelo_actual`.
static func decidir(duelo_actual: Duelo) -> Enemigo.Casilla:
	return IAEnemigo.new(duelo_actual)._decidir()


## Un parámetro de la IA: sección 敌人智能 de datos_juego.json.
static func parametro(clave: String) -> float:
	return Datos.num(Datos.S_IA, clave)


func _init(duelo_actual: Duelo) -> void:
	duelo = duelo_actual
	enemigo = duelo.enemigo
	jugador = duelo.jugador
	clase = duelo.clase


# ---------------------------------------------------------------------------------------------
# La decisión
# ---------------------------------------------------------------------------------------------

## 敌人决定行动()
func _decidir() -> Enemigo.Casilla:
	# 敌人回合() borra la explicación del turno anterior antes de decidir.
	enemigo.explicacion_contramedida = {}
	var casilla := NINGUNA
	if enemigo.nivel_ia == 4:
		casilla = _pensar(false)
	elif enemigo.nivel_ia == 5:
		casilla = _pensar(true)

	# Niveles 1–3, o un 4–5 que esta vez no calcula.
	if casilla == NINGUNA:
		# Con la energía llena, la definitiva. Si es «自爆», los listos no revientan porque sí:
		# solo para matar o al ir a morir (rematar() y salvarse()).
		var definitiva := _habilidad(Enemigo.Casilla.DEFINITIVA)
		if enemigo.puede_usar(definitiva) and not (definitiva == HabilidadesEnemigo.AUTODESTRUCCION and enemigo.nivel_ia >= 4):
			casilla = Enemigo.Casilla.DEFINITIVA
		else:
			match enemigo.nivel_ia:
				1:
					_nivel_1()
				2:
					_nivel_2()
				_:
					_nivel_3()
			casilla = _sortear(false)

	# Por si acaso: si la habilidad elegida no se puede usar, golpe normal (siempre se puede).
	if not enemigo.puede_usar(_habilidad(casilla)):
		casilla = Enemigo.Casilla.GOLPE
	return casilla as Enemigo.Casilla


## 聪明的敌人(): niveles 4 y 5 (el 5, con mira_clase). Paso a paso; decide el primero que tenga
## algo que decir. Devuelve NINGUNA cuando «falla» (敌人智能_失误率): entonces _decidir() juega sin
## calcular, para que el jugador no pueda aprenderse al enemigo.
func _pensar(mira_clase: bool) -> int:
	if duelo.azar.entero(1, 100) <= parametro("敌人智能_失误率"):
		return NINGUNA
	var casilla := rematar(mira_clase)
	if casilla != NINGUNA:
		return casilla
	var amenaza := amenaza_del_jugador(mira_clase)
	casilla = salvarse(amenaza, mira_clase)
	if casilla != NINGUNA:
		return casilla
	if mira_clase:
		casilla = _contramedida_activa(amenaza)
		if casilla != NINGUNA:
			return casilla
	casilla = _jugada_normal(amenaza, mira_clase)
	if mira_clase:
		casilla = revisar_jugada(casilla, amenaza)
	return casilla


## 敌人平常的想法(): lo que hacen los niveles 4 y 5 cuando ni rematan ni se salvan.
func _jugada_normal(amenaza: float, mira_clase: bool) -> int:
	if toca_definitiva(amenaza):
		return Enemigo.Casilla.DEFINITIVA
	var casilla := momento_de_habilidad_especial(amenaza, mira_clase)
	if casilla != NINGUNA:
		return casilla
	if toca_guardar_energia(mira_clase):
		return Enemigo.Casilla.GOLPE
	_nivel_3()
	return _sortear(true)


# ---------------------------------------------------------------------------------------------
# Niveles 1 a 3: las dos probabilidades y el sorteo
# ---------------------------------------------------------------------------------------------

## 敌人智能_等级1(): solo mira su propia vida. Con la vida llena casi nunca pasta; cuanto más
## herido, más ganas (falta de vida² × 敌人智能_吃草系数).
func _nivel_1() -> void:
	var vida_que_falta := 1.0 - enemigo.vida / enemigo.vida_max
	enemigo.prob_recuperarse = vida_que_falta * vida_que_falta * parametro("敌人智能_吃草系数")
	enemigo.proporcion_golpe_fuerte = parametro("敌人智能_基础重击占比")


## 敌人智能_等级2(): el nivel 1 y, además, la vida de los dos. Jugador herido → más ganas de pegar;
## él herido → menos; los dos con una proporción de vida parecida → más.
func _nivel_2() -> void:
	_nivel_1()
	var vida_propia := enemigo.vida / enemigo.vida_max
	var vida_del_jugador := jugador.vida / jugador.vida_maxima()
	enemigo.prob_recuperarse -= (1.0 - vida_del_jugador) * parametro("敌人智能_玩家残血加成")
	enemigo.prob_recuperarse += (1.0 - vida_propia) * parametro("敌人智能_自身残血减成")
	var distancia := absf(vida_propia - vida_del_jugador)
	var parecido := maxf(0.0, 1.0 - distancia / (parametro("敌人智能_同比例范围") / 100.0))
	enemigo.prob_recuperarse -= parecido * parametro("敌人智能_同比例加成")


## 敌人智能_等级3(): el nivel 2 y, además, compara stat por stat (puntos a favor = menos pastar y
## más golpes fuertes) y, cuando el jugador pasa de media energía, teme a su definitiva.
func _nivel_3() -> void:
	_nivel_2()
	# Ataque y defensa valen doble, y son los de combate (capas del jugador, 嗜血 del enemigo).
	var puntos := 0
	puntos += _comparar(enemigo.vida + enemigo.escudo, jugador.vida + jugador.escudo) * 1
	puntos += _comparar(enemigo.ataque_en_combate(), clase.ataque_en_combate(jugador)) * 2
	puntos += _comparar(enemigo.defensa_en_combate(), clase.defensa_en_combate(jugador)) * 2
	puntos += _comparar(enemigo.precision, jugador.precision) * 1
	puntos += _comparar(enemigo.prob_critico, jugador.prob_critico) * 1
	puntos += _comparar(enemigo.dano_critico, jugador.dano_critico) * 1
	enemigo.prob_recuperarse -= puntos * parametro("敌人智能_每分吃草变化")
	enemigo.proporcion_golpe_fuerte += puntos * parametro("敌人智能_每分重击变化")
	var energia_del_jugador := jugador.energia / jugador.energia_max
	enemigo.prob_recuperarse += maxf(0.0, energia_del_jugador - 0.5) * 2.0 * parametro("敌人智能_防大招加成")


## 比大小(): 1 si gana el enemigo, −1 si gana el jugador, 0 si empatan.
static func _comparar(del_enemigo: float, del_jugador: float) -> int:
	if del_enemigo > del_jugador:
		return 1
	if del_enemigo < del_jugador:
		return -1
	return 0


## 按概率选行动(): convierte las dos probabilidades en las de las tres casillas y sortea. Lo que no
## se puede usar cede su probabilidad al golpe normal.
## Con `listo` (niveles 4 y 5; 聪明 en el original) tampoco cuentan: 嗜血 y 汲取, que tienen su
## propio momento (momento_de_habilidad_especial()); la casilla del golpe fuerte si está cargando
## la definitiva; y pastar si sería un desperdicio. 变硬 sí se queda en el sorteo.
func _sortear(listo: bool) -> Enemigo.Casilla:
	var prob_recuperarse := clampf(enemigo.prob_recuperarse, 0.0, 100.0)
	var proporcion_fuerte := clampf(enemigo.proporcion_golpe_fuerte, 0.0, 100.0)
	var prob_atacar := 100.0 - prob_recuperarse
	var prob_fuerte := prob_atacar * proporcion_fuerte / 100.0
	var prob_golpe := prob_atacar - prob_fuerte

	var fuerte := _habilidad(Enemigo.Casilla.GOLPE_FUERTE)
	var recuperacion := _habilidad(Enemigo.Casilla.RECUPERACION)
	var fuerte_disponible := enemigo.puede_usar(fuerte)
	var recuperacion_disponible := enemigo.puede_usar(recuperacion)
	if listo:
		if fuerte == HabilidadesEnemigo.SED_DE_SANGRE or esta_cargando_definitiva():
			fuerte_disponible = false
		if recuperacion == HabilidadesEnemigo.ABSORBER or curarse_es_desperdicio(recuperacion):
			recuperacion_disponible = false

	if not fuerte_disponible:
		prob_golpe += prob_fuerte
		prob_fuerte = 0.0
	if not recuperacion_disponible:
		prob_golpe += prob_recuperarse
		prob_recuperarse = 0.0

	var tirada := duelo.azar.real(0.0, prob_golpe + prob_fuerte + prob_recuperarse)
	if tirada < prob_golpe:
		return Enemigo.Casilla.GOLPE
	if tirada < prob_golpe + prob_fuerte:
		return Enemigo.Casilla.GOLPE_FUERTE
	return Enemigo.Casilla.RECUPERACION


# ---------------------------------------------------------------------------------------------
# Niveles 4 y 5: cuánto pega cada uno
# ---------------------------------------------------------------------------------------------

## 敌人技能打玩家伤害(): lo que le haría esta habilidad al jugador si acierta y no es crítico
## (0 si no pega: pastar, endurecerse, sed de sangre).
func dano_al_jugador(habilidad: String) -> float:
	var dano := 0.0
	if habilidad == HabilidadesEnemigo.AUTODESTRUCCION:
		dano = enemigo.vida * _de_habilidad("敌人_自爆倍率") / 100.0
	elif habilidad == HabilidadesEnemigo.ARDER_JUNTOS:
		dano = enemigo.vida * _de_habilidad("敌人_俱焚消耗生命值") / 100.0 * _de_habilidad("敌人_俱焚倍率") / 100.0
	else:
		dano = enemigo.ataque_en_combate() * HabilidadesEnemigo.multiplicador(habilidad) / 100.0
	dano = dano * Formulas.resto_tras_defensa(clase.defensa_en_combate(jugador))
	dano = dano * Formulas.factor_bono_reduccion(duelo.bono_dano_recibido(), duelo.reduccion_dano_recibido())
	if dano > 0.0:
		dano = maxf(0.0, dano - _bloqueo_del_jugador())
	return dano


## 玩家打敌人伤害(): lo que le haría al enemigo el ataque básico del jugador si acierta, con el
## crítico de media. Es todo lo que el nivel 4 sabe del jugador.
func dano_basico_del_jugador() -> float:
	var dano := clase.ataque_en_combate(jugador) * jugador.valores_habilidad[0] / 100.0 + clase.dano_extra_basico(duelo)
	if clase.basico_puede_criticar():
		dano = dano * Formulas.critico_medio(clase.prob_critico_en_combate(jugador), clase.dano_critico_en_combate(jugador))
	dano = dano * Formulas.resto_tras_defensa(enemigo.defensa_en_combate())
	dano = dano * Formulas.factor_bono_reduccion(duelo.bono_dano_al_enemigo(), duelo.reduccion_dano_hecho())
	return dano


## 敌人保命后生命(): la vida + escudo que tendría el enemigo después de usar esta habilidad (lo
## que cura, de media). Si la habilidad no le salva de nada, la vida + escudo de ahora.
func vida_tras_salvarse(habilidad: String) -> float:
	var vida := enemigo.vida
	var escudo := enemigo.escudo
	if habilidad == HabilidadesEnemigo.PASTAR or habilidad == HabilidadesEnemigo.PASTAR_CON_ESTILO:
		var rango := HabilidadesEnemigo.rango_pastar(habilidad)
		vida = minf(vida + enemigo.vida_max * (rango.x + rango.y) / 2.0 / 100.0, enemigo.vida_max)
	elif habilidad == HabilidadesEnemigo.ENDURECERSE:
		# 变硬 nunca le quita escudo (HabilidadesEnemigo._endurecerse()): con capas de defensa rota (tiempo real), el que ya tenía
		# puede pasar del tope de ahora. Sin ellas, el escudo nunca pasa del tope y esto es lo de siempre.
		escudo = maxf(escudo, minf(escudo + enemigo.defensa_en_combate() * _de_habilidad("敌人_变硬") / 100.0, enemigo.escudo_maximo()))
	elif habilidad == HabilidadesEnemigo.ABSORBER:
		vida = minf(vida + dano_esperado(HabilidadesEnemigo.ABSORBER, false) * _de_habilidad("敌人_汲取恢复") / 100.0, enemigo.vida_max)
	return vida + escudo


## 敌人技能命中率(): probabilidad (0–1) de que la habilidad acierte. 自爆 y 俱焚 no fallan.
func prob_acierto(habilidad: String) -> float:
	if habilidad == HabilidadesEnemigo.AUTODESTRUCCION or habilidad == HabilidadesEnemigo.ARDER_JUNTOS:
		return 1.0
	return clampf(enemigo.precision, 0.0, 100.0) / 100.0


## 敌人技能期望伤害(): lo que hace la habilidad de media = daño si acierta × probabilidad de
## acertar × crítico medio (solo las de la casilla del golpe normal pueden ser críticas). Con
## mira_clase (nivel 5) cuenta también la esquiva del jugador.
func dano_esperado(habilidad: String, mira_clase: bool) -> float:
	var dano := dano_al_jugador(habilidad) * prob_acierto(habilidad)
	if HabilidadesEnemigo.casilla_de(habilidad) == HabilidadesEnemigo.CASILLA_GOLPE:
		dano = dano * Formulas.critico_medio(enemigo.prob_critico, enemigo.dano_critico)
	if mira_clase:
		dano = dano * (1.0 - _esquiva_del_jugador() / 100.0)
	return dano


## 正在攒大招(): tiene 大招 o 究极大招 y con dos golpes normales más llena la energía. Entonces no la
## malgasta en golpes fuertes, 汲取, 变硬…
func esta_cargando_definitiva() -> bool:
	var definitiva := _habilidad(Enemigo.Casilla.DEFINITIVA)
	if definitiva != HabilidadesEnemigo.DEFINITIVA and definitiva != HabilidadesEnemigo.ULTRADEFINITIVA:
		return false
	return enemigo.energia + HabilidadesEnemigo.energia_ganada(_habilidad(Enemigo.Casilla.GOLPE)) * 2.0 >= enemigo.energia_max


## 回血会浪费(): pastar cuando le falta menos de 敌人智能_回血浪费线 % de lo que cura de media.
## (De las demás habilidades nunca se dice que sean un desperdicio.)
func curarse_es_desperdicio(habilidad: String) -> bool:
	if habilidad != HabilidadesEnemigo.PASTAR and habilidad != HabilidadesEnemigo.PASTAR_CON_ESTILO:
		return false
	var rango := HabilidadesEnemigo.rango_pastar(habilidad)
	var cura_media := enemigo.vida_max * (rango.x + rango.y) / 2.0 / 100.0
	return enemigo.vida_max - enemigo.vida < cura_media * parametro("敌人智能_回血浪费线") / 100.0


## 俱焚划算(): 俱焚 quema parte de su vida. Solo compensa con la vida por encima de
## 敌人智能_俱焚生命线 % y si lo que le quedaría aguanta el golpe del jugador.
func compensa_arder(amenaza: float) -> bool:
	if enemigo.vida < enemigo.vida_max * parametro("敌人智能_俱焚生命线") / 100.0:
		return false
	var le_quedaria := enemigo.vida * (1.0 - _de_habilidad("敌人_俱焚消耗生命值") / 100.0) + enemigo.escudo
	return le_quedaria > amenaza


## 伤害最高的格子(): de lo que puede usar ahora, la casilla que más daño hace de media. Si nada
## hace daño, la del golpe normal.
func casilla_mas_danina(mira_clase: bool, puede_autodestruirse: bool) -> Enemigo.Casilla:
	var mejor := Enemigo.Casilla.GOLPE
	var mayor_dano := 0.0
	for casilla in CASILLAS:
		var habilidad := _habilidad(casilla)
		if not enemigo.puede_usar(habilidad) or (habilidad == HabilidadesEnemigo.AUTODESTRUCCION and not puede_autodestruirse):
			continue
		var dano := dano_esperado(habilidad, mira_clase)
		if dano > mayor_dano:
			mejor = casilla
			mayor_dano = dano
	return mejor


## 玩家威胁(): cuánto calcula el enemigo que puede quitarle el jugador en su próximo turno.
##   · Nivel 4: no sabe la clase. Cuenta el básico y, si ve la definitiva lista, lo multiplica
##     por 敌人智能_玩家大招倍数.
##   · Nivel 5 (mira_clase): el golpe más fuerte de esa clase.
func amenaza_del_jugador(mira_clase: bool) -> float:
	if mira_clase:
		return golpe_mas_fuerte_del_jugador()
	var dano := dano_basico_del_jugador()
	if clase.definitiva_disponible(duelo):
		dano = dano * parametro("敌人智能_玩家大招倍数")
	return dano


## 玩家出手伤害(): lo que le haría al enemigo un golpe del jugador de `dano_base` si acierta.
## Como Duelo.atacar_enemigo(), pero con el crítico de media.
func dano_de_golpe_del_jugador(dano_base: float, puede_criticar: bool = false, critico_seguro: bool = false,
		dano_verdadero: bool = false) -> float:
	var dano := dano_base
	if critico_seguro:
		dano = dano * clase.dano_critico_en_combate(jugador) / 100.0
	elif puede_criticar:
		dano = dano * Formulas.critico_medio(clase.prob_critico_en_combate(jugador), clase.dano_critico_en_combate(jugador))
	if not dano_verdadero:
		dano = dano * Formulas.resto_tras_defensa(enemigo.defensa_en_combate())
	return dano * Formulas.factor_bono_reduccion(duelo.bono_dano_al_enemigo(), duelo.reduccion_dano_hecho())


## 玩家最强一击(): el golpe más fuerte que el jugador puede dar en su próximo turno. Qué golpes
## tiene lo dice su clase (ClaseJugador.golpes_previstos()).
func golpe_mas_fuerte_del_jugador() -> float:
	var golpes := clase.golpes_previstos(self)
	if golpes.is_empty():
		return 0.0
	var mas_fuerte := golpes[0]
	for dano in golpes:
		mas_fuerte = maxf(mas_fuerte, dano)
	return mas_fuerte


# ---------------------------------------------------------------------------------------------
# Niveles 4 y 5: los pasos
# ---------------------------------------------------------------------------------------------

## 敌人斩杀(): si alguna habilidad mata al jugador con solo acertar (sin contar críticos), la usa.
## Entre varias, la que más probabilidades tiene de acertar; a igualdad, la primera casilla, que
## suele ser la más barata. NINGUNA si no puede matar.
func rematar(mira_clase: bool) -> int:
	var vida_del_jugador := jugador.vida + jugador.escudo
	var mejor := NINGUNA
	var mayor_seguridad := 0.0
	for casilla in CASILLAS:
		var habilidad := _habilidad(casilla)
		if not enemigo.puede_usar(habilidad) or dano_al_jugador(habilidad) < vida_del_jugador:
			continue
		var seguridad := prob_acierto(habilidad)
		if mira_clase:
			seguridad = seguridad * (1.0 - _esquiva_del_jugador() / 100.0)
		if seguridad > mayor_seguridad:
			mejor = casilla
			mayor_seguridad = seguridad
	return mejor


## 敌人保命(): si el jugador puede matarlo en su próximo turno (el escudo cuenta como vida), usa
## la casilla de recuperación cuando con ella aguantaría; si no, se lo juega todo a lo que más
## daño haga (aquí sí vale 自爆: de perdidos, al río). NINGUNA si no está en peligro.
func salvarse(amenaza: float, mira_clase: bool) -> int:
	if amenaza < enemigo.vida + enemigo.escudo:
		return NINGUNA
	var recuperacion := _habilidad(Enemigo.Casilla.RECUPERACION)
	if enemigo.puede_usar(recuperacion) and vida_tras_salvarse(recuperacion) > amenaza:
		return Enemigo.Casilla.RECUPERACION
	return casilla_mas_danina(mira_clase, true)


## 该放大招了(): con la energía llena, la definitiva (guardarla desperdicia la energía de los
## golpes). Menos 自爆, que no se usa por tener energía, y 俱焚, que solo si compensa.
func toca_definitiva(amenaza: float) -> bool:
	var definitiva := _habilidad(Enemigo.Casilla.DEFINITIVA)
	if not enemigo.puede_usar(definitiva) or definitiva == HabilidadesEnemigo.AUTODESTRUCCION:
		return false
	if definitiva == HabilidadesEnemigo.ARDER_JUNTOS:
		return compensa_arder(amenaza)
	return true


## 该攒能量了(): con un golpe normal más llena la energía y, después, la definitiva remataría al
## jugador: golpea para llenarla.
func toca_guardar_energia(mira_clase: bool) -> bool:
	var golpe := _habilidad(Enemigo.Casilla.GOLPE)
	var definitiva := _habilidad(Enemigo.Casilla.DEFINITIVA)
	if enemigo.energia >= enemigo.energia_max or enemigo.energia + HabilidadesEnemigo.energia_ganada(golpe) < enemigo.energia_max:
		return false
	var dano_del_golpe := dano_esperado(golpe, mira_clase)
	return dano_al_jugador(definitiva) >= jugador.vida + jugador.escudo - dano_del_golpe


## 该挡一下(): tiene 变硬 y el jugador puede quitarle 敌人智能_变硬威胁线 % o más de su vida + escudo
## sin que el escudo de ahora lo pare.
func conviene_parar(amenaza: float) -> bool:
	if _habilidad(Enemigo.Casilla.RECUPERACION) != HabilidadesEnemigo.ENDURECERSE or not enemigo.puede_usar(HabilidadesEnemigo.ENDURECERSE):
		return false
	return amenaza >= (enemigo.vida + enemigo.escudo) * parametro("敌人智能_变硬威胁线") / 100.0 and enemigo.escudo < amenaza


## 该变硬了(): cuándo endurecerse aunque esté sano. TIRA UN DADO cuando no tiene nada de escudo ni
## está cargando la definitiva: se endurece igualmente con 敌人智能_健康变硬概率 %.
func toca_endurecerse(amenaza: float) -> bool:
	if _habilidad(Enemigo.Casilla.RECUPERACION) != HabilidadesEnemigo.ENDURECERSE or not enemigo.puede_usar(HabilidadesEnemigo.ENDURECERSE):
		return false
	# Con el jugador a punto de caer no se entretiene: a por él.
	if jugador.vida < jugador.vida_maxima() * parametro("敌人智能_追杀线") / 100.0:
		return false
	if conviene_parar(amenaza):
		return true
	if enemigo.escudo <= 0.0 and not esta_cargando_definitiva() and duelo.azar.entero(1, 100) <= parametro("敌人智能_健康变硬概率"):
		return true
	return false


## 该汲取了(): cuándo absorber aunque esté sano. Herido, siempre (pega y se cura). Sano, es un
## ataque fuerte más: no lo usa si el de la casilla del golpe fuerte duele más; si no, TIRA UN
## DADO y lo usa con 敌人智能_汲取概率 %.
func toca_absorber(mira_clase: bool) -> bool:
	if _habilidad(Enemigo.Casilla.RECUPERACION) != HabilidadesEnemigo.ABSORBER or not enemigo.puede_usar(HabilidadesEnemigo.ABSORBER):
		return false
	if esta_cargando_definitiva():
		return false
	var dano := dano_esperado(HabilidadesEnemigo.ABSORBER, mira_clase)
	var vida_que_falta := enemigo.vida_max - enemigo.vida
	if vida_que_falta >= dano * _de_habilidad("敌人_汲取恢复") / 100.0 * parametro("敌人智能_回血浪费线") / 100.0:
		return true
	var fuerte := _habilidad(Enemigo.Casilla.GOLPE_FUERTE)
	if enemigo.puede_usar(fuerte) and dano_esperado(fuerte, mira_clase) >= dano:
		return false
	return duelo.azar.entero(1, 100) <= parametro("敌人智能_汲取概率")


## 该嗜血了(): la sed de sangre es el preludio de la definitiva: 嗜血 → golpe normal (llena la
## energía) → 大招, con el ataque subido en los dos últimos. Fuera de eso los listos no la usan.
func toca_sed_de_sangre(amenaza: float, mira_clase: bool) -> bool:
	if _habilidad(Enemigo.Casilla.GOLPE_FUERTE) != HabilidadesEnemigo.SED_DE_SANGRE or not enemigo.puede_usar(HabilidadesEnemigo.SED_DE_SANGRE):
		return false
	var golpe := _habilidad(Enemigo.Casilla.GOLPE)
	var definitiva := _habilidad(Enemigo.Casilla.DEFINITIVA)
	# 自爆 y 俱焚 van con la vida, no con el ataque: la sed de sangre no las mejora.
	if definitiva != HabilidadesEnemigo.DEFINITIVA and definitiva != HabilidadesEnemigo.ULTRADEFINITIVA:
		return false
	# Ya la tiene llena (toca la definitiva), o tras la sed de sangre y un golpe aún no llenaría.
	var energia := enemigo.energia
	if energia >= enemigo.energia_max \
			or energia - _de_habilidad("敌人_嗜血消耗能量") + HabilidadesEnemigo.energia_ganada(golpe) < enemigo.energia_max:
		return false
	# La definitiva tiene que doler bastante más que el golpe normal para merecerlo.
	if dano_al_jugador(definitiva) < dano_al_jugador(golpe) * parametro("敌人智能_嗜血大招倍数"):
		return false
	# Si el jugador puede matarlo en dos turnos, no llegaría a aprovecharla.
	if amenaza * 2.0 >= enemigo.vida + enemigo.escudo:
		return false
	# Si golpe + definitiva ya matan, sobra: directamente el golpe.
	if toca_guardar_energia(mira_clase):
		return false
	return true


## 敌人新技能的时机(): 嗜血, 变硬 y 汲取 tienen su propio momento (también con el enemigo sano).
## El orden importa: 变硬 y 汲取 pueden tirar un dado.
func momento_de_habilidad_especial(amenaza: float, mira_clase: bool) -> int:
	if toca_sed_de_sangre(amenaza, mira_clase):
		return Enemigo.Casilla.GOLPE_FUERTE
	if toca_endurecerse(amenaza):
		return Enemigo.Casilla.RECUPERACION
	if toca_absorber(mira_clase):
		return Enemigo.Casilla.RECUPERACION
	return NINGUNA


# ---------------------------------------------------------------------------------------------
# Nivel 5: contramedidas contra la clase del jugador
# ---------------------------------------------------------------------------------------------

## 敌人等一回合(): con qué pasar el turno sin pegar al jugador, si hay algo que sirva:
## 变硬 → 嗜血 → pastar (si no es un desperdicio). NINGUNA si no tiene nada.
func esperar_un_turno() -> int:
	var recuperacion := _habilidad(Enemigo.Casilla.RECUPERACION)
	var fuerte := _habilidad(Enemigo.Casilla.GOLPE_FUERTE)
	if recuperacion == HabilidadesEnemigo.ENDURECERSE and enemigo.puede_usar(HabilidadesEnemigo.ENDURECERSE):
		return Enemigo.Casilla.RECUPERACION
	if fuerte == HabilidadesEnemigo.SED_DE_SANGRE and enemigo.puede_usar(HabilidadesEnemigo.SED_DE_SANGRE):
		return Enemigo.Casilla.GOLPE_FUERTE
	if (recuperacion == HabilidadesEnemigo.PASTAR or recuperacion == HabilidadesEnemigo.PASTAR_CON_ESTILO) \
			and enemigo.puede_usar(recuperacion) and not curarse_es_desperdicio(recuperacion):
		return Enemigo.Casilla.RECUPERACION
	return NINGUNA


## 等一回合或者平A(): espera si puede; si no, el golpe normal (el ataque más flojo: lo gordo se guarda).
func esperar_o_golpear() -> Enemigo.Casilla:
	var casilla := esperar_un_turno()
	if casilla == NINGUNA:
		return Enemigo.Casilla.GOLPE
	return casilla as Enemigo.Casilla


## 敌人最痛的攻击(): de los ataques que puede usar, el que más duele de media, sin 自爆 y con 俱焚
## solo si compensa. Si no puede ninguno, el golpe normal. (Solo lo usa el nivel 5.)
func ataque_mas_doloroso(amenaza: float) -> Enemigo.Casilla:
	var mejor := Enemigo.Casilla.GOLPE
	var mayor_dano := 0.0
	for casilla in CASILLAS:
		var habilidad := _habilidad(casilla)
		if not enemigo.puede_usar(habilidad) or habilidad == HabilidadesEnemigo.AUTODESTRUCCION \
				or (habilidad == HabilidadesEnemigo.ARDER_JUNTOS and not compensa_arder(amenaza)):
			continue
		var dano := dano_esperado(habilidad, true)
		if dano > mayor_dano:
			mejor = casilla
			mayor_dano = dano
	return mejor


## 是打人的招(): la habilidad pega al jugador (pastar, endurecerse y la sed de sangre, no).
func es_ataque(habilidad: String) -> bool:
	return HabilidadesEnemigo.multiplicador(habilidad) > 0.0 or habilidad == HabilidadesEnemigo.AUTODESTRUCCION \
			or habilidad == HabilidadesEnemigo.ARDER_JUNTOS


## 是重的招(): un golpe «pesado»: los de la casilla de la definitiva, los golpes fuertes y 汲取.
func es_golpe_pesado(habilidad: String) -> bool:
	return es_de_definitiva(habilidad) or habilidad == HabilidadesEnemigo.GOLPE_FUERTE \
			or habilidad == HabilidadesEnemigo.GOLPE_BESTIAL or habilidad == HabilidadesEnemigo.ABSORBER


## La habilidad es de las que van en la casilla de la definitiva (大招格).
func es_de_definitiva(habilidad: String) -> bool:
	return HabilidadesEnemigo.casilla_de(habilidad) == HabilidadesEnemigo.CASILLA_DEFINITIVA


## 主动对策(): contra algunas clases el nivel 5 decide su jugada directamente, antes de pensar la
## normal (en el original: 狂战士, 重装骑士, 坦克, 前线装甲 y 拳脚武师; contra el Guerrero, nada).
func _contramedida_activa(amenaza: float) -> int:
	var contramedida := clase.contramedida_activa(self, amenaza)
	if contramedida == null:
		return NINGUNA
	return _descubrir(contramedida)


## 对策检查(): con la jugada normal ya pensada, mira si contra esta clase es caer en su trampa y la
## cambia. Si lo que cambiaría es la definitiva y ya lleva 敌人智能_最多忍几回合 turnos
## aguantándola, la usa igualmente (si no, un jugador que nunca le diera la ocasión la tendría
## parada todo el combate). Al rematar y al salvarse no se revisa nada.
func revisar_jugada(casilla: int, amenaza: float) -> int:
	var contramedida := clase.contramedida_al_revisar(self, casilla as Enemigo.Casilla, amenaza)
	if contramedida == null or contramedida.casilla == casilla:
		return casilla
	if es_de_definitiva(_habilidad(casilla)) and enemigo.definitiva_aguantada >= parametro("敌人智能_最多忍几回合"):
		return casilla
	return _descubrir(contramedida)


## 看穿了(): aplica una contramedida de clase y apunta la frase que la explica.
func _descubrir(contramedida: Contramedida) -> int:
	enemigo.explicacion_contramedida = contramedida.explicacion
	return contramedida.casilla


# ---------------------------------------------------------------------------------------------
# Lecturas de la clase del jugador que aún no tienen gancho
# ---------------------------------------------------------------------------------------------

## 玩家闪避概率(): % de que el jugador esquive un golpe que acierta. Solo lo mira el nivel 5.
## En eljuego.py solo esquivaba el 虎杖悠仁 viejo (habilidad 1 y lo que dejaba la definitiva). El de ahora (gagagugu, fase
## 10) no esquiva: es 0 para todas las clases, como cuenta el original con cualquier otra. Se quedará o se irá con la IA
## nueva (fase 11).
func _esquiva_del_jugador() -> float:
	return 0.0


## 前线装甲格挡(): puntos de daño que el jugador bloquea de cada golpe (ClaseJugador.bloqueo(); hoy solo el
## 前线装甲 mientras carga, con su pasiva 2).
func _bloqueo_del_jugador() -> float:
	return clase.bloqueo(duelo)


# ---------------------------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------------------------

## La habilidad que el enemigo tiene en una casilla (敌人技能[格子 − 1]).
func _habilidad(casilla: int) -> String:
	return enemigo.habilidades[casilla]


## Un número de las habilidades enemigas (敌人_X de datos_juego.json).
static func _de_habilidad(clave: String) -> float:
	return Datos.num(Datos.S_HABILIDADES_ENEMIGO, clave)

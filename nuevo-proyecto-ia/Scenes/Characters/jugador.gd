extends CharacterBody2D

const SPEED = 300

# Variables para Greedy
var objetivo_grid = Vector2i(9, 25)  # CAMBIA ESTO para establecer tu objetivo
var camino = []  # Array de Vector2i con el camino calculado
var siguiendo_camino = false
var indice_camino = 0
var grid_script = null

func _ready() -> void:
	print("Estoy vivo")
	# Obtener referencia al script del grid
	grid_script = get_parent()
	if grid_script:
		print("Grid encontrado correctamente")
	else:
		print("ERROR: No se encontrÃ³ el grid")

func _physics_process(_delta):
	# Si estÃ¡ siguiendo un camino automÃ¡tico
	if siguiendo_camino and camino.size() > 0:
		mover_por_camino()
	else:
		# Control manual normal
		movimiento_manual()
	
	move_and_slide()
	animation()

func movimiento_manual():
	var input_vector = Vector2.ZERO
	
	if Input.get_axis("ui_left", "ui_right") != 0:
		input_vector.x = Input.get_axis("ui_left", "ui_right")
	elif Input.get_axis("ui_up", "ui_down") != 0:
		input_vector.y = Input.get_axis("ui_up", "ui_down")
	
	velocity = input_vector * SPEED

func _input(event):
	# Presiona ENTER para calcular/recalcular el camino
	if event.is_action_pressed("ui_accept"):  # ENTER
		calcular_camino_greedy()

func calcular_camino_greedy():
	if not grid_script:
		print("ERROR: Grid no disponible")
		return
	
	# Obtener posiciÃ³n actual en el grid
	var pos_actual_mundo = global_position
	var pos_actual_grid = grid_script.world_to_grid(pos_actual_mundo)
	
	print("\n=== CALCULANDO CAMINO GREEDY ===")
	print("PosiciÃ³n actual (grid): ", pos_actual_grid)
	print("Objetivo (grid): ", objetivo_grid)
	
	# Ejecutar Greedy
	camino = greedy_search(pos_actual_grid, objetivo_grid)
	
	if camino.size() > 0:
		print("Camino encontrado con %d pasos" % camino.size())
		print("Camino: ", camino)
		siguiendo_camino = true
		indice_camino = 0
	else:
		print("No se encontrÃ³ camino al objetivo")
		siguiendo_camino = false

func greedy_search(inicio: Vector2i, objetivo: Vector2i) -> Array:
	if not grid_script.is_valid_position(inicio.x, inicio.y):
		print("PosiciÃ³n inicial invÃ¡lida")
		return []
	
	if not grid_script.is_valid_position(objetivo.x, objetivo.y):
		print("PosiciÃ³n objetivo invÃ¡lida")
		return []
	
	if not grid_script.is_walkable(objetivo.x, objetivo.y):
		print("Objetivo no es transitable")
		return []
	
	var visitados = {}  # Diccionario para marcar nodos visitados
	var franja = []  # Cola de prioridad (array de diccionarios)
	var padres = {}  # Para reconstruir el camino
	
	# Agregar nodo inicial a la franja
	var nodo_inicial = {
		"pos": inicio,
		"h": heuristica_manhattan(inicio, objetivo)
	}
	franja.append(nodo_inicial)
	padres[inicio] = null
	
	# LÃ­mite de iteraciones para evitar loops infinitos
	var max_iteraciones = 113*104
	var iteraciones = 0
	
	while franja.size() > 0 and iteraciones < max_iteraciones:
		iteraciones += 1
		
		# Ordenar franja por heurÃ­stica (menor primero)
		franja.sort_custom(func(a, b): return a.h < b.h)
		
		# Extraer el nodo con menor heurÃ­stica
		var actual_dict = franja.pop_front()
		var actual = actual_dict.pos
		
		# Si llegamos al objetivo, reconstruir camino
		if actual == objetivo:
			print("Â¡Objetivo alcanzado!")
			return reconstruir_camino(padres, actual)
		
		# Si ya fue visitado, continuar
		if visitados.has(actual):
			continue
		
		# Marcar como visitado
		visitados[actual] = true
		
		# Expandir vecinos
		var vecinos = grid_script.get_neighbors(actual.x, actual.y)
		
		for vecino in vecinos:
			# Si no ha sido visitado, agregarlo a la franja
			if not visitados.has(vecino):
				var h = heuristica_manhattan(vecino, objetivo)
				var nodo_vecino = {
					"pos": vecino,
					"h": h
				}
				franja.append(nodo_vecino)
				
				# Guardar el padre solo si no existe
				if not padres.has(vecino):
					padres[vecino] = actual
	
	if iteraciones >= max_iteraciones:
		print("LÃ­mite de iteraciones alcanzado")
		return []
	
	print("No se encontrÃ³ camino al objetivo")
	return []

func reconstruir_camino(padres: Dictionary, objetivo: Vector2i) -> Array:
	var camino = []
	var actual = objetivo
	
	# Reconstruir desde el objetivo hasta el inicio
	while actual != null:
		camino.append(actual)
		actual = padres.get(actual)
	
	# Invertir para tener el camino de inicio a objetivo
	camino.reverse()
	return camino

func heuristica_manhattan(desde: Vector2i, hasta: Vector2i) -> float:
	return abs(desde.x - hasta.x) + abs(desde.y - hasta.y)

func mover_por_camino():
	if indice_camino >= camino.size():
		# Llegamos al final del camino
		siguiendo_camino = false
		velocity = Vector2.ZERO
		print("Â¡Objetivo alcanzado!")
		return
	
	# Obtener siguiente posiciÃ³n en el camino
	var siguiente_grid = camino[indice_camino]
	var siguiente_mundo = grid_script.grid_to_world(siguiente_grid)
	
	# Calcular direcciÃ³n hacia la siguiente celda
	var direccion = (siguiente_mundo - global_position).normalized()
	
	# Si estamos cerca de la siguiente celda, avanzar al siguiente paso
	if global_position.distance_to(siguiente_mundo) < 5:
		indice_camino += 1
		if indice_camino >= camino.size():
			siguiendo_camino = false
			velocity = Vector2.ZERO
			return
	
	velocity = direccion * SPEED

func animation():
	if velocity.x == 0 and velocity.y == 0:
		$animaciones.play("IdleDown")
	elif velocity.x < 0:
		$animaciones.play("RunLeft")
	elif velocity.x > 0:
		$animaciones.play("RunRight")
	
	if velocity.y < 0:
		$animaciones.play("RunUp")
	elif velocity.y > 0:
		$animaciones.play("RunDown")

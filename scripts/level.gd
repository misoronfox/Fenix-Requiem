extends Node2D
## Etapa: se construye desde un mapa ASCII (16 px por celda).
##   #  muro/suelo      P  inicio de la Agente   E  enemigo (según `enemy_legend`)
##   D  punto amarillo temporal que habilita doble salto
##   G  puerta de seguridad (se abre al eliminar a todos los enemigos)
##   X  salida de la etapa

signal exit_reached

const TILE := 16
const EnemyScript := preload("res://scripts/enemy.gd")
## Mapa por defecto para el carácter `E`. Cada nivel puede sobrescribirlo con
## la clave `enemy_legend`. Si el ID no está registrado, se usa el ninja
## provisional para no romper las etapas actuales.
const DEFAULT_ENEMY_LEGEND := {"E": &"kurogane_ninja"}

const LEVELS := [
	{
		"name": "Etapa 1 · Puerto de Contenedores",
		"hint": "Golpea (J) justo en el pulso y mantén la racha de adrenalina.",
		"bg": Color("#0e1420"), "tile": Color("#2b3a4f"), "edge": Color("#5f7fa0"),
		"rows": [
			"########################################################",
			"#......................................................#",
			"#......................................................#",
			"#......................................................#",
			"#......................................................#",
			"#......................................................#",
			"#......................................................#",
			"#......................................................#",
			"#.........................D.........................X..#",
			"#.......................#####..................#########",
			"#..............................................#########",
			"#..............................................#########",
			"#..................####........................#########",
			"#.........###..................................#########",
			"#..P......###...E................E......E......#########",
			"########################################################",
			"########################################################"
		],
	},
	{
		"name": "Etapa 2 · Club Kurogane",
		"hint": "Elimina a todos para abrir la puerta y mantén la cadencia.",
		"bg": Color("#120914"), "tile": Color("#2a1530"), "edge": Color("#ff2e88"),
		"rows": [
			"##############################################################",
			"#...........................................#................#",
			"#...........................................#................#",
			"#...........................................#................#",
			"#...........................................#................#",
			"#...........................................#................#",
			"#...........................................#................#",
			"#...........................................#................#",
			"#...........................................#................#",
			"#................................#####......#................#",
			"#...........................................#................#",
			"#.................####......................G................#",
			"#.......###.................................G................#",
			"#...........................................G................#",
			"#..P..........E.......E.......E......E......G.............X..#",
			"##############################################################",
			"##############################################################"
		],
	},
]

var data: Dictionary
var rows: Array
var width := 0
var height := 0
var player: Node2D
var pickups: Array = []
var exit_rect := Rect2()
var gate_body: StaticBody2D
var gate_cells: Array = []
var enemies_alive := 0
var enemy_legend: Dictionary = DEFAULT_ENEMY_LEGEND
var finished := false
var pulse := 0.0


func build(index: int) -> Vector2:
	data = LEVELS[index]
	rows = data.rows
	enemy_legend = data.get("enemy_legend", DEFAULT_ENEMY_LEGEND)
	height = rows.size()
	width = (rows[0] as String).length()
	var spawn := Vector2.ZERO
	for y in height:
		var run_start := -1
		for x in width + 1:
			var c: String = rows[y][x] if x < width else "."
			if c == "#":
				if run_start < 0:
					run_start = x
				continue
			if run_start >= 0:
				_add_solid(Rect2(run_start * TILE, y * TILE, (x - run_start) * TILE, TILE))
				run_start = -1
			var feet := Vector2(x * TILE + TILE * 0.5, y * TILE + 4)
			match c:
				"P":
					spawn = feet
				"E":
					var e := _spawn_enemy(c, feet)
					if e != null:
						enemies_alive += 1
						e.tree_exited.connect(_on_enemy_gone)
				"D":
					pickups.append({"pos": feet, "taken": false})
				"X":
					exit_rect = Rect2(x * TILE - 4, y * TILE - TILE, TILE + 8, TILE * 2)
				"G":
					gate_cells.append(Vector2i(x, y))
	if not gate_cells.is_empty():
		var top: Vector2i = gate_cells[0]
		var bottom: Vector2i = gate_cells[-1]
		gate_body = _add_solid(Rect2(top.x * TILE, top.y * TILE, TILE, (bottom.y - top.y + 1) * TILE))
	Conductor.beat.connect(_on_beat)
	return spawn


func level_size() -> Vector2:
	return Vector2(width * TILE, height * TILE)


## Resuelve el carácter del mapa con la leyenda del nivel. Si no hay una
## definición registrada para el ID, cae al ninja provisional.
func _spawn_enemy(cell: String, feet: Vector2) -> Node2D:
	var id: StringName = enemy_legend.get(cell, &"")
	if id != &"" and EnemyDatabase.has(id):
		var spawned := EnemyFactory.spawn(id, self, feet)
		if spawned != null:
			return spawned
	var legacy: CharacterBody2D = EnemyScript.new()
	legacy.position = feet
	add_child(legacy)
	return legacy


func _add_solid(r: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = CollisionLayers.WORLD
	body.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = r.size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = r.position + r.size * 0.5
	body.add_child(col)
	add_child(body)
	return body


func _on_enemy_gone() -> void:
	enemies_alive -= 1


func _on_beat(_b: int) -> void:
	pulse = 1.0


func _physics_process(delta: float) -> void:
	pulse = maxf(pulse - delta * 4.0, 0.0)
	queue_redraw()
	if player == null or finished:
		return
	var pp := player.global_position
	# Excepcion temporal: punto amarillo de doble salto.
	for pickup in pickups:
		if not pickup.taken and pp.distance_to(pickup.pos) < 14.0:
			pickup.taken = true
			GameState.abilities.double_jump = true
			GameState.message.emit("Punto amarillo: doble salto temporal desbloqueado")
	# Puerta de seguridad
	if gate_body and enemies_alive <= 0:
		gate_body.queue_free()
		gate_body = null
		GameState.message.emit("La puerta de seguridad se abre...")
	# Salida
	if exit_rect.has_point(pp):
		finished = true
		exit_reached.emit()


func _draw() -> void:
	var size := level_size()
	var bg: Color = data.bg
	draw_rect(Rect2(Vector2.ZERO, size), bg)
	# Fondo: edificios de la ciudad que "respiran" con el pulso de la música
	for i in range(0, int(size.x), 48):
		var h := 60.0 + float((i * 37) % 70) + pulse * 6.0
		draw_rect(Rect2(i, size.y - 32 - h, 20, h), bg.lightened(0.06 + pulse * 0.04))
	var tile: Color = data.tile
	var edge: Color = data.edge
	for y in height:
		var row: String = rows[y]
		for x in width:
			if row[x] == "#":
				draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), tile)
				if y > 0 and (rows[y - 1] as String)[x] != "#":
					draw_rect(Rect2(x * TILE, y * TILE, TILE, 2), edge)
				if (x + y) % 3 == 0:
					draw_rect(Rect2(x * TILE + 4, y * TILE + 6, 2, 2), tile.darkened(0.3))
	# Puerta de seguridad
	if gate_body:
		for cell in gate_cells:
			for k in 4:
				draw_rect(Rect2(cell.x * TILE + 1 + k * 4, cell.y * TILE, 2, TILE), Color(0.85, 0.15, 0.2, 0.6 + pulse * 0.4))
	# Punto amarillo temporal de doble salto.
	for pickup in pickups:
		if pickup.taken:
			continue
		var bob := -absf(sin(Conductor.beat_phase() * PI)) * 3.0
		var pos: Vector2 = pickup.pos + Vector2(0, bob - 4)
		draw_circle(pos, 4.0 + pulse, Color("#ffd23f"))
		draw_circle(pos, 2.0, Color("#fff3a1"))
	# Salida
	if exit_rect.size != Vector2.ZERO:
		var r := exit_rect
		draw_rect(Rect2(r.position.x + 4, r.position.y, r.size.x - 8, r.size.y), Color("#0b0a12"))
		draw_rect(Rect2(r.position.x + 4, r.position.y, r.size.x - 8, 2), Color("#d7263d"))
		draw_rect(Rect2(r.position.x + 4, r.position.y, 2, r.size.y), Color("#d7263d", 0.5 + pulse * 0.5))
		draw_rect(Rect2(r.end.x - 6, r.position.y, 2, r.size.y), Color("#d7263d", 0.5 + pulse * 0.5))

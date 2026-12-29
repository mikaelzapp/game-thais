@tool
extends RefCounted
## Topologia compartilhada para um nível. Os índices referem-se à lista
## compacta de amostras da grade fina (coluna, linha).

var samples: Array[Vector2i] = []
var indices := PackedInt32Array()


func _init(n: int, level: int) -> void:
	var step := 1 << level
	var width := n + 1
	var lookup := PackedInt32Array()
	lookup.resize(width * width)
	for z in range(width):
		for x in range(width):
			if x == 0 or x == n or z == 0 or z == n or (x % step == 0 and z % step == 0):
				lookup[z * width + x] = samples.size()
				samples.append(Vector2i(x, z))

	# Núcleo regular, separado das quatro faixas trapezoidais de transição.
	for z in range(step, n - step, step):
		for x in range(step, n - step, step):
			var a := z * width + x
			var b := a + step * width
			_triangle(lookup, a, a + step, b)
			_triangle(lookup, b, a + step, b + step)

	# Em cada lado percorremos o contorno no sentido horário visto de cima.
	# Todos os níveis incluem os n+1 pontos reais de cada borda, sem saias.
	for side in range(4):
		var origin: int = [0, n, n * width + n, n * width][side]
		var along: int = [1, width, -1, -width][side]
		var inward: int = [width, -1, -width, 1][side]
		var inner := origin + step * inward
		for x in range(n):
			var at := origin + x * along
			var anchor := clampi(x - x % step, step, n - step)
			_triangle(lookup, at, at + along, inner + anchor * along)
		for x in range(step, n - step, step):
			var at := inner + x * along
			_triangle(lookup, at, origin + (x + step) * along, at + step * along)


func _triangle(lookup: PackedInt32Array, a: int, b: int, c: int) -> void:
	indices.append(lookup[a])
	indices.append(lookup[b])
	indices.append(lookup[c])


static func choose(distance: float, limits: Vector3, previous: int) -> int:
	# Histerese evita trocas repetidas ao pairar sobre uma fronteira.
	for level in range(3):
		var margin := 1.1 if previous <= level else 1.0
		if distance < limits[level] * margin:
			return level
	return 3

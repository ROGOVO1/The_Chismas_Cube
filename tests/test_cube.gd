extends SceneTree
## Tests rapides de la logique du cube :
##   godot --headless --path . -s tests/test_cube.gd


func _init() -> void:
	var ok := true
	# Sens de rotation de Godot (règle de la main droite)
	var v := Basis(Vector3.UP, PI / 2) * Vector3.BACK
	ok = _check("rotation main droite", v.round() == Vector3.RIGHT) and ok

	for n in [2, 3, 4, 5]:
		var cube := RubikCube.new()
		root.add_child(cube)
		cube.build(n)
		ok = _check("%dx%d neuf résolu" % [n, n], cube.is_solved()) and ok
		var expected: int = n * n * n - maxi(n - 2, 0) ** 3
		ok = _check("%dx%d nombre de cubies" % [n, n], cube.cubies.size() == expected) and ok
		cube.scramble(30)
		ok = _check("%dx%d mélangé non résolu" % [n, n], not cube.is_solved()) and ok
		while not cube.history.is_empty():
			var m: Array = cube.history.pop_back()
			cube._do_move(m[0], m[1], -m[2], false, false)
		ok = _check("%dx%d défait -> résolu" % [n, n], cube.is_solved()) and ok
		# Quatre quarts de tour = identité
		for i in 4:
			cube._do_move(0, n - 1, 1, false, false)
		ok = _check("%dx%d 4 quarts de tour" % [n, n], cube.is_solved()) and ok
		cube.free()
	print("TOUS LES TESTS OK" if ok else "ÉCHEC")
	quit(0 if ok else 1)


func _check(test_name: String, cond: bool) -> bool:
	print(("  ok   " if cond else "  FAIL ") + test_name)
	return cond

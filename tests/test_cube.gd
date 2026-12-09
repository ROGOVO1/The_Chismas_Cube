extends SceneTree
## Quick tests of the cube's logic:
##   godot --headless --path . -s tests/test_cube.gd


func _init() -> void:
	var ok := true
	# Godot's direction of rotation (right-hand rule)
	var v := Basis(Vector3.UP, PI / 2) * Vector3.BACK
	ok = _check("right-hand rotation", v.round() == Vector3.RIGHT) and ok

	for n in [2, 3, 4, 5]:
		var cube := RubikCube.new()
		root.add_child(cube)
		cube.build(n)
		ok = _check("%dx%d new is solved" % [n, n], cube.is_solved()) and ok
		var expected: int = n * n * n - maxi(n - 2, 0) ** 3
		ok = _check("%dx%d cubie count" % [n, n], cube.cubies.size() == expected) and ok
		cube.scramble(30)
		ok = _check("%dx%d scrambled is not solved" % [n, n], not cube.is_solved()) and ok
		while not cube.history.is_empty():
			var m: Array = cube.history.pop_back()
			cube._do_move(m[0], m[1], -m[2], false, false)
		ok = _check("%dx%d undone -> solved" % [n, n], cube.is_solved()) and ok
		# Four quarter turns = identity
		for i in 4:
			cube._do_move(0, n - 1, 1, false, false)
		ok = _check("%dx%d 4 quarter turns" % [n, n], cube.is_solved()) and ok
		cube.free()
	print("ALL TESTS PASSED" if ok else "FAILED")
	quit(0 if ok else 1)


func _check(test_name: String, cond: bool) -> bool:
	print(("  ok   " if cond else "  FAIL ") + test_name)
	return cond

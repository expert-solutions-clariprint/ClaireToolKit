// Gantt module tests
// Build (with local Gd linked):
//   CLAIRE_LIBS=/path/to/ClaireToolKit claire -os 3 -cm
// Run: ./Darwin-arm-g++21.0.0/Gantt -f tests/test.cl -q

PASSED:integer := 0
FAILED:integer := 0
[check(name:string, cond:boolean) : void ->
	if cond (PASSED :+ 1, printf("ok - ~A\n", name))
	else (FAILED :+ 1, printf("FAIL - ~A\n", name))]

(let g := Gantt/gGraph(width = 240, height = 100, rules = list(Gantt/gRule(scale = 0.0, step = 0))) in
	let t1 := Gantt/gTask(graph = g, title = "A", time_start = 3.0, time_duration = 4.0),
		t2 := Gantt/gTask(graph = g, title = "B", time_start = 0.0, time_duration = 2.0, needs = list(t1)) in
	(let im := Gantt/draw(g) in
		(check("graph draws", im != unknown),
		 check("graph dimensions", (Gd/imageSX(im) = 240) & (Gd/imageSY(im) = 100)),
		 check("dependency start preserved/increased", t2.time_start >= 7.0),
		 check("tasks are positioned", t2.positioned?))))

// no tasks is reported instead of dividing by zero
(let g := Gantt/gGraph(width = 100, height = 50),
	raised := (try (Gantt/draw(g), false) catch any true) in
	check("empty graph raises", raised))

// circular dependencies are detected
(let g := Gantt/gGraph(width = 100, height = 50) in
	let a := Gantt/gTask(graph = g, title = "A", time_duration = 1.0),
		b := Gantt/gTask(graph = g, title = "B", time_duration = 1.0, needs = list(a)) in
	(a.needs :add b,
	 let raised := (try (Gantt/draw(g), false) catch any true) in
		check("circular dependency raises", raised)))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))

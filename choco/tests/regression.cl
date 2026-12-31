// Loaded after init.cl, inside module choco.
[enumerateModel(p:Problem) : tuple
 -> let feasible := solve(p,true) in
       tuple(feasible,getNbSol(p.globalSearchSolver))]

[distinctModel(n:integer) : tuple
 -> let p := makeProblem("distinct",10),
        xs := list<IntVar>{makeIntVar(p,1,n) | i in (1 .. 3)} in
       (post(p,allDifferent(xs)), propagate(p), enumerateModel(p))]

[minimumModel(restart:boolean) : integer
 -> let p := makeProblem("minimum",10),
        x := makeIntVar(p,1,10), y := makeIntVar(p,1,4) in
       (post(p,x + y >= 9), minimize(p,x,restart))]

[boundModel() : tuple
 -> let p := makeProblem("bounds",10),
        x := makeBoundIntVar(p,1,10), y := makeBoundIntVar(p,1,4) in
       (post(p,x + y >= 9), propagate(p),
        tuple(getInf(x),getSup(x)))]

[sparseModel() : tuple
 -> let p := makeProblem("sparse",10),
        x := makeIntVar(p,list<integer>(1,3,8)) in
       (remVal(x,3), propagate(p),
        tuple(getInf(x),getSup(x),getDomainSize(x),enumerateModel(p)))]

[queensProblem(n:integer) : Problem
 -> let p := makeProblem("queens",n + 2),
        q := list<IntVar>{makeIntVar(p,1,n) | i in (1 .. n)} in
       (post(p,allDifferent(q)),
        for i in (1 .. n - 1)
           for j in (i + 1 .. n)
              (post(p,q[i] !== q[j] + (j - i)),
               post(p,q[j] !== q[i] + (j - i))),
        p)]

[queensModel(n:integer) : tuple
 -> enumerateModel(queensProblem(n))]

[knapsackModel() : integer
 -> let p := makeProblem("knapsack",10),
        a := makeIntVar(p,0,1), b := makeIntVar(p,0,1),
        c := makeIntVar(p,0,1), profit := makeIntVar(p,0,15) in
       (post(p,2 * a + 3 * b + 4 * c <= 5),
        post(p,profit == 4 * a + 5 * b + 6 * c),
        maximize(p,profit,false))]

// Rows, columns and 2x2 blocks, in row-major order. Zero means blank.
[sudokuModel() : list
 -> let p := makeProblem("sudoku",32),
        cells := list<IntVar>{makeIntVar(p,1,4) | i in (1 .. 16)},
        clues := list(1,0,0,4, 3,0,1,0, 0,0,4,0, 4,0,0,1) in
       (for k in (0 .. 3)
           (post(p,allDifferent(list<IntVar>{cells[4 * k + j] | j in (1 .. 4)})),
            post(p,allDifferent(list<IntVar>{cells[k + j] | j in list(1,5,9,13)}))),
        for k in list(0,2,8,10)
            post(p,allDifferent(list<IntVar>{cells[k + j] | j in list(1,2,5,6)})),
        for i in (1 .. 16)
            (if (clues[i] > 0) setVal(cells[i],clues[i])),
        if solve(p,false) list{getValue(v) | v in cells}
        else nil)]

[magicProblem() : Problem
 -> let p := makeProblem("magic",20),
        cells := list<IntVar>{makeIntVar(p,1,9) | i in (1 .. 9)} in
       (post(p,allDifferent(cells)),
        for line in list(list(1,2,3),list(4,5,6),list(7,8,9),
                         list(1,4,7),list(2,5,8),list(3,6,9),
                         list(1,5,9),list(3,5,7))
            post(p,sumVars(list<IntVar>{cells[i] | i in line}) == 15),
        p)]

[magicModel() : tuple
 -> enumerateModel(magicProblem())]

[cycleModel(colors:integer) : tuple
 -> let p := makeProblem("cycle",10),
        xs := list<IntVar>{makeIntVar(p,1,colors) | i in (1 .. 5)} in
       (for i in (1 .. 4) post(p,xs[i] !== xs[i + 1]),
        post(p,xs[5] !== xs[1]), enumerateModel(p))]

[assignmentModel() : integer
 -> let p := makeProblem("assignment",20),
        xs := list<IntVar>{makeIntVar(p,0,1) | i in (1 .. 9)},
        costs := list<integer>(4,1,3, 2,0,5, 3,2,2),
        total := makeIntVar(p,0,22) in
       (for k in (0 .. 2)
           (post(p,sumVars(list<IntVar>{xs[3 * k + j] | j in (1 .. 3)}) == 1),
            post(p,sumVars(list<IntVar>{xs[k + j] | j in list(1,4,7)}) == 1)),
        post(p,total == scalar(costs,xs)), minimize(p,total,false))]

// Patterns for a 10-unit roll: 6+4, 4+4, or a single piece.
[cuttingProblem() : IntVar
 -> let p := makeProblem("cutting",10),
        mixed := makeIntVar(p,0,3), pairs := makeIntVar(p,0,2),
        six := makeIntVar(p,0,3), four := makeIntVar(p,0,4),
        rolls := makeIntVar(p,0,7) in
       (post(p,mixed + six == 3),
        post(p,mixed + 2 * pairs + four == 4),
        post(p,rolls == mixed + pairs + six + four),
        rolls)]

[cuttingModel() : integer
 -> let rolls := cuttingProblem() in minimize(getProblem(rolls),rolls,false)]

[logicModel(defaultSearch:boolean) : tuple
 -> let p := makeProblem("logic",10),
        x := makeIntVar(p,0,1), y := makeIntVar(p,0,1) in
       (post(p,implies(x == 1,y == 1)),
        if defaultSearch enumerateModel(p)
        else let ok := solve(p,list<AbstractBranching>(makeAssignVarBranching()),true) in
                 tuple(ok,getNbSol(p.globalSearchSolver)))]

[logicPair(a:integer,b:integer) : tuple
 -> let p := makeProblem("truth",10),
        x := makeIntVar(p,0,1), y := makeIntVar(p,0,1) in
       (post(p,implies(x == 1,y == 1)),
        setVal(x,a), setVal(y,b), enumerateModel(p))]

[setModel() : tuple
 -> let p := makeProblem("set",10), size := makeIntVar(p,1,3),
        s := makeSetVar(p,1,3,size) in
       (setIn(s,1), setOut(s,2), propagate(p),
        let upper := getSup(size) in
           (setVal(size,2), propagate(p),
            tuple(upper,isInstantiated(s),isInDomainKernel(s,1),
                  isInDomainEnveloppe(s,2),isInDomainKernel(s,3))))]

[restoreModel() : tuple
 -> let p := makeProblem("restore",10),
        x := makeIntVar(p,1,3), y := makeIntVar(p,1,3) in
       (post(p,x !== y), propagate(p), pushWorld(p),
        setVal(x,2), propagate(p),
        let removed := not(y canBeInstantiatedTo 2) in
           (popWorld(p),
            tuple(removed,getDomainSize(x),y canBeInstantiatedTo 2,enumerateModel(p))))]

[isolationModel() : tuple
 -> let p := makeProblem("first",10), x := makeIntVar(p,1,5),
        q := makeProblem("second",10), y := makeIntVar(q,1,5) in
       (setActiveProblem(p), post(p,x <= 2),
        setActiveProblem(q), post(q,y >= 3),
        setActiveProblem(p), propagate(p),
        let untouched := getInf(y), firstCount := enumerateModel(p) in
           (setActiveProblem(q), propagate(q),
            tuple(untouched,firstCount,enumerateModel(q))))]

// Measurement is optional, per problem and independent of the search worlds.
[statsLifecycle() : tuple
 -> let p := makeProblem("stats",10), x := makeIntVar(p,1,6),
        q := makeProblem("other",10), y := makeIntVar(q,1,3),
        off := unknown?(propagationStats,p.propagationEngine),
        a := startPropagationStats(p), b := startPropagationStats(q) in
       (remVal(x,3), propagate(p),
        setMin(x,2), propagate(p),
        pushWorld(p), setVal(x,4), propagate(p), popWorld(p),
        stopPropagationStats(p), setVal(x,5), propagate(p),
        setVal(y,1), propagate(q),
        let fresh := startPropagationStats(p) in
           tuple(off,a.removalEvents,a.boundEvents,a.instantiationEvents,
                 b.instantiationEvents,b.boundEvents,fresh.instantiationEvents))]

[statsFailure() : tuple
 -> let p := makeProblem("failure",10), x := makeIntVar(p,1,2),
        s := startPropagationStats(p) in
       (post(p,x == 1), propagate(p),
        try setVal(x,2) catch contradiction nil,
        tuple(s.constraintEvents,s.instantiationEvents,s.contradictions))]

// Observe initial propagation before search can mask a missing constraint wake-up.
[initialQueueModel() : tuple
 -> let p := makeProblem("initial-queue",10),
        x := makeIntVar(p,1,3), y := makeIntVar(p,1,3),
        pe := (p.propagationEngine as ChocEngine),
        stats := startPropagationStats(p) in
       (post(p,x == 1), post(p,y == 2),
        let pending := pe.nbPendingInitConstAwakeEvent in
           (propagate(p),
            tuple(pending,stats.constraintEvents,pe.nbPendingInitConstAwakeEvent,
                  isInstantiatedTo(x,1),isInstantiatedTo(y,2))))]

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

[queensModel(n:integer) : tuple
 -> let p := makeProblem("queens",n + 2),
        q := list<IntVar>{makeIntVar(p,1,n) | i in (1 .. n)} in
       (post(p,allDifferent(q)),
        for i in (1 .. n - 1)
           for j in (i + 1 .. n)
              (post(p,q[i] !== q[j] + (j - i)),
               post(p,q[j] !== q[i] + (j - i))),
        enumerateModel(p))]

[knapsackModel() : integer
 -> let p := makeProblem("knapsack",10),
        a := makeIntVar(p,0,1), b := makeIntVar(p,0,1),
        c := makeIntVar(p,0,1), profit := makeIntVar(p,0,15) in
       (post(p,2 * a + 3 * b + 4 * c <= 5),
        post(p,profit == 4 * a + 5 * b + 6 * c),
        maximize(p,profit,false))]

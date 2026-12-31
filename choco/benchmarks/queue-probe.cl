// Run on either the baseline or the instrumented build, inside module choco.
[queueProbe() : tuple
 -> let p := makeProblem("initial-propagation",10),
        x := makeIntVar(p,1,3), y := makeIntVar(p,1,3) in
       (post(p,x == 1), post(p,y == 2),
        let pending := (p.propagationEngine as ChocEngine).nbPendingInitConstAwakeEvent in
           (propagate(p),
            tuple(length(p.constraints),pending,getDomainSize(x),getDomainSize(y),
                  solve(p,true),getNbSol(p.globalSearchSolver))))]

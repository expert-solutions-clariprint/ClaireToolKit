// The same problem factories drive regression tests and benchmarks.
// n = 0 selects the magic square, -1 selects cutting stock.
[benchmarkSearch(n:integer,measure:boolean) : void
 -> let obj := (if (n = -1) cuttingProblem() else unknown),
        p := (if (n = -1) getProblem(obj as IntVar)
              else if (n = 0) magicProblem() else queensProblem(n)),
        stats := (if measure startPropagationStats(p) else PropagationStats()),
        result := (if (n = -1) minimize(p,obj as IntVar,false)
                   else (solve(p,true), getNbSol(p.globalSearchSolver))),
        a := p.globalSearchSolver in
       (if measure stopPropagationStats(p),
        printf("~S,~S",result,getNbSol(a)),
        for lim in a.limits
            (case lim
               (NodeLimit printf(",nodes=~S",lim.totNb),
                BacktrackLimit printf(",backs=~S",lim.totNb),
                TimeLimit printf(",ms=~S",lim.totNb))),
        printf(",~S,~S,~S,~S,~S\n",stats.boundEvents,stats.removalEvents,
               stats.instantiationEvents,stats.constraintEvents,stats.contradictions))]

// Count stored assignments in lexicographic order, independent of visit order.
[logicHistogram(kind:string,defaultSearch:boolean) : tuple
 -> let p := makeProblem(kind,10),
        x := makeIntVar(p,"x",0,1), y := makeIntVar(p,"y",0,1) in
       (if (kind = "implication") post(p,implies(x == 1,y == 1))
        else if (kind = "reverse") post(p,implies(y == 1,x == 1))
        else if (kind = "inclusive") post(p,(x == 1) or (y == 1))
        else if (kind = "both") post(p,(x == 1) and (y == 1))
        else if (kind = "equivalence") post(p,(x == 1) ifOnlyIf (y == 1))
        else if (kind = "exclusive")
           (post(p,(x == 1) or (y == 1)), post(p,x !== y))
        else if (kind = "contradiction") post(p,(x == 1) and (x == 0))
        else if (kind = "tautology") post(p,(x == 1) or (x == 0))
        else if (kind = "repeated") post(p,(x == 1) or (x == 1))
        else if (kind = "mutual")
           (post(p,implies(x == 1,y == 1)), post(p,implies(y == 1,x == 1)))
        else if (kind = "nested")
           post(p,((x == 1) and (y == 1)) or (x == 0))
        else if (kind = "chain")
           let z := makeIntVar(p,"z",0,1) in
              (post(p,implies(x == 1,y == 1)), post(p,implies(y == 1,z == 1)))
        else if (kind = "independent")
           let z := makeIntVar(p,"z",0,1), w := makeIntVar(p,"w",0,1) in
              (post(p,(x == 1) or (y == 1)), post(p,(z == 1) or (w == 1)))
        else error("Unknown logic case ~S",kind),
        let branches := (if defaultSearch makeDefaultBranchingList(p)
                         else list<AbstractBranching>(makeAssignVarBranching())),
            algo := makeGlobalSearchSolver(true,branches),
            n := length(p.vars),
            counts := make_list((if (n = 4) 16 else if (n = 3) 8 else 4),integer,0) in
          (attach(algo,p), setMaxSolutionStorage(algo,32), run(algo),
           for sol in algo.solutions
              let index := 0 in
                 (for i in (1 .. n)
                     (if not(sol.lval[i] % {0,1}) error("Non-binary solution"),
                      index := 2 * index + sol.lval[i]),
                  counts[index + 1] :+ 1),
           tuple(getFeasibility(algo),getNbSol(algo),counts)))]

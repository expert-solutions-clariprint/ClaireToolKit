// Exercise both overloads without replacing the integer by an IntVar in the test.
[occurrenceRule(xs:list[IntVar],op:string,bound:(integer U IntVar)) : Occurrence
 -> let term := occur(1,xs) in
       (if (op = "==") (term == bound)
        else if (op = ">=") (term >= bound)
        else if (op = "<=") (term <= bound)
        else error("Unknown occurrence relation ~S",op))]

// Do not post the constraint here. Even invalid assignments must reach both predicates.
[occurrenceCheck(op:string,variableBound:boolean,ones:integer) : tuple
 -> let p := makeProblem("occurrence-check",10),
        xs := list<IntVar>{makeIntVar(p,0,1) | i in (1 .. 2)},
        bound := (if variableBound makeIntVar(p,0,2) else 1),
        c := occurrenceRule(xs,op,bound) in
       (for i in (1 .. 2) setVal(xs[i],(if (i <= ones) 1 else 0)),
        case bound (IntVar setVal(bound,1)),
        propagate(p),
        tuple(askIfEntailed(c),testIfSatisfied(c)))]

// Test propagation and enumeration independently of the direct predicate checks.
[occurrenceSearch(op:string,variableBound:boolean) : tuple
 -> let p := makeProblem("occurrence-search",10),
        xs := list<IntVar>{makeIntVar(p,0,1) | i in (1 .. 2)},
        bound := (if variableBound makeIntVar(p,0,2) else 1) in
       (post(p,occurrenceRule(xs,op,bound)), enumerateModel(p))]

// Exercise the local-search conflict counter without calling testIfSatisfied directly.
[occurrenceConflicts() : tuple
 -> let p := makeProblem("occurrence-conflicts",10),
        x := makeIntVar(p,1,1),
        c := (occur(1,list<IntVar>(x)) == 1) in
       (post(p,c), propagate(p),
        eraseAssignment(p.invariantEngine),
        tuple(askIfEntailed(c),p.invariantEngine.nbViolatedConstraints))]

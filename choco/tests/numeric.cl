// Use intervals for large ranges. Never enumerate their solutions.
[numericWidth(lo:integer,hi:integer) : tuple
 -> let p := makeProblem("width",10), x := makeBoundIntVar(p,lo,hi),
        width := getDomainSize(x), selected := (getSmallestDomainUnassignedVar(p) = x),
        ok := solve(p,false) in
       tuple(width,selected,ok,isInstantiated(x))]

// A small enumerated domain translated close to either endpoint.
[numericEdge(lo:integer) : tuple
 -> let p := makeProblem("edge",10), x := makeIntVar(p,lo,lo + 2) in
       (remVal(x,lo + 1), propagate(p),
        tuple(getInf(x),getSup(x),getDomainSize(x),solve(p,true),
              getNbSol(p.globalSearchSolver)))]

[numericSet(n:integer) : tuple
 -> let p := makeProblem("bits",10), s := makeSetVar(p,1,n) in
       (pushWorld(p), setIn(s,n), setOut(s,n - 1), propagate(p),
        let ok := (isInDomainKernel(s,n) & not(isInDomainEnveloppe(s,n - 1)) &
                   getDomainEnveloppeSup(s) = n & length(getDomainEnveloppe(s)) = n - 1) in
           (popWorld(p), tuple(ok,getDomainKernelSize(s),length(getDomainEnveloppe(s)))))]

// Each product exceeds signed 32-bit range. The difference stays small.
[numericLinear(base:integer) : tuple
 -> let p := makeProblem("linear",10),
        x := makeBoundIntVar(p,base,base + 2),
        y := makeBoundIntVar(p,base,base + 2) in
       (post(p,50000 * x - 50000 * y >= 1), propagate(p),
        tuple(getInf(x) - base,getSup(y) - base,solve(p,true),
              getNbSol(p.globalSearchSolver)))]

[numericDivision(a:integer,b:integer) : tuple
 -> tuple(a div- b,a div+ b)]

[numericProduct(x:integer) : tuple
 -> let v := makeConstantIntVar(x * x) in
       tuple(isInstantiated(v),getValue(v),getValue(v) / x)]

[numericExtrema(x:integer) : tuple
 -> tuple(min(list<integer>(x,x + 1)),max(list<integer>(-(x),-(x) - 1)))]

[numericConstant(x:integer) : tuple
 -> let v := makeConstantIntVar(x) in tuple(getInf(v),getSup(v),isInstantiated(v))]

// Exercise both collection overloads beyond 32 bits without allocating a wide domain.
[numericSetExtrema(x:integer) : tuple
 -> let hi := set<integer>(x + 2,x,x + 1), lo := set<integer>(-(x),-(x) - 2) in
       tuple(min(hi),max(hi),min(lo),max(lo))]

[numericEmptyExtrema() : tuple
 -> tuple(min(list<integer>()),max(list<integer>()),min(set<integer>()),max(set<integer>()))]

// An unassigned variable must differ from every integer, including -100000000.
[numericAssignment(a:integer) : tuple
 -> let p := makeProblem("assignment",10), x := makeBoundIntVar(p,a,a + 2),
        free := not(isInstantiated(x) | isInstantiatedTo(x,a)) in
       (pushWorld(p), setVal(x,a), propagate(p),
        let fixed := (isInstantiated(x) & isInstantiatedTo(x,a) & getValue(x) = a) in
           (popWorld(p), tuple(free,fixed,isInstantiated(x),isInstantiatedTo(x,a),getDomainSize(x))))]

[numericLocalAssignment(a:integer) : tuple
 -> let p := makeProblem("local",10), x := makeBoundIntVar(p,a,a + 2) in
       (eraseAssignment(p.invariantEngine), assignVal(x,a),
        let fixed := isInstantiatedTo(x,a) in
           (changeVal(x,a + 1), changeVal(x,a), unassignVal(x),
            let free := not(isInstantiated(x) | isInstantiatedTo(x,a)) in
               (assignVal(x,a), eraseAssignment(p.invariantEngine),
                tuple(fixed,free,isInstantiated(x),isInstantiatedTo(x,a)))))]

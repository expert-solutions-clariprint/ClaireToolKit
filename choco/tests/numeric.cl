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

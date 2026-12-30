#!/bin/sh
set -eu
suite=regression
if [ "${1:-}" = --numeric ]; then
    suite=numeric
    shift
fi
if [ "$#" -eq 0 ]; then
    loader=-f
    module=init.cl
elif [ "$#" -eq 2 ] && [ "$1" = --native ] && [ -f "$2" ]; then
    loader=-dynload
    case "$2" in
        /*) module=$2 ;;
        *) module=$PWD/$2 ;;
    esac
    printf 'Bibliothèque native %s\n' "$module"
else
    printf 'Usage  %s [--numeric] [--native chemin/vers/choco.so]\n' "$0" >&2
    exit 2
fi
cd "$(dirname "$0")/.."
passed=0
failed=0
run_model() {
    expression=$1
    if [ "$suite" = numeric ]; then
        set -- -f tests/numeric.cl
    else
        set -- -f tests/regression.cl -f tests/logic.cl -f tests/occurrence.cl
    fi
    claire -qonerror "$loader" "$module" -eval 'begin(choco)' "$@" -print "($expression)" -q
}

check_model() {
    # A fresh interpreter isolates the active problem and CLAIRE worlds.
    status=0
    actual=$(run_model "$1") || status=$?
    if [ "$status" -eq 0 ] && [ "$actual" = "$2" ]; then
        printf 'OK  %s = %s\n' "$1" "$actual"
        passed=$((passed + 1))
    else
        printf 'ÉCHEC  %s  attendu %s, obtenu %s\n' "$1" "$2" "$actual" >&2
        failed=$((failed + 1))
    fi
}

if [ "$suite" = numeric ]; then
    . ./tests/numeric.sh
else
check_model 'distinctModel(3)' 'tuple(true, 6)'
check_model 'distinctModel(2)' 'tuple(false, 0)'
check_model 'minimumModel(false)' 5
check_model 'minimumModel(true)' 5
check_model 'boundModel()' 'tuple(5, 10)'
check_model 'sparseModel()' 'tuple(1, 8, 2, tuple(true, 2))'
check_model 'queensModel(3)' 'tuple(false, 0)'
check_model 'queensModel(4)' 'tuple(true, 2)'
check_model 'queensModel(8)' 'tuple(true, 92)'
check_model 'knapsackModel()' 9

check_model "sudokuModel()" "(1, 2, 3, 4, 3, 4, 1, 2, 2, 1, 4, 3, 4, 3, 2, 1)"
check_model "magicModel()" "tuple(true, 8)"
check_model "cycleModel(2)" "tuple(false, 0)"
check_model "cycleModel(3)" "tuple(true, 30)"
check_model "assignmentModel()" 5
check_model "cuttingModel()" 4
check_model "logicPair(0,0)" "tuple(true, 1)"
check_model "logicPair(0,1)" "tuple(true, 1)"
check_model "logicPair(1,0)" "tuple(false, 0)"
check_model "logicPair(1,1)" "tuple(true, 1)"
check_model "logicModel(false)" "tuple(true, 3)"
check_model "logicModel(true)" "tuple(true, 3)"
check_model "setModel()" "tuple(2, true, true, false, true)"
check_model "restoreModel()" "tuple(true, 3, true, tuple(true, 6))"
check_model "isolationModel()" "tuple(1, tuple(true, 2), tuple(true, 3))"

# Reference histograms list the multiplicities for 00, 01, 10, 11, etc.
check_logic() {
    check_model "logicHistogram(\"$1\",false)" "$2"
    check_model "logicHistogram(\"$1\",true)" "$2"
}

check_logic implication 'tuple(true, 3, list<integer>(1, 1, 0, 1))'
check_logic reverse 'tuple(true, 3, list<integer>(1, 0, 1, 1))'
check_logic inclusive 'tuple(true, 3, list<integer>(0, 1, 1, 1))'
check_logic both 'tuple(true, 1, list<integer>(0, 0, 0, 1))'
check_logic equivalence 'tuple(true, 2, list<integer>(1, 0, 0, 1))'
check_logic exclusive 'tuple(true, 2, list<integer>(0, 1, 1, 0))'
check_logic contradiction 'tuple(false, 0, list<integer>(0, 0, 0, 0))'
check_logic tautology 'tuple(true, 4, list<integer>(1, 1, 1, 1))'
check_logic repeated 'tuple(true, 2, list<integer>(0, 0, 1, 1))'
check_logic mutual 'tuple(true, 2, list<integer>(1, 0, 0, 1))'
check_logic nested 'tuple(true, 3, list<integer>(1, 1, 0, 1))'
check_logic chain 'tuple(true, 4, list<integer>(1, 1, 0, 1, 0, 0, 0, 1))'
check_logic independent 'tuple(true, 9, list<integer>(0, 0, 0, 0, 0, 1, 1, 1, 0, 1, 1, 1, 0, 1, 1, 1))'

# Columns are the expected truth values for zero, one and two occurrences.
check_occurrence() {
    for variable in false true; do
        check_model "occurrenceCheck(\"$1\",$variable,0)" "tuple($2, $2)"
        check_model "occurrenceCheck(\"$1\",$variable,1)" "tuple($3, $3)"
        check_model "occurrenceCheck(\"$1\",$variable,2)" "tuple($4, $4)"
    done
    check_model "occurrenceSearch(\"$1\",false)" "tuple(true, $5)"
    check_model "occurrenceSearch(\"$1\",true)" "tuple(true, $6)"
}

check_occurrence '==' false true false 2 4
check_occurrence '>=' false true true 3 8
check_occurrence '<=' true true false 3 8
check_model "occurrenceConflicts()" "tuple(true, 0)"
check_model "statsLifecycle()" "tuple(true, 1, 1, 1, 1, 0, 0)"
check_model "statsFailure()" "tuple(1, 1, 1)"
check_model "initialQueueModel()" "tuple(2, 2, 0, true, true)"
fi
printf 'Réussites %d | Échecs %d\n' "$passed" "$failed"
test "$failed" -eq 0

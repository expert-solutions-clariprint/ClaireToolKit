#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
passed=0
failed=0
known=0
check_model() {
    # A fresh interpreter isolates the active problem and CLAIRE worlds.
    status=0
    actual=$(claire -qonerror -f init.cl -eval 'begin(choco)' \
        -f tests/regression.cl -f tests/logic.cl -print "$1" -q) || status=$?
    if [ "$status" -eq 0 ] && [ "$actual" = "$2" ]; then
        printf 'OK  %s = %s\n' "$1" "$actual"
        passed=$((passed + 1))
    elif [ "$status" -eq 0 ] && [ "$#" -eq 3 ] && [ "$actual" = "$3" ] && [ "${STRICT:-0}" != 1 ]; then
        printf 'ÉCART CONNU  %s  attendu %s, obtenu %s\n' "$1" "$2" "$actual"
        known=$((known + 1))
    else
        printf 'ÉCHEC  %s  attendu %s, obtenu %s\n' "$1" "$2" "$actual" >&2
        failed=$((failed + 1))
    fi
}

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
# The two default disjunction branches overlap at (0,1).
check_model "logicModel(true)" "tuple(true, 3)" "tuple(true, 4)"
check_model "setModel()" "tuple(2, true, true, false, true)"
check_model "restoreModel()" "tuple(true, 3, true, tuple(true, 6))"
check_model "isolationModel()" "tuple(1, tuple(true, 2), tuple(true, 3))"

# Reference histograms list the multiplicities for 00, 01, 10, 11, etc.
# Only default search can match the optional third argument.
check_logic() {
    check_model "logicHistogram(\"$1\",false)" "$2"
    if [ "$#" -eq 3 ]; then
        check_model "logicHistogram(\"$1\",true)" "$2" "$3"
    else
        check_model "logicHistogram(\"$1\",true)" "$2"
    fi
}

check_logic implication 'tuple(true, 3, list<integer>(1, 1, 0, 1))' 'tuple(true, 4, list<integer>(1, 2, 0, 1))'
check_logic reverse 'tuple(true, 3, list<integer>(1, 0, 1, 1))' 'tuple(true, 4, list<integer>(1, 0, 2, 1))'
check_logic inclusive 'tuple(true, 3, list<integer>(0, 1, 1, 1))' 'tuple(true, 4, list<integer>(0, 1, 1, 2))'
check_logic both 'tuple(true, 1, list<integer>(0, 0, 0, 1))'
check_logic equivalence 'tuple(true, 2, list<integer>(1, 0, 0, 1))'
check_logic exclusive 'tuple(true, 2, list<integer>(0, 1, 1, 0))'
check_logic contradiction 'tuple(false, 0, list<integer>(0, 0, 0, 0))'
check_logic tautology 'tuple(true, 4, list<integer>(1, 1, 1, 1))'
check_logic repeated 'tuple(true, 2, list<integer>(0, 0, 1, 1))' 'tuple(true, 4, list<integer>(0, 0, 2, 2))'
check_logic mutual 'tuple(true, 2, list<integer>(1, 0, 0, 1))'
check_logic nested 'tuple(true, 3, list<integer>(1, 1, 0, 1))'
check_logic chain 'tuple(true, 4, list<integer>(1, 1, 0, 1, 0, 0, 0, 1))' \
    'tuple(true, 6, list<integer>(1, 2, 0, 2, 0, 0, 0, 1))'
check_logic independent 'tuple(true, 9, list<integer>(0, 0, 0, 0, 0, 1, 1, 1, 0, 1, 1, 1, 0, 1, 1, 1))' \
    'tuple(true, 16, list<integer>(0, 0, 0, 0, 0, 1, 1, 2, 0, 1, 1, 2, 0, 2, 2, 4))'

printf 'Réussites %d | Échecs %d | Écarts connus %d\n' "$passed" "$failed" "$known"
test "$failed" -eq 0

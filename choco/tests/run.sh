#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
passed=0
failed=0
check_model() {
    # A fresh interpreter isolates the active problem and CLAIRE worlds.
    if actual=$(claire -qonerror -f init.cl -eval 'begin(choco)' \
        -f tests/regression.cl -print "$1" -q) && [ "$actual" = "$2" ]; then
        printf 'OK  %s = %s\n' "$1" "$actual"
        passed=$((passed + 1))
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

printf 'Réussites %d | Échecs %d\n' "$passed" "$failed"
test "$failed" -eq 0

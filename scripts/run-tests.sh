#!/usr/bin/env bash
# Runner de tests ClaireToolKit.
#
# Usage:
#   scripts/run-tests.sh                 # tous les modules avec tests unitaires
#   scripts/run-tests.sh Json Md5        # modules ciblés
#   RUN_INTEGRATION=1 scripts/run-tests.sh
#                                        # inclut Redis (port 16379) et PostgreSQL (port 55433)
#
# Variables utiles:
#   CLAIRE              commande Claire (défaut: claire)
#   CLAIRE_LIBS         racine des modules locaux (défaut: racine du dépôt)
#   BUILD_ARGS          options de compilation (défaut: -s 7 7)
#   SKIP_BUILD=1        ne pas recompiler (utilise les exécutables déjà présents)
#   TEST_TIMEOUT        timeout par fichier de test en secondes (défaut: 120)
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CLAIRE="${CLAIRE:-claire}"
CLAIRE_LIBS="${CLAIRE_LIBS:-$ROOT}"
BUILD_ARGS="${BUILD_ARGS:--s 7 7}"
TEST_TIMEOUT="${TEST_TIMEOUT:-120}"
RUN_INTEGRATION="${RUN_INTEGRATION:-0}"
SKIP_BUILD="${SKIP_BUILD:-0}"

export CLAIRE_LIBS

DEFAULT_MODULES=(
	Casper Db Dns Dom Dotenv Gantt Gd Harbor Http Iconv Json LibLocale Mail Md5
	Mysql Openssl Pdf Postgresql Redis Sax Sys Wcl Xmlo Zlib
)
INTEGRATION_MODULES=(Postgresql Redis)

if [ "$#" -gt 0 ]; then
	MODULES=("$@")
else
	MODULES=("${DEFAULT_MODULES[@]}")
fi

is_integration() {
	local m="$1"
	for im in "${INTEGRATION_MODULES[@]}"; do
		[ "$m" = "$im" ] && return 0
	done
	return 1
}

find_platform_dir() {
	local mod="$1"
	local dirs=()
	shopt -s nullglob
	for d in "$mod"/*; do
		[ -d "$d" ] || continue
		case "$(basename "$d")" in
			Darwin-*|Linux-*) dirs+=("$d") ;;
		esac
	done
	shopt -u nullglob
	if [ "${#dirs[@]}" -eq 0 ]; then
		return
	fi
	# Le répertoire de la plateforme courante est celui qui vient d'être compilé.
	ls -td "${dirs[@]}" 2>/dev/null | head -n 1
}

PASS_MODULES=()
FAIL_MODULES=()
SKIP_MODULES=()

echo "== ClaireToolKit test runner =="
echo "racine: $ROOT"
echo "claire: $(command -v "$CLAIRE" 2>/dev/null || echo 'introuvable')"
echo

for mod in "${MODULES[@]}"; do
	if is_integration "$mod" && [ "$RUN_INTEGRATION" != "1" ]; then
		echo "-- SKIP $mod (test d'intégration ; relancer avec RUN_INTEGRATION=1)"
		SKIP_MODULES+=("$mod")
		continue
	fi
	if [ ! -d "$ROOT/$mod" ]; then
		echo "-- FAIL $mod (module introuvable)"
		FAIL_MODULES+=("$mod")
		continue
	fi
	if [ ! -f "$ROOT/$mod/init.cl" ]; then
		echo "-- FAIL $mod (init.cl absent)"
		FAIL_MODULES+=("$mod")
		continue
	fi

	cd "$ROOT/$mod" || {
		echo "-- FAIL $mod (cd impossible)"
		FAIL_MODULES+=("$mod")
		continue
	}

	shopt -s nullglob
	test_files=(tests/*.cl)
	shopt -u nullglob
	if [ "${#test_files[@]}" -eq 0 ]; then
		echo "-- FAIL $mod (aucun test dans tests/)"
		FAIL_MODULES+=("$mod")
		continue
	fi

	script_mode=0
	if grep -q '(load("init.cl"))' tests/test.cl 2>/dev/null; then
		script_mode=1
	fi

	module_ok=1
	if [ "$script_mode" = "1" ]; then
		if [ "$SKIP_BUILD" != "1" ]; then
			# Les tests en mode script chargent init.cl eux-mêmes.
			:
		fi
		for tf in "${test_files[@]}"; do
			log="$(mktemp "${TMPDIR:-/tmp}/claire-test-${mod}.XXXXXX")"
			if command -v timeout >/dev/null 2>&1; then
				timeout "$TEST_TIMEOUT" "$CLAIRE" -os 3 -f "$tf" >"$log" 2>&1
			else
				"$CLAIRE" -os 3 -f "$tf" >"$log" 2>&1
			fi
			rc=$?
			if [ "$rc" -ne 0 ] || grep -q '^FAIL' "$log"; then
				echo "-- FAIL $mod ($tf, rc=$rc)"
				grep '^FAIL' "$log" | sed 's/^/   /'
				tail -n 25 "$log" | sed 's/^/   /'
				module_ok=0
			else
				summary="$(grep -E '[0-9]+ passed, [0-9]+ failed' "$log" | tail -n 1)"
				echo "-- ok $mod ($tf${summary:+ : $summary})"
			fi
			rm -f "$log"
		done
	else
		if [ "$SKIP_BUILD" != "1" ]; then
			log="$(mktemp "${TMPDIR:-/tmp}/claire-build-${mod}.XXXXXX")"
			"$CLAIRE" $BUILD_ARGS -os 3 -cm >"$log" 2>&1
			rc=$?
			if [ "$rc" -ne 0 ]; then
				echo "-- FAIL $mod (build, rc=$rc)"
				tail -n 25 "$log" | sed 's/^/   /'
				rm -f "$log"
				FAIL_MODULES+=("$mod")
				continue
			fi
			rm -f "$log"
		fi
		plat="$(find_platform_dir ".")"
		plat="${plat#./}"
		if [ -z "$plat" ] || [ ! -x "$ROOT/$mod/$plat/$mod" ]; then
			echo "-- FAIL $mod (exécutable introuvable dans ${plat:-plateforme inconnue})"
			module_ok=0
		else
			exe="./$plat/$mod"
			for tf in "${test_files[@]}"; do
				log="$(mktemp "${TMPDIR:-/tmp}/claire-test-${mod}.XXXXXX")"
				if command -v timeout >/dev/null 2>&1; then
					timeout "$TEST_TIMEOUT" "$exe" -f "$tf" -q >"$log" 2>&1
				else
					"$exe" -f "$tf" -q >"$log" 2>&1
				fi
				rc=$?
				if [ "$rc" -ne 0 ] || grep -q '^FAIL' "$log"; then
					echo "-- FAIL $mod ($tf, rc=$rc)"
					grep '^FAIL' "$log" | sed 's/^/   /'
					tail -n 25 "$log" | sed 's/^/   /'
					module_ok=0
				else
					summary="$(grep -E '[0-9]+ passed, [0-9]+ failed' "$log" | tail -n 1)"
					echo "-- ok $mod ($tf${summary:+ : $summary})"
				fi
				rm -f "$log"
			done
		fi
	fi

	if [ "$module_ok" = "1" ]; then
		PASS_MODULES+=("$mod")
	else
		FAIL_MODULES+=("$mod")
	fi
done

echo
echo "== Résumé =="
echo "réussis : ${#PASS_MODULES[@]} (${PASS_MODULES[*]:-})"
echo "ignorés : ${#SKIP_MODULES[@]} (${SKIP_MODULES[*]:-})"
echo "échecs  : ${#FAIL_MODULES[@]} (${FAIL_MODULES[*]:-})"
[ "${#FAIL_MODULES[@]}" -eq 0 ]

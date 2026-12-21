# Gantt

Génération de diagrammes de Gantt PNG via `Gd`.

## Dépendances

- `Gd` (et `libgd`).

## API principale

- `Gantt/gGraph(width, height, ...)` : graphe et options de rendu.
- `Gantt/gTask(graph, title, time_start, time_duration, needs, ...)` : tâche et
  dépendances (`needs`).
- `Gantt/gRule(...)` : règles/graduations de l'axe temporel.
- `Gantt/draw(g:gGraph) : Gd/xlImage` : calcule les positions (détecte les cycles)
  et renvoie l'image ; `Gd/imagePngFile` pour l'export PNG.

## Exemple

```claire
(let g := Gantt/gGraph(width = 240, height = 100) in
  let t1 := Gantt/gTask(graph = g, title = "A", time_start = 0.0, time_duration = 4.0),
      t2 := Gantt/gTask(graph = g, title = "B", time_duration = 2.0, needs = list(t1)) in
  (let im := Gantt/draw(g) in
     Gd/imagePngFile(im, "/tmp/gantt.png")))
```

## Build et tests

```sh
./scripts/run-tests.sh Gantt
```

La suite couvre 6 checks : rendu, dimensions, dépendances, tâches positionnées,
graphe vide et cycles.

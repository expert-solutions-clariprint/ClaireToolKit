# Gantt

PNG Gantt chart generation via `Gd`.

## Requirements

- `Gd` (and `libgd`).

## API

- `Gantt/gGraph(width, height, ...)`: graph and rendering options.
- `Gantt/gTask(graph, title, time_start, time_duration, needs, ...)`: task and
  dependencies (`needs`).
- `Gantt/gRule(...)`: time-axis rules and tick marks.
- `Gantt/draw(g:gGraph) : Gd/xlImage`: computes positions (detects cycles) and
  returns the image; `Gd/imagePngFile` for PNG export.

## Examples

```claire
(let g := Gantt/gGraph(width = 240, height = 100) in
  let t1 := Gantt/gTask(graph = g, title = "A", time_start = 0.0, time_duration = 4.0),
      t2 := Gantt/gTask(graph = g, title = "B", time_duration = 2.0, needs = list(t1)) in
  (let im := Gantt/draw(g) in
     Gd/imagePngFile(im, "/tmp/gantt.png")))
```

## Build and Tests

```sh
./scripts/run-tests.sh Gantt
```

The test suite covers 6 checks: rendering, dimensions, dependencies, positioned
tasks, empty graphs, and cycles.

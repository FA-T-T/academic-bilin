# Fletcher (`@preview/fletcher:0.5.8`)

Use for commutative diagrams and node-and-arrow flows.

```typst
#import "@preview/fletcher:0.5.8" as fletcher: diagram, edge
#diagram(cell-size: 12mm, $
  A edge("r", "->") & B
$)
```

- Import only needed symbols (`diagram`, `node`, `edge`).
- Pins CeTZ `0.3.4` internally; do not mix its objects with a direct `cetz:0.5.2` import.
- Docs: [Fletcher v0.5.8](https://github.com/Jollywatt/typst-fletcher/blob/v0.5.8/README.md).

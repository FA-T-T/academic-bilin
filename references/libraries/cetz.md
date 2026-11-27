# CeTZ (`@preview/cetz:0.5.2`)

Use for programmatic vector diagrams when source figures are unavailable.

```typst
#import "@preview/cetz:0.5.2" as cetz
#cetz.canvas({
  import cetz.draw: *
  line((0, 0), (2, 1))
  circle((0, 0), radius: 0.08)
  content((2, 1), [Endpoint], anchor: "south")
})
```

- Keep `import cetz.draw: *` inside `cetz.canvas({ ... })` so `line`/`circle` stay scoped locally.
- Docs: [CeTZ v0.5.2](https://github.com/cetz-package/cetz/blob/v0.5.2/README.md).

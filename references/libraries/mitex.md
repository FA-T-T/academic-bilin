# MiTeX 0.2.7

Use to migrate existing LaTeX fragments. Write new equations in native Typst when practical.

```typst
#import "@preview/mitex:0.2.7" as latex
Inline #latex.mi("x^2 + y^2").
#latex.mitex(`\int_0^1 x^2 \, dx`)
```

`mi` handles inline math; `mitex` or `mimath` handles display math. Backtick raw content preserves single LaTeX backslashes without string escaping. `mitext` and LaTeX package support have limitations documented upstream.

Compare the converted formula with its source. A successful fragment conversion does not establish support for an entire LaTeX project or Equate's line numbering.

Sources: [Universe](https://typst.app/universe/package/mitex/), [versioned author documentation](https://github.com/mitex-rs/mitex/blob/0.2.7/README.md). License: Apache-2.0.

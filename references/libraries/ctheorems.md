# Ctheorems (`@preview/ctheorems:1.1.3`)

Use only when auto-numbered cross-referenced theorem counters are needed beyond `paired-env` / `paired-proof` in `bilingual-style.typ`.

```typst
#import "@preview/ctheorems:1.1.3" as ctheorems
#show: ctheorems.thmrules
#let ctheorem = ctheorems.thmbox("cthm", "Theorem")
#ctheorem[Every real square is nonnegative.] <thm:square>
See @thm:square.
```

- Use distinct helper names (`ctheorem`, `cproof`) so they do not shadow `bilingual-style.typ`.
- Docs: [Ctheorems v1.1.3](https://github.com/sahasatvik/typst-theorems/blob/v1.1.3/README.md).

# Optional Typst Packages (0.14.2)

Use native Typst features first; import packages explicitly with pinned versions only when needed.

| Need | Guide | Pinned version |
| --- | --- | --- |
| CJK bold for single-weight fonts (built into `bilingual-style.typ`) | [configuration.md](configuration.md) | `@preview/cuti:0.4.0` |
| Physical & Dirac notation | [physica.md](libraries/physica.md) | `@preview/physica:0.9.8` |
| Equation subnumbering / shared alignment | [equate.md](libraries/equate.md) | `@preview/equate:0.3.3` |
| Custom numbered theorem environments | [ctheorems.md](libraries/ctheorems.md) | `@preview/ctheorems:1.1.3` |
| Programmatic scientific diagrams | [cetz.md](libraries/cetz.md) | `@preview/cetz:0.5.2` |
| Commutative / node-arrow diagrams | [fletcher.md](libraries/fletcher.md) | `@preview/fletcher:0.5.8` |
| Direct LaTeX math fragments | [mitex.md](libraries/mitex.md) | `@preview/mitex:0.2.7` |

**Compatibility notes**:
- Use module aliases or selective imports to avoid shadowing `bilingual-style.typ` helpers.
- `fletcher:0.5.8` embeds `cetz:0.3.4`; do not mix its internal objects with a direct `cetz:0.5.2` import.
- `mitex` does not integrate with `equate`'s line-level subnumbering.

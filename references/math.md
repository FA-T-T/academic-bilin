# Native Typst Math Guide (0.14.2)

Prefer native Typst math over external packages.

## Common Scope Traps

| Intended meaning | Write | Avoid |
| --- | --- | --- |
| Subscripted function | `Phi_(ell)(M)` | `Phi_ell(M)` (absorbs `(M)` into subscript) |
| Product after subscript | `p_h (1 - p_h)` | `p_h(1-p_h)` (absorbs factor into subscript) |
| Transpose then product | `x^(T)(A x)` | `x^T(A x)` (extends superscript) |
| Derivative of base symbol | `Phi''_(R)(b)` | Primes after subscript attach to subscript |
| Compound fraction | `frac(abs(c_j), sum_k abs(c_k))` | `/` may bind too tightly |
| Expectation brackets | `chevron.l hat(P) chevron.r` | `angle.l` / `angle.r` (deprecated in 0.14) |
| Sample mean | `overline(r)` | `bar(r)` (not a mean accent) |
| Conditioning bar | `mid(|)` or `bar.v` | bare `mid` |
| Literal tilde in text | `\~61%` | `~61%` (non-breaking space in Typst) |

## Idioms

- Inline math: `$x^2$`; display math: `$ x^2 $` (spaces inside `$`).
- Separate products with spaces (`A x`); define multi-letter operators with `math.op("Var")`.
- Use `&` for alignment and a single `\` for line breaks; matrix columns use `,` and rows use `;`.

```typst
#let Var = math.op("Var")
$ Var(overline(r)) &= frac(1, n^2) sum_(s=1)^n Var(r_s) \
  &= frac(sigma^2, n) $
$ A = mat(1, 0; 0, 2), quad f(x) = cases(x^2 & x >= 0, 0 & x < 0) $
```

For Dirac bra-ket notation, either use `chevron.l` / `chevron.r` natively or import `@preview/physica:0.9.8` (see [libraries/physica.md](libraries/physica.md)).

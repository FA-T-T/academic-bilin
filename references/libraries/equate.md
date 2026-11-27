# Equate (`@preview/equate:0.3.3`)

Use for equation subnumbering (`(1a)`, `(1b)`) or shared alignment across equations; use native `#eq-num` for standard single-line displays.

```typst
#import "@preview/equate:0.3.3" as eqt
#set math.equation(numbering: "(1.1)")
#show: eqt.equate.with(sub-numbering: true)
$ a &= b #<eq:first> \
    &= c #<eq:second> $
See @eq:first and @eq:second.
```

- Place `#show: eqt.equate.with(...)` after `reader.with(...)`.
- Attach line labels with `#<label>` and break lines with a single `\`.
- `<equate:revoke>` cannot share an element with another label.
- Docs: [Equate v0.3.3](https://github.com/EpicEricEE/typst-equate/blob/v0.3.3/README.md).

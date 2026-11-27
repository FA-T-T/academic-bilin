// Shared visual primitives. The config is loaded by the calling document.
#let typography(config, body) = {
  let f = config.fonts
  let s = config.style
  set text(font: f.body + f.cjk, size: s.body_pt * 1pt, lang: config.document.lang)
  set par(leading: s.leading_em * 1em, spacing: s.spacing_em * 1em,
    first-line-indent: s.indent_em * 1em, justify: true)
  show heading: set text(font: f.heading, fill: rgb(s.accent))
  show raw: set text(font: f.mono, size: 0.85em)
  show math.equation: set text(font: f.math)
  show link: set text(fill: rgb(s.accent))
  set heading(numbering: s.heading_numbering)
  set math.equation(numbering: s.equation_numbering)
  body
}

// Figure-backed statements support native labels and @ references.
#let theorem(title: "定理", body) = figure(kind: "theorem", supplement: title, numbering: "1",
    block(width: 100%, inset: (y: 0.6em))[
      #context text(weight: "bold")[#title #counter(figure.where(kind: "theorem")).display()]
      #h(0.5em)#body
    ])
#let statement = theorem
#let proof(body) = block(inset: (y: 0.5em))[*证明* #body #h(1fr)$square$]
#let callout(title: "说明", accent: "1F497D", body) = block(
  width: 100%, inset: 10pt, radius: 3pt,
  fill: rgb(accent).lighten(94%), stroke: (left: 2pt + rgb(accent)),
)[*#title* #body]

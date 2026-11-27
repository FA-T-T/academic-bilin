#import "theme.typ": typography, theorem, proof, callout, statement

// All new projects use one entry point; legacy study.typ/lib.typ remain intact.
#let render(config, body) = {
  let d = config.document
  assert(d.kind in ("note", "book", "report", "journal", "slides"), message: "Unknown document kind")
  set document(title: d.title, author: d.authors)
  if d.backend != "builtin" {
    import "adapters.typ": external-document
    external-document(config, body)
  } else {
    let slide-mode = d.kind == "slides"
    set page(paper: config.page.paper, margin: config.page.margin_mm * 1mm,
      fill: rgb(config.style.background), numbering: "1")
    let slide-size = if slide-mode {
      (width: config.slides.width_mm * 1mm, height: config.slides.height_mm * 1mm)
    } else { (:) }
    set page(..slide-size)
    typography(config, {
      set text(size: if slide-mode { config.slides.body_pt * 1pt } else { config.style.body_pt * 1pt })
      set par(first-line-indent: if slide-mode { 0em } else { config.style.indent_em * 1em },
        justify: not slide-mode)
      set heading(numbering: if slide-mode { none } else { config.style.heading_numbering })
      align(center)[
        #v(1em)
        #text(size: 2em, weight: "bold", fill: rgb(config.style.accent))[#d.title]
        #if d.subtitle != "" { v(0.7em); text(d.subtitle) }
        #if d.authors.len() > 0 { v(0.7em); text(d.authors.join(" · ")) }
        #if d.date != "" { v(0.5em); text(d.date) }
        #v(1em)
      ]
      if d.abstract != "" { block(inset: (x: 1em))[#d.abstract] }
      if d.keywords.len() > 0 { block[*关键词 / Keywords:* #d.keywords.join(", ")] }
      if d.kind in ("book", "report", "slides") { pagebreak() }
      if d.toc { outline(); pagebreak() }
      show heading.where(level: 1): it => {
        if d.kind == "book" or slide-mode { pagebreak(weak: true) }
        it
      }
      if d.kind == "journal" { columns(config.page.columns, gutter: 6mm, body) }
      else { body }
    })
  }
}

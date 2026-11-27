#import "theme.typ": typography

// Lazy imports keep built-in projects independent of network/package caches.
// Exact versions were checked against upstream on 2026-09-15.
#let external-document(config, body) = {
  let d = config.document
  let backend = d.backend
  if backend == "ilm" {
    assert(d.kind in ("note", "book", "report"), message: "ilm requires note/book/report")
    import "@preview/ilm:2.1.1": ilm
    set text(lang: d.lang, font: config.fonts.body + config.fonts.cjk)
    show heading: set text(font: config.fonts.heading, fill: rgb(config.style.accent))
    set page(fill: rgb(config.style.background))
    ilm(title: d.title, authors: if d.authors.len() == 0 { "" } else { d.authors }, date: none,
      paper-size: config.page.paper,
      cover-page: if d.kind == "note" { none } else { "use-ilm-default" },
      abstract: if d.abstract == "" { none } else { d.abstract },
      table-of-contents: if d.toc { outline() } else { none },
      chapter-pagebreak: d.kind == "book", external-link-circle: false,
      raw-text: (font: config.fonts.mono, size: 9pt),
      typography(config, [
        #if d.kind == "note" { text(size: 2em, weight: "bold", d.title) }
        #if d.subtitle != "" { block(d.subtitle) }
        #if d.date != "" { block(d.date) }
        #body
      ]))
  } else if backend in ("ieee", "ams") {
    assert(d.kind == "journal", message: "ieee/ams require journal")
    // Publisher layout owns font sizes, spacing, margins, and numbering.
    // Only language/CJK coverage is added inside the body, without restyling.
    let authors = d.authors.map(name => (name: name))
    let content = [#set text(lang: d.lang, font: config.fonts.body + config.fonts.cjk)
      #set math.equation(numbering: config.style.equation_numbering)
      #show math.equation: set text(font: config.fonts.math)
      #show raw: set text(font: config.fonts.mono)
      #body]
    if backend == "ieee" {
      import "@preview/charged-ieee:0.1.4": ieee
      ieee(title: d.title, authors: authors,
        abstract: if d.abstract == "" { none } else { d.abstract },
        index-terms: d.keywords, paper-size: config.page.paper, content)
    } else {
      import "@preview/unequivocal-ams:0.1.2": ams-article
      ams-article(title: d.title, authors: authors,
        abstract: if d.abstract == "" { none } else { d.abstract },
        paper-size: config.page.paper, content)
    }
  } else if backend == "touying" {
    assert(d.kind == "slides", message: "touying requires slides")
    import "@preview/touying:0.7.4": themes
    show: themes.simple.simple-theme.with(aspect-ratio: config.slides.aspect_ratio)
    set text(font: config.fonts.body + config.fonts.cjk,
      lang: d.lang, size: config.slides.body_pt * 1pt)
    show heading: set text(font: config.fonts.heading, fill: rgb(config.style.accent))
    show raw: set text(font: config.fonts.mono)
    set math.equation(numbering: config.style.equation_numbering)
    show math.equation: set text(font: config.fonts.math)
    set page(fill: rgb(config.style.background))
    [== #d.title
    #if d.subtitle != "" { block(d.subtitle) }
    #if d.authors.len() > 0 { block(d.authors.join(" · ")) }
    #body]
  } else { panic("Unknown backend: " + backend) }
}

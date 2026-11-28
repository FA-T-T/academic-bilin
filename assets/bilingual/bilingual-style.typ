// ============================================================================
// Academic Bilingual Reader Style (v3: EN/ZH Content Split + 3-Mode Switching
//   + Per-Section Auto-Height Bilingual Pages & Compact Figure Sizing)
// Modes via CLI:
//   --input mode=bilingual (default) | mode=en | mode=zh
//   --input page_mode=section (bilingual default) | single | a4
// Compatible with workflow.py init --kind bilingual & typst compile
// ============================================================================
#import "template/theme.typ": typography
#import "@preview/cuti:0.4.0": show-cn-fakebold

// Cross-platform KaiTi fallback chain for Chinese emphasis (_..._)
#let cjk-kai-fonts = ("Kaiti SC", "STKaiti", "KaiTi", "FandolKai", "LXGW WenKai", "AR PL UKai CN")

// Active render mode ("bilingual", "en", or "zh") and page mode ("section", "single", or "a4")
#let render-mode = state("bilin-mode", "bilingual")
#let page-layout-mode = state("bilin-page-mode", "section")

// Academic color palette
#let c-primary = rgb("#1b365d")    // Navy (headings, rules, theorem accent)
#let c-accent  = rgb("#2563eb")    // Accent blue (links, clickable citations)
#let c-teal    = rgb("#0f766e")    // Teal (Definition)
#let c-amber   = rgb("#b45309")    // Amber (Lemma)
#let c-purple  = rgb("#6d28d9")    // Violet (Proposition)
#let c-slate   = rgb("#475569")    // Slate (headers, footers, proof bar)
#let c-border  = rgb("#cbd5e1")    // Borders & rules
#let c-divider = rgb("#e2e8f0")    // Subtle center divider (bilingual mode)
#let c-bg-soft = rgb("#f8fafc")    // Soft slate background (abstract)
#let c-bg-blue = rgb("#f0f5ff")    // Theorem background
#let c-bg-teal = rgb("#f0fdfa")    // Definition background
#let c-bg-amb  = rgb("#fffbeb")    // Lemma background
#let c-bg-purp = rgb("#f5f3ff")    // Proposition background
#let c-bg-eq   = rgb("#fcfdff")    // Equation background

// Compile-time structural assertion: verify EN and ZH dictionaries have identical keys
#let check-keys(en-dict, zh-dict, section: "") = {
  let en-keys = en-dict.keys().sorted()
  let zh-keys = zh-dict.keys().sorted()
  let missing-in-zh = en-keys.filter(k => k not in zh-keys)
  let extra-in-zh = zh-keys.filter(k => k not in en-keys)
  assert(
    missing-in-zh.len() == 0 and extra-in-zh.len() == 0,
    message: "Key mismatch in " + section + " | missing in zh: " + repr(missing-in-zh) + " | extra in zh: " + repr(extra-in-zh),
  )
}

// Mode-aware paired block:
// - bilingual: 58:42 two-column grid with 6mm gutter & subtle divider
// - en:        single-column English only
// - zh:        single-column Chinese only
#let pair(en, zh, divider: true) = context {
  let m = render-mode.get()
  if m == "en" {
    block(width: 100%, breakable: true, spacing: 0.62em, text(lang: "en", hyphenate: true, en))
  } else if m == "zh" {
    block(width: 100%, breakable: true, spacing: 0.62em, text(lang: "zh", region: "CN", zh))
  } else {
    block(
      width: 100%,
      breakable: true,
      spacing: 0.62em,
      grid(
        columns: (58fr, 42fr),
        align: left + top,
        inset: (x, y) => if x == 0 { (right: 3mm, y: 0.5pt) } else { (left: 3mm, y: 0.5pt) },
        stroke: (x, y) => if divider and x == 1 { (left: 0.45pt + c-divider) } else { none },
        text(lang: "en", hyphenate: true, en),
        text(lang: "zh", region: "CN", zh),
      ),
    )
  }
}

// Key-based shorthand for separated content/en/*.typ and content/zh/*.typ dictionaries
#let bi(en-dict, zh-dict, key, divider: true) = pair(en-dict.at(key), zh-dict.at(key), divider: divider)

// Mode-aware inline text selector (useful inside headings, captions, tables)
#let bi-text(en, zh) = context {
  let m = render-mode.get()
  if m == "en" { text(lang: "en", en) }
  else if m == "zh" { text(lang: "zh", region: "CN", zh) }
  else { [#text(lang: "en", en) / #text(lang: "zh", region: "CN", zh)] }
}

// Mode-aware equation underbrace annotation (2 stacked lines in bilingual, 1 line in monolingual)
#let bi-math-note(en, zh) = context {
  let m = render-mode.get()
  if m == "en" {
    align(center, text(size: 0.78em, lang: "en", en))
  } else if m == "zh" {
    align(center, text(size: 0.78em, lang: "zh", region: "CN", zh))
  } else {
    align(center, text(size: 0.78em)[#en \ #zh])
  }
}

// Explicit numbered display equation placed between pairs
#let eq-num(num, body) = block(
  width: 100%,
  breakable: false,
  fill: c-bg-eq,
  stroke: (left: 1.5pt + rgb("#dbeafe")),
  inset: (x: 8pt, y: 4pt),
  spacing: 0.55em,
  math.equation(block: true, numbering: (..) => [(#num)], body),
)

// Clickable numeric citation helper linking directly to References (<ref-N>)
#let cites(..nums) = {
  "["
  nums.pos().map(n => link(label("ref-" + str(n)), str(n))).join(", ")
  "]"
}

// Mode-aware theorem / definition / lemma / proposition box
#let paired-env(accent: c-primary, fill: c-bg-blue, en-head, zh-head, en, zh) = block(
  width: 100%,
  breakable: true,
  fill: fill,
  stroke: (left: 2.5pt + accent, right: 0.4pt + c-border, y: 0.4pt + c-border),
  radius: (right: 3pt),
  inset: (x: 7pt, y: 5pt),
  spacing: 0.65em,
  pair(
    [#text(weight: "bold", fill: accent)[#en-head] _#en _],
    [#text(weight: "bold", fill: accent)[#zh-head] #zh],
  ),
)

// Mode-aware proof / proof sketch block with right-aligned QED symbol
#let paired-proof(en-head: [Proof.], zh-head: [证明：], en, zh) = block(
  width: 100%,
  breakable: true,
  stroke: (left: 1.5pt + c-slate),
  inset: (left: 7pt, right: 2pt, y: 3.5pt),
  spacing: 0.65em,
  pair(
    [_#text(weight: "bold", fill: c-slate)[#en-head] _ #en #h(1fr) $qed$],
    [#text(weight: "bold", fill: c-slate)[#zh-head] #zh #h(1fr) $qed$],
  ),
)

// Mode-aware breakable long table caption (outside figure wrapper, sticky to table header)
#let long-table-caption(en-caption, zh-caption) = context {
  let m = render-mode.get()
  block(
    width: 100%,
    breakable: false,
    sticky: true,
    above: 0.9em,
    below: 0.4em,
  )[
    #set text(size: 0.86em, fill: rgb("#334155"))
    #set par(first-line-indent: 0pt, justify: true, spacing: 0.25em)
    #if m == "en" {
      text(lang: "en", hyphenate: true, en-caption)
    } else if m == "zh" {
      text(lang: "zh", region: "CN", zh-caption)
    } else {
      text(lang: "en", hyphenate: true, en-caption)
      parbreak()
      text(lang: "zh", region: "CN", zh-caption)
    }
  ]
}

// Framed code / verbatim prompt block
#let code-block(title-en, title-zh, breakable: false, body) = block(
  width: 100%,
  breakable: breakable,
  stroke: 0.5pt + c-border,
  radius: 3pt,
  clip: true,
  spacing: 0.65em,
)[
  #block(
    width: 100%,
    fill: rgb("#eef2f7"),
    inset: (x: 8pt, y: 4pt),
    stroke: (bottom: 0.5pt + c-border),
    pair(
      divider: false,
      [#text(size: 0.9em, weight: "bold", fill: c-primary)[#title-en]],
      [#text(size: 0.9em, weight: "bold", fill: c-primary)[#title-zh]],
    ),
  )
  #block(width: 100%, fill: rgb("#fafafa"), inset: (x: 9pt, y: 6pt), body)
]

// Appendix transition banner
#let appendix-banner() = {
  pagebreak(weak: true)
  block(
    width: 100%,
    fill: c-primary,
    radius: 3pt,
    inset: (x: 10pt, y: 6.5pt),
    spacing: 0.6em,
    pair(
      divider: false,
      [#text(size: 10.5pt, weight: "bold", fill: white)[APPENDIX]],
      [#text(size: 10.5pt, weight: "bold", fill: white)[附　录]],
    ),
  )
}

// Resolve compact proportional figure width for landscape (bilingual, ~267mm) vs portrait (en/zh, ~174mm)
#let resolve-object-width(
  mode: "bilingual",
  kind: image,
  source-layout: "auto",
  source-width: none,
  max-width: none,
) = {
  let is-mono = mode != "bilingual"
  if max-width != none {
    max-width
  } else if source-layout == "two-col-single" {
    if is-mono { 85mm } else { 98mm }
  } else if source-layout == "wrap" {
    if is-mono { 75mm } else { 88mm }
  } else if source-layout == "single-col-full" {
    if is-mono { 135mm } else { 145mm }
  } else if source-layout == "two-col-span" {
    if is-mono { 150mm } else { 170mm }
  } else if source-layout == "wide" {
    if is-mono { 100% } else { 195mm }
  } else if source-width != none {
    let cap-max = if is-mono { 150mm } else { 185mm }
    let scaled = source-width * (if is-mono { 0.95 } else { 1.05 })
    if scaled < 70mm { 70mm } else if scaled > cap-max { cap-max } else { scaled }
  } else if kind == table {
    100%
  } else {
    if is-mono { 135mm } else { 145mm }
  }
}

// Mode-aware shared figure/table wrapper with compact height-clamping (anti-overflow)
#let shared-object(
  en-caption,
  zh-caption,
  body,
  kind: image,
  above: false,
  source-layout: "auto",
  source-width: none,
  max-width: none,
  max-height: none,
) = context {
  let m = render-mode.get()
  let pm = page-layout-mode.get()
  let is-mono = m != "bilingual"
  let is-auto-height = pm != "a4"
  set figure.caption(position: if above { top } else { bottom })
  let target-width = resolve-object-width(
    mode: m,
    kind: kind,
    source-layout: source-layout,
    source-width: source-width,
    max-width: max-width,
  )
  let cap = [
    #set align(left)
    #set par(first-line-indent: 0pt, justify: true, spacing: 0.25em)
    #if m == "en" {
      text(lang: "en", hyphenate: true, en-caption)
    } else if m == "zh" {
      text(lang: "zh", region: "CN", zh-caption)
    } else {
      text(lang: "en", hyphenate: true, en-caption)
      parbreak()
      text(lang: "zh", region: "CN", zh-caption)
    }
  ]
  if kind == image {
    layout(avail => {
      let pad = 4pt
      let resolved-w = if type(target-width) == ratio {
        avail.width * target-width
      } else if type(target-width) == relative {
        avail.width * target-width.ratio + target-width.length
      } else {
        calc.min(target-width, avail.width)
      }
      let inner-w = calc.max(20mm, resolved-w - 2 * pad)
      let cap-h = measure(width: avail.width, {
        set text(size: 0.86em)
        cap
      }).height
      let soft-max-h = if max-height != none {
        max-height
      } else if is-mono {
        95mm
      } else {
        76mm
      }
      let allowed-img-h = if is-auto-height {
        calc.max(38mm, soft-max-h)
      } else {
        let page-budget-h = (if is-mono { 246mm } else { 158mm }) - cap-h
        calc.max(38mm, calc.min(soft-max-h, page-budget-h))
      }
      let probe = measure(block(width: inner-w, body))
      let final-inner-w = if probe.height > allowed-img-h and probe.height > 0pt {
        inner-w * (allowed-img-h / probe.height)
      } else {
        inner-w
      }
      let wrapped-body = align(center, block(
        width: final-inner-w + 2 * pad,
        stroke: 0.45pt + c-border,
        radius: 3pt,
        inset: pad,
        fill: white,
        body,
      ))
      figure(wrapped-body, kind: kind, numbering: none, caption: cap)
    })
  } else {
    figure(body, kind: kind, numbering: none, caption: cap)
  }
}

// Document reader entry point:
// - bilingual: per-section auto-height pages (width: 297mm, height: auto) by default;
//              override via --input page_mode=a4 (landscape A4) or --input page_mode=single (1 continuous page)
// - en / zh:   standard portrait A4 by default
#let reader(config, mode: "bilingual", body) = {
  let d = config.document
  let active-mode = sys.inputs.at("mode", default: mode)
  let is-bilingual = active-mode == "bilingual"
  let default-page-mode = if is-bilingual {
    config.page.at("bilingual_page_mode", default: "section")
  } else {
    "a4"
  }
  let active-page-mode = sys.inputs.at("page_mode", default: default-page-mode)
  let is-section-page = is-bilingual and active-page-mode == "section"
  let is-auto-height = is-bilingual and (active-page-mode == "section" or active-page-mode == "single")

  let short-en = if d.title != "" { d.title.split(":").first() } else { "" }
  let short-zh = if d.subtitle != "" { d.subtitle.split("：").first() } else { "" }
  let page-margin = (
    top: config.page.margin_mm * 1mm,
    bottom: calc.max(config.page.margin_mm - 2, 12) * 1mm,
    left: calc.max(config.page.margin_mm - 3, 12) * 1mm,
    right: calc.max(config.page.margin_mm - 3, 12) * 1mm,
  )
  let page-header = context {
    if counter(page).get().first() > 1 {
      set text(size: 7.5pt, fill: c-slate, font: config.fonts.body + config.fonts.cjk)
      set par(spacing: 0pt)
      if active-mode == "en" {
        grid(columns: (1fr, auto), align: (left, right), [#emph(short-en)], [#text(fill: luma(145))[#d.date]])
      } else if active-mode == "zh" {
        grid(columns: (1fr, auto), align: (left, right), [#short-zh], [#text(fill: luma(145))[#d.date]])
      } else {
        grid(
          columns: (1fr, auto, 1fr),
          align: (left, center, right),
          [#emph(short-en)],
          if d.date != "" [#text(fill: luma(145))[#d.date]] else [],
          [#short-zh],
        )
      }
      v(3pt)
      line(length: 100%, stroke: 0.45pt + c-border)
    }
  }
  let page-footer = context {
    set text(size: 7.5pt, fill: c-slate, font: config.fonts.body + config.fonts.cjk)
    set par(spacing: 0pt)
    line(length: 100%, stroke: 0.45pt + c-border)
    v(3pt)
    align(center)[#counter(page).display("1 / 1", both: true)]
  }

  let page-args = (
    margin: page-margin,
    fill: rgb(config.style.background),
    header: page-header,
    footer: page-footer,
  )
  set document(title: if active-mode == "zh" and d.subtitle != "" { d.subtitle } else { d.title }, author: d.authors)
  set page(
    ..page-args,
    ..(if is-auto-height { (width: 297mm, height: auto) } else { (paper: config.page.paper, flipped: is-bilingual) }),
  )

  typography(config, {
    render-mode.update(active-mode)
    page-layout-mode.update(active-page-mode)
    let kai-fonts = config.fonts.at("cjk_emph", default: cjk-kai-fonts)
    let heading-cjk = config.fonts.at("cjk_heading", default: ("Heiti SC", "PingFang SC", "SimHei", "Microsoft YaHei", "Noto Sans CJK SC"))
    show: show-cn-fakebold
    show emph: set text(font: config.fonts.body + kai-fonts + config.fonts.cjk)
    // Lock identical line-box metrics for Latin and CJK so both columns share the exact same baseline grid
    set text(fill: rgb("#1e293b"), top-edge: 0.85em, bottom-edge: -0.25em)
    set par(justify: true, first-line-indent: 0pt)
    set heading(numbering: none)
    show heading: set par(justify: false)
    show heading: set text(font: config.fonts.heading + heading-cjk, fill: c-primary, hyphenate: false)
    show heading.where(level: 2): it => {
      if is-section-page {
        context if counter("bilin-h2").get().first() > 0 {
          pagebreak(weak: true)
        }
        counter("bilin-h2").step()
      }
      v(0.45em)
      block(
        width: 100%,
        breakable: false,
        sticky: true,
        stroke: (bottom: 0.7pt + c-primary),
        inset: (bottom: 2.5pt),
        above: 0.4em,
        below: 0.45em,
        it,
      )
    }
    show heading.where(level: 3): it => {
      block(width: 100%, breakable: false, sticky: true, above: 0.65em, below: 0.3em, it)
    }
    show link: set text(fill: c-accent)
    set math.equation(numbering: none)
    show figure: set block(above: 0.8em, below: 0.8em)
    show figure.caption: set text(size: 0.86em, fill: rgb("#334155"))
    set footnote.entry(
      separator: line(length: 28%, stroke: 0.45pt + c-border),
      clearance: 4pt,
      gap: 2.5pt,
    )
    show footnote.entry: set text(size: 7.4pt, fill: c-slate)
    body
  })
}

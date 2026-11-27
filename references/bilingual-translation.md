# Bilingual Translation & Layout Guide

## 1. Source Acquisition

- Prefer official arXiv TeX (`https://arxiv.org/src/<id>v<N>`) matching the requested edition over PDF extraction.
- Follow `\input`/`\include` files, custom macros (`macros.typ`), full `.bbl`/bibliography entries, and original figure paths directly.
- Convert vector PDF figures to SVG (`pdftocairo -svg`) and copy PNG/SVG assets into `assets/figures/`.
- Only fall back to PDF text extraction when no TeX source exists; flag any unreadable token explicitly with page and location.

## 2. Content Separation & Pairing

- Keep English text verbatim (fixing only LaTeX-to-Typst syntax) in `content/en/<sec>.typ` as `#let data = (k1: [...], ...)`.
- Write the Chinese translation in `content/zh/<sec>.typ` with **identical dictionary keys**; every `sections/<sec>.typ` must run `#check-keys(en, zh, section: "<sec>")` immediately after importing `en` and `zh`.
- Align each heading, paragraph, theorem, proof step, and list item 1-to-1. Split unusually long paragraphs at matching sentence boundaries in both languages.
- When a displayed equation interrupts a sentence, place the paired lead-in before it and the paired continuation after it.

## 3. Terminology & Faithfulness

- Freeze `glossary.toml` before translating so terminology stays uniform across sections, captions, tables, and appendices.
- On first Chinese occurrence (including captions), write `中文术语（English full term，ABC）`, or `中文术语（English full term）` without an abbreviation; reuse consistently thereafter.
- Preserve every quantifier, negation, assumption, qualifier ("at most", "in expectation", "iff"), estimate-vs-bound distinction, inline formatting (`_..._`, `*...*`), footnote, and citation position.
- Adapt English long modifiers and passive voice into natural Chinese academic syntax rather than word-for-word calques.

## 4. Equations, Figures, and Tables

- **Displayed Equations**: Place once between pairs via `#eq-num("N")[$ ... $] <eq-N>` (unnumbered source displays stay unnumbered). For text annotations inside equations (e.g., `\underbrace`), use `#bi-math-note[English][中文]` so bilingual mode stacks English over Chinese on two centered lines and monolingual modes show only the active language.
- **Figures**: Wrap in `#shared-object(en.cap, zh.cap, source-layout: ..., image(...)) <fig-N>` using the source layout preset (`"two-col-single"`, `"wrap"`, `"single-col-full"`, `"two-col-span"`, `"wide"`, or explicit `source-width` / `max-width`). Preserve original aspect ratio, units, and labels.
- **Tables**: Pass `kind: table, above: true` to `#shared-object` for compact tables; use `#bi-text("English", "中文")` for bilingual headers so `en`/`zh` modes render clean single-language headers. For multipage tables, place `#long-table-caption(en.cap, zh.cap)` (`sticky: true`) above a native breakable `table` with repeating `table.header` and `v(1.15em)` after.
- **Cross-References**: Anchor all sections, equations, figures, tables, theorem boxes, and every bibliography entry (`<ref-1>`..`<ref-N>`). Link internal references with `#link(<label>)[...]` and citations with `#cites(1, 2)` in both `en` and `zh` dictionaries.

## 5. Verification

Compile all three modes (`mode=bilingual`, `mode=en`, `mode=zh`) into `export/`. Zero Typst errors/warnings and passing `#check-keys` assertions across all sections satisfy verification—no PDF-to-image rasterization or visual inspection is needed.

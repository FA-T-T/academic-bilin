---
name: academic-bilin
description: Translate English academic papers (arXiv LaTeX sources or PDFs) into modular Typst projects with separated English and Chinese content files supporting 3-mode PDF rendering (58:42 bilingual side-by-side, English-only, or Chinese-only). Use whenever the user asks for an English-Chinese parallel translation (中英双语对照), arXiv paper translation, or bilingual Typst paper layout.
---
# Academic Bilingual Translation (`academic-bilin`)

Build modular Typst projects from English academic papers (preferring official arXiv TeX sources over PDF extraction) so one source tree compiles into a 58:42 side-by-side bilingual PDF, an English-only PDF, or a Chinese-only PDF.

## Toolchain and Cross-Platform Auto-Setup

Requires Typst `0.14.2+`, Python `3.11+` (with `tomllib`), and `pdftocairo` (Poppler). On first use—or whenever any tool is missing—run the bundled bootstrap script for the current OS (auto-installs missing tools and prints the resolved executable paths):

```sh
# Linux / macOS:
bash scripts/setup_env.sh
```

```powershell
# Windows (PowerShell):
powershell -ExecutionPolicy Bypass -File scripts/setup_env.ps1
```

Then initialize the project, convert vector PDF figures to SVG, and compile all three modes from the same `main.typ` into `export/` (use the `python3`/`python`, `typst`, and `pdftocairo` executables reported by the setup script):

```sh
python3 scripts/workflow.py init "<project>" --kind bilingual --title "Original English Title"
pdftocairo -svg "<src_fig>.pdf" "<project>/assets/figures/<name>.svg"

typst compile --root "<project>" --input mode=bilingual "<project>/main.typ" "<project>/export/out_bilingual.pdf"
typst compile --root "<project>" --input mode=en        "<project>/main.typ" "<project>/export/out_en.pdf"
typst compile --root "<project>" --input mode=zh        "<project>/main.typ" "<project>/export/out_zh.pdf"
```

## References and Bundled Assets (Relative Paths)

- Guides:
  - [references/bilingual-translation.md](references/bilingual-translation.md) — source extraction, pairing, scaling, cross-references
  - [references/language.md](references/language.md) — academic Chinese/English prose style
  - [references/configuration.md](references/configuration.md) — `config.toml` schema and cross-platform fonts
  - [references/template.md](references/template.md) — `bilingual-style.typ` helper API
  - [references/math.md](references/math.md) — native Typst math traps and idioms
- Typst packages: [references/libraries.md](references/libraries.md) (`equate`, `mitex`, `ctheorems`, `physica`, `cetz`, `fletcher` under `references/libraries/`)
- Bundled assets: `assets/bilingual/bilingual-style.typ`, `assets/bilingual/main.typ`, `assets/config.toml`, `scripts/setup_env.sh`, `scripts/setup_env.ps1`, `scripts/workflow.py`

## Translation Rules

1. **Glossary & First-Use Expansion**: Freeze `glossary.toml` before translating. On first Chinese occurrence, write `中文术语（English full term，ABC）` (or `中文术语（English full term）` without an abbreviation); reuse consistently across prose, captions, tables, and appendices.
2. **Inline Formatting Parity**: Preserve source italics (`\emph`/`\textit`), bold, highlights, inline math, footnotes, and citation positions. `bilingual-style.typ` automatically handles CJK bold via `@preview/cuti:0.4.0` (`show-cn-fakebold`) and renders Chinese `_emph_` in KaiTi (楷体) while keeping true Latin italic for English.
3. **Faithful Idiomatic Chinese**: Preserve every quantifier, negation, assumption, qualifier ("at most", "in expectation", "iff"), and estimate-vs-bound distinction. Reorder long modifiers and passive voice into natural Chinese academic prose.
4. **Equations & Annotations**: Place displayed equations once between pairs via `#eq-num("N")[$ ... $] <eq-N>` (unnumbered source displays stay unnumbered). Wrap natural-language math annotations (e.g., `\underbrace` text) in `#bi-math-note[English][中文]` so bilingual mode stacks two centered lines while monolingual modes render only the active language.
5. **Clean Chrome**: Never add template labels, ratio tags, or meta-explanations to headers, footers, titles, or captions.

## Project Architecture & Workflow

```text
<project>/
├── main.typ                 # Reads --input mode=bilingual|en|zh and includes sections/*
├── bilingual-style.typ      # Mode-aware 58:42 justified reader, figure scaling, helpers
├── config.toml              # Title, subtitle (Chinese title), authors, CJK/math fonts
├── glossary.toml            # Frozen terminology table shared across sections
├── template/                # Typst typography helper imported by bilingual-style.typ
├── assets/figures/          # Original PNGs and pdftocairo-converted SVGs only
├── content/
│   ├── en/                  # Pure English dictionaries (frontmatter.typ, 01_*.typ, ...)
│   └── zh/                  # Pure Chinese dictionaries with identical keys
├── sections/                # Layout orchestration only (headings, equations, figures, tables)
└── export/                  # Compiled output PDFs (bilingual, en, zh)
```

1. **Source Extraction**: Fetch matching arXiv TeX (`https://arxiv.org/src/<id>`), convert vector PDF figures to SVG, freeze `glossary.toml`, and write `content/en/*.typ`, `sections/*.typ`, and clickable bibliography `sections/references.typ`.
2. **Translation**: Produce `content/zh/*.typ` from `content/en/*.typ` and `glossary.toml` (dispatching parallel subagents when local file access is shared), keeping dictionary keys and cross-reference links identical.
3. **Compile-Time Verification**: Every `sections/*.typ` MUST call `#check-keys(en, zh, section: "<sec>")` right after importing `en` and `zh`. Zero errors/warnings across all three `typst compile` modes with all `#check-keys` assertions passing is the completion criterion—no PDF rasterization or visual inspection is required.

## Figures, Tables, and Cross-References

- **Source-Aware Figure Scaling**: Pass `source-layout` to `#shared-object(...)`:
  - `"two-col-single"` (115 mm bilingual / 95 mm mono) — single-column figure from a 2-column paper
  - `"wrap"` (105 mm bilingual / 90 mm mono) — narrow/wrapfigure
  - `"single-col-full"` (190 mm bilingual / 100% mono) — full-width figure from a 1-column paper
  - `"two-col-span"` (225 mm bilingual / 100% mono) — spanning `figure*`
  - `"wide"` (100%) or `source-width` / `max-width` — wide multi-panel or custom width
- **Spacing**: `1.15em` above and below figures, compact tables, and native breakable long tables (`#long-table-caption` with `sticky: true` + repeating `table.header`).
- **Complete Clickable Cross-References**: Anchor every section (`<sec-*>`, `<app-*>`), equation (`<eq-*>`), figure (`<fig-*>`), table (`<tab-*>`), theorem environment (`<thm-*>`, `<lem-*>`, `<def-*>`, `<prop-*>`), and bibliography entry (`<ref-1>`–`<ref-N>`). Use `#link(<label>)[...]` for internal refs and `#cites(1, 2)` for numeric citations in both English and Chinese content.

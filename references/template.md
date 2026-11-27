# Template API (`bilingual-style.typ`)

Each project uses `main.typ`, `bilingual-style.typ`, `config.toml`, `glossary.toml`, and `template/theme.typ` (imported by `bilingual-style.typ`). Because Typst `include` does not share variable scope, each `sections/*.typ` and `content/{en,zh}/*.typ` imports `bilingual-style.typ` (and `macros.typ` if used) at the top.

## Core Helpers

- `reader(config, mode: "bilingual", body)` — Document show rule. Reads `--input mode=bilingual|en|zh` (default `"bilingual"`), sets landscape A4 for bilingual and portrait A4 for monolingual, locks uniform Latin/CJK line-box height (`top-edge: 0.85em, bottom-edge: -0.25em`) so both columns share the exact same baseline spacing, enables `@preview/cuti:0.4.0` (`show-cn-fakebold`) for CJK bold and KaiTi fallback for Chinese `_emph_` (preserving Latin true italic), applies justified prose (`justify: true`, headings left-aligned), `1.15em` figure/table spacing, and clean metadata-only headers/footers.
- `check-keys(en-dict, zh-dict, section: "")` — Compile-time assertion that aborts with an explicit key diff if `en` and `zh` dictionaries diverge.
- `pair(en, zh, divider: true)` — Renders a `58fr : 42fr` grid with `6mm` gutter and subtle center divider in `bilingual` mode, or single-column active language in `en`/`zh` mode.
- `bi(en-dict, zh-dict, key, divider: true)` — Shorthand for `pair(en-dict.at(key), zh-dict.at(key), divider: divider)`.
- `bi-text(en, zh)` — Inline mode selector (`en / zh` in bilingual mode; single language in `en`/`zh` mode), ideal for table headers and labels.
- `bi-math-note(en, zh)` — Stacks English over Chinese on two centered lines inside equations in bilingual mode; renders active language only in `en`/`zh` mode.
- `eq-num(num, body)` — Displayed equation with explicit right-aligned tag `(#num)` and soft accent bar.
- `cites(..nums)` — Clickable numeric citations `[1, 2]` jumping to `<ref-1>`, `<ref-2>`.
- `paired-env(accent:, fill:, en-head, zh-head, en, zh)` & `paired-proof(en-head:, zh-head:, en, zh)` — Styled Theorem/Definition/Lemma/Proposition boxes and QED proof blocks.
- `shared-object(en-cap, zh-cap, body, kind: image, above: false, source-layout: "auto", source-width: none, max-width: none)` — Source-scaled figure or compact table with mode-aware captions.
- `long-table-caption(en-cap, zh-cap)` — Sticky caption for native breakable multipage tables.
- `code-block(title-en, title-zh, breakable: false, body)` & `appendix-banner()` — Framed code/prompt blocks and appendix divider.

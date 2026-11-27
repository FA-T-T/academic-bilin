# Configuration and Fonts

`config.toml` at the project root holds all document metadata, layout dimensions, and font families. `main.typ` loads it via `toml("config.toml")` and passes it to `reader`. Use the starter at [assets/config.toml](../assets/config.toml).

## Key Fields

- `[document]`: `title` (original English title), `subtitle` (Chinese title), `authors`, `date` (venue / arXiv ID shown in running header), `kind = "bilingual"`, `backend = "builtin"`.
- `[page]`: `paper = "a4"`, `margin_mm = 15`. Bilingual mode flips to landscape A4 automatically; `en` and `zh` modes render portrait A4.
- `[style]`: `accent = "1b365d"`, `background = "ffffff"`, `body_pt = 9.0`, `leading_em = 0.56`, `spacing_em = 0.50`, `indent_em = 0.0`.
- `[fonts]`: `body`, `cjk`, `heading`, `mono`, `math`, `paths`. Keep the Latin family before CJK fallback families.

## CJK Bold, Emphasis, and Unified Line Height (Built into `bilingual-style.typ`)

- **Unified EN/ZH Line Spacing**: Typst's `par(leading: ...)` measures between `bottom-edge` and `top-edge`, which differ between Latin and CJK fonts by default. `reader` locks `set text(top-edge: 0.85em, bottom-edge: -0.25em)` so English and Chinese columns share an identical `1.10em + leading` baseline-to-baseline rhythm.
- **Bold (`*...*`)**: `reader` applies `#show: show-cn-fakebold` from `@preview/cuti:0.4.0` so Chinese bold works reliably even on single-weight CJK fonts (`SimSun`, `KaiTi`, `FangSong`). First compile downloads `@preview/cuti:0.4.0` into the local Typst package cache.
- **Emphasis / Italic (`_..._`)**: `reader` applies `#show emph: set text(font: config.fonts.body + ("Kaiti SC", "STKaiti", "KaiTi", "FandolKai", "LXGW WenKai", "AR PL UKai CN") + config.fonts.cjk)`, preserving true Latin italic for English while switching Chinese emphasis to KaiTi (楷体).

## Cross-Platform Static Fonts (Linux / Windows / macOS)

Typst bundles `New Computer Modern` and `New Computer Modern Math` on all platforms. Use a cross-platform fallback list in `config.toml`:

```toml
[fonts]
body = ["New Computer Modern"]
cjk = ["Noto Serif CJK SC", "Source Han Serif SC", "SimSun", "Microsoft YaHei", "Songti SC", "PingFang SC"]
heading = ["New Computer Modern"]
mono = ["DejaVu Sans Mono", "Consolas", "Menlo"]
math = ["New Computer Modern Math"]
paths = []
```

- **Linux KaiTi packages**: `fonts-arphic-ukai` (`AR PL UKai CN`) or `FandolKai` / `LXGW WenKai`.
- **Windows / macOS**: `KaiTi` (Windows) and `Kaiti SC` / `STKaiti` (macOS) are preinstalled.
- Avoid variable fonts that emit Typst warnings (such as `STIX Two Text`). Inspect locally recognized family names with `typst fonts`. For custom font directories, pass `--font-path <dir>` or set `TYPST_FONT_PATHS`.

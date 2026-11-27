#import "bilingual-style.typ": *
#let config = toml("config.toml")
#show: reader.with(config, mode: "bilingual")

// Initial English title: __TITLE__. Set document.subtitle to the Chinese title in config.toml.
// Compile modes:
//   typst compile --input mode=bilingual main.typ export/out_bilingual.pdf
//   typst compile --input mode=en        main.typ export/out_en.pdf
//   typst compile --input mode=zh        main.typ export/out_zh.pdf

#heading(level: 1, pair(divider: false, config.document.title, config.document.subtitle))
#if config.document.authors.len() > 0 { config.document.authors.join(", ") }

// Recommended separated structure for multi-agent parallel translation:
//   content/en/sec01.typ  -> #let sec = (h: [1 Introduction], p1: [...])
//   content/zh/sec01.typ  -> #let sec = (h: [1 引言], p1: [...])
//   sections/sec01.typ    -> imports both, runs #check-keys(en, zh, section: "sec01"),
//                            then lays out #heading(level: 2, bi(en, zh, "h")) and #bi(en, zh, "p1").

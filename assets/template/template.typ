#import "document.typ": render, theorem, proof, callout
#let base = toml("../config.toml")
#let config = base + (document: base.document + (
  title: "Typst 模板使用手册",
  subtitle: "安装 · 配置 · 排版 · 导出",
  kind: "report", lang: "zh", toc: true,
))
#set outline(depth: 1)
#show: render.with(config)

#let options(headers: ([*参数*], [*默认值*], [*说明*]), ..rows) = {
  set text(size: 9pt)
  set par(first-line-indent: 0pt, justify: false)
  table(columns: (32%, 24%, 44%), inset: 6pt,
    stroke: 0.4pt + luma(210),
    table.header(..headers),
    ..rows.pos(),
  )
}

= 快速开始

本模板用于编写笔记、图书、报告、论文和幻灯片。正文写在 `main.typ`，标题、字体和页面格式在 `config.toml` 中设置。Typst 基础语法见 #link("https://typst.app/docs/tutorial/")[官方教程]。

== 运行环境

本地命令行需要 Python 3.11 或更高版本、Typst 0.14.2 或更高版本，以及 Poppler。macOS 可通过 Homebrew 安装：

```sh
brew install python typst poppler
```

以下命令使用默认技能安装目录。若技能位于其他目录，修改第一行路径。

```sh
typst_skill="$HOME/.codex/skills/research-writing"
```

== 创建项目

在终端中执行：

```sh
python3 "$typst_skill/scripts/workflow.py" init ./my-note \
  --title "学习笔记" --kind note
```

命令将在当前目录创建 `my-note` 文件夹。目标目录须为新目录或空目录。打开生成的 `main.typ`，在文件末尾添加正文：

```typst
= 简介
这是我的第一篇 Typst 笔记。

= 公式示例
$ sum_(i=1)^n i = (n(n+1))/2 $
```

== 导出 PDF

```sh
python3 "$typst_skill/scripts/workflow.py" build \
  ./my-note/main.typ --root ./my-note
```

导出文件为 `my-note/assets/exports/main.pdf`。修改正文或配置后，重新执行此命令即可更新 PDF。

= 项目文件说明

```text
my-note/
  config.toml          文档设置
  main.typ             正文入口
  template/            模板文件
  assets/
    figures/           图片
    fonts/             项目字体
    exports/           导出的 PDF
    render/            页面预览及编译日志
```

初始化命令还会创建 `sources/` 和 `reviews/` 两个可选资料目录，不参与正文排版。长文档可自行创建 `sections/` 文件夹存放各章。

`main.typ` 的开头如下，正文接在这三行之后：

```typst
#import "template/document.typ": render, theorem, proof, callout
#let config = toml("config.toml")
#show: render.with(config)
```

修改单个项目的格式时，编辑该项目的 `config.toml`。已有项目继续使用其本地样式文件和参数。

= 配置文件及相关设置说明

`config.toml` 包含 `document`、`style`、`page`、`fonts` 和 `slides` 五个设置区。下面按区说明参数。修改现有值即可，其余参数保留。

== 文档信息

```toml
[document]
kind = "report"
backend = "builtin"
title = "实验报告"
subtitle = "第一学期"
authors = ["张三", "李四"]
lang = "zh"
date = "2026-09-15"
abstract = "本报告介绍温度测量装置的结构和使用方法。"
keywords = ["温度测量", "传感器"]
toc = true
```

#options(
  [`kind`], [`"note"`], [文档类型，可选 note、book、report、journal、slides。],
  [`backend`], [`"builtin"`], [使用的模板，可选 builtin、ilm、ieee、ams、touying。],
  [`title`], [`"Untitled study"`], [主标题；创建项目时由 `--title` 设置。],
  [`subtitle`], [`""`], [副标题；空字符串表示不显示。],
  [`authors`], [`[]`], [作者姓名数组；多位作者用逗号分隔。],
  [`lang`], [`"zh"`], [文档语言；中文用 zh，英文用 en。],
  [`date`], [`""`], [显示日期；按原文显示，留空则不显示。],
  [`abstract`], [`""`], [摘要文字；留空则不显示。],
  [`keywords`], [`[]`], [关键词数组。],
  [`toc`], [`false`], [是否生成目录。创建 book 或 report 时自动设为 true。],
)

== 字号、间距与颜色

```toml
[style]
accent = "222222"
background = "FFFFFF"
body_pt = 11
leading_em = 0.75
spacing_em = 0.8
indent_em = 2
heading_numbering = "1.1"
equation_numbering = "(1)"
```

#options(
  [`accent`], [`"222222"`], [标题和链接的颜色；填写六位十六进制色值。],
  [`background`], [`"FFFFFF"`], [页面底色；FFFFFF 为白色。],
  [`body_pt`], [`11`], [正文字号，单位 pt。],
  [`leading_em`], [`0.75`], [相邻文本行之间的间距，单位 em。],
  [`spacing_em`], [`0.8`], [段落之间的间距，单位 em。],
  [`indent_em`], [`2`], [首行缩进，单位 em；0 表示不缩进。],
  [`heading_numbering`], [`"1.1"`], [章节编号格式，例如 1.1 或 1.。],
  [`equation_numbering`], [`"(1)"`], [独立公式编号格式，例如 (1) 或 1。],
)

pt 是字号单位，1 pt 等于 1/72 英寸。em 随当前位置的字号变化，11 pt 字号下的 2 em 等于 22 pt。

== 纸张与页边距

```toml
[page]
paper = "a4"
margin_mm = 24
columns = 1
```

`paper` 设置纸张规格，常用值为 `"a4"`、`"a5"` 和 `"us-letter"`。`margin_mm` 设置内置模板的四边页边距，单位为毫米。`columns` 只用于内置 journal 模板，可选 1 或 2；创建 journal 项目时自动设为 2。

== 幻灯片尺寸

```toml
[slides]
width_mm = 320
height_mm = 180
body_pt = 22
aspect_ratio = "16-9"
```

内置 slides 模板使用 `width_mm` 和 `height_mm` 设置页面宽高。Touying 使用 `aspect_ratio`，可选 `"16-9"` 或 `"4-3"`。两种幻灯片模板均使用此区的 `body_pt` 设置正文字号。

== 公共模板的参数范围

Ilm 使用公共模板自己的封面、页边距和页脚格式；正文的字体、字号、间距和标题色仍由配置文件设置。副标题与日期显示在正文之前。

IEEE 和 AMS 使用各自的标题格式、页边距和字号。配置文件可设置标题、作者姓名、摘要、纸张大小及正文字体；IEEE 还支持关键词。副标题、日期、目录和通用配色设置不用于这两种模板。

= 字体设置与安装

== 字体参数

```toml
[fonts]
body = ["New Computer Modern"]
cjk = []
heading = ["New Computer Modern"]
mono = ["DejaVu Sans Mono"]
math = ["New Computer Modern Math"]
paths = ["assets/fonts"]
```

`body` 用于西文正文，`cjk` 用于中文，`heading` 用于标题，`mono` 用于代码，`math` 用于公式。每个数组可填写多个字体名称，按顺序选用能显示当前字符的字体。`paths` 指定额外的字体目录；相对路径从项目根目录计算。

字体由文档项目指定。`cjk` 留空时使用系统字形回退；若需要固定中文排版，可选择本机实际安装的字体，例如 Noto CJK 或 Source Han 系列。填写前先查看本机字体清单：

```sh
typst fonts
```

配置中的名称须与清单里的字体家族名称一致，而不是字体文件名。

== 字体检查

```sh
python3 "$typst_skill/scripts/fonts.py" check ./my-note
```

命令列出各项配置字体。`found` 表示可用，`MISSING` 表示未找到。IEEE 还需要 TeX Gyre Termes 和 TeX Gyre Cursor；AMS 还需要 New Computer Modern Mono。缺少字体时，执行下面的安装命令；正文、标题等配置字体也可改为本机已有字体。

== 项目字体安装

准备字体文件及随附的许可证文件，然后执行：

```sh
python3 "$typst_skill/scripts/fonts.py" install \
  ./downloads/MyFont.otf --root ./my-note \
  --license ./downloads/OFL.txt
```

支持 `.ttf`、`.otf`、`.ttc` 和 `.otc` 格式。字体会复制到项目的 `assets/fonts/` 下。随后将它的家族名称填入 `config.toml`，再次执行字体检查命令。重复安装同一个文件会提示目录已存在，可直接使用已安装的文件。

开放字体可从 #link("https://github.com/notofonts/noto-cjk")[Noto CJK] 或 #link("https://github.com/adobe-fonts/source-han-serif")[Source Han Serif] 下载。TeX Gyre 和 New Computer Modern 可从 #link("https://ctan.org/pkg/tex-gyre")[CTAN TeX Gyre]、#link("https://ctan.org/pkg/newcomputermodern")[CTAN New Computer Modern] 获取。

== 编辑器与直接编译

使用 `workflow.py build` 时，会自动读取配置中的字体目录。直接运行 Typst 时，用 `--font-path` 指定：

```sh
typst compile --root ./my-note \
  --font-path ./my-note/assets/fonts \
  ./my-note/main.typ ./my-note/assets/exports/main.pdf
```

编辑器也需要设置相同的字体搜索路径。Typst 网页版中，将字体文件上传到项目即可。

= 正文排版

== 标题与文字样式

使用等号表示标题层级，星号表示加粗，下划线表示强调：

```typst
= 一级标题
== 二级标题
=== 三级标题

正文中的 *加粗文字* 与 _强调文字_。
```

局部字号和颜色通过 `text` 设置：

```typst
#text(size: 16pt)[大号文字]
#text(fill: rgb("1F497D"))[蓝色文字]
```

== 列表与分页

无序列表以减号开头，有序列表以加号开头。`pagebreak()` 插入分页。

```typst
- 第一项
- 第二项

+ 第一步
+ 第二步

#pagebreak()
= 下一页
```

== 局部样式与自定义函数

`set` 设置当前范围内的元素属性。下例中的 9 pt 字号只作用于方括号内的文字：

```typst
#[
  #set text(size: 9pt)
  这段文字使用 9 pt 字号。
]
```

`show` 设置元素的显示形式，例如修改所有标题的颜色：

```typst
#show heading: set text(fill: rgb("1F497D"))
```

`let` 用于定义变量或函数：

```typst
#let square-of(x) = x * x
计算结果：#square-of(3)
```

== 分章文件

在项目中创建 `sections/` 目录，将各章保存为单独的 `.typ` 文件。在 `main.typ` 中依次插入：

```typst
#include "sections/introduction.typ"
#include "sections/method.typ"
```

分章文件内调用模板函数时，需要在该文件中导入：

```typst
// sections/method.typ
#import "../template/document.typ": theorem, proof

= 方法
#theorem(title: "非负性")[$x^2 >= 0$。]
```

= 数学公式与定理

== 行内公式与独立公式

公式用美元符号包围。美元符号与公式之间不留空格时为行内公式；两侧留空格时为独立公式。

```typst
行内公式：$x^2 + y^2$。

$ x^2 + y^2 = z^2 $
```

下标用 `_`，上标用 `^`，分数用 `/`，根号用 `sqrt`，矩阵用 `mat`：

```typst
$ x_i^2, (a+b)/c, sqrt(x), alpha + beta $
$ A = mat(1, 2; 3, 4) $
```

$ A = mat(1, 2; 3, 4) $

== 公式编号与引用

在独立公式后添加标签，用 `@标签名` 引用。编号格式在 `style.equation_numbering` 中设置。

```typst
$ sum_(i=1)^n i = (n(n+1))/2 $ <eq-sum>
见 @eq-sum。
```

$ sum_(i=1)^n i = (n(n+1))/2 $ <eq-sum>

见 @eq-sum。分子中的括号将 `n(n+1)` 作为一个整体。

== 多行公式

反斜杠用于换行，`&` 用于对齐：

```typst
$ (x+1)^2 &= x^2 + 2x + 1 \
         &= x(x+2) + 1 $
```

公式中的普通空格不用于指定距离。需要额外间距时，可使用 `quad`、`thin` 等空格符号。

== 定理与证明

在文件开头导入 `theorem` 和 `proof`，即可使用定理与证明环境：

```typst
#theorem(title: "非负性")[$x in RR$ 时，$x^2 >= 0$。] <thm-square>
#proof[若 $x >= 0$，则 $x x >= 0$；若 $x < 0$，则 $x^2 = (-x)^2 >= 0$。]
见 @thm-square。
```

#theorem(title: "非负性")[$x in RR$ 时，$x^2 >= 0$。] <thm-square>
#proof[若 $x >= 0$，则 $x x >= 0$；若 $x < 0$，则 $x^2 = (-x)^2 >= 0$。]

`title` 设置定理名称，编号自动生成。`proof` 只接收正文，不接收 title 参数。

== 物理符号

狄拉克符号可使用 Physica 包：

```typst
#import "@preview/physica:0.9.8": ket, bra
$ ket(psi), bra(phi) $
```

新模板需要显式导入。在实际使用这些函数的项目中添加对应导入。

= 图片与表格

== 单张图片

将图片放在 `assets/figures/` 目录中。`width` 设置显示宽度，`caption` 设置图题：

```typst
#figure(
  image("assets/figures/result.svg", width: 85%),
  caption: [温度随时间的变化。],
) <fig-result>
```

正文中使用 `@fig-result` 引用该图。图片路径相对于包含 `image` 调用的源文件；如果调用写在 `sections/` 下，应使用 `../assets/figures/result.svg`。

== 并排图片

`grid` 按列排列内容，`gutter` 设置列间距：

```typst
#figure(
  grid(columns: (1fr, 1fr), gutter: 12pt,
    image("assets/figures/left.svg", width: 100%),
    image("assets/figures/right.svg", width: 100%),
  ),
  caption: [两种装置的结构。],
)
```

`1fr` 表示各列平均分配剩余宽度。两列使用 `(1fr, 2fr)` 时，右列宽度为左列的两倍。

== 三线表

```typst
#figure(
  table(columns: 3, stroke: none, inset: 8pt,
    table.hline(stroke: 1pt),
    table.header([*变量*], [*取值*], [*含义*]),
    table.hline(stroke: 0.5pt),
    [$n$], [4], [项数],
    [$S$], [10], [求和结果],
    table.hline(stroke: 1pt),
  ),
  caption: [变量与取值。],
) <tab-values>
```

#figure(table(columns: 3, stroke: none, inset: 8pt,
  table.hline(stroke: 1pt),
  table.header([*变量*], [*取值*], [*含义*]),
  table.hline(stroke: 0.5pt),
  [$n$], [4], [项数],
  [$S$], [10], [求和结果],
  table.hline(stroke: 1pt),
), caption: [变量与取值。]) <tab-values>

表头使用 `table.header`，跨页时会重复显示。正文可用 `@tab-values` 引用表格。

= 参考文献

在项目根目录创建 `references.bib`，填写 BibLaTeX 条目。例如：

```bib
@misc{typst-docs,
  author = {{Typst GmbH}},
  title = {Typst Documentation},
  url = {https://typst.app/docs/}
}
```

正文使用条目键引用，文末调用 `bibliography`：

```typst
语法说明见 @typst-docs。
#bibliography("references.bib", style: "ieee")
```

`style` 指定文献格式。使用公共论文模板时，可按该模板的参考文献参数进一步设置。

= 文档类型与公共模板

== 文档类型

创建项目时用 `--kind` 选择文档类型，也可修改配置文件中的 `document.kind`。

#options(headers: ([*类型*], [*用途*], [*版式*]),
  [`note`], [笔记], [标题与正文连续排版。],
  [`book`], [图书], [单独封面、目录，一级章节另起一页。],
  [`report`], [报告], [单独封面、目录，正文连续排版。],
  [`journal`], [论文], [一栏或两栏排版。],
  [`slides`], [幻灯片], [横向页面，一级标题另起一页。],
)

这里的 `builtin` journal 提供通用论文版式。IEEE 和 AMS 版式通过下述公共模板选择。

== 公共模板选择

`--backend` 指定模板。未指定时使用 `builtin`。首次使用公共模板需要联网下载，之后可使用本地缓存。

Ilm 支持 note、book、report，提供封面、目录和章节页脚。创建图书的命令为：

```sh
python3 "$typst_skill/scripts/workflow.py" init ./my-book \
  --title "课程讲义" --kind book --backend ilm
```

IEEE 使用 Charged IEEE 两栏会议论文格式；AMS 使用 Unequivocal AMS 单栏论文格式。两者均搭配 journal 类型：

```sh
python3 "$typst_skill/scripts/workflow.py" init ./my-paper \
  --title "论文标题" --kind journal --backend ieee
```

使用 AMS 时，将命令中的 `ieee` 改为 `ams`。作者单位、通讯地址等额外信息，可在项目中按公共模板接口添加。

== 内置幻灯片

```sh
python3 "$typst_skill/scripts/workflow.py" init ./my-slides \
  --title "课程报告" --kind slides
```

正文中的每个一级标题开始一张幻灯片：

```typst
= 测量装置
传感器连接至数据采集器。

= 测量结果
$ T = 25.3 degree "C" $
```

== Touying 幻灯片

Touying 支持分节与逐步显示。创建项目时指定：

```sh
python3 "$typst_skill/scripts/workflow.py" init ./my-talk \
  --title "课程报告" --kind slides --backend touying
```

一级标题表示分节，二级标题表示幻灯片。`pause` 将后面的内容放到下一次显示中：

```typst
#import "@preview/touying:0.7.4": pause

= 测量方法
== 实验步骤
连接传感器。
#pause
启动数据采集器。
```

== 模板文档

本技能使用 Ilm 2.1.1、Charged IEEE 0.1.4、Unequivocal AMS 0.1.2 和 Touying 0.7.4。各模板的详细参数见 #link("https://typst.app/universe/package/ilm/")[Ilm]、#link("https://typst.app/universe/package/charged-ieee/")[Charged IEEE]、#link("https://typst.app/universe/package/unequivocal-ams/")[Unequivocal AMS] 和 #link("https://typst.app/universe/package/touying/")[Touying]。

= 技能调用

在 Codex 中输入 `$research-writing`，随后描述文档类型、内容和输出目录。例如：

```text
使用 $research-writing，在 ./lecture 中创建中文课程讲义，
采用 book 类型和 Ilm 模板，标题为“线性代数”。
正文按提供的章节文件编排。
```

修改已有项目时，指定文件和需要变更的设置：

```text
使用 $research-writing，修改 ./lecture/config.toml，
将正文改为 12 pt，中文字体改为 Noto Serif CJK SC，
然后重新导出 PDF。
```

= 常见问题

== 字体未找到

出现 `unknown font family` 或 `MISSING` 时，先运行 `typst fonts` 核对家族名称。项目内已安装字体但仍无法识别时，检查 `fonts.paths`，或在直接编译命令中补上 `--font-path`。

== 图片路径错误

出现文件未找到提示时，检查路径相对于哪个 `.typ` 文件。正文位于 `sections/` 时，通常需要先用 `../` 返回项目根目录。图片文件还须位于 `--root` 指定的目录内。

== 公式无法引用

独立公式需要编号和标签。检查 `style.equation_numbering` 是否设为 `"(1)"`，以及公式后的 `<标签名>` 是否与正文中的 `@标签名` 一致。

== 编译后 PDF 未更新

若终端报告编译错误，修正提示中的源文件和行号后重新运行。编译失败时，原有的导出 PDF 会保留。

== 幻灯片内容超出一页

将正文拆到下一张幻灯片，或调整 `slides.body_pt`。内置模板用一级标题分页，Touying 用二级标题分页。


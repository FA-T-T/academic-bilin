# Academic-Bilin

项目功能: arxiv论文的Typst中英双语对照 Skill

## 为什么用 Academic-Bilin？

如果你在读英文学术论文时也有过下面这些困扰，这个工具就是为你准备的：

- 面对满屏专业词汇和学术长难句，边读边划词、复制粘贴到翻译软件非常打断思路，往往查着查着就忘了前文的逻辑。
- 市面上很多论文翻译软件在双栏、数学公式、表格和脚注处经常出现文字重叠、公式错乱、段落错位，而且机翻质量不稳定、同一术语前后译法不一，看久了反而比直接看英文还累。
- **想要真正“看懂 + 学进去”**：
  - **双语对照是最实用的形态**：中英文逐段精准对齐、版面干净不拥挤。你可以借助中文快速抓住论文思路，同时随时对照英文原句核对关键表述、积累专业词汇和地道写法。
  - **循序渐进**：用双语版精读完一遍、彻底理解方法与推导后，可以直接打开自动生成的**纯英文版**再通读一遍巩固记忆。

---

###### 示例论文：*Direct Preference Optimization: Your Language Model is Secretly a Reward Model*，NeurIPS 2023

### 1. 双语对照版（`mode=bilingual`）

![DPO 58:42 双语对照首页](docs/images/dpo_bilingual_p1.png)

### 2. 公式

![DPO 双语公式与定理排版](docs/images/dpo_bilingual_math.png)

### 3. 纯英文 / 纯中文

这一步无需额外消耗 token, 使用现有的语料即可; 模版中中文与英文的内容保存是独立的

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/images/dpo_en_p1.png" alt="DPO 纯英文单栏版" />
      <br /><sub><code>--input mode=en</code>（英文版纵向 A4）</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/images/dpo_zh_p1.png" alt="DPO 纯中文单栏版" />
      <br /><sub><code>--input mode=zh</code>（中文版纵向 A4）</sub>
    </td>
  </tr>
</table>


---



---

## 核心特性

- **EN / ZH 内容与版式彻底分离**：英文原文（`content/en/*.typ`）、中文译文（`content/zh/*.typ`）与版式编排（`sections/*.typ`）解耦，支持多 Agent 按章节并行翻译且零文件冲突。
- **单源三模式切换**：无需修改任何源文件，仅通过 `--input mode=bilingual|en|zh` 即可导出横向双语、纵向纯英、纵向纯中三种 PDF 。
- **严格学术翻译规范**：支持全局术语表 `glossary.toml`，术语规范化 `中文术语（English full term，ABC）`，保留原文斜体、加粗、脚注与引文等交叉引用。
- **自适应图表缩放**：内置 `two-col-single`、`wrap`、`single-col-full`、`two-col-span`、`wide` 五种源版式缩放预设

---

## 快速开始与使用方法

### 1. 环境准备（首次使用一键自动安装）

运行本框架需要 `typst >= 0.14.2`、`python >= 3.11`（内置 `tomllib`）和 `pdftocairo`（Poppler，用于将论文矢量 PDF 图转为 SVG）。

在仓库根目录执行对应平台的引导脚本，会自动检测并安装缺失依赖：

```sh
# Linux / macOS
bash scripts/setup_env.sh
```

```powershell
# Windows (PowerShell)
powershell -ExecutionPolicy Bypass -File scripts/setup_env.ps1
```

### 2. 作为 Agent Skill 使用

将本目录（含根目录 `SKILL.md` 及 `references/`、`assets/`、`scripts/`）导入支持 Agent Skills 的客户端后，直接向 Agent 发出指令即可，例如：

```text
请使用 @academic-bilin 处理论文 arXiv:2305.18290（或指定本地源码包路径）
```

### 3. 初始化

```sh
# 1. 初始化项目
python3 scripts/workflow.py init "<project>" --kind bilingual --title "Original English Title"

# 2. 整理 assets/figures/
pdftocairo -svg "<src_fig>.pdf" "<project>/assets/figures/<name>.svg"

# 3. 编译
typst compile --root "<project>" --input mode=bilingual "<project>/main.typ" "<project>/export/paper_bilingual.pdf"
typst compile --root "<project>" --input mode=en        "<project>/main.typ" "<project>/export/paper_en.pdf"
typst compile --root "<project>" --input mode=zh        "<project>/main.typ" "<project>/export/paper_zh.pdf"
```

### 4. 生成项目的目录

```text
<project>/
├── main.typ                 # 主文件：读取 mode 参数并组装所有章节
├── bilingual-style.typ      # 模板, 支持自定义
├── config.toml              # 配置文件, 支持自定义
├── glossary.toml            # 术语表
├── template/                # 基础排版主题
├── assets/figures/          # 原论文图表（PNG / SVG）
├── content/
│   ├── en/                  # 英文章节（frontmatter.typ, 01_*.typ, ...）
│   └── zh/                  # 中文章节（与英文键名完全一致）
├── sections/                # 版式编排
└── export/                  # 编译输出目录（bilingual / en / zh）
```

> 提示：如需避免未安装字体的警告，可在项目 `config.toml` 的 `[fonts]` 中按本机 `typst fonts` 输出指定已安装的楷体家族名（如 `cjk_emph = ["Kaiti SC", "STKaiti"]` 或 `["KaiTi"]`）。

---

## 什么是 Typst？

[Typst](https://typst.app/) 是一套用 Rust 编写的现代标记式学术排版系统，定位为 LaTeX 的新一代替代方案。它将 **Markdown 级别的简洁语法**、**原生数学公式排版** 与 **现代脚本编程语言**（变量、函数、字典、条件分支、编译期断言）融为一体，并内置毫秒级增量编译器，无需庞大宏包生态即可直接输出出版级 PDF。

---

## 为什么选择 Typst？

在“AI 辅助学术论文中英双语对照排版”这一具体场景下，Typst 相比 LaTeX、Word 或纯 Markdown 具有显著的工程优势：

| 对比维度 | Typst（本方案） | LaTeX (`XeLaTeX` + `paracol` / `ctex`) | Word / Markdown 转 PDF |
| --- | --- | --- | --- |
| **安装与体积** | 单个 ~30 MB 可执行文件，秒级安装 | 完整 TeX Live 动辄 4–8 GB，环境配置繁琐 | 依赖重或公式/学术排版能力弱 |
| **编译速度** | 20–50 页双语长文 **< 1 秒** | 多次编译（含 BibTeX）常需数十秒 | 难以自动化精确控制 |
| **双语对齐与跨页** | 原生 `grid(columns: (58fr, 42fr))` 逐段精确对齐，锁定 `top-edge`/`bottom-edge` 消除中英文行距差 | `paracol` / `parallel` 在公式、浮动图表与跨页处极易错位或死循环 | 表格模拟双栏难以跨页且样式僵硬 |
| **多模式与工程化** | 原生字典 + `--input mode=...` + `#check-keys` 编译期断言，天然支持多 Agent 并行翻译 | 宏展开机制脆弱，难以做结构化键值校验与多模式切换 | 缺乏可编程排版与编译期校验 |
| **LLM 友好度** | 语法规则统一、报错精准到行列，Agent 生成一次通过率高 | 宏包冲突与隐晦报错（`Overfull \hbox`、编码冲突）消耗大量调试 token | 难以维护复杂学术交叉引用 |

具体到 `academic-bilin` 的工作流中，选择 Typst 解决了五个最核心的痛点：

1. **真正可靠的双栏对照与行距一致**：通过原生网格按段落/条款配对，并显式锁定拉丁文与汉字的行盒高度，彻底告别 LaTeX 双语宏包在长段落、图表、公式跨页时的错位问题。
2. **原生编程语言带来的结构安全**：中英文内容分别存放在纯数据字典中，编译期用 `#check-keys(en, zh)` 自动检查完整性，任何漏译都会在 1 秒内暴露。
3. **一份源码，三种交付形态**：借助 `--input mode=bilingual|en|zh`，同一份翻译工程可随时输出横向双语精读版、纯英文原版或纯中文译本，公式注释和表头也会随模式自动切换语言。
4. **极低的环境与跨平台门槛**：单个二进制文件即可在 Linux、Windows、macOS 上一致运行，直接调用系统字体，不必折腾数 GB 的 TeX 发行版。
5. **契合多 Agent 自动化协作**：语法简洁无冗余样板代码，显著节省 LLM 上下文 token，大幅提升长论文（30–50 页、上百条文献）的一次编译通过率。

---

## 目录说明

- [SKILL.md](SKILL.md) — Agent 技能主说明（全相对路径）
- [scripts/setup_env.sh](scripts/setup_env.sh) / [scripts/setup_env.ps1](scripts/setup_env.ps1) — Linux/macOS 与 Windows 自动环境安装脚本
- [scripts/workflow.py](scripts/workflow.py) — 项目脚手架初始化脚本
- [assets/bilingual/bilingual-style.typ](assets/bilingual/bilingual-style.typ) — 双语 / 三模式核心样式模板
- [references/](references/) — 翻译规范、配置与字体指南、模板 API、Typst 数学与常用包速查



**免责声明与使用提示：本工具生成的双语及单语文档仅供个人学习与学术研究参考，严禁用于任何商业用途、二次售卖或盈利性分发。原论文的知识产权与版权完全归原作者及原出版机构所有；AI 辅助翻译可能存在误差，引用结论或核验关键细节时请务必以原论文为准。**



如果你觉得有用, 可以请我喝杯咖啡

<img src="./assets/chongzhi-5784118.png" alt="chongzhi" style="zoom:15%;" />

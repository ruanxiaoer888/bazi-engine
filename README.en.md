# bazi-engine · Four Pillars (BaZi) Astrology Engine

A deterministic, zero-dependency BaZi (Chinese Four Pillars) charting and analysis engine. Feed it a birth date, and it computes the Four Pillars, Luck Cycles (Da Yun), and annual/monthly/daily fortunes with **every reading traced back to a classical text source**.

[![GitHub Stars](https://img.shields.io/github/stars/ruanxiaoer888/bazi-engine?style=flat-square&label=Stars&color=blue)](https://github.com/ruanxiaoer888/bazi-engine)
[![Release](https://img.shields.io/github/v/release/ruanxiaoer888/bazi-engine?style=flat-square&label=Release&color=brightgreen)](https://github.com/ruanxiaoer888/bazi-engine/releases)
[![CI](https://img.shields.io/github/actions/workflow/status/ruanxiaoer888/bazi-engine/ci.yml?style=flat-square&label=CI)](https://github.com/ruanxiaoer888/bazi-engine/actions)
[![License](https://img.shields.io/badge/License-MIT%2FCC--BY--NC--SA%204.0-blue?style=flat-square)](LICENSE)
[![SkillHub](https://img.shields.io/badge/SkillHub-Published-purple?style=flat-square)](https://skillhub.cn)
[![ClawHub](https://img.shields.io/badge/ClawHub-Published-green?style=flat-square)](https://clawhub.ai/ruanxiaoer888/skills/baizi-engine)

> **简体中文**: [README.md](README.md)  
> Single-file offline runtime — open in a browser and it works. No API keys, no external services, no build step.  
> **GitHub**: https://github.com/ruanxiaoer888/bazi-engine  
> 🚀 **Try it live**: **[Benchu · benchu.xiaoerpro.com](https://benchu.xiaoerpro.com/)** — a consumer web product powered by this engine

## Why "engine"?

Most "AI fortune-telling" products let a large language model *guess* the chart — and LLMs are notoriously bad at calendar math. **bazi-engine never guesses.** Chart computation is implemented as deterministic, testable code:

- Year pillar split at the exact **Li Chun (立春) instant**, month pillar at **solar term instants** — computed from 206 years (1895–2100) of pre-verified solar-term data
- Day pillar via a fixed sexagenary-cycle recursion from a canonical reference date
- Late Zi hour (23:00+) day-rollover, true solar time correction (longitude + Equation of Time), and Da Yun onset to the exact birth hour

Same birth data in, same chart out — every single time.

## Features

- **Chart engine**: Four Pillars, Ten Gods (十神), Hidden Stems, Na Yin, Da Yun (8 steps), Liu Nian (year), Liu Yue (month), Liu Ri (day)
- **Day-level precision**: expand any month into a day-by-day reading (30 days) — daily stem-branch, Ten Gods, clashes/combos/punishments against the natal chart, void (空亡), favorable/unfavorable elements, Twelve Life Stages, auto-flagged key days
- **Family analysis**: parents / spouse / children / siblings, palace-as-body × ten-god-as-function
- **Marriage compatibility (合婚)**: 7-dimension composite score
- **Element remediation (五行补救)**: favorable gods, seasonal conditioning gods (穷通宝鉴), missing-element suggestions
- **24 auspicious/inauspicious stars (神煞)** with hit-based display
- **Three palaces (三式宫位)**: Tai Yuan, Ming Gong, Shen Gong
- **Traceable readings**: 1005 rules, each citing its classical source (三命通会 / 渊海子平 / 滴天髓 / 子平真诠 / 穷通宝鉴) plus a practical suggestion

<p align="center">
  <img src="assets/screenshots/final/02_liuri.png" alt="bazi-engine · day-level analysis" width="520"/>
  <br/>
  <em>Engine depth example: month expanded into 30 day-by-day readings (daily stem-branch / Ten Gods / clashes & combos / void / favorable-unfavorable / Twelve Life Stages)</em>
</p>

### Why bazi-engine?

<p align="center">
  <img src="assets/screenshots/promo/compare.png" alt="bazi-engine vs traditional tools" width="420"/>
  <br/>
  <em>Open source · exact solar-term split · local zero-dependency · 1005 traceable rules with classical citations</em>
</p>

## Quick Start

### 👤 End users — try it now

- **AI assistants**: one-click install the skill from [ClawHub](https://clawhub.ai/ruanxiaoer888/skills/baizi-engine) (OpenClaw's official marketplace) or SkillHub (Tencent), then just ask in natural language (see "AI assistants" below)
- **Online**: visit [Benchu · benchu.xiaoerpro.com](https://benchu.xiaoerpro.com/) (paid reports, WeChat Pay)
- **Offline**: open `ui/index.html` in a browser (single file, zero deps, works from `file://`)

### 🧑‍💻 Developers — use the engine

`engine/engine.dist.js` is a standalone UMD library (zero deps, 107 exported APIs), usable in browser or Node, paired with a zero-dependency CLI (`engine/cli.js`) for AI Agents and terminal workflows:

```bash
# One-command CLI for AI Agents (--gender accepts male/female/男/女; add --no-truesun if birthplace is outside the 724-city table)
node engine/cli.js --solar 1990-05-15 --time 14:30 --gender male --place 成都 --year 2026 --json
```

```html
<!-- Browser -->
<script src="engine/engine.dist.js"></script>
<script>
  // Note: gender must be '男' or '女' (Chinese); applyDst rolls back DST (e.g. 1990 China)
  const d = window.BaziEngine.applyDst(1990, 5, 15, 10, 0);        // {y:1990,m:5,d:15,hh:9,mm:0,dst:1}
  const c = window.BaziEngine.paipan('李明远', '男', 1990, 5, 15, d.hh, d.mm, '广州市', 'yes');
  console.log(c.yg, c.mg, c.dg, c.hg); // 庚午 辛巳 庚辰 庚辰
</script>
```

```js
// Node.js
const BaziEngine = require('./engine/engine.dist.js');
const d = BaziEngine.applyDst(1990, 5, 15, 10, 0);
const c = BaziEngine.paipan('李明远', '男', 1990, 5, 15, d.hh, d.mm, '广州市', 'yes');
console.log(c.yg, c.mg, c.dg, c.hg); // 庚午 辛巳 庚辰 庚辰
```

Key APIs: `paipan` (charting) / `paipanStrict` (throws on invalid input) / `matchRules` (rule matching) / `summarizeRules` (tiered rule summary for AI Agents, ranked by confidence & specificity) / `validateCtx` (ctx validation) / `getLastError` / `getLastWarning` / `applyDst` (DST correction) / `equationOfTime` (Equation of Time) / `lunarToSolar` (lunar→solar) / `calcShenSha` (stars) / `getDaYun` (Luck Cycles).

**Diagnostics & anti-silent-error checks**: `paipan()` returns `null` on invalid input (use `getLastError()` for `{code, message, detail}` or `paipanStrict()` to fail fast), and `getLastWarning()` surfaces non-fatal fallbacks such as `SOLAR_TIME_SKIPPED` when a birthplace is absent from the 724-city longitude table. If you feed a custom chart `ctx` into `matchRules(ctx)`, run `validateCtx(ctx)` first to verify Ten-God alignment and required fields without silent mis-hits.

### 🤖 AI assistants — use the Skill

Import the skill into a Skill-capable assistant (WorkBuddy / DeepSeek Harness / Codex / OpenClaw, etc.) and ask in natural language.

The skill is live on two Skill marketplaces, each with one-click install:

- **ClawHub** (OpenClaw's official marketplace): [clawhub.ai/ruanxiaoer888/skills/baizi-engine](https://clawhub.ai/ruanxiaoer888/skills/baizi-engine) (the platform import is **one-time** and does not auto-sync on push; after a release, republish with `clawhub skill publish`)

  ```bash
  openclaw skills install @ruanxiaoer888/baizi-engine
  ```

  > ⚠️ ClawHub also carries a **legacy entry** named `bazi-engine` (v1.0.0 / 504 rules, with no data-license statement in its description) — do not install it; the entry corresponding to this repository is `baizi-engine`.

- **SkillHub** (Tencent, entry point <https://skillhub.cn>): search `bazi-engine` in the marketplace and install

Then:

1. Provide: name, birth date (solar or lunar), birth time, gender, birthplace
2. Get back: Four Pillars → element analysis → Da Yun & current year → integrated reading
3. Follow up with: annual / monthly / daily fortunes, compatibility, family analysis

### Example dialogue

**Q:** Chart for me — May 15, 1990, 10:00 AM, male, born in Guangzhou.

**A:** Four Pillars (庚午 辛巳 庚辰 庚辰, incl. DST rollback + true solar time note), element distribution, favorable gods, 8-step Da Yun, current-year reading — every statement with its classical citation.

**Q:** Are we compatible? Me: 1990-05-15 10:00 M Guangzhou. Her: 1992-08-08 20:00 F Beijing.

**A:** 7-dimension compatibility score (day-master complementarity / element generation / family cross-check / year synchronicity), flagging harmonious and clashing points.

**Q:** Which day in March 2026 is good for a business meeting?

**A:** Day-by-day expansion: clash/combine days against the natal chart, favorable vs unfavorable days, key-day summary — "clash days favor stillness, combine days favor socializing."

## Ecosystem

| | Project | Description |
|---|---|---|
| 🧩 | **bazi-engine** (this repo) | Open-source engine foundation: Skill + single-file UI + standalone JS library (**MIT for code / CC BY-NC-SA 4.0 for data**), for developers & practitioners |
| 📦 | **Skill marketplaces** | Live on [ClawHub](https://clawhub.ai/ruanxiaoer888/skills/baizi-engine) (OpenClaw's official marketplace) and [SkillHub](https://skillhub.cn) (Tencent) — one-click install in AI assistants |
| 🚀 | **[Benchu](https://benchu.xiaoerpro.com/)** | The author's own consumer web product: AI BaZi reports (chart / compatibility / yearly), paid unlock, WeChat Pay |

**Open source → commercial loop**: the engine is open-sourced on GitHub for community use and redevelopment; **Benchu** is the author's own commercial landing built on the same deterministic charting core — **as the rights holder, the consumer product may use the same kernel and data** (the author holds full rights to their own code and data); **third parties** remain bound by the dual license: MIT for code, [CC BY-NC-SA 4.0](LICENSE-DATA) for data, with commercial use requiring separate authorization. Open source gains community polish, the product validates commercial value — each feeds the other.

<p align="center">
  <img src="assets/screenshots/benchu/paipan.png" alt="Benchu · chart result page" width="700"/>
  <br/>
  <em>Chart result: Four Pillars + element energy + personality reading (sample chart)</em>
</p>
<p align="center">
  <img src="assets/screenshots/benchu/hehun.png" alt="Benchu · compatibility" width="460"/>
  <img src="assets/screenshots/benchu/year.png" alt="Benchu · yearly energy trends" width="460"/>
  <br/>
  <em>Compatibility scoring · Yearly energy trends (month-by-month reminders)</em>
</p>
<p align="center">
  <img src="assets/screenshots/benchu/insight.png" alt="Benchu · six-dimension personality radar" width="700"/>
  <br/>
  <em>Deep report example: six-dimension personality radar (decision-making / resilience, etc.)</em>
</p>

## Technical Notes

- **Runtime**: `ui/index.html` — single file, zero external dependencies, 206 years of solar-term data + 1005-rule database inlined
- **Build**: `tools/build_ui.py` (Python) inlines solar terms + rules into the UI
- **Verification**: 14 regression suites + 8 quality gates covering the engine library, lunar calendar, DST, input tolerance, boundary cases, report quality, polarity/reachability, data integrity, and end-to-end user flows — run automatically by CI

  <details>
  <summary>14 regression suites + 8 quality gates (click to expand)</summary>

  ```
  tools/test_engine.js       standalone library audit (133 checks, incl. EoT, summarizeRules, CLI, cross-TZ determinism & diagnostics)
  tools/test_lunar.js        lunar calendar (27 checks)
  tools/test_ui.js           UI regression
  tools/test_eval_state.js   strength state machine
  tools/test_p1_fixes.js     P1 fix regressions
  tools/verify_sleep_rules.js 58 panel template rules integration (Da Yun / Liu Yue / Liu Nian / Hehun)
  tools/verify_ux_e2e.js     end-to-end user flows
  tools/test_dst.js          daylight-saving time (41 checks)
  tools/test_liuri_v2.js     day-level analysis
  tools/test_liuyue_v2.js    month-level analysis
  tools/verify_edu_rules.js  education rules
  tools/test_xiyong.js       favorable-god rules
  tools/check_conflicts.js   contradiction detection
  tools/check_dup_hits.js    duplicate-hit + duplicate-conclusion gate (incl. rule-id validity)
  tools/check_same_condition.js       same-condition mutual-exclusion / near-duplicate gate
  tools/check_polarity.js             same-condition polarity conflict & false-split gate
  tools/check_reachability.js         rule reachability & panel static-reference gate
  tools/check_content_lexicon.py      compliance lexicon gate
  tools/check_compliance_equivalence.js C-end softened build equivalence gate
  tools/check_data_integrity.js       city longitude / lunar / solar-term integrity gate
  tools/check_repo_hygiene.py         public repo hygiene gate
  tools/build_release_zip.py --check  release package contract gate
  ```
  </details>
- **CI gate**: `.github/workflows/ci.yml` (GitHub Actions) builds the UI + engine dist, validates the rule-database JSON, and runs all 14 regressions + 8 quality gates + a hit-distribution audit on every push / PR — nothing merges until green
- **Cross-platform consistency**: `.gitattributes` enforces LF line endings on build artifacts & data files (Windows CRLF once made dist bytes differ, breaking MD5 alignment across platforms), keeping local / CI / consumer builds byte-identical
- **Quality audit**: `audit_hit_distribution.js` (300-chart seeded hit-distribution audit), backed by the 8 automated gates listed above

<p align="center">
  <img src="assets/screenshots/promo/flow.png" alt="bazi-engine · processing pipeline" width="420"/>
  <br/>
  <em>Pipeline: input → time correction (DST / true solar time) → computation → structured output → optional AI reading</em>
</p>

## Directory Layout

```
skill/SKILL.md           Skill definition (guided interaction + analysis workflow)
ui/index.html            Single-file offline UI
engine/engine.dist.js    Standalone engine library (UMD: browser / Node, 107 exports)
engine/cli.js            Zero-dependency CLI for AI Agents & terminal (--json structured output)
tools/                   Build / test / quality-audit tooling
kb/                      Classical texts + rule handbooks + 1005-rule database
.github/workflows/       CI gate (GitHub Actions: build + regressions + audit)
.gitattributes           LF line-ending policy (cross-platform consistency)
```

## Disclaimer

This tool performs charting and divination based on traditional Chinese metaphysics (Zi Ping method). Output is provided for cultural study and entertainment only, and does not constitute medical, investment, legal, or any other professional advice. Treat it with an open but rational mind.

## Data Provenance & License Markers

The rule database (`kb/04-rules-db/rules.json`) **has a provenance mechanism reserved**: commercially licensed delivery builds embed source markers (embedding locations undisclosed), which serve to identify unauthorized wholesale copying of the database and to support evidence collection.

> ⚠️ **Current status**: the present open-source version has **not yet generated** a fingerprint list (the private local list `.fingerprints.json` does not exist), so the paragraph above must not be read as "the current open-source data is already traceable". Licensed customers should rely on the delivery build and list attached to their license agreement.

## License

This repository uses a **dual-license** structure:

- **Code** (charting engine / UI logic / build & test scripts / Skill definition): [MIT](LICENSE) — free to use
- **Data** (`kb/` verdict library & classical-text compilations): [CC BY-NC-SA 4.0](LICENSE-DATA) — Attribution · NonCommercial · ShareAlike (classical texts are public domain and freely quotable)
- **Composite artifacts** (`ui/index.html`, `engine/engine.dist.js`): **within a single file, the code portion is MIT while the 1005 inlined rule entries are CC BY-NC-SA 4.0**. Downloading or referencing these two files does not grant a commercial license to the rule data.

> **Commercial boundary**: **Benchu** is the author's own commercial product (the author retains full rights to their own code and data); **third-party** use of this repository still follows the dual license above (MIT for code / CC BY-NC-SA 4.0 for data). For commercial licensing, contact the author.
>
> **Marketplace distribution**: when this Skill is distributed via [ClawHub](https://clawhub.ai/ruanxiaoer888/skills/baizi-engine) / [SkillHub](https://skillhub.cn), the same dual license applies. **A License field displayed on a platform page (ClawHub, bound by platform rules, is forced to display MIT-0) is platform metadata only and does not constitute authorization for the data portion**; where it differs from this repository, this repository's [LICENSE](LICENSE) / [LICENSE-DATA](LICENSE-DATA) prevails.
>
> See [LICENSE-DATA](LICENSE-DATA) for the exact boundaries, the third-party source list ([THIRD-PARTY.md](THIRD-PARTY.md)), and commercial licensing.

## Support the Author

If this project helps you, consider [Starring ⭐](https://github.com/ruanxiaoer888/bazi-engine) or trying the paid reports on [Benchu](https://benchu.xiaoerpro.com/); for commercial licensing, custom work, or feedback, contact the author:

<p align="center">
  <img src="assets/screenshots/contact-card.png" alt="Author contact: WeChat + official account" width="440"/>
  <br/>
  <em>WeChat: <code>feizi6651</code> (scan or search) · Official account: AI knowledge sharing</em>
</p>

# ננס · ניתוח נתונים סטטיסטי (Statistical Data Analysis)

Course materials for **TAU 0571-3137, Statistical Data Analysis**, Faculty of Engineering (Industrial Engineering), Tel Aviv University, semester A 2026/27 (תשפ״ז).

- **Site:** <https://adisarid.github.io/nanas-tau/>
- **Lecturer:** Dr. Adi Sarid. Lectures Mon 09:00–12:00, Shmuel Engineering building, room 001.
- **TA:** Avital Shamir. Recitations Wed 14:30–15:30 (group 02) and 15:30–16:30 (group 03).
- **Official syllabus:** [TAU syllabus system](https://www.ims.tau.ac.il/Tal/Syllabus/Syllabus_L.aspx?course=0571313701&year=2026)
- **Grading:** project 15%, final exam 85% (3h exam, self-prepared formula sheet of up to 10 pages)
- **[Moodle](https://moodle.tau.ac.il/course/view.php?id=571313701)** handles announcements, homework and submissions. This repo is for lecture content only.

The materials build on Ohad's earlier version of the course (PowerPoint decks), rewritten from scratch. The aim is a modern look, real-world examples drawn from industry and AI practice, and every chart and computation shown in **R** code.

---

## For AI agents: read this first

Read this section before you edit anything.

### Stack

| Piece | Choice |
|---|---|
| Site | Quarto website (`_quarto.yml`), deployed to GitHub Pages (`gh-pages` branch) |
| Lectures | One `.qmd` per lecture in `lectures/`. Each one renders as a notes page (`html`) **and** a slide deck (`revealjs`) |
| Code | R only (tidyverse + ggplot2). Packages pinned in `renv.lock` |
| Language | Hebrew, RTL (`lang: he`, `dir: rtl`). English technical terms in parentheses on first use |
| CI | `.github/workflows/publish.yml` renders **without R**, using the committed `_freeze/` |

### Repo map

```
_quarto.yml               site config, navbar (lecture menu lives here), footer (last-updated date)
index.qmd                 home page (course info, staff, times)
lectures.qmd              lecture schedule table, links to notes + slides
orientation.qmd           course map ("מפת הקורס"): chapter → topic → slide, with search and slide-kind filters
syllabus.qmd              syllabus summary
lectures/
  _metadata.yml           shared html + revealjs formats for every lecture
  NN-slug.qmd             one lecture → NN-slug.html + NN-slug-slides.html
  pdf/NN-slug-slides.pdf  printable slide PDF. COMMITTED, made by scripts/slides-pdf.sh
  images/                photos used in lectures. Openly licensed only (e.g. Wikimedia Commons), credited with author + licence on the slide
calculators/               online calculators ("מחשבונים אונליין" menu). Client-side JS, no R, no Shiny
  slug.qmd                page: controls + chart in a raw-HTML block, then explanation and formulas
  js/stats.js             shared helpers (seeded RNG, t quantile, simple regression), checked against R
  js/slug.js              one calculator's logic + ECharts drawing
R/setup.R                 shared ggplot theme (theme_nanas), palette (nanas_pal), seed
R/orientation.R           builds the course map from the lecture headings (# = section, ## = slide)
R/orientation-map.yml     hand-written map: chapters → topics → lecture sections
assets/styles.scss        site theme (Heebo font, RTL fixes for code/figures)
assets/slides.scss        slide theme (RTL, title slide)
_templates/               lecture-template.qmd. Not rendered (leading underscore)
scripts/slides-pdf.sh     exports rendered decks to lectures/pdf/ (decktape + local Chrome)
data/                     course datasets + data/README.md (source & licence per file)
_freeze/                  COMMITTED computation cache. CI depends on it
renv/, renv.lock          R package environment
```

### Adding a lecture

1. `cp _templates/lecture-template.qmd lectures/NN-slug.qmd` (two-digit NN, English kebab-case slug).
2. Set `title`, `subtitle` and `format.revealjs.output-file: NN-slug-slides.html`.
3. Add it to the `הרצאות` menu in `_quarto.yml` and fill in its row in `lectures.qmd` (links to the `.qmd`, the `-slides.html` and `pdf/NN-slug-slides.pdf`).
4. Render locally: `quarto render lectures/NN-slug.qmd`, or `quarto preview` while writing.
5. Export the printable PDF: `scripts/slides-pdf.sh lectures/NN-slug.qmd` (needs Chrome and Node; it reads `_site/`, so render first). Re-run it whenever the slides change.
6. Add the lecture's `#` sections to `R/orientation-map.yml` and re-render the course map (see below).
7. Commit the `.qmd`, the matching `_freeze/lectures/NN-slug/` folder **and** `lectures/pdf/NN-slug-slides.pdf`.

### The course map (`orientation.qmd`)

**Every update to the course content must include an update to the course map** (`R/orientation-map.yml` + a re-render of `orientation.qmd`). The map is how students find their way around the material, so it must never lag behind the lectures.

The map is generated from the lecture sources: every `#` heading is a section, every `##` heading a slide, and links go to the notes page (`#id`) and the deck (`-slides.html#/id`). Chapters and topics are curated in `R/orientation-map.yml`; each topic lists the sections it covers (`"NN: # heading exactly as in the .qmd"`, `"NN: intro"` for slides before the first `#`, or `"NN: all"`).

- Rendering stops with a list of any `#` section that is not on the map, so a new or renamed section must be added there.
- Each topic has `q` (a one-line question) and `explain` (a 2–4 sentence refresher shown on hover and at the top of the open topic). Inline `$math$` there supports sub/superscripts, Greek letters, `\sum` and `\sqrt{}` only (no MathJax on this page). Write a refresher for every new topic, and check existing ones when a lecture changes what it teaches.
- Slide badges (example, exercise, hand calculation, R output, summary) are guessed from the heading text in `slide_kinds()`.
- Freeze does not notice lecture changes, so re-render the map explicitly: `quarto render orientation.qmd` (a single-file render always re-executes).

### Adding an online calculator

Calculators run entirely in the browser, because the site is static (GitHub Pages) and CI has no R. Don't use Shiny or webR.

1. Add `calculators/slug.qmd` with the controls and chart container in a ```` ```{=html} ```` block. Put the `<script>` tags **at the end of the page**, after every element the script touches.
2. Put the logic in `calculators/js/slug.js`. Reuse `js/stats.js` and extend it there if you need a new distribution. Load ECharts from jsDelivr with a pinned version (`echarts@5.5.1`).
3. Verify the numbers against R before publishing: `compute()` can be `require`d in Node, so compare its output with `lm`/`predict` (or the matching R function) on the same data.
4. Chart rules still apply: palette colours from `nanas_pal`, x axis left to right (range sliders are forced LTR in `assets/styles.scss`), keep Hebrew-plus-number strings out of the canvas (put them in HTML instead), and re-colour on the light/dark toggle.
5. Add it to the `מחשבונים אונליין` menu in `_quarto.yml`. Give the page the R code that reproduces the calculation.

### Before every push to `main`

Go through this checklist every time. CI only republishes what is committed: it doesn't run R and has no browser.

1. **Render** what changed: `quarto render lectures/NN-slug.qmd`, or `quarto render` for everything.
2. **Regenerate the slide PDFs** for every lecture whose slides changed: `scripts/slides-pdf.sh lectures/NN-slug.qmd`.
   - Lectures changed since the last push: `git diff --name-only origin/main -- 'lectures/*.qmd'`.
   - If shared slide styling or setup changed (`assets/slides.scss`, `assets/mathjax-slides.html`, `lectures/_metadata.yml`, `R/setup.R`), regenerate **all** of them: `quarto render && scripts/slides-pdf.sh`.
   - A forgotten PDF fails silently: the site keeps serving the old one. Don't skip this step.
3. **Update the last-updated date** in the site footer: `website.page-footer.right` in `_quarto.yml` (`עודכן לאחרונה: DD.MM.YYYY`). Set it to the push date.
4. **Update the course map.** Every update to lecture content must include it: add new or renamed `#` sections (and new topics or chapters) to `R/orientation-map.yml`, then `quarto render orientation.qmd` and commit `R/orientation-map.yml` and `_freeze/orientation/`. Do this even if only `##` slides changed: the map lists every slide, and freeze won't refresh it on its own.
5. **Commit together:** the `.qmd`, its `_freeze/lectures/NN-slug/` folder, `lectures/pdf/NN-slug-slides.pdf` and `_quarto.yml`.

### Authoring conventions

- **Slides and notes come from the same source.** Every `##` heading starts a new slide and is also a section on the notes page. Keep slides short.
  - Longer explanations that should appear only on the notes page go in `::: {.content-hidden when-format="revealjs"}`. Don't use `when-format="html"`: Quarto counts revealjs as html, so that content would show on the slides too.
  - Content that should appear only in the slides goes in `::: {.content-visible when-format="revealjs"}`.
  - Speaker notes go in `::: notes`.
- **Dense slides:** add `{.smaller}` to the `##` heading. Put a chart chunk's output on its own slide with `#| output-location: slide`, so the code doesn't squeeze it.
- **First chunk** of every lecture: `source("../R/setup.R")` with `include: false`.
- **Charts:**
  - Use ggplot2 with the default `theme_nanas()`.
  - Use colours from `nanas_pal`. Don't hard-code new hex values.
  - Titles and subtitles are in Hebrew.
  - Axis labels can be English when they name variables.
  - The **x axis always runs left to right**: zero or the earliest time on the left, even on RTL pages. The CSS already sets figures to `direction: ltr`. Don't flip axes for RTL.
- **Examples:**
  - Prefer modern, realistic scenarios to textbook toy data: A/B tests, response times, LLM evals and AI-system experiments, operations and service data, survey data.
  - Each example should state its business or engineering question before showing any statistics.
  - Simulated data is fine. Use a fixed seed (set in `setup.R`).
- **Method lectures should follow this arc:** question → data → assumptions → method → R output → interpretation → what can go wrong. The exam stresses interpreting software output, so show the R output and explain how to read it.
- **Hand calculation still matters.** The exam includes manual computation, so the notes should keep the key formulas (as LaTeX math, never images), with a small worked example next to the R version.
- **Hebrew text:**
  - Write natural Hebrew.
  - Keep R code, function names and package names in English.
  - When an English term appears inline, wrap it as `[Kruskal–Wallis]{.en}` if bidi ordering breaks.
- **Do not** convert the old PowerPoint decks slide by slide. Their formulas are embedded as images and the examples are dated. Use them as a checklist of topics, not as source text.

### What is not in this repo

This repo is **public**. Never commit:

- exams, exam solutions, or the bank of exam questions
- student work, names, grades or any student data
- project rubrics and grading notes before they are published to students

Reference material from the previous iteration (Previous decks, past exams and solutions, project guidelines) lives **only locally**, outside the repo, in `~/Documents/statistical_analysis_course_old_materials/`. The main subfolder is `ננס/`, which has decks 1–8: one-way ANOVA, two-way ANOVA, DOE, PCA, logistic regression, non-parametric methods, time series, summary questions. Agents may read it for topic coverage but must not copy it into the repo. Put anything private in `_private/` (gitignored).

---

## Lecture plan (tentative)

This order was agreed with Avital and differs from the official syllabus order.

| # | Lecture | Recitation |
|---|---|---|
| 1 | Non-parametric methods | Non-parametric methods |
| 2 | *Cancelled. Make-up on Sun 8.11: end of regression + lecture 4* | Probability distributions review |
| 3 | Multiple linear regression | Simple + multiple regression |
| 4 | One-way ANOVA, incl. assumptions, Welch, power, one-way random effects (Sun 8.11 make-up) | accordingly |
| 5 | Contrasts, multiple comparisons (Duncan, Tukey HSD), Kruskal–Wallis, median contrasts (Mon 9.11, opens with a recap of 4 plus the parts of 4 not reached: assumption checks, unequal variances, random effects, effect size) | accordingly |
| 6 | Duncan (completed from 5), Tukey HSD, Kruskal–Wallis, median contrasts, then two-way ANOVA: interaction, blocks, random effects, nested (Mon 16.11) | accordingly |
| 7 | Two-way ANOVA completed from 6 (model, hand calculation, simple effects, blocks, random effects, nested), end-to-end exam-style exercise (audiobook pricing by genre: log transform, one-way, Tukey, two-way, regression, confounding) (Mon 23.11). Logistic regression moved to 8 to fit ~60–65 slides per 3h; if time remains, continue in the lecture 8 deck | accordingly |
| 8 | Logistic regression part 1 (odds, logit, two-point exercise, OR, MLE, `glm()` output via `summary()`, deviance test, moved from 7; exam-style churn exercise with several predictors and a partial deviance test; spare classification slides: confusion matrix, sensitivity/specificity, precision–recall, ROC/AUC, fraud exercise) and part 2 (multiple predictors, partial deviance test, classification; not written yet) (Mon 30.11) | accordingly |
| 9 | PCA: covariance/correlation, eigen-decomposition (2×2 by hand), `prcomp()` output, scree plot and stopping rules, biplot, scaling, loadings and communality, prediction from percentiles and from partial observations; exam-style exercise. Simplified to an intuitive level: derivations (Lagrange, full factor model Σ = LL′ + Ψ) are notes-only (Mon 7.12) | accordingly |
| 10 | Design of experiments, all examples on 3D printing (warping, surface roughness, hook strength): why factorial vs one-factor-at-a-time, 2² by hand with a contrasts reminder and explicit orthogonality (sign table, column products, A² = I), SS from contrasts, ±1 regression, 2³ and 2^k formulas, single replicate (pooling, normal plot of effects, projection), one exam-style exercise (2² by hand). Starts Mon 14.12 after the end of PCA | accordingly |
| 11 | Fractional factorials 2^(k-1) and 2^(k-p), moved from 10 (`11-fractional-factorial.qmd`): recap of 2^k, generators, defining relation, aliases, fold-over, resolution, hook-strength example, exam-style exercise (Mon 21.12). Time series starts in the rest of the session | accordingly |
| 11–12 | Time series & forecasting (the buffer lecture was given up to make room) | accordingly |
| 13 | Exam review | accordingly |
| TBD | | Lab: data visualization (content and date still under discussion) |
| TBD | | Lab: working with GitHub (content and date still under discussion) |

### Open design questions

These were raised in planning and are not decided yet. Don't assume an answer.

- How much to shift from hand calculation toward model choice, assumption checks, interpretation and critique of output (including AI-generated analyses).
- AI policy for the project and homework.
- Whether to add simulation-based methods (permutation tests, bootstrap) as a bridge between parametric and non-parametric.
- Whether forecasting stays classical (Brown / Holt / Winters) or adds train/test, ARIMA and forecast evaluation.
- Project: shared dataset vs. student-chosen, whether to require GitHub submission, and which methods are allowed.

---

## Working locally

Requirements: [Quarto](https://quarto.org) ≥ 1.9 and R ≥ 4.5.

```bash
git clone git@github.com:adisarid/nanas-tau.git
cd nanas-tau
Rscript -e 'renv::restore()'     # install pinned packages
quarto preview                   # live preview at localhost
quarto render                    # full render to _site/
```

If you add a package, run `renv::snapshot()` and commit `renv.lock`.

**Publishing.** Pushing to `main` triggers the GitHub Action, which republishes the site. CI does not run R, so always render locally and commit `_freeze/` together with your `.qmd` changes. If you forget, the CI render fails. CI also has no browser, so the slide PDFs in `lectures/pdf/` are regenerated locally (`scripts/slides-pdf.sh`) and committed; if you forget, the site serves a stale PDF without any error. Follow the checklist in [Before every push to `main`](#before-every-push-to-main) above.

## Licence

Text and slides: [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Code: MIT.

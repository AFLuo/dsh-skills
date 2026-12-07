---
name: pdf-paper-review
description: Use when the user points at a PDF paper to read, summarize, or peer-review it (审稿, 论文评审, "review this PDF", "read this paper"), or asks to quote its equations, tables, or figures. Extracts the text layer with pdf2txt.py, then enforces the two-source rule before anything is quoted, and writes the review in the house format.
whenToUse: A .pdf is named and the task is reading/reviewing it rather than editing it; also when a claim in a paper must be verified against its own equations or numbers.
---

# Reading and reviewing a PDF paper

## Step 0 — extract, do not build

Never hand-roll a PDF text extractor. Run the installed tool:

```powershell
& python "$env:USERPROFILE\.dsh\bin\pdf2txt.py" "<the.pdf>" --drop-digit-lines
```

```sh
python "$HOME/.dsh/bin/pdf2txt.py" "<the.pdf>" --drop-digit-lines
```

It writes `_extracted.txt` beside the PDF and prints pages, size, and any page whose text layer is
empty. If the script is missing, run the installer from `github.com/AFLuo/dsh-skills`
(`install.ps1` / `install.sh`) instead of writing a replacement.

Flags:

| flag | when |
|---|---|
| `--drop-digit-lines` | default for IEEE/Atypon proofs: removes marginal line numbers that otherwise break every paragraph |
| `--pages 5-17` | after the cover pages, or when only the body matters |
| `--dehyphenate` | grep-friendly copy; do not use when you need literal line breaks |
| `--md` | camera-ready / arXiv PDFs **without** line numbers only |

If it reports image-only pages (text layer < 40 chars), skip text for those pages and render them
instead — a scanned proof is read visually, not extracted.

## Step 1 — the two-source rule

Text is cheap and images are ~20× the tokens, so split the work:

1. **Prose, numbers, citations** come from `_extracted.txt`.
2. **Any equation, algorithm box, table, or figure you intend to quote or judge** must be checked
   against a page render (`office_render` with `pages=[n1, n2, ...]`, dpi 120–150; PDFs are
   supported directly).

Never publish a formula taken only from the text layer: sub/superscripts are reordered by every
extractor (`zˆ︁j(r)` is not `\hat z_j^{(r)}`), and symbols silently change (`ε` vs `ϵ`, `σ_i` vs
`σ_i^2`). If you cannot render the page, say the formula is unverified.

## Step 2 — find the real page numbers

Atypon/IEEE proofs: PDF p.1 cover, p.2 additional info, p.3 scope statement, p.4 "Files for peer
review", so **manuscript page = PDF page − 4**; confirm against the footer `Page N of 17` and cite
sections/equations rather than pages when possible.

## Step 3 — read like a reviewer, not a summarizer

- Read the abstract, then the contributions list, then check whether §IV–§VI actually deliver them.
  Note the gap explicitly.
- Recompute **every closed form** with the paper's own parameter values. This is where most errors
  are: sign, exponent, an endpoint case, a coefficient that does not cancel.
- Evaluate **every stated bound** at the paper's parameters. A bound that exceeds 1 (or the dynamic
  range of the quantity) is vacuous — say so with the arithmetic.
- Check counting/accounting: how many releases, how many budgets, composition over repeated
  queries, expected vs ex-post budget.
- Check **definition vs theorem**: does the theorem prove the object the definition defines, or a
  weaker object with a probability attached?
- Check figure axes against captions and text; check equations against the algorithm listing for
  symbol drift; check that tables exist at all.
- Ask whether an empirical delta is larger than run-to-run noise; absent confidence intervals,
  assume it is not.
- Separate what is real from what is simulated in "real-data" evaluations.

## Step 4 — write the review

Mirror the house format (a working example is `review.md` in a past paper folder):

0. Bottom line + recommendation, with the decisive numbers in the first paragraph
1. Summary of the submission (model, privacy notion, contracts, experimental setup)
2. Strengths — specific, with equation numbers, not flattery
3. Major issues, each: claim → what is actually proved → numeric evidence → concrete fix
4. Section-by-section comments (abstract … conclusion)
5. Table of mathematical/notational/typographical defects
6. Questions to the authors
7. Reproducibility gaps
8. Required revisions, priority-ordered
9. Assessment table (originality / soundness / significance / clarity / reproducibility)

Formulas in the review follow the LaTeX rendering rule of the workspace.

## Hygiene

- Keep scratch dumps in the system temp directory, not in the review folder. The folder's
  artifacts are `_extracted.txt` and `review.md`.
- Do not modify the PDF. Do not edit the authors' files.
- Re-running `pdf2txt.py` is idempotent; regenerating `_extracted.txt` is safe.

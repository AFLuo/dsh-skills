---
name: pdf-read
description: Use when a task needs the content of a PDF file — reading it, summarizing it, answering questions from it, or quoting its text, equations, tables or figures. Extracts the text layer with pdf2txt.py, then requires a page render before any formula or table is quoted.
whenToUse: A .pdf is named and you must know what is in it; also when a specific equation, table or figure from a PDF has to be reproduced exactly.
---

# Reading a PDF

## Step 0 — extract, do not build

Never hand-roll a PDF text extractor. Run the installed tool:

```powershell
& python "$env:USERPROFILE\.dsh\bin\pdf2txt.py" "<the.pdf>" --drop-digit-lines
```

```sh
python "$HOME/.dsh/bin/pdf2txt.py" "<the.pdf>" --drop-digit-lines
```

It writes `_extracted.txt` beside the PDF and prints pages, size, and any page whose text layer is
empty. If the script is missing, run the installer from `github.com/AFLuo/dsh-skills` instead of
writing a replacement.

| flag | when |
|---|---|
| `--drop-digit-lines` | default for IEEE/Atypon proofs: removes marginal line numbers that otherwise break every paragraph |
| `--pages 5-17` | after the cover pages, or when only part of the document matters |
| `--dehyphenate` | grep-friendly copy; not when you need literal line breaks |
| `--md` | camera-ready / arXiv PDFs **without** line numbers only |

## Step 1 — text is for prose, renders are for structure

1. **Prose, numbers, citations** come from `_extracted.txt`.
2. **Any equation, algorithm box, table or figure you will quote or reason about** must be checked
   against a page render (`office_render`, `pages=[n1, n2, ...]`, dpi 120–150; PDFs are supported
   directly).

Text layers reorder sub/superscripts (`zˆ︁j(r)` is not `\hat z_j^{(r)}`), drop the column/row
structure of tables, and change symbols silently (`ε` vs `ϵ`, `σ_i` vs `σ_i^2`). A quoted formula
taken only from the text layer is a guess. If a page cannot be rendered, say the formula is
unverified rather than reconstructing it.

## Step 2 — page numbers in proofs

Atypon/IEEE proofs carry four front pages (cover, additional information, scope statement, "files
for peer review"), so **manuscript page = PDF page − 4**. Confirm against the footer `Page N of 17`,
and cite sections and equation numbers rather than pages when you report anything back.

## Step 3 — when the text layer fails

- The script prints `image-only or nearly empty text layer on page(s): …` → render those pages and
  read them visually.
- Math-heavy pages often extract as fragments (`zˆ︁j`, `∑︁n`, lone bracket lines). Render instead of
  reconstructing.
- Tables usually collapse into one value per line; render the page for any table you need.

## Step 4 — coverage and hygiene

- Long papers: read the abstract and the contributions list first, then the sections that matter,
  one at a time, instead of holding the whole document in view.
- Quote verbatim only what you verified against a render.
- Keep scratch dumps in the system temp directory, not next to the PDF; do not modify the PDF.
- Re-running `pdf2txt.py` is idempotent; regenerating `_extracted.txt` is safe.

#!/usr/bin/env python3
"""pdf2txt.py - extract a paper's text layer (and optionally layout-aware Markdown).

Why: reviewing a PDF wants cheap, greppable *text* first, and page renders only
for the pages whose equations, algorithms, tables or figures you will quote.
This script does the cheap half; render the rest with the harness renderer.

Usage
-----
    python pdf2txt.py FILE.pdf                  # -> _extracted.txt beside FILE.pdf
    python pdf2txt.py FILE.pdf --md             # also _extracted.md (pymupdf4llm)
    python pdf2txt.py FILE.pdf --out work.txt
    python pdf2txt.py FILE.pdf --pages 5-17     # subset, 1-based, "5-17" or "1,3,5-7"
    python pdf2txt.py FILE.pdf --dehyphenate    # join "encour-\\naging"
    python pdf2txt.py FILE.pdf --drop-digit-lines   # IEEE proofs with marginal line numbers
    python pdf2txt.py DIR                       # the single *.pdf inside DIR

Notes
-----
* Reading order follows the PDF content stream, which is column-consistent for
  two-column IEEE proofs. Do NOT pass sort=True: it interleaves the columns.
* Sub/superscripts are reordered by every text extractor. Never quote an
  equation from this output; verify it against a page render.
* Pages with an almost empty text layer are reported as image-only, so you know
  to render them instead of trusting the text.
* --md needs a PDF without marginal line numbers; layout engines fold those into
  the prose. For line-numbered proofs use --drop-digit-lines on the text output.
"""
from __future__ import annotations

import argparse
import os
import re
import sys


def open_pdf(path: str):
    try:
        import pymupdf as fitz  # PyMuPDF >= 1.24 preferred name
    except ImportError:  # pragma: no cover
        import fitz
    return fitz.open(path)


def parse_pages(spec: str | None, total: int) -> list[int]:
    """1-based page spec -> sorted 0-based indices."""
    if not spec:
        return list(range(total))
    out: set[int] = set()
    for part in spec.replace(" ", "").split(","):
        if not part:
            continue
        if "-" in part:
            a, b = part.split("-", 1)
            lo, hi = int(a), int(b)
        else:
            lo = hi = int(part)
        lo, hi = max(1, lo), min(total, hi)
        out.update(range(lo - 1, hi))
    if not out:
        raise SystemExit(f"error: --pages {spec!r} selected no page of {total}")
    return sorted(out)


def dehyphenate(text: str) -> str:
    """Join soft line breaks: 'encour-\\naging' -> 'encouraging'."""
    return re.sub(r"(?<=[A-Za-z])-\n(?=[a-z])", "", text)


def resolve_target(arg: str) -> str:
    if os.path.isdir(arg):
        pdfs = [p for p in sorted(os.listdir(arg)) if p.lower().endswith(".pdf")]
        if len(pdfs) != 1:
            raise SystemExit(
                f"error: {arg} contains {len(pdfs)} PDFs; pass the file explicitly"
            )
        return os.path.join(arg, pdfs[0])
    if not os.path.isfile(arg):
        raise SystemExit(f"error: no such file: {arg}")
    return arg


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(
        description="Extract a PDF text layer for review work.",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=__doc__,
    )
    ap.add_argument("pdf", help="PDF file, or a directory holding exactly one")
    ap.add_argument("--out", help="output .txt path (default: _extracted.txt beside the PDF)")
    ap.add_argument("--md", action="store_true", help="also write layout-aware Markdown")
    ap.add_argument("--pages", help='1-based subset, e.g. "5-17" or "1,3,5-7"')
    ap.add_argument("--dehyphenate", action="store_true", help="join hyphenated line breaks")
    ap.add_argument(
        "--drop-digit-lines",
        action="store_true",
        help="drop lines that are only digits (marginal line numbers of IEEE proofs)",
    )
    ap.add_argument("--quiet", action="store_true", help="suppress the per-page summary")
    args = ap.parse_args(argv)

    pdf = resolve_target(args.pdf)
    doc = open_pdf(pdf)
    total = doc.page_count
    indices = parse_pages(args.pages, total)

    out_txt = args.out or os.path.join(os.path.dirname(pdf) or ".", "_extracted.txt")

    chunks: list[str] = []
    sizes: list[tuple[int, int]] = []
    for i in indices:
        text = doc[i].get_text("text")
        if args.dehyphenate:
            text = dehyphenate(text)
        lines = [ln.rstrip() for ln in text.splitlines()]
        if args.drop_digit_lines:
            lines = [ln for ln in lines if not re.fullmatch(r"\s*\d{1,3}\s*", ln)]
        body = "\n".join(lines)
        body = re.sub(r"\n{4,}", "\n\n\n", body).strip()
        sizes.append((i + 1, len(body)))
        chunks.append(f"\n===== PAGE {i + 1} =====\n{body}\n")

    payload = "".join(chunks).lstrip("\n")
    with open(out_txt, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(payload)

    md_path = None
    if args.md:
        md_path = os.path.splitext(out_txt)[0] + ".md"
        try:
            import pymupdf4llm

            pages = list(indices) if args.pages else None
            md = pymupdf4llm.to_markdown(doc, pages=pages)
            with open(md_path, "w", encoding="utf-8", newline="\n") as fh:
                fh.write(md)
        except Exception as exc:  # pragma: no cover - optional dependency
            md_path = None
            print(f"warning: Markdown export failed ({exc}); text output is unaffected",
                  file=sys.stderr)

    empty = [p for p, n in sizes if n < 40]
    if not args.quiet:
        print(f"file    : {pdf}")
        print(f"pages   : {len(indices)} of {total}"
              + (f" (selected {args.pages})" if args.pages else ""))
        print(f"text    : {out_txt} ({os.path.getsize(out_txt)} bytes, "
              f"{len(payload)} chars)")
        if md_path:
            print(f"markdown: {md_path} ({os.path.getsize(md_path)} bytes)")
        if empty:
            print("image-only or nearly empty text layer on page(s): "
                  + ", ".join(map(str, empty)))
            print("  -> render those pages (office_render) instead of trusting the text")
        print(f"chars/page: {min((n for _, n in sizes), default=0)}"
              f" .. {max((n for _, n in sizes), default=0)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

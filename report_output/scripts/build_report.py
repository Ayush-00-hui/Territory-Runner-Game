import os
import sys
import subprocess
import time
import re
import pymupdf as fitz

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from docx_helpers import (
    init_reference_doc, reset_registries,
    start_front_roman_section, start_main_arabic_section,
    HEADING_REGISTRY, FIGURE_REGISTRY, TABLE_REGISTRY
)
from content_front_ch1_3 import (
    build_front_unnumbered, build_front_roman_intro,
    build_dynamic_lists_section1, build_chapters_1_to_3
)
from content_ch4_5 import build_chapters_4_and_5
from content_ch6_9 import build_chapters_6_to_9
from content_appendices import build_appendices

OUT_DIR = os.path.abspath('report_output')
FINAL_DOCX = os.path.join(OUT_DIR, 'Territory_Runner_Humanized_Report.docx')
FINAL_PDF = os.path.join(OUT_DIR, 'Territory_Runner_Humanized_Report.pdf')
TEMP_PDF = os.path.join(OUT_DIR, 'temp_pass1.pdf')


def export_pdf_via_word(docx_path, pdf_path):
    """Exports DOCX to PDF using local Microsoft Word COM automation."""
    docx_abs = os.path.abspath(docx_path)
    pdf_abs = os.path.abspath(pdf_path)
    ps_script = f'''
$word = New-Object -ComObject Word.Application
$word.Visible = $false
$word.DisplayAlerts = 0
try {{
    $doc = $word.Documents.Open("{docx_abs}", $false, $true)
    $doc.Repaginate()
    foreach ($f in $doc.Fields) {{ $f.Update() | Out-Null }}
    $doc.SaveAs([ref]"{pdf_abs}", [ref]17)
    $doc.Close([ref]$false)
}} finally {{
    $word.Quit()
    [System.Runtime.Interopservices.Marshal]::ReleaseComObject($word) | Out-Null
}}
'''
    res = subprocess.run(
        ['powershell', '-NoProfile', '-Command', ps_script],
        capture_output=True, text=True, timeout=180
    )
    if res.returncode != 0:
        raise RuntimeError(f'Word COM export failed: {res.stderr}\n{res.stdout}')


def build_docx_with_maps(toc_map=None, fig_map=None, tbl_map=None, out_path=FINAL_DOCX):
    reset_registries()
    doc = init_reference_doc()

    # Section 0: Cover, Declaration, Approval, PIET Certificate (no page numbers)
    build_front_unnumbered(doc)

    # Section 1: Roman front matter (i, ii, ...)
    start_front_roman_section(doc)
    build_front_roman_intro(doc)

    # Temporarily collect registries on a dummy pass if not passed, or use supplied maps
    # First build Section 2 in memory or pass placeholder lists, we populate lists using prev pass!
    dummy_toc = toc_map or []
    dummy_figs = fig_map or []
    dummy_tbls = tbl_map or []
    build_dynamic_lists_section1(doc, dummy_toc, dummy_figs, dummy_tbls)

    # Section 2: Decimal pages starting at 1
    start_main_arabic_section(doc)
    build_chapters_1_to_3(doc)
    build_chapters_4_and_5(doc)
    build_chapters_6_to_9(doc)
    build_appendices(doc)

    doc.save(out_path)
    return list(HEADING_REGISTRY), list(FIGURE_REGISTRY), list(TABLE_REGISTRY)


def extract_page_numbers(pdf_path, headings, figures, tables):
    """Finds actual printed page numbers for headings, figures, and tables in Section 2."""
    pdf = fitz.open(pdf_path)
    pages_text = [page.get_text('text') for page in pdf]
    total_pages = len(pdf)

    # Locate PDF index (0-based) where CHAPTER 1 body starts (skipping TOC on Section 1 pages!)
    ch1_idx = None
    for idx, txt in enumerate(pages_text):
        norm = ' '.join(txt.split())
        if 'CHAPTER 1: INTRODUCTION AND PROBLEM DEFINITION' in norm and 'Over the last decade' in norm:
            ch1_idx = idx
            break
    if ch1_idx is None:
        # Fallback: find the last occurrence of LIST OF TABLES and start searching after it
        lot_idx = 0
        for idx, txt in enumerate(pages_text):
            if 'LIST OF TABLES' in ' '.join(txt.split()):
                lot_idx = idx
        for idx in range(lot_idx + 1, total_pages):
            if 'CHAPTER 1: INTRODUCTION AND PROBLEM DEFINITION' in ' '.join(pages_text[idx].split()):
                ch1_idx = idx
                break
    if ch1_idx is None:
        ch1_idx = 0

    def _norm(s):
        return re.sub(r'-\s+', '-', ' '.join(s.split())).lower()

    def find_arabic_page(needle, min_idx):
        norm_needle = _norm(needle)
        for idx in range(min_idx, total_pages):
            norm_page = _norm(pages_text[idx])
            if norm_needle in norm_page:
                return str(idx - ch1_idx + 1), idx
        return str(min_idx - ch1_idx + 1), min_idx

    toc_entries = []
    cur_idx = ch1_idx
    for lvl, title in headings:
        pg_str, found_idx = find_arabic_page(title, cur_idx)
        cur_idx = max(cur_idx, found_idx)
        toc_entries.append((lvl == 'H1', title, pg_str))

    fig_entries = []
    cur_idx = ch1_idx
    for fid, ftitle in figures:
        needle = f'{fid}:'
        pg_str, found_idx = find_arabic_page(needle, ch1_idx)
        fig_entries.append((fid, ftitle, pg_str))

    tbl_entries = []
    for tid, ttitle in tables:
        needle = f'{tid}:'
        pg_str, found_idx = find_arabic_page(needle, ch1_idx)
        tbl_entries.append((tid, ttitle, pg_str))

    pdf.close()
    return total_pages, ch1_idx, toc_entries, fig_entries, tbl_entries


def main():
    print('Pass 1: Building baseline DOCX with placeholder TOC/Lists...')
    headings, figures, tables = build_docx_with_maps(
        toc_map=[(True, 'Placeholder', '1')],
        fig_map=[('Figure 1.1', 'Placeholder', '1')],
        tbl_map=[('Table 2.1', 'Placeholder', '1')],
        out_path=FINAL_DOCX
    )
    print(f'Registered {len(headings)} headings, {len(figures)} figures, {len(tables)} tables.')

    print('Pass 1: Exporting temporary PDF via Word COM...')
    export_pdf_via_word(FINAL_DOCX, TEMP_PDF)
    total_p1, ch1_idx1, toc1, fig1, tbl1 = extract_page_numbers(TEMP_PDF, headings, figures, tables)
    print(f'Pass 1 PDF Total Pages: {total_p1} (Section 2 starts at physical page {ch1_idx1 + 1})')

    print('Pass 2: Rebuilding DOCX with Pass-1 TOC, List of Figures, List of Tables...')
    build_docx_with_maps(toc_map=toc1, fig_map=fig1, tbl_map=tbl1, out_path=FINAL_DOCX)
    export_pdf_via_word(FINAL_DOCX, FINAL_PDF)

    # Verify if TOC insertion changed length & re-sync once if needed
    total_p2, ch1_idx2, toc2, fig2, tbl2 = extract_page_numbers(FINAL_PDF, headings, figures, tables)
    if toc2 != toc1 or fig2 != fig1 or tbl2 != tbl1:
        print('TOC/List size shifted layout cleanly; running Pass 3 alignment...')
        build_docx_with_maps(toc_map=toc2, fig_map=fig2, tbl_map=tbl2, out_path=FINAL_DOCX)
        export_pdf_via_word(FINAL_DOCX, FINAL_PDF)
        total_p2, ch1_idx2, toc2, fig2, tbl2 = extract_page_numbers(FINAL_PDF, headings, figures, tables)

    if os.path.exists(TEMP_PDF):
        os.remove(TEMP_PDF)

    pdf = fitz.open(FINAL_PDF)
    words = sum(len(p.get_text().split()) for p in pdf)
    pdf.close()
    print(f'FINAL PDF READY: {FINAL_PDF}')
    print(f'Total Pages: {total_p2} | Section 0+1 Pages: {ch1_idx2} | Section 2 Main Body Pages: {total_p2 - ch1_idx2} | Total Words: {words}')


if __name__ == '__main__':
    main()

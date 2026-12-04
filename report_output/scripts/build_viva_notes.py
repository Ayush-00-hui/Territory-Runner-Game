import os
import re
import subprocess
import pymupdf as fitz
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import qn, nsdecls

OUT_DIR = os.path.abspath('report_output')
MD_PATH = os.path.join(OUT_DIR, 'Territory_Runner_Viva_Notes.md')
DOCX_PATH = os.path.join(OUT_DIR, 'Territory_Runner_Viva_Notes.docx')
PDF_PATH = os.path.join(OUT_DIR, 'Territory_Runner_Viva_Notes.pdf')

PRIMARY = RGBColor(0x1B, 0x36, 0x5D)   # Deep Navy
ACCENT = RGBColor(0x2E, 0x5E, 0x3A)    # Calm Moss Accent
MUTED = RGBColor(0x4A, 0x55, 0x68)
DARK = RGBColor(0x1A, 0x20, 0x2C)


def _shade_cell(cell, hex_fill):
    tcPr = cell._tc.get_or_add_tcPr()
    tcPr.append(parse_xml(f'<w:shd {nsdecls("w")} w:fill="{hex_fill}"/>'))


def _set_cell_margins(cell, top=55, bottom=55, left=85, right=85):
    tcPr = cell._tc.get_or_add_tcPr()
    tcPr.append(parse_xml(
        f'<w:tcMar {nsdecls("w")}>'
        f'<w:top w:w="{top}" w:type="dxa"/><w:bottom w:w="{bottom}" w:type="dxa"/>'
        f'<w:left w:w="{left}" w:type="dxa"/><w:right w:w="{right}" w:type="dxa"/>'
        '</w:tcMar>'
    ))


def _cell_w_dxa(cell, dxa):
    tcPr = cell._tc.get_or_add_tcPr()
    for el in list(tcPr):
        if el.tag.endswith('tcW'):
            tcPr.remove(el)
    w = OxmlElement('w:tcW')
    w.set(qn('w:w'), str(dxa))
    w.set(qn('w:type'), 'dxa')
    tcPr.append(w)


def _emit_segments(p, txt, font_name, size, bold, italic, color):
    for st in re.split(r'(`[^`]+`)', txt):
        if not st:
            continue
        is_code = st.startswith('`') and st.endswith('`') and len(st) >= 2
        r = p.add_run(st[1:-1] if is_code else st)
        r.font.name = 'Consolas' if is_code else font_name
        r.font.size = Pt(max(8.5, size - 0.8) if is_code else size)
        r.font.bold = bold
        r.font.italic = italic
        r.font.color.rgb = RGBColor(0x1E, 0x3A, 0x5F) if is_code else color


def add_rich_text(p, text, font_name='Calibri', size=10.5, bold=False, italic=False, color=DARK):
    tokens = re.split(r'(\*\*[^*]+\*\*|\*[^\s*][^*]*[^\s*]\*)', text)
    for tok in tokens:
        if not tok:
            continue
        if tok.startswith('**') and tok.endswith('**'):
            _emit_segments(p, tok[2:-2], font_name, size, True, italic, color)
        elif tok.startswith('*') and tok.endswith('*'):
            _emit_segments(p, tok[1:-1], font_name, size, bold, True, color)
        else:
            _emit_segments(p, tok, font_name, size, bold, italic, color)


def add_callout_box(doc, label, lines, fill_hex='F1F5F9', border_hex='1B365D'):
    tbl = doc.add_table(rows=1, cols=1)
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    tbl.autofit = False
    w_dxa = int(6.90 * 1440)
    tbl._tbl.tblPr.append(parse_xml(f'<w:tblW {nsdecls("w")} w:w="{w_dxa}" w:type="dxa"/>'))
    tbl._tbl.tblPr.append(parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        f'<w:left w:val="single" w:sz="24" w:color="{border_hex}"/>'
        '<w:top w:val="none"/><w:right w:val="none"/><w:bottom w:val="none"/>'
        '</w:tblBorders>'
    ))
    tbl.rows[0]._tr.get_or_add_trPr().append(OxmlElement('w:cantSplit'))
    cell = tbl.rows[0].cells[0]
    _cell_w_dxa(cell, w_dxa)
    _shade_cell(cell, fill_hex)
    _set_cell_margins(cell, top=75, bottom=75, left=140, right=120)

    # Split cleanly at explicit '\n' lines so metadata & Teacher/Smart Reply stack cleanly
    chunks = []
    cur = []
    for item in lines:
        if item == '\n':
            if cur:
                chunks.append(' '.join(cur))
                cur = []
        else:
            cur.append(item)
    if cur:
        chunks.append(' '.join(cur))

    for idx_c, ch in enumerate(chunks):
        p = cell.paragraphs[0] if idx_c == 0 else cell.add_paragraph()
        p.paragraph_format.space_before = Pt(2 if idx_c > 0 else 0)
        p.paragraph_format.space_after = Pt(2)
        p.paragraph_format.line_spacing = 1.14
        if idx_c == 0 and label:
            add_rich_text(p, f'**{label}**  ', size=10.0, color=PRIMARY)
        add_rich_text(p, ch, size=9.8, color=DARK)

    sp = doc.add_paragraph()
    sp.paragraph_format.space_before = Pt(0)
    sp.paragraph_format.space_after = Pt(0)
    sp.paragraph_format.line_spacing = Pt(4)
    sp.add_run().font.size = Pt(4)


def add_table(doc, headers, rows):
    tbl = doc.add_table(rows=len(rows) + 1, cols=len(headers))
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    tbl.autofit = False
    total_dxa = int(6.90 * 1440)
    tbl._tbl.tblPr.append(parse_xml(f'<w:tblW {nsdecls("w")} w:w="{total_dxa}" w:type="dxa"/>'))
    tbl._tbl.tblPr.append(parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        '<w:top w:val="single" w:sz="8" w:color="1B365D"/>'
        '<w:bottom w:val="single" w:sz="8" w:color="1B365D"/>'
        '<w:insideH w:val="single" w:sz="4" w:color="CBD5E1"/>'
        '<w:left w:val="none"/><w:right w:val="none"/><w:insideV w:val="none"/>'
        '</w:tblBorders>'
    ))

    if len(headers) == 3:
        ratios = [0.24, 0.34, 0.42]
    elif len(headers) == 2:
        ratios = [0.35, 0.65]
    else:
        ratios = [1.0 / len(headers)] * len(headers)
    widths = [int(total_dxa * r) for r in ratios]
    widths[-1] += total_dxa - sum(widths)

    hdr = tbl.rows[0]
    hdr._tr.get_or_add_trPr().append(OxmlElement('w:tblHeader'))
    hdr._tr.get_or_add_trPr().append(OxmlElement('w:cantSplit'))
    for j, h in enumerate(headers):
        c = hdr.cells[j]
        _cell_w_dxa(c, widths[j])
        _shade_cell(c, '1B365D')
        _set_cell_margins(c, top=65, bottom=65, left=80, right=80)
        p = c.paragraphs[0]
        p.paragraph_format.space_after = Pt(0)
        add_rich_text(p, h, size=9.5, bold=True, color=RGBColor(0xFF, 0xFF, 0xFF))

    for i, rdata in enumerate(rows):
        row = tbl.rows[i + 1]
        row._tr.get_or_add_trPr().append(OxmlElement('w:cantSplit'))
        fill = 'F8FAFC' if i % 2 == 1 else 'FFFFFF'
        for j, val in enumerate(rdata):
            c = row.cells[j]
            _cell_w_dxa(c, widths[j])
            _shade_cell(c, fill)
            _set_cell_margins(c, top=55, bottom=55, left=80, right=80)
            p = c.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.12
            add_rich_text(p, val, size=9.2, color=DARK)

    sp = doc.add_paragraph()
    sp.paragraph_format.space_after = Pt(3)


def add_footer_page_nums(section):
    footer = section.footer
    p = footer.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r1 = p.add_run('Territory Runner — Viva Notes & Examiner Counter-Questions   |   Page ')
    r1.font.name = 'Calibri'; r1.font.size = Pt(8.5); r1.font.color.rgb = MUTED
    fld = OxmlElement('w:fldSimple')
    fld.set(qn('w:instr'), 'PAGE')
    p._p.append(fld)


def build_viva_notes():
    with open(MD_PATH, 'r', encoding='utf-8') as f:
        lines = [ln.rstrip('\n') for ln in f]

    doc = Document()
    sec = doc.sections[0]
    sec.page_width = Inches(8.50)
    sec.page_height = Inches(11.00)
    sec.top_margin = Inches(0.58)
    sec.bottom_margin = Inches(0.58)
    sec.left_margin = Inches(0.78)
    sec.right_margin = Inches(0.78)
    add_footer_page_nums(sec)

    normal = doc.styles['Normal']
    normal.font.name = 'Calibri'
    normal.font.size = Pt(10.2)

    i = 0
    while i < len(lines):
        ln = lines[i].strip()
        if not ln or ln == '---':
            i += 1
            continue

        if ln.startswith('# '):
            p = doc.add_paragraph()
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT
            p.paragraph_format.space_before = Pt(0)
            p.paragraph_format.space_after = Pt(3)
            r = p.add_run(ln[2:].strip())
            r.font.name = 'Calibri'; r.font.size = Pt(18); r.font.bold = True; r.font.color.rgb = PRIMARY
            i += 1
            continue

        if ln.startswith('## '):
            p = doc.add_paragraph()
            p.paragraph_format.space_before = Pt(10)
            p.paragraph_format.space_after = Pt(3)
            p.paragraph_format.keep_with_next = True
            p._p.get_or_add_pPr().append(parse_xml(
                f'<w:pBdr {nsdecls("w")}><w:bottom w:val="single" w:sz="6" w:space="2" w:color="CBD5E1"/></w:pBdr>'
            ))
            r = p.add_run(ln[3:].strip())
            r.font.name = 'Calibri'; r.font.size = Pt(13); r.font.bold = True; r.font.color.rgb = PRIMARY
            i += 1
            continue

        if ln.startswith('### '):
            p = doc.add_paragraph()
            p.paragraph_format.space_before = Pt(7)
            p.paragraph_format.space_after = Pt(2)
            p.paragraph_format.keep_with_next = True
            r = p.add_run(ln[4:].strip())
            r.font.name = 'Calibri'; r.font.size = Pt(11); r.font.bold = True; r.font.color.rgb = ACCENT
            i += 1
            continue

        # Blockquote / Counter-Question / Callout block
        if ln.startswith('> '):
            bq = []
            while i < len(lines) and lines[i].strip().startswith('> '):
                bq.append(lines[i].strip()[2:].strip())
                bq.append('\n')
                i += 1
            if bq and bq[-1] == '\n':
                bq.pop()
            # Check if immediately followed by "**Smart Reply:**" paragraph
            next_txt = lines[i].strip() if i < len(lines) else ''
            if next_txt.startswith('**Smart Reply:**'):
                add_callout_box(doc, '', bq + ['\n', next_txt], fill_hex='F0F7F4', border_hex='2E5E3A')
                i += 1
            else:
                add_callout_box(doc, '', bq, fill_hex='EFF6FF', border_hex='1B365D')
            continue

        # Markdown Table
        if ln.startswith('|') and i + 1 < len(lines) and lines[i + 1].strip().startswith('|') and '---' in lines[i + 1]:
            headers = [c.strip() for c in ln.strip('|').split('|')]
            i += 2
            rows = []
            while i < len(lines) and lines[i].strip().startswith('|'):
                rows.append([c.strip() for c in lines[i].strip('|').split('|')])
                i += 1
            add_table(doc, headers, rows)
            continue

        # Bulleted or numbered item
        m_num = re.match(r'^(\d+)\.\s+(.*)$', ln)
        if ln.startswith('- ') or m_num:
            prefix = f'{m_num.group(1)}.' if m_num else '•'
            body = m_num.group(2) if m_num else ln[2:]
            # Collapse Q&A continuation line ("**A:** ...") if next line immediately belongs to it
            p = doc.add_paragraph()
            p.paragraph_format.left_indent = Inches(0.24)
            p.paragraph_format.first_line_indent = Inches(-0.16)
            p.paragraph_format.space_before = Pt(0)
            p.paragraph_format.space_after = Pt(2.5)
            p.paragraph_format.line_spacing = 1.13
            rp = p.add_run(prefix + ' ')
            rp.font.name = 'Calibri'; rp.font.size = Pt(10.0); rp.font.bold = True; rp.font.color.rgb = PRIMARY
            add_rich_text(p, body, size=10.0)
            if i + 1 < len(lines) and lines[i + 1].startswith('  '):
                p.paragraph_format.keep_with_next = True
            i += 1
            while i < len(lines) and lines[i].startswith('  ') and not lines[i].strip().startswith('- ') and not re.match(r'^\d+\.', lines[i].strip()):
                cont = lines[i].strip()
                if cont.startswith('**A:**'):
                    pa = doc.add_paragraph()
                    pa.paragraph_format.left_indent = Inches(0.28)
                    pa.paragraph_format.space_before = Pt(0)
                    pa.paragraph_format.space_after = Pt(4)
                    pa.paragraph_format.line_spacing = 1.13
                    add_rich_text(pa, cont, size=10.0)
                else:
                    # nested bullet
                    pn = doc.add_paragraph()
                    pn.paragraph_format.left_indent = Inches(0.42)
                    pn.paragraph_format.first_line_indent = Inches(-0.14)
                    pn.paragraph_format.space_before = Pt(0)
                    pn.paragraph_format.space_after = Pt(2)
                    pn.paragraph_format.line_spacing = 1.12
                    add_rich_text(pn, re.sub(r'^\d+\.\s+', lambda m: m.group(0), cont), size=9.8)
                i += 1
            continue

        # Standard paragraph
        p = doc.add_paragraph()
        p.paragraph_format.space_before = Pt(0)
        p.paragraph_format.space_after = Pt(3.5)
        p.paragraph_format.line_spacing = 1.14
        add_rich_text(p, ln, size=10.2)
        i += 1

    doc.save(DOCX_PATH)
    print(f'Saved Viva DOCX: {DOCX_PATH}')

    ps_script = f'''
$word = New-Object -ComObject Word.Application
$word.Visible = $false
$word.DisplayAlerts = 0
try {{
    $doc = $word.Documents.Open("{DOCX_PATH}", $false, $true)
    $doc.Repaginate()
    $doc.SaveAs([ref]"{PDF_PATH}", [ref]17)
    $doc.Close([ref]$false)
}} finally {{
    $word.Quit()
    [System.Runtime.Interopservices.Marshal]::ReleaseComObject($word) | Out-Null
}}
'''
    res = subprocess.run(['powershell', '-NoProfile', '-Command', ps_script], capture_output=True, text=True, timeout=120)
    if res.returncode != 0:
        raise RuntimeError(f'Word COM error: {res.stderr}')

    pdf = fitz.open(PDF_PATH)
    print(f'Viva PDF READY: {PDF_PATH} | Pages: {len(pdf)} | Words: {sum(len(p.get_text().split()) for p in pdf)}')
    qa_dir = os.path.join(OUT_DIR, 'qa_pages')
    os.makedirs(qa_dir, exist_ok=True)
    for fn in os.listdir(qa_dir):
        if fn.startswith('viva_p') and fn.endswith('.png'):
            os.remove(os.path.join(qa_dir, fn))
    for idx, page in enumerate(pdf, 1):
        page.get_pixmap(dpi=135).save(os.path.join(qa_dir, f'viva_p{idx:02d}.png'))
    pdf.close()


if __name__ == '__main__':
    build_viva_notes()

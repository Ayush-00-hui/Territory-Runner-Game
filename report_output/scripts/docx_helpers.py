import os
import re
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_TAB_ALIGNMENT, WD_TAB_LEADER
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import qn, nsdecls

REF_DOCX = r'c:\Users\AYUSH\Desktop\AYUSH\Madhav & Harshita Project Report.docx'
PIET_CREST = os.path.join('report_output', 'ref_media', 'image1.jpeg')

NAVY_HEX = '1F4E78'
STEEL_HEX = '365F91'
HEADER_FILL = 'D9E2F3'
ALT_ROW_FILL = 'F9FBFD'
BORDER_HEX = '7F7F7F'
CODE_BG_HEX = 'F4F6F9'

# Global registries populated automatically during document assembly
FIGURE_REGISTRY = []  # list of (fig_id, title)
TABLE_REGISTRY = []   # list of (tbl_id, title)
HEADING_REGISTRY = [] # list of (level, title) where level in ('H1', 'H2')


def reset_registries():
    FIGURE_REGISTRY.clear()
    TABLE_REGISTRY.clear()
    HEADING_REGISTRY.clear()


def clean_plain_title(text):
    """Removes inline markdown backticks and bold markers for headings and captions."""
    return text.replace('`', '').replace('**', '').strip()


def init_reference_doc():
    """Open reference DOCX, strip body content while preserving exact PIET styles & docDefaults."""
    doc = Document(REF_DOCX)
    body = doc._body._body
    for child in list(body):
        if not child.tag.endswith('sectPr'):
            body.remove(child)

    s0 = doc.sections[0]
    s0.page_width = Inches(8.27)
    s0.page_height = Inches(11.69)
    s0.top_margin = Inches(0.63)
    s0.bottom_margin = Inches(0.63)
    s0.left_margin = Inches(0.76)
    s0.right_margin = Inches(0.76)
    s0.header.is_linked_to_previous = False
    s0.footer.is_linked_to_previous = False
    _clear_hf(s0.header)
    _clear_hf(s0.footer)
    _remove_pgnum(s0)
    return doc


def _clear_hf(hf):
    for p in list(hf.paragraphs):
        p._element.getparent().remove(p._element)
    hf.add_paragraph()


def _remove_pgnum(section):
    sectPr = section._sectPr
    for el in list(sectPr):
        if el.tag.endswith('pgNumType'):
            sectPr.remove(el)


def _set_pgnum_type(section, fmt='decimal', start=1):
    _remove_pgnum(section)
    pg = OxmlElement('w:pgNumType')
    pg.set(qn('w:fmt'), fmt)
    pg.set(qn('w:start'), str(start))
    section._sectPr.append(pg)


def _add_centered_page_footer(section, fmt='decimal', start=1):
    section.header.is_linked_to_previous = False
    section.footer.is_linked_to_previous = False
    _clear_hf(section.header)
    _clear_hf(section.footer)

    footer = section.footer
    p = footer.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(0)

    def add_fld(xml_str):
        run = p.add_run()
        run.font.name = 'Times New Roman'
        run.font.size = Pt(11)
        run._r.append(parse_xml(xml_str))

    add_fld(f'<w:fldChar {nsdecls("w")} w:fldCharType="begin"/>')
    add_fld(f'<w:instrText {nsdecls("w")} xml:space="preserve"> PAGE </w:instrText>')
    add_fld(f'<w:fldChar {nsdecls("w")} w:fldCharType="separate"/>')
    r_val = p.add_run('1')
    r_val.font.name = 'Times New Roman'
    r_val.font.size = Pt(11)
    add_fld(f'<w:fldChar {nsdecls("w")} w:fldCharType="end"/>')

    _set_pgnum_type(section, fmt=fmt, start=start)


def start_front_roman_section(doc):
    """Section 1: 1.0in margins all around, lowerRoman footer i, ii, iii..."""
    sec = doc.add_section()
    sec.page_width = Inches(8.27)
    sec.page_height = Inches(11.69)
    sec.top_margin = Inches(1.00)
    sec.bottom_margin = Inches(1.00)
    sec.left_margin = Inches(1.00)
    sec.right_margin = Inches(1.00)
    _add_centered_page_footer(sec, fmt='lowerRoman', start=1)
    return sec


def start_main_arabic_section(doc):
    """Section 2: 1.0in margins all around, decimal footer starting at 1."""
    sec = doc.add_section()
    sec.page_width = Inches(8.27)
    sec.page_height = Inches(11.69)
    sec.top_margin = Inches(1.00)
    sec.bottom_margin = Inches(1.00)
    sec.left_margin = Inches(1.00)
    sec.right_margin = Inches(1.00)
    _add_centered_page_footer(sec, fmt='decimal', start=1)
    return sec


def add_page_break(doc):
    doc.add_page_break()


def add_front_title(doc, title, page_break_before=True):
    if page_break_before:
        doc.add_page_break()
    p = doc.add_paragraph(style='Front Title')
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(4)
    p.paragraph_format.space_after = Pt(14)
    r = p.add_run(clean_plain_title(title))
    r.font.name = 'Times New Roman'
    r.font.size = Pt(16)
    r.font.bold = True
    return p


def add_h1(doc, title, page_break_before=True, register=True):
    if page_break_before:
        doc.add_page_break()
    clean = clean_plain_title(title)
    p = doc.add_paragraph(style='Heading 1')
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(4)
    p.paragraph_format.space_after = Pt(12)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(clean)
    r.font.name = 'Times New Roman'
    r.font.size = Pt(16)
    r.font.bold = True
    if register:
        HEADING_REGISTRY.append(('H1', clean))
    return p


def add_h2(doc, title, register=True):
    clean = clean_plain_title(title)
    p = doc.add_paragraph(style='Heading 2')
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    p.paragraph_format.space_before = Pt(14)
    p.paragraph_format.space_after = Pt(6)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(clean)
    r.font.name = 'Times New Roman'
    r.font.size = Pt(14)
    r.font.bold = True
    if register:
        HEADING_REGISTRY.append(('H2', clean))
    return p


def add_h3(doc, title):
    clean = clean_plain_title(title)
    p = doc.add_paragraph(style='Heading 3')
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    p.paragraph_format.space_before = Pt(10)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(clean)
    r.font.name = 'Times New Roman'
    r.font.size = Pt(12)
    r.font.bold = True
    return p


def _append_rich_runs(p, text, font_name='Times New Roman', font_size=12, base_bold=False):
    """Supports **bold**, *italic*, `code`, and nested `code` inside **bold** cleanly."""
    tokens = re.split(r'(\*\*[^*]+\*\*|`[^`]+`|\*[^\s*][^*]*[^\s*]\*)', text)
    for tok in tokens:
        if not tok:
            continue
        if tok.startswith('**') and tok.endswith('**'):
            inner = tok[2:-2]
            sub_toks = re.split(r'(`[^`]+`)', inner)
            for st in sub_toks:
                if not st:
                    continue
                if st.startswith('`') and st.endswith('`'):
                    r = p.add_run(st[1:-1])
                    r.font.name = 'Consolas'
                    r.font.size = Pt(max(9.2, font_size - 1.5))
                    r.font.bold = True
                    r.font.color.rgb = RGBColor(0x1F, 0x4E, 0x78)
                else:
                    r = p.add_run(st)
                    r.font.name = font_name
                    r.font.size = Pt(font_size)
                    r.font.bold = True
        elif tok.startswith('*') and tok.endswith('*'):
            r = p.add_run(tok[1:-1])
            r.font.name = font_name
            r.font.size = Pt(font_size)
            r.font.bold = base_bold
            r.font.italic = True
        elif tok.startswith('`') and tok.endswith('`'):
            r = p.add_run(tok[1:-1])
            r.font.name = 'Consolas'
            r.font.size = Pt(max(9.2, font_size - 1.5))
            r.font.bold = base_bold
            r.font.color.rgb = RGBColor(0x1F, 0x4E, 0x78)
        else:
            r = p.add_run(tok)
            r.font.name = font_name
            r.font.size = Pt(font_size)
            r.font.bold = base_bold


def add_body(doc, text, space_after=6, first_line_indent=0):
    p = doc.add_paragraph(style='Normal')
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    p.paragraph_format.line_spacing = 1.2
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(space_after)
    if first_line_indent:
        p.paragraph_format.first_line_indent = Inches(first_line_indent)
    _append_rich_runs(p, text, font_size=12)
    return p


def add_bullet(doc, text, level=0):
    p = doc.add_paragraph(style='List Paragraph')
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    p.paragraph_format.line_spacing = 1.2
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(4)
    left_in = 0.28 + level * 0.22
    p.paragraph_format.left_indent = Inches(left_in)
    p.paragraph_format.first_line_indent = Inches(-0.16)
    bullet_char = '•  ' if level == 0 else '–  '
    rb = p.add_run(bullet_char)
    rb.font.name = 'Times New Roman'
    rb.font.size = Pt(12)
    rb.font.bold = True
    _append_rich_runs(p, text, font_size=12)
    return p


def add_numbered_item(doc, idx, text):
    p = doc.add_paragraph(style='List Paragraph')
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    p.paragraph_format.line_spacing = 1.2
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.left_indent = Inches(0.32)
    p.paragraph_format.first_line_indent = Inches(-0.22)
    rn = p.add_run(f'{idx}. ')
    rn.font.name = 'Times New Roman'
    rn.font.size = Pt(12)
    rn.font.bold = True
    _append_rich_runs(p, text, font_size=12)
    return p


def add_equation(doc, eq_text, eq_num=None):
    """Display equation with clean Cambria Math styling & optional right-aligned label."""
    p = doc.add_paragraph(style='Normal')
    p.paragraph_format.space_before = Pt(6)
    p.paragraph_format.space_after = Pt(6)
    p.paragraph_format.line_spacing = 1.15
    if eq_num:
        p.paragraph_format.tab_stops.add_tab_stop(Inches(6.27), WD_TAB_ALIGNMENT.RIGHT)
        p.paragraph_format.left_indent = Inches(0.20)
        r = p.add_run(eq_text)
        r.font.name = 'Cambria Math'
        r.font.size = Pt(10.5)
        r.font.italic = True
        rt = p.add_run(f'\t({eq_num})')
        rt.font.name = 'Times New Roman'
        rt.font.size = Pt(11.0)
    else:
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r = p.add_run(eq_text)
        r.font.name = 'Cambria Math'
        r.font.size = Pt(10.5)
        r.font.italic = True
    return p


def add_code_block(doc, code_str, caption=None):
    if caption:
        pc = doc.add_paragraph(style='Normal')
        pc.paragraph_format.space_before = Pt(6)
        pc.paragraph_format.space_after = Pt(2)
        pc.paragraph_format.keep_with_next = True
        rc = pc.add_run(clean_plain_title(caption))
        rc.font.name = 'Times New Roman'
        rc.font.size = Pt(10.5)
        rc.font.bold = True
        rc.font.color.rgb = RGBColor(0x1F, 0x4E, 0x78)

    tbl = doc.add_table(rows=1, cols=1)
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    _set_tbl_width_dxa(tbl, 9026)
    cell = tbl.rows[0].cells[0]
    _set_cell_width_dxa(cell, 9026)
    _set_cell_shading(cell, CODE_BG_HEX)
    _set_cell_margins(cell, top=80, bottom=80, left=140, right=120)
    tcPr = cell._tc.get_or_add_tcPr()
    borders = parse_xml(
        f'<w:tcBorders {nsdecls("w")}>'
        f'<w:top w:val="single" w:sz="4" w:space="0" w:color="D0D7DE"/>'
        f'<w:left w:val="single" w:sz="18" w:space="0" w:color="{STEEL_HEX}"/>'
        f'<w:bottom w:val="single" w:sz="4" w:space="0" w:color="D0D7DE"/>'
        f'<w:right w:val="single" w:sz="4" w:space="0" w:color="D0D7DE"/>'
        f'</w:tcBorders>'
    )
    tcPr.append(borders)
    p = cell.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(0)
    p.paragraph_format.line_spacing = 1.08
    r = p.add_run(code_str.strip('\n'))
    r.font.name = 'Consolas'
    r.font.size = Pt(9.2)
    r.font.color.rgb = RGBColor(0x1B, 0x1F, 0x23)

    sp = doc.add_paragraph(style='Normal')
    sp.paragraph_format.space_before = Pt(0)
    sp.paragraph_format.space_after = Pt(4)
    return tbl


def _set_tbl_width_dxa(tbl, dxa):
    tblPr = tbl._tbl.tblPr
    for el in list(tblPr):
        if el.tag.endswith('tblW'):
            tblPr.remove(el)
    w = OxmlElement('w:tblW')
    w.set(qn('w:w'), str(dxa))
    w.set(qn('w:type'), 'dxa')
    tblPr.append(w)


def _set_cell_width_dxa(cell, dxa):
    tcPr = cell._tc.get_or_add_tcPr()
    for el in list(tcPr):
        if el.tag.endswith('tcW'):
            tcPr.remove(el)
    w = OxmlElement('w:tcW')
    w.set(qn('w:w'), str(dxa))
    w.set(qn('w:type'), 'dxa')
    tcPr.append(w)


def _set_cell_shading(cell, fill_hex):
    tcPr = cell._tc.get_or_add_tcPr()
    for el in list(tcPr):
        if el.tag.endswith('shd'):
            tcPr.remove(el)
    shd = OxmlElement('w:shd')
    shd.set(qn('w:val'), 'clear')
    shd.set(qn('w:color'), 'auto')
    shd.set(qn('w:fill'), fill_hex)
    tcPr.append(shd)


def _set_cell_margins(cell, top=55, bottom=55, left=95, right=95):
    tcPr = cell._tc.get_or_add_tcPr()
    for el in list(tcPr):
        if el.tag.endswith('tcMar'):
            tcPr.remove(el)
    mar = parse_xml(
        f'<w:tcMar {nsdecls("w")}>'
        f'<w:top w:w="{top}" w:type="dxa"/>'
        f'<w:left w:w="{left}" w:type="dxa"/>'
        f'<w:bottom w:w="{bottom}" w:type="dxa"/>'
        f'<w:right w:w="{right}" w:type="dxa"/>'
        f'</w:tcMar>'
    )
    tcPr.append(mar)


def add_styled_table(doc, tbl_id, title, headers, rows, col_ratios=None, font_size=10.0, register=True):
    """Creates a table matching Madhav & Harshita Project Report.docx Table 1 style."""
    clean_t = clean_plain_title(title) if title else ''
    if tbl_id and clean_t:
        cap = f'{tbl_id}: {clean_t}'
        pt = doc.add_paragraph(style='Normal')
        pt.alignment = WD_ALIGN_PARAGRAPH.LEFT
        pt.paragraph_format.space_before = Pt(8)
        pt.paragraph_format.space_after = Pt(4)
        pt.paragraph_format.keep_with_next = True
        rt = pt.add_run(cap)
        rt.font.name = 'Times New Roman'
        rt.font.size = Pt(11)
        rt.font.bold = True
        if register:
            TABLE_REGISTRY.append((tbl_id, clean_t))

    ncols = len(headers)
    if col_ratios is None:
        col_ratios = [1.0 / ncols] * ncols
    total_w = 9026
    col_widths = [int(total_w * r) for r in col_ratios]
    col_widths[-1] += total_w - sum(col_widths)

    tbl = doc.add_table(rows=len(rows) + 1, cols=ncols)
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    tbl.autofit = False
    _set_tbl_width_dxa(tbl, total_w)

    tblPr = tbl._tbl.tblPr
    for el in list(tblPr):
        if el.tag.endswith('tblBorders'):
            tblPr.remove(el)
    tblPr.append(parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        f'<w:top w:val="single" w:sz="4" w:space="0" w:color="{BORDER_HEX}"/>'
        f'<w:left w:val="single" w:sz="4" w:space="0" w:color="{BORDER_HEX}"/>'
        f'<w:bottom w:val="single" w:sz="4" w:space="0" w:color="{BORDER_HEX}"/>'
        f'<w:right w:val="single" w:sz="4" w:space="0" w:color="{BORDER_HEX}"/>'
        f'<w:insideH w:val="single" w:sz="4" w:space="0" w:color="{BORDER_HEX}"/>'
        f'<w:insideV w:val="single" w:sz="4" w:space="0" w:color="{BORDER_HEX}"/>'
        f'</w:tblBorders>'
    ))

    hdr_row = tbl.rows[0]
    trPr = hdr_row._tr.get_or_add_trPr()
    trPr.append(OxmlElement('w:tblHeader'))
    trPr.append(OxmlElement('w:cantSplit'))

    for j, h_text in enumerate(headers):
        cell = hdr_row.cells[j]
        cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
        _set_cell_width_dxa(cell, col_widths[j])
        _set_cell_shading(cell, HEADER_FILL)
        _set_cell_margins(cell, top=60, bottom=60, left=85, right=85)
        p = cell.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        p.paragraph_format.space_before = Pt(0)
        p.paragraph_format.space_after = Pt(0)
        p.paragraph_format.line_spacing = 1.1
        _append_rich_runs(p, clean_plain_title(h_text), font_size=font_size, base_bold=True)

    for i, row_data in enumerate(rows):
        row = tbl.rows[i + 1]
        row._tr.get_or_add_trPr().append(OxmlElement('w:cantSplit'))
        for j, val in enumerate(row_data):
            cell = row.cells[j]
            cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
            _set_cell_width_dxa(cell, col_widths[j])
            if i % 2 == 1:
                _set_cell_shading(cell, ALT_ROW_FILL)
            _set_cell_margins(cell, top=50, bottom=50, left=85, right=85)
            p = cell.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT
            p.paragraph_format.space_before = Pt(0)
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.12
            _append_rich_runs(p, str(val), font_size=font_size, base_bold=False)

    sp = doc.add_paragraph(style='Normal')
    sp.paragraph_format.space_before = Pt(0)
    sp.paragraph_format.space_after = Pt(4)
    return tbl


def add_figure(doc, fig_id, title, img_path, width_in=5.85, register=True):
    """Adds centered figure + caption kept together on the same page."""
    clean_t = clean_plain_title(title)
    pi = doc.add_paragraph(style='Normal')
    pi.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pi.paragraph_format.space_before = Pt(6)
    pi.paragraph_format.space_after = Pt(3)
    pi.paragraph_format.keep_with_next = True
    r = pi.add_run()
    r.add_picture(img_path, width=Inches(width_in))

    pc = doc.add_paragraph(style='Normal')
    pc.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pc.paragraph_format.space_before = Pt(2)
    pc.paragraph_format.space_after = Pt(8)
    rc1 = pc.add_run(f'{fig_id}: ')
    rc1.font.name = 'Times New Roman'
    rc1.font.size = Pt(11)
    rc1.font.bold = True
    rc2 = pc.add_run(clean_t)
    rc2.font.name = 'Times New Roman'
    rc2.font.size = Pt(11)
    rc2.font.italic = True
    if register:
        FIGURE_REGISTRY.append((fig_id, clean_t))


def add_paired_screenshots(doc, fig_id, title, left_path, right_path, left_label, right_label, img_w=2.35, register=True):
    """Places two mobile screenshots side-by-side in a borderless 2-col layout table."""
    clean_t = clean_plain_title(title)
    tbl = doc.add_table(rows=2, cols=2)
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    _set_tbl_width_dxa(tbl, 9026)
    tblPr = tbl._tbl.tblPr
    for el in list(tblPr):
        if el.tag.endswith('tblBorders'):
            tblPr.remove(el)
    tblPr.append(parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        '<w:top w:val="none"/><w:left w:val="none"/><w:bottom w:val="none"/>'
        '<w:right w:val="none"/><w:insideH w:val="none"/><w:insideV w:val="none"/>'
        '</w:tblBorders>'
    ))
    for r_idx in range(2):
        tbl.rows[r_idx]._tr.get_or_add_trPr().append(OxmlElement('w:cantSplit'))

    for j, (pth, lbl) in enumerate([(left_path, left_label), (right_path, right_label)]):
        c_img = tbl.rows[0].cells[j]
        _set_cell_width_dxa(c_img, 4513)
        p_img = c_img.paragraphs[0]
        p_img.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p_img.paragraph_format.space_before = Pt(4)
        p_img.paragraph_format.space_after = Pt(2)
        p_img.add_run().add_picture(pth, width=Inches(img_w))

        c_lbl = tbl.rows[1].cells[j]
        _set_cell_width_dxa(c_lbl, 4513)
        p_lbl = c_lbl.paragraphs[0]
        p_lbl.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p_lbl.paragraph_format.space_before = Pt(2)
        p_lbl.paragraph_format.space_after = Pt(4)
        rl = p_lbl.add_run(clean_plain_title(lbl))
        rl.font.name = 'Times New Roman'
        rl.font.size = Pt(10.5)
        rl.font.bold = True

    pc = doc.add_paragraph(style='Normal')
    pc.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pc.paragraph_format.space_before = Pt(3)
    pc.paragraph_format.space_after = Pt(8)
    rc1 = pc.add_run(f'{fig_id}: ')
    rc1.font.name = 'Times New Roman'
    rc1.font.size = Pt(11)
    rc1.font.bold = True
    rc2 = pc.add_run(clean_t)
    rc2.font.name = 'Times New Roman'
    rc2.font.size = Pt(11)
    rc2.font.italic = True
    if register:
        FIGURE_REGISTRY.append((fig_id, clean_t))


def add_toc_line(doc, label, page_str, is_chapter=False):
    p = doc.add_paragraph(style='Normal')
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    p.paragraph_format.right_indent = Inches(0.38)
    p.paragraph_format.tab_stops.add_tab_stop(Inches(6.27), WD_TAB_ALIGNMENT.RIGHT, WD_TAB_LEADER.DOTS)
    p.paragraph_format.line_spacing = 1.08
    clean_lbl = clean_plain_title(label)
    if is_chapter:
        p.paragraph_format.space_before = Pt(4.5)
        p.paragraph_format.space_after = Pt(1.5)
        r1 = p.add_run(clean_lbl)
        r1.font.name = 'Times New Roman'
        r1.font.size = Pt(11)
        r1.font.bold = True
        r2 = p.add_run(f'\t{page_str}')
        r2.font.name = 'Times New Roman'
        r2.font.size = Pt(11)
        r2.font.bold = True
    else:
        p.paragraph_format.space_before = Pt(0)
        p.paragraph_format.space_after = Pt(1)
        p.paragraph_format.left_indent = Inches(0.20)
        r1 = p.add_run(clean_lbl)
        r1.font.name = 'Times New Roman'
        r1.font.size = Pt(10.5)
        r2 = p.add_run(f'\t{page_str}')
        r2.font.name = 'Times New Roman'
        r2.font.size = Pt(10.5)
    return p


def add_abbrev_line(doc, abbr, full):
    p = doc.add_paragraph(style='Normal')
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    p.paragraph_format.tab_stops.add_tab_stop(Inches(1.65), WD_TAB_ALIGNMENT.LEFT)
    p.paragraph_format.left_indent = Inches(1.65)
    p.paragraph_format.first_line_indent = Inches(-1.65)
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(3.5)
    p.paragraph_format.line_spacing = 1.1
    r1 = p.add_run(f'{abbr}:')
    r1.font.name = 'Times New Roman'
    r1.font.size = Pt(11.5)
    r1.font.bold = True
    r2 = p.add_run(f'\t{clean_plain_title(full)}')
    r2.font.name = 'Times New Roman'
    r2.font.size = Pt(11.5)
    return p

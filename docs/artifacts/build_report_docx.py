import re
from pathlib import Path

from docx import Document
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor

BASE_DIR = Path(r"c:\Users\AYUSH\Desktop\territory_runner")
MD_PATH = BASE_DIR / "docs" / "MINOR_PROJECT_REPORT.md"
OUT_DOCX = BASE_DIR / "docs" / "artifacts" / "Territory_Runner_Minor_Project_Report.docx"


def set_cell_bg(cell, hex_color: str):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), hex_color)
    tc_pr.append(shd)


def set_cell_margins(cell, top=80, bottom=80, left=120, right=120):
    tc_pr = cell._tc.get_or_add_tcPr()
    tc_mar = OxmlElement("w:tcMar")
    for m, val in [("top", top), ("bottom", bottom), ("left", left), ("right", right)]:
        node = OxmlElement(f"w:{m}")
        node.set(qn("w:w"), str(val))
        node.set(qn("w:type"), "dxa")
        tc_mar.append(node)
    tc_pr.append(tc_mar)


def add_inline_runs(paragraph, text: str, base_color: RGBColor | None = None):
    # Clean markdown links [label](url) -> label
    text = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r"\1", text)
    # Split on <br>
    parts = text.split("<br>")
    for idx, part in enumerate(parts):
        if idx > 0:
            paragraph.add_run().add_break()
        # Tokenize **bold**, *italic*, `code`
        tokens = re.split(r"(\*\*[^*]+\*\*|\*[^*]+\*|`[^`]+`)", part)
        for tok in tokens:
            if not tok:
                continue
            if tok.startswith("**") and tok.endswith("**"):
                r = paragraph.add_run(tok[2:-2])
                r.bold = True
                if base_color:
                    r.font.color.rgb = base_color
            elif tok.startswith("*") and tok.endswith("*"):
                r = paragraph.add_run(tok[1:-1])
                r.italic = True
                if base_color:
                    r.font.color.rgb = base_color
            elif tok.startswith("`") and tok.endswith("`"):
                r = paragraph.add_run(tok[1:-1])
                r.font.name = "Consolas"
                r.font.size = Pt(9.5)
                if base_color:
                    r.font.color.rgb = base_color
            else:
                r = paragraph.add_run(tok)
                if base_color:
                    r.font.color.rgb = base_color


def resolve_image_path(src: str) -> Path | None:
    if src.startswith("assets/"):
        p = BASE_DIR / "docs" / src
    elif src.startswith("../"):
        p = (BASE_DIR / "docs" / src).resolve()
    else:
        p = BASE_DIR / "docs" / src
    return p if p.exists() else None


def build_docx():
    doc = Document()

    # Configure A4 page & margins
    for section in doc.sections:
        section.page_width = Inches(8.27)
        section.page_height = Inches(11.69)
        section.top_margin = Inches(0.8)
        section.bottom_margin = Inches(0.8)
        section.left_margin = Inches(0.85)
        section.right_margin = Inches(0.85)

    # Base Normal style
    normal = doc.styles["Normal"]
    normal.font.name = "Calibri"
    normal.font.size = Pt(10.5)
    normal.font.color.rgb = RGBColor(0x11, 0x18, 0x27)
    normal.paragraph_format.space_after = Pt(5)
    normal.paragraph_format.line_spacing = 1.15

    lines = MD_PATH.read_text(encoding="utf-8").splitlines()
    i = 0
    in_code = False
    code_buf: list[str] = []
    center_mode = False

    while i < len(lines):
        line = lines[i]
        stripped = line.strip()

        if stripped.startswith("```"):
            if not in_code:
                in_code = True
                code_buf = []
            else:
                in_code = False
                p = doc.add_paragraph()
                p.paragraph_format.left_indent = Inches(0.2)
                p.paragraph_format.space_before = Pt(4)
                p.paragraph_format.space_after = Pt(6)
                r = p.add_run("\n".join(code_buf))
                r.font.name = "Consolas"
                r.font.size = Pt(8.5)
                r.font.color.rgb = RGBColor(0x1E, 0x29, 0x3B)
            i += 1
            continue

        if in_code:
            code_buf.append(line)
            i += 1
            continue

        if stripped == '<div align="center">':
            center_mode = True
            i += 1
            continue
        if stripped == "</div>":
            center_mode = False
            i += 1
            continue

        if stripped == "---":
            doc.add_page_break()
            i += 1
            continue

        if stripped.startswith("$$") and stripped.endswith("$$") and len(stripped) > 4:
            p = doc.add_paragraph()
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            p.paragraph_format.space_before = Pt(4)
            p.paragraph_format.space_after = Pt(6)
            r = p.add_run(stripped[2:-2].strip())
            r.font.name = "Cambria Math"
            r.font.size = Pt(10)
            r.italic = True
            i += 1
            continue

        # Table parsing
        if stripped.startswith("|") and i + 1 < len(lines) and lines[i + 1].strip().startswith("|") and "---" in lines[i + 1]:
            headers = [c.strip() for c in stripped.strip("|").split("|")]
            i += 2
            rows = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                rows.append([c.strip() for c in lines[i].strip().strip("|").split("|")])
                i += 1

            # Check if this table is purely an image showcase row
            has_img = any("<img " in c for r in rows for c in r)
            tbl = doc.add_table(rows=1 + len(rows), cols=len(headers))
            tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
            tbl.style = "Table Grid"

            for col_idx, h_text in enumerate(headers):
                cell = tbl.rows[0].cells[col_idx]
                set_cell_bg(cell, "1E293B")
                set_cell_margins(cell)
                p = cell.paragraphs[0]
                p.paragraph_format.space_after = Pt(0)
                if has_img:
                    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                add_inline_runs(p, h_text, base_color=RGBColor(0xFF, 0xFF, 0xFF))
                for r in p.runs:
                    r.bold = True
                    r.font.size = Pt(9.5)

            for row_idx, r_vals in enumerate(rows, start=1):
                bg = "F8FAFC" if row_idx % 2 == 0 else "FFFFFF"
                for col_idx in range(len(headers)):
                    val = r_vals[col_idx] if col_idx < len(r_vals) else ""
                    cell = tbl.rows[row_idx].cells[col_idx]
                    set_cell_bg(cell, bg)
                    set_cell_margins(cell)
                    p = cell.paragraphs[0]
                    p.paragraph_format.space_after = Pt(0)
                    img_match = re.search(r'<img\s+src="([^"]+)"', val)
                    if img_match:
                        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                        img_path = resolve_image_path(img_match.group(1))
                        if img_path:
                            width_in = 1.45 if len(headers) >= 4 else 2.0
                            p.add_run().add_picture(str(img_path), width=Inches(width_in))
                    else:
                        add_inline_runs(p, val)
                        for run in p.runs:
                            run.font.size = Pt(9.2)
            doc.add_paragraph().paragraph_format.space_after = Pt(2)
            continue

        # Standalone image tag
        img_only = re.match(r'^<img\s+src="([^"]+)"[^>]*>$', stripped)
        if img_only:
            img_path = resolve_image_path(img_only.group(1))
            if img_path:
                p = doc.add_paragraph()
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                p.add_run().add_picture(str(img_path), width=Inches(1.4))
            i += 1
            continue

        # Headings
        m_h = re.match(r"^(#{1,4})\s+(.+)$", stripped)
        if m_h:
            lvl = min(len(m_h.group(1)), 3)
            h = doc.add_heading(level=lvl)
            if center_mode:
                h.alignment = WD_ALIGN_PARAGRAPH.CENTER
            add_inline_runs(h, m_h.group(2))
            for run in h.runs:
                run.font.name = "Calibri"
                run.font.color.rgb = RGBColor(0x0F, 0x17, 0x2A)
            i += 1
            continue

        # Unordered list
        m_ul = re.match(r"^[-*]\s+(.+)$", stripped)
        if m_ul:
            p = doc.add_paragraph(style="List Bullet")
            add_inline_runs(p, m_ul.group(1))
            i += 1
            continue

        # Ordered list
        m_ol = re.match(r"^\d+\.\s+(.+)$", stripped)
        if m_ol:
            p = doc.add_paragraph(style="List Number")
            add_inline_runs(p, m_ol.group(1))
            i += 1
            continue

        if stripped:
            p = doc.add_paragraph()
            if center_mode:
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            add_inline_runs(p, stripped)

        i += 1

    OUT_DOCX.parent.mkdir(parents=True, exist_ok=True)
    doc.save(str(OUT_DOCX))
    print(f"Wrote DOCX: {OUT_DOCX} ({OUT_DOCX.stat().st_size / 1024:.1f} KB)")


if __name__ == "__main__":
    build_docx()

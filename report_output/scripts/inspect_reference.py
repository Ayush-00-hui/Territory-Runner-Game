import sys
from pathlib import Path
from docx import Document
from docx.oxml.ns import qn

REF = Path(r"c:\Users\AYUSH\Desktop\AYUSH\Madhav & Harshita Project Report.docx")
ORIG = Path(r"c:\Users\AYUSH\Desktop\territory_runner\docs\artifacts\Territory_Runner_Minor_Project_Report.docx")

def inspect_doc(path: Path, label: str, max_paras: int = 120):
    print("=" * 80)
    print(f"INSPECTING {label}: {path} (exists={path.exists()}, size={path.stat().st_size if path.exists() else 0})")
    doc = Document(str(path))
    print(f"Sections: {len(doc.sections)}, Paragraphs: {len(doc.paragraphs)}, Tables: {len(doc.tables)}, InlineShapes: {len(doc.inline_shapes)}")
    for idx, s in enumerate(doc.sections):
        print(f"  Section {idx}: w={s.page_width.inches:.2f}in h={s.page_height.inches:.2f}in "
              f"margins(T={s.top_margin.inches:.2f}, B={s.bottom_margin.inches:.2f}, L={s.left_margin.inches:.2f}, R={s.right_margin.inches:.2f}) "
              f"diffFirst={s.different_first_page_header_footer}")
        for hdr_name, hdr in [("header", s.header), ("footer", s.footer), ("first_hdr", s.first_page_header), ("first_ftr", s.first_page_footer)]:
            txt = " | ".join(p.text.strip() for p in hdr.paragraphs if p.text.strip())
            has_pg = any("PAGE" in (r._element.xml) for p in hdr.paragraphs for r in p.runs) or ("PAGE" in hdr._element.xml)
            if txt or has_pg:
                print(f"    {hdr_name}: text={txt!r}, has_PAGE_field={has_pg}")

    print("\n--- Styles Used ---")
    style_counts = {}
    for p in doc.paragraphs:
        sname = p.style.name if p.style else "None"
        style_counts[sname] = style_counts.get(sname, 0) + 1
    for k, v in sorted(style_counts.items(), key=lambda x: -x[1]):
        st = doc.styles[k] if k in doc.styles else None
        font_info = ""
        if st and hasattr(st, "font"):
            f = st.font
            font_info = f"font={f.name}, size={f.size.pt if f.size else None}, bold={f.bold}, color={f.color.rgb if f.color and f.color.rgb else None}"
        print(f"  Style '{k}': {v} paras ({font_info})")

    print("\n--- Normal Style Details ---")
    nst = doc.styles["Normal"]
    print(f"  Normal: font={nst.font.name}, size={nst.font.size.pt if nst.font.size else None}, "
          f"line_spacing={nst.paragraph_format.line_spacing}, space_after={nst.paragraph_format.space_after}")

    print("\n--- Headings & Key Paragraphs Sample ---")
    shown = 0
    for idx, p in enumerate(doc.paragraphs):
        txt = p.text.strip()
        sname = p.style.name if p.style else ""
        is_break = "w:br" in p._element.xml and 'w:type="page"' in p._element.xml
        if txt or is_break:
            if sname.startswith("Heading") or idx < 85 or is_break:
                fonts = set((r.font.name, r.font.size.pt if r.font.size else None, r.bold) for r in p.runs if r.text.strip())
                align = p.alignment
                print(f"  [{idx:03d}] ({sname}, align={align}, br={is_break}, runs={fonts}): {txt[:110]!r}")
                shown += 1
                if shown >= max_paras and not sname.startswith("Heading"):
                    continue

    print("\n--- Sample Table Structures ---")
    for t_idx, t in enumerate(doc.tables[:12]):
        r0 = [c.text.strip().replace('\n', ' ')[:30] for c in t.rows[0].cells]
        print(f"  Table {t_idx}: {len(t.rows)}x{len(t.columns)}, style={t.style.name if t.style else None}, row0={r0}")

inspect_doc(REF, "REFERENCE_DOCX", max_paras=200)
inspect_doc(ORIG, "ORIGINAL_REPO_DOCX", max_paras=50)

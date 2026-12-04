from pathlib import Path
from docx import Document

REF = Path(r"c:\Users\AYUSH\Desktop\AYUSH\Madhav & Harshita Project Report.docx")
doc = Document(str(REF))

print("=== FULL STYLES XML FOR KEY STYLES ===")
for st_name in ["Normal", "Front Title", "Heading 1", "Heading 2", "Heading 3", "Heading 6", "List Paragraph"]:
    if st_name in doc.styles:
        print(f"--- {st_name} ---")
        print(doc.styles[st_name]._element.xml)

print("=== SECTION 0, 1, 2 HEADERS / FOOTERS ===")
for idx, s in enumerate(doc.sections):
    print(f"--- Section {idx} ---")
    print("header:", s.header._element.xml)
    print("footer:", s.footer._element.xml)

print("=== FRONT MATTER PARAGRAPHS 0..145 ===")
for i in range(min(145, len(doc.paragraphs))):
    p = doc.paragraphs[i]
    sname = p.style.name if p.style else ""
    runs_info = []
    for r in p.runs:
        sz = r.font.size.pt if r.font.size else None
        fn = r.font.name
        clr = str(r.font.color.rgb) if r.font.color and r.font.color.rgb else None
        runs_info.append((fn, sz, r.bold, r.italic, clr, len(r.text)))
    print(f"[{i:03d}] {sname!r} align={p.alignment} pf_space=({p.paragraph_format.space_before},{p.paragraph_format.space_after},{p.paragraph_format.line_spacing}) img={'drawing' in p._element.xml or 'pict' in p._element.xml} br={'type=\"page\"' in p._element.xml} sect={'sectPr' in p._element.xml} | {p.text!r}")
    if runs_info:
        print(f"      runs={runs_info[:6]}")

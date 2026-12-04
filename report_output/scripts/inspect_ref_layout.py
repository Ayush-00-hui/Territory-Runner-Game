import zipfile
from pathlib import Path
from docx import Document

REF = Path(r"c:\Users\AYUSH\Desktop\AYUSH\Madhav & Harshita Project Report.docx")
OUT_IMG_DIR = Path(r"c:\Users\AYUSH\Desktop\territory_runner\report_output\ref_media")
OUT_IMG_DIR.mkdir(parents=True, exist_ok=True)

with zipfile.ZipFile(REF, "r") as z:
    for name in z.namelist():
        if name.startswith("word/media/"):
            data = z.read(name)
            dest = OUT_IMG_DIR / Path(name).name
            dest.write_bytes(data)
            print(f"Extracted {dest.name} ({len(data)} bytes)")

doc = Document(str(REF))

print("\n=== ALL SECTIONS ===")
for i, s in enumerate(doc.sections):
    print(f"Section {i}: w={s.page_width.inches:.2f}, h={s.page_height.inches:.2f}, "
          f"T={s.top_margin.inches:.2f}, B={s.bottom_margin.inches:.2f}, L={s.left_margin.inches:.2f}, R={s.right_margin.inches:.2f}, "
          f"pgNumType XML={s._sectPr.find('{http://schemas.openxmlformats.org/wordprocessingml/2006/main}pgNumType')}")
    pg = s._sectPr.find('{http://schemas.openxmlformats.org/wordprocessingml/2006/main}pgNumType')
    if pg is not None:
        print("  pgNumType attrib:", pg.attrib)

print("\n=== STYLE DEFINITIONS IN STYLES.XML ===")
for st_name in ["Normal", "Front Title", "Heading 1", "Heading 2", "Heading 3", "List Paragraph"]:
    if st_name in doc.styles:
        st = doc.styles[st_name]
        print(f"Style '{st_name}': element XML:\n{st._element.xml[:600]}\n")

print("\n=== DOCUMENT STRUCTURE OUTLINE (ALL HEADINGS & FRONT MATTER 0..160) ===")
for i, p in enumerate(doc.paragraphs):
    sname = p.style.name if p.style else "None"
    txt = p.text.strip()
    has_br = 'w:type="page"' in p._element.xml
    has_sect = 'w:sectPr' in p._element.xml
    has_img = 'w:drawing' in p._element.xml or 'v:imagedata' in p._element.xml
    if i < 160 or sname != "Normal" or has_br or has_sect or has_img:
        print(f"[{i:03d}] style={sname!r} align={p.alignment} br={has_br} sect={has_sect} img={has_img} | {txt[:120]!r}")

print("\n=== TABLES IN REFERENCE ===")
for i, t in enumerate(doc.tables):
    r0 = [c.text.strip().replace('\n', ' ')[:35] for c in t.rows[0].cells]
    print(f"Table {i:02d}: {len(t.rows)}x{len(t.columns)} style={t.style.name if t.style else None} | {r0}")

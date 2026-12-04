import zipfile
from pathlib import Path
from docx import Document

REF = Path(r"c:\Users\AYUSH\Desktop\AYUSH\Madhav & Harshita Project Report.docx")
doc = Document(str(REF))

print("=== CHECK ALL PARAGRAPH TEXT & SHAPES BEFORE [045] ===")
for i in range(46):
    p = doc.paragraphs[i]
    xml_snippet = p._element.xml
    has_img = "blip" in xml_snippet or "imagedata" in xml_snippet or "textbox" in xml_snippet
    print(f"[{i:02d}] img/shape={has_img} | text={p.text!r}")
    if has_img and len(xml_snippet) < 4000:
        print(xml_snippet)
    elif has_img:
        # print just r:embed or vml
        import re
        embeds = re.findall(r'r:embed="([^"]+)"|r:id="([^"]+)"', xml_snippet)
        txts = re.findall(r'<w:t[^>]*>([^<]+)</w:t>', xml_snippet)
        print(f"   embeds={embeds}, embedded_texts={' '.join(txts)[:300]}")

with zipfile.ZipFile(REF) as z:
    rels = z.read("word/_rels/document.xml.rels").decode("utf-8")
    print("\n=== IMAGE RELS ===")
    for line in rels.split(">"):
        if "media/" in line:
            print(line + ">")

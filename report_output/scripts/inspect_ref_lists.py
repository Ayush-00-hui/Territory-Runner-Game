from pathlib import Path
from docx import Document

REF = Path(r"c:\Users\AYUSH\Desktop\AYUSH\Madhav & Harshita Project Report.docx")
doc = Document(str(REF))

print("=== TOC + LIST OF FIGURES + LIST OF TABLES (paragraphs 155..261) ===")
for i in range(155, 261):
    p = doc.paragraphs[i]
    if p.text.strip():
        print(f"[{i:03d}] ({p.style.name}) {p.text!r}")

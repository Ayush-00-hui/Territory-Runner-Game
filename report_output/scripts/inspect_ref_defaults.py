import zipfile
from pathlib import Path
from docx import Document
import xml.etree.ElementTree as ET

REF = Path(r"c:\Users\AYUSH\Desktop\AYUSH\Madhav & Harshita Project Report.docx")
with zipfile.ZipFile(REF, "r") as z:
    styles_xml = z.read("word/styles.xml").decode("utf-8")
    doc_xml = z.read("word/document.xml").decode("utf-8")

print("=== DOC DEFAULTS IN styles.xml ===")
start = styles_xml.find("<w:docDefaults>")
end = styles_xml.find("</w:docDefaults>") + len("</w:docDefaults>")
print(styles_xml[start:end])

print("\n=== PARAGRAPH 0 (COVER PAGE / FIRST ELEMENT) XML (first 2500 chars) ===")
doc = Document(str(REF))
print(doc.paragraphs[0]._element.xml[:2500])

print("\n=== CERTIFICATE & DECLARATION TABLES / TEXTS ===")
for i in range(42, 68):
    print(f"[{i:02d}] style={doc.paragraphs[i].style.name} align={doc.paragraphs[i].alignment} | {doc.paragraphs[i].text!r}")

print("\n=== SAMPLE BODY PARAGRAPH FORMATTING (262..275) ===")
for i in range(262, 275):
    p = doc.paragraphs[i]
    print(f"[{i:03d}] {p.style.name!r} sp=({p.paragraph_format.space_before},{p.paragraph_format.space_after},{p.paragraph_format.line_spacing}) | {p.text[:90]!r}")

print("\n=== SAMPLE TABLE 18 XML PROPERTIES ===")
t = doc.tables[18]
print(t._tbl.tblPr.xml)

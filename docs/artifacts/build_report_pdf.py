import html
import re
import subprocess
from pathlib import Path

BASE_DIR = Path(r"c:\Users\AYUSH\Desktop\territory_runner")
MD_PATH = BASE_DIR / "docs" / "MINOR_PROJECT_REPORT.md"
OUT_HTML = BASE_DIR / "docs" / "artifacts" / "Territory_Runner_Minor_Project_Report.html"
OUT_PDF = BASE_DIR / "docs" / "artifacts" / "Territory_Runner_Minor_Project_Report.pdf"
EDGE_PATH = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"

CSS = """
@page {
  size: A4 portrait;
  margin: 18mm 18mm 18mm 18mm;
}
* { box-sizing: border-box; }
body {
  font-family: 'Segoe UI', 'Inter', Arial, sans-serif;
  color: #111827;
  line-height: 1.55;
  font-size: 10.2pt;
  margin: 0;
  padding: 0;
}
h1, h2, h3, h4 {
  color: #0f172a;
  page-break-after: avoid;
  margin-top: 16pt;
  margin-bottom: 6pt;
}
h1 { font-size: 17pt; border-bottom: 2px solid #3f6212; padding-bottom: 4pt; }
h2 { font-size: 13.5pt; border-bottom: 1px solid #cbd5e1; padding-bottom: 3pt; margin-top: 18pt; }
h3 { font-size: 11.2pt; color: #1e293b; }
p { margin: 6pt 0; text-align: justify; }
ul, ol { margin: 6pt 0 8pt 18pt; padding: 0; }
li { margin-bottom: 3pt; }
table {
  width: 100%;
  border-collapse: collapse;
  margin: 10pt 0;
  font-size: 9pt;
  page-break-inside: avoid;
}
th {
  background: #1e293b;
  color: #ffffff;
  font-weight: 600;
  text-align: left;
  padding: 6pt 8pt;
  border: 1px solid #1e293b;
}
td {
  border: 1px solid #cbd5e1;
  padding: 5pt 8pt;
  vertical-align: top;
}
tr:nth-child(even) td { background: #f8fafc; }
pre {
  background: #f1f5f9;
  border: 1px solid #cbd5e1;
  border-left: 3px solid #3f6212;
  padding: 8pt 10pt;
  font-family: 'Consolas', 'JetBrains Mono', monospace;
  font-size: 8.5pt;
  white-space: pre-wrap;
  border-radius: 4px;
  page-break-inside: avoid;
}
code {
  font-family: 'Consolas', 'JetBrains Mono', monospace;
  font-size: 8.8pt;
  background: #f1f5f9;
  padding: 1pt 3pt;
  border-radius: 3px;
}
pre code { background: transparent; padding: 0; }
hr { border: none; border-top: 1px solid #cbd5e1; margin: 16pt 0; page-break-after: always; }
.center-block { text-align: center; margin: 12pt 0; }
.center-block p { text-align: center; }
.figure-row { display: flex; gap: 10pt; justify-content: center; flex-wrap: wrap; margin: 10pt 0; page-break-inside: avoid; }
img { max-width: 100%; height: auto; border-radius: 6px; border: 1px solid #e2e8f0; }
.eq { background: #f8fafc; border-left: 3px solid #475569; padding: 6pt 10pt; margin: 8pt 0; font-family: 'Cambria Math', 'Georgia', serif; font-size: 9.8pt; }
"""


def inline_format(text: str) -> str:
    # Preserve inline HTML tags like <br>, <img>
    text = text.replace("<br>", "___BR___")
    # Extract inline code first
    codes = []
    def _save_code(m):
        codes.append(f"<code>{html.escape(m.group(1))}</code>")
        return f"___CODE{len(codes)-1}___"
    text = re.sub(r"`([^`]+)`", _save_code, text)

    # Extract <img> tags
    imgs = []
    def _save_img(m):
        imgs.append(m.group(0))
        return f"___IMG{len(imgs)-1}___"
    text = re.sub(r"<img\s+[^>]+/?>", _save_img, text)

    text = html.escape(text, quote=False)
    text = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"\*([^*]+)\*", r"<em>\1</em>", text)
    text = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r'<a href="\2">\1</a>', text)

    for i, c in enumerate(codes):
        text = text.replace(f"___CODE{i}___", c)
    for i, im in enumerate(imgs):
        # Fix relative paths from docs/artifacts/ to docs/
        im = im.replace('src="assets/', 'src="../assets/').replace('src="../ml/', 'src="../../ml/')
        text = text.replace(f"___IMG{i}___", im)
    text = text.replace("___BR___", "<br>")
    return text


def md_to_html(md_text: str) -> str:
    lines = md_text.splitlines()
    out = []
    i = 0
    in_code = False
    code_buf = []
    in_list = None

    def close_list():
        nonlocal in_list
        if in_list:
            out.append(f"</{in_list}>")
            in_list = None

    while i < len(lines):
        line = lines[i]
        if line.strip().startswith("```"):
            close_list()
            if not in_code:
                in_code = True
                code_buf = []
            else:
                in_code = False
                out.append(f"<pre><code>{html.escape(chr(10).join(code_buf))}</code></pre>")
            i += 1
            continue

        if in_code:
            code_buf.append(line)
            i += 1
            continue

        stripped = line.strip()
        if stripped == '<div align="center">':
            close_list()
            out.append('<div class="center-block">')
            i += 1
            continue
        if stripped == '</div>':
            close_list()
            out.append('</div>')
            i += 1
            continue
        if stripped == '---':
            close_list()
            out.append('<hr>')
            i += 1
            continue
        if stripped.startswith('$$') and stripped.endswith('$$') and len(stripped) > 4:
            close_list()
            out.append(f'<div class="eq">{html.escape(stripped[2:-2].strip())}</div>')
            i += 1
            continue

        # Table detection
        if stripped.startswith('|') and i + 1 < len(lines) and lines[i + 1].strip().startswith('|') and '---' in lines[i + 1]:
            close_list()
            headers = [c.strip() for c in stripped.strip('|').split('|')]
            i += 2
            rows = []
            while i < len(lines) and lines[i].strip().startswith('|'):
                rows.append([c.strip() for c in lines[i].strip().strip('|').split('|')])
                i += 1
            out.append('<table><thead><tr>' + ''.join(f'<th>{inline_format(h)}</th>' for h in headers) + '</tr></thead><tbody>')
            for r in rows:
                out.append('<tr>' + ''.join(f'<td>{inline_format(c)}</td>' for c in r) + '</tr>')
            out.append('</tbody></table>')
            continue

        # Headings
        m_h = re.match(r"^(#{1,4})\s+(.+)$", stripped)
        if m_h:
            close_list()
            lvl = len(m_h.group(1))
            out.append(f"<h{lvl}>{inline_format(m_h.group(2))}</h{lvl}>")
            i += 1
            continue

        # Unordered list
        m_ul = re.match(r"^[-*]\s+(.+)$", stripped)
        if m_ul:
            if in_list != 'ul':
                close_list()
                in_list = 'ul'
                out.append('<ul>')
            out.append(f"<li>{inline_format(m_ul.group(1))}</li>")
            i += 1
            continue

        # Ordered list
        m_ol = re.match(r"^\d+\.\s+(.+)$", stripped)
        if m_ol:
            if in_list != 'ol':
                close_list()
                in_list = 'ol'
                out.append('<ol>')
            out.append(f"<li>{inline_format(m_ol.group(1))}</li>")
            i += 1
            continue

        close_list()
        if stripped:
            out.append(f"<p>{inline_format(stripped)}</p>")
        i += 1

    close_list()
    return '\n'.join(out)


def main():
    md_text = MD_PATH.read_text(encoding='utf-8')
    body = md_to_html(md_text)
    full_html = f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <title>Territory Runner — Minor Project-I Report</title>
  <style>{CSS}</style>
</head>
<body>
{body}
</body>
</html>"""
    OUT_HTML.parent.mkdir(parents=True, exist_ok=True)
    OUT_HTML.write_text(full_html, encoding='utf-8')
    print(f"Wrote HTML: {OUT_HTML}")

    cmd = [
        EDGE_PATH,
        "--headless=new",
        "--disable-gpu",
        "--no-pdf-header-footer",
        f"--print-to-pdf={OUT_PDF}",
        OUT_HTML.as_uri(),
    ]
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0 or not OUT_PDF.exists():
        print("PDF compilation failed:", res.stderr)
        raise SystemExit(1)
    print(f"Wrote PDF: {OUT_PDF} ({OUT_PDF.stat().st_size / 1024:.1f} KB)")


if __name__ == "__main__":
    main()

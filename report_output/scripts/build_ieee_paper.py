import os
import re
import subprocess
import pymupdf as fitz
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_TAB_ALIGNMENT
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
from docx.enum.section import WD_SECTION_START
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import qn, nsdecls

OUT_DIR = os.path.abspath('report_output')
IEEE_DOCX = os.path.join(OUT_DIR, 'Territory_Runner_IEEE_Paper.docx')
IEEE_PDF = os.path.join(OUT_DIR, 'Territory_Runner_IEEE_Paper.pdf')
ASSETS_DIR = os.path.join(OUT_DIR, 'assets')
FIGS_DIR = os.path.join(OUT_DIR, 'figures')


def set_cols(section, num_cols=1, space_dxa=288):
    sectPr = section._sectPr
    for el in list(sectPr):
        if el.tag.endswith('cols'):
            sectPr.remove(el)
    cols = OxmlElement('w:cols')
    cols.set(qn('w:num'), str(num_cols))
    if num_cols > 1:
        cols.set(qn('w:space'), str(space_dxa))
        cols.set(qn('w:equalWidth'), '1')
    sectPr.append(cols)


def configure_ieee_section(sec, cols=1, continuous=False):
    if continuous:
        sec.start_type = WD_SECTION_START.CONTINUOUS
    sec.page_width = Inches(8.50)
    sec.page_height = Inches(11.00)
    sec.top_margin = Inches(0.75)
    sec.bottom_margin = Inches(0.85)
    sec.left_margin = Inches(0.625)
    sec.right_margin = Inches(0.625)
    set_cols(sec, num_cols=cols, space_dxa=288)
    return sec


def add_rich_runs(p, text, font_name='Times New Roman', font_size=9.5, base_bold=False, base_italic=False):
    tokens = re.split(r'(\*\*[^*]+\*\*|`[^`]+`|\*[^\s*][^*]*[^\s*]\*)', text)
    for tok in tokens:
        if not tok:
            continue
        if tok.startswith('**') and tok.endswith('**'):
            inner = tok[2:-2]
            for st in re.split(r'(`[^`]+`)', inner):
                if not st:
                    continue
                r = p.add_run(st[1:-1] if (st.startswith('`') and st.endswith('`')) else st)
                r.font.name = 'Consolas' if (st.startswith('`') and st.endswith('`')) else font_name
                r.font.size = Pt(max(8.0, font_size - 1.0) if (st.startswith('`') and st.endswith('`')) else font_size)
                r.font.bold = True
                r.font.italic = base_italic
        elif tok.startswith('*') and tok.endswith('*'):
            r = p.add_run(tok[1:-1])
            r.font.name = font_name
            r.font.size = Pt(font_size)
            r.font.bold = base_bold
            r.font.italic = True
        elif tok.startswith('`') and tok.endswith('`'):
            r = p.add_run(tok[1:-1])
            r.font.name = 'Consolas'
            r.font.size = Pt(max(7.8, font_size - 1.2))
            r.font.bold = base_bold
            r.font.italic = base_italic
        else:
            r = p.add_run(tok)
            r.font.name = font_name
            r.font.size = Pt(font_size)
            r.font.bold = base_bold
            r.font.italic = base_italic


def add_ieee_body(doc, text, indent=True, space_after=2.5):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    p.paragraph_format.line_spacing = 1.08
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(space_after)
    if indent:
        p.paragraph_format.first_line_indent = Inches(0.14)
    add_rich_runs(p, text, font_size=9.5)
    return p


def add_ieee_h1(doc, title):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(9)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(title)
    r.font.name = 'Times New Roman'
    r.font.size = Pt(10)
    r.font.bold = True
    return p


def add_ieee_h2(doc, title):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    p.paragraph_format.space_before = Pt(6)
    p.paragraph_format.space_after = Pt(2)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(title)
    r.font.name = 'Times New Roman'
    r.font.size = Pt(9.5)
    r.font.italic = True
    return p


def add_ieee_item(doc, prefix, text):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    p.paragraph_format.line_spacing = 1.08
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(2.0)
    p.paragraph_format.left_indent = Inches(0.18)
    p.paragraph_format.first_line_indent = Inches(-0.14)
    rp = p.add_run(prefix + ' ')
    rp.font.name = 'Times New Roman'
    rp.font.size = Pt(9.5)
    add_rich_runs(p, text, font_size=9.5)
    return p


def add_ieee_eq(doc, eq_str, num_str, col_width_in=3.45):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(3)
    p.paragraph_format.space_after = Pt(3)
    p.paragraph_format.tab_stops.add_tab_stop(Inches(col_width_in), WD_TAB_ALIGNMENT.RIGHT)
    r = p.add_run(eq_str)
    r.font.name = 'Cambria Math'
    r.font.size = Pt(8.8)
    r.font.italic = True
    rt = p.add_run(f'\t({num_str})')
    rt.font.name = 'Times New Roman'
    rt.font.size = Pt(9.0)


def _tbl_width_dxa(tbl, dxa):
    tblPr = tbl._tbl.tblPr
    for el in list(tblPr):
        if el.tag.endswith('tblW'):
            tblPr.remove(el)
    w = OxmlElement('w:tblW')
    w.set(qn('w:w'), str(dxa))
    w.set(qn('w:type'), 'dxa')
    tblPr.append(w)


def _cell_width_dxa(cell, dxa):
    tcPr = cell._tc.get_or_add_tcPr()
    for el in list(tcPr):
        if el.tag.endswith('tcW'):
            tcPr.remove(el)
    w = OxmlElement('w:tcW')
    w.set(qn('w:w'), str(dxa))
    w.set(qn('w:type'), 'dxa')
    tcPr.append(w)


def add_ieee_table(doc, tbl_num, title, headers, rows, col_ratios, total_w_in=3.48):
    """Authentic IEEE booktabs table: TABLE X centered above, top/header/bottom rules, zero vertical bars."""
    pt1 = doc.add_paragraph()
    pt1.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pt1.paragraph_format.space_before = Pt(6)
    pt1.paragraph_format.space_after = Pt(1)
    pt1.paragraph_format.keep_with_next = True
    r1 = pt1.add_run(f'TABLE {tbl_num}')
    r1.font.name = 'Times New Roman'; r1.font.size = Pt(8.5); r1.font.bold = True

    pt2 = doc.add_paragraph()
    pt2.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pt2.paragraph_format.space_before = Pt(0)
    pt2.paragraph_format.space_after = Pt(3)
    pt2.paragraph_format.keep_with_next = True
    r2 = pt2.add_run(title.upper())
    r2.font.name = 'Times New Roman'; r2.font.size = Pt(8.0)

    total_dxa = int(total_w_in * 1440)
    col_widths = [int(total_dxa * r) for r in col_ratios]
    col_widths[-1] += total_dxa - sum(col_widths)

    tbl = doc.add_table(rows=len(rows) + 1, cols=len(headers))
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    tbl.autofit = False
    _tbl_width_dxa(tbl, total_dxa)

    tblPr = tbl._tbl.tblPr
    for el in list(tblPr):
        if el.tag.endswith('tblBorders'):
            tblPr.remove(el)
    tblPr.append(parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        '<w:top w:val="single" w:sz="8" w:space="0" w:color="000000"/>'
        '<w:bottom w:val="single" w:sz="8" w:space="0" w:color="000000"/>'
        '<w:left w:val="none"/><w:right w:val="none"/>'
        '<w:insideH w:val="single" w:sz="2" w:space="0" w:color="D0D0D0"/>'
        '<w:insideV w:val="none"/>'
        '</w:tblBorders>'
    ))

    # Header row
    hdr = tbl.rows[0]
    hdr._tr.get_or_add_trPr().append(OxmlElement('w:tblHeader'))
    hdr._tr.get_or_add_trPr().append(OxmlElement('w:cantSplit'))
    for j, htxt in enumerate(headers):
        c = hdr.cells[j]
        _cell_width_dxa(c, col_widths[j])
        tcPr = c._tc.get_or_add_tcPr()
        tcPr.append(parse_xml(
            f'<w:tcBorders {nsdecls("w")}>'
            '<w:top w:val="single" w:sz="8" w:color="000000"/>'
            '<w:bottom w:val="single" w:sz="6" w:color="000000"/>'
            '</w:tcBorders>'
        ))
        tcPr.append(parse_xml(
            f'<w:tcMar {nsdecls("w")}><w:top w:w="40" w:type="dxa"/><w:bottom w:w="40" w:type="dxa"/><w:left w:w="50" w:type="dxa"/><w:right w:w="50" w:type="dxa"/></w:tcMar>'
        ))
        p = c.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        p.paragraph_format.space_after = Pt(0)
        p.paragraph_format.line_spacing = 1.02
        add_rich_runs(p, htxt, font_size=8.0, base_bold=True)

    for i, rdata in enumerate(rows):
        row = tbl.rows[i + 1]
        row._tr.get_or_add_trPr().append(OxmlElement('w:cantSplit'))
        for j, val in enumerate(rdata):
            c = row.cells[j]
            _cell_width_dxa(c, col_widths[j])
            tcPr = c._tc.get_or_add_tcPr()
            if i == len(rows) - 1:
                tcPr.append(parse_xml(f'<w:tcBorders {nsdecls("w")}><w:bottom w:val="single" w:sz="8" w:color="000000"/></w:tcBorders>'))
            tcPr.append(parse_xml(
                f'<w:tcMar {nsdecls("w")}><w:top w:w="32" w:type="dxa"/><w:bottom w:w="32" w:type="dxa"/><w:left w:w="50" w:type="dxa"/><w:right w:w="50" w:type="dxa"/></w:tcMar>'
            ))
            p = c.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.04
            add_rich_runs(p, str(val), font_size=7.8)

    sp = doc.add_paragraph()
    sp.paragraph_format.space_before = Pt(0)
    sp.paragraph_format.space_after = Pt(3)


def add_ieee_figure(doc, fig_num, caption, img_path, width_in=3.42):
    pi = doc.add_paragraph()
    pi.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pi.paragraph_format.space_before = Pt(4)
    pi.paragraph_format.space_after = Pt(2)
    pi.paragraph_format.keep_with_next = True
    pi.add_run().add_picture(img_path, width=Inches(width_in))

    pc = doc.add_paragraph()
    pc.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pc.paragraph_format.space_before = Pt(0)
    pc.paragraph_format.space_after = Pt(5)
    add_rich_runs(pc, f'Fig. {fig_num}. {caption}', font_size=8.2)


def add_ieee_algorithm(doc, title, lines, total_w_in=3.48):
    tbl = doc.add_table(rows=2, cols=1)
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    _tbl_width_dxa(tbl, int(total_w_in * 1440))
    tbl._tbl.tblPr.append(parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        '<w:top w:val="single" w:sz="8" w:color="000000"/>'
        '<w:bottom w:val="single" w:sz="8" w:color="000000"/>'
        '<w:left w:val="none"/><w:right w:val="none"/>'
        '<w:insideH w:val="single" w:sz="6" w:color="000000"/>'
        '</w:tblBorders>'
    ))
    c0 = tbl.rows[0].cells[0]
    _cell_width_dxa(c0, int(total_w_in * 1440))
    p0 = c0.paragraphs[0]
    p0.paragraph_format.space_after = Pt(1)
    add_rich_runs(p0, f'**{title}**', font_size=8.3)

    c1 = tbl.rows[1].cells[0]
    _cell_width_dxa(c1, int(total_w_in * 1440))
    p1 = c1.paragraphs[0]
    p1.paragraph_format.space_after = Pt(1)
    p1.paragraph_format.line_spacing = 1.05
    r = p1.add_run('\n'.join(lines))
    r.font.name = 'Consolas'
    r.font.size = Pt(7.3)

    sp = doc.add_paragraph()
    sp.paragraph_format.space_after = Pt(3)


def build_ieee_paper():
    doc = Document()
    normal = doc.styles['Normal']
    normal.font.name = 'Times New Roman'
    normal.font.size = Pt(9.5)

    # =========================================================================
    # SINGLE-COLUMN HEADER: TITLE, SUBTITLE, 4-AUTHOR AFFILIATION GRID
    # =========================================================================
    s0 = doc.sections[0]
    configure_ieee_section(s0, cols=1, continuous=False)

    pt = doc.add_paragraph()
    pt.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pt.paragraph_format.space_before = Pt(0)
    pt.paragraph_format.space_after = Pt(3)
    rt = pt.add_run(
        'Territory Runner: Server-Authoritative Real-Time GPS Territory Capture '
        'and Offline-Resilient Athletic Fitness Architecture'
    )
    rt.font.name = 'Times New Roman'
    rt.font.size = Pt(20)
    rt.font.bold = False

    ps = doc.add_paragraph()
    ps.alignment = WD_ALIGN_PARAGRAPH.CENTER
    ps.paragraph_format.space_after = Pt(8)
    rs = ps.add_run(
        'A Four-Tier Spatial System Combining PostGIS Advisory Locking, Clipper2 Client Parity, '
        'and Conditional On-Device Machine Learning'
    )
    rs.font.name = 'Times New Roman'
    rs.font.size = Pt(10.5)
    rs.font.italic = True

    # 4-Column Author Row
    atbl = doc.add_table(rows=1, cols=4)
    atbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    _tbl_width_dxa(atbl, int(7.25 * 1440))
    atbl._tbl.tblPr.append(parse_xml(
        f'<w:tblBorders {nsdecls("w")}><w:top w:val="none"/><w:bottom w:val="none"/><w:left w:val="none"/><w:right w:val="none"/><w:insideH w:val="none"/><w:insideV w:val="none"/></w:tblBorders>'
    ))
    authors = [
        ('Ayush', 'Dept. of CSE (AI&ML)\nPanipat Inst. of Eng. & Tech.\nSamalkha, Panipat, India\nB.Tech Student Author'),
        ('Gurudutt', 'Dept. of CSE (AI&ML)\nPanipat Inst. of Eng. & Tech.\nSamalkha, Panipat, India\nB.Tech Student Author'),
        ('Avinash', 'Dept. of CSE (AI&ML)\nPanipat Inst. of Eng. & Tech.\nSamalkha, Panipat, India\nB.Tech Student Author'),
        ('[Supervisor Name]', 'Assistant Professor, CSE (AI&ML)\nPanipat Inst. of Eng. & Tech.\nSamalkha, Panipat, India\nProject Supervisor'),
    ]
    for idx, (nm, aff) in enumerate(authors):
        c = atbl.rows[0].cells[idx]
        _cell_width_dxa(c, int(1.8125 * 1440))
        p = c.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_after = Pt(4)
        p.paragraph_format.line_spacing = 1.05
        rn = p.add_run(nm + '\n')
        rn.font.name = 'Times New Roman'; rn.font.size = Pt(10.5)
        ra = p.add_run(aff)
        ra.font.name = 'Times New Roman'; ra.font.size = Pt(8.5); ra.font.italic = True

    # =========================================================================
    # CONTINUOUS SECTION -> TWO-COLUMN IEEE BODY
    # =========================================================================
    s1 = doc.add_section()
    configure_ieee_section(s1, cols=2, continuous=True)

    # Abstract
    pa = doc.add_paragraph()
    pa.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    pa.paragraph_format.space_before = Pt(4)
    pa.paragraph_format.space_after = Pt(3)
    pa.paragraph_format.line_spacing = 1.06
    r_ab = pa.add_run('Abstract—')
    r_ab.font.name = 'Times New Roman'; r_ab.font.size = Pt(9.0); r_ab.font.bold = True; r_ab.font.italic = True
    r_at = pa.add_run(
        'Most consumer fitness trackers record outdoor runs as one-dimensional breadcrumb trails inside a private '
        'workout log, leaving public maps unchanged after each session. Conversely, early location-based mobile '
        'games slice cities into fixed hexagonal cells or street-corner checkpoints that interrupt natural running '
        'pace. This paper presents Territory Runner, an offline-first athletic platform that turns closed outdoor '
        'routes into persistent 2D turf without forcing screen taps mid-run. The Flutter client renders optimistic '
        'local polygon previews via Clipper2 and an azimuthal Shoelace tangent projection, while a Go API backed '
        'by PostgreSQL 16 and PostGIS 3.4 acts as the spatial authority. Inside each capture transaction, the backend '
        'acquires a transaction-scoped advisory lock (pg_advisory_xact_lock), clips shielded rival regions via '
        'ST_Difference before player ST_Union, evaluates geodesic net-new plus stolen square meters, and updates '
        'area-weighted territory strength decaying at 15% per day. Unsynced runs stay safe in AES-256 encrypted Hive '
        'boxes recovered non-destructively via BoxQuarantineService. We evaluate ML anti-cheat classifiers across '
        '311,383 real GeoLife v1.3 windows (LightGBM PR-AUC = 0.9456), showing why server bans stay deterministic '
        'while pure-Dart monotone quantile trees predict [P10, P90] calorie ranges locally (0.764 kcal/min MAE) and a '
        '72,710-parameter PyTorch network handles adaptive pacing. Verification confirms 804/804 Flutter tests, 11 Go '
        'packages, < 0.5% geometry error across 17 shared fixtures, and a 72.59 MB release APK.'
    )
    r_at.font.name = 'Times New Roman'; r_at.font.size = Pt(9.0); r_at.font.bold = True

    pk = doc.add_paragraph()
    pk.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    pk.paragraph_format.space_after = Pt(6)
    pk.paragraph_format.line_spacing = 1.05
    r_k1 = pk.add_run('Index Terms—')
    r_k1.font.name = 'Times New Roman'; r_k1.font.size = Pt(9.0); r_k1.font.bold = True; r_k1.font.italic = True
    r_k2 = pk.add_run(
        'Location-Based Fitness, Spatial Concurrency, PostGIS, Advisory Locks, Clipper2, Zero-Velocity Update (ZUPT), '
        'Offline-First Storage, Quantile Regression, Mobile Computing.'
    )
    r_k2.font.name = 'Times New Roman'; r_k2.font.size = Pt(9.0); r_k2.font.bold = True

    # I. INTRODUCTION
    add_ieee_h1(doc, 'I. INTRODUCTION')
    add_ieee_body(
        doc,
        'Over the past decade, smartphone applications such as Strava, Nike Run Club, and Google Fit have popularized '
        'GPS workout logging [1]. Using mobile GNSS chips, these apps compute distance, split pace, moving time, and '
        'rough calorie expenditure cleanly. However, once an athlete taps finish, the route stays a static line inside '
        'a chronological feed. Jogging around the same neighborhood park fifty mornings in a row builds workout history '
        'without creating any persistent territory state on the city map.'
    )
    add_ieee_body(
        doc,
        'Early location-based games including Ingress, Pokemon GO, and Turf brought map strategy outdoors, yet they '
        'discretize cities into rigid hierarchical grids (Google S2 or Uber H3 hexagons) or pre-placed portals [6], [7]. '
        'Players often must slow down or stop at intersections to tap checkpoints, breaking aerobic rhythm and decoupling '
        'territory shapes from the actual roads covered. Building a continuous loop-capture running app that stays fair '
        'under noisy mobile GPS, weak cellular connectivity, and competitive rivals introduces four concrete technical problems:'
    )
    add_ieee_item(
        doc, 'A.',
        '*Repeat-Run XP Inflation:* Naive games rewarding points strictly from enclosed loop area allow users to walk the '
        'same 10,000 m2 block repeatedly and gain unlimited XP without claiming new ground.'
    )
    add_ieee_item(
        doc, 'B.',
        '*Concurrent Race Conditions and Double Ownership:* Overlapping loops uploaded seconds apart can read stale geometry, '
        'and failing to subtract shielded rival turf before unioning causes two players to own the same ground.'
    )
    add_ieee_item(
        doc, 'C.',
        '*GPS Drift, Background Throttling, and KeyStore Loss:* Stationary GNSS multipath noise adds phantom distance at '
        'traffic signals, while wiping unreadable encrypted local storage (`deleteBoxFromDisk`) permanently erases unsynced workouts.'
    )
    add_ieee_item(
        doc, 'D.',
        '*Home Address Exposure and Unfair Anti-Cheat Bans:* Publishing raw polylines leaks home origins, and pure-GPS ML '
        'classifiers risk falsely flagging legitimate runners or cyclists near slow urban buses.'
    )
    add_ieee_body(
        doc,
        'To resolve these four challenges, we engineered Territory Runner, an offline-first spatial fitness architecture '
        'combining a Flutter mobile client with an authoritative Go and PostgreSQL 16 + PostGIS 3.4 backend. Our primary '
        'contributions in this work are:'
    )
    add_ieee_item(doc, '1)', '*Server-Authoritative Net-New Geometry:* Atomic PostGIS `pg_advisory_xact_lock` transactions that subtract active shielded turf via `ST_Difference` prior to player `ST_Union`, rewarding only net-new plus stolen square meters.')
    add_ieee_item(doc, '2)', '*Sub-0.5% Client-Server Parity:* Equidistant azimuthal Shoelace area previews in Dart (`Clipper2`) verified against PostGIS geography across 17 shared JSON fixtures.')
    add_ieee_item(doc, '3)', '*Non-Destructive Offline Resilience:* Four-stage signal hygiene (`ZUPT` cutting stationary drift from `+728 m` to `0.0 m`), AES-256 encrypted Hive queues with `BoxQuarantineService`, and `2s–60s` exponential backoff.')
    add_ieee_item(doc, '4)', '*Selective, Honest Machine Learning:* Rejection of server ML bans after evaluating 311,383 GeoLife windows (`31.04%` urban bus recall), paired with pure-Dart monotone LightGBM calorie intervals (`0.764 kcal/min` MAE) and an RTX 5070-trained multi-task pacing network (`72,710` params).')
    add_ieee_item(doc, '5)', '*Dual-Layer Privacy & Athletic Continuity:* Client/server exclusion circles (`50–2000 m`), Demo Mode isolation, Couch-to-5K / Pace Builder rolling plans, and an audited calm OLED UI.')

    # II. RELATED WORK
    add_ieee_h1(doc, 'II. RELATED WORK AND SPATIAL DESIGN CHOICES')
    add_ieee_h2(doc, 'A. Activity Trackers vs. Discrete Grid Location Games')
    add_ieee_body(
        doc,
        'Commercial trackers record GPX or TCX sequences well [5] and group popular stretches into public segment '
        'leaderboards, yet road segments stay 1D lines lacking territorial defense decay. Conversely, discrete spatial grids '
        'like S2 and H3 give O(1) cell indexing but disconnect claimed geometry from continuous real-world loops. Continuous '
        '2D boolean operations via integer-scaled Vatti clipping (`Clipper2`) [7] on mobile clients paired with `EPSG:4326` '
        'spheroidal PostGIS storage [6] preserve exact loop shapes while preventing equatorial projection skew.'
    )
    add_ieee_h2(doc, 'B. Spatial Concurrency Control Trade-Offs')
    add_ieee_body(
        doc,
        'Multi-user spatial updates require isolation when neighboring athletes finish runs simultaneously. Optimistic '
        'Concurrency Control (OCC) executes expensive PostGIS overlays optimistically and aborts losing writes, wasting CPU '
        'under contention. External distributed lock managers such as Redlock require extra stateful cluster nodes and risk '
        'lease split-brain on runtime stalls. Using PostgreSQL’s native `pg_advisory_xact_lock` [15] serializes overlapping '
        'territory edits directly inside the database engine with zero external daemon dependencies and guaranteed unlock on '
        '`COMMIT` or `ROLLBACK`.'
    )
    add_ieee_h2(doc, 'C. Biomechanical Energy Modeling and GNSS Mode Detection')
    add_ieee_body(
        doc,
        'Single-constant calorie formulas (`distance * mass * 1.036`) overlook steep slope mechanics and rest intervals. '
        'Exercise physiology literature combines ACSM metabolic equations [1], Minetti et al. fifth-order grade polynomials [2], '
        'and Mifflin-St Jeor resting expenditure [3], while Conformalized Quantile Regression (CQR) [14] calibrates honest '
        'interval widths under noisy smartphone speeds. For cheat screening, Microsoft GeoLife v1.3 [9] enables strict '
        'Leave-One-User-Out cross-validation (`GroupKFold`) to measure urban traffic false positives honestly without leaking subjects.'
    )

    add_ieee_table(
        doc,
        tbl_num='I',
        title='Comparison of Passive Trackers, Grid Games, and Territory Runner',
        headers=['Dimension', 'Trackers (Strava/NRC)', 'Grid Games (Ingress/Turf)', 'Territory Runner'],
        rows=[
            ['Spatial Unit', '1D Route Polylines', 'Fixed S2/H3 Grid Cells', 'Continuous 2D Polygons'],
            ['Concurrency', 'Single-User Append', 'OCC / Portal Timers', '`pg_advisory_xact_lock`'],
            ['Offline Sync', 'Local Log Only', 'Requires Live Network', 'AES-256 Hive + Quarantine'],
            ['Home Privacy', 'Endpoint Blur', 'Exposed Portal Visits', '50–2000 m Client + WS Mute'],
            ['Defense', 'None', 'Manual Recharge', '120m Shield + -15%/d Decay'],
            ['Energy ML', 'Flat Factor Point', 'None', 'Monotone [P10, P50, P90]'],
        ],
        col_ratios=[0.20, 0.25, 0.27, 0.28],
        total_w_in=3.48
    )

    # III. MATHEMATICAL FORMULATION AND ALGORITHMS
    add_ieee_h1(doc, 'III. MATHEMATICAL FORMULATION AND ALGORITHMS')
    add_ieee_h2(doc, 'A. Azimuthal Tangent Projection and Shoelace Area')
    add_ieee_body(
        doc,
        'Computing exact WGS84 spheroid integrals on a 60 FPS UI thread degrades scrolling fluidity, while planar degree '
        'polygons suffer severe latitude skew (noticeable at 29.2 deg N). Both Dart (`polygon_enclosure_engine.dart`) and Go '
        '(`shoelace.go`) project vertices `(lambda_i, phi_i)` relative to loop centroid `(lambda_0, phi_0)` using WGS84 radius '
        '`R = 6,378,137.0 m`:', indent=True
    )
    add_ieee_eq(doc, 'x_i = R(lambda_i - lambda_0)cos((phi_i + phi_0)/2),  y_i = R(phi_i - phi_0)', '1')
    add_ieee_eq(doc, 'A = 0.5 * | sum_{i=0}^{n-1} (x_i y_{i+1} - x_{i+1} y_i) |', '2')

    add_ieee_h2(doc, 'B. Dynamic GPS-Scaled Loop Closure and Hygiene')
    add_ieee_body(
        doc,
        'When segment `P_{n-1}P_n` crosses an earlier segment `P_j P_{j+1}` (`intersectionEpsilon = 1e-13` collinear check), '
        'the extracted cycle `[P_int, P_{j+1}, ..., P_{n-1}, P_int]` seals automatically while keeping the approach stem for '
        'chained multi-loop capture. Otherwise, proximity closure adapts to GPS horizontal accuracy `Accuracy_m`:'
    )
    add_ieee_eq(doc, 'R_eff = clamp(25.0 m, 50.0 m, 35.0 + (Accuracy_m - 10.0) * 0.4)', '3')
    add_ieee_body(
        doc,
        'Needle slivers failing isoperimetric quotient `4*pi*A / P^2 < 0.02` are rejected, out-and-back collinear spurs are '
        'trimmed, and GNSS gaps exceeding `15.0 s` split the track cleanly.'
    )

    add_ieee_h2(doc, 'C. Shield Clipping, Net-New Accounting, and Weighted Decay')
    add_ieee_body(
        doc,
        'Inside `postgres.go` and `memory.go`, active shielded rival geometries `R_shield` (`cooldown_until > NOW()`, `120 min` '
        'shield) are subtracted via `ST_Difference` before unioning into the runner polygon `G_old`:'
    )
    add_ieee_eq(doc, r'C_claim = Loop_raw \ Union_{r in R_shield} Geom(r)', '4')
    add_ieee_eq(doc, 'net_new = Area(ST_Union(G_old, C_claim)) - Area(G_old)', '5')
    add_ieee_eq(doc, 'gained = net_new + A_stolen;   XP = max(5, round((gained + 0.5*A_weak)/20))', '6')
    add_ieee_body(
        doc,
        'XP triggers only when `gained >= 25.0 m2` (daily cap `10,000 XP/day`). Strength updates proportionally by area '
        '(`S_eff` decays lazily at `15.0` points per 24h) so running one edge heals only that defended slice:'
    )
    add_ieee_eq(doc, 'S_new = [ S_eff * A_undist + 100 * (A_defended + net_new) ] / A_total', '7')

    add_ieee_h2(doc, 'D. Algorithm 1 and Authoritative Spatial Invariants')
    add_ieee_algorithm(
        doc,
        'Algorithm 1: Server-Authoritative Spatial Conquest Transaction',
        [
            'Input: Verified Track T, Activity act, UID u, IdempotencyKey k',
            '1: if CheckIdempotency(k) exists then return cached RunResult (409 on UID mismatch)',
            '2: if T.simulated == true then reject HTTP 400 SIMULATED_RUN_REJECTED',
            '3: if not DetectorPass(T, act) then reject HTTP 422 ANOMALY_REJECTED',
            '4: Loops <- ExtractValidLoops(T, act)  // 1e-13 collinear, Q_iso >= 0.02',
            '5: BEGIN TX;  Acquire pg_advisory_xact_lock("territory_spatial_global_lock")',
            '6: Shielded <- QueryRivals(cooldown_until > NOW(), ST_Intersects(Loops))',
            '7: C_claim <- ST_MakeValid(ST_Difference(Loops, Shielded))',
            '8: net_new <- GeodesicArea(ST_Union(G_old, C_claim)) - GeodesicArea(G_old)',
            '9: A_stolen <- CarveUnshieldedRivals(C_claim); CleanSlivers(< 2.0 m2)',
            '10: UpdateWeightedStrength(Eq. 7); Set cooldown = NOW() + 120m; COMMIT',
            '11: AsyncNotify(FCM_v1, 5s timeout); return HTTP 201 RunResponse'
        ],
        total_w_in=3.48
    )

    add_ieee_body(
        doc,
        '**Theorem 1 (Mutual Exclusivity of Territory Ownership):** *Under Algorithm 1, no non-empty region of positive '
        'geodesic measure can be simultaneously owned by attacker `u` and any rival `r` after commit.*\n'
        '*Proof:* Inside an exclusive `pg_advisory_xact_lock` critical section, either rival `r` holds an active shield '
        '(`r in Shielded`), in which case `C_claim` equals `Loops \\ Union Geom(r)` so `C_claim cap Geom(r) = emptyset`, '
        'or `r` is unshielded and step 9 updates `Geom(r) <- Geom(r) \\ C_claim` before commit, again guaranteeing '
        '`Area(Geom(u) cap Geom(r)) = 0` up to PostGIS sliver cleanup (`< 2.0 m2`). Q.E.D.',
        indent=False
    )
    add_ieee_body(
        doc,
        '**Theorem 2 (Bounded Zero-Inflation on Re-Runs):** *Repeating an identical path wholly within a user’s existing '
        'territory produces strictly zero net-new area gain (`net_new = 0 m2`).*\n'
        '*Proof:* Since `C_claim subseteq G_old`, set union monotonicity yields `ST_Union(G_old, C_claim) = G_old`, making '
        '`Area(G_old union C_claim) - Area(G_old) = 0`. Equation (7) still updates `S_new` smoothly toward 100%, rewarding '
        'defense without leaderboard farming. Q.E.D.',
        indent=False
    )
    add_ieee_body(
        doc,
        '**Theorem 3 (Guaranteed Non-Crossing Quantile Calories):** *For any valid kinematic input `x`, on-device LightGBM '
        'output satisfies `RMR <= P10(x) <= P50(x) <= P90(x)` with monotone response in mass, speed, positive grade, and climb rate.*\n'
        '*Proof:* Base learners enforce `monotone_constraints = [1, 1, 1, 0, 1]`, and runtime post-processing clamps predictions '
        'against Mifflin-St Jeor RMR and sorts pairwise envelope bounds cleanly (`max(p10, min)`). Q.E.D.',
        indent=False
    )

    # IV. FOUR-TIER ARCHITECTURE & IMPLEMENTATION
    add_ieee_h1(doc, 'IV. FOUR-TIER ARCHITECTURE AND SYSTEM PIPELINE')
    add_ieee_body(
        doc,
        'To balance responsive outdoor UI interaction against cheat-proof spatial locking, Territory Runner separates runtime '
        'duties across four layers (Fig. 1). Tier 1 comprises 261 Dart files across 13 feature modules (`auth`, `home`, `map`, '
        '`gameplay`, `history`, `training`, `social`, `profile`, `coach`, `gallery`, `onboarding`, `routing`, `security`) backed by '
        '`Provider` state isolation. Tier 2 runs Go (`chi/v5`) handling Firebase RS256 JWT validation, `2 MB` body limits, kinematic '
        'physics checks (`detector.go`), Gemini 2.5 Flash coaching proxy, and a `singleflight`-coalesced WebSocket hub (`ws/hub.go`). '
        'Tier 3 manages 18 PostgreSQL 16 + PostGIS 3.4 SQL migrations (`000001`–`000018`, Table II) mirrored by a zero-Docker in-memory '
        'parity store (`memory.go`), while Tier 4 executes offline Python ML training and 17 golden test fixtures.'
    )
    add_ieee_figure(
        doc, 1,
        'Decoupled four-tier Territory Runner architecture and zero-biometric privacy boundary.',
        os.path.join(FIGS_DIR, 'fig_4_1_architecture.png'),
        width_in=3.45
    )

    add_ieee_table(
        doc,
        tbl_num='II',
        title='PostGIS 3.4 Relational and Spatial Database Schema (18 Migrations)',
        headers=['Table', 'Keys / Spatial Index', 'Core Cadastral & Privacy Role'],
        rows=[
            ['`users`', 'UUID PK, `runner_code`', 'Athlete profile, `RUN-XXXXXX` code, XP, `share_runs` opt-in, cascade root.'],
            ['`territories`', 'PK, `GiST(geom)` 4326', 'Owned `MultiPolygon`, `area_sqm`, `strength`, `cooldown_until`, `last_decayed_at`.'],
            ['`runs`', 'PK, `UNIQUE(uid, idem)`', 'Idempotent logs storing `area_claimed`, `area_stolen`, `activity_type`, `steps`.'],
            ['`duels`', 'PK, `uq_duels_active`', '24h modality-locked challenges (`0–1000 XP`), `chk_duels_no_self`.'],
            ['`privacy_zones`', 'PK, `user_id` FK', 'Up to 5 circular exclusion zones (`50–2000 m`) cascading on `DELETE /v1/me`.'],
            ['`crews`/`kudos`', 'PK, `UNIQUE(run, uid)`', 'Teams capped at 10 athletes; structured kudos reactions (`kudos/clap/fire/strong`).'],
        ],
        col_ratios=[0.22, 0.28, 0.50],
        total_w_in=3.48
    )

    add_ieee_h2(doc, 'A. Signal Hygiene, Encrypted Hive Storage, and Quarantine')
    add_ieee_body(
        doc,
        'Raw mobile GNSS streams experience 35 m urban reflections, start-stop hysteresis jitter, and corrupted key restores. '
        '`SpeedSmoothingPipeline` drops fixes noisier than `30.0 m` and filters speed across a 4.0-second window. `AutoPauseEngine` '
        'enforces hysteresis (`< 2.5 km/h` for 3s pauses after a 10s startup grace period; `>= 3.0 km/h` resumes), while a 2D '
        'Cartesian Kalman filter with ZUPT (`smoothedSpeedKmh < 1.2 km/h`) freezes phantom accumulation—verified in stationary desk logs '
        'cutting `+728 m` drift to `0.0 m` (Fig. 2).'
    )
    add_ieee_body(
        doc,
        'Finished workouts flush to `unsynced_runs_v2` encrypted under `HiveAesCipher` with KeyStore keys and `android:allowBackup="false"`. '
        '`BoxQuarantineService` isolates corrupted box files to timestamped recovery backups instead of deleting data, while '
        '`SyncQueueService` retries transient faults with `2s` to `60s` exponential backoff (±25% jitter) and quarantines permanent '
        '`4xx` rejections (`ANOMALY_REJECTED`, `INVALID_LOOP`) into `rejected_runs_v1`.'
    )
    add_ieee_figure(
        doc, 2,
        'Real-time GNSS signal hygiene pipeline and non-destructive Hive recovery state machine.',
        os.path.join(FIGS_DIR, 'fig_5_2_signal_offline.png'),
        width_in=3.45
    )

    add_ieee_h2(doc, 'B. Dual-Layer Privacy Zones and Singleflight WebSocket Hub')
    add_ieee_body(
        doc,
        'Athletes define up to 5 privacy exclusion zones (`50–2000 m`). Local `ExplorationService` (`0.001 deg` fog cells) and GPX '
        'exporters skip coordinates inside active circles, while Go `MaskPath` strips friend-feed paths and `ws/hub.go` suppresses '
        'live presence broadcasts inside exclusion zones (using a 5s presence delay and `singleflight.Group` DB coalescing with `60s` friend TTL).'
    )

    add_ieee_h2(doc, 'C. On-Device Surrogate ML Engines')
    add_ieee_body(
        doc,
        'Rather than sending weight, height, age, or biological gender to servers, `CalorieModelEngine` runs exported monotone LightGBM '
        'quantile trees (`605.5 KB`, SHA-256 `d00dfa74...`) trained on 120,000 noisy ACSM/Minetti samples. Likewise, `TacticalAiEngine` '
        'evaluates a 72,710-parameter residual PyTorch network (`TacticalGuardianNet`, `1.51 MB`, SHA-256 `02a828d0...`, trained 100 epochs '
        'on RTX 5070 in CUDA 12.8 across 100,000 synthetic telemetry points) outputting adaptive incursion sprint speeds, crate detours, and ghost multipliers.'
    )

    # V. EXPERIMENTAL EVALUATION AND BENCHMARKS
    add_ieee_h1(doc, 'V. EXPERIMENTAL EVALUATION AND BENCHMARK RESULTS')
    add_ieee_h2(doc, 'A. Automated Verification, Cross-Language Parity, and Build Output')
    add_ieee_body(
        doc,
        'All client and backend suites ran fresh on Windows (`Flutter 3.47.3`, `Dart 3.13.3`, `Go 1.27.0`, `Python 3.14.6`). Note '
        'cleanly that local Go checks verified all 11 tested packages via hermetic memory parity stores while Docker Desktop was inactive; '
        'live PostgreSQL/PostGIS container tests execute on Linux GitHub Actions CI. Table III summarizes observed metrics.'
    )
    add_ieee_table(
        doc,
        tbl_num='III',
        title='Reproducible Automated Test, Parity, and Build Verification',
        headers=['Verification Check', 'Observed Result', 'Scope / Boundary'],
        rows=[
            ['`dart format` Check', '382 files, 0 changed', 'Complete Dart client tree'],
            ['`flutter analyze`', '0 warnings (`72.5 s`)', '`--fatal-warnings` clean'],
            ['`flutter test` Suite', '**804 / 804 passed**', 'Unit, widget, F1–F6, 2.0x text'],
            ['`go vet` & `go test`', '**11 / 11 pkgs passed**', 'Hermetic Go store (Docker in CI)'],
            ['Golden Fixtures', '`< 0.5%` area delta', '17 shared JSON Dart/Go specs'],
            ['Android Release APK', '**72.59 MB** compiled', 'R8 minified, targetSdk 36'],
        ],
        col_ratios=[0.30, 0.32, 0.38],
        total_w_in=3.48
    )

    add_ieee_h2(doc, 'B. GeoLife GPS-Only Anti-Cheat LOUO-CV & Adversarial Stress')
    add_ieee_body(
        doc,
        'To test ML vehicle detection fairly without accelerometer leakage, we evaluated four models on **311,383 windows from '
        '61 users** in Microsoft GeoLife v1.3 (`ml/reports/eval.md`) using 22 GPS-only features and 5-fold Leave-One-User-Out CV '
        '(`1,000` bootstrap iterations, Table IV, Fig. 3). Because `ml/data/app_traces/` contains 0 real phone IMU traces, Tier 2 '
        'cadence scoring stays disabled (`ENABLE_CADENCE_MODEL=false`) by default.'
    )
    add_ieee_table(
        doc,
        tbl_num='IV',
        title='GeoLife v1.3 LOUO-CV Benchmark (311,383 Windows, 22 GPS Features)',
        headers=['Model', 'PR-AUC (95% CI)', 'Rec@1%FPR', 'ECE', 'Latency'],
        rows=[
            ['Rule Baseline', '0.9129 `[.908,.917]`', '39.17%', '0.1285', '26.2 us'],
            ['Logistic Reg.', '0.9377 `[.934,.941]`', '47.18%', '0.0493', '24.4 us'],
            ['**LightGBM**', '**0.9456** `[.942,.949]`', '**55.36%**', '**0.0352**', '8.9 us'],
            ['1D-CNN+GRU', '0.9361 `[.932,.940]`', '52.85%', '0.0378', '**4.3 us**'],
        ],
        col_ratios=[0.24, 0.30, 0.17, 0.14, 0.15],
        total_w_in=3.48
    )
    add_ieee_body(
        doc,
        'Critically, per-modality breakdowns at 1% FPR exposed why black-box GPS classifiers cannot safely enforce backend bans: '
        'while LightGBM achieved `92.80%` train recall (`0.00%` run FPR), stop-and-go city buses scored only `31.04%` recall and '
        'legitimate walkers experienced `1.21%` false positives (`bike` `0.64%` FPR). On 1,200 synthetic spoofing tests, ML also '
        'missed geographic offset replays (`0%–48%`). Keeping server gates deterministic (`detector.go`: `25/10/50 km/h` instant limits '
        'plus `is_mocked`) gives zero false athlete bans while preserving `ml_ensemble.go` for future IMU logs.'
    )
    add_ieee_figure(
        doc, 3,
        'Precision-Recall and calibration reliability across 5-fold LOUO-CV on GeoLife v1.3.',
        os.path.join(ASSETS_DIR, 'pr_curves.png'),
        width_in=3.35
    )

    add_ieee_h2(doc, 'C. Calorie Surrogate Stratified Accuracy and Tactical Net Training')
    add_ieee_body(
        doc,
        'On 17,898 held-out test records (`ml/calories/report.md`, Fig. 4, Table V), monotone LightGBM P50 cut calorie burn MAE from '
        '`3.518 kcal/min` (flat factor) to **`0.764 kcal/min`** (`78.3%` overall reduction, `-0.001 kcal/min` mean bias), while `[P10, P90]` '
        'intervals covered `83.35%` of test targets against an `80.0%` ideal. `TacticalGuardianNet` converged to `best_val_loss = 7.67e-6` '
        'on the RTX 5070 (`0.0043 m/s` sprint MAE, `0.0002` ghost quantile MAE).'
    )
    add_ieee_table(
        doc,
        tbl_num='V',
        title='Stratified Calorie Burn Rate MAE (kcal/min): Surrogate P50 vs. Flat Baseline',
        headers=['Regime Band', 'N', 'Surrogate P50', 'Flat Factor', 'Reduction'],
        rows=[
            ['Walk (`0.5–6.5 km/h`)', '5,608', '`0.524`', '`2.536`', '79.3%'],
            ['Run (`10–15 km/h`)', '4,780', '`0.896`', '`5.332`', '83.2%'],
            ['Steep Ascent (`>+6%`)', '4,478', '`0.904`', '`6.000`', '84.9%'],
            ['Steep Descent (`<-6%`)', '4,550', '`0.624`', '`4.713`', '86.8%'],
            ['**Global Test Set**', '17,898', '**`0.764`**', '`3.518`', '**78.3%**'],
        ],
        col_ratios=[0.30, 0.14, 0.19, 0.19, 0.18],
        total_w_in=3.48
    )
    add_ieee_figure(
        doc, 4,
        'Stratified energy expenditure MAE comparing LightGBM P50 surrogate and flat factor baseline.',
        os.path.join(FIGS_DIR, 'fig_6_8_calorie_benchmarks.png'),
        width_in=3.45
    )

    add_ieee_h2(doc, 'D. Four-Week Economy Balance & UI Fluidity')
    add_ieee_body(
        doc,
        'Running `scripts/balance_simulation.py` over four weeks confirms balanced territory dynamics across Casual (`2 runs/wk`, '
        'reaching `82,507 m2`, Lvl 6, `3.2%` strength), Daily (`5 runs/wk`, `541,964 m2`, Lvl 16), and Power (`7 runs/wk`, `1,648,607 m2`, '
        'Lvl 30, capped below `10,000 XP/day`) archetypes (Fig. 5). On client UI profiling (`emulator-5554` & Samsung `SM G990B2`), '
        'stripping `BackdropFilter` `sigma 20` blurs over OpenStreetMap tiles, simplifying mini-map polygons by `> 95%` via RDP, '
        'tuning the startup `AppIntroGate` curve cleanly to `2200 ms`, and testing `2.0x` font scaling preserved responsive layouts with zero RenderFlex overflow.'
    )
    add_ieee_figure(
        doc, 5,
        'Four-week cumulative owned area and average territory decay across athlete profiles.',
        os.path.join(FIGS_DIR, 'fig_6_9_economy_sim.png'),
        width_in=3.45
    )

    # VI. PRIVACY, SECURITY AND DEPLOYMENT IMPLICATIONS
    add_ieee_h1(doc, 'VI. PRIVACY-BY-DESIGN AND DEPLOYMENT GOVERNANCE')
    add_ieee_body(
        doc,
        'Territory Runner isolates sensitive health attributes strictly on-device (`SharedPreferences` and Hive), aligned with '
        'data-minimization guidelines under India’s DPDP Act and GDPR without claiming third-party legal audits. Inspecting `submitRun` '
        'confirms mass, height, age, calories, steps, and exploration cells never enter `POST /v1/runs`. Friend feed sharing defaults to '
        '`false`, `DELETE /v1/me` cascades all user records cleanly, `RUN-XXXXXX` friend tags prevent user enumeration, and simulated demo '
        'runs (`SIMULATED_RUN_REJECTED`) remain strictly isolated from synced leaderboards and weekly Monday UTC leagues.'
    )

    # VII. COMPLEXITY, LIMITATIONS AND FUTURE WORK
    add_ieee_h1(doc, 'VII. COMPUTATIONAL COMPLEXITY, LIMITATIONS, AND FUTURE WORK')
    add_ieee_body(
        doc,
        'Long endurance runs up to `20,000` fixes demand bounded compute and spatial query latency (Table VI). Real-time Kalman/ZUPT '
        'gates execute in `O(1)` per 1 Hz fix, mini-map RDP simplification runs in `O(N_v log N_v)` average time, and PostGIS GiST '
        'filtering shrinks candidate territory intersections to `O(log M + k)` prior to `ST_Difference`.'
    )
    add_ieee_table(
        doc,
        tbl_num='VI',
        title='Algorithmic Time and Space Complexity Across Subsystems',
        headers=['Pipeline Component', 'Time Bound', 'Space Bound', 'Execution Target'],
        rows=[
            ['2D Kalman + ZUPT', '`O(1)` per fix', '`O(1)` fixed state', 'Dart Main Isolate'],
            ['RDP Mini-Map Decimator', '`O(N_v log N_v)`', '`O(N_v)` polyline', 'Client Canvas UI'],
            ['LightGBM Quantile Eval', '`O(T * D)` depth', '`605.5 KB` JSON', 'Client On-Device'],
            ['PostGIS GiST + Clipping', '`O(log M + k)`', '`O(k)` overlaps', 'Server Tx Lock'],
        ],
        col_ratios=[0.32, 0.23, 0.22, 0.23],
        total_w_in=3.48
    )
    add_ieee_body(
        doc,
        '*Honest Limitations and Future Directions:* (1) `ml/data/app_traces/` currently holds zero real smartphone accelerometer+GPS logs, '
        'keeping Tier 2 IMU anti-cheat gated until >= 30 diverse human traces are collected; (2) both LightGBM calorie and `TacticalGuardianNet` '
        'models trained as smooth surrogates on synthetic equation/heuristic samples rather than metabolic cart VO2 trials; (3) local '
        'Windows tests exercised Go packages via hermetic stores while PostgreSQL container integration runs in CI; and (4) future updates '
        'will gather outdoor 120 Hz hardware frame timings alongside Health Connect / HealthKit heart-rate calibration.'
    )

    # VIII. CONCLUSION
    add_ieee_h1(doc, 'VIII. CONCLUSION')
    add_ieee_body(
        doc,
        'We presented Territory Runner, an offline-resilient mobile platform uniting organic loop-capture running with strict '
        'server-authoritative geospatial ownership. Using `pg_advisory_xact_lock`, shielded `ST_Difference` subtraction prior to union, '
        'net-new accounting, and area-weighted lazy decay eliminates repeat-run farming and double territory ownership. Pairing deterministic '
        'server physics rules (validated against 311,383 GeoLife windows to prevent urban transit false bans) with encrypted Hive quarantine, '
        'dual-layer `50–2000 m` privacy zones, and local `[P10, P50, P90]` calorie models produces a practical, reproducible software architecture '
        'verified across 804 Flutter tests, 11 Go packages, 17 shared fixtures, and Android release packaging.'
    )

    # ACKNOWLEDGMENT (IEEE style)
    add_ieee_h1(doc, 'ACKNOWLEDGMENT')
    add_ieee_body(
        doc,
        'We thank our project supervisor [Supervisor Name], Prof. (Dr.) Devendra Prasad (HOD, CSE-AI&ML), and Dr. Shakti Kumar '
        '(Director), Panipat Institute of Engineering & Technology (PIET), Samalkha, for compute resources and academic guidance '
        'throughout this Minor Project-I investigation.',
        indent=False
    )

    # REFERENCES
    add_ieee_h1(doc, 'REFERENCES')
    refs = [
        '[1] American College of Sports Medicine (ACSM), *ACSM\'s Guidelines for Exercise Testing and Prescription*, 11th ed., Wolters Kluwer, 2021.',
        '[2] A. E. Minetti, C. Moia, G. S. Roi, D. Susta, and G. Ferretti, "Energy cost of walking and running at extreme uphill and downhill slopes," *J. Appl. Physiol.*, vol. 93, no. 3, pp. 1039–1046, 2002.',
        '[3] M. D. Mifflin, S. T. St Jeor, L. A. Hill, B. J. Scott, S. A. Daugherty, and Y. O. Koh, "A new predictive equation for resting energy expenditure in healthy individuals," *Am. J. Clin. Nutr.*, vol. 51, no. 2, pp. 241–247, 1990.',
        '[4] J. C. Martin, D. L. Milliken, J. E. Cobb, K. L. McFadden, and A. R. Coggan, "Validation of a mathematical model for road cycling power," *J. Appl. Biomech.*, vol. 14, no. 3, pp. 276–291, 1998.',
        '[5] D. H. Douglas and T. K. Peucker, "Algorithms for the reduction of points required to represent a digitized line or its caricature," *Cartographica*, vol. 10, no. 2, pp. 112–122, 1973.',
        '[6] PostGIS Project Steering Committee, *PostGIS 3.4 Spatial and Geographic Objects for PostgreSQL Manual (EPSG:4326 Geography & GiST)*, OSGeo, 2024.',
        '[7] A. Johnson, *Clipper2: Polygon Clipping, Offsetting and Boolean Operations Library*, Open-Source Geometry Engine Documentation, 2023.',
        '[8] OpenStreetMap Foundation, *OpenStreetMap Tile Usage Policy and Raster Cartography Guidelines*, OSM Wiki, 2025.',
        '[9] Y. Zheng, L. Zhang, X. Xie, and W.-Y. Ma, "GeoLife GPS Trajectories Dataset Version 1.3," Microsoft Research Asia, 2012.',
        '[10] Go Authors and Chi Contributors, *Go Language Runtime & Chi v5 Idiomatic HTTP Router Documentation*, 2025.',
        '[11] Google Flutter & Dart Teams, *Flutter 3.47 UI Framework, Provider State Management & Impeller Documentation*, Google LLC, 2026.',
        '[12] G. Ke et al., "LightGBM: A Highly Efficient Gradient Boosting Decision Tree," in *Adv. Neural Inf. Process. Syst. (NeurIPS)*, 2017.',
        '[13] A. Paszke et al., "PyTorch: An Imperative Style, High-Performance Deep Learning Library," in *NeurIPS*, 2019.',
        '[14] Y. Romano, E. Patterson, and E. Candes, "Conformalized Quantile Regression," in *NeurIPS*, 2019.',
        '[15] PostgreSQL Global Development Group, *PostgreSQL 16 Explicit Locking and Advisory Locks Documentation*, 2024.',
        '[16] R. E. Kalman, "A new approach to linear filtering and prediction problems," *J. Basic Eng.*, vol. 82, no. 1, pp. 35–45, 1960.',
        '[17] J. B. Kuipers, *Quaternions and Rotation Sequences / Dead-Reckoning Navigation Filtering*, Princeton Univ. Press, 1999.',
        '[18] A. Guttman, "R-trees: A dynamic index structure for spatial searching," in *Proc. ACM SIGMOD*, 1984, pp. 47–57.',
    ]
    for ref in refs:
        pr = doc.add_paragraph()
        pr.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
        pr.paragraph_format.left_indent = Inches(0.22)
        pr.paragraph_format.first_line_indent = Inches(-0.22)
        pr.paragraph_format.space_before = Pt(0)
        pr.paragraph_format.space_after = Pt(1.5)
        pr.paragraph_format.line_spacing = 1.03
        add_rich_runs(pr, ref, font_size=8.0)

    doc.save(IEEE_DOCX)
    print(f'Saved IEEE DOCX: {IEEE_DOCX}')

    # Export PDF via Word COM
    ps_script = f'''
$word = New-Object -ComObject Word.Application
$word.Visible = $false
$word.DisplayAlerts = 0
try {{
    $doc = $word.Documents.Open("{IEEE_DOCX}", $false, $true)
    $doc.Repaginate()
    $doc.SaveAs([ref]"{IEEE_PDF}", [ref]17)
    $doc.Close([ref]$false)
}} finally {{
    $word.Quit()
    [System.Runtime.Interopservices.Marshal]::ReleaseComObject($word) | Out-Null
}}
'''
    res = subprocess.run(['powershell', '-NoProfile', '-Command', ps_script], capture_output=True, text=True, timeout=120)
    if res.returncode != 0:
        raise RuntimeError(f'Word COM error: {res.stderr}')

    pdf = fitz.open(IEEE_PDF)
    print(f'IEEE PDF READY: {IEEE_PDF} | Pages: {len(pdf)} | Words: {sum(len(p.get_text().split()) for p in pdf)}')
    os.makedirs(os.path.join(OUT_DIR, 'qa_pages'), exist_ok=True)
    for i, page in enumerate(pdf, 1):
        page.get_pixmap(dpi=135).save(os.path.join(OUT_DIR, 'qa_pages', f'ieee_p{i:02d}.png'))
    pdf.close()


if __name__ == '__main__':
    build_ieee_paper()


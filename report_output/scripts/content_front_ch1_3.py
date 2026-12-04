import os
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml import parse_xml
from docx.oxml.ns import nsdecls
from docx_helpers import (
    PIET_CREST, NAVY_HEX, STEEL_HEX,
    add_page_break, add_front_title, add_h1, add_h2, add_h3,
    add_body, add_bullet, add_numbered_item, add_equation,
    add_styled_table, add_figure, add_toc_line, add_abbrev_line,
    _set_tbl_width_dxa, _set_cell_width_dxa
)

ASSETS_DIR = os.path.join('report_output', 'assets')
FIGS_DIR = os.path.join('report_output', 'figures')


def build_front_unnumbered(doc):
    """Section 0: Cover Page, Candidate Declaration, Supervisor Approval, PIET Certificate."""
    p_logo = doc.add_paragraph(style='Normal')
    p_logo.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_logo.paragraph_format.space_before = Pt(6)
    p_logo.paragraph_format.space_after = Pt(8)
    p_logo.add_run().add_picture(PIET_CREST, width=Inches(1.15))

    p_inst = doc.add_paragraph(style='Normal')
    p_inst.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_inst.paragraph_format.space_after = Pt(2)
    r = p_inst.add_run('PANIPAT INSTITUTE OF ENGINEERING & TECHNOLOGY')
    r.font.name = 'Times New Roman'
    r.font.size = Pt(15)
    r.font.bold = True
    r.font.color.rgb = RGBColor(0x1F, 0x4E, 0x78)

    p_sub = doc.add_paragraph(style='Normal')
    p_sub.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_sub.paragraph_format.space_after = Pt(18)
    r = p_sub.add_run('SAMALKHA, PANIPAT (Affiliated to Kurukshetra University, Kurukshetra)')
    r.font.name = 'Times New Roman'
    r.font.size = Pt(11.5)
    r.font.bold = True

    p_rep = doc.add_paragraph(style='Normal')
    p_rep.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_rep.paragraph_format.space_after = Pt(6)
    r = p_rep.add_run('A MINOR PROJECT-I REPORT ON')
    r.font.name = 'Times New Roman'
    r.font.size = Pt(13)
    r.font.bold = True

    p_title = doc.add_paragraph(style='Normal')
    p_title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_title.paragraph_format.space_before = Pt(4)
    p_title.paragraph_format.space_after = Pt(14)
    p_title.paragraph_format.line_spacing = 1.25
    r = p_title.add_run(
        'TERRITORY RUNNER: SERVER-AUTHORITATIVE REAL-TIME GPS '
        'TERRITORY CAPTURE & ATHLETIC FITNESS PLATFORM'
    )
    r.font.name = 'Times New Roman'
    r.font.size = Pt(16)
    r.font.bold = True
    r.font.color.rgb = RGBColor(0x1F, 0x4E, 0x78)

    p_deg = doc.add_paragraph(style='Normal')
    p_deg.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_deg.paragraph_format.space_after = Pt(18)
    r = p_deg.add_run(
        'Submitted in partial fulfillment of the requirements for the award of the degree of\n'
        'BACHELOR OF TECHNOLOGY\n'
        'in\n'
        'COMPUTER SCIENCE & ENGINEERING\n'
        '(ARTIFICIAL INTELLIGENCE AND MACHINE LEARNING)'
    )
    r.font.name = 'Times New Roman'
    r.font.size = Pt(12)
    r.font.bold = True

    tbl = doc.add_table(rows=1, cols=2)
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    _set_tbl_width_dxa(tbl, 9600)
    tblPr = tbl._tbl.tblPr
    tblPr.append(parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        '<w:top w:val="none"/><w:left w:val="none"/><w:bottom w:val="none"/>'
        '<w:right w:val="none"/><w:insideH w:val="none"/><w:insideV w:val="none"/>'
        '</w:tblBorders>'
    ))
    c_left, c_right = tbl.rows[0].cells[0], tbl.rows[0].cells[1]
    _set_cell_width_dxa(c_left, 5000)
    _set_cell_width_dxa(c_right, 4600)

    pl = c_left.paragraphs[0]
    pl.alignment = WD_ALIGN_PARAGRAPH.LEFT
    pl.paragraph_format.line_spacing = 1.25
    r1 = pl.add_run('Submitted By:\n')
    r1.font.name = 'Times New Roman'; r1.font.size = Pt(12); r1.font.bold = True
    r2 = pl.add_run(
        'Ayush (Roll No: ________)\n'
        'Gurudutt (Roll No: ________)\n'
        'Avinash (Roll No: ________)\n'
        'Semester: 5th (Batch 2024–2028)'
    )
    r2.font.name = 'Times New Roman'; r2.font.size = Pt(11.5)

    pr = c_right.paragraphs[0]
    pr.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    pr.paragraph_format.line_spacing = 1.25
    r3 = pr.add_run('Under the Supervision of:\n')
    r3.font.name = 'Times New Roman'; r3.font.size = Pt(12); r3.font.bold = True
    r4 = pr.add_run(
        '[Supervisor Name]\n'
        'Assistant Professor\n'
        'Department of CSE (AI&ML)\n'
        'PIET, Samalkha'
    )
    r4.font.name = 'Times New Roman'; r4.font.size = Pt(11.5)

    p_dept = doc.add_paragraph(style='Normal')
    p_dept.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_dept.paragraph_format.space_before = Pt(28)
    p_dept.paragraph_format.space_after = Pt(4)
    p_dept.paragraph_format.line_spacing = 1.2
    rd = p_dept.add_run(
        'DEPARTMENT OF COMPUTER SCIENCE & ENGINEERING (AI&ML)\n'
        'PANIPAT INSTITUTE OF ENGINEERING & TECHNOLOGY, SAMALKHA\n'
        'PANIPAT, HARYANA – 132102\n'
        'December 2026'
    )
    rd.font.name = 'Times New Roman'; rd.font.size = Pt(11.5); rd.font.bold = True

    # ---------------- DECLARATION ----------------
    add_front_title(doc, 'DECLARATION', page_break_before=True)
    add_body(
        doc,
        'We hereby declare that the Minor Project-I work presented in this report titled "Territory Runner: '
        'Server-Authoritative Real-Time GPS Territory Capture & Athletic Fitness Platform" is an authentic '
        'record of our own work carried out in the 5th semester under the guidance of our supervisor at '
        'Panipat Institute of Engineering & Technology (PIET), Samalkha. All mobile UI code, Go backend handlers, '
        'PostgreSQL/PostGIS schemas, geometry checks, and machine learning scripts described in these pages were '
        'built and tested by our team.',
        space_after=10
    )
    add_body(
        doc,
        'This report has not been submitted to any other college or university for another degree or diploma. '
        'Wherever we adapted equations, public GPS datasets, or open-source software tools from external authors, '
        'proper credit has been cited inline and listed in the reference section.',
        space_after=18
    )

    for name_line in ['Ayush – Roll No: ________', 'Gurudutt – Roll No: ________', 'Avinash – Roll No: ________']:
        pn = doc.add_paragraph(style='Normal')
        pn.paragraph_format.space_before = Pt(8)
        pn.paragraph_format.space_after = Pt(4)
        rn = pn.add_run(name_line)
        rn.font.name = 'Times New Roman'; rn.font.size = Pt(12); rn.font.bold = True
        ps = doc.add_paragraph(style='Normal')
        ps.paragraph_format.space_after = Pt(10)
        rs = ps.add_run('Sign: ___________________________')
        rs.font.name = 'Times New Roman'; rs.font.size = Pt(12)

    p_meta = doc.add_paragraph(style='Normal')
    p_meta.paragraph_format.space_before = Pt(14)
    p_meta.paragraph_format.line_spacing = 1.35
    rm = p_meta.add_run(
        'Project Title: Territory Runner: Server-Authoritative Real-Time GPS Territory Capture & Athletic Fitness Platform\n'
        'Semester: 5th (B.Tech CSE – AI&ML)\n'
        'Date: 02/12/2026'
    )
    rm.font.name = 'Times New Roman'; rm.font.size = Pt(12); rm.font.bold = True

    # ---------------- APPROVAL FROM SUPERVISOR ----------------
    add_front_title(doc, 'APPROVAL FROM SUPERVISOR', page_break_before=True)
    add_body(
        doc,
        'This is to certify that the project report entitled "Territory Runner: Server-Authoritative '
        'Real-Time GPS Territory Capture & Athletic Fitness Platform" submitted by Ayush (________), '
        'Gurudutt (________), and Avinash (________) under my guidance represents their original semester '
        'project work. To the best of my knowledge, the material in this manuscript has not been submitted '
        'elsewhere for the award of any previous degree.',
        space_after=12
    )
    add_body(
        doc,
        'It is recommended that the report be accepted as fulfilling the Minor Project-I requirement '
        'for the award of Bachelor of Technology in Computer Science & Engineering (Artificial Intelligence '
        'and Machine Learning).',
        space_after=36
    )

    p_sup = doc.add_paragraph(style='Normal')
    p_sup.paragraph_format.line_spacing = 1.35
    p_sup.paragraph_format.space_after = Pt(42)
    rsup = p_sup.add_run(
        'Name: [Supervisor Name]\n'
        'Designation: Assistant Professor\n'
        'Department: CSE – AI&ML\n'
        'Date: 02/12/2026\n'
        'Signature: ___________________________'
    )
    rsup.font.name = 'Times New Roman'; rsup.font.size = Pt(12)

    p_hod = doc.add_paragraph(style='Normal')
    p_hod.paragraph_format.line_spacing = 1.25
    rhod = p_hod.add_run('Prof. (Dr.) Devendra Prasad\nH.O.D. (CSE – AI&ML)\nPanipat Institute of Engineering & Technology')
    rhod.font.name = 'Times New Roman'; rhod.font.size = Pt(12); rhod.font.bold = True

    # ---------------- OFFICIAL PIET CERTIFICATE ----------------
    add_page_break(doc)
    p_cimg = doc.add_paragraph(style='Normal')
    p_cimg.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_cimg.paragraph_format.space_after = Pt(4)
    p_cimg.add_run().add_picture(PIET_CREST, width=Inches(1.1))

    hdr_lines = [
        ('Panipat Institute of Engineering & Technology', 22, True),
        ('An Autonomous Institution under sanction 2(f) of UGC ACT 1956,', 14, False),
        ('Approved by A.I.C.T.E., New Delhi & Affiliated to Kurukshetra University, Kurukshetra and Pt. B.D. Sharma University of Health Sciences, Rohtak.', 9.5, False),
        ('NAAC Accredited | NBA- Accredited (Programs - MBA, MCA, B.Tech.(CSE, IT & ECE))', 9.5, False),
    ]
    for txt, sz, is_b in hdr_lines:
        ph = doc.add_paragraph(style='Normal')
        ph.alignment = WD_ALIGN_PARAGRAPH.CENTER
        ph.paragraph_format.space_before = Pt(0)
        ph.paragraph_format.space_after = Pt(2)
        ph.paragraph_format.line_spacing = 1.05
        rh = ph.add_run(txt)
        rh.font.name = 'Arial Narrow'
        rh.font.size = Pt(sz)
        rh.font.bold = is_b
        rh.font.color.rgb = RGBColor(0x36, 0x5F, 0x91)

    pc = doc.add_paragraph(style='Normal')
    pc.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pc.paragraph_format.space_before = Pt(22)
    pc.paragraph_format.space_after = Pt(18)
    rc = pc.add_run('CERTIFICATE')
    rc.font.name = 'Times New Roman'; rc.font.size = Pt(16); rc.font.bold = True

    add_body(
        doc,
        'This is to certify that the work embodied in this project report entitled "Territory Runner: '
        'Server-Authoritative Real-Time GPS Territory Capture & Athletic Fitness Platform" carried out by '
        'Ayush (Roll No: ________), Gurudutt (Roll No: ________), and Avinash (Roll No: ________) is '
        'approved for the partial fulfillment of the degree of "Bachelor of Technology in Computer Science and '
        'Engineering (Artificial Intelligence and Machine Learning)" at the Department of Computer Science '
        'and Engineering (AI&ML), Panipat Institute of Engineering and Technology, Samalkha.',
        space_after=24
    )

    p_dp = doc.add_paragraph(style='Normal')
    p_dp.paragraph_format.line_spacing = 1.4
    p_dp.paragraph_format.space_after = Pt(48)
    rdp = p_dp.add_run('Date: 02/12/2026\nPlace: Panipat')
    rdp.font.name = 'Times New Roman'; rdp.font.size = Pt(12); rdp.font.bold = True

    ex_tbl = doc.add_table(rows=2, cols=2)
    ex_tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    _set_tbl_width_dxa(ex_tbl, 9600)
    ex_tbl._tbl.tblPr.append(parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        '<w:top w:val="none"/><w:left w:val="none"/><w:bottom w:val="none"/>'
        '<w:right w:val="none"/><w:insideH w:val="none"/><w:insideV w:val="none"/>'
        '</w:tblBorders>'
    ))
    ex_labels = [
        ('___________________________\nInternal Examiner', '___________________________\nExternal Examiner'),
        ('\nDepartment of CSE (AI&ML)\nPIET, Samalkha', '\nKurukshetra University\nKurukshetra, Haryana')
    ]
    for r_i, row_vals in enumerate(ex_labels):
        for c_i, val in enumerate(row_vals):
            cell = ex_tbl.rows[r_i].cells[c_i]
            _set_cell_width_dxa(cell, 4800)
            p = cell.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT if c_i == 0 else WD_ALIGN_PARAGRAPH.RIGHT
            run = p.add_run(val)
            run.font.name = 'Times New Roman'; run.font.size = Pt(12)
            if r_i == 0:
                run.font.bold = True


def build_front_roman_intro(doc):
    """Section 1 (Part A): Acknowledgement, Abstract, SDG Mapping, Abbreviations."""
    add_front_title(doc, 'ACKNOWLEDGEMENT', page_break_before=False)
    add_body(
        doc,
        'We thank our Minor Project-I supervisor, [Supervisor Name], Assistant Professor in the Department of '
        'Computer Science & Engineering (Artificial Intelligence & Machine Learning), and our Head of Department, '
        'Prof. (Dr.) Devendra Prasad, for steady guidance throughout this term. Their review suggestions pushed us '
        'to fix tough issues early—especially concurrency bugs in overlapping polygons, safe local recovery after '
        'encryption mismatches, and honest machine learning error reporting.',
        space_after=8
    )
    add_body(
        doc,
        'We also thank Dr. Shakti Kumar, Director, Panipat Institute of Engineering & Technology (PIET), Panipat, '
        'for providing computing facilities and an encouraging environment for student software projects. Being able '
        'to run Android emulators alongside our Go backend and local GPU model training helped us check real behavior '
        'instead of stopping at static slides.',
        space_after=8
    )
    add_body(
        doc,
        'We appreciate the maintainers of Flutter, Go, Chi, PostgreSQL, PostGIS, Clipper2, LightGBM, PyTorch, and '
        'OpenStreetMap for shipping reliable open-source tools and public datasets. Without them, a small student '
        'team could not have put together and verified a full geospatial platform in one semester. Finally, we thank '
        'our families and classmates for their encouragement and practical usability feedback.',
        space_after=24
    )

    p_sig = doc.add_paragraph(style='Normal')
    p_sig.paragraph_format.line_spacing = 1.35
    rs = p_sig.add_run(
        'Submitted By:\n'
        'Ayush (Roll No: ________)\n'
        'Gurudutt (Roll No: ________)\n'
        'Avinash (Roll No: ________)\n'
        'B.Tech CSE (AI&ML) – 5th Semester, PIET Samalkha'
    )
    rs.font.name = 'Times New Roman'; rs.font.size = Pt(12); rs.font.bold = True

    add_front_title(doc, 'ABSTRACT', page_break_before=True)
    add_body(
        doc,
        'In the last ten years or so, fitness apps like Strava, Nike Run Club, and Google Fit have become everyday '
        'companions for runners and cyclists. They log distance, split pace, calories, and moving time cleanly using '
        'the phone GNSS receiver. However, these apps store every workout merely as an isolated line in an activity '
        'history log. Once a run finishes, the path leaves no lasting territorial ownership on the neighborhood map.',
        space_after=8
    )
    add_body(
        doc,
        'Running around the same 3 km park path fifty times can feel repetitive when nothing changes on the map. '
        'Location games like Ingress, Pokemon GO, and Turf brought spatial competition outdoors, yet they rely on '
        'predefined portals or rigid grids such as Uber H3 and Google S2. Stopping at corners to tap checkpoints breaks '
        'a runner’s natural pace, and the claimed cells rarely match the actual route taken.',
        space_after=8
    )
    add_body(
        doc,
        'Territory Runner brings outdoor exercise and spatial gaming together without forcing screen taps mid-stride. '
        'When a user walks, runs, or cycles a loop and crosses an earlier trail or returns within a GPS-scaled snap '
        'radius, both the Flutter mobile client (`Clipper2` plus azimuthal Shoelace projection) and our Go backend '
        'with PostgreSQL 16 + PostGIS 3.4 resolve a closed 2D polygon automatically. The server treats the phone as an '
        'untrusted sensor client: on upload, Go verifies velocity rules, acquires a transaction-scoped `pg_advisory_xact_lock`, '
        'subtracts active shielded rival turf via `ST_Difference`, merges net-new area via `ST_Union`, and computes '
        'geodesic square meters (`ST_Area(geom::geography)`). Re-running already owned land earns zero duplicate XP, '
        'which keeps leaderboards fair. Offline runs persist safely inside AES-256 encrypted Hive boxes protected by '
        '`BoxQuarantineService`, dual-layer privacy zones (`50–2000 m`) hide home origins, and on-device models predict '
        '`[P10, P50, P90]` calorie ranges and adaptive tactical targets locally. Our verification pass confirms 804/804 '
        'Flutter tests passing, 11 Go packages green, zero analyzer warnings, and a 72.59 MB release APK.',
        space_after=10
    )
    add_body(
        doc,
        '**Keywords:** GPS Territory Capture, PostgreSQL PostGIS, Advisory Locking (`pg_advisory_xact_lock`), '
        'Clipper2 Geometry Parity, Zero-Velocity Update (ZUPT), Offline-First Hive AES-256, LightGBM '
        'Quantile Regression, Privacy-by-Design.',
        space_after=6
    )

    add_front_title(doc, 'SUSTAINABLE DEVELOPMENT GOALS (SDGs) MAPPING', page_break_before=True)
    add_body(
        doc,
        'Following the Department of CSE (AI&ML) project guidelines at PIET, we mapped Territory Runner against the '
        'United Nations Sustainable Development Goals (SDGs). Getting people outside on neighborhood parks and walking '
        'tracks while keeping mobile rendering lightweight connects software choices with public health and energy savings.',
        space_after=8
    )
    add_styled_table(
        doc,
        tbl_id='Table 0.1',
        title='Alignment of Territory Runner with United Nations Sustainable Development Goals',
        headers=['SDG', 'Goal', 'Target Addressed', 'How Territory Runner Contributes'],
        rows=[
            ['**SDG 3**', 'Good Health and Well-being', '3.4 Reduce premature mortality from non-communicable diseases via active habits',
             'Replaces dull lap counting with park exploration, flexible 5K training plans, and safe pace zones.'],
            ['**SDG 9**', 'Industry, Innovation and Infrastructure', '9.1 Build resilient digital infrastructure using open standards',
             'Pairs open-source PostGIS, Go, Clipper2, and OpenStreetMap to deliver atomic spatial fairness without vendor lock-in.'],
            ['**SDG 11**', 'Sustainable Cities and Communities', '11.7 Provide safe, accessible green and public spaces',
             'Encourages citizens to run and walk across local public streets while privacy circles mask home addresses.'],
            ['**SDG 12**', 'Responsible Consumption and Production', '12.5 Reduce electronic waste and unnecessary device power draw',
             'Uses true-black OLED themes, drops continuous GPU blur passes, pauses idle timers, and honors strict tile caches.'],
        ],
        col_ratios=[0.11, 0.20, 0.30, 0.39],
        font_size=10.0,
        register=False
    )
    add_body(doc, '**Primary SDGs:** 3, 9. **Secondary SDGs:** 11, 12.', space_after=6)

    add_front_title(doc, 'LIST OF ABBREVIATIONS AND NOMENCLATURE', page_break_before=True)
    abbrevs = [
        ('ACSM', 'American College of Sports Medicine'),
        ('AES-256 / GCM', 'Advanced Encryption Standard (256-bit) / Galois Counter Mode'),
        ('AMOLED / OLED', 'Active-Matrix Organic Light-Emitting Diode'),
        ('API / REST', 'Application Programming Interface / Representational State Transfer'),
        ('APK', 'Android Application Package'),
        ('CARTO', 'OpenStreetMap-derived Retina Raster Basemap Service'),
        ('CQR', 'Conformalized Quantile Regression'),
        ('DPDP / GDPR', 'Digital Personal Data Protection Act (India) / General Data Protection Regulation'),
        ('ECE', 'Expected Calibration Error'),
        ('EPSG:4326', 'World Geodetic System 1984 (WGS84) Latitude/Longitude Coordinate Reference'),
        ('FCM', 'Firebase Cloud Messaging (HTTP v1 API)'),
        ('FIFO', 'First-In First-Out Queue Ordering'),
        ('FPR / TPR', 'False Positive Rate / True Positive Rate'),
        ('GiST', 'Generalized Search Tree Spatial Index in PostgreSQL/PostGIS'),
        ('GNSS / GPS', 'Global Navigation Satellite System / Global Positioning System'),
        ('HUD', 'Heads-Up Display'),
        ('JSON / GeoJSON', 'JavaScript Object Notation / Geographic Data Interchange Format'),
        ('JWT (RS256)', 'JSON Web Token Signed with RSA SHA-256 Asymmetric Keys'),
        ('LOUO-CV', 'Leave-One-User-Out Cross-Validation (`GroupKFold`)'),
        ('MAE / MAPE', 'Mean Absolute Error / Mean Absolute Percentage Error'),
        ('OCC', 'Optimistic Concurrency Control'),
        ('OSM / OSRM', 'OpenStreetMap / Open Source Routing Machine'),
        ('PostGIS', 'Geospatial Extension for PostgreSQL 16'),
        ('PR-AUC', 'Area Under the Precision-Recall Curve'),
        ('RDP', 'Ramer-Douglas-Peucker Polyline Simplification Algorithm'),
        ('RMR', 'Resting Metabolic Rate (Mifflin-St Jeor Equation)'),
        ('SPM', 'Steps Per Minute (Running/Walking Cadence)'),
        ('STRIDE', 'Spoofing, Tampering, Repudiation, Information Disclosure, DoS, Elevation of Privilege'),
        ('UUID', 'Universally Unique Identifier (v4 Idempotency Key)'),
        ('WS / WSS', 'WebSocket / Secure WebSocket Protocol'),
        ('ZUPT', 'Zero-Velocity Update Stationary GPS Drift Suppression'),
    ]
    for k, v in abbrevs:
        add_abbrev_line(doc, k, v)


def build_dynamic_lists_section1(doc, toc_entries, fig_entries, tbl_entries):
    """Places Table of Contents, List of Figures, List of Tables inside Section 1 with verified page numbers."""
    add_front_title(doc, 'TABLE OF CONTENTS', page_break_before=True)
    for is_chap, title, pg_str in toc_entries:
        add_toc_line(doc, title, pg_str, is_chapter=is_chap)

    add_front_title(doc, 'LIST OF FIGURES', page_break_before=True)
    for fig_id, title, pg_str in fig_entries:
        add_toc_line(doc, f'{fig_id}: {title}', pg_str, is_chapter=False)

    add_front_title(doc, 'LIST OF TABLES', page_break_before=True)
    for tbl_id, title, pg_str in tbl_entries:
        add_toc_line(doc, f'{tbl_id}: {title}', pg_str, is_chapter=False)


def build_chapters_1_to_3(doc):
    # =========================================================================
    # CHAPTER 1: INTRODUCTION AND PROBLEM DEFINITION
    # =========================================================================
    add_h1(doc, 'CHAPTER 1: INTRODUCTION AND PROBLEM DEFINITION', page_break_before=False)

    add_h2(doc, '1.1 Passive Activity Trackers vs. Persistent Territory Ownership')
    add_body(
        doc,
        'Over the last ten years or so, fitness applications like Strava, Nike Run Club, and Google Fit have become '
        'everyday tools for runners and cyclists. They log distance, split pace, moving time, and estimated calorie burn '
        'using the phone GNSS chip. Still, these apps treat every run mainly as a one-dimensional track stored in an '
        'activity feed. Once a workout finishes, the route sits in a calendar list and the ground covered does not stay claimed.'
    )
    add_body(
        doc,
        'For regular joggers, that makes repeating the same neighborhood loop feel monotonous. Running around a 3 km park '
        'track fifty mornings in a row fills up history logs without building any map presence. Early location-based games '
        'such as Ingress, Pokemon GO, and Turf added map strategy, yet they rely on fixed checkpoints or grid tiles like '
        'Uber H3 and Google S2. Stopping mid-stride to tap a checkpoint breaks running rhythm, and grid squares rarely match '
        'the actual sidewalks or trails an athlete followed.'
    )
    add_body(
        doc,
        'Territory Runner combines outdoor fitness tracking with location-based territory play. Users walk, run, or cycle a '
        'real-world loop and claim a two-dimensional area matching the shape of that route. Clear server-side geometry rules '
        'decide what land gets captured so competition stays fair.'
    )

    add_h2(doc, '1.2 Failure Modes of Naive Trackers and Client-Trusted Games')
    add_body(
        doc,
        'While designing Territory Runner in the Department of CSE (AI&ML) at PIET Samalkha, we looked closely at why '
        'simple location games break down in real cities under spotty mobile networks and competitive play. Four practical '
        'failure modes stood out right away:'
    )
    add_numbered_item(
        doc, 1,
        '**Repeat-Run Inflation (Double-Credit Exploit):** If XP comes purely from the enclosed area of the current loop '
        '(`loop.AreaSqMeters`), players can run around the same 10,000 m2 park block twice a day and keep farming points '
        'without ever exploring new streets.'
    )
    add_numbered_item(
        doc, 2,
        '**Unclipped Shield Overlap (Double Ownership):** When a challenger overlaps a rival zone protected by an active '
        'two-hour shield, skipping updates on the rival row without subtracting that shielded region from the attacker '
        'polygon leaves both athletes owning the same ground simultaneously.'
    )
    add_numbered_item(
        doc, 3,
        '**Destructive Local Recovery Failures:** After an Android KeyStore key mismatch makes an encrypted Hive box '
        'unreadable, some open-source mobile projects call `deleteBoxFromDisk`. That call erases hours of unsynced workout '
        'logs permanently without asking or warning the runner.'
    )
    add_numbered_item(
        doc, 4,
        '**Background Throttling and Stationary GPS Wander:** Mobile operating systems throttle standard location listeners '
        'shortly after the screen locks. Conversely, waiting at a traffic junction between tall buildings causes GPS multipath '
        'bounce, adding hundreds of phantom meters while the runner is standing completely still.'
    )

    add_h2(doc, '1.3 Privacy Exposure, GPS Jitter and Signal Dropouts')
    add_body(
        doc,
        'Sharing raw GPS workouts creates an obvious privacy hazard because nearly every outdoor run starts and finishes '
        'at the user home or hostel gate. Even without downloadable CSV files, inspecting friend feeds or live presence packets '
        'can reveal repeating home origins within a few meters. Signal interruptions pose a geometry risk too: under bridges, '
        'tree cover, or narrow lanes, GPS fixes can go missing for 20 to 40 seconds. Drawing a straight chord across a 30-second '
        'blackout illegally cuts through buildings and inflates polygon area.'
    )

    add_h2(doc, '1.4 Project Motivation and Core Design Philosophy')
    add_body(
        doc,
        'We set three clear engineering goals from the start so the app works reliably across Indian and international '
        'streets on normal mid-range Android devices:'
    )
    add_bullet(
        doc,
        'Athletes should capture turf without looking down or tapping the screen mid-run. Crossing an earlier leg of the '
        'same run (lasso snapping) or returning near the origin within an accuracy-scaled snap radius closes the territory automatically.'
    )
    add_bullet(
        doc,
        'The phone shows instant `Clipper2` polygon previews offline, while PostgreSQL 16 + PostGIS 3.4 inside transaction-scoped '
        'advisory locks remains the sole authority for final unions, shielded subtractions, territory strength, and XP.'
    )
    add_bullet(
        doc,
        'Instead of noisy neon gradients that wash out in sunlight and drain OLED panels, the UI uses Calm Moss (`#A3C586`) on '
        'Neutral Obsidian (`#0D0F11`), zero colored glow shadows, and `48dp` minimum touch targets.'
    )

    add_h2(doc, '1.5 Research and Engineering Investigation Questions')
    add_body(doc, 'We organized our architecture and test plans around five concrete engineering questions:')
    add_bullet(doc, '**RQ1 (Spatial Concurrency):** How can overlapping runs from nearby players commit sequentially without wasteful retry loops or external lock split-brain failures?')
    add_bullet(doc, '**RQ2 (Client-Server Parity):** How closely can a fast client `Clipper2` preview match ellipsoidal PostGIS geography calculations (targeting under 0.5% error across real urban shapes)?')
    add_bullet(doc, '**RQ3 (Fair Anti-Cheat Boundaries):** How well can pure-GPS machine learning tell vehicles apart from runners, and when are explicit physics rules safer against false bans?')
    add_bullet(doc, '**RQ4 (Offline Crash Safety):** How should we protect active multi-kilometer tracks when cellular data drops, the OS kills background tasks, or encryption keys drift?')
    add_bullet(doc, '**RQ5 (On-Device Biometrics):** Can monotone quantile models predict honest calorie ranges locally on the phone so body weight, age, height, and exploration footprints never leave the device?')

    add_h2(doc, '1.6 Mapping Project Outcomes with Sustainable Development Goals')
    add_body(
        doc,
        'At a broader level, Territory Runner encourages daily use of neighborhood parks (SDG 3: Good Health and Well-being) '
        'and accessible public green spaces (SDG 11: Sustainable Cities and Communities). On the technical sustainability side '
        '(SDG 9 & SDG 12), cutting full-screen GPU blur passes, adding a dark AMOLED display mode, and respecting OpenStreetMap '
        'tile caching limits conserve both battery energy and network bandwidth.'
    )

    add_h2(doc, '1.7 Structure of This Report')
    add_body(
        doc,
        'The rest of this Minor Project-I report spans Chapters 2 through 9 followed by five technical appendices. '
        'Chapter 2 compares existing running apps, grid location games, concurrency options, and energy expenditure research. '
        'Chapter 3 sets out project objectives, functional requirements (`FR-1` to `FR-10`), service targets (`NFR-1` to `NFR-8`), '
        'feasibility analysis, and engineering risks. Chapter 4 walks through our four-tier stack, 18 PostGIS schema migrations, '
        'REST and WebSocket contracts, encrypted Hive storage, and the `singleflight` presence hub. Chapter 5 explains our '
        'geometry, ZUPT/Kalman filtering, Phase 4 athlete utilities, and conditional ML models.'
    )
    add_body(
        doc,
        'Chapter 6 then presents real Android screenshots, 804 Flutter and 11 Go package test results, GeoLife LOUO-CV checks, '
        'and 4-week economy balance runs. Chapter 7 documents hardware requirements, SHA-256 checksums, Docker and PowerShell '
        'startup steps, and offline failover. Chapter 8 covers DPDP/GDPR privacy-by-design controls, two-layer privacy zones, '
        'demo-run isolation, and STRIDE security defenses. Finally, Chapter 9 and Appendices A–E cover outcomes, limitations, '
        'references, mathematical symbols, exact JSON payloads, test tables, repository directories, and Viva-Voce Q&As.'
    )

    add_h2(doc, '1.8 Case Illustration: Duplicate Re-Run vs. Net-New Expansion')
    add_body(
        doc,
        'Suppose a third-year student jogs around a `100 m x 100 m` neighborhood park (`10,000 m2`) on Monday morning. '
        'Since nobody owns that ground yet, the server calculates `net_new = 10,000 m2`, awards `10,000 / 20 = 500 XP`, sets '
        'territory strength to `100%`, and activates a 120-minute shield (`cooldown_until`). On Tuesday afternoon, the same '
        'student repeats that loop while their own turf has decayed to `85%` strength, slightly brushing across an adjacent '
        'rival park zone that still carries an active shield.'
    )
    add_body(
        doc,
        'Under a naive raw-loop system (Figure 1.1a), the player would earn another `+10,000 m2` and `+500 XP`, and both rivals '
        'would wind up owning the shielded strip simultaneously. In Territory Runner (Figure 1.1b), PostgreSQL first clips out '
        'any active shielded rival polygon with `ST_Difference` before joining the remainder via `ST_Union`. Because the '
        'student only retraced Monday’s footprint, `net_new = Area(new_geom) - Area(old_geom) = 0 m2`. Their local strength '
        'still heals back toward `100%` and refreshes the 120-minute shield on defended turf, while XP and weekly league standings '
        'grow strictly from new or unshielded rival ground.'
    )
    add_figure(
        doc,
        fig_id='Figure 1.1',
        title='Comparison of Naive Raw-Area Loop Accounting vs. Authoritative Net-New and Shield Pre-Clipping Engine',
        img_path=os.path.join(FIGS_DIR, 'fig_1_1_net_accounting.png'),
        width_in=6.1
    )

    # =========================================================================
    # CHAPTER 2: LITERATURE SURVEY AND DOMAIN BENCHMARKS
    # =========================================================================
    add_h1(doc, 'CHAPTER 2: LITERATURE SURVEY AND DOMAIN BENCHMARKS', page_break_before=True)

    add_h2(doc, '2.1 Evolution of Mobile Activity Tracking and Location-Based Games')
    add_body(
        doc,
        'Around 2008 to 2012, the first smartphone GPS fitness apps brought dedicated running-watch features onto everyday '
        'phones. They recorded latitude and longitude every 1 to 5 seconds, smoothed elevation spikes, and exported routes as '
        'GPX or TCX XML files. Social feeds and road-segment leaderboards came next, yet tracked routes stayed purely '
        'one-dimensional paths tied to road networks rather than campus tracks or open fields.'
    )
    add_body(
        doc,
        'Location-based games such as Ingress (Niantic) and Turf brought playful territory competition outdoors. To index '
        'millions of player records quickly, those apps partitioned cities into fixed spatial grids such as Google S2 or '
        'Uber H3, or relied on fixed portal points. Grid indexes make bounding-box queries fast, but their artificial borders '
        'often sit 50 meters away from safe sidewalks and ignore the physical loop a runner just completed.'
    )

    add_h2(doc, '2.2 Academic Research in Geospatial Systems and Kinematics')
    add_body(doc, 'While shaping our architecture, we drew on four practical areas of published research and open-source tools:')
    add_bullet(
        doc,
        '**Polygon Clipping and Spherical Geography:** Angus Johnson’s Clipper2 library [7] handles fast integer-scaled '
        'Vatti boolean clipping directly on mobile devices. On the database side, PostGIS geography casts (`::geography`) [6] '
        'evaluate areas over the WGS84 spheroid (`EPSG:4326`), eliminating latitude distortion between cities like Panipat (29 deg N) and higher latitudes.'
    )
    add_bullet(
        doc,
        '**Polyline Decimation:** The recursive Ramer-Douglas-Peucker (RDP) algorithm [5] removes nearly collinear breadcrumbs '
        'within an error threshold `epsilon`, shrinking draw cost across long runs without altering loop shape.'
    )
    add_bullet(
        doc,
        '**Exercise Physiology Modeling:** Rather than flat distance constants, ACSM (2021) walking/running equations [1], '
        'Minetti et al. (2002) fifth-order slope cost polynomials [2], Mifflin-St Jeor resting metabolic rate equations [3], '
        'and Martin et al. (1998) cycling power equations [4] model how incline and velocity affect calorie burn.'
    )
    add_bullet(
        doc,
        '**GNSS Mobility Classification:** Microsoft Research Asia’s GeoLife v1.3 corpus [9] offers multi-modal GPS traces '
        'across walk, bike, run, bus, car, taxi, train, and subway classes, letting us run Leave-One-User-Out cross-validation '
        'without leaking any user’s movement style across train and test folds.'
    )
    add_styled_table(
        doc,
        tbl_id='Table 2.0',
        title='Summary of Reviewed Academic Literature and Engineering Application in Territory Runner',
        headers=['Source Reference', 'Primary Scientific Contribution', 'Direct Integration Inside Territory Runner'],
        rows=[
            ['**ACSM (2021) [1]**', 'Standard metabolic VO2 formulas for level & graded walking/running.', 'Supplies ground-truth labels (`|grade| <= 6%`) in `calorie_surrogate`.'],
            ['**Minetti et al. (2002) [2]**', '5th-order polynomial modeling uphill & downhill locomotion efficiency.', 'Models steep trail cost (`|grade| > 6%`) clamped smoothly at `[-0.20, +0.20]`.'],
            ['**Mifflin-St Jeor (1990) [3]**', 'Validated resting metabolic rate baseline across mass, height & age.', 'Sets physiological energy floor (`RMR / 1440`) during stationary rest.'],
            ['**Douglas & Peucker (1973) [5]**', 'Recursive perpendicular-distance polyline vertex reduction.', 'Reduces mini-map preview vertices by `> 95%` in `path_decimator.dart`.'],
            ['**PostGIS Manual (2024) [6]**', 'Geodesic spheroid calculations and GiST bounding-box indexes.', 'Computes `ST_Area(geom::geography)` and shield differences atomically.'],
            ['**GeoLife v1.3 (2012) [9]**', 'Multi-user labeled GNSS mobility traces across walk, bike & transit.', 'Benchmarks 311,383 GPS-only windows to audit anti-cheat false positives.'],
            ['**Romano et al. (2019) [14]**', 'Conformalized Quantile Regression (CQR) calibrated interval bounds.', 'Calibrates `[P10, P90]` calorie interval width (`cqr_delta = 0.848 kcal/min`).'],
        ],
        col_ratios=[0.22, 0.36, 0.42],
        font_size=9.3
    )

    add_h2(doc, '2.3 Comparative Evaluation of Global Fitness and Geo-Strategy Platforms')
    add_body(
        doc,
        'To see how existing software handles fitness motivation and spatial competition together, we compared standard '
        'activity trackers and grid location games across seven technical dimensions (Table 2.1).'
    )
    add_styled_table(
        doc,
        tbl_id='Table 2.1',
        title='Comparative Analysis of Standard Trackers, Grid Location Games and Territory Runner',
        headers=['Capability', 'Standard Trackers (Strava, Nike Run Club)', 'Grid Location Games (Ingress, Turf)', 'Territory Runner (This Project)'],
        rows=[
            ['**Spatial Model**', 'Passive 1D route polylines & road segments', 'Fixed H3/S2 hexagonal grids or checkpoint portals', '**Continuous organic 2D closed polygons matching actual run path**'],
            ['**Concurrency Control**', 'Independent single-user workout logs', 'Optimistic retries or portal-level cooldowns', '**PostgreSQL `pg_advisory_xact_lock` spatial mutex**'],
            ['**Offline Resilience**', 'Records track locally; zero offline strategy competition', 'Disconnects or fails actions when cellular signal drops', '**Local `Clipper2` preview + AES-256 encrypted Hive FIFO queue**'],
            ['**Anti-Cheat Strategy**', 'Post-upload community flags & manual moderation', 'Client speed warnings & coarse teleport cooldowns', '**Server velocity/accel/teleport gates + `is_mocked` + cadence checks**'],
            ['**Home Privacy Controls**', 'Optional endpoint radius blur on feeds', 'Visible portal interactions expose travel routines', '**Dual-layer: `50–2000 m` client GPX/feed scrub + server WS suppression**'],
            ['**Territory Defense**', 'None (routes cannot be contested or defended)', 'Static portal resonators requiring screen-tap recharges', '**120-min cooldown shield + area-weighted `-15%/day` lazy decay**'],
            ['**Display Ergonomics**', 'Bright white feeds with dense social clutter', 'Heavy dark-neon glow shaders draining mobile GPUs', '**Calm Moss (`#A3C586`) + Neutral Obsidian (`#0D0F11`), zero glow, AMOLED saver**'],
        ],
        col_ratios=[0.18, 0.27, 0.27, 0.28],
        font_size=9.5
    )

    add_h2(doc, '2.4 Server-Authoritative Spatial Concurrency Trade-Offs')
    add_body(
        doc,
        'When two athletes finish overlapping runs seconds apart, concurrent database transactions can either read stale '
        'geometry or hit row deadlocks. We evaluated three standard designs before writing our Go backend store:'
    )
    add_bullet(
        doc,
        '**Optimistic Concurrency Control (OCC):** Lets transactions execute heavy PostGIS `ST_Difference` and `ST_Union` '
        'calls concurrently and rolls back losing writers on version mismatch. During busy evening hours, repeating aborted geometry queries wastes database CPU.'
    )
    add_bullet(
        doc,
        '**External Distributed Locks (Redis Redlock):** Places locks outside PostgreSQL in a separate cluster. If JVM or '
        'runtime pauses exceed the TTL without monotonic fencing tokens, split-brain updates can slip through.'
    )
    add_bullet(
        doc,
        '**PostgreSQL Transaction Advisory Locks (`pg_advisory_xact_lock`):** Serializes spatial writes directly inside PostgreSQL '
        'with negligible overhead and guarantees lock release the instant the transaction reaches `COMMIT` or `ROLLBACK`. We adopted this pattern in the Go store.'
    )

    add_h2(doc, '2.5 On-Device Physiological and Kinematic Modeling Survey')
    add_body(
        doc,
        'Many workout trackers estimate burned energy with a flat formula (`kcal = distance_km * body_mass_kg * 1.036`). '
        'That shortcut misses steep hills by over 80% and handles stationary rest or walking intervals poorly. Training '
        'monotone-constrained LightGBM quantile trees against ACSM [1] and Minetti [2] physiological ground truth with realistic '
        'GPS noise lets the phone compute `[P10, P50, P90]` calorie bounds offline in under a millisecond.'
    )

    add_h2(doc, '2.6 Geometry Representation and Storage Trade-Offs (Table 2.2)')
    add_styled_table(
        doc,
        tbl_id='Table 2.2',
        title='Spatial Representation and Storage Trade-Offs Evaluated During Architecture Design',
        headers=['Representation / Engine', 'Runtime Speed', 'Geometric Fidelity', 'Design Decision in Territory Runner'],
        rows=[
            ['**Discrete Hex Grid (Uber H3 / Google S2)**', '`O(1)` cell ID lookup', 'Staircase grid borders ignore actual run contours', 'Rejected for territories; adopted only locally for `0.001 deg` exploration fog (`F5`).'],
            ['**Raw Planar Degree Arithmetic**', '`< 0.1 ms` native math', 'Up to 34% area distortion away from equator', 'Rejected; replaced by centroid equidistant azimuthal projection on client.'],
            ['**Clipper2 Client + PostGIS Geography Server**', '`< 1 ms` preview / `< 50 ms` DB tx', '`< 0.5%` area error vs. WGS84 spheroid (`EPSG:4326`)', '**Adopted** with `1e-13` collinear pruning and `< 2 m2` fragment cleanup.'],
        ],
        col_ratios=[0.24, 0.18, 0.25, 0.33],
        font_size=10.0
    )

    add_h2(doc, '2.7 Unresolved Gaps Addressed by Our Work')
    add_body(doc, 'Our review of commercial trackers and academic benchmarks surfaced four practical gaps that shaped our design:')
    add_bullet(doc, '**Modality Segregation:** Separating Walking (`10 km/h`), Running (`25 km/h`), and Cycling (`50 km/h`) server instant ceilings alongside activity-locked 24-hour duels stops cyclists from outscoring walkers unfairly.')
    add_bullet(doc, '**Shame-Free Training Continuity:** Missing a scheduled workout due to illness or exams should not break a training plan. A rolling queue preserves progress cleanly without guilt indicators.')
    add_bullet(doc, '**No Unchecked ML Auto-Bans:** City buses, cyclists, and fast sprinters overlap heavily in raw GPS kinematics, so black-box ML classifiers are kept out of automated ban enforcement.')
    add_bullet(doc, '**Shared Cross-Language Parity:** Maintaining 17 shared JSON test fixtures (`test_fixtures/`) verifies that local phone previews match authoritative PostGIS results.')

    # =========================================================================
    # CHAPTER 3: SYSTEM OBJECTIVES, REQUIREMENTS AND FEASIBILITY
    # =========================================================================
    add_h1(doc, 'CHAPTER 3: SYSTEM OBJECTIVES, REQUIREMENTS AND FEASIBILITY', page_break_before=True)

    add_h2(doc, '3.1 Primary Architectural and Engineering Objectives')
    add_body(doc, 'Based on the gaps found in Chapters 1 and 2, our team focused Minor Project-I on five concrete goals:')
    add_numbered_item(doc, 1, 'Build a decoupled Flutter mobile client and Go + PostgreSQL/PostGIS backend where territory updates run inside `pg_advisory_xact_lock` transactions.')
    add_numbered_item(doc, 2, 'Keep client `Clipper2` / Shoelace area previews within `0.5%` of server PostGIS `ST_Area(geom::geography)` outputs across shared geometric edge cases.')
    add_numbered_item(doc, 3, 'Protect active and queued workouts offline inside AES-256 encrypted Hive boxes with `BoxQuarantineService` non-destructive recovery and exponential-backoff retries.')
    add_numbered_item(doc, 4, 'Deliver Saved Loops, Couch-to-5K / Pace Builder Plans, Auto-Laps & Pace Bands, Weekly Recaps, Exploration Fog, and Tiered Badges inside a calm outdoor UI.')
    add_numbered_item(doc, 5, 'Use on-device machine learning selectively for noisy calorie ranges and adaptive pacing while enforcing explicit physics rules on the server anti-cheat gate.')

    add_h2(doc, '3.2 Functional Requirements Specification (FR-1 through FR-10)')
    add_styled_table(
        doc,
        tbl_id='Table 3.1',
        title='Verified Functional Requirements Specification Across Client and Server Tiers',
        headers=['Req ID', 'Module / Domain', 'Detailed Functional Behavior Implemented'],
        rows=[
            ['**FR-1**', 'Dynamic Loop & Lasso Closure', 'Detects segment crossings (`P_int`), keeps prior paths for multi-loop runs, and snaps proximity closures (`25–50 m`).'],
            ['**FR-2**', 'Net-New & Shield Engine', 'Subtracts shielded rival land (`ST_Difference`) before union, credits XP strictly on `net_new + stolen` (`>= 25 m2`), and adjusts area-weighted strength.'],
            ['**FR-3**', 'Offline Sync & Crash Recovery', 'Writes live GPS points to `active_run_recovery` and completed runs to `unsynced_runs_v2` using UUID idempotency keys.'],
            ['**FR-4**', 'Hive Box Quarantine Safety', 'Moves unreadable `.hive`/`.lock` files to timestamped backup via `BoxQuarantineService` without wiping data; sets `allowBackup="false"`.'],
            ['**FR-5**', 'Kinematic Anti-Cheat', 'Recomputes speed from coordinate timestamps server-side, checks activity caps, acceleration bounds, `is_mocked`, and cadence sanity.'],
            ['**FR-6**', 'Social, Duels & Crews', 'Generates unique `RUN-XXXXXX` friend codes, activity-locked 24h duels (`0–1000 XP` stake), crews (max 10 members), reactions, blocking & reports.'],
            ['**FR-7**', 'Saved Loops & Training Plans', 'Guides athletes along `saved_loops_v1` (`40 m` off-route alert) and tracks shame-free progress in 5K (8-week) & Pace Builder (4-week) plans.'],
            ['**FR-8**', 'Auto-Laps & Weekly Recap', 'Records `1,000 m` / `1,609 m` splits, sends 20s-debounced pace cues (`±15 s` band), and builds Mon–Sun local weekly summaries.'],
            ['**FR-9**', 'Exploration Fog & Badges', 'Reveals local `0.001 deg` map cells (skipping privacy zones) and unlocks Bronze–Platinum wardrobe gear milestones.'],
            ['**FR-10**', 'Dual-Layer Privacy Zones', 'Lets athletes configure up to 5 exclusion circles (`50–2000 m`), scrubbing feed/GPX paths and hiding live WS radar inside active zones.'],
        ],
        col_ratios=[0.11, 0.24, 0.65],
        font_size=9.8
    )

    add_h2(doc, '3.3 Non-Functional Benchmarks and Quality SLAs (NFR-1 through NFR-8)')
    add_styled_table(
        doc,
        tbl_id='Table 3.2',
        title='Non-Functional Quality Targets and Verification Standards',
        headers=['SLA ID', 'Quality Dimension', 'Measured Target and Codebase Safeguard'],
        rows=[
            ['**NFR-1**', 'UI Frame Smoothness', 'Removed full-screen `BackdropFilter` blurs on nav bar & `RunHud`; RDP simplification cuts mini-map vertices by `> 95%`.'],
            ['**NFR-2**', 'Dart–Go Spatial Parity', '`< 0.5%` area difference across all 17 shared JSON golden fixtures in `test_fixtures/`.'],
            ['**NFR-3**', 'Static Analysis Hygiene', '`flutter analyze --fatal-warnings` zero issues (`72.5s`), `dart format` 0 diff (`382` files), `go vet ./...` clean.'],
            ['**NFR-4**', 'Accessibility & Scaling', '`48dp` minimum touch targets, semantic labels, WCAG-aligned contrast, zero overflow under `TextScaler.linear(2.0)` on `390x844`.'],
            ['**NFR-5**', 'Zero-Upload Biometrics', 'Body mass, height, age, calories, steps, avatar gear, and exploration cells stay 100% local in Hive / SharedPreferences.'],
            ['**NFR-6**', 'Network Retry Discipline', 'Exponential backoff (`2s -> 60s`, ±25% jitter) on transient failures; immediate stop into `rejected_runs_v1` on HTTP `4xx`.'],
            ['**NFR-7**', 'Android Store Buildability', 'Targets Android SDK 36, configures `FOREGROUND_SERVICE_LOCATION`, builds `72.59 MB` R8-minified release APK.'],
            ['**NFR-8**', 'Resource Lifecycle Safety', 'Zero leaked controllers, cancelled FCM listeners, `singleflight` DB protection in WS hub, and bounded TTL caches.'],
        ],
        col_ratios=[0.11, 0.24, 0.65],
        font_size=9.8
    )

    add_h2(doc, '3.4 Engineering Feasibility Analysis')
    add_h3(doc, 'Technical Feasibility')
    add_body(
        doc,
        'Every framework in our build—Flutter (`3.47.3`), Go (`go1.27` runtime targeting `go 1.26` module syntax), PostgreSQL 16 '
        'with PostGIS 3.4, LightGBM, and PyTorch (`2.11.0+cu128`)—is mature and open source. Running exported JSON model weights '
        'directly in pure Dart avoided bundling heavy C++ ONNX or TensorFlow Lite native libraries, which prevented x86_64 vs. ARM64 '
        'ABI crashes and kept our release APK compact at `72.59 MB`.'
    )
    add_h3(doc, 'Economic Feasibility')
    add_body(
        doc,
        'All dependencies carry permissive BSD, MIT, PostgreSQL, or Apache 2.0 licenses, and basemap rendering relies on free '
        'OpenStreetMap and CARTO raster templates rather than costly vector licenses. Application development and GPU neural training '
        'ran completely on team laptop hardware (ASUS TUF Gaming A16 with an NVIDIA GeForce RTX 5070 Laptop GPU), requiring zero paid cloud servers during prototyping.'
    )
    add_h3(doc, 'Operational and Schedule Feasibility')
    add_body(
        doc,
        'Because local Docker Desktop was not always active during Windows development, we defined a clean `store.Store` interface '
        'implemented by both PostgreSQL/PostGIS (`postgres.go`) and an in-memory parity store (`memory.go`). Developers can launch '
        '`ENV=development AUTH_MODE=dev` and test live emulator runs in seconds while preserving identical game accounting logic for Linux CI.'
    )
    add_h3(doc, 'Modularity and Failure Isolation Strategy')
    add_body(
        doc,
        'Splitting UI controllers (`lib/features/`), geometry math (`polygon_enclosure_engine.dart`, `backend/internal/geo/`), '
        'storage (`store/`), and ML pipelines (`ml/`) let our three team members merge changes concurrently without stepping on each other. '
        'Typed boundaries and regression suites (`flutter test`, `go test`, and 17 golden JSON fixtures) caught regressions quickly all semester.'
    )

    add_h2(doc, '3.5 Technical Risk Register and Architectural Mitigations')
    add_styled_table(
        doc,
        tbl_id='Table 3.3',
        title='Primary Engineering Risks and Implemented Mitigations',
        headers=['Risk ID', 'Identified Failure Mode', 'Severity', 'Implemented Architectural Fix'],
        rows=[
            ['**R-1**', 'Repeating identical own loops inflated XP and leaderboard rank', 'Critical', 'Server computes `net_new = Area(new) - Area(old)`; all-time leaderboards sort by live owned `area_sqm`.'],
            ['**R-2**', 'Unclipped overlap with shielded rivals created double land ownership', 'Critical', '`ST_Difference` subtracts active shielded rival land from candidate geometry prior to player `ST_Union`.'],
            ['**R-3**', 'Hive corruption errors deleted unsynced workout history silently', 'Critical', '`BoxQuarantineService` isolates corrupted box files into timestamped backups and notifies UI calmly.'],
            ['**R-4**', 'Continuous `BackdropFilter` blurs dropped map frame rates', 'High', 'Removed runtime `sigma 20` blurs in `main.dart` and `run_hud.dart`; added `RepaintBoundary` layers.'],
            ['**R-5**', 'Black-box ML flagged urban cyclists and slow traffic buses unfairly', 'High', 'Kept Tier 2 cadence ML disabled (`ENABLE_CADENCE_MODEL=false` default); enforced fixed physical rules.'],
        ],
        col_ratios=[0.10, 0.30, 0.12, 0.48],
        font_size=9.8
    )

    add_h2(doc, '3.6 Stakeholder Workflows and System Outputs')
    add_styled_table(
        doc,
        tbl_id='Table 3.4',
        title='Stakeholder Personas, Primary Screens and Delivered System Outputs',
        headers=['User Role', 'Primary Interface', 'Key Workflow Action', 'Verified Output Delivered'],
        rows=[
            ['**Casual Walker / Runner**', 'Home Dashboard & Run HUD', 'Enrolls in 8-week 5K plan, runs neighborhood loops without tapping UI', 'Auto-closed polygons, auto-laps, honest `[P10, P90]` calories, flexible progress.'],
            ['**Competitive Turf Player**', 'Map, Profile & League Tabs', 'Defends decaying sectors (`< 30%`), launches 24h modality duels (`RUN-XXXXXX`)', 'Atomic territory capture, Monday UTC league tiering, real-time under-attack alerts.'],
            ['**Privacy-Conscious Runner**', 'Settings & Privacy Zones', 'Sets up to 5 home/campus exclusion circles (`50–2000 m`)', 'Feed/GPX coordinates scrubbed locally & server-side; WS live radar suppressed inside zones.'],
            ['**Reviewer / Evaluator**', 'CLI Test Runners & Emulator', 'Runs `flutter test`, `go test ./...`, and Demo Mode Virtual Pacer', '804 Flutter tests & 11 Go packages green; Demo runs clearly labeled & excluded from sync.'],
        ],
        col_ratios=[0.20, 0.22, 0.27, 0.31],
        font_size=9.8
    )

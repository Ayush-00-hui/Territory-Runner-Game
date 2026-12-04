# Document Quality Assurance Report — Territory Runner Humanized Report

**Inspection Target**: [`Territory_Runner_Humanized_Report.docx`](Territory_Runner_Humanized_Report.docx) & [`Territory_Runner_Humanized_Report.pdf`](Territory_Runner_Humanized_Report.pdf)  
**Reference Format Template**: [`Madhav & Harshita Project Report.docx`](file:///c:/Users/AYUSH/Desktop/AYUSH/Madhav%20&%20Harshita%20Project%20Report.docx)

---

## 1. Quantitative Comparison (Baseline vs. Final Output)

| Metric | Original Report (`docs/artifacts/...`) | Final Report (`report_output/...`) | QA Status |
| :--- | :---: | :---: | :---: |
| **PDF Total Page Count** | `37` pages | **`66` pages** | **PASS** (`>= 60` minimum met with +6 page margin) |
| **Front Matter Pages (Sec 0 + Sec 1)** | Combined unnumbered front | **12 pages** (4 unnumbered + `i`–`viii` Roman) | **PASS** (Matches PIET format) |
| **Main Body & Appendices Pages (Sec 2)** | `33` Arabic pages | **`54` Arabic pages (`1`–`54`)** | **PASS** (`decimal` footer starting at `1`) |
| **PDF Word Count** | `8,647` words | **`16,719` words** | **PASS** |
| **DOCX Paragraph Count** | `294` paragraphs | **`604` paragraphs** | **PASS** |
| **DOCX Table Count (All Tables / Boxes)** | `31` tables | **`47` tables** (`35` captioned data tables) | **PASS** |
| **Registered Figures** | `9` figures | **`16` figures** | **PASS** |
| **Final File Sizes** | N/A | DOCX `9,292,759 bytes` / PDF `2,637,910 bytes` | **PASS** |

---

## 2. Automated Formatting and Content Checks

1. **Page Geometry & Section Pagination Check (`docx` + `pymupdf`):**
   - `Section 0` (`A4`, margins `T=0.63"`, `B=0.63"`, `L=0.76"`, `R=0.76"`): Title Page (`P1`), Declaration (`P2`), Supervisor Approval (`P3`), and PIET Official Certificate (`P4`) with zero footer numbering.
   - `Section 1` (`A4`, margins `1.00"` all sides): Acknowledgement (`i`), Abstract (`ii`), SDG Mapping (`iii`), List of Abbreviations (`iv`), Table of Contents (`v`–`vi`), List of Figures (`vii`), and List of Tables (`viii`) numbered in centered `11pt` `lowerRoman`.
   - `Section 2` (`A4`, margins `1.00"` all sides): Chapters 1–9 + References (`1`–`45`) and Appendices A–E (`46`–`54`) numbered in centered `11pt` `decimal` starting at `1`.
2. **TOC, List of Figures, and List of Tables Verification:**
   - Programmatic scan checked **95 entries** across pages `v`–`viii` against actual printed body pages (`1`–`54`), resolving soft hyphen wraps cleanly.
   - Result: **95 / 95 entries matched exact page numbers (`0` mismatches)**.
3. **Typography, Backtick & Artifact Hygiene:**
   - Preserves `Times New Roman 12pt`, `1.2` line spacing, justified paragraphs, `Heading 1` (`16pt` Centered Bold), `Heading 2` (`14pt` Left Bold), `Heading 3` (`12pt` Left Bold), `#D9E2F3` shaded table header rows, `#7F7F7F` borders, repeating `tblHeader`, and `cantSplit` row rules.
   - Verified **`0` literal backticks** in paragraphs, **`0` banned AI buzzwords**, and **`0` paraphrased hallucinations** (`judo`, `terrorism`, `Coffeeshop Log`, `SOFAWeb`, `LightGamba`, `CirrusCI`, etc.).
4. **Diagram and Visual PDF QA:**
   - Inspected all generated Matplotlib figures (`fig_1_1` through `fig_6_9`), GeoLife plots (`pr_curves`, `calibration_curves`, `confusion_matrices`), and paired Android emulator/handset screenshots (`Figures 6.1–6.4`), plus rendered final PDF preview pages (`v2_p09`, `v2_p13`, `v2_p19`, `v3_p56`, `v4_p34`) via `read_file` with clean equation alignment and italic references.

---

## 3. Repository & Codebase Integrity Verification

- `git status -s` confirms zero changes to any existing repository source file (`lib/`, `backend/`, `ml/`, `docs/MINOR_PROJECT_REPORT.md`, `docs/artifacts/`). All outputs reside cleanly inside `report_output/`.
- Verified fresh local build/test checks cited inside the manuscript:
  - `dart format --output=none --set-exit-if-changed .` -> `Formatted 382 files (0 changed) in 6.46 seconds.`
  - `flutter analyze --fatal-warnings` -> `No issues found! (ran in 72.5s)`
  - `flutter test --reporter compact` -> `804 / 804 passed`
  - `cd backend; go vet ./...; go test -count=1 ./...` -> `11 / 11` tested packages passed cleanly (hermetic mode; Docker PostGIS CI separation explicitly noted).
  - `flutter build apk --release` -> `build/app/outputs/flutter-apk/app-release.apk` (`72.59 MB` / `76,116,907` bytes).

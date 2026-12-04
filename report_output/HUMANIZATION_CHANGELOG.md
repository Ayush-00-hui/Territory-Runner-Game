# Humanization and Formatting Changelog — Territory Runner Minor Project-I Report

**Final Verified Deliverables**:
- [`Territory_Runner_Humanized_Report.docx`](Territory_Runner_Humanized_Report.docx) (`9,292,759 bytes`, `604` paragraphs, `47` tables, `16,355` DOCX words)
- [`Territory_Runner_Humanized_Report.pdf`](Territory_Runner_Humanized_Report.pdf) (`2,637,910 bytes`, **`66` A4 pages**, **`16,719` PDF words**, exported via Microsoft Word 16.0 COM)

---

## 1. Document-Level Structural and Style Summary

| Metric | Baseline Manuscript (`Territory_Runner_Minor_Project_Report`) | Final Humanized Report (`Territory_Runner_Humanized_Report`) |
| :--- | :--- | :--- |
| **Total Pages (A4 PDF)** | `37` pages | **`66` pages** (12 front matter + 54 main body & appendices, comfortably `>= 60`) |
| **Total Word Count** | `8,647` PDF words (`8,236` DOCX / `9,834` Markdown) | **`16,719` PDF words** (`16,355` DOCX words) |
| **Numbered Figures** | `9` figures | **`16` figures** (8 custom diagrams/benchmarks + 3 GeoLife LOUO-CV plots + 4 paired live Android screen comparisons) |
| **Captioned Tables** | `31` tables | **`35` captioned tables** (+ borderless screenshot layout grids and shaded `Consolas` code blocks) |
| **TOC / Lists Alignment** | Static Markdown table | **2-pass exact PDF extraction (`95 / 95` entries verified, `0` mismatches)** |
| **Reference Format Match** | Standalone markdown layout | Mirrors [`Madhav & Harshita Project Report.docx`](file:///c:/Users/AYUSH/Desktop/AYUSH/Madhav%20&%20Harshita%20Project%20Report.docx): PIET Crest Cover Page, Declaration, Approval, Official PIET Certificate, SDG Matrix (`Table 0.1`), `Section 1` `lowerRoman` (`i–viii`), `Section 2` `decimal` (`1–54`), `Times New Roman 12pt`, `1.2` line spacing, `#D9E2F3` bordered headers. |

---

## 2. Humanization Pass & Cleanup of Paraphrased Draft Artifacts

This final revision incorporates the casual, student-written sentence flow requested from the user-supplied Chapters 1–9 draft while systematically repairing every automated paraphraser distortion and hallucination so zero nonsensical wording or broken technical facts enter the report:

1. **Sentence Rhythm & Natural B.Tech Student Tone:** Varied short and medium sentences with active first-person team narration (`"Over the last ten years or so..."`, `"Around 2008 to 2012..."`, `"When we first ran a stationary desk test..."`), avoiding repetitive AI bold-header symmetry and keeping zero banned buzzwords (`delve`, `tapestry`, `paradigm shift`, `seamlessly`, `cutting-edge`).
2. **Paraphraser Artifacts Repaired:** Stripped all corrupted spin replacements spotted in the pasted draft—including `"terrorism"` (Chapter 1), `"judo applications"` (Table 2.0), `"spouse personal care taker"` (Chapter 2.5), `"sandy beaches and dunes"` (Table 2.1), `"Coffeeshop Log"` & `"spider migration"` (Chapter 4.4), `"Pop up 10 x"` (4.3 step 10), fake URL `salvadro/CalorieModelEngine` (`CalorieModelEngine` lives in `lib/services/calorie_model_engine.dart`), `"LightGamba"` -> `LightGBM`, `"CirrusCI"` -> Linux GitHub Actions CI, `"SOFAWeb 2.3"` (Chapter 7.2), `"seller_dragon_mobile apk for Android 5.0"` -> verified `app-release.apk` (`72.59 MB`, R8 minified, target API 36), `"The by-pass of the elevator"` -> Geographic Offset Replay Attack, `"Rubik's Cube, Octopus, Blobberts"` (Figure 6.3), `"SDG 2 hunger"` -> SDG 3 & SDG 11, and restored exact verified numbers (`1.21%` walk FPR, `100 m x 100 m = 10,000 m2`, `50–2,000 m` privacy zones, `40.0 m` saved-loop off-route threshold, `72.5s` `flutter analyze`).
3. **Typography & Equation Polish:** Added `*italic*` parser support inside `_append_rich_runs` (removing literal `*` from References `[1]–[15]` and `Table 5.2`), removed all literal backticks across headings, tables, figures, and references (`0` remaining), and tightened equations `(5.4)–(5.7)` onto crisp single lines.

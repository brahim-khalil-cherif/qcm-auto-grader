<!-- ═══════════ HEADER ═══════════ -->
<p align="center">
  <img src="https://capsule-render.vercel.app/api?type=waving&color=0:1E223F,60:4369F5,100:FEC119&height=220&section=header&text=QCM%20Auto-Grader&fontSize=52&fontColor=ffffff&animation=fadeIn&fontAlignY=38&desc=Create%20%C2%B7%20Print%20%C2%B7%20Scan%20%C2%B7%20Grade&descAlignY=60&descSize=20" alt="QCM Auto-Grader banner" />
</p>

<p align="center">
  <img src="https://readme-typing-svg.demolab.com?font=Fira+Code&weight=600&size=19&pause=1200&color=FEC119&center=true&vCenter=true&width=700&lines=Grade+multiple-choice+exams+with+your+phone+camera;One+photo.+One+QR+code.+One+instant+score.;100%25+offline.+No+account.+No+server." alt="Typing SVG" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-1E223F?style=for-the-badge&logo=flutter&logoColor=4369F5" />
  <img src="https://img.shields.io/badge/Dart-1E223F?style=for-the-badge&logo=dart&logoColor=4369F5" />
  <img src="https://img.shields.io/badge/SQLite-1E223F?style=for-the-badge&logo=sqlite&logoColor=FEC119" />
  <img src="https://img.shields.io/badge/Google%20ML%20Kit-1E223F?style=for-the-badge&logo=google&logoColor=FEC119" />
  <img src="https://img.shields.io/badge/Works-Offline-10A393?style=for-the-badge" />
</p>

---

## 💡 The Idea

Grading dozens of multiple-choice papers by hand is slow and error-prone.
**QCM Auto-Grader** turns a teacher's phone into a grading machine:

> **Create** an exam → **print** the sheets → students **answer** → **photograph** each paper → get the **score** in seconds.

Every sheet carries a **QR code** that tells the app which exam and which version it is looking at, so the teacher never has to select anything by hand.

---

## 🔄 How It Works

| 📝 | 🖨️ | ✍️ | 📸 | 🎯 |
|:--:|:--:|:--:|:--:|:--:|
| **Create** the exam | **Export** the PDF | Students **take** the exam | **Scan** each paper | **Get** the score |
| Manually or via JSON | Subject + answer sheet, versions A & B | Fill the bubbles | Camera or gallery | Saved with the photo |

---

## 🧾 The Answer Sheet

Every exam generates a printable sheet with a QR code (`examId|version`) and a grid of bubbles. Multiple correct answers per question are supported.

```text
┌────────────────────────────────────────────────┐
│ ANSWER SHEET                        ┌──────┐   │
│ Midterm exam                        │ QR   │   │
│ Version B                           │ code │   │
│ Name: ____________________          └──────┘   │
│                                                │
│      A   B   C   D            A   B   C   D    │
│ 1   [■] [ ] [ ] [ ]      6   [ ] [■] [ ] [ ]   │
│ 2   [ ] [ ] [■] [ ]      7   [■] [ ] [ ] [■]   │
│ 3   [ ] [■] [ ] [ ]      8   [ ] [ ] [■] [ ]   │
│ 4   [■] [ ] [■] [ ]      9   [ ] [ ] [ ] [■]   │
│ 5   [ ] [ ] [ ] [■]     10   [■] [ ] [ ] [ ]   │
│                                                │
│ Score: ____ / 10                               │
└────────────────────────────────────────────────┘
```

---

## ✨ Features

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>📝 Exam Builder</h3>
      Create questions by hand, or <b>import a JSON file</b>. Up to 20 questions per sheet, with one or several correct answers.
    </td>
    <td width="50%" valign="top">
      <h3>🔀 Versions A & B</h3>
      Two versions are generated automatically: same questions, different order. Options can be shuffled too, to discourage copying.
    </td>
  </tr>
  <tr>
    <td valign="top">
      <h3>📄 PDF Export</h3>
      One tap exports the question sheets and the answer sheets for each version, ready to print.
    </td>
    <td valign="top">
      <h3>📸 Photo Grading</h3>
      Take a photo (or pick one from the gallery). The app finds the QR code, straightens the page and reads every bubble.
    </td>
  </tr>
  <tr>
    <td valign="top">
      <h3>✍️ Name Recognition</h3>
      The student's name is read from the "Name" line with on-device OCR, and the teacher can correct it.
    </td>
    <td valign="top">
      <h3>✅ Human Check</h3>
      Detected bubbles are shown as checkboxes, so the teacher can verify and fix any answer before saving.
    </td>
  </tr>
  <tr>
    <td valign="top">
      <h3>⚖️ 4 Grading Modes</h3>
      Strict, proportional, proportional with penalty, or all-or-nothing (details below).
    </td>
    <td valign="top">
      <h3>🏆 Results Dashboard</h3>
      Number of papers, class average and best score. Each paper is kept with its photo and a score badge.
    </td>
  </tr>
</table>

---

## ⚖️ Grading Modes

Example question with **2 correct answers (A and C)**. Points earned for this question:

| Mode | Student ticks **A** | Student ticks **A + B** |
|:--|:--:|:--:|
| 🔒 **Strict** (one wrong box = 0) | 0.5 | 0 |
| 📊 **Proportional**, no penalty | 0.5 | 0.5 |
| ➖ **Proportional**, with penalty | 0.5 | 0 |
| 🎯 **All or nothing** | 0 | 0 |

The total is then shown as a score out of 20.

---

## 🔬 Under the Hood

The interesting part is turning a **crooked phone photo** into clean answers:

```text
 📸 Photo
   │
   ▼
 🔍 ML Kit finds the QR code and its 4 corners
   │
   ▼
 🔄 Tests the 4 possible orientations, keeps the one where bubbles look right
   │
   ▼
 📐 Perspective correction: the page is straightened using the QR corners
   │
   ▼
 ⚫ Each bubble's brightness is compared to the paper (adaptive threshold)
   │
   ▼
 ✍️ OCR reads the name   ──►   🎯 Score computed by the chosen mode
```

- **One shared layout.** The PDF generator and the scanner use the *same* coordinates (a single `Lay` class), so a bubble is always exactly where the scanner expects it.
- **No server.** Exams, results and photos live in a local **SQLite** database on the phone.
- **Old QR formats** are still recognised, with a warning for the teacher to double-check.

---

## 🎨 Design

A bold, **neo-brutalist** interface: thick navy outlines, hard offset shadows, flat colors and **Poppins** typography.

| | | | | | |
|:--:|:--:|:--:|:--:|:--:|:--:|
| ![](https://img.shields.io/badge/-1E223F-1E223F?style=for-the-badge) | ![](https://img.shields.io/badge/-4369F5-4369F5?style=for-the-badge) | ![](https://img.shields.io/badge/-FEC119-FEC119?style=for-the-badge) | ![](https://img.shields.io/badge/-10A393-10A393?style=for-the-badge) | ![](https://img.shields.io/badge/-E64B54-E64B54?style=for-the-badge) | ![](https://img.shields.io/badge/-FBF8F3-FBF8F3?style=for-the-badge) |
| Ink | Blue | Yellow | Teal | Red | Cream |

Score badges change color with the result: 🟢 14 and above, 🟠 10 to 14, 🔴 below 10.

<!--
📷 SCREENSHOTS: add your images to docs/screenshots/ then uncomment this block.

<p align="center">
  <img src="docs/screenshots/exams.png" width="22%" />
  <img src="docs/screenshots/new-exam.png" width="22%" />
  <img src="docs/screenshots/scan.png" width="22%" />
  <img src="docs/screenshots/results.png" width="22%" />
</p>
-->

---

## 🧰 Tech Stack

| Layer | Tools |
|:--|:--|
| **Framework** | Flutter · Dart |
| **Storage** | SQLite (`sqflite`) |
| **Scanning** | Google ML Kit (barcode scanning, text recognition) · `image_picker` · `image` |
| **PDF & QR** | `pdf` · `printing` · `barcode` |
| **Import** | `file_picker` (JSON exams) |
| **UI** | Material 3 · `google_fonts` (Poppins) |

---

## 🚀 Getting Started

```bash
# 1. Clone the project
git clone https://github.com/brahim-khalil-cherif/qcm-auto-grader.git
cd qcm-auto-grader

# 2. Install dependencies
flutter pub get

# 3. Run on a real device (the camera is needed for scanning)
flutter run
```

### JSON exam format

```json
{
  "title": "Electronics quiz",
  "questions": [
    {
      "q": "Which component stores electric charge?",
      "options": ["Resistor", "Capacitor", "Diode", "Inductor"],
      "correct": [1]
    }
  ]
}
```

### Tips for a clean scan
- Fill each bubble **completely** (no crosses).
- Keep the **whole sheet** in the frame, with no glare or shadows.
- Write the name in **CAPITAL LETTERS** for better recognition.

---

## 📁 Project Structure

```text
lib/
├── main.dart   # database, sheet layout, image processing, exams, grading
└── ui.dart     # theme, shared components, results screens
```

---

## 🔭 Possible Next Steps

- [ ] Export results to CSV or PDF
- [ ] English interface (the app is currently in French)
- [ ] Optional cloud sync between devices

---

## 👨‍💻 Author

**Brahim Khalil Cherif**: Embedded Systems student at ISET Charguia, passionate about IoT.

<p>
  <a href="https://github.com/brahim-khalil-cherif"><img src="https://img.shields.io/badge/GitHub-brahim--khalil--cherif-1E223F?style=for-the-badge&logo=github&logoColor=white" /></a>
  <a href="https://www.linkedin.com/in/brahim-khalil-cherif-4a81a333b/"><img src="https://img.shields.io/badge/LinkedIn-Connect-0A66C2?style=for-the-badge&logo=linkedin&logoColor=white" /></a>
</p>

<p align="center">
  <img src="https://capsule-render.vercel.app/api?type=waving&color=0:FEC119,60:4369F5,100:1E223F&height=100&section=footer" alt="footer" />
</p>

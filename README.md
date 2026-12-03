# MSU Smart Venue Allocation System

A Prolog-based Intelligent System for **Smart Venue Allocation** at **Management and Science University (MSU)**. The system takes unstructured natural-language venue booking requests, extracts requirements, generates and compares allocation plans, and explains why the recommended plan is the best fit.

---

## System Flow

```mermaid
flowchart LR
    A["Text Input"] --> B["NLP Processing"]
    B --> C["Intent Detection"]
    C --> D["Information Extraction"]
    D --> E["Decision Making"]
    E --> F["Automated Planning"]
    F --> G["Plan Selection"]
    G --> H["Explanation"]
    E -.->|"Failure / Ambiguity / Conflict"| H
```

---

## Core Components

### 1. NLP (`src/nlp.pl`, `src/kb.pl`) — *Implemented*
- **Domain Vocabulary Development:** MSU venues, user roles, equipment phrases, days/time slots, headcount units, intent keywords, and greetings.
- **Knowledge Representation:** Maps unstructured user text into a structured Prolog term:
  `request(Intent, VenueId, EventName, Headcount, Role, Equipment, time(Day, Slot))`
- **Information Extraction:** Order-independent DCG & pattern extraction for venue, open-ended event name, numeric capacity, role, equipment, and time slot—with no predefined sentences required.
- **Critical Evaluation & Guardrails:** Cleanly classifies greetings (`greeting`), empty/spam characters (`invalid_input`), and unrelated messages (`out_of_domain`) without crashing or triggering false bookings.

### 2. Automated Planning (`src/planner.pl`, `src/kb.pl`) — *Placeholder*
- **Goal Definition:** Defines the target allocation state (venue reserved, equipment assigned, constraints met).
- **Action Modelling:** Models domain actions with preconditions, effects, cost, and setup time (e.g., check availability, reserve venue, assign equipment, arrange layout).
- **Plan Generation:** Produces multiple valid candidate plans across available MSU venues.
- **Plan Comparison:** Evaluates and ranks candidate plans based on capacity fit, equipment match, setup effort, and user preferences.

### 3. Explainable Planning (`src/explainer.pl`) — *Placeholder*
- **Why Selected Over Others:** Explains why the winning plan outperformed alternative or rejected plans.
- **Assumptions Used:** Clearly states any defaults applied when user input omitted details (e.g., default duration or standard seating).
- **Constraints Considered:** Lists hard constraints satisfied (capacity, availability, accessibility) and soft preferences weighed.

### 4. Failure Scenarios (`src/decision.pl`, `src/explainer.pl`)
| Potential Failure | Why It Happens | How the System Prevents / Handles It |
| :--- | :--- | :--- |
| **Ambiguous / incomplete input** | User omits headcount, time, or equipment | Applies documented default assumptions or prompts for clarification |
| **Unrecognized / spam / unrelated input** | Greetings, gibberish, or punctuation-only text | Classified as `greeting`, `invalid_input`, or `out_of_domain` and short-circuited cleanly |
| **Access-level violation** | Student requests a `lecturer_only` or `management_only` room | Checked via `access_allowed/2` in `kb.pl` and flagged as `access_denied(Role, AccessLevel)` |
| **No venue meets all constraints** | Group too large or all matching rooms booked | Detects early in Decision Making and suggests relaxed/split-venue alternatives |
| **Missing equipment** | Venue fits capacity but lacks required AV/PCs | Flagged as `missing_equipment(List)` so Planner can provision or rank equipped venues higher |

---

## Implemented Knowledge Base (`src/kb.pl`)

### MSU Venues (`venue/7`)
| Venue ID | Name | Recognized Aliases | Location | Access Level | Max Capacity | Equipment |
| :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `chancellor_hall` | Chancellor Hall | `chancellor hall`, `auditorium` | Block A, Level 1 | `public` | 500 | `projector`, `pa_system`, `stage`, `wifi`, `wheelchair_accessible` |
| `lecture_theatre_1` | Lecture Theatre 1 | `lecture theatre 1`, `lt1` | Block B, Level 2 | `student` | 120 | `projector`, `whiteboard`, `microphone`, `wifi` |
| `computer_lab_a` | Computer Lab A | `computer lab a`, `lab a` | Block C, Level 3 | `student` | 45 | `pcs`, `projector`, `whiteboard`, `wifi` |
| `senate_boardroom` | Senate Boardroom | `senate boardroom`, `boardroom` | Admin Block, Level 5 | `lecturer_only` | 30 | `video_conferencing`, `projector`, `wifi` |
| `seminar_room_2` | Seminar Room 2 | `seminar room 2`, `sr2` | Block B, Level 4 | `student` | 70 | `projector`, `whiteboard`, `wifi` |

### Other KB Facts & Rules
- **Access Control (`access_allowed/2`):** `public` (everyone), `student` (students/lecturers/staff/management), `lecturer_only` (lecturers/staff/management — students prohibited), `management_only` (management only).
- **Availability (`available/3`):** Weekly day/slot facts (`monday`–`friday`, `morning`/`afternoon`) for each venue.
- **Domain Lexicon:** Intent keywords (`book`, `reserve`, `check`, `find`, `cancel`, etc.), greeting phrases, role keywords (`student`, `lecturer`, `prof`, `dean`, etc.), equipment phrases (`projector`, `pa system`, `pcs`, `zoom`, `wheelchair`, etc.), days/time slots, and headcount units (`people`, `pax`, `students`, `attendees`, etc.).

---

## How to Test the NLP Module

### Method 1: Interactive SWI-Prolog (Recommended)
1. Open a terminal in the project root folder and run:
   ```powershell
   swipl src/main.pl
   ```
2. At the `?-` prompt, run `run_pipeline/2` with **any sentence** inside double quotes (remember the period `.` at the end):
   ```prolog
   ?- run_pipeline("I'd like to book Chancellor Hall for Robotics Workshop, capacity is 60 people", R).
   ```
3. To inspect **each NLP stage step-by-step**, run:
   ```prolog
   ?- process_text("As a student, I want to reserve the Senate Boardroom for 20 people", Tokens),
      detect_intent(Tokens, Intent),
      extract_info(Tokens, Intent, Req),
      match_request_kb(Req, KBMatch).
   ```
4. Type `halt.` when done to exit SWI-Prolog.

### Method 2: Quick One-Liner (PowerShell / Terminal)
```powershell
swipl -q -g "consult('src/main.pl'), run_pipeline('Need a room with projector for 65 people for AI seminar', R), writeln(R), halt."
```
*(Use `''` for apostrophes inside single quotes, e.g., `'I''d like to book...'`.)*

### Example Sentences to Try
| What You Want to Test | Example Sentence | Expected NLP + KB Result |
| :--- | :--- | :--- |
| **Standard venue booking** | `"I'd like to book Chancellor Hall for Robotics Workshop, capacity is 60 people"` | `book_venue`, `chancellor_hall`, `'robotics workshop'`, `60` → `[access_ok, capacity_ok, equipment_ok]` |
| **Access restriction** | `"As a student, I want to reserve the Senate Boardroom for 20 people"` | `book_venue`, `senate_boardroom`, `20`, `student` → `access_denied(student, lecturer_only)` |
| **Over-capacity check** | `"Book Computer Lab A for Python Bootcamp with 80 students on Monday morning"` | `book_venue`, `computer_lab_a`, `'python bootcamp'`, `80`, `monday/morning` → `over_capacity(80, 45)` |
| **Open venue search** | `"Need a room with projector for 65 people for AI seminar"` | `book_venue`, `unspecified`, `'ai seminar'`, `65`, `[projector]` → `candidate_venues: [chancellor_hall, lecture_theatre_1, seminar_room_2]` |
| **Pure greeting** | `"Good morning"` or `"Hello"` | `greeting` → friendly guidance message (no false booking) |
| **Spam / punctuation** | `"!!!@@@###"` or `"   "` | `invalid_input` → clean invalid-input message |
| **Unrelated / gibberish** | `"What is the weather today?"` or `"asdfghjkl"` | `out_of_domain` → clean out-of-domain message |

### Reading the Output
- **`request(Intent, VenueId, EventName, Headcount, Role, Equipment, time(Day, Slot))`** — what the NLP module extracted from the sentence (`unspecified` or `0` means not mentioned).
- **`kb_match(...)`** — how the extracted request matched against `src/kb.pl` (either `venue_checked` with `[Access, Capacity, Equipment]` checks, `candidate_venues` if no specific venue was named, or a guidance message for non-booking inputs).

---

## Tech Stack & Repository Structure

- **Backend / Reasoning:** SWI-Prolog (`swipl`) + built-in HTTP server (`library(http/http_server)`)
- **Frontend:** HTML / CSS / JavaScript (`ui/`)
- **Submission Note:** We develop modularly in `src/` for clean GitHub collaboration, then merge everything into a **single `.pl` file** using `scripts/bundle.py` for final submission.

```text
IntelligentSystemA2/
├── README.md
├── src/
│   ├── main.pl         # [Implemented] Entry point (loads all modules & runs 8-stage pipeline)
│   ├── kb.pl           # [Implemented] MSU venues, access rules, availability & domain lexicon
│   ├── nlp.pl          # [Implemented] NLP processing, intent detection, info extraction & KB match
│   ├── decision.pl     # [Placeholder] Validation, default assumptions & failure checks
│   ├── planner.pl      # [Placeholder] Goal definition, action models, plan generation & selection
│   ├── explainer.pl    # [Placeholder] Plan justification, assumptions & contrastive explanations
│   └── server.pl       # [Placeholder] SWI-Prolog HTTP server & JSON API for ui/
├── scripts/
│   └── bundle.py       # [Placeholder] Combines src/*.pl into one .pl file for submission
└── ui/                 # Web interface (HTML / CSS / JS)
```

---

## Quick Start & Collaboration

1. **Install SWI-Prolog** (`swipl`) and clone the repo.
2. **Create a branch** for your module (e.g., `feat/decision`, `feat/planner`, `feat/explainer`, `feat/ui`).
3. **Load locally in SWI-Prolog:**
   ```bash
   swipl src/main.pl
   ```
4. **Bundle into a single `.pl` file before submission:**
   ```bash
   python scripts/bundle.py
   ```

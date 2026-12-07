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

### 2. Automated Planning (`src/planner.pl`, `src/kb.pl`) — *Implemented*
- **Goal Definition:** Defines the target allocation state (venue reserved, equipment assigned, constraints met).
- **Action Modelling:** Models domain actions with preconditions, effects, cost, and setup time (e.g., check availability, reserve venue, assign equipment, arrange layout).
- **Plan Generation:** Produces multiple valid candidate plans across available MSU venues.
- **Plan Comparison:** Evaluates and ranks candidate plans based on capacity fit, equipment match, setup effort, and user preferences.

### 3. Explainable Planning (`src/explainer.pl`) — *Implemented*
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
| `chancellor_hall` | Chancellor's Hall | `chancellor hall`, `chancellors hall`, `auditorium` | Science Tower, Level 3 | `public` | 500 | `projector`, `pa_system`, `stage`, `wifi`, `wheelchair_accessible` |
| `lecture_theatre_1` | Theatre 1 (Lecture Theatre 1) | `lecture theatre 1`, `theatre 1`, `lt1` | Management Tower, Level 3 | `student` | 120 | `projector`, `whiteboard`, `microphone`, `wifi` |
| `computer_lab_a` | General Computer Lab (S06) | `computer lab a`, `general computer lab`, `computer lab`, `lab a` | Science Tower, Level 6 | `student` | 45 | `pcs`, `projector`, `whiteboard`, `wifi` |
| `senate_boardroom` | Executive Meeting Room (M15) | `senate boardroom`, `boardroom`, `executive meeting room`, `meeting room` | Management Tower, Level 15 | `lecturer_only` | 36 | `video_conferencing`, `projector`, `wifi` |
| `seminar_room_2` | Seminar / Classroom (M08) | `seminar room 2`, `seminar classroom`, `sr2` | Management Tower, Level 8 | `student` | 70 | `projector`, `whiteboard`, `wifi` |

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
- **Frontend:** HTML / CSS / JavaScript (`ui/`) with automatic client-side **Demo Mode** fallback
- **Campus Navigation:** Embedded **Navee** indoor campus map (`https://navee.hifaisal.com/`) routing from **University Square** (`Floor_02`, `225, 75`) to the allocated venue
- **Submission Note:** Developed modularly in `src/` for collaboration, with `scripts/bundle.py` to merge into a single `.pl` file for final submission.

```text
PrologVenueAllocator/
├── README.md
├── src/
│   ├── main.pl         # [Implemented] Entry point (loads all modules & runs 8-stage pipeline)
│   ├── kb.pl           # [Implemented] MSU venues, access rules, availability, lexicon & Navee coords
│   ├── nlp.pl          # [Implemented] NLP processing, intent detection, info extraction & KB match
│   ├── decision.pl     # [Placeholder] Validation, default assumptions & failure checks
│   ├── planner.pl      # [Implemented] Goal definition, STRIPS actions, BFS planner & recovery
│   ├── explainer.pl    # [Implemented] Plan justification, assumptions & contrastive explanations
│   └── server.pl       # [Implemented] SWI-Prolog HTTP server & JSON API for ui/
├── tests/
│   └── test_planner.pl # [Implemented] Automated test suite for planning & failure recovery
├── scripts/
│   └── bundle.py       # [Placeholder] Combines src/*.pl into one .pl file for submission
└── ui/                 # [Implemented] Web interface (HTML / CSS / JS + MSU logo)
    ├── index.html
    ├── styles.css
    ├── app.js
    └── assets/msu-logo.png
```

---

## How to Run the Project

### 1. Run with SWI-Prolog (Live Backend + Web UI)
Requires [SWI-Prolog](https://www.swi-prolog.org/) (`swipl`). From the project root:

```powershell
swipl -s src/main.pl -g "start_server(8080)."
```

Open **http://localhost:8080** in your browser. The header status badge will show **Prolog Live**.

### 2. Run Web UI Only (Demo Mode, No SWI-Prolog Required)
If `swipl` is not installed, serve `ui/` with any static HTTP server (such as Python):

```powershell
python -m http.server 8080 --directory ui
```

Open **http://localhost:8080**. When `/api/health` is unreachable, the UI automatically runs in **Demo Mode** using an in-browser mirror of the Prolog knowledge base, planner, and explainer.

### 3. Run the Automated Prolog Test Suite
```powershell
swipl -q -g run_demo -t halt tests/test_planner.pl
```

### 4. HTTP API Endpoints (`src/server.pl`)
- `GET /` — Serves the static frontend from `ui/`
- `GET /api/health` — Backend connectivity check (`{ "status": "ok", "backend": "swi_prolog", "venue_count": 5 }`)
- `GET /api/venues` — Returns the Navee origin (`University Square`) and all MSU venues with availability & coordinates
- `POST /api/plan` — Accepts `{ "text": "...", "faults": [...] }` and returns the full 8-stage pipeline JSON (`request`, `kb_match`, `decision`, `goal`, `best_plan`, `other_plans`, `explanation`, `recovery`)

### 5. Bundle for Submission
```powershell
python scripts/bundle.py
```

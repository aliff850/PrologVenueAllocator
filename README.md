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

### 1. NLP (`src/nlp.pl`, `src/kb.pl`)
- **Domain Vocabulary Development:** MSU venues (lecture halls, seminar rooms, labs, auditorium), event types, equipment, time slots, and synonyms.
- **Knowledge Representation:** Maps unstructured user text into structured Prolog facts/terms (`request/5`).
- **Information Extraction:** Detects user intent and extracts key details (attendee count, event type, equipment, time slot, constraints, preferences).
- **Critical Evaluation:** Handles noisy phrasing, synonyms, and missing/ambiguous input while documenting NLP limitations.

### 2. Automated Planning (`src/planner.pl`, `src/kb.pl`)
- **Goal Definition:** Defines the target allocation state (venue reserved, equipment assigned, constraints met).
- **Action Modelling:** Models domain actions with preconditions, effects, cost, and setup time (e.g., check availability, reserve venue, assign equipment, arrange layout).
- **Plan Generation:** Produces multiple valid candidate plans across available MSU venues.
- **Plan Comparison:** Evaluates and ranks candidate plans based on capacity fit, equipment match, setup effort, and user preferences.

### 3. Explainable Planning (`src/explainer.pl`)
- **Why Selected Over Others:** Explains why the winning plan outperformed alternative or rejected plans.
- **Assumptions Used:** Clearly states any defaults applied when user input omitted details (e.g., default duration or standard seating).
- **Constraints Considered:** Lists hard constraints satisfied (capacity, availability, accessibility) and soft preferences weighed.

### 4. Failure Scenarios (`src/decision.pl`, `src/explainer.pl`)
| Potential Failure | Why It Happens | How the System Prevents / Handles It |
| :--- | :--- | :--- |
| **Ambiguous / incomplete input** | User omits headcount, time, or equipment | Applies documented default assumptions or prompts for clarification |
| **Unrecognized terms** | Slang, typos, or out-of-domain words | Synonym lexicon + keyword fallback; flags unrecognized tokens |
| **No venue meets all constraints** | Group too large or all matching rooms booked | Detects early in Decision Making and suggests relaxed/split-venue alternatives |
| **Conflicting constraints** | Contradictory requirements (e.g., tiny room for 300 people) | Flags the exact conflict and explains why no valid plan exists |
| **Missing equipment** | Venue fits capacity but lacks required AV/PCs | Planner models equipment-provisioning actions or ranks equipped venues higher |

---

## Tech Stack & Repository Structure

- **Backend / Reasoning:** SWI-Prolog (`swipl`) + built-in HTTP server (`library(http/http_server)`)
- **Frontend:** HTML / CSS / JavaScript (`ui/`)
- **Submission Note:** We develop modularly in `src/` for clean GitHub collaboration, then merge everything into a **single `.pl` file** using `scripts/bundle.py` for final submission.

```text
IntelligentSystemA2/
├── README.md
├── src/
│   ├── main.pl         # Entry point (loads all modules for CLI testing)
│   ├── server.pl       # SWI-Prolog HTTP server & JSON API for ui/
│   ├── kb.pl           # MSU venues, equipment, slots & domain vocabulary
│   ├── nlp.pl          # NLP processing, intent detection & info extraction
│   ├── decision.pl     # Validation, default assumptions & failure checks
│   ├── planner.pl      # Goal definition, action models, plan generation & selection
│   └── explainer.pl    # Plan justification, assumptions & contrastive explanations
├── scripts/
│   └── bundle.py       # Combines src/*.pl into one .pl file for submission
└── ui/                 # Web interface (HTML / CSS / JS)
```

---

## Quick Start & Collaboration

1. **Install SWI-Prolog** (`swipl`) and clone the repo.
2. **Create a branch** for your module (e.g., `feat/nlp`, `feat/planner`, `feat/explainer`, `feat/ui`).
3. **Load locally in SWI-Prolog:**
   ```bash
   swipl src/main.pl
   ```
4. **Bundle into a single `.pl` file before submission:**
   ```bash
   python scripts/bundle.py
   ```

// MSU Smart Venue Allocator — Frontend Controller
// Connects to SWI-Prolog HTTP API (src/server.pl) with automatic client-side
// Demo Mode fallback, plus embedded Navee campus navigation (navee.hifaisal.com).

const NAVEE_BASE_URL = "https://navee.hifaisal.com/";

const DEFAULT_ORIGIN = {
  floor: "Floor_02",
  x: 225,
  y: 75,
  label: "University Square",
};

const DEMO_VENUES = [
  {
    id: "chancellor_hall",
    name: "Chancellor's Hall",
    location: "Science Tower, Level 3",
    access_level: "public",
    max_capacity: 500,
    equipment: ["projector", "pa_system", "stage", "wifi", "wheelchair_accessible"],
    available_slots: [
      { day: "monday", slot: "morning" },
      { day: "monday", slot: "afternoon" },
      { day: "wednesday", slot: "morning" },
      { day: "friday", slot: "afternoon" },
    ],
    navee: { floor: "Floor_03", x: 273.24, y: 63.19, label: "Chancellor's Hall" },
  },
  {
    id: "lecture_theatre_1",
    name: "Theatre 1 (Lecture Theatre 1)",
    location: "Management Tower, Level 3",
    access_level: "student",
    max_capacity: 120,
    equipment: ["projector", "whiteboard", "microphone", "wifi"],
    available_slots: [
      { day: "monday", slot: "morning" },
      { day: "tuesday", slot: "afternoon" },
      { day: "thursday", slot: "morning" },
    ],
    navee: { floor: "Floor_03", x: 9.14, y: 149.09, label: "Theatre 1" },
  },
  {
    id: "computer_lab_a",
    name: "General Computer Lab (S06)",
    location: "Science Tower, Level 6",
    access_level: "student",
    max_capacity: 45,
    equipment: ["pcs", "projector", "whiteboard", "wifi"],
    available_slots: [
      { day: "monday", slot: "morning" },
      { day: "tuesday", slot: "morning" },
      { day: "wednesday", slot: "afternoon" },
    ],
    navee: { floor: "Floor_06", x: 288.39, y: 125.18, label: "General Computer Lab" },
  },
  {
    id: "senate_boardroom",
    name: "Executive Meeting Room (M15)",
    location: "Management Tower, Level 15",
    access_level: "lecturer_only",
    max_capacity: 36,
    equipment: ["video_conferencing", "projector", "wifi"],
    available_slots: [
      { day: "monday", slot: "afternoon" },
      { day: "thursday", slot: "afternoon" },
    ],
    navee: { floor: "Floor_15", x: 42.1, y: 145.06, label: "Meeting Room (36 pax)" },
  },
  {
    id: "seminar_room_2",
    name: "Seminar / Classroom (M08)",
    location: "Management Tower, Level 8",
    access_level: "student",
    max_capacity: 70,
    equipment: ["projector", "whiteboard", "wifi"],
    available_slots: [
      { day: "monday", slot: "morning" },
      { day: "tuesday", slot: "afternoon" },
      { day: "friday", slot: "morning" },
    ],
    navee: { floor: "Floor_08", x: 10.11, y: 148.15, label: "Seminar / Classroom" },
  },
];

const state = {
  liveBackend: false,
  origin: DEFAULT_ORIGIN,
  venues: DEMO_VENUES,
  lastText: "",
  lastData: null,
  selectedMapPlanIndex: 0,
};

const els = {
  backendBadge: document.getElementById("backendBadge"),
  backendBadgeText: document.getElementById("backendBadgeText"),
  toggleKbBtn: document.getElementById("toggleKbBtn"),
  closeKbBtn: document.getElementById("closeKbBtn"),
  kbDrawer: document.getElementById("kbDrawer"),
  kbTableContainer: document.getElementById("kbTableContainer"),
  requestForm: document.getElementById("requestForm"),
  requestInput: document.getElementById("requestInput"),
  runBtn: document.getElementById("runBtn"),
  clearBtn: document.getElementById("clearBtn"),
  pipelineSteps: document.getElementById("pipelineSteps"),
  pipelineSummaryTag: document.getElementById("pipelineSummaryTag"),
  resultsArea: document.getElementById("resultsArea"),
  intentBadge: document.getElementById("intentBadge"),
  extractedGrid: document.getElementById("extractedGrid"),
  tokensList: document.getElementById("tokensList"),
  decisionBadge: document.getElementById("decisionBadge"),
  kbMatchBlock: document.getElementById("kbMatchBlock"),
  goalBlock: document.getElementById("goalBlock"),
  planCountTag: document.getElementById("planCountTag"),
  noPlanBanner: document.getElementById("noPlanBanner"),
  planCardsGrid: document.getElementById("planCardsGrid"),
  comparisonTableWrap: document.getElementById("comparisonTableWrap"),
  comparisonHead: document.getElementById("comparisonHead"),
  comparisonBody: document.getElementById("comparisonBody"),
  campusNavSection: document.getElementById("campusNavSection"),
  naveeRouteLabel: document.getElementById("naveeRouteLabel"),
  naveePlanSwitcher: document.getElementById("naveePlanSwitcher"),
  naveeExternalLink: document.getElementById("naveeExternalLink"),
  naveeFrame: document.getElementById("naveeFrame"),
  explanationContent: document.getElementById("explanationContent"),
  recoveryOutcomeTag: document.getElementById("recoveryOutcomeTag"),
  faultVenueSelect: document.getElementById("faultVenueSelect"),
  faultActionSelect: document.getElementById("faultActionSelect"),
  faultReasonInput: document.getElementById("faultReasonInput"),
  simulateFaultBtn: document.getElementById("simulateFaultBtn"),
  recoveryLog: document.getElementById("recoveryLog"),
};

// ---------------------------------------------------------------------------
// Initialization & Backend Detection
// ---------------------------------------------------------------------------
async function init() {
  await checkBackend();
  renderVenueKB();
  populateFaultVenueDropdown();
  bindEvents();
}

async function checkBackend() {
  if (window.location.protocol === "file:") {
    setBackendStatus(false);
    return;
  }
  try {
    const res = await fetch("/api/health", { method: "GET" });
    if (!res.ok) throw new Error("Unavailable");
    const data = await res.json();
    if (data && data.status === "ok") {
      setBackendStatus(true);
      const vRes = await fetch("/api/venues");
      if (vRes.ok) {
        const vData = await vRes.json();
        if (vData.origin) state.origin = vData.origin;
        if (Array.isArray(vData.venues) && vData.venues.length) {
          state.venues = vData.venues;
        }
      }
      return;
    }
  } catch (_) {
    // Fall back to client-side Demo Mode
  }
  setBackendStatus(false);
}

function setBackendStatus(isLive) {
  state.liveBackend = isLive;
  els.backendBadge.classList.remove("status-checking", "status-live", "status-demo");
  if (isLive) {
    els.backendBadge.classList.add("status-live");
    els.backendBadgeText.textContent = "Prolog Live";
  } else {
    els.backendBadge.classList.add("status-demo");
    els.backendBadgeText.textContent = "Demo Mode";
  }
}

function bindEvents() {
  els.toggleKbBtn.addEventListener("click", () => {
    const isHidden = els.kbDrawer.classList.toggle("hidden");
    els.toggleKbBtn.setAttribute("aria-expanded", String(!isHidden));
  });

  els.closeKbBtn.addEventListener("click", () => {
    els.kbDrawer.classList.add("hidden");
    els.toggleKbBtn.setAttribute("aria-expanded", "false");
  });

  els.requestForm.addEventListener("submit", (e) => {
    e.preventDefault();
    const text = els.requestInput.value.trim();
    if (!text) return;
    runPipelineRequest(text, []);
  });

  els.clearBtn.addEventListener("click", () => {
    els.requestInput.value = "";
    state.lastText = "";
    state.lastData = null;
    state.selectedMapPlanIndex = 0;
    els.resultsArea.classList.add("hidden");
    els.campusNavSection.classList.add("hidden");
    els.naveeFrame.src = "about:blank";
    resetPipelineBar();
    els.requestInput.focus();
  });

  document.querySelectorAll(".chip").forEach((chip) => {
    chip.addEventListener("click", () => {
      const text = chip.getAttribute("data-text");
      els.requestInput.value = text;
      runPipelineRequest(text, []);
    });
  });

  document.querySelectorAll(".fault-preset-btn").forEach((btn) => {
    btn.addEventListener("click", () => {
      if (!state.lastText || !state.lastData) return;
      const mode = btn.getAttribute("data-fault");
      const plans = getAllRankedPlans(state.lastData);
      let faults = [];
      if (mode === "slot_taken" && plans[0]) {
        faults = [
          {
            venue: plans[0].venue_id,
            day: plans[0].metrics.day,
            slot: plans[0].metrics.slot,
            action: "check_availability",
            reason: "Slot taken by another booking",
          },
        ];
      } else if (mode === "equip_fault" && plans.length > 0) {
        faults = plans.slice(0, 2).map((p) => ({
          venue: p.venue_id,
          day: p.metrics.day,
          slot: p.metrics.slot,
          action: "assign_equipment",
          reason: "Projector faulty during setup",
        }));
      }
      runPipelineRequest(state.lastText, faults);
    });
  });

  els.simulateFaultBtn.addEventListener("click", () => {
    if (!state.lastText) return;
    const venue = els.faultVenueSelect.value;
    const action = els.faultActionSelect.value;
    const reason = els.faultReasonInput.value.trim() || "Simulated runtime fault";
    runPipelineRequest(state.lastText, [{ venue, day: "*", slot: "*", action, reason }]);
  });
}

function getAllRankedPlans(data) {
  if (!data || !data.best_plan) return [];
  return [data.best_plan, ...(data.other_plans || [])];
}

function getNaveeMeta(planOrVenueId) {
  if (planOrVenueId && typeof planOrVenueId === "object" && planOrVenueId.navee) {
    return planOrVenueId.navee;
  }
  const id = typeof planOrVenueId === "string" ? planOrVenueId : planOrVenueId?.venue_id;
  const match = state.venues.find((v) => v.id === id);
  return match?.navee || null;
}

function buildNaveeUrl(dest) {
  const url = new URL(NAVEE_BASE_URL);
  url.searchParams.set("floor", state.origin.floor);
  url.searchParams.set("x", String(state.origin.x));
  url.searchParams.set("y", String(state.origin.y));
  url.searchParams.set("label", state.origin.label);
  if (dest) {
    url.searchParams.set("toFloor", dest.floor);
    url.searchParams.set("toX", String(dest.x));
    url.searchParams.set("toY", String(dest.y));
    url.searchParams.set("toLabel", dest.label);
  }
  return url.toString();
}

// ---------------------------------------------------------------------------
// API Call / Demo Fallback
// ---------------------------------------------------------------------------
async function runPipelineRequest(text, faults) {
  state.lastText = text;
  state.selectedMapPlanIndex = 0;
  els.runBtn.disabled = true;
  els.runBtn.textContent = "Allocating…";

  let data;
  try {
    if (state.liveBackend) {
      try {
        const res = await fetch("/api/plan", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ text, faults }),
        });
        if (!res.ok) throw new Error("API error");
        data = await res.json();
      } catch (_) {
        setBackendStatus(false);
        data = runDemoPipeline(text, faults);
      }
    } else {
      data = runDemoPipeline(text, faults);
    }
  } finally {
    els.runBtn.disabled = false;
    els.runBtn.textContent = "Allocate Venue";
  }

  state.lastData = data;
  renderResults(data);
}

// ---------------------------------------------------------------------------
// Rendering
// ---------------------------------------------------------------------------
function renderVenueKB() {
  const rows = state.venues
    .map((v) => {
      const slots = v.available_slots.map((s) => `${s.day} ${s.slot}`).join(", ");
      const mapHref = v.navee ? buildNaveeUrl(v.navee) : NAVEE_BASE_URL;
      return `
        <tr>
          <td><strong>${escapeHtml(v.name)}</strong><br><span class="hint"><code>${escapeHtml(v.id)}</code></span></td>
          <td>${escapeHtml(v.location)}</td>
          <td><span class="tag tag-neutral">${escapeHtml(v.access_level)}</span></td>
          <td>${v.max_capacity}</td>
          <td>${v.equipment.map((e) => `<code>${escapeHtml(e)}</code>`).join(", ")}</td>
          <td>${escapeHtml(slots)}</td>
          <td><a class="btn btn-outline btn-sm" href="${escapeHtml(mapHref)}" target="_blank" rel="noopener noreferrer">Navee Map</a></td>
        </tr>`;
    })
    .join("");

  els.kbTableContainer.innerHTML = `
    <table class="data-table">
      <thead>
        <tr>
          <th>Venue</th>
          <th>Location</th>
          <th>Access</th>
          <th>Capacity</th>
          <th>Equipment</th>
          <th>Available Slots</th>
          <th>Campus Map</th>
        </tr>
      </thead>
      <tbody>${rows}</tbody>
    </table>`;
}

function populateFaultVenueDropdown() {
  els.faultVenueSelect.innerHTML = state.venues
    .map((v) => `<option value="${escapeHtml(v.id)}">${escapeHtml(v.name)}</option>`)
    .join("");
}

function resetPipelineBar() {
  els.pipelineSteps.querySelectorAll(".step").forEach((s) => {
    s.classList.remove("done", "stopped");
  });
  els.pipelineSummaryTag.textContent = "Ready";
  els.pipelineSummaryTag.className = "tag tag-neutral";
}

function renderPipelineBar(data) {
  const shortCircuited = ["greeting", "invalid_input", "out_of_domain"].includes(data.intent);
  els.pipelineSteps.querySelectorAll(".step").forEach((stepEl) => {
    const stage = Number(stepEl.getAttribute("data-stage"));
    stepEl.classList.remove("done", "stopped");
    if (shortCircuited) {
      if (stage <= 4) stepEl.classList.add("done");
      else if (stage === 5) stepEl.classList.add("stopped");
    } else if (!data.best_plan && stage >= 7) {
      stepEl.classList.add(stage === 7 ? "stopped" : "done");
    } else {
      stepEl.classList.add("done");
    }
  });

  if (shortCircuited) {
    els.pipelineSummaryTag.textContent = `Short-circuited (${data.intent})`;
    els.pipelineSummaryTag.className = "tag tag-warn";
  } else if (!data.best_plan) {
    els.pipelineSummaryTag.textContent = "No feasible plan";
    els.pipelineSummaryTag.className = "tag tag-err";
  } else {
    els.pipelineSummaryTag.textContent = "8/8 stages passed";
    els.pipelineSummaryTag.className = "tag tag-ok";
  }
}

function renderResults(data) {
  els.resultsArea.classList.remove("hidden");
  renderPipelineBar(data);
  renderPlans(data);
  renderCampusNav(data);
  renderExplanation(data);
  renderNLPAndDecision(data);
  renderRecovery(data);
}

function renderPlans(data) {
  const plans = getAllRankedPlans(data);
  els.planCountTag.textContent = `${plans.length} plan${plans.length === 1 ? "" : "s"}`;

  if (plans.length === 0) {
    els.noPlanBanner.classList.remove("hidden");
    els.noPlanBanner.textContent =
      data.explanation && data.explanation.summary
        ? data.explanation.summary
        : "No feasible venue plan satisfied all constraints.";
    els.planCardsGrid.innerHTML = "";
    els.comparisonTableWrap.classList.add("hidden");
    return;
  }

  els.noPlanBanner.classList.add("hidden");
  const tiers = ["Plan A · Primary", "Plan B · Alternative", "Plan C · Backup"];

  els.planCardsGrid.innerHTML = plans
    .map((p, idx) => {
      const m = p.metrics;
      const isPrimary = idx === 0;
      const isActiveOnMap = idx === state.selectedMapPlanIndex;
      const violHtml =
        p.violations && p.violations.length
          ? `<div class="plan-violations">Differs from request: ${escapeHtml(p.violations.join(", "))}</div>`
          : "";
      return `
        <article class="plan-item ${isPrimary ? "is-primary" : ""}">
          <div class="plan-head">
            <span class="plan-tier">${tiers[idx] || `Plan ${idx + 1}`}</span>
            <span class="tag ${riskTagClass(m.risk)}">${escapeHtml(m.risk)} risk</span>
          </div>
          <h3 class="plan-venue">${escapeHtml(p.venue_name)}</h3>
          <div class="plan-meta">
            ${escapeHtml(p.location)} &middot; <strong>${escapeHtml(m.day)} ${escapeHtml(m.slot)}</strong><br>
            ${m.occupancy_pct}% capacity (${p.max_capacity} max) &middot; Cost ${m.cost} &middot; Setup ${m.setup_minutes}m
          </div>
          <div class="plan-steps">${escapeHtml((p.steps || []).join(" -> "))}</div>
          ${violHtml}
          <div class="plan-actions">
            <button
              type="button"
              class="btn btn-sm btn-outline plan-nav-btn ${isActiveOnMap ? "is-active" : ""}"
              data-plan-index="${idx}"
            >
              ${isActiveOnMap ? "Showing on Campus" : "View on Campus"}
            </button>
          </div>
        </article>`;
    })
    .join("");

  els.planCardsGrid.querySelectorAll(".plan-nav-btn").forEach((btn) => {
    btn.addEventListener("click", () => {
      const idx = Number(btn.getAttribute("data-plan-index"));
      selectPlanOnCampusMap(idx, true);
    });
  });

  els.comparisonTableWrap.classList.remove("hidden");
  els.comparisonHead.innerHTML = `
    <th>Metric</th>
    ${plans
      .map(
        (p, i) =>
          `<th class="${i === 0 ? "col-primary" : ""}">Plan ${["A", "B", "C"][i] || i + 1}: ${escapeHtml(p.venue_name)}</th>`
      )
      .join("")}`;

  const rows = [
    ["Location", (p) => p.location],
    ["Cost (units)", (p) => p.metrics.cost],
    ["Setup Time (min)", (p) => p.metrics.setup_minutes],
    ["Complexity (steps)", (p) => p.metrics.complexity],
    ["Risk", (p) => p.metrics.risk],
    ["Seats Used", (p) => `${p.metrics.occupancy_pct}%`],
    ["Time Slot", (p) => `${p.metrics.day} ${p.metrics.slot}`],
  ];

  els.comparisonBody.innerHTML = rows
    .map(
      ([label, getter]) => `
      <tr>
        <td><strong>${escapeHtml(label)}</strong></td>
        ${plans.map((p) => `<td>${escapeHtml(String(getter(p)))}</td>`).join("")}
      </tr>`
    )
    .join("");
}

function renderCampusNav(data) {
  const plans = getAllRankedPlans(data);
  if (plans.length === 0) {
    els.campusNavSection.classList.add("hidden");
    els.naveeFrame.src = "about:blank";
    return;
  }

  // If recovery selected a fallback plan (e.g., Plan B after Plan A failed), highlight it by default
  const rec = data.recovery?.outcome;
  if (rec && rec.venue_id) {
    const recIdx = plans.findIndex((p) => p.venue_id === rec.venue_id);
    if (recIdx >= 0 && state.selectedMapPlanIndex === 0) {
      state.selectedMapPlanIndex = recIdx;
    }
  }

  if (state.selectedMapPlanIndex >= plans.length) {
    state.selectedMapPlanIndex = 0;
  }

  els.campusNavSection.classList.remove("hidden");

  els.naveePlanSwitcher.innerHTML = plans
    .map((p, idx) => {
      const letter = ["A", "B", "C"][idx] || idx + 1;
      const active = idx === state.selectedMapPlanIndex;
      return `<button type="button" class="btn btn-sm btn-outline navee-switch-btn ${
        active ? "is-active" : ""
      }" data-plan-index="${idx}">Plan ${letter}</button>`;
    })
    .join("");

  els.naveePlanSwitcher.querySelectorAll(".navee-switch-btn").forEach((btn) => {
    btn.addEventListener("click", () => {
      const idx = Number(btn.getAttribute("data-plan-index"));
      selectPlanOnCampusMap(idx, false);
    });
  });

  updateNaveeMapTarget(plans[state.selectedMapPlanIndex]);
}

function selectPlanOnCampusMap(idx, scrollIntoView) {
  if (!state.lastData) return;
  const plans = getAllRankedPlans(state.lastData);
  if (!plans[idx]) return;
  state.selectedMapPlanIndex = idx;
  renderPlans(state.lastData);
  renderCampusNav(state.lastData);
  if (scrollIntoView) {
    els.campusNavSection.scrollIntoView({ behavior: "smooth", block: "start" });
  }
}

function updateNaveeMapTarget(plan) {
  const dest = getNaveeMeta(plan);
  const url = buildNaveeUrl(dest);
  els.naveeRouteLabel.textContent = `${state.origin.label} (Level 2) -> ${plan.venue_name} (${plan.location})`;
  els.naveeExternalLink.href = url;
  if (els.naveeFrame.src !== url) {
    els.naveeFrame.src = url;
  }
}

function renderExplanation(data) {
  const exp = data.explanation || {};
  const comparisons = exp.comparisons || [];
  const assumptions = exp.assumptions || [];
  const constraints = exp.constraints || [];

  els.explanationContent.innerHTML = `
    <div class="explanation-summary">${escapeHtml(exp.summary || "No explanation available.")}</div>
    ${
      comparisons.length
        ? `<h3>Why Other Plans Were Not Selected</h3><ul>${comparisons
            .map((c) => `<li>${escapeHtml(c)}</li>`)
            .join("")}</ul>`
        : ""
    }
    ${
      assumptions.length
        ? `<h3>Assumptions Used</h3><ul>${assumptions.map((a) => `<li>${escapeHtml(a)}</li>`).join("")}</ul>`
        : ""
    }
    ${
      constraints.length
        ? `<h3>Hard Constraints Checked</h3><ul>${constraints.map((c) => `<li>${escapeHtml(c)}</li>`).join("")}</ul>`
        : ""
    }`;
}

function renderNLPAndDecision(data) {
  const req = data.request || {};
  const dec = data.decision || {};
  const kb = data.kb_match || {};

  els.intentBadge.textContent = data.intent || "unknown";
  els.decisionBadge.textContent = dec.status || "ok";
  els.decisionBadge.className =
    dec.status === "ok" || dec.status === "valid"
      ? "tag tag-ok"
      : ["greeting", "invalid_input", "out_of_domain"].includes(dec.status)
      ? "tag tag-warn"
      : "tag tag-err";

  const fields = [
    ["Venue", req.venue_id],
    ["Event", req.event_name],
    ["Headcount", req.headcount > 0 ? `${req.headcount} people` : "unspecified"],
    ["Role", req.role],
    ["Schedule", `${req.day} ${req.slot}`],
    ["Equipment", Array.isArray(req.equipment) && req.equipment.length ? req.equipment.join(", ") : "none"],
  ];

  els.extractedGrid.innerHTML = fields
    .map(
      ([label, val]) => `
      <div class="dl-row">
        <dt>${escapeHtml(label)}</dt>
        <dd>${escapeHtml(String(val ?? "unspecified"))}</dd>
      </div>`
    )
    .join("");

  let kbHtml = "";
  if (kb.type === "venue_checked" && Array.isArray(kb.checks)) {
    kbHtml = `
      <div><strong>Checked Venue:</strong> <code>${escapeHtml(kb.venue_id)}</code></div>
      <ul class="check-list">
        ${kb.checks
          .map(
            (c) => `
          <li class="check-item ${c.status === "ok" ? "ok" : "failed"}">
            <span><strong>${escapeHtml(c.check)}</strong></span>
            <span>${escapeHtml(c.detail)}</span>
          </li>`
          )
          .join("")}
      </ul>`;
  } else if (kb.type === "candidate_venues") {
    const vList = kb.venues && kb.venues.length ? kb.venues.map((v) => `<code>${escapeHtml(v)}</code>`).join(", ") : "None";
    kbHtml = `<div><strong>Matching KB Venues:</strong> ${vList}</div>`;
  } else if (kb.message) {
    kbHtml = `<div class="alert alert-error">${escapeHtml(kb.message)}</div>`;
  }
  els.kbMatchBlock.innerHTML = kbHtml;

  els.tokensList.innerHTML = (data.tokens || [])
    .map((t) => `<span class="token-pill">${escapeHtml(t)}</span>`)
    .join("");

  const goals = data.goal || [];
  els.goalBlock.innerHTML = goals.length
    ? `<span class="sub-label">Goal State (${goals.length} facts)</span><div class="token-pills">${goals
        .map((g) => `<span class="token-pill">${escapeHtml(g)}</span>`)
        .join("")}</div>`
    : `<span class="hint">No planning goal generated for this intent.</span>`;
}

function renderRecovery(data) {
  const rec = data.recovery || { outcome: { type: "skipped" }, log: [] };
  const outcome = rec.outcome || {};
  const log = rec.log || [];

  if (outcome.type === "booked") {
    els.recoveryOutcomeTag.textContent = `Confirmed: ${outcome.venue_id}`;
    els.recoveryOutcomeTag.className = "tag tag-ok";
  } else if (outcome.type === "needs_user_approval") {
    els.recoveryOutcomeTag.textContent = `Needs approval: ${outcome.venue_id}`;
    els.recoveryOutcomeTag.className = "tag tag-warn";
  } else if (outcome.type === "no_plan_left") {
    els.recoveryOutcomeTag.textContent = "All plans failed";
    els.recoveryOutcomeTag.className = "tag tag-err";
  } else {
    els.recoveryOutcomeTag.textContent = "Skipped";
    els.recoveryOutcomeTag.className = "tag tag-neutral";
  }

  if (!log.length) {
    els.recoveryLog.innerHTML = `<div class="hint">No execution log for this request.</div>`;
    return;
  }

  els.recoveryLog.innerHTML = log
    .map((entry) => {
      if (entry.status === "failed") {
        return `<div class="rec-entry failed"><strong>FAILED</strong> <code>${escapeHtml(
          entry.venue_id
        )}</code> at <code>${escapeHtml(entry.action)}</code>: ${escapeHtml(entry.reason)}</div>`;
      }
      return `<div class="rec-entry succeeded"><strong>SUCCESS</strong> <code>${escapeHtml(
        entry.venue_id
      )}</code> completed all 7 planning steps.</div>`;
    })
    .join("");
}

function riskTagClass(risk) {
  if (risk === "low") return "tag-ok";
  if (risk === "medium") return "tag-warn";
  return "tag-err";
}

function escapeHtml(str) {
  return String(str)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
}

// ---------------------------------------------------------------------------
// Client-Side Demo Fallback (mirrors kb.pl, nlp.pl, planner.pl, explainer.pl)
// ---------------------------------------------------------------------------
function runDemoPipeline(rawText, faults) {
  const tokens = rawText
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, " ")
    .trim()
    .split(/\s+/)
    .filter(Boolean);

  let intent = "out_of_domain";
  if (tokens.length === 0) intent = "invalid_input";
  else if (tokens.some((t) => ["cancel", "cancellation"].includes(t))) intent = "cancel_booking";
  else if (tokens.some((t) => ["check", "availability", "available", "free"].includes(t))) intent = "check_availability";
  else if (tokens.some((t) => ["book", "booking", "reserve", "need", "want", "find", "allocate", "room", "hall", "venue", "lab"].includes(t)))
    intent = "book_venue";
  else if (tokens.some((t) => ["hello", "hi", "hey"].includes(t))) intent = "greeting";

  if (["greeting", "invalid_input", "out_of_domain"].includes(intent)) {
    const msgs = {
      greeting: "Hello! Please tell me which MSU venue, event, or capacity you need to book.",
      invalid_input: "No readable request detected. Please enter a venue booking request.",
      out_of_domain: "Your message does not appear to be a venue allocation request.",
    };
    return {
      input: rawText,
      tokens,
      intent,
      request: { intent, venue_id: "unspecified", event_name: "unspecified", headcount: 0, role: "unspecified", equipment: [], day: "unspecified", slot: "unspecified" },
      kb_match: { type: intent, message: msgs[intent] },
      decision: { status: intent, assumptions: [], issues: [msgs[intent]] },
      goal: [],
      best_plan: null,
      other_plans: [],
      explanation: { summary: msgs[intent], comparisons: [], assumptions: [], constraints: [] },
      recovery: { outcome: { type: "skipped" }, log: [] },
    };
  }

  let venueId = "unspecified";
  if (tokens.includes("chancellor") || tokens.includes("chancellors") || tokens.includes("auditorium")) venueId = "chancellor_hall";
  else if ((tokens.includes("theatre") && tokens.includes("1")) || tokens.includes("lt1")) venueId = "lecture_theatre_1";
  else if (tokens.includes("computer") || (tokens.includes("lab") && tokens.includes("a"))) venueId = "computer_lab_a";
  else if (tokens.includes("boardroom") || tokens.includes("senate") || tokens.includes("executive") || tokens.includes("meeting"))
    venueId = "senate_boardroom";
  else if (tokens.includes("seminar") || tokens.includes("sr2")) venueId = "seminar_room_2";

  let headcount = 0;
  for (let i = 0; i < tokens.length; i++) {
    const n = parseInt(tokens[i], 10);
    if (!Number.isNaN(n) && n > 0 && n < 5000 && (!tokens[i - 1] || tokens[i - 1] !== "room")) {
      headcount = n;
      break;
    }
  }

  let role = "student";
  const assumptions = [];
  if (tokens.includes("lecturer") || tokens.includes("prof") || tokens.includes("staff")) role = "lecturer";
  else if (tokens.includes("management") || tokens.includes("admin") || tokens.includes("dean")) role = "management";
  else if (tokens.includes("public") || tokens.includes("guest") || tokens.includes("visitor")) role = "public";
  else if (!tokens.includes("student")) assumptions.push("Assumed student role (none specified)");

  const equipMap = [
    ["video", "video_conferencing"],
    ["conferencing", "video_conferencing"],
    ["projector", "projector"],
    ["pcs", "pcs"],
    ["computers", "pcs"],
    ["computer", "pcs"],
    ["microphone", "microphone"],
    ["mic", "microphone"],
    ["whiteboard", "whiteboard"],
    ["wifi", "wifi"],
    ["stage", "stage"],
    ["pa", "pa_system"],
  ];
  const equipment = [...new Set(equipMap.filter(([k]) => tokens.includes(k)).map(([, v]) => v))];

  const days = ["monday", "tuesday", "wednesday", "thursday", "friday"];
  const day = tokens.find((t) => days.includes(t)) || "monday";
  const slot = tokens.includes("afternoon") ? "afternoon" : "morning";

  const request = { intent, venue_id: venueId, event_name: "unspecified", headcount, role, equipment, day, slot };

  const accessOk = (r, level) => {
    if (level === "public") return true;
    if (level === "student") return ["student", "lecturer", "management"].includes(r);
    if (level === "lecturer_only") return ["lecturer", "management"].includes(r);
    if (level === "management_only") return r === "management";
    return false;
  };

  let kbMatch;
  if (venueId !== "unspecified") {
    const v = DEMO_VENUES.find((x) => x.id === venueId);
    const missing = equipment.filter((e) => !v.equipment.includes(e));
    kbMatch = {
      type: "venue_checked",
      venue_id: venueId,
      checks: [
        { check: "access", status: accessOk(role, v.access_level) ? "ok" : "failed", detail: accessOk(role, v.access_level) ? "Allowed" : `Role ${role} cannot book ${v.access_level} venue` },
        { check: "capacity", status: headcount <= v.max_capacity ? "ok" : "failed", detail: headcount <= v.max_capacity ? "Sufficient" : `Requested ${headcount} exceeds max ${v.max_capacity}` },
        { check: "equipment", status: missing.length === 0 ? "ok" : "failed", detail: missing.length === 0 ? "All available" : `Missing: ${missing.join(", ")}` },
      ],
    };
  } else {
    const matching = DEMO_VENUES.filter(
      (v) => accessOk(role, v.access_level) && headcount <= v.max_capacity && equipment.every((e) => v.equipment.includes(e))
    ).map((v) => v.id);
    kbMatch = { type: "candidate_venues", venues: matching };
  }

  const steps = ["check_access", "check_availability", "verify_suitability", "reserve_venue", "assign_equipment", "arrange_layout", "confirm_booking"];
  const candidates = [];
  for (const v of DEMO_VENUES) {
    if (!accessOk(role, v.access_level)) continue;
    if (headcount > v.max_capacity) continue;
    if (!equipment.every((e) => v.equipment.includes(e))) continue;
    for (const av of v.available_slots) {
      const timeShift = av.day === day && av.slot === slot ? 0 : 1;
      const notReq = venueId !== "unspecified" && v.id !== venueId ? 1 : 0;
      const occ = headcount > 0 ? Math.round((headcount / v.max_capacity) * 100) : 10;
      const risk = occ <= 85 ? "low" : occ <= 95 ? "medium" : "high";
      const riskLvl = risk === "low" ? 0 : risk === "medium" ? 1 : 2;
      const spare = v.max_capacity - headcount;
      const setup = 20 + (v.id === "chancellor_hall" ? 15 : 5);
      const cost = 3 + (v.id === "chancellor_hall" ? 3 : 1);
      const violations = [];
      if (timeShift) violations.push(`alternative_time(${av.day}, ${av.slot})`);
      if (notReq) violations.push(`alternative_venue(${v.id})`);
      candidates.push({
        venue_id: v.id,
        venue_name: v.name,
        location: v.location,
        access_level: v.access_level,
        max_capacity: v.max_capacity,
        navee: v.navee,
        steps,
        metrics: { cost, setup_minutes: setup, complexity: 7, risk, occupancy_pct: occ, day: av.day, slot: av.slot },
        _rank: [timeShift, notReq, riskLvl, spare, setup, cost],
        violations,
      });
    }
  }

  candidates.sort((a, b) => {
    for (let i = 0; i < a._rank.length; i++) {
      if (a._rank[i] !== b._rank[i]) return a._rank[i] - b._rank[i];
    }
    return 0;
  });

  const top3 = candidates.slice(0, 3);
  const bestPlan = top3[0] || null;
  const otherPlans = top3.slice(1);

  const planningAssumptions = [
    ...assumptions,
    "Cost units and setup minutes are estimated system values, not official MSU data.",
    "Risk is based on crowding: Low (<=85%), Medium (85-95%), High (>95%).",
  ];
  const constraints = [
    "The venue must have enough seats for everyone",
    "The venue must be available on the requested day and time",
    "The user role must have permission to use the venue",
    "The venue must have the required equipment",
  ];

  const explanation = bestPlan
    ? {
        summary: `Plan ${bestPlan.venue_id} was selected because it provides the best balance of low risk and a reasonable setup time.`,
        comparisons: otherPlans.map(
          (p) => `Plan ${p.venue_id} was not selected because it had a lower ranking (e.g., crowding issues, time shift, or longer setup time).`
        ),
        assumptions: planningAssumptions,
        constraints,
      }
    : {
        summary: "No feasible venue plan satisfied all hard constraints (access, capacity, equipment, and availability).",
        comparisons: [],
        assumptions: planningAssumptions,
        constraints,
      };

  const recLog = [];
  let recOutcome = { type: "no_plan_left", venue_id: null, violations: [] };
  for (const p of top3) {
    const hit = (faults || []).find(
      (f) =>
        (!f.venue || f.venue === "*" || f.venue === p.venue_id) &&
        (!f.day || f.day === "*" || f.day === p.metrics.day) &&
        (!f.slot || f.slot === "*" || f.slot === p.metrics.slot)
    );
    if (hit) {
      recLog.push({ status: "failed", venue_id: p.venue_id, action: hit.action, reason: hit.reason });
    } else {
      recLog.push({ status: "succeeded", venue_id: p.venue_id });
      recOutcome = p.violations.length
        ? { type: "needs_user_approval", venue_id: p.venue_id, violations: p.violations }
        : { type: "booked", venue_id: p.venue_id, violations: [] };
      break;
    }
  }

  return {
    input: rawText,
    tokens,
    intent,
    request,
    kb_match: kbMatch,
    decision: { status: bestPlan ? "ok" : "no_feasible_venue", assumptions, issues: [] },
    goal: ["access_granted", "slot_free", "venue_suitable", "venue_reserved", "equipment_assigned", "layout_arranged", "booking_confirmed"],
    best_plan: bestPlan,
    other_plans: otherPlans,
    explanation,
    recovery: { outcome: recOutcome, log: recLog },
  };
}

init();

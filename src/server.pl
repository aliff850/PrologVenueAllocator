% =============================================================================
% File: src/server.pl
% Module: SWI-Prolog HTTP Server & JSON API
%
% Responsibilities:
%   - Serve static frontend files from ui/ (HTML / CSS / JS)
%   - Expose GET  /api/health  for live backend connectivity check
%   - Expose GET  /api/venues  returning MSU venue knowledge base facts
%   - Expose POST /api/plan    accepting { "text": "...", "faults": [...] }
%     and returning full 8-stage pipeline JSON (NLP, KB match, decision,
%     Plan A/B/C, explanation, and failure recovery log)
% =============================================================================

:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_json)).
:- use_module(library(http/http_files)).

:- http_handler(root(.),            serve_ui,            [prefix]).
:- http_handler(root('api/health'), handle_health,       [method(get)]).
:- http_handler(root('api/venues'), handle_venues,       [method(get)]).
:- http_handler(root('api/plan'),   handle_plan_request, [method(post)]).

% serve_ui(+Request)
% Serves static files from ui/ with ui/index.html as default document.
serve_ui(Request) :-
    http_reply_from_files('ui', [indexes(['index.html'])], Request).

% start_server(+Port)
% Start SWI-Prolog HTTP server on Port (e.g., start_server(8080).)
start_server(Port) :-
    http_server(http_dispatch, [port(Port)]),
    format('MSU Smart Venue Allocation server running at http://localhost:~w~n', [Port]).

% -----------------------------------------------------------------------------
% GET /api/health
% -----------------------------------------------------------------------------
handle_health(_Request) :-
    findall(V, venue(V, _, _, _, _, _, _), Venues),
    length(Venues, Count),
    reply_json_dict(_{status: ok, backend: swi_prolog, venue_count: Count}).

% -----------------------------------------------------------------------------
% GET /api/venues
% -----------------------------------------------------------------------------
handle_venues(_Request) :-
    navee_origin(OrigFloor, OrigX, OrigY, OrigLabel),
    findall(VObj,
            ( venue(Id, Name, _Aliases, Loc, Access, Cap, Equip),
              findall(_{day: D, slot: S}, available(Id, D, S), Slots),
              navee_coords_dict(Id, NaveeDict),
              VObj = _{
                  id: Id,
                  name: Name,
                  location: Loc,
                  access_level: Access,
                  max_capacity: Cap,
                  equipment: Equip,
                  available_slots: Slots,
                  navee: NaveeDict
              }
            ),
            VenueList),
    reply_json_dict(_{
        origin: _{floor: OrigFloor, x: OrigX, y: OrigY, label: OrigLabel},
        venues: VenueList
    }).

navee_coords_dict(VenueId, _{floor: F, x: X, y: Y, label: L}) :-
    venue_navee(VenueId, F, X, Y, L), !.
navee_coords_dict(_, null).

% -----------------------------------------------------------------------------
% POST /api/plan
% Body: { "text": "...", "faults": [ { "venue": "...", "day": "...",
%         "slot": "...", "action": "...", "reason": "..." } ] }
% -----------------------------------------------------------------------------
handle_plan_request(HttpRequest) :-
    http_read_json_dict(HttpRequest, Body),
    (   get_dict(text, Body, RawText) -> true ; RawText = "" ),
    (   get_dict(faults, Body, RawFaults) -> true ; RawFaults = [] ),
    maplist(json_to_fault, RawFaults, FaultTerms),
    execute_api_pipeline(RawText, FaultTerms, JsonResponse),
    reply_json_dict(JsonResponse).

json_to_fault(Dict, fault(Venue, Day, Slot, Action, Reason)) :-
    get_or_wild(venue,  Dict, Venue),
    get_or_wild(day,    Dict, Day),
    get_or_wild(slot,   Dict, Slot),
    get_or_wild(action, Dict, Action),
    (   get_dict(reason, Dict, RStr) -> atom_string(Reason, RStr)
    ;   Reason = 'Simulated runtime fault'
    ).

get_or_wild(Key, Dict, Term) :-
    (   get_dict(Key, Dict, Val), Val \= "", Val \= "*" ->
        atom_string(Term, Val)
    ;   Term = _
    ).

% -----------------------------------------------------------------------------
% Pipeline Orchestration for API (safe for none / empty plans / non-actionable)
% -----------------------------------------------------------------------------
execute_api_pipeline(RawText, FaultTerms, JsonResponse) :-
    % Stages 2-4: NLP Processing -> Intent -> Info Extraction -> KB Match
    process_text(RawText, Tokens),
    detect_intent(Tokens, Intent),
    extract_info(Tokens, Intent, Request),
    match_request_kb(Request, KBMatch),

    (   member(Intent, [greeting, invalid_input, out_of_domain]) ->
        KBMatch = kb_match(Intent, Msg),
        Decision = decision(Intent, Request, [], [Msg]),
        GoalFacts = [],
        BestPlan = none,
        OtherPlans = [],
        Explanation = explanation(Msg, [], [], []),
        RecoveryJson = _{outcome: skipped, log: []}
    ;   % Stage 5: Decision Making
        evaluate_request(Request, Decision),
        Decision = decision(_Status, EnrichedRequest, _Assumptions, _Issues),
        % Stages 6-7: Automated Planning -> Plan Selection
        define_goal(EnrichedRequest, Goal),
        Goal = goal(GoalFacts),
        generate_plans(EnrichedRequest, Goal, CandidatePlans),
        select_best_plan(CandidatePlans, BestPlan, OtherPlans),
        % Stage 8: Explanation (guard against BestPlan == none)
        (   BestPlan == none ->
            Explanation = explanation(
                'No feasible venue plan satisfied all hard constraints (access, capacity, equipment, and availability).',
                [],
                ['Risk is based on crowding: Low (<=85%), Medium (85-95%), High (>95%).'],
                [
                    'The venue must have enough seats for everyone',
                    'The venue must be available on the requested day and time',
                    'The user role must have permission to use the venue',
                    'The venue must have the required equipment'
                ]
            ),
            RecoveryJson = _{outcome: no_plan_left, log: []}
        ;   explain_selection(Decision, BestPlan, OtherPlans, Explanation),
            AllRanked = [BestPlan | OtherPlans],
            execute_with_recovery(AllRanked, FaultTerms, RecLog, RecOutcome),
            recovery_to_json(RecLog, RecOutcome, RecoveryJson)
        )
    ),

    request_to_json(Request, RequestJson),
    kb_match_to_json(KBMatch, KBMatchJson),
    decision_to_json(Decision, DecisionJson),
    plan_to_json(BestPlan, BestPlanJson),
    maplist(plan_to_json, OtherPlans, OtherPlansJson),
    explanation_to_json(Explanation, ExplanationJson),

    JsonResponse = _{
        input: RawText,
        tokens: Tokens,
        intent: Intent,
        request: RequestJson,
        kb_match: KBMatchJson,
        decision: DecisionJson,
        goal: GoalFacts,
        best_plan: BestPlanJson,
        other_plans: OtherPlansJson,
        explanation: ExplanationJson,
        recovery: RecoveryJson
    }.

% -----------------------------------------------------------------------------
% JSON Serialization Helpers
% -----------------------------------------------------------------------------
request_to_json(request(Intent, VenueId, EventName, Headcount, Role, Equipment, time(Day, Slot)),
                _{
                    intent: Intent,
                    venue_id: VenueId,
                    event_name: EventName,
                    headcount: Headcount,
                    role: Role,
                    equipment: Equipment,
                    day: Day,
                    slot: Slot
                }).

kb_match_to_json(kb_match(Type, Msg), _{type: Type, message: Msg}) :- !.
kb_match_to_json(kb_match(candidate_venues, Venues),
                 _{type: candidate_venues, venues: Venues}) :- !.
kb_match_to_json(kb_match(venue_checked, VenueId, Checks),
                 _{type: venue_checked, venue_id: VenueId, checks: CheckObjs}) :- !,
    maplist(check_to_json, Checks, CheckObjs).

check_to_json(access_ok,                _{check: access, status: ok, detail: 'Allowed'}) :- !.
check_to_json(access_denied(R, L),      _{check: access, status: failed, detail: Detail}) :- !,
    format(atom(Detail), 'Role ~w cannot book ~w venue', [R, L]).
check_to_json(capacity_ok,              _{check: capacity, status: ok, detail: 'Sufficient'}) :- !.
check_to_json(over_capacity(H, M),      _{check: capacity, status: failed, detail: Detail}) :- !,
    format(atom(Detail), 'Requested ~w exceeds max ~w', [H, M]).
check_to_json(equipment_ok,             _{check: equipment, status: ok, detail: 'All available'}) :- !.
check_to_json(missing_equipment(Miss),  _{check: equipment, status: failed, detail: Detail}) :- !,
    atomic_list_concat(Miss, ', ', MissStr),
    format(atom(Detail), 'Missing: ~w', [MissStr]).

decision_to_json(decision(Status, _Req, Assumptions, Issues),
                 _{status: Status, assumptions: Assumptions, issues: Issues}).

plan_to_json(none, null) :- !.
plan_to_json(plan(VenueId, Steps, metrics(Cost, SetupMin, Complexity, Risk, OccPct, Day, Slot),
                  score(TimeShift, NotReq, RiskLvl, Spare, Setup, SCost), Violations),
             _{
                 venue_id: VenueId,
                 venue_name: VenueName,
                 location: Location,
                 access_level: AccessLevel,
                 max_capacity: MaxCap,
                 navee: NaveeDict,
                 steps: Steps,
                 metrics: _{
                     cost: Cost,
                     setup_minutes: SetupMin,
                     complexity: Complexity,
                     risk: Risk,
                     occupancy_pct: OccPct,
                     day: Day,
                     slot: Slot
                 },
                 score: _{
                     time_shift: TimeShift,
                     not_requested_venue: NotReq,
                     risk_level: RiskLvl,
                     spare_seats: Spare,
                     setup_minutes: Setup,
                     cost: SCost
                 },
                 violations: ViolStrs
             }) :-
    (   venue(VenueId, VenueName, _, Location, AccessLevel, MaxCap, _) -> true
    ;   VenueName = VenueId, Location = 'MSU Campus', AccessLevel = student, MaxCap = 0
    ),
    navee_coords_dict(VenueId, NaveeDict),
    maplist(term_to_atom, Violations, ViolStrs).

term_to_atom(Term, Atom) :-
    (   atom(Term) -> Atom = Term
    ;   format(atom(Atom), '~w', [Term])
    ).

explanation_to_json(explanation(Summary, Comparisons, Assumptions, Constraints),
                    _{
                        summary: Summary,
                        comparisons: Comparisons,
                        assumptions: Assumptions,
                        constraints: Constraints
                    }).

recovery_to_json(Log, Outcome, _{outcome: OutcomeJson, log: LogJson}) :-
    maplist(recovery_entry_to_json, Log, LogJson),
    recovery_outcome_to_json(Outcome, OutcomeJson).

recovery_entry_to_json(failed(plan(V, _, _, _, _), Action, Reason),
                       _{status: failed, venue_id: V, action: Action, reason: Reason}).
recovery_entry_to_json(succeeded(plan(V, _, _, _, _)),
                       _{status: succeeded, venue_id: V}).

recovery_outcome_to_json(no_plan_left, _{type: no_plan_left, venue_id: null, violations: []}).
recovery_outcome_to_json(booked(plan(V, _, _, _, _)), _{type: booked, venue_id: V, violations: []}).
recovery_outcome_to_json(needs_user_approval(plan(V, _, _, _, Viol)),
                         _{type: needs_user_approval, venue_id: V, violations: ViolStrs}) :-
    maplist(term_to_atom, Viol, ViolStrs).

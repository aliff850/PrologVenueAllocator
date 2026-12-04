% =============================================================================
% File: src/planner.pl
% Module: Automated Planning, Plan Selection, Failure Recovery
% Pipeline Stages: 6 (Automated Planning) -> 7 (Plan Selection)
%
% Sections: C1 Goal, C2 Actions, C3 Generation, C4 Comparison, Part E Recovery
%
% Model: STRIPS-style (states are sets of facts; actions have preconditions and
% effects) solved with breadth-first FORWARD SEARCH from the initial state.
%
% Shared Term Format:
%   plan(VenueId, Steps, Metrics, Score, Violations)
%     Metrics = metrics(Cost, SetupMinutes, Complexity, Risk, OccupancyPct, Day, Slot)
%     Score   = score(TimeShift, NotRequestedVenue, RiskLevel, SpareSeats,
%                     SetupMinutes, Cost)          (LOWER is better)
%     Violations = list of ways the plan differs from what the user asked for
%
% Assumption: every booking request states headcount, day and time slot.
% =============================================================================

% =============================================================================
% TASK C1: GOAL DEFINITION
% =============================================================================
% Initial state: the request is validated; nothing is checked or reserved.
initial_state([request_validated]).

% Goal state: constraints met, venue reserved, equipment assigned, layout
% arranged and booking confirmed. define_goal(+Request, -goal(Facts))
define_goal(request(cancel_booking, _, _, _, _, _, _), goal([])) :- !.
define_goal(_Request, goal([access_granted, slot_free, venue_suitable,
                            venue_reserved, equipment_assigned,
                            layout_arranged, booking_confirmed])).

% Success criteria: what must be true for a plan to count as successful
success_criterion(access_granted,     'User role is allowed to use the venue').
success_criterion(slot_free,          'Venue is free on the day and time slot').
success_criterion(venue_suitable,     'Capacity and requested equipment are sufficient').
success_criterion(venue_reserved,     'Venue is reserved').
success_criterion(equipment_assigned, 'Equipment is assigned').
success_criterion(layout_arranged,    'Room layout is arranged').
success_criterion(booking_confirmed,  'Booking is confirmed').

% =============================================================================
% TASK C2: ACTION MODELLING (7 actions with preconditions and effects)
% =============================================================================
% action(Name, Preconditions, AddEffects, Cost, SetupMinutes)
% No action removes a fact, so there are no delete effects.
% -----------------------------------------------------------------------------
action(check_access,       [request_validated],               [access_granted],    0, 1).
action(check_availability, [request_validated],               [slot_free],         0, 2).
action(verify_suitability, [request_validated],               [venue_suitable],    0, 2).
action(reserve_venue,      [access_granted, slot_free, venue_suitable],
                                                              [venue_reserved],    1, 5).
action(assign_equipment,   [venue_reserved],                  [equipment_assigned],   1, 10).
action(arrange_layout,     [venue_reserved],                  [layout_arranged],      1, 0).
action(confirm_booking,    [venue_reserved, equipment_assigned, layout_arranged],
                                                              [booking_confirmed], 0, 2).

% Real-world conditions an action needs, checked against kb.pl.
% Option = option(VenueId, Day, Slot)
holds_in_world(check_access, Request, option(V, _, _)) :- !,
    Request = request(_, _, _, _, Role, _, _),
    venue(V, _, _, _, Level, _, _),
    access_allowed(Role, Level).
holds_in_world(check_availability, _, option(V, Day, Slot)) :- !,
    available(V, Day, Slot).
holds_in_world(verify_suitability, Request, option(V, _, _)) :- !,
    Request = request(_, _, _, Headcount, _, Equipment, _),
    venue(V, _, _, _, _, Capacity, Installed),
    Headcount =< Capacity,
    subset(Equipment, Installed).
holds_in_world(_, _, _).

% =============================================================================
% TASK C3: PLAN GENERATION (Plan A primary, B alternative, C backup)
% =============================================================================
% Breadth-first forward search, so the shortest action sequence is found.
forward_search(Request, Option, goal(GoalFacts), Steps) :-
    initial_state(S0),
    sort(S0, Start),
    bfs([Start-[]], [Start], Request, Option, GoalFacts, Reversed),
    reverse(Reversed, Steps).

bfs([State-Path | _], _, _, _, Goal, Path) :-
    satisfies(State, Goal), !.
bfs([State-Path | Queue], Visited, Request, Option, Goal, Result) :-
    findall(Next-[Name | Path],
            ( action(Name, Pre, Add, _, _),
              satisfies(State, Pre),
              \+ satisfies(State, Add),
              holds_in_world(Name, Request, Option),
              append(Add, State, Raw),
              sort(Raw, Next),
              \+ memberchk(Next, Visited)
            ),
            Found),
    sort(1, @<, Found, Unique),          % one path per new state
    pairs_keys(Unique, NewStates),
    append(Queue, Unique, Queue1),
    append(Visited, NewStates, Visited1),
    bfs(Queue1, Visited1, Request, Option, Goal, Result).

satisfies(State, Facts) :-
    forall(member(F, Facts), memberchk(F, State)).

% First every venue at the requested time. If that gives fewer than 3 plans,
% add other times (one per venue not already used, then any other time).
% Access, capacity and equipment are never relaxed.
% -----------------------------------------------------------------------------
generate_plans(Request, Goal, Plans) :-
    Goal = goal([_ | _]),
    Request = request(_, _, _, Headcount, _, _, time(Day, Slot)),
    Headcount > 0, Day \== unspecified, Slot \== unspecified, !,
    findall(P, candidate(Request, Goal, Day, Slot, P), Exact0),
    rank(Exact0, Exact),
    length(Exact, N),
    (   N >= 3
    ->  Plans = Exact
    ;   findall(P, alternative_time(Request, Goal, Day, Slot, P), Alt0),
        rank(Alt0, Alt),
        prefer_new_venues(Alt, Exact, Ordered),
        Needed is 3 - N,
        take(Needed, Ordered, Extra),
        append(Exact, Extra, Plans)
    ).
generate_plans(_, _, []).

alternative_time(Request, Goal, Day, Slot, Plan) :-
    candidate(Request, Goal, D, S, Plan),
    D-S \== Day-Slot.

candidate(Request, Goal, Day, Slot, plan(V, Steps, Metrics, Score, Violations)) :-
    venue(V, _, _, _, _, Capacity, _),
    option_time(V, Day, Slot),
    forward_search(Request, option(V, Day, Slot), Goal, Steps),
    Request = request(_, Wanted, _, Headcount, _, _, time(ReqDay, ReqSlot)),
    venue_profile(V, Hire, Layout, Complexity),
    totals(Steps, ActionCost, ActionMinutes),
    Cost is Hire + ActionCost,
    Setup is Layout + ActionMinutes,
    Pct is round(Headcount * 100 / Capacity),
    risk_level(Pct, Risk, RiskNo),
    Spare is Capacity - Headcount,
    time_shift(ReqDay-ReqSlot, Day-Slot, Shift),
    (   (Wanted == unspecified ; Wanted == V) -> Other = 0 ; Other = 1 ),
    Metrics = metrics(Cost, Setup, Complexity, Risk, Pct, Day, Slot),
    Score = score(Shift, Other, RiskNo, Spare, Setup, Cost),
    violations(Request, V, Day, Slot, Violations).

% Enumerate the times to try: the given one if bound, else any free slot
option_time(_, Day, Slot) :- ground(Day-Slot), !.
option_time(V, Day, Slot) :- available(V, Day, Slot).

totals(Steps, Cost, Minutes) :-
    findall(C-M, (member(A, Steps), action(A, _, _, C, M)), Pairs),
    pairs_keys_values(Pairs, Cs, Ms),
    sum_list(Cs, Cost),
    sum_list(Ms, Minutes).

day_number(monday, 1).    day_number(tuesday, 2).   day_number(wednesday, 3).
day_number(thursday, 4).  day_number(friday, 5).    day_number(saturday, 6).
day_number(sunday, 7).
slot_number(morning, 0).  slot_number(afternoon, 1). slot_number(evening, 2).

% How far a time is from the requested one (0 = exactly as requested)
time_shift(D1-S1, D2-S2, Shift) :-
    day_number(D1, A), day_number(D2, B),
    slot_number(S1, X), slot_number(S2, Y),
    Shift is abs(A - B) * 3 + abs(X - Y).

violations(Request, V, Day, Slot, Violations) :-
    Request = request(_, Wanted, _, _, _, _, time(ReqDay, ReqSlot)),
    (   Day-Slot == ReqDay-ReqSlot -> T = []
    ;   T = [time_changed(ReqDay-ReqSlot, Day-Slot)] ),
    (   (Wanted == unspecified ; Wanted == V) -> W = []
    ;   rejection_reasons(Request, Wanted, Reasons),
        (   Reasons == [] -> W = [backup_for_requested_venue(Wanted)]
        ;   W = [requested_venue_unusable(Wanted, Reasons)] ) ),
    append(W, T, Violations).

% Why a venue cannot be used as requested (also useful for the explainer)
rejection_reasons(Request, V, Reasons) :-
    Request = request(_, _, _, _, _, _, time(Day, Slot)),
    findall(R,
            ( member(Check-R, [check_access-access_denied,
                               check_availability-not_available,
                               verify_suitability-capacity_or_equipment]),
              \+ holds_in_world(Check, Request, option(V, Day, Slot)) ),
            Reasons).

% =============================================================================
% TASK C4: PLAN COMPARISON AND SELECTION
% =============================================================================
% Planning assumptions (our own values, not real MSU data)
% venue_profile(VenueId, HireCostUnits, LayoutMinutes, Complexity)
venue_profile(chancellor_hall,   5, 60, high).
venue_profile(lecture_theatre_1, 2, 20, medium).
venue_profile(computer_lab_a,    3, 25, medium).
venue_profile(senate_boardroom,  3, 15, low).
venue_profile(seminar_room_2,    1, 15, low).

% Risk of the venue being too crowded, from percentage of seats used
risk_level(Pct, high,   3) :- Pct > 95, !.
risk_level(Pct, medium, 2) :- Pct > 85, !.
risk_level(_,   low,    1).

% Order: requested time, requested venue, lowest risk, best capacity fit
% (fewest empty seats), shortest setup, lowest cost.
% -----------------------------------------------------------------------------
rank(Plans, Ranked) :-
    predsort(compare_plans, Plans, Ranked).

compare_plans(Order, P1, P2) :-
    P1 = plan(_, _, _, S1, _), P2 = plan(_, _, _, S2, _),
    compare(O, S1-P1, S2-P2),
    Order = O.

% Put venues not offered yet ahead of repeats
prefer_new_venues(Alternatives, Exact, Ordered) :-
    findall(V, member(plan(V, _, _, _, _), Exact), Used),
    first_per_venue(Alternatives, Used, Fresh),
    subtract(Alternatives, Fresh, Rest),
    append(Fresh, Rest, Ordered).

first_per_venue([], _, []).
first_per_venue([P | Ps], Used, Out) :-
    P = plan(V, _, _, _, _),
    (   memberchk(V, Used) -> first_per_venue(Ps, Used, Out)
    ;   Out = [P | More], first_per_venue(Ps, [V | Used], More) ).

take(N, List, Front) :-
    length(List, Len),
    K is min(N, Len),
    length(Front, K),
    append(Front, _, List).

% select_best_plan(+Ranked, -PlanA, -Backups): Backups holds Plan B and Plan C
select_best_plan([], none, []).
select_best_plan([Best | Rest], Best, Backups) :-
    take(2, Rest, Backups).

% =============================================================================
% PART E: FAILURE AND RECOVERY
% =============================================================================
% fault(VenueId, Day, Slot, FailingAction, Reason) simulates a problem that only
% appears while a plan is being carried out. Use _ for "any day / any slot".
% -----------------------------------------------------------------------------

% execute_with_recovery(+Plans, +Faults, -Log, -Outcome)
execute_with_recovery([], _, [], no_plan_left).
execute_with_recovery([Plan | Rest], Faults, [Entry | Log], Outcome) :-
    (   first_failure(Plan, Faults, Action, Reason)
    ->  Entry = failed(Plan, Action, Reason),
        execute_with_recovery(Rest, Faults, Log, Outcome)
    ;   Entry = succeeded(Plan),
        Log = [],
        Plan = plan(_, _, _, _, Violations),
        (   Violations == [] -> Outcome = booked(Plan)
        ;   Outcome = needs_user_approval(Plan) )
    ).

first_failure(plan(V, Steps, metrics(_, _, _, _, _, Day, Slot), _, _), Faults,
              Action, Reason) :-
    member(Action, Steps),
    member(Fault, Faults),
    copy_term(Fault, fault(V, Day, Slot, Action, Reason)), !.

% =============================================================================
% DEMONSTRATION OUTPUT (for testing and screenshots)
% =============================================================================
plans_for(Text, Request, Plans) :-
    process_text(Text, Tokens),
    detect_intent(Tokens, Intent),
    extract_info(Tokens, Intent, Request),
    define_goal(Request, Goal),
    generate_plans(Request, Goal, All),
    select_best_plan(All, Best, Others),
    (   Best == none -> Plans = [] ; Plans = [Best | Others] ).

show_plans(Text) :-
    plans_for(Text, Request, Plans),
    format('~nINPUT: ~w~nEXTRACTED: ~q~n', [Text, Request]),
    (   Plans == []
    ->  writeln('NO FEASIBLE PLAN')
    ;   forall(nth0(I, Plans, P),
               ( nth0(I, ['A', 'B', 'C'], L), print_plan(L, P) ))
    ).

print_plan(Label, plan(V, Steps, metrics(C, M, X, R, Pct, D, S), _, Viol)) :-
    venue(V, Name, _, _, _, _, _),
    atomic_list_concat(Steps, ' > ', Path),
    format('Plan ~w: ~w (~w ~w)~n', [Label, Name, D, S]),
    format('  cost=~w units, setup=~w min, complexity=~w, risk=~w, seats used=~w%~n',
           [C, M, X, R, Pct]),
    format('  steps: ~w~n', [Path]),
    (   Viol == [] -> true ; format('  differs from request: ~q~n', [Viol]) ).

show_recovery(Text, Faults) :-
    show_plans(Text),
    plans_for(Text, _, Plans),
    execute_with_recovery(Plans, Faults, Log, Outcome),
    writeln('--- EXECUTION ---'),
    forall(member(E, Log), print_entry(E)),
    print_outcome(Outcome).

print_entry(failed(plan(V, _, _, _, _), Action, Reason)) :-
    format('FAILED  ~w at step ~w: ~w~n', [V, Action, Reason]).
print_entry(succeeded(plan(V, _, _, _, _))) :-
    format('SUCCESS ~w~n', [V]).

print_outcome(booked(plan(V, _, _, _, _))) :-
    format('OUTCOME: booking confirmed for ~w~n', [V]).
print_outcome(needs_user_approval(plan(V, _, _, _, Viol))) :-
    format('OUTCOME: ~w is possible but needs user approval: ~q~n', [V, Viol]).
print_outcome(no_plan_left) :-
    writeln('OUTCOME: all plans failed, ask the user to change the request').

% C1 output
show_goal(Text) :-
    plans_for(Text, Request, _),
    initial_state(Initial),
    define_goal(Request, goal(Goal)),
    format('Initial state: ~w~nGoal state: ~w~nSuccess criteria:~n', [Initial, Goal]),
    forall(member(F, Goal),
           ( success_criterion(F, Meaning), format('  ~w: ~w~n', [F, Meaning]) )).

% C2 output
show_actions :-
    forall(action(Name, Pre, Effects, Cost, Minutes),
           format('~w~n  preconditions: ~w~n  effects: ~w~n  cost=~w, minutes=~w~n',
                  [Name, Pre, Effects, Cost, Minutes])).

% C4 output
show_comparison(Text) :-
    plans_for(Text, _, Plans),
    Plans = [plan(Best, _, _, _, _) | _],
    findall(V, member(plan(V, _, _, _, _), Plans), Venues),
    row(['Aspect' | Venues]),
    forall(member(Aspect-N, ['Cost'-1, 'Time (min)'-2, 'Complexity'-3,
                             'Risk'-4, 'Seats used %'-5]),
           ( findall(X, (member(plan(_, _, M, _, _), Plans), arg(N, M, X)), Xs),
             row([Aspect | Xs]) )),
    format('Selected: Plan A (~w)~n', [Best]).

% Columns are Plan A, Plan B, Plan C from left to right
row(Cells) :-
    forall(member(C, Cells), (atom_length(C, L), Pad is max(1, 20 - L),
                              format('~w~t~*c', [C, Pad, 32]))),
    nl.

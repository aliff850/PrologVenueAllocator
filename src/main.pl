% =============================================================================
% File: src/main.pl
% Module: Main Entry Point (8-Stage Pipeline Orchestrator)
%
% Pipeline Flow:
%   Text Input -> NLP Processing -> Intent Detection -> Information Extraction
%   -> Decision Making -> Automated Planning -> Plan Selection -> Explanation
% =============================================================================

:- consult('kb.pl').
:- consult('nlp.pl').
:- consult('decision.pl').
:- consult('planner.pl').
:- consult('explainer.pl').
:- consult('server.pl').

% run_pipeline(+RawText, -Result)
% Executes the full 8-stage pipeline for CLI or API calls.
run_pipeline(RawText, result(Request, KBMatch, Decision, BestPlan, OtherPlans, Explanation)) :-
    % Stages 2-4: NLP Processing -> Intent Detection -> Information Extraction
    process_text(RawText, Tokens),
    detect_intent(Tokens, Intent),
    extract_info(Tokens, Intent, Request),
    match_request_kb(Request, KBMatch),
    % Short-circuit non-actionable messages (greeting, spam/invalid, out-of-domain)
    (   member(Intent, [greeting, invalid_input, out_of_domain]) ->
        KBMatch = kb_match(Intent, Msg),
        Decision = decision(Intent, Request, [], [Msg]),
        BestPlan = none,
        OtherPlans = [],
        Explanation = explanation(Msg, [], [], [])
    ;   % Stage 5: Decision Making
        evaluate_request(Request, Decision),
        % Stages 6-7: Automated Planning -> Plan Selection
        Decision = decision(_Status, EnrichedRequest, _Assumptions, _Issues),
        define_goal(EnrichedRequest, Goal),
        generate_plans(EnrichedRequest, Goal, CandidatePlans),
        select_best_plan(CandidatePlans, BestPlan, OtherPlans),
        % Stage 8: Explanation
        explain_selection(Decision, BestPlan, OtherPlans, Explanation)
    ).

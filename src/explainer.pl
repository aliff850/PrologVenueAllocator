% =============================================================================
% File: src/explainer.pl
% Module: Explainable Planning
% Stage: 8 (Explanation)
%
% Responsibilities:
%   - Explain why the selected plan was chosen
%   - Show why the other plans were not selected
%   - List the assumptions made by the system
%   - Show which conditions and preferences were considered
%
% Shared Term Format:
%   explanation(Summary, Comparisons, Assumptions, Constraints)
% =============================================================================

% Explain the selected plan and compare it with other plans.
 
explain_selection(decision(_Status, _Request, NLP_Assumptions, _Issues), none, _OtherPlans,
                  explanation(Summary, [], AllAssumptions, Constraints)) :- !,
    Summary = 'No feasible venue plan satisfied all hard constraints (access, capacity, equipment, and availability).',
    Planning_Assumptions = [
        'Cost units and setup minutes are estimated system values, not official MSU data.',
        'Risk is based on crowding: Low (<=85%), Medium (85-95%), High (>95%).'
    ],
    append(NLP_Assumptions, Planning_Assumptions, AllAssumptions),
    Constraints = [
        'The venue must have enough seats for everyone',
        'The venue must be available on the requested day and time',
        'The user role must have permission to use the venue',
        'The venue must have the required equipment'
    ].

explain_selection(decision(_Status, _Request, NLP_Assumptions, _Issues), BestPlan, OtherPlans,
            explanation(Summary, Comparisons, AllAssumptions, Constraints)) :-

            % Get the venue name from the winning plan
            BestPlan = plan(BestVenueId, _, _, _, _),
            format(atom(Summary),
                'Plan ~w was selected because it provides the best balance of low risk and a reasonable setup time.',
                [BestVenueId]),

            % Check why the other plans were not selected
            generate_comparisons(OtherPlans, Comparisons),

            % Combine NLP assumptions with Planning assumptions
            Planning_Assumptions = [
                'Cost units and setup minutes are estimated system values, not official MSU data.',
                'Risk is based on crowding: Low (<=85%), Medium (85-95%), High (>95%).'
            ],

            append(NLP_Assumptions, Planning_Assumptions, AllAssumptions),

            % List the hard rules the venue must meet
            Constraints = [
                'The venue must have enough seats for everyone',
                'The venue must be available on the requested day and time',
                'The venue must have permission to use the venue',
                'The venue must have the required equipment'
            ].

% Give a reason for each plan that was not selected.

generate_comparisons([], []).
generate_comparisons([plan(VenueId, _, _, _, _) | Rest], [Reason | RestReasons]) :-
    % Explain why the plan was not chosen
    format(atom(Reason), 'Plan ~w was not selected because it may have crowding issues or take too long to prepare.',
        [VenueId]),
    generate_comparisons(Rest, RestReasons).

% Explain what happens if the selected plan fails.
% Part E: Failure Scenario Explanation

explain_failure(PlanAFailed, PlanBSelected, Explanation) :-

    format(atom(Explanation),
        'Plan A (~w) could not be used, so the system selected Plan B (~w) as another option based on its risk and cost.',
        [PlanAFailed, PlanBSelected]).
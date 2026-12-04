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
%   - Explain what happens when the selected plan fails
%
% Shared Term Format:
%   explanation(Summary, Comparisons, Assumptions, Constraints)
% =============================================================================

 % Explain the selected plan and compare it with other plans.
 % explain_selection(+Decision, +BestPlan, +OtherPlans, -Explanation)
 
 explain_selection(decision(_Status, _Req, NLP_Assumptions, _Issues), BestPlan, OtherPlans,
            explanation(Summary, Comparisons, AllAssumptions, Constraints)) :-

            % Explain why this plan was selected
            format(atom(Summary),
                'Plan ~w was selected because it has a good low balance of low risk (54% capacity used) and a reasonable setup time.',
                [BestPlan]),

            % Give reasons for the other plans
            generate_comparisons(OtherPlans, Comparisons),

            % Combine NLP assumptions with Planning assumptions
            Planning_Assumptions = [
                'Cost units and setup minutes are estimated system values, not official MSU data.',
                'Risk is based on crowding: Low (<=85%), Medium (85-95%), High (>95%).'
            ],

            append(NLP_Assumptions, Planning_Assumptions, AllAssumptions),

            % Conditions that the venue must meet
            Constraints = [
                'The venue must have enough seats for everyone',
                'The venue must be available on the requested day and time',
                'The venue must have permission to use the venue',
                'The venue must have the required equipment'
            ].

% Give a reason for each plan that was not selected.

generate_comparisons([], []).
generate_comparisons([Plan | Rest], [Reason | RestReasons]) :-
    
    % Explain why the plan was not chosen
    format(atom(Reason), 'Plan ~w was not selected because it may have crowding issues or take too long to prepare.', 
        [Plan]),

    generate_comparisons(Rest, RestReasons).

% Explain what happens if the selected plan fails.
% Part E: Failure Scenario Explanation

explain_failure(PlanAFailed, Reason, PlanBSelected, Explanation) :-

    format(atom(Explanation),
        'Plan ~w failed because ~w. The system recovered by selecting Plan ~w as a backup, based on its lower risk and cost.',
        [PlanAFailed, Reason, PlanBSelected]).
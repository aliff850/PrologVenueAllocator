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
 
 explain_selection(decision(_Status, Request, NLP_Assumptions, _Issues), BestPlan, OtherPlans,
            explanation(Summary, Comparisons, AllAssumptions, Constraints)) :-

            % Get the venue name from the winning plan
            BestPlan = plan(BestVenueId, _, _, _, _),
            format(atom(Summary),
                'Plan ~w was selected because it provides the best balance of low risk and a reasonable setup time.',
                [BestVenueId]),

            % Check why the other plans failed
            generate_comparisons(OtherPlans, Request, Comparisons),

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
generate_comparisons([], _, []).
generate_comparisons([Plan | Rest], Request, [Reason | RestReasons]) :-
    Plan = plan(VenueId, _, _, _, _),
    
    ( rejection_reasons(Request, VenueId, Reasons) ->   
        format(atom(Reason), 'Plan ~w was not selected because: ~w.', [VenueId, Reasons])
        ; % If it passed the hard rules, it lost on ranking
        format(atom(Reason), 'Plan ~w was not selected because it had a lower ranking 
        (e.g., crowding issues or longer setup time).', [VenueId])
    ),

    generate_comparisons(Rest, Request, RestReasons).


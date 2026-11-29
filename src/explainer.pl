% =============================================================================
% File: src/explainer.pl
% Module: Explainable Planning
% Pipeline Stage: 8 (Explanation)
% Owner: [Groupmate Name]
%
% Responsibilities:
%   - Explain WHY the selected plan was chosen over other generated plans
%   - Clearly list all assumptions used during NLP / Decision Making
%   - Summarize hard constraints satisfied and soft preferences considered
%   - Produce clear recovery / fallback explanations when a failure scenario occurs
%
% Shared Term Format:
%   explanation(Summary, Comparisons, Assumptions, Constraints)
% =============================================================================

% explain_selection(+Decision, +BestPlan, +OtherPlans, -Explanation)
% TODO: Generate contrastive explanations comparing BestPlan vs OtherPlans
explain_selection(decision(_Status, _Req, Assumptions, _Issues), BestPlan, _OtherPlans,
                  explanation(Summary, [], Assumptions, [])) :-
    format(atom(Summary), 'Placeholder explanation for selected plan: ~w', [BestPlan]).

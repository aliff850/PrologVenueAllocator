% =============================================================================
% File: src/decision.pl
% Module: Decision Making & Failure Prevention Gate
% Pipeline Stage: 5 (Decision Making)
% Owner: [Groupmate Name]
%
% Responsibilities:
%   - Validate extracted request/5 from nlp.pl
%   - Apply explicit default assumptions when non-critical details are missing
%   - Detect failure scenarios early (missing critical info, conflicting constraints,
%     impossible capacity, unavailable slots)
%   - Output: decision(Status, EnrichedRequest, Assumptions, Issues)
%     where Status is ok | needs_clarification | conflict | no_feasible_venue
% =============================================================================

% evaluate_request(+Request, -Decision)
% TODO: Implement constraint validation, default assumptions, and conflict checks
evaluate_request(Request, decision(ok, Request, [], [])).

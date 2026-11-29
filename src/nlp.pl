% =============================================================================
% File: src/nlp.pl
% Module: NLP Processing, Intent Detection & Information Extraction
% Pipeline Stages: 2 (NLP Processing) -> 3 (Intent Detection) -> 4 (Info Extraction)
% Owner: [Groupmate Name]
%
% Responsibilities:
%   - Normalize & tokenize unstructured text input
%   - Detect user intent (e.g., book_venue, check_availability, compare_venues)
%   - Extract structured info via DCGs + keyword/synonym fallback:
%     request(Intent, EventType, Headcount, Constraints, Preferences)
%   - Track unrecognized tokens / ambiguities for critical evaluation & failure handling
% =============================================================================

% process_text(+RawText, -Tokens)
% TODO: Lowercase, strip punctuation, tokenize, and map synonyms via kb.pl
process_text(RawText, [RawText]).

% detect_intent(+Tokens, -Intent)
% TODO: Identify intent (book_venue, check_availability, etc.)
detect_intent(_Tokens, book_venue).

% extract_info(+Tokens, +Intent, -Request)
% TODO: Implement DCG rules and fallback extractors for headcount, time, equipment, preferences
extract_info(_Tokens, Intent, request(Intent, unknown_event, 0, [], [])).

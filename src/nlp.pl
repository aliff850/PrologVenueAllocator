% =============================================================================
% File: src/nlp.pl
% Module: NLP Processing, Intent Detection, Information Extraction & KB Matching
% Pipeline Stages: 2 (NLP Processing) -> 3 (Intent Detection) -> 4 (Info Extraction)
%
% Handles unstructured text input without predefined sentences, plus graceful
% classification of greetings, spam/punctuation-only input, and out-of-domain text.
% =============================================================================

% -----------------------------------------------------------------------------
% Stage 2: NLP Processing (Sanitize, Lowercase & Tokenize)
% process_text(+RawText, -Tokens)
% -----------------------------------------------------------------------------

process_text(RawText, Tokens) :-
    (   string(RawText) -> Str = RawText
    ;   atom(RawText)   -> atom_string(RawText, Str)
    ;   Str = ""
    ),
    string_lower(Str, Lower),
    string_codes(Lower, Codes),
    sanitize_codes(Codes, CleanCodes),
    string_codes(CleanStr, CleanCodes),
    split_string(CleanStr, " ", " ", StrTokens),
    exclude(=(""), StrTokens, NonEmpty),
    maplist(atom_string, Tokens, NonEmpty).

% Keep only ASCII letters (a-z) and digits (0-9); convert all else to space (32)
sanitize_codes([], []).
sanitize_codes([C | Rest], [Out | CleanRest]) :-
    (   ( (C >= 0'a, C =< 0'z) ; (C >= 0'0, C =< 0'9) ) ->
        Out = C
    ;   Out = 32
    ),
    sanitize_codes(Rest, CleanRest).

% -----------------------------------------------------------------------------
% Stage 3: Intent Detection
% detect_intent(+Tokens, -Intent)
% Priority:
%   1. Empty token list (spam/punctuation-only/empty) -> invalid_input
%   2. Domain intent keywords (book/check/find/cancel) -> domain intent
%   3. Venue or capacity cues without explicit verb -> book_venue
%   4. Pure greeting phrases -> greeting
%   5. Everything else (gibberish / unrelated) -> out_of_domain
% -----------------------------------------------------------------------------

detect_intent([], invalid_input) :- !.
detect_intent(Tokens, Intent) :-
    find_domain_intent(Tokens, Intent), !.
detect_intent(Tokens, book_venue) :-
    (   extract_venue(Tokens, Venue), Venue \= unspecified
    ;   extract_capacity(Tokens, Cap), Cap > 0
    ), !.
detect_intent(Tokens, greeting) :-
    is_greeting(Tokens), !.
detect_intent(_Tokens, out_of_domain).

find_domain_intent(Tokens, Intent) :-
    member(Word, Tokens),
    intent_keyword(Word, Intent), !.

is_greeting(Tokens) :-
    greeting_phrase(Phrase),
    sublist(Phrase, Tokens), !.

% -----------------------------------------------------------------------------
% Stage 4: Information Extraction
% extract_info(+Tokens, +Intent, -Request)
%
% Output term:
%   request(Intent, VenueId, EventName, Headcount, Role, Equipment, time(Day, Slot))
% -----------------------------------------------------------------------------

% Short-circuit non-actionable intents so greetings/spam never trigger false slots
extract_info(_Tokens, Intent,
             request(Intent, unspecified, unspecified, 0, unspecified, [], time(unspecified, unspecified))) :-
    member(Intent, [invalid_input, greeting, out_of_domain]), !.

extract_info(Tokens, Intent,
             request(Intent, VenueId, EventName, Headcount, Role, Equipment, time(Day, Slot))) :-
    extract_venue(Tokens, VenueId),
    extract_capacity(Tokens, Headcount),
    extract_event(Tokens, EventName),
    extract_role(Tokens, Role),
    extract_equipment(Tokens, Equipment),
    extract_time(Tokens, Day, Slot).

% --- Venue Extraction (dynamic match against kb.pl venue aliases) ---
extract_venue(Tokens, VenueId) :-
    venue(VenueId, _Name, Aliases, _Loc, _Access, _Cap, _Equip),
    member(AliasTokens, Aliases),
    sublist(AliasTokens, Tokens), !.
extract_venue(_Tokens, unspecified).

% --- Capacity / Headcount Extraction (DCG-based, any integer) ---
extract_capacity(Tokens, Headcount) :-
    phrase(capacity_in_tokens(Headcount), Tokens), !.
extract_capacity(_Tokens, 0).

capacity_in_tokens(N) -->
    any_tokens,
    capacity_pattern(N),
    any_tokens.

capacity_pattern(N) --> [capacity, is, NumAtom], { atom_to_pos_int(NumAtom, N) }.
capacity_pattern(N) --> [capacity, of, NumAtom], { atom_to_pos_int(NumAtom, N) }.
capacity_pattern(N) --> [capacity, NumAtom],     { atom_to_pos_int(NumAtom, N) }.
capacity_pattern(N) --> [NumAtom, Unit],         { atom_to_pos_int(NumAtom, N), headcount_unit(Unit) }.
capacity_pattern(N) --> [for, NumAtom],          { atom_to_pos_int(NumAtom, N) }.

any_tokens --> [].
any_tokens --> [_], any_tokens.

atom_to_pos_int(Atom, Int) :-
    catch(atom_number(Atom, Int), _, fail),
    integer(Int),
    Int > 0.

% --- Open-Ended Event Name Extraction (captures phrase after "for ...") ---
extract_event(Tokens, EventName) :-
    append(_, [for | AfterFor], Tokens),
    take_event_words(AfterFor, EventWords),
    EventWords \= [],
    atomic_list_concat(EventWords, ' ', EventName), !.
extract_event(_Tokens, unspecified).

take_event_words([], []).
take_event_words([W | _], []) :-
    event_stop_word(W), !.
take_event_words([W | Rest], [W | More]) :-
    take_event_words(Rest, More).

event_stop_word(capacity).
event_stop_word(with).
event_stop_word(on).
event_stop_word(at).
event_stop_word(in).
event_stop_word(which).
event_stop_word(that).
event_stop_word(W) :- atom_to_pos_int(W, _).
event_stop_word(W) :- day_keyword(W, _).
event_stop_word(W) :- timeslot_keyword(W, _).

% --- User Role Extraction ---
% Avoid misclassifying "80 students" (headcount) as the requester's role
extract_role(Tokens, Role) :-
    phrase(role_in_tokens(Role), Tokens), !.
extract_role(_Tokens, unspecified).

role_in_tokens(Role) -->
    any_tokens,
    role_pattern(Role),
    any_tokens.

role_pattern(Role) --> [as, a, Word],   { role_keyword(Word, Role) }.
role_pattern(Role) --> [i, m, a, Word], { role_keyword(Word, Role) }.
role_pattern(Role) --> [im, a, Word],   { role_keyword(Word, Role) }.
role_pattern(Role) --> [Word],          { role_keyword(Word, Role), Word \= students }.

% --- Equipment Extraction ---
extract_equipment(Tokens, UniqueEquip) :-
    findall(Equip,
            ( equipment_phrase(Phrase, Equip),
              sublist(Phrase, Tokens)
            ),
            RawList),
    sort(RawList, UniqueEquip).

% --- Day & TimeSlot Extraction ---
extract_time(Tokens, Day, Slot) :-
    (   member(D, Tokens), day_keyword(D, Day) -> true ; Day = unspecified ),
    (   member(S, Tokens), timeslot_keyword(S, Slot) -> true ; Slot = unspecified ).

% -----------------------------------------------------------------------------
% KB Matching Helper
% match_request_kb(+Request, -KBMatch)
% Matches the extracted request against MSU venues, access rules & capacities.
% -----------------------------------------------------------------------------

match_request_kb(request(greeting, _, _, _, _, _, _),
                 kb_match(greeting, 'Hello! Please tell me which MSU venue, event, or capacity you need to book.')) :- !.

match_request_kb(request(invalid_input, _, _, _, _, _, _),
                 kb_match(invalid_input, 'No readable request detected. Please enter a venue booking request.')) :- !.

match_request_kb(request(out_of_domain, _, _, _, _, _, _),
                 kb_match(out_of_domain, 'Your message does not appear to be a venue allocation request.')) :- !.

% Case 1: User requested a specific venue
match_request_kb(request(_Intent, VenueId, _Event, Headcount, Role, ReqEquip, _Time),
                 kb_match(venue_checked, VenueId, Checks)) :-
    VenueId \= unspecified,
    venue(VenueId, _Name, _Aliases, _Loc, AccessLevel, MaxCap, VenueEquip), !,
    check_access(Role, AccessLevel, AccessCheck),
    check_capacity(Headcount, MaxCap, CapCheck),
    check_equipment(ReqEquip, VenueEquip, EquipCheck),
    Checks = [AccessCheck, CapCheck, EquipCheck].

% Case 2: No specific venue named -> find all matching MSU venues in KB
match_request_kb(request(_Intent, unspecified, _Event, Headcount, Role, ReqEquip, _Time),
                 kb_match(candidate_venues, MatchingVenues)) :-
    findall(VenueId,
            ( venue(VenueId, _Name, _Aliases, _Loc, AccessLevel, MaxCap, VenueEquip),
              access_allowed(Role, AccessLevel),
              Headcount =< MaxCap,
              subset(ReqEquip, VenueEquip)
            ),
            MatchingVenues).

check_access(Role, AccessLevel, access_ok) :-
    access_allowed(Role, AccessLevel), !.
check_access(Role, AccessLevel, access_denied(Role, AccessLevel)).

check_capacity(Headcount, MaxCap, capacity_ok) :-
    Headcount =< MaxCap, !.
check_capacity(Headcount, MaxCap, over_capacity(Headcount, MaxCap)).

check_equipment(ReqEquip, VenueEquip, equipment_ok) :-
    subset(ReqEquip, VenueEquip), !.
check_equipment(ReqEquip, VenueEquip, missing_equipment(Missing)) :-
    subtract(ReqEquip, VenueEquip, Missing).

% -----------------------------------------------------------------------------
% Utility: contiguous sublist check
% -----------------------------------------------------------------------------
sublist(Sub, List) :-
    append(_, Rest, List),
    append(Sub, _, Rest).

% =============================================================================
% File: src/kb.pl
% Module: Knowledge Base & Domain Vocabulary (MSU Smart Venue Allocation)
% Owner: [Groupmate Name]
%
% Responsibilities:
%   - MSU venue facts: venue(Id, Name, Type, Capacity, EquipmentList, Attributes)
%   - Venue availability: available(VenueId, Day, TimeSlot)
%   - Event defaults: event_default(EventType, DefaultEquipment, DefaultDuration)
%   - Domain vocabulary / synonyms for NLP normalization
% =============================================================================

% TODO: Define MSU venues (e.g., Chancellor Hall, Lecture Theatres, Labs, Seminar Rooms)
% Example format:
% venue(chancellor_hall, 'Chancellor Hall', auditorium, 500, [projector, pa_system, stage, wifi], [wheelchair_accessible]).
venue(placeholder_venue, 'Placeholder Venue', lecture_hall, 100, [projector, wifi], [wheelchair_accessible]).

% TODO: Define available time slots per venue
% Example format:
% available(chancellor_hall, monday, morning).
available(placeholder_venue, monday, morning).

% TODO: Define domain vocabulary & synonym mappings for NLP
% Example format:
% synonym(Word, CanonicalTerm).
synonym(hall, auditorium).
synonym(lab, computer_lab).

% =============================================================================
% File: src/kb.pl
% Module: Knowledge Base & Domain Vocabulary (MSU Smart Venue Allocation)
%
% Responsibilities:
%   - MSU venue facts: venue(Id, Name, Aliases, Location, AccessLevel, MaxCapacity, Equipment)
%   - Access control rules: access_allowed(UserRole, VenueAccessLevel)
%   - Venue availability: available(VenueId, Day, TimeSlot)
%   - Domain vocabulary / lexicon for NLP (intents, greetings, roles, equipment, time)
% =============================================================================

% -----------------------------------------------------------------------------
% 1. MSU Venues
% venue(Id, Name, Aliases, Location, AccessLevel, MaxCapacity, EquipmentList)
% AccessLevel: public | student | lecturer_only | management_only
% -----------------------------------------------------------------------------

venue(chancellor_hall,
      'Chancellor\'s Hall',
      [['chancellor', 'hall'], ['chancellors', 'hall'], ['auditorium']],
      'Science Tower, Level 3',
      public,
      500,
      [projector, pa_system, stage, wifi, wheelchair_accessible]).

venue(lecture_theatre_1,
      'Theatre 1 (Lecture Theatre 1)',
      [['lecture', 'theatre', '1'], ['theatre', '1'], ['lt1']],
      'Management Tower, Level 3',
      student,
      120,
      [projector, whiteboard, microphone, wifi]).

venue(computer_lab_a,
      'General Computer Lab (S06)',
      [['computer', 'lab', 'a'], ['general', 'computer', 'lab'], ['computer', 'lab'], ['lab', 'a']],
      'Science Tower, Level 6',
      student,
      45,
      [pcs, projector, whiteboard, wifi]).

venue(senate_boardroom,
      'Executive Meeting Room (M15)',
      [['senate', 'boardroom'], ['boardroom'], ['executive', 'meeting', 'room'], ['meeting', 'room']],
      'Management Tower, Level 15',
      lecturer_only,
      36,
      [video_conferencing, projector, wifi]).

venue(seminar_room_2,
      'Seminar / Classroom (M08)',
      [['seminar', 'room', '2'], ['seminar', 'classroom'], ['sr2']],
      'Management Tower, Level 8',
      student,
      70,
      [projector, whiteboard, wifi]).

% -----------------------------------------------------------------------------
% 2. Access Control Rules
% access_allowed(+UserRole, +VenueAccessLevel)
% -----------------------------------------------------------------------------

access_allowed(_, public).
access_allowed(unspecified, student).
access_allowed(student, student).
access_allowed(lecturer, student).
access_allowed(staff, student).
access_allowed(management, student).
access_allowed(lecturer, lecturer_only).
access_allowed(staff, lecturer_only).
access_allowed(management, lecturer_only).
access_allowed(management, management_only).

% -----------------------------------------------------------------------------
% 3. Venue Availability
% available(VenueId, Day, TimeSlot)
% -----------------------------------------------------------------------------

available(chancellor_hall, monday, morning).
available(chancellor_hall, monday, afternoon).
available(chancellor_hall, wednesday, morning).
available(chancellor_hall, friday, afternoon).

available(lecture_theatre_1, monday, morning).
available(lecture_theatre_1, tuesday, afternoon).
available(lecture_theatre_1, thursday, morning).

available(computer_lab_a, monday, morning).
available(computer_lab_a, tuesday, morning).
available(computer_lab_a, wednesday, afternoon).

available(senate_boardroom, monday, afternoon).
available(senate_boardroom, thursday, afternoon).

available(seminar_room_2, monday, morning).
available(seminar_room_2, tuesday, afternoon).
available(seminar_room_2, friday, morning).

% -----------------------------------------------------------------------------
% 4. Domain Lexicon (Vocabulary for NLP)
% -----------------------------------------------------------------------------

% Intent keywords (matched left-to-right against user tokens in detect_intent/2)
intent_keyword(book, book_venue).
intent_keyword(booking, book_venue).
intent_keyword(reserve, book_venue).
intent_keyword(reserving, book_venue).
intent_keyword(reservation, book_venue).
intent_keyword(schedule, book_venue).
intent_keyword(host, book_venue).
intent_keyword(hold, book_venue).
intent_keyword(need, book_venue).
intent_keyword(want, book_venue).
intent_keyword(require, book_venue).

intent_keyword(available, check_availability).
intent_keyword(availability, check_availability).
intent_keyword(free, check_availability).
intent_keyword(open, check_availability).
intent_keyword(check, check_availability).

intent_keyword(find, find_venue).
intent_keyword(suggest, find_venue).
intent_keyword(recommend, find_venue).
intent_keyword(looking, find_venue).

intent_keyword(cancel, cancel_booking).
intent_keyword(remove, cancel_booking).

% Greeting phrases (matched only when no domain intent is present)
greeting_phrase(['hello']).
greeting_phrase(['hi']).
greeting_phrase(['hey']).
greeting_phrase(['greetings']).
greeting_phrase(['good', 'morning']).
greeting_phrase(['good', 'afternoon']).
greeting_phrase(['good', 'evening']).
greeting_phrase(['how', 'are', 'you']).

% User role keywords
role_keyword(student, student).
role_keyword(students, student).
role_keyword(club, student).
role_keyword(society, student).
role_keyword(lecturer, lecturer).
role_keyword(lecturers, lecturer).
role_keyword(prof, lecturer).
role_keyword(professor, lecturer).
role_keyword(dr, lecturer).
role_keyword(staff, staff).
role_keyword(dean, management).
role_keyword(management, management).
role_keyword(vip, management).
role_keyword(director, management).

% Equipment phrases -> canonical equipment atom
equipment_phrase(['projector'], projector).
equipment_phrase(['pa', 'system'], pa_system).
equipment_phrase(['sound', 'system'], pa_system).
equipment_phrase(['stage'], stage).
equipment_phrase(['wifi'], wifi).
equipment_phrase(['internet'], wifi).
equipment_phrase(['whiteboard'], whiteboard).
equipment_phrase(['microphone'], microphone).
equipment_phrase(['mic'], microphone).
equipment_phrase(['pcs'], pcs).
equipment_phrase(['computers'], pcs).
equipment_phrase(['workstations'], pcs).
equipment_phrase(['video', 'conferencing'], video_conferencing).
equipment_phrase(['zoom'], video_conferencing).
equipment_phrase(['wheelchair'], wheelchair_accessible).
equipment_phrase(['accessible'], wheelchair_accessible).

% Day and time-slot keywords
day_keyword(monday, monday).
day_keyword(tuesday, tuesday).
day_keyword(wednesday, wednesday).
day_keyword(thursday, thursday).
day_keyword(friday, friday).
day_keyword(saturday, saturday).
day_keyword(sunday, sunday).

timeslot_keyword(morning, morning).
timeslot_keyword(afternoon, afternoon).
timeslot_keyword(evening, evening).
timeslot_keyword(night, evening).

% Headcount unit keywords
headcount_unit(people).
headcount_unit(persons).
headcount_unit(person).
headcount_unit(pax).
headcount_unit(students).
headcount_unit(attendees).
headcount_unit(participants).
headcount_unit(guests).
headcount_unit(seats).


% -----------------------------------------------------------------------------
% 5. Navee Campus Map Coordinates (University Square start -> Venue target)
% navee_origin(FloorId, X, Y, Label)
% venue_navee(VenueId, FloorId, X, Y, Label)
% -----------------------------------------------------------------------------

navee_origin('Floor_02', 225, 75, 'University Square').

venue_navee(chancellor_hall,   'Floor_03', 273.24,  63.19, 'Chancellor\'s Hall').
venue_navee(lecture_theatre_1, 'Floor_03',   9.14, 149.09, 'Theatre 1').
venue_navee(computer_lab_a,    'Floor_06', 288.39, 125.18, 'General Computer Lab').
venue_navee(senate_boardroom,  'Floor_15',  42.10, 145.06, 'Meeting Room (36 pax)').
venue_navee(seminar_room_2,    'Floor_08',  10.11, 148.15, 'Seminar / Classroom').

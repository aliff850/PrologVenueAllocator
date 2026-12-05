% Run from the project root:
%   swipl -q -g run_demo -t halt tests/test_planner.pl
:- consult('../src/main.pl').

t1("Need a room with projector for 65 people for AI seminar on Monday morning").
t2("As a student, I want to book Computer Lab A with computers for 40 people for Python Bootcamp on Monday morning").
t3("I am a lecturer and want to reserve the Senate Boardroom for 20 people for faculty meeting on Thursday afternoon").
t4("As a student, I want to reserve the Senate Boardroom for 20 people for club meeting on Monday afternoon").
t5("Book a room with a projector for 600 people for convocation on Monday morning").

run_demo :-
    t1(Main),
    format('~n===== C1: Goal Definition =====~n'), show_goal(Main),
    format('~n===== C2: Action Modelling =====~n'), show_actions,
    format('~n===== C4: Plan Comparison =====~n'), show_comparison(Main),
    format('~n===== C3: Plan Generation =====~n'),
    forall(member(T, [t1, t2, t3, t4, t5]),
           ( call(T, S), format('~n===== ~w =====', [T]), show_plans(S) )),
    t1(S1),
    format('~n===== F1: Plan A fails =====', []),
    show_recovery(S1, [fault(lecture_theatre_1, monday, morning,
                             check_availability, 'slot taken by another booking')]),
    format('~n===== F2: Plans A and B fail =====', []),
    show_recovery(S1, [fault(lecture_theatre_1, _, _, assign_equipment, 'projector faulty'),
                       fault(chancellor_hall, _, _, assign_equipment, 'projector faulty')]),
    t2(S2),
    format('~n===== F3: only exact-time plan fails =====', []),
    show_recovery(S2, [fault(computer_lab_a, monday, morning,
                             assign_equipment, 'PCs under maintenance')]).

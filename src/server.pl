% =============================================================================
% File: src/server.pl
% Module: SWI-Prolog HTTP Server & JSON API
% Owner: [Groupmate Name]
%
% Responsibilities:
%   - Serve static frontend files from ui/ (HTML / CSS / JS)
%   - Expose POST /api/plan accepting { "text": "..." } and returning JSON
%     with NLP output, decision/assumptions, best plan, alternatives, and explanation
% =============================================================================

:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_json)).
:- use_module(library(http/http_files)).

% TODO: Define HTTP routes for ui/ static files and POST /api/plan
% :- http_handler(root(.), http_reply_from_files('ui', []), [prefix]).
% :- http_handler(root('api/plan'), handle_plan_request, [method(post)]).

% start_server(+Port)
% TODO: Start SWI-Prolog HTTP server on Port (e.g., 8080)
start_server(Port) :-
    http_server(http_dispatch, [port(Port)]),
    format('MSU Smart Venue Allocation server running at http://localhost:~w~n', [Port]).

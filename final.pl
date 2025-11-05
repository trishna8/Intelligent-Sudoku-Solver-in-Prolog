:- use_module(library(clpfd)).

% ---------------- MAIN MENU ----------------
sudoku :-
    write('================================'), nl,
    write('        SUDOKU GAME'), nl,
    write('================================'), nl, nl,
    write('Available commands:'), nl,
    write('  start.              - Start a new game'), nl,
    write('  look.               - Display current grid'), nl,
    write('  fill(R,C,N).        - Fill cell at row R, column C with number N'), nl,
    write('  hint.               - Get a hint'), nl,
    write('  check.              - Check if current grid is valid'), nl,
    write('  solve.              - Solve the puzzle (cheat)'), nl,
    write('  rules.              - Show Sudoku rules'), nl,
    write('  quit.               - Quit the game'), nl, nl,
    write('Note: Rows and columns are numbered 1-9'), nl, nl.

% ---------------- PUZZLE DATA ----------------
difficulty(easy, 40).
difficulty(medium, 30).
difficulty(hard, 25).

puzzle(1, [[8,2,7,1,5,4,3,9,6],
           [9,6,5,3,2,7,1,4,8],
           [3,4,1,6,8,9,7,5,2],
           [5,9,3,4,6,8,2,7,1],
           [4,7,2,5,1,3,6,8,9],
           [6,1,8,9,7,2,4,3,5],
           [7,8,6,2,3,5,9,1,4],
           [1,5,4,7,9,6,8,2,3],
           [2,3,9,8,4,1,5,6,7]]).

puzzle(2, [[2,7,6,3,1,5,9,4,8],
           [8,5,4,9,7,6,3,2,1],
           [9,1,3,8,4,2,7,6,5],
           [5,6,9,1,3,7,2,8,4],
           [1,3,7,6,2,4,5,9,8],
           [4,8,2,5,9,8,1,7,6],
           [7,9,1,4,6,3,8,5,2],
           [6,4,5,7,8,1,4,3,9],
           [3,2,8,2,5,9,6,1,7]]).

% ---------------- GAME STATE ----------------
:- dynamic grid/1.
:- dynamic original/1.

start :-
    retractall(grid(_)),
    retractall(original(_)),
    random(1, 3, PuzzleNum),
    puzzle(PuzzleNum, Solved),
    difficulty(medium, Prefilled),
    create_puzzle(Solved, Prefilled, Puzzle),
    asserta(grid(Puzzle)),
    asserta(original(Solved)),
    write('New game started! (Medium difficulty)'), nl,
    write('Type "look." to see the puzzle.'), nl.

% ---------------- PUZZLE GENERATION ----------------
create_puzzle(Solved, N, Puzzle) :-
    flatten(Solved, Flat),
    create_mask(81, N, Mask),
    apply_mask(Flat, Mask, FlatPuzzle),
    unflatten(FlatPuzzle, Puzzle).

create_mask(Total, N, Mask) :-
    length(Ones, N), maplist(=(1), Ones),
    Total0 is Total - N,
    length(Zeros, Total0), maplist(=(0), Zeros),
    append(Ones, Zeros, Mixed),
    random_permutation(Mixed, Mask).

apply_mask([], [], []).
apply_mask([S|Ss], [1|Ms], [S|Ps]) :- apply_mask(Ss, Ms, Ps).
apply_mask([_|Ss], [0|Ms], [0|Ps]) :- apply_mask(Ss, Ms, Ps).

unflatten([], []).
unflatten(List, [Row|Rows]) :-
    length(Row, 9),
    append(Row, Rest, List),
    unflatten(Rest, Rows).

% ---------------- DISPLAY ----------------
look :- grid(Grid), display_grid(Grid).

display_grid(Grid) :-
    write('    1 2 3   4 5 6   7 8 9'), nl,
    write('  +-------+-------+-------+'), nl,
    display_rows(Grid, 1).

display_rows([], _).
display_rows([Row|Rows], N) :-
    write(N), write(' | '),
    display_row(Row, 1),
    N1 is N + 1,
    (N=:=3;N=:=6;N=:=9 -> write('  +-------+-------+-------+'), nl ; true),
    display_rows(Rows, N1).

display_row([], _) :- write('|'), nl.
display_row([Cell|Cells], Pos) :-
    (Cell=0 -> write('  ') ; write(Cell), write(' ')),
    (Pos=:=3;Pos=:=6 -> write('| ') ; true),
    P1 is Pos+1,
    display_row(Cells, P1).

% ---------------- GAME ACTIONS ----------------
fill(R, C, N) :-
    grid(Grid),
    nth1(R, Grid, Row),
    nth1(C, Row, Cell),
    (Cell = 0 ->
        set_cell(Grid, R, C, N, NewGrid),
        retract(grid(_)),
        asserta(grid(NewGrid)),
        write('Number placed!'), nl
    ; write('This cell is pre-filled.'), nl).

set_cell(Grid, R, C, Value, NewGrid) :-
    nth1(R, Grid, Row),
    replace_in_list(C, Row, Value, NewRow),
    replace_in_list(R, Grid, NewRow, NewGrid).

replace_in_list(1, [_|T], X, [X|T]).
replace_in_list(I, [H|T], X, [H|R]) :-
    I > 1, I1 is I - 1, replace_in_list(I1, T, X, R).

% ---------------- VALIDATION WITH CLPFD ----------------
check :-
    grid(Grid),
    (sudoku_valid(Grid) -> write('Grid is valid.'), nl
    ; write('Grid has error!'), nl).

sudoku_valid(Grid) :-
    append(Grid, Vars),
    Vars ins 1..9,
    maplist(all_distinct_safe, Grid),
    transpose(Grid, Columns),
    maplist(all_distinct_safe, Columns),
    blocks(Grid, Blocks),
    maplist(all_distinct_safe, Blocks),
    label(Vars).

all_distinct_safe(List) :-
    include(\=(0), List, Clean),
    all_distinct(Clean).

blocks([], []).
blocks([A,B,C|Rows], Blocks) :-
    three_blocks(A,B,C,Block1,Block2,Block3),
    blocks(Rows, Rest),
    append([Block1,Block2,Block3], Rest, Blocks).

three_blocks([],[],[],[],[],[]).
three_blocks([A1,A2,A3|AR],[B1,B2,B3|BR],[C1,C2,C3|CR],
             [A1,B1,C1|T1],[A2,B2,C2|T2],[A3,B3,C3|T3]) :-
    three_blocks(AR,BR,CR,T1,T2,T3).

% ---------------- RULES AND QUIT ----------------
rules :-
    write('Sudoku Rules:'), nl,
    write('1. Each row must contain numbers 1-9 without repetition'), nl,
    write('2. Each column must contain numbers 1-9 without repetition'), nl,
    write('3. Each 3x3 subgrid must contain numbers 1-9 without repetition'), nl.

quit :- write('Thanks for playing!'), nl.

% ---------------- AUTO START ----------------
:- sudoku.

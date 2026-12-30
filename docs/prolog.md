# Prolog

Prolog describes relations by clauses, and answers a question by searching for
values that satisfy them. BABYLON's Prolog is written in Lisp's syntax, and can
use the frames, rules and facts of the same knowledge base.

A configuration has Prolog when its `:procs` name one of the three mixins:

| Mixin | Adds |
|---|---|
| `basic-prolog-mixin` | Clauses, clause sets and the predicates of the system |
| `mini-prolog-mixin` | Traces |
| `normal-prolog-mixin` | Menus to list clauses, and explanations of a proof |

The examples on this page are about huts in the mountains:

```lisp
(def-kb-configuration alpine-config
  (:procs normal-prolog-mixin normal-frame-mixin normal-rule-mixin
          lisp-mixin free-text-mixin)
  (:interface normal-interface-mixin))
=> ALPINE-CONFIG
(def-kb-instance alps alpine-config)
=> ALPS
```

---

## Writing Clauses

A term is a list that starts with its predicate, as in `(path oberalp fuorcla)`.
A variable is a symbol that starts with an underscore, and `_` alone is a new
variable at each place. `defclauses` takes a name and the clauses. A fact is a
list of one term. A rule has the conclusion, the arrow `<-`, and the premises:

```lisp
(defclauses routes
  ((path oberalp fuorcla 3))
  ((path fuorcla badus 1))
  ((path oberalp maighels 2))
  ((path maighels badus 3))
  ((way _from _to) <- (path _from _to _))
  ((way _from _to) <- (path _from _via _) (way _via _to)))
=> ROUTES
```

Prolog tries the clauses of a predicate from the first to the last, and the
premises from left to right. `defrelations` does the same as `defclauses`.

A knowledge base has one set of clauses of its own. A second `defclauses`
replaces the first, whatever its name, so put all of them into one form, or
the rest into [clause sets](#clause-sets).

## Asking

`:prolog-prove` looks for one solution, and `:prolog-mult-prove` for all of
them, or for as many as a number after the goal says:

```lisp
(send-kb :prolog-prove '(way oberalp badus))
=> YES
(send-kb :prolog-prove '(way oberalp _where) 'vars)
=> ((_WHERE . FUORCLA))
(send-kb :prolog-mult-prove '(path oberalp _where _hours))
=> (((_WHERE . FUORCLA) (_HOURS . 3)) ((_WHERE . MAIGHELS) (_HOURS . 2)))
(send-kb :prolog-mult-prove '(way oberalp _where) 2)
=> (((_WHERE . FUORCLA)) ((_WHERE . MAIGHELS)))
```

`:prolog-mult-prove` returns a list with one list of bindings for each solution.
It returns `T` when a goal without variables holds, and `NIL` when there is no
solution. To ask for several goals at once, put them into a list:

```lisp
(send-kb :prolog-mult-prove '((path _from badus _hours) (< _hours 2)))
=> (((_FROM . FUORCLA) (_HOURS . 1)))
(send-kb :prolog-mult-prove '(path badus _where _hours))
=> NIL
```

After `:prolog-prove`, `nil` as the goal asks for the next solution of the same
one. The last argument is the format of the answer:

| Format | Answer |
|---|---|
| `vars` | the variables with their values |
| `bound` | the same, without the variables that got no value |
| `form` | the goal, with the values in place of the variables |

```lisp
(send-kb :prolog-prove '(path oberalp _where _hours) 'form)
=> (PATH OBERALP FUORCLA 3)
(send-kb :prolog-prove nil 'form)
=> (PATH OBERALP MAIGHELS 2)
(send-kb :prolog-prove nil 'form)
=> NIL
```

In a session, `?-` prints a solution and waits. `;` asks for the next one, and
`.` or Return alone ends the search:

```lisp
(?- (path oberalp _where _hours))
;; prints:
;; _WHERE = FUORCLA
;; _HOURS = 3{;}
;; _WHERE = MAIGHELS
;; _HOURS = 2{.}
=> DONE
```

## Predicates of the System

Control:

| Predicate | Holds |
|---|---|
| `(true)`, `(fail)` | always, never |
| `(cut)`, `(!)` | always, and gives up the choices made so far for this goal |
| `(and goal …)`, `(or goal …)` | when all goals hold, or one of them |
| `(not goal)` | when *goal* can't be proved |
| `(once goal)` | as *goal*, for its first solution alone |
| `(cond goal then …)` | when *goal* holds, for its first solution, and then the others do |
| `(call goal)`, `(callpred pred arg …)` | when that goal holds, or that predicate for the arguments |
| `(bagof term goal _list)` | with the list of the values of *term* for all solutions of *goal* |
| `(repeat)` | always, any number of times |

Comparing and computing:

| Predicate | Holds when |
|---|---|
| `=`, `/=` | the two terms can be made equal, or can't |
| `==`, `/==` | they are equal as they stand, or aren't |
| `=.=`, `=/=`, `<`, `>`, `>=`, `=<` | the two arithmetic expressions compare that way |
| `(is _x form)` | the value of the Lisp form equals `_x` |
| `(var x)`, `(atom x)`, `(integer x)`, `(atomic x)` | *x* is an unbound variable, a symbol, an integer, a symbol or a number |
| `(lisp form)` | the value of the Lisp form is true |
| `(write x)`, `(format string arg …)` | always, and prints |
| `(read _x)` | with what the user types, one Lisp object |

```lisp
(send-kb :prolog-mult-prove '((path oberalp _via _a) (path _via badus _b) (is _hours (+ _a _b))))
=> (((_VIA . FUORCLA) (_A . 3) (_B . 1) (_HOURS . 4))
    ((_VIA . MAIGHELS) (_A . 2) (_B . 3) (_HOURS . 5)))
(send-kb :prolog-prove '(bagof _where (path oberalp _where _) _list) 'vars)
=> ((_WHERE . _WHERE) (_LIST FUORCLA MAIGHELS))
(send-kb :prolog-mult-prove '((path oberalp _where _) (not (path fuorcla _where _))))
=> (((_WHERE . FUORCLA)) ((_WHERE . MAIGHELS)))
(send-kb :prolog-mult-prove '((path oberalp _where _) (cut)))
=> (((_WHERE . FUORCLA)))
```

A Lisp function can be used as a predicate too. It gets its arguments from the
goal, and its value is the last one:

```lisp
(defun hours-as-minutes (hours)
  "The number of minutes in HOURS."
  (* 60 hours))
=> HOURS-AS-MINUTES
(send-kb :prolog-mult-prove '((path oberalp fuorcla _h) (hours-as-minutes _h _minutes)))
=> (((_H . 3) (_MINUTES . 180)))
```

`read` waits for the user, so ask the question first:

```lisp
(send-kb :prolog-prove '((format "~%From where? ") (read _from) (path _from _where _)) 'vars)
;; prints:
;; From where? {fuorcla}
=> ((_FROM . FUORCLA) (_WHERE . BADUS))
```

## Changing the Clauses

`asserta` and `assertz` add a clause before or after the others, `retract`
removes one, `abolish` removes a predicate, and `clause` finds the clauses that
match. `assume` adds a clause that is taken back when the proof fails or goes on
to another solution, or when the `not` or `once` around it is done:

```lisp
(send-kb :prolog-prove '(assertz (path badus rheinquelle 1)))
=> YES
(send-kb :prolog-mult-prove '(way badus _where))
=> (((_WHERE . RHEINQUELLE)))
(send-kb :prolog-prove '(retract (path badus rheinquelle 1)))
=> YES
(send-kb :prolog-mult-prove '(way badus _where))
=> NIL
(send-kb :prolog-mult-prove '((assume (path badus rheinquelle 1)) (way oberalp rheinquelle)))
=> T
(send-kb :prolog-mult-prove '(not (and (assume (path badus rheinquelle 1)) (way oberalp maighels))))
=> NIL
(send-kb :prolog-mult-prove '(way badus _where))
=> NIL
```

`:reset-kb` takes the clauses back to how they were defined.

## Clause Sets

`defaxiom-set` defines a set of clauses on its own. Any number of knowledge bases
can use it, once they are told to. The last argument says where it goes in the
search, `first`, the default, or `last`:

```lisp
(defaxiom-set lists
  ((element _x (_x . _)))
  ((element _x (_ . _rest)) <- (element _x _rest)))
=> LISTS
(send-kb :prolog-mult-prove '(element _x (a b)))
=> NIL
(send-kb :add-axiom-set 'lists 'last)
=> LISTS
(send-kb :prolog-mult-prove '(element _x (a b)))
=> (((_X . A)) ((_X . B)))
(send-kb :show-axioms)
;; prints:
;; Axioms: ROUTES   LISTS
=> NIL
(send-kb :remove-axiom-set 'lists)
=> (ROUTES)
```

[samples/axsets/](https://github.com/thephoeron/babylon/tree/main/samples/axsets)
has sets for lists and for sets.

## Frames in Prolog

Each frame is a predicate for its instances, and each slot one for its instance
and value. A slot that isn't known is asked for:

```lisp
(defframe hut (slots (beds - :possible-values :number) (keeper -)))
=> HUT
(definstance maighels-hut of hut with beds = 90 keeper = pia)
=> MAIGHELS-HUT
(definstance badus-hut of hut with beds = 60)
=> BADUS-HUT
(send-kb :prolog-mult-prove '((hut _hut) (beds _hut _beds) (> _beds 70)))
=> (((_HUT . MAIGHELS-HUT) (_BEDS . 90)))
(send-kb :prolog-mult-prove '(keeper badus-hut _who))
;; prints:
;;    What's the value of KEEPER of BADUS-HUT: {bruno}
=> (((_WHO . BRUNO)))
(send-kb :prolog-mult-prove '(maighels-hut beds > 70))
=> T
```

| Predicate | Relates |
|---|---|
| `(frame f)` | the names of the frames |
| `(frame-def d)` | their definitions |
| `(has-super f s)`, `(super f s)` | a frame, which has to be known, and the frames above it |
| `(instance i)`, `(instance-def d)` | the instances, and their definitions |
| `(has-slot i s)`, `(slot i s)` | an instance, which has to be known, and its slots |
| `(has-property s i p)`, `(property s i p)` | a slot and its instance, and the names of the slot's properties |
| `(slot-name i value)` | the instance *i* and the value of its slot |
| `(:property slot-name i value)` | the same for a property of the slot |
| `(:message i arg … result)` | an instance, a message, its arguments, and what it returns |

## Rules and Free Text in Prolog

`(rule-set name)`, `(rule-set-def d)`, `(has-rule name rule)` and
`(rule name rule)` look at the rule sets, and `(free-text fact)` finds the facts
that the user or a rule has stated, true ones and false ones. A free text can
also be a goal, and is asked for when it isn't known:

```lisp
(defaxiom-set advice
  ((open-now _hut) <- (hut _hut) (_hut beds > 70) (it is summer)))
=> ADVICE
(send-kb :add-axiom-set 'advice)
=> ADVICE
(send-kb :prolog-mult-prove '(open-now _hut))
;; prints:
;;      Is this true: IT IS SUMMER {yes}
=> (((_HUT . MAIGHELS-HUT)))
(send-kb :prolog-mult-prove '(free-text (it is _season)))
=> (((_SEASON . SUMMER)))
```

In the other direction, a term of a rule can be a goal. See
[Terms](rules.md#terms) and [Variables](rules.md#variables) on the page about
rules.

## Tracing

`:toggle-prolog-trace` switches the trace on and off. `:trace-preds` says which
predicates it shows, `all` or a list of them:

```lisp
(send-kb :toggle-prolog-trace)
=> (%TOP)
(send-kb :trace-preds 'all)
=> ALL
(send-kb :prolog-mult-prove '(path fuorcla _where _))
;; prints:
;; . . . . . first proof of (PATH FUORCLA _0 _1) . . . . .
;; => try: (PATH FUORCLA _0 _1)
;; <= succ: (PATH FUORCLA BADUS 1)
;; . . . . . next proof of (PATH FUORCLA _0 _1) . . . . .
;; => retry: (PATH FUORCLA _0 _1)
;; <= fail: PATH
=> (((_WHERE . BADUS)))
(send-kb :toggle-prolog-trace)
=> NIL
```

`(send-kb :set-prolog-trace-mode 'full)` shows each clause that is tried as well,
and `normal` leaves them out again.

---

Copyright &copy; 1984&ndash;2026, the [BABYLON Authors](https://github.com/thephoeron/babylon#authors). Released under the [MIT License](https://github.com/thephoeron/babylon/blob/main/LICENSE).

Back to the [BABYLON User Manual](index.md)

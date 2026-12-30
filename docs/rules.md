# Rules

A rule says what follows when certain conditions hold, or what to do then. Rules
are grouped into rule sets, and the knowledge base decides which set to use,
when, and in which direction: forward, from what is known to what follows, or
backward, from a hypothesis to what would prove it.

A configuration has rules when its `:procs` name one of the three mixins:

| Mixin | Adds |
|---|---|
| `basic-rule-mixin` | Rule sets, and forward and backward evaluation |
| `mini-rule-mixin` | Traces |
| `normal-rule-mixin` | Explanations: how, why, and what a rule needs |

The rules themselves store no facts. Their terms belong to the other formalisms,
so a configuration with rules usually has `free-text-mixin`, a frame mixin or
both. The examples on this page inspect a bicycle:

```lisp
(def-kb-configuration workshop-config
  (:procs normal-rule-mixin normal-frame-mixin normal-prolog-mixin
          lisp-mixin free-text-mixin)
  (:interface normal-interface-mixin))
=> WORKSHOP-CONFIG
(def-kb-instance workshop workshop-config)
=> WORKSHOP
(defframe bicycle
  (slots (gears - :possible-values :number)
         (tires - :possible-values (:one-of firm soft flat))
         (price 0)))
=> BICYCLE
(definstance bike of bicycle with gears = 21)
=> BIKE
```

---

## Defining a Rule Set

`defrule-set` takes a name and the rules. Each rule has a name, a condition,
which starts with a junctor, and an action, which starts with its type:

```lisp
(defrule-set findings
  (r1 ($and (bike tires = flat))
      ($conclude (pump up the tires)))
  (r2 ($and (chain is dry))
      ($conclude (oil the chain)))
  (r3 ($or (pump up the tires) (oil the chain))
      ($conclude (it needs work))))
=> (RULE-SET FINDINGS DEFINED FOR WORKSHOP)
```

Evaluate the form again to change the set: it replaces the old one as a whole.

## Terms

What stands in a condition or in an action can be:

| Term | Example | Meaning |
|---|---|---|
| Slot | `(bike gears > 18)` | compares a slot in a condition, and sets it, with `=` or `is`, in an action |
| Message | `(bike :sell 90)` | sends a message to an instance |
| Free text | `(chain is dry)` | a fact, true, false or not known |
| Prolog | `(fits _part bike)` | proves a goal, when a clause set has that predicate |
| Constraint | `(satisfied-p sum :with a = 1)` | tests a constraint |
| Lisp | `(< (<- bike gears) 3)` | evaluates a form whose first symbol names a function or a macro |

In conditions, `(not term)` holds when the term is known to be false.

The order of the mixins in `:procs` matters where a term could be read in two
ways, since the first one that knows a term takes it. `free-text-mixin` knows
every term, so it goes last. For the same reason, free text can't begin with a
name that Lisp knows as a function, a macro or a special operator, and the
common ones are easy to miss: `the`, `go`, `time`, `last`, `open`, `close`.

## Forward: Finding Implications

`find-implications` tries the rules of a set in their order, and carries out the
action of each one whose condition holds:

```lisp
(<- bike :put 'tires 'flat)
=> FLAT
(find-implications 'findings)
=> (IT NEEDS WORK)
(send-kb :print-true-facts)
;; prints:
;; following assertions are true:
;;    (IT NEEDS WORK)
;;    (PUMP UP THE TIRES)
=> NIL
```

Its value is the last conclusion, or `NIL` when no rule fired. The optional
second argument says how often to go through the rules:

| Control | Effect |
|---|---|
| `:do-one` | stops after the first rule that fires |
| `:do-all` | tries every rule once, the default |
| `:while-one` | repeats `:do-one` until no rule fires |
| `:while-all` | repeats `:do-all` until no rule fires |

The third argument is a condition, a Lisp form. The loops go on only while it is
true. `$conclude` counts as firing only when it adds something new, so these
loops end, unless an `$execute` keeps firing:

```lisp
(defrule-set pricing
  (p1 ($and (bike price < 100))
      ($execute (<- bike :put 'price (+ 30 (<- bike :get 'price))))))
=> (RULE-SET PRICING DEFINED FOR WORKSHOP)
(find-implications 'pricing :while-one)
=> T
(<- bike price)
=> 120
(<- bike :put 'price 0)
=> 0
(find-implications 'pricing :while-one '(< (<- bike :get 'price) 50))
=> T
(<- bike price)
=> 60
```

## Backward: Testing Hypotheses

`test-hypotheses` takes how many hypotheses to verify, `:all` or a number, a
list of them, and the rule set. It looks for rules that conclude a hypothesis,
tests their conditions in the same way, and asks the user where no rule helps:

```lisp
(send-kb :reset-kb)
=> T
(test-hypotheses :all '((it needs work)) 'findings)
;; prints:
;;    What's the value of TIRES of BIKE: {firm}
;;      Is this true: CHAIN IS DRY {yes}
=> ((IT NEEDS WORK))
(send-kb :print-hypotheses-verified)
;; prints:
;; hypotheses verified:
;;    (IT NEEDS WORK)
=> NIL
```

`obtain` takes a pattern instead: it tests the conclusions that begin with the
same word, or the same two words. A longer pattern has to match a conclusion
exactly:

```lisp
(send-kb :reset-kb)
=> T
(obtain 1 '(oil the) 'findings)
;; prints:
;;      Is this true: CHAIN IS DRY {yes}
=> ((OIL THE CHAIN))
```

`(hypotheses term …)` stores the hypotheses for `test-hypotheses` in the
knowledge base, as an alternative to passing them each time.

## Junctors

| Junctor | The condition holds when | Direction |
|---|---|---|
| `$and` | every term holds | both |
| `$or` | one term holds | both |
| `$true` | always | both |
| `$false` | never | both |
| `?and` | every term holds; asks for those that aren't known, once none is false | forward |
| `?or` | one term holds; asks for those that aren't known, once none is true | forward |
| `and`, `or` | as `$and` and `$or`, once for each solution of a goal with variables | forward |
| `$one-shot` | at the first time only, until the knowledge base is reset | forward |

Going forward, `$and` and `$or` never ask, and a term that isn't known doesn't
hold. Nor does its negation:

```lisp
(send-kb :reset-kb)
=> T
(defrule-set ride
  (s1 ($and (not (it rains))) ($conclude (no need for a raincoat)))
  (s2 (?and (not (it rains))) ($conclude (ride to the beach))))
=> (RULE-SET RIDE DEFINED FOR WORKSHOP)
(find-implications 'ride)
;; prints:
;;      Is this true: IT RAINS {no}
=> (RIDE TO THE BEACH)
(send-kb :print-true-facts)
;; prints:
;; following assertions are true:
;;    (RIDE TO THE BEACH)
=> NIL
```

The first rule didn't fire, since nobody had said yet whether it rains.

## Actions

| Action | Effect |
|---|---|
| `$conclude` | adds each term to what is known, and counts as an implication if that was new |
| `$execute` | evaluates each term, for what it does |
| `$ask` | asks the user for each term |

An action holds any number of terms.

## Variables

A condition with `and` or `or` may hold variables, which start with an
underscore. Prolog looks for the solutions, and the rule fires for each of them:

```lisp
(defclauses stock
  ((fits brake-pad bike))
  ((fits saddle bike))
  ((fits trailer tandem)))
=> STOCK
(defrule-set offers
  (o1 (and (fits _part bike)) ($conclude (_part is in stock))))
=> (RULE-SET OFFERS DEFINED FOR WORKSHOP)
(find-implications 'offers)
=> (SADDLE IS IN STOCK)
(send-kb :print-true-facts)
;; prints:
;; following assertions are true:
;;    (SADDLE IS IN STOCK)
;;    (BRAKE-PAD IS IN STOCK)
;;    (RIDE TO THE BEACH)
=> NIL
```

A whole rule set can have variables too, which get their values when it is
used. The fourth argument of `find-implications`, `test-hypotheses` and `obtain`
binds them, in the order in which `:variables` names them:

```lisp
(definstance tandem of bicycle with tires = soft)
=> TANDEM
(defrule-set check
  (:variables _which)
  (c1 ($and (_which tires = soft)) ($conclude (pump up _which))))
=> (RULE-SET CHECK DEFINED FOR WORKSHOP)
(find-implications 'check :do-all t '(:bindings (_which . tandem)))
=> (PUMP UP TANDEM)
```

## Listing, Tracing and Explaining

`:list-rule` prints one rule, and `:list-rules` lets the user choose from menus:

```lisp
(send-kb :list-rule 'r3 'findings)
;; prints:
;; Rule: R3 of Rule Set: FINDINGS
;; IF    $OR
;;       (PUMP UP THE TIRES)
;;       (OIL THE CHAIN)
;; THEN  $CONCLUDE
;;       (IT NEEDS WORK)
=> NIL
```

`:toggle-rule-trace` switches the trace on and off:

```lisp
(send-kb :toggle-rule-trace)
=> T
(find-implications 'findings)
;; prints:
;;  -> Trying Rule [FINDINGS R1] FORWARD
;;  -> Trying Rule [FINDINGS R2] FORWARD
;;  -> Trying Rule [FINDINGS R3] FORWARD
=> NIL
(send-kb :toggle-rule-trace)
=> NIL
```

`:explain-results` explains how each result came about, and a user who answers a
question with `?` can ask why it is put. [The Terminal Interface](terminal.md)
shows both, and the ways to trace only some rules or to look at a trace later.

## The Order of Rules

Going backward, the rules that conclude a goal are tried in the order of the
set. `:set-conflict-resolution` installs a function that orders them in another
way. It gets the list of rules, the goal and the rule processor, and returns the
rules to try, in the order to try them. `:reset-kb` puts the standard one back:

```lisp
(send-kb :reset-kb)
=> T
(defrule-set repairs
  (short ($and (daylight is fading)) ($conclude (swap the wheel)))
  (cheap ($and (money is short)) ($conclude (swap the wheel))))
=> (RULE-SET REPAIRS DEFINED FOR WORKSHOP)
(defun last-rule-first (rules goal processor)
  "The RULES for GOAL in reverse order."
  (declare (ignore goal processor))
  (reverse rules))
=> LAST-RULE-FIRST
(send-kb :set-conflict-resolution 'last-rule-first)
=> LAST-RULE-FIRST
(test-hypotheses 1 '((swap the wheel)) 'repairs)
;; prints:
;;      Is this true: MONEY IS SHORT {yes}
=> ((SWAP THE WHEEL))
```

## Known Defects

- The question why a hypothesis could *not* be verified stops with an error, or
  on ECL with a crash. No menu reaches it; only the message `:why-not` does.
- Defining a rule set again changes the list that `defrule-set` stored the first
  time. Compiled code holds that list as a constant.
- `(send-rule :print stream)` prints the rule sets to `*standard-output*`, and
  only the heading to the stream.
- The trace prints a hypothesis that is a symbol without the parentheses that it
  was meant to get.
- `defrule-set` checks the shape of each rule, but not the names of junctors and
  actions, nor the `:variables`. A wrong one shows when the rule is used, or not
  at all.

---

Copyright &copy; 1984&ndash;2026, the [BABYLON Authors](https://github.com/thephoeron/babylon#authors). Released under the [MIT License](https://github.com/thephoeron/babylon/blob/main/LICENSE).

Back to the [BABYLON User Manual](index.md)

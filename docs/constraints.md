# Constraints

A constraint relates several variables that all have to fit together. It has no
direction: from the values of some variables it computes others, narrows sets of
possible values, or finds that the values contradict each other.

A configuration has constraints when its `:procs` name one of the three mixins:

| Mixin | Adds |
|---|---|
| `basic-constraint-mixin` | Primitive and compound constraints |
| `mini-constraint-mixin` | Traces |
| `normal-constraint-mixin` | Restrictions, which connect constraints with the slots of instances |

The examples on this page plan a garden:

```lisp
(def-kb-configuration garden-config
  (:procs normal-constraint-mixin normal-frame-mixin lisp-mixin)
  (:interface normal-interface-mixin))
=> GARDEN-CONFIG
(def-kb-instance garden garden-config)
=> GARDEN
```

---

## Primitive Constraints

`defconstraint` takes a name and options. The option `:type` is `primitive` or
`compound`. `:interface` names the variables, and `:relation` says which values
fit together, by listing them or by computing them. A tuple gives one value for
each variable, in the order of the interface:

```lisp
(defconstraint good-neighbors
  (:type primitive)
  (:interface left right)
  (:relation (:tuple (carrots onions))
             (:tuple (onions carrots))
             (:tuple (beans corn))
             (:tuple (corn beans))
             (:tuple (corn squash))))
=> T
```

A pattern gives a Lisp form for each variable, and may have a condition after
`:if`. In the forms, the variables stand for their values. `constrained-p` tells
whether variables have one:

```lisp
(defconstraint area
  (:type primitive)
  (:interface width length area)
  (:relation (:pattern (width length (* width length))
              :if (constrained-p width length))
             (:pattern (width (/ area width) area)
              :if (constrained-p width area))
             (:pattern ((/ area length) length area)
              :if (constrained-p length area)))
  (:condition :or))
=> T
```

`:condition` says when the constraint has enough values to work with. `:or` means
that one of the conditions after `:if` has to hold, and any other form is a
condition of its own. Without it, the constraint is always active.

When the configuration has Prolog as well, write a condition without `:or`,
`and` and `or`, as [Known Gaps](#known-gaps) explains. This one is the same as
`:or` when there are two variables: `(not (unconstrained-p width area))`.

## Satisfying a Constraint

`satisfy` takes the constraint, and after `:with` the values that are known. It
returns each variable with a list of its possible values:

```lisp
(satisfy area :with width = 2 length = 3)
=> ((WIDTH 2) (LENGTH 3) (AREA 6))
(satisfy area :with width = 2 area = 10)
=> ((WIDTH 2) (LENGTH 5) (AREA 10))
(satisfy area :with width = 2)
=> ((WIDTH 2) (LENGTH . UNCONSTRAINED) (AREA . UNCONSTRAINED))
```

`unconstrained` says that nothing is known about a variable. `-` can be written
for it. When the values contradict each other, no value is left for any variable:

```lisp
(satisfy area :with width = 2 length = 3 area = 7)
=> ((WIDTH) (LENGTH) (AREA))
```

`(:one-of value …)` gives several values to choose from, and BABYLON keeps those
that fit. The order of the values may differ from one Lisp to another:

```lisp
(satisfy area :with width = (:one-of 2 3) length = 4 area = (:one-of 12 13))
=> ((WIDTH 3) (LENGTH 4) (AREA 12))
```

Any other list is a Lisp form, whose value is the list of the possible values:

```lisp
(satisfy area :with width = (list (+ 1 1)) length = 4)
=> ((WIDTH 2) (LENGTH 4) (AREA 8))
```

`satisfied-p` takes the same arguments, and returns true when the values fit
together:

```lisp
(satisfied-p area :with width = 2 length = 3 area = 6)
=> T
(satisfied-p area :with width = 2 length = 3 area = 7)
=> NIL
```

## Compound Constraints

A compound constraint is a net of others. `:constraint-expressions` lists them,
and a variable that stands in more than one of them connects them:

```lisp
(defconstraint two-beds
  (:type compound)
  (:interface width first-length second-length total)
  (:constraint-expressions
    (area width first-length first-area)
    (area width second-length second-area)
    (sum first-area second-area total)))
=> T
(defconstraint sum
  (:type primitive)
  (:interface a b c)
  (:relation (:pattern (a b (+ a b)) :if (constrained-p a b))
             (:pattern (a (- c a) c) :if (constrained-p a c))
             (:pattern ((- c b) b c) :if (constrained-p b c)))
  (:condition :or))
=> T
(satisfy two-beds :with width = 2 first-length = 3 second-length = 4)
=> ((WIDTH 2) (FIRST-LENGTH 3) (SECOND-LENGTH 4) (TOTAL 14))
(satisfy two-beds :with width = 2 first-length = 3 total = 14)
=> ((WIDTH 2) (FIRST-LENGTH 3) (SECOND-LENGTH 4) (TOTAL 14))
```

`first-area` and `second-area` aren't in the interface, so they stay inside. The
parts are looked up when the net is used, so they can be defined later.

## Local and Global Consistency

By default, or with `:locally`, a net passes values from one constraint to the
next until nothing changes. That is fast, but each value that is left has only
been compared with its neighbors. `:globally` searches for whole solutions, and
returns a list of them, all of them or as many as the number after it says:

```lisp
(defconstraint row
  (:type compound)
  (:interface one two three)
  (:constraint-expressions (good-neighbors one two) (good-neighbors two three)))
=> T
(satisfy row :globally :with one = beans)
=> (((ONE BEANS) (TWO CORN) (THREE BEANS)) ((ONE BEANS) (TWO CORN) (THREE SQUASH)))
(satisfy row :globally 1 :with one = carrots)
=> (((ONE CARROTS) (TWO ONIONS) (THREE CARROTS)))
(satisfy row :globally :with one = squash)
=> NIL
```

Use `:globally` when you want solutions, and give it values to choose from. A
search can only try values that are listed, or that the constraints compute.

## Restrictions on Slots

With frames and `normal-constraint-mixin`, `defrestriction` applies constraints
to the slots of instances. `:for-all` goes through instances, here those that
are listed, and `(bed left)` is a slot of the current one:

```lisp
(defframe bed
  (slots (left - :possible-values (:one-of carrots onions beans corn squash))
         (right - :possible-values (:one-of carrots onions beans corn squash))))
=> BED
(definstance bed1 of bed)
=> BED1
(definstance bed2 of bed)
=> BED2
(defrestriction beds-in-order
  (:restrictions
    (:for-all bed = (:one-of bed1 bed2)
              (good-neighbors (bed left) (bed right)))))
=> NIL
```

The restriction covers the instances that exist when it is defined. The message
`:put-if-satisfied` sets a slot when the restrictions allow it, and returns
`T` or `NIL`. When only one value is left for another slot, that slot gets it:

```lisp
(<- bed1 :put-if-satisfied 'left 'carrots)
=> T
(<- bed1 right)
=> ONIONS
(<- bed1 :put-if-satisfied 'right 'corn)
=> NIL
(<- bed1 right)
=> ONIONS
```

`:put` sets the slot without looking at the restrictions, and returns `T` for
such a slot:

```lisp
(<- bed2 :put 'left 'carrots)
=> T
(<- bed2 :put 'right 'corn)
=> T
(<- bed2 right)
=> CORN
```

`(:for-all x = … :if condition …)` leaves out the instances for which the
condition is false, and `(:instance-of frame)` in place of `(:one-of …)` stands
for all instances of the frame. The option `(:protected-slots (bed1 right) …)`
names slots that a restriction reads but never sets by itself.

## Constraints in the Other Formalisms

`satisfied-p` can be a condition of a rule, and `satisfy` and `satisfied-p` are
forms that Lisp code can use anywhere. The forms in a relation can in turn use
everything that the knowledge base offers, such as `(<- bed1 left)`.

## Showing and Tracing

`display-constraint` and `trace-constraints` open menus to show a definition,
and to choose the constraints to trace:

```lisp
(display-constraint)
;; prints:
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:   choose type                                                *
;; *        1 do nothing                                                 *
;; *                                                                     *
;; *        3 primitive                                                  *
;; *        4 compound                                                   *
;; ***********************************************************************
;;   --->   {3}
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:   enter constraint name                                      *
;; *        1 do nothing                                                 *
;; *                                                                     *
;; *        3 SUM                                                        *
;; *        4 AREA                                                       *
;; *        5 GOOD-NEIGHBORS                                             *
;; ***********************************************************************
;;   --->   {5}
;;
;; (DEFCONSTRAINT GOOD-NEIGHBORS (:TYPE PRIMITIVE) (:INTERFACE LEFT RIGHT)
;;                (:RELATION (:TUPLE (CARROTS ONIONS)) (:TUPLE (ONIONS CARROTS))
;;                 (:TUPLE (BEANS CORN)) (:TUPLE (CORN BEANS))
;;                 (:TUPLE (CORN SQUASH)))
;;                (:CONDITION T))
=> NIL
```

## Known Gaps

- Prolog takes a condition that begins with `and` or `or` for a goal of its own,
  `:or` included, when its mixin stands before `lisp-mixin`, where rules need
  it. The condition then never holds, and the constraint does nothing:
  `satisfy` leaves the values as they are, and `satisfied-p` returns true.
- `defrestriction` accepts `:guarded-slots`, but nothing uses them: only
  `:put-if-satisfied` tests a value.
- When a variable of a net stays `unconstrained` under `:globally`, the search
  stops with an error on a Lisp that checks declarations, such as SBCL.

---

Copyright &copy; 1984&ndash;2026, the [BABYLON Authors](https://github.com/thephoeron/babylon#authors). Released under the [MIT License](https://github.com/thephoeron/babylon/blob/main/LICENSE).

Back to the [BABYLON User Manual](index.md)

# Basic Usage

This page installs BABYLON and then builds a first knowledge base, one that
advises on a houseplant that isn't well. It uses a frame, some rules, free text
and a little Prolog. The [Overview](overview.md) explains how these parts fit
together, and each has a page of its own.

---

## Installation

BABYLON needs [FMCS](https://github.com/thephoeron/fmcs) 2.4.1 or later. Put
clones of both repositories into `~/quicklisp/local-projects/`, and
[Quicklisp](https://www.quicklisp.org/beta/) loads them:

```
(ql:quickload "babylon")
(ql:quickload "babylon/examples") ; the sample knowledge bases, if you want them
```

Where ASDF can find both systems, `(asdf:load-system "babylon")` works too. The
[README](https://github.com/thephoeron/babylon#supported-platforms) lists the
Lisps that the tests pass on.

## The Package

Knowledge bases are written in the package `BABYLON`. Start each file, and each
session at the REPL, with:

```
(in-package "BABYLON")
```

The package uses `COMMON-LISP`, so all of Lisp is there too. The examples in
this manual run in it. In another package, put `babylon:` in front of a name, or
`babylon::` in front of the names that the [API Reference](api-reference.md)
shows with that prefix.

## Choosing a Configuration

A knowledge base is an instance of a configuration, which says which kinds of
knowledge it can hold and how it talks to its user. This one can hold them all
except constraints, and uses the terminal:

```lisp
(def-kb-configuration plant-config
  (:procs normal-frame-mixin normal-rule-mixin normal-prolog-mixin
          lisp-mixin free-text-mixin)
  (:interface normal-interface-mixin))
=> PLANT-CONFIG
```

## Making the Knowledge Base

`def-kb-instance` makes a knowledge base with that configuration and makes it
the current one. Whatever you define from now on goes into it:

```lisp
(def-kb-instance plant-doctor plant-config)
=> PLANT-DOCTOR
```

## Describing Things with Frames

A frame describes a kind of thing by its slots. `-` as a value means that it
isn't known yet. `:possible-values` restricts a slot, and `:ask` holds the
question that asks for it:

```lisp
(defframe plant
  (slots (name -)
         (leaves - :possible-values (:one-of green yellow brown)
                 :ask ("~%What color are its leaves? "))
         (soil - :possible-values (:one-of wet moist dry)
               :ask ("~%How does its soil feel? "))))
=> PLANT
(definstance patient of plant with name = fern)
=> PATIENT
(<- patient name)
=> FERN
(<- patient soil)
=> -
```

## Writing Rules

A rule has a name, a condition and an action. Its terms can refer to a slot, as
in `(patient soil = wet)`, or be free text, any other list of words, as in
`(it stands in the sun)`:

```lisp
(defrule-set care
  (drowning ($and (patient leaves = yellow) (patient soil = wet))
            ($conclude (water it less)))
  (thirsty  ($and (patient leaves = brown) (patient soil = dry))
            ($conclude (water it more)))
  (scorched ($and (patient leaves = brown) (it stands in the sun))
            ($conclude (move it into the shade))))
=> (RULE-SET CARE DEFINED FOR PLANT-DOCTOR)
```

A list that starts with the name of an instance always refers to that instance,
so free text has to start with something else.

## Saying What to Do

The instructions are what the knowledge base does when it is started. Here it
tests every piece of advice in turn, and prints what it could verify:

```lisp
(instructions
  (send-kb :test-hypotheses :all
           '((water it less) (water it more) (move it into the shade))
           'care)
  (send-kb :print-hypotheses-verified))
=> (INSTRUCTIONS DEFINED FOR PLANT-DOCTOR)
```

## Running It

`:start-kb` starts the consultation. BABYLON works backward from each piece of
advice, and asks for whatever it can't find out by itself. In the examples of
this manual, `{brown}` stands for what the user types, followed by Return:

```lisp
(send-kb :start-kb)
;; prints:
;; What color are its leaves? {brown}
;; How does its soil feel? {moist}
;;      Is this true: IT STANDS IN THE SUN {yes}
;;
;; hypotheses verified:
;;    (MOVE IT INTO THE SHADE)
=> NIL
```

It asked each question once, since the answers stay in the knowledge base:

```lisp
(<- patient leaves)
=> BROWN
(send-kb :print-true-facts)
;; prints:
;; following assertions are true:
;;    (MOVE IT INTO THE SHADE)
;;    (IT STANDS IN THE SUN)
=> NIL
```

A question also takes `?`, which offers help: what the expected values are, and
why BABYLON asks. [The Terminal Interface](terminal.md) shows that.

## Asking How

`:explain-results` shows how a conclusion came about. It opens a menu: first
`2`, *How ?*, then the number of the fact, then `1` to leave each menu:

```lisp
(send-kb :explain-results)
;; prints:
;;  The results are :
;;  1 (MOVE IT INTO THE SHADE)
;;  2 (IT STANDS IN THE SUN)
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:   further explanations                                       *
;; *        1  No.                                                       *
;; *        2  How ?                                                     *
;; *        3  How all ?                                                 *
;; *        4  Print Rule                                                *
;; ***********************************************************************
;;   --->   {2}
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:   How which fact ?                                           *
;; *        1  ****  E X I T ****                                        *
;; *                                                                     *
;; *        3 (MOVE IT INTO THE SHADE)                                   *
;; *        4 (IT STANDS IN THE SUN)                                     *
;; ***********************************************************************
;;   --->   {3}
;;  (MOVE IT INTO THE SHADE) was $CONCLUDEd by CARE SCORCHED.
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:   How which fact ?                                           *
;; *        1  ****  E X I T ****                                        *
;; *                                                                     *
;; *        3 (MOVE IT INTO THE SHADE)                                   *
;; *        4 (IT STANDS IN THE SUN)                                     *
;; ***********************************************************************
;;   --->   {1}
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:   further explanations                                       *
;; *        1  No.                                                       *
;; *        2  How ?                                                     *
;; *        3  How all ?                                                 *
;; *        4  Print Rule                                                *
;; ***********************************************************************
;;   --->   {1}
=> T
```

## Starting Again

`:reset-kb` takes the knowledge base back to how it was defined. It forgets the
answers and conclusions, and the instances get their first values back:

```lisp
(send-kb :reset-kb)
=> T
(<- patient leaves)
=> -
(send-kb :start-kb)
;; prints:
;; What color are its leaves? {yellow}
;; How does its soil feel? {wet}
;;
;; hypotheses verified:
;;    (WATER IT LESS)
=> NIL
```

## Adding Relations

Prolog's clauses express relations, and can see the frames of the same
knowledge base: `(name _plant _name)` below looks up a slot of an instance:

```lisp
(defclauses places
  ((place fern bathroom))
  ((place cactus windowsill))
  ((belongs _plant _place) <- (name _plant _name) (place _name _place)))
=> PLACES
(send-kb :prolog-mult-prove '(place _plant windowsill))
=> (((_PLANT . CACTUS)))
(send-kb :prolog-mult-prove '(belongs patient _place))
=> (((_PLACE . BATHROOM)))
```

A knowledge base has one `defclauses` form, and a second one replaces it.
Every variable starts with an underscore. `:prolog-mult-prove` returns all the
solutions, each a list of variables with their values.

## Keeping It in a File

Put the forms above into a file that starts with `(in-package "BABYLON")`, and
`load` it, or compile it first. `load` makes the knowledge base current. When a
knowledge base is spread over several files, each further file starts with
`(use-kb-instance plant-doctor)`, which makes sure that the right one is
current. To change a definition, evaluate it again, and it replaces the old one.

Several knowledge bases can be loaded at once. `:select-kb` makes one current
and opens its menu, and `:kill-kb` removes one:

```lisp
(send-kb :kb-name)
=> PLANT-DOCTOR
(send-kb :describe-kb)
;; prints:
;; ****** State of Knowledge Base PLANT-DOCTOR ******
;;
;; - Number of FRAMES:                   1
;; - Number of INSTANCES:                1
;; - Number of RULE SETS:                1
;;   - Number of RULES in rule set
;;     CARE                              3
;; - Total number of RULES:              3
;; - Number of CLAUSES:                  3
=> PLANT-DOCTOR
(send-kb :kill-kb)
=> T
```

The knowledge bases in
[samples/kbs/](https://github.com/thephoeron/babylon/tree/main/samples/kbs) are
larger examples: `animals` identifies an animal by rules over free text,
`urlaub` handles applications for leave, in German, with frames, rules and
Prolog, and `traffic` controls the lights of a crossing with all the formalisms
at once.

---

Copyright &copy; 1984&ndash;2026, the [BABYLON Authors](https://github.com/thephoeron/babylon#authors). Released under the [MIT License](https://github.com/thephoeron/babylon/blob/main/LICENSE).

Back to the [BABYLON User Manual](index.md)

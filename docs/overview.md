# Overview

BABYLON is a workbench for knowledge-based systems. You describe what is known
about a subject, in whichever of its formalisms fits: frames for things, rules
for what follows from what, Prolog for relations, constraints for values that
depend on each other, and free text for plain facts. BABYLON draws conclusions
from that, asks the user for what is missing, and can explain how it got there.

---

## A First Look

This knowledge base decides whether to light a stove. Its rule combines a slot
of a frame with a fact in free text:

```lisp
(def-kb-configuration stove-config
  (:procs normal-frame-mixin normal-rule-mixin lisp-mixin free-text-mixin)
  (:interface normal-interface-mixin))
=> STOVE-CONFIG
(def-kb-instance stove-kb stove-config)
=> STOVE-KB
(defframe room
  (slots (temperature - :possible-values :number)))
=> ROOM
(definstance kitchen of room)
=> KITCHEN
(defrule-set heating
  (cold ($and (kitchen temperature < 18) (somebody is at home))
        ($conclude (light the stove))))
=> (RULE-SET HEATING DEFINED FOR STOVE-KB)
(send-kb :test-hypotheses 1 '((light the stove)) 'heating)
;; prints:
;;    What's the value of TEMPERATURE of KITCHEN: {15}
;;      Is this true: SOMEBODY IS AT HOME {yes}
=> ((LIGHT THE STOVE))
```

`{15}` and `{yes}` are what the user typed. The rule needed a number and a fact,
and nothing in it says where they come from: BABYLON looked for them, found
nothing, and asked. [Basic Usage](basic-usage.md) builds a knowledge base step by
step.

## How It Fits Together

A **knowledge base** is an object that holds your definitions. One of them is
the current one, and definitions and `send-kb` go to it.

A **configuration** is the kind of a knowledge base. It names the parts to
build it from: the *processors*, one for each formalism, and the *interface* to
the user. You put in what you need and leave out the rest.

A **processor** interprets one formalism, and knows nothing about the others.
When it meets a term that it needs an answer for, it hands the term to the
**meta-processor**, which every knowledge base has. That one finds out which
processor knows the term, and passes the answer back:

```
     rules      Prolog    constraints
        \          |          /
         \         |         /
          meta-processor ------ interface ------ user
         /         |         \
        /          |          \
    frames       Lisp      free text
```

That is why terms of all formalisms can stand side by side in a rule, a clause
or a constraint. The system trace shows what the meta-processor does:

```lisp
(send-kb :toggle-system-trace)
=> T
(find-implications 'heating)
;; prints:
;;  META <- RULE: :RECALL (KITCHEN TEMPERATURE < 18)
;;  META -> FRAME :RECALL  (KITCHEN TEMPERATURE < 18)
;;  META <- RULE: :RECALL (SOMEBODY IS AT HOME)
;;  META -> FREE-TEXT :RECALL  (SOMEBODY IS AT HOME)
;;  META <- RULE: :REMEMBER (LIGHT THE STOVE)
;;  META -> FREE-TEXT :REMEMBER  (LIGHT THE STOVE)
=> NIL
(send-kb :toggle-system-trace)
=> NIL
```

The processors are asked in the order in which the configuration names them. The
first one that knows a term gets it, so `free-text-mixin`, which knows them all,
goes last.

Each processor and the interface come in three versions. Each inherits from the
one above it, so this Hasse diagram has the more general ones higher:

```
    basic-…-mixin      the formalism itself
          |
     mini-…-mixin      with traces, possible values, or menus
          |
   normal-…-mixin      with explanations, active values, or restrictions
```

The dots stand for `frame`, `rule`, `prolog`, `constraint` or `interface`.
`lisp-mixin` and `free-text-mixin` have one version. Unless memory is tight, use
`normal`.

## The Life of a Knowledge Base

1. **Define it.** `def-kb-instance` makes it, and `defframe`, `defrule-set`,
   `defclauses` and `defconstraint` fill it. A definition with the same name
   replaces the old one.
2. **Say what it does.** `instructions` holds the forms to evaluate at the start.
3. **Start it** with `:start-kb`. It evaluates the instructions, asks questions,
   and stores what it learns.
4. **Look at the results** with `:print-true-facts` or `:explain-results`, or
   from Lisp.
5. **Reset it** with `:reset-kb`, and it is as it was defined, ready for the next
   case.

```lisp
(instructions
  (find-implications 'heating)
  (send-kb :print-true-facts))
=> (INSTRUCTIONS DEFINED FOR STOVE-KB)
(send-kb :reset-kb)
=> T
(<- kitchen :put 'temperature 21)
=> 21
(send-kb :start-kb)
;; prints:
;; there are no true assertions.
=> NIL
```

## Which Formalism for What

| To describe | Use | See |
|---|---|---|
| Things with attributes, and kinds of things | Frames | [Frames](frames.md) |
| Conclusions, advice, procedures by cases | Rules | [Rules](rules.md) |
| Relations, and search through them | Prolog | [Prolog](prolog.md) |
| Quantities or choices that restrict each other | Constraints | [Constraints](constraints.md) |
| Single facts that a person can confirm | Free text | [Free Text](free-text.md) |
| Anything that has to be computed | Lisp, anywhere | |

## Built on FMCS

Knowledge bases, processors, frames and instances are objects of
[FMCS](https://github.com/thephoeron/fmcs), whose
[manual](https://thephoeron.github.io/fmcs/) explains flavors, messages and
mixins. `defframe` makes a flavor, and `defbehavior` a method. You need FMCS
itself only to extend BABYLON, for example with a processor of your own.

## Where It Comes From

BABYLON was developed at the GMD, the German national research centre for
computer science, whose copyright covers 1984 to 1994. The files name Franco di
Primio, Eckehard Gross, Jürgen Walther, Erich Rome and Hans-Werner Guesgen as
authors. This is version 2.3, which Walther released, restored from the
[CMU AI Repository](https://www.cs.cmu.edu/afs/cs.cmu.edu/project/ai-repository/ai/0.html).

The [historical documents](index.md#historical-documents) describe versions 2.1
to 2.3. Where they differ from this manual, the manual says what the library
does today.

## Known Gaps

- Terminals only: the windows, editors and graphics that the historical documents
  show belonged to machines of their time.
- The directories `texi/` and `model-k/` hold two large applications that aren't
  part of the system `babylon`, and haven't been restored yet.
- The names that this manual needs aren't all exported. The
  [API Reference](api-reference.md) says which ones are.
- Each page ends with the defects that are known. The
  [issues](https://github.com/thephoeron/babylon/issues) and the
  [changelog](https://github.com/thephoeron/babylon/blob/main/CHANGELOG.md) say
  what has been repaired.

---

Copyright &copy; 1984&ndash;2026, the [BABYLON Authors](https://github.com/thephoeron/babylon#authors). Released under the [MIT License](https://github.com/thephoeron/babylon/blob/main/LICENSE).

Back to the [BABYLON User Manual](index.md)

# API Reference

The names that users of BABYLON need, by subject. The other pages explain how to
use them. A name written with `babylon::` in front isn't exported. In the package
`BABYLON`, where knowledge bases are usually written, every name can be written
without a prefix.

In the syntax, `{ }*` holds what can be repeated, `[ ]` what can be left out, and
`…` stands for more of the same.

| Section | Covers |
|---|---|
| [Knowledge Bases](#knowledge-bases) | Configurations, instances, instructions and messages to a knowledge base |
| [Frames](#frames) | Definitions, access, functions and messages to instances |
| [Rules](#rules) | Rule sets, evaluation and messages |
| [Prolog](#prolog) | Clauses, clause sets, proofs and the predicates of the system |
| [Constraints](#constraints) | Definitions, restrictions and evaluation |
| [Interface](#interface) | Printing, asking, menus and the system |
| [Variables](#variables) | Settings |
| [Mixins](#mixins) | The parts of a configuration |
| [Words](#words) | Exported symbols that only have a meaning inside a definition |

The examples use this knowledge base:

```lisp
(def-kb-configuration library-config
  (:procs normal-frame-mixin normal-rule-mixin normal-prolog-mixin
          normal-constraint-mixin lisp-mixin free-text-mixin)
  (:interface normal-interface-mixin))
=> LIBRARY-CONFIG
(def-kb-instance library library-config)
=> LIBRARY
```

---

## Knowledge Bases

### def-kb-configuration

**Syntax:** `(def-kb-configuration name {(option …)}*)`

Defines a configuration, a flavor. The options `(:procs mixin …)`,
`(:interface mixin …)` and `(:special mixin …)` name its parts, and every other
option goes to `def$flavor` of FMCS. There are no defaults, so name an interface.
Terms are given to the first processor in `:procs` that knows them.

### def-kb-instance

**Syntax:** `(def-kb-instance name configuration {:option value}*)`

Makes a knowledge base, stores it in the variable *name*, and makes it the
current one. `:language` is `'english` or `'german`. If there is one with this
name already, it asks whether to use that one.

### babylon::knowledge-base

**Syntax:** `(babylon::knowledge-base name {:procs (mixin …) | :interface (mixin …) | :special (mixin …) | :option value}*)`

Makes a configuration and a knowledge base with it in one form. A part that is
left out gets a default. Without any of the three, the configuration is
`babylon::globalc`, which has these defaults:

| Part | Default |
|---|---|
| `:procs` | `mini-frame-mixin mini-rule-mixin mini-prolog-mixin free-text-mixin lisp-mixin` |
| `:interface` | `normal-interface-mixin` |

The options that aren't parts go to `def-kb-instance`.

### babylon::use-kb-instance

**Syntax:** `(babylon::use-kb-instance name)`

Makes sure that the knowledge base is current, and asks first when another one
is. It is meant for the top of each further file of a knowledge base.

### instructions

**Syntax:** `(instructions form …)`

Stores the forms that `:start-kb` evaluates. In them, `self` is the knowledge base.

```lisp
(instructions (say "~%Welcome to ~A." (send-kb :kb-name)) 'closed)
=> (INSTRUCTIONS DEFINED FOR LIBRARY)
(send-kb :start-kb)
;; prints:
;; Welcome to LIBRARY.
=> CLOSED
```

### babylon::stop-kb-execution

**Syntax:** `(babylon::stop-kb-execution [result])`

Ends the consultation, from any depth. `:start-kb` returns the result.

```lisp
(instructions (stop-kb-execution 'enough) (say "never printed"))
=> (INSTRUCTIONS DEFINED FOR LIBRARY)
(send-kb :start-kb)
=> ENOUGH
```

### send-kb

**Syntax:** `(send-kb message argument …)`

Sends a message to the current knowledge base. `send-current-knowledge-base` is
the same. `$send`, from FMCS, sends it to any knowledge base,
`($send library :kb-name)`, and `lexpr-$send` takes the last arguments as a list.

### Messages to a Knowledge Base

| Message | Effect |
|---|---|
| `:start-kb [forms]`, `:start [forms]` | evaluates the instructions, or the forms in the list, and returns the value of the last |
| `:start-kb-confirmed`, `:reset-kb-confirmed` | asks first |
| `:reset-kb` | takes facts, slots, clauses and traces back to how they were defined |
| `:select-kb` | makes the knowledge base current, and opens its menu |
| `:run` | opens the menu |
| `:make-yourself-current` | makes the knowledge base current |
| `:kill-kb` | removes it |
| `:kb-name`, `:language` | returns the name or the language |
| `:frames`, `:instances` | returns the names of the frames or of the instances, if the configuration has frames |
| `:describe-kb` | prints how many definitions of each kind there are |
| `:initialize` | does nothing; define a method for your configuration to act before each start |
| `:eval term mode sender` | hands a term to its processor; the mode is `:recall`, `:remember`, `:store` or `:ask`, and the sender a name for the trace |
| `:toggle-system-trace` | switches the trace of the meta-processor, and returns whether it is on |

`babylon::call-kb`, `babylon::start-knowledge-base` and
`babylon::reset-knowledge-base` are functions that send `:select-kb`,
`:start-kb-confirmed` and `:reset-kb-confirmed`.

```lisp
($send library :kb-name)
=> LIBRARY
(send-kb :start-kb '((+ 1 2)))
=> 3
```

---

## Frames

### defframe

**Syntax:** `(defframe name [(supers frame …)] [(slots slot …)])`

Defines a frame. A slot is `name` or `(name value {:property value}*)`. The
properties that BABYLON knows are `:possible-values`, `:ask` and
`:explain-answers`.

**Signals:** an error when a frame in `supers` isn't defined.

```lisp
(defframe item
  (slots (title -) (shelf - :possible-values (:interval 1 40))))
=> ITEM
(defframe book
  (supers item)
  (slots (author unknown)))
=> BOOK
```

### definstance

**Syntax:** `(definstance name of frame [with {slot = value}*])`

Makes an instance, and stores its name in the variable of the same name. Nothing
is evaluated. A list after `=` can hold properties too.

```lisp
(definstance emma of book with title = "Emma" author = austen shelf = 7)
=> EMMA
```

### defbehavior

**Syntax:** `(defbehavior (frame [:before | :after] :message) (parameter …) form …)`

Defines what instances do with a message. In the forms, `self` is the instance.

### $value

**Syntax:** `($value 'slot [:property])`

In a behavior, the value of a slot of `self`. `setf` stores one, without checking
the possible values.

### <-, <--

**Syntax:** `(<- instance slot [:property] [relation value [mode]])`,
`(<- instance :message argument …)`

Reads, compares or sets a slot, or sends a message. The mode is `:recall`, the
default, which compares, or `:remember` or `:store`, which set. The instance and
the arguments of a message are evaluated, and slot, relation and value aren't.

```lisp
(<- emma shelf)
=> 7
(<- emma shelf between (1 10))
=> T
(<- emma shelf = 8 :store)
=> 8
(<- emma :put 'title "Emma, vol. 1")
=> "Emma, vol. 1"
```

### $eval

**Syntax:** `($eval form)`

As the value to compare with, or to store, stands for the value of the form.

### babylon::get-value, babylon::put-value

**Syntax:** `(babylon::get-value instance slot [property])`,
`(babylon::put-value instance slot value [property])`

Read and set a slot, and evaluate all arguments. `get-value` is a place for `setf`.

### define-possible-values-behavior

**Syntax:** `(define-possible-values-behavior (frame :name) (value [arguments]) form)`

Defines a specification for `:possible-values`. The form returns whether the
value is allowed. Written as `(:name argument …)`, the specification passes the
list of arguments as the second parameter.

```lisp
(define-possible-values-behavior (item :at-most) (value limits)
  (<= value (first limits)))
=> (LIBRARY::ITEM :AT-MOST)
(defframe leaflet
  (supers item)
  (slots (pages 2 :possible-values (:at-most 16))))
=> LEAFLET
(definstance leaflet1 of leaflet)
=> LEAFLET1
(list (<- leaflet1 :check-value 'pages 8) (<- leaflet1 :check-value 'pages 20))
=> ((8) NIL)
```

### babylon::define-relation-behavior

**Syntax:** `(babylon::define-relation-behavior (frame relation) (value other) form …)`

Defines a relation between the value of a slot and another value.

### babylon::reset-instance

**Syntax:** `(babylon::reset-instance name)`

Gives an instance the values of its `definstance` form again.
`babylon::reset-instances` takes any number of them.

### babylon::create-instance-of

**Syntax:** `(babylon::create-instance-of frame [initialization])`

Returns a new instance that the knowledge base doesn't list. Both arguments are
evaluated, and the second is a list as in `definstance`, `'(with slot = value)`.

### set-instance-pointer

**Syntax:** `(set-instance-pointer variable instance)`

Makes *variable*, which isn't evaluated, another name of the instance, which is.

### Functions about Frames

| Function | Returns |
|---|---|
| `(is-frame name)`, `(is-instance name)` | whether the name is one |
| `(get-supers frame)`, `(get-all-supers frame)` | the frames that it names in `supers`, or all above it |
| `(get-subframes frame)`, `(get-all-subframes frame)` | the frames right below it, or all |
| `(get-instance-list frame)`, `(get-all-instances frame)` | the names of its own instances, or of those of the frames below it too |
| `(get-instance name)` | the instance itself, to use with `$send` |

### Messages to Instances

| Message | Effect |
|---|---|
| `:get slot [property]` | returns the value |
| `:put slot value [property]` | checks the possible values, and sets the slot |
| `:put-if-satisfied slot value` | the same, if the restrictions allow it; returns whether they do |
| `:set slot value [property]` | sets the slot without checking |
| `:replace slot value [property]` | the same, and puts the value in place of an active value |
| `:get-value-only slot [property]` | returns what is stored, an active value as it is |
| `:remember slot relation value [property]`, `:store slot value [property]` | as the modes of `<-` |
| `:ask slot` | asks the user |
| `:check-value slot value` | returns the value in a list if it is allowed, or else `NIL` |
| `:slots` | returns the names of the slots |
| `:type [frame]` | returns the frame, or whether the instance belongs to that one |
| `:get-properties slot`, `:delete-property slot property` | returns the names of the properties, or removes one |
| `:reset-slots` | sets every slot to `-` |
| `:unparse-instance` | returns the name, the frame, and each slot with its properties |
| `:initialize initialization` | does nothing; define a behavior to act when an instance is made |

```lisp
(<- leaflet1 :unparse-instance)
=> (LEAFLET1 LEAFLET (TITLE :VALUE -) (SHELF :VALUE - :POSSIBLE-VALUES (:INTERVAL 1 40))
    (PAGES :VALUE 2 :POSSIBLE-VALUES (:AT-MOST 16)))
```

### Messages about Frames to a Knowledge Base

| Message | Effect |
|---|---|
| `:describe-frame frame`, `:describe-instance instance` | prints a description |
| `:inspect-frames`, `:inspect-instances` | lets the user choose from a menu, and prints it |
| `:toggle-frcheck` | switches the checks of definitions, and returns whether they are on |

---

## Rules

### defrule-set

**Syntax:** `(defrule-set name [(:variables _variable …)] {(rule-name (junctor term …) (action term …))}*)`

Defines a rule set. The junctors are `$and`, `$or`, `$true`, `$false`, `?and`,
`?or`, `and`, `or` and `babylon::$one-shot`, and the actions `$conclude`,
`$execute` and `$ask`.

```lisp
(defrule-set lending
  (short ($and (emma shelf < 10)) ($conclude (lend it for a week)))
  (long  ($and (emma shelf >= 10)) ($conclude (lend it for a month))))
=> (RULE-SET LENDING DEFINED FOR LIBRARY)
```

### find-implications

**Syntax:** `(find-implications [rule-set [control [condition [bindings]]]])`

Evaluates forward. *control* is `:do-all`, `:do-one`, `:while-all` or
`:while-one`. The condition is a form, and bindings are
`(:bindings (_variable . value) …)`. Returns the last conclusion, or `NIL`.

```lisp
(find-implications 'lending)
=> (LEND IT FOR A WEEK)
```

### babylon::test-hypotheses

**Syntax:** `(babylon::test-hypotheses [number [hypotheses [rule-set [bindings]]]])`

Evaluates backward. *number* says how many hypotheses to verify, 1 by default, or
`:all`. Without a list of them, it takes those of `babylon::hypotheses`. Returns
the list of those verified.

### babylon::obtain

**Syntax:** `(babylon::obtain number pattern [rule-set [bindings]])`

The same for the conclusions in the rule set that match the pattern: by its first
word, by its first two, or as a whole. A word alone stands for the list of it.

```lisp
(obtain :all '(lend it) 'lending)
=> ((LEND IT FOR A WEEK))
```

### babylon::hypotheses

**Syntax:** `(babylon::hypotheses term …)`

Stores the hypotheses for `test-hypotheses`.

### Messages about Rules to a Knowledge Base

`:find-implications`, `:test-hypotheses` and `:obtain` take the arguments of the
functions.

| Message | Effect |
|---|---|
| `:print-true-facts`, `:print-hypotheses-verified` | prints what is known, or what was verified |
| `:list-rule rule rule-set`, `:list-rules` | prints a rule, or lets the user choose |
| `:print-rule`, `:inspect-terms` | shows a rule, or the terms of rules, from menus |
| `:explain-results` | explains the results, from menus |
| `:why-not` | shows why hypotheses could not be verified, where the interface can draw a tree, which a terminal can't |
| `:set-conflict-resolution function` | sets the function `(rules goal processor)` that orders the rules for a goal |
| `:toggle-rule-trace` | switches the trace, and returns whether it is on |
| `:set-rule-trace-mode mode` | `direct` prints the trace, `back` stores it, `comb` does both |
| `:display-rule-trace`, `:display-rules-used`, `:display-rules-tried`, `:display-rules-asking` | prints the stored trace, or a part of it |
| `:mark-all 'show`, `:select-rules-for-tracing` | traces all rules, or those that the user chooses |
| `:set-rule-trace-options` | opens the menu for all of this |

`send-rule` sends a message to the rule processor itself:

```lisp
(send-rule :get-rule-set-names)
=> (LENDING)
(send-rule :get-rule 'lending 'short)
=> (SHORT ($AND (EMMA SHELF < 10)) ($CONCLUDE (LEND IT FOR A WEEK)))
```

---

## Prolog

### defclauses

**Syntax:** `(defclauses [name] {((conclusion) [<- premise …])}*)`

Defines the clauses of the knowledge base, in place of all that it had.
`defrelations` is the same.

### defaxiom-set

**Syntax:** `(defaxiom-set name {((conclusion) [<- premise …])}*)`

Defines a set of clauses that doesn't belong to a knowledge base.

```lisp
(defclauses catalog
  ((about emma marriage))
  ((about walden nature)))
=> CATALOG
(defaxiom-set interests
  ((likes ada nature))
  ((suggest _who _what) <- (likes _who _subject) (about _what _subject)))
=> INTERESTS
(send-kb :add-axiom-set 'interests)
=> INTERESTS
(send-kb :prolog-mult-prove '(suggest ada _what))
=> (((_WHAT . WALDEN)))
```

### babylon::?-

**Syntax:** `(babylon::?- goal …)`

Prints a solution, and asks whether to go on: `;` for the next, `.` or Return
alone to end.

### Messages about Prolog to a Knowledge Base

A goal is a term or a list of terms. The formats are `vars`, `bound` and `form`.

| Message | Effect |
|---|---|
| `:prolog-prove [goal [format]]` | returns the first solution, or, without a goal, the next one of the last goal; `YES` for a goal without variables, and `NIL` when there is none |
| `:prolog-mult-prove goal [number [format]]` | returns a list of the solutions, `T` for a goal without variables, and `NIL` when there is none |
| `:prove-display goal [format]` | prints the solution, and returns `SUCC` or `FAIL`; `*` as the goal means the next one of the last |
| `:prolog-prove-loop goal [number [format]]` | prints as many solutions as *number*, `one` or `all` says, or asks each time |
| `:add-axiom-set name [place [set]]` | uses a clause set; the place is `first`, `last`, or `before` another set |
| `:remove-axiom-set name` | doesn't use it any more |
| `:reset-axiom-sets [name …]` | takes these sets, or all, back to how they were defined |
| `:show-axioms`, `:show-status` | prints the names of the sets, or the settings too |
| `:list-axset set`, `:list-predicate predicate set`, `:list-axioms` | prints clauses; the last one lets the user choose |
| `:toggle-prolog-trace` | switches the trace |
| `:trace-preds predicates` | traces the predicates in the list, or `all` |
| `:set-prolog-trace-mode mode` | `full` or `normal` |
| `:set-prolog-trace-options`, `:show-trace-status` | opens the menu for this, or prints the settings |

`babylon::send-prolog` sends a message to the Prolog processor itself.

### Predicates of the System

| Subject | Predicates |
|---|---|
| Control | `true`, `babylon::fail`, `cut`, `babylon::!`, `and`, `or`, `not`, `once`, `cond`, `call`, `callpred`, `repeat`, `bagof` |
| Terms | `=`, `/=`, `==`, `/==`, `var`, `atom`, `atomic`, `integer` |
| Arithmetic and Lisp | `is`, `=.=`, `=/=`, `<`, `=<`, `>`, `>=`, `lisp` |
| Clauses | `asserta`, `assertz`, `babylon::assume`, `retract`, `abolish`, `clause` |
| Input and output | `write`, `format`, `read` |
| Frames | `frame`, `frame-def`, `has-super`, `instance`, `instance-def`, `has-slot`, `has-property` |
| Rules and free text | `rule-set`, `rule-set-def`, `has-rule`, `free-text` |

[Prolog](prolog.md#predicates-of-the-system) says what each one means.
`false` is exported too, but isn't a predicate.

---

## Constraints

### defconstraint

**Syntax:** `(defconstraint name (:type primitive) (:interface variable …) (:relation element …) [(:condition condition)])`,
`(defconstraint name (:type compound) (:interface variable …) (:constraint-expressions (constraint variable …) …))`

Defines a constraint. An element is `(:tuple (value …))` or
`(:pattern (form …) [:if form])`. The condition is a form, or `:or`, which means
that one of the conditions after `:if` has to hold.

```lisp
(defconstraint fee
  (:type primitive)
  (:interface days cents)
  (:relation (:pattern (days (* 10 days)) :if (constrained-p days))
             (:pattern ((/ cents 10) cents) :if (constrained-p cents)))
  (:condition (not (unconstrained-p days cents))))
=> T
```

### satisfy, satisfied-p

**Syntax:** `(satisfy constraint [:locally | :globally [number]] [:with {variable = value}*])`

A value is an object, `-` or `unconstrained`, `(:one-of value …)`, or a form
that returns a list of values. `satisfy` returns a list of
`(variable value …)`, or `(variable . unconstrained)`, and with `:globally` a
list of such lists. `satisfied-p` returns whether the values fit together.

```lisp
(satisfy fee :with days = 3)
=> ((DAYS 3) (CENTS 30))
(satisfy fee :with cents = 250)
=> ((DAYS 25) (CENTS 250))
(satisfied-p fee :with days = 3 cents = 25)
=> NIL
```

### constrained-p, babylon::unconstrained-p

**Syntax:** `(constrained-p value …)`

Returns true when each of the values is one, or, for the second, when none is.

### defrestriction

**Syntax:** `(defrestriction name [(:guarded-slots …)] [(:protected-slots …)] (:restrictions restriction …))`

Applies constraints to slots. A restriction is `(constraint (instance slot) …)`,
or `(:for-all {variable = instances}* [:if form] (constraint (variable slot) …))`,
where the instances are `(:one-of instance …)` or `(:instance-of frame)`.

### Functions with Menus

`babylon::display-constraint`, `babylon::read-constraint`,
`babylon::satisfy-constraint-locally`, `babylon::satisfy-constraint-globally` and
`babylon::trace-constraints` take no arguments, and let the user choose.

---

## Interface

### say

**Syntax:** `(say control-string argument …)`

Prints as `format` does, to the terminal of the current knowledge base.

### Messages of the Interface to a Knowledge Base

| Message | Effect |
|---|---|
| `:babylon-format control-string argument …` | prints |
| `:babylon-read [characters]` | reads a Lisp object, or one of the characters in the list |
| `:notify string …` | prints lines, the first after `===>` |
| `:confirm string …` | prints them, and returns `:YES` if the user types `e`, and `NIL` if not |
| `:prompt-for-input string` | prints it, and returns the line that the user types |
| `:choose-from-menu items [title]` | returns the value of the item that the user chooses, or `NIL` |
| `:mult-choose-from-menu items [title]` | returns the values of several |

An item is a name, or `(text :value value)`, `(text :funcall function)`,
`(text :eval form)` or `(text :no-select t)`. For several choices, it is
`(value text (t))`.

```lisp
(send-kb :prompt-for-input "Your name")
;; prints:
;; ===> Your name {Ada}
=> "Ada"
(send-kb :mult-choose-from-menu '((red "red" (t)) (blue "blue" (t))) "Covers")
;; prints:
;; ***********************************************************************
;; * MENU:    Covers                                                     *
;; *        1 red                                                        *
;; *        2 blue                                                       *
;; ***********************************************************************
;;   ---> {1 2}
=> (RED BLUE)
```

### The System

`babylon::make-babylon` makes the object that holds the knowledge bases, given
the name of a flavor, `'babylon::normal-babylon`. `babylon::call-babylon` opens
its menu, and `babylon::send-bab` sends it a message.

`babylon::make-babylon-image` saves an image.

### cc-load

**Syntax:** `(cc-load pathname [:recompile flag] [:error flag])`

Loads a file, compiled if there is a compiled one, and compiles it first with
`:recompile`. `samples>kbs>animals` after `babhome^` means the file in the
directory of BABYLON.

---

## Variables

| Variable | Holds |
|---|---|
| `*babylon-version*` | the version, a string |
| `*current-knowledge-base*` | the current knowledge base |
| `babylon::*known-knowledge-bases*` | the names of all of them |
| `babylon::*default-language*` | the language of a new knowledge base, `babylon:english` |
| `babylon::*default-dialog-stream*` | the stream that a new knowledge base talks to, the value of `*terminal-io*` when BABYLON is loaded |
| `babylon::*help-key*`, `babylon::*c-help-key*`, `babylon::*end-key*` | the characters for help and for confirming: `?`, `!` and `e` |

```lisp
*babylon-version*
=> "2.4.2"
(list *help-key* *c-help-key* *end-key*)
=> (#\? #\! #\e)
```

## Mixins

| Part | Mixins |
|---|---|
| Frames | `basic-frame-mixin`, `mini-frame-mixin`, `normal-frame-mixin` |
| Rules | `basic-rule-mixin`, `mini-rule-mixin`, `normal-rule-mixin` |
| Prolog | `basic-prolog-mixin`, `mini-prolog-mixin`, `normal-prolog-mixin` |
| Constraints | `basic-constraint-mixin`, `mini-constraint-mixin`, `normal-constraint-mixin` |
| Lisp and free text | `lisp-mixin`, `free-text-mixin` |
| Interface | `basic-interface-mixin`, `mini-interface-mixin`, `normal-interface-mixin` |
| In every configuration | `meta-processor-core`, `kb-processor-core` |

## Words

These symbols are exported so that definitions in another package can use them:

| Where | Words |
|---|---|
| Languages | `english`, `german` |
| Answers | `yes`, `no`, `unknown`, `help` |
| Frames | `supers`, `slots`, `of`, `with`, `self`, `active-value`, `-` |
| Relations | `=`, `<`, `<=`, `>`, `>=`, `between`, `one-of`, `all-of` |
| Formats of Prolog | `vars`, `bound`, `form`, `status` |
| Constraints | `primitive`, `compound`, `unconstrained` |

---

Copyright &copy; 1984&ndash;2026, the [BABYLON Authors](https://github.com/thephoeron/babylon#authors). Released under the [MIT License](https://github.com/thephoeron/babylon/blob/main/LICENSE).

Back to the [BABYLON User Manual](index.md)

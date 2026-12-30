# Frames

Frames describe the things that a knowledge base is about. A frame is a kind of
thing, and says which slots its instances have. An instance is one such thing,
with values in the slots. Frames inherit slots and behaviors from other frames.

A configuration has frames when its `:procs` name one of the three mixins:

| Mixin | Adds |
|---|---|
| `basic-frame-mixin` | Frames, instances, inheritance, behaviors, and properties of slots |
| `mini-frame-mixin` | Possible values, and menus that help the user to answer |
| `normal-frame-mixin` | Active values |

The examples on this page describe a small harbor:

```lisp
(def-kb-configuration harbor-config
  (:procs normal-frame-mixin normal-prolog-mixin lisp-mixin)
  (:interface normal-interface-mixin))
=> HARBOR-CONFIG
(def-kb-instance harbor harbor-config)
=> HARBOR
```

---

## Defining Frames and Instances

`defframe` takes a name, then the options `supers`, a list of the frames to
inherit from, and `slots`. A slot is a name, or a list of the name, a value to
start with, and properties:

```lisp
(defframe vessel
  (slots (length - :possible-values :number)
         (flag unknown)
         (berth -)))
=> VESSEL
(defframe sailboat
  (supers vessel)
  (slots (masts 1 :possible-values (:interval 1 7))))
=> SAILBOAT
(defframe ferry
  (supers vessel)
  (slots (passengers 0) (flag denmark)))
=> FERRY
```

`definstance` gives some slots a value of their own, after `with`:

```lisp
(definstance albatross of sailboat with length = 12 masts = 2)
=> ALBATROSS
(definstance petrel of sailboat)
=> PETREL
(definstance ferry1 of ferry with length = 140)
=> FERRY1
```

A slot takes its first value from the instance, or from its frame, or from the
nearest frame above that has the slot. `-` stands for a value that isn't known.
`unknown` is a value that every slot accepts, for a user who can't tell.

The names of frames and instances are interned in a package named after the
knowledge base, so that two knowledge bases can each have a `vessel`. That is
why some messages print `HARBOR::VESSEL`.

## Reading a Slot

`<-` sends a message to an instance. With a slot, it returns the value:

```lisp
(<- albatross length)
=> 12
(<- petrel length)
=> -
(<- petrel masts)
=> 1
(<- ferry1 flag)
=> DENMARK
```

With a relation and a value, it compares:

```lisp
(<- albatross length > 10)
=> T
(<- albatross length between (10 15))
=> T
(<- ferry1 flag one-of (denmark sweden))
=> T
(<- petrel length > 10)
=> -
```

The last one is `-`, not `NIL`, since the length isn't known. Lisp takes that
for true, so test for it where it can happen. The relations are:

| Relation | Holds when the value of the slot |
|---|---|
| `=`, `is` | equals the other value, or, if it is a multiple value, contains it |
| `/=` | doesn't |
| `<`, `<=`, `>`, `>=` | compares that way with a number |
| `between` | is a number in the interval, `(low high)`, its ends included |
| `one-of` | equals one of the values in a list |
| `all-of` | is a multiple value that contains each value in a list |

The value to compare with is taken as it stands, with two exceptions. A list that
starts with the name of an instance, or with `self` in a behavior, reads that
one's slot, and `($eval form)` evaluates a Lisp form:

```lisp
(<- ferry1 length > (albatross length))
=> T
(<- ferry1 length = ($eval (* 14 10)))
=> T
```

The name of an instance is a variable whose value is that name, which is why it
needs no quote. So `<-` also takes any other variable or form that returns the
name of an instance. `get-value` evaluates the slot too, and `$send` needs the
instance itself:

```lisp
(let ((ship 'albatross) (slot 'masts))
  (list (<- ship masts) (get-value ship slot)))
=> (2 2)
($send (get-instance 'albatross) :get 'masts)
=> 2
```

## Changing a Slot

There are several ways to set a slot, and they differ in what they check and
return:

| Form | Checks possible values | Returns |
|---|---|---|
| `(<- i slot = value :remember)` | yes | the value, or `NIL` if the slot has it already |
| `(<- i slot = value :store)` | yes | the value |
| `(<- i :put 'slot value)` | yes | the value, or `NIL` if the user gives none |
| `(put-value 'i 'slot value)` | yes | the same as `:put` |
| `(<- i :set 'slot value)` | no | the value |
| `(<- i :replace 'slot value)` | no, and removes an active value | the value |

```lisp
(<- petrel length = 9 :remember)
=> 9
(<- petrel length = 9 :remember)
=> NIL
(<- petrel :put 'length 10)
=> 10
(setf (get-value 'petrel 'length) 11)
=> 11
(<- petrel length)
=> 11
```

`reset-instance` gives an instance the values of its `definstance` form again,
and so does the message `:reset-kb` of the knowledge base for every instance:

```lisp
(reset-instance petrel)
=> PETREL
(<- petrel length)
=> -
```

## Possible Values

The property `:possible-values` says what a slot may hold. BABYLON asks the user
for another value when `:put` gets a wrong one:

```lisp
(<- albatross :put 'masts 9)
;; prints:
;; The value 9 does not satisfy the constraints :INTERVAL  (1 7)
;; for slot MASTS of instance ALBATROSS of frame HARBOR::SAILBOAT.
;; Do you want to give another value ? (Y or N) {y}y
;;
;; New value for ALBATROSS MASTS: {3}
=> 3
(<- albatross :put 'masts 9)
;; prints:
;; The value 9 does not satisfy the constraints :INTERVAL  (1 7)
;; for slot MASTS of instance ALBATROSS of frame HARBOR::SAILBOAT.
;; Do you want to give another value ? (Y or N) {n}n
=> NIL
(<- albatross masts)
=> 3
```

| Specification | Allows |
|---|---|
| `:any` | everything |
| `:number`, `:string`, `:symbol`, `:list` | what the name says |
| `:boolean` | `yes`, `y`, `t`, `no`, `n` and `nil` |
| `(:interval low high)` | the numbers from *low* to *high* |
| `(:one-of value …)` | one of the values |
| `(:some-of value …)` | one of the values, or a multiple value made of them |
| `(:instance-of frame)` | the name of an instance of the frame |
| `(:and spec …)`, `(:or spec …)`, `(:not spec)` | what all, one or none of the others allow |

`-` and `unknown` are always allowed. A multiple value is a list that starts with
`:multiple-value`.

`define-possible-values-behavior` defines a specification of your own for a
frame and those below it. Its body returns true for a value that is allowed:

```lisp
(define-possible-values-behavior (vessel :even) (value)
  (evenp value))
=> (HARBOR::VESSEL :EVEN)
(defframe catamaran
  (supers sailboat)
  (slots (hulls 2 :possible-values :even)))
=> CATAMARAN
(definstance twin of catamaran)
=> TWIN
(<- twin :check-value 'hulls 4)
=> (4)
(<- twin :check-value 'hulls 3)
=> NIL
```

`:check-value` returns the value in a list, or `NIL` if it isn't allowed.

The values in `defframe` and `definstance` aren't checked unless you ask for it.
Send `:toggle-frcheck` to the knowledge base before you define the frames, and
BABYLON checks the form of each definition and the values in it:

```lisp
(send-kb :toggle-frcheck)
=> T
(definstance odd of sailboat with masts = 12)
;; signals:
;; The value 12 does not satisfy the constraints :INTERVAL  (1 7)
;; for slot MASTS of instance ODD of frame HARBOR::SAILBOAT.
(send-kb :toggle-frcheck)
=> NIL
```

## Asking for a Value

`:ask` asks the user for a slot. The property `:ask` holds the question, a list
of a control string for `format` and its arguments, in which `o` stands for the
instance. `:explain-answers` explains the possible answers:

```lisp
(defframe visitor
  (supers vessel)
  (slots (cargo - :possible-values (:one-of fish timber none)
                  :ask ("~%What does ~A carry? " o)
                  :explain-answers ((fish "~%Fresh or frozen.")
                                    (timber "~%Logs and boards.")))))
=> VISITOR
(definstance merlin of visitor)
=> MERLIN
(<- merlin :ask 'cargo)
;; prints:
;; What does MERLIN carry? {fish}
=> FISH
(<- merlin cargo)
=> FISH
```

Without `:ask`, the question is a standard one. An answer that isn't allowed, or
`!`, brings up a menu of the values, if they are listed:

```lisp
(<- petrel :ask 'length)
;; prints:
;;    What's the value of LENGTH of PETREL: {long}
;; The value is expected to satisfy the restriction :NUMBER
;; For explanations enter ?
;;    What's the value of LENGTH of PETREL: {9}
=> 9
(<- merlin :ask 'cargo)
;; prints:
;; What does MERLIN carry? {gold}
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:    Choose one of:                                            *
;; *        1  EXPLAIN                                                   *
;; *                                                                     *
;; *        3 FISH                                                       *
;; *        4 TIMBER                                                     *
;; *        5 NONE                                                       *
;; ***********************************************************************
;;   --->   {4}TIMBER
=> TIMBER
```

Rules and Prolog ask in the same way when they need a slot whose value is `-`.

## Behaviors

A behavior is what an instance does when it gets a message. `defbehavior` takes
the frame and the name of the message, a keyword, then a lambda list and a body.
In the body, `self` is the instance, and `($value 'slot)` a place that holds the
value of a slot:

```lisp
(defbehavior (vessel :moor) (place)
  (setf ($value 'berth) place)
  (say "~%The ship from ~A is at berth ~A." (<- self :get 'flag) ($value 'berth))
  place)
=> (VESSEL :MOOR)
(<- ferry1 :moor 4)
;; prints:
;; The ship from DENMARK is at berth 4.
=> 4
(<- ferry1 berth)
=> 4
```

`(setf ($value 'slot) value)` doesn't check the possible values. The arguments
after a message are evaluated, unlike those after a slot. `say` prints like
`format`, to the terminal of the knowledge base.

A frame can add to a behavior that it inherits. `:before` and `:after` run
around the inherited one, whose value is returned:

```lisp
(defbehavior (ferry :before :moor) (place)
  (say "~%Clear berth ~A for a ferry." place))
=> (FERRY :BEFORE :MOOR)
(<- ferry1 :moor 5)
;; prints:
;; Clear berth 5 for a ferry.
;; The ship from DENMARK is at berth 5.
=> 5
```

Messages that every instance knows, such as `:get`, `:put`, `:slots`, `:type`
and `:ask`, are listed in the [API Reference](api-reference.md#messages-to-instances).

```lisp
(<- albatross :slots)
=> (LENGTH FLAG BERTH MASTS)
(<- albatross :type)
=> SAILBOAT
(<- albatross :type 'vessel)
=> T
```

## Relations of Your Own

`define-relation-behavior` adds a relation for `<-` and for rules. It gets the
value of the slot and the value to compare with:

```lisp
(define-relation-behavior (vessel twice) (value other)
  (= value (* 2 other)))
=> (HARBOR::VESSEL TWICE)
(<- ferry1 length twice 70)
=> T
```

## Properties of a Slot

Besides its value, a slot can have any number of properties, each named by a
keyword. Everything above works for them too, with the property after the slot:

```lisp
(<- albatross length :unit = metre :remember)
=> METRE
(<- albatross length :unit)
=> METRE
(<- albatross :put 'length "measured in 2025" :note)
=> "measured in 2025"
(<- albatross :get-properties 'length)
=> (:VALUE :NOTE :UNIT :POSSIBLE-VALUES)
```

## Active Values

An active value computes something whenever the slot is read or set. It is written
`(active-value value get-behavior put-behavior)`. Each behavior gets four
arguments: the value, the whole active value, the name of the property, and the
slot. What it returns is the value that is read or stored. Setting such a slot
returns the whole active value:

```lisp
(defframe tank
  (slots (litres (active-value 0 nil :only-positive))))
=> TANK
(defbehavior (tank :only-positive) (value active-value property slot)
  (declare (ignore active-value property slot))
  (max value 0))
=> (TANK :ONLY-POSITIVE)
(definstance tank1 of tank)
=> TANK1
(<- tank1 :put 'litres 50)
=> (ACTIVE-VALUE 50 :DEFAULT-GET-BEHAVIOR :ONLY-POSITIVE)
(<- tank1 litres)
=> 50
(progn (<- tank1 :put 'litres -5) (<- tank1 litres))
=> 0
```

`nil` in place of a behavior means that nothing special happens. These are ready
to use:

| Behavior | Position | Effect |
|---|---|---|
| `:first-fetch` | get | evaluates the value at the first read, and puts the result in its place |
| `:get-indirect` | get | reads another slot; the value is `(instance slot)` |
| `:put-indirect` | put | sets that slot |
| `:no-update-permitted` | put | signals an error |

```lisp
(defframe log-entry
  (slots (number (active-value (+ 20 6) :first-fetch))
         (place (active-value (ferry1 berth) :get-indirect :put-indirect))
         (author (active-value harbormaster nil :no-update-permitted))))
=> LOG-ENTRY
(definstance entry1 of log-entry)
=> ENTRY1
(<- entry1 number)
=> 26
(<- entry1 place)
=> 5
(progn (<- entry1 :put 'place 7) (<- ferry1 berth))
=> 7
(<- entry1 :put 'author 'nobody)
;; signals:
;; You are trying to update the AUTHOR :VALUE of ENTRY1 with NOBODY,
;; but no update is permitted.
```

## Instances without a Name

`create-instance-of` returns an instance that the knowledge base doesn't list.
Use `$send` to talk to it:

```lisp
(let ((dinghy (create-instance-of 'sailboat '(with length = 3))))
  ($send dinghy :get 'length))
=> 3
```

`set-instance-pointer` gives a second name to an instance. Rules can then speak
of the one that is being dealt with, whichever it is:

```lisp
(set-instance-pointer current-vessel 'ferry1)
=> CURRENT-VESSEL
(<- current-vessel length)
=> 140
```

## Asking about Frames

```lisp
(is-frame 'sailboat)
=> T
(is-instance 'albatross)
=> T
(get-supers 'catamaran)
=> (SAILBOAT)
(get-all-supers 'catamaran)
=> (VESSEL SAILBOAT)
(get-subframes 'sailboat)
=> (CATAMARAN)
(get-instance-list 'catamaran)
=> (TWIN)
(get-all-instances 'ferry)
=> (FERRY1)
```

The names of instances come in the order of their definition. `:describe-frame` and
`:describe-instance` print a description:

```lisp
(send-kb :describe-frame 'ferry)
;; prints:
;; Frame: FERRY
;; Slots: PASSENGERS FLAG
;; Supers: VESSEL
;; Behaviors:  :BEFORE  :MOOR
;; Instances: FERRY1
=> NIL
(send-kb :describe-instance 'ferry1)
;; prints:
;; Instance: FERRY1 of Frame: FERRY
;; Slot: LENGTH
;;       :VALUE 140
;;       :POSSIBLE-VALUES :NUMBER
;; Slot: FLAG
;;       :VALUE DENMARK
;; Slot: BERTH
;;       :VALUE 7
;; Slot: PASSENGERS
;;       :VALUE 0
=> NIL
```

## Frames in Rules, Prolog and Constraints

A term of a rule reads like the arguments of `<-`: `(ferry1 length > 100)`. The
page on [rules](rules.md#terms) has the details. Prolog sees frames as relations:

```lisp
(send-kb :prolog-mult-prove '(ferry _which))
=> (((_WHICH . FERRY1)))
(send-kb :prolog-mult-prove '(masts albatross _number))
=> (((_NUMBER . 3)))
(send-kb :prolog-mult-prove '(has-super sailboat _frame))
=> (((_FRAME . VESSEL)))
```

See [Prolog](prolog.md#frames-in-prolog) for all of them, and
[Constraints](constraints.md#restrictions-on-slots) for relations between slots
that have to hold.

## Mistakes

A frame or an instance that isn't defined is an error:

```lisp
(definstance x of submarine)
;; signals:
;; SUBMARINE is not the name of a known frame of knowledge base HARBOR.
(<- 'nobody length)
;; signals:
;; NOBODY is not the name
;; of a known instance of knowledge base HARBOR.
```

## Known Defects

- `definstance` takes any word in place of `of`.
- `(send-fp :print)` prints the frames and instances of a knowledge base, but
  leaves the behaviors out.
- Defining a behavior again changes the list that `defbehavior` stored the first
  time. Compiled code holds that list as a constant.
- An expected value with a tilde in it garbles the help for a question, or
  stops it.

---

Copyright &copy; 1984&ndash;2026, the [BABYLON Authors](https://github.com/thephoeron/babylon#authors). Released under the [MIT License](https://github.com/thephoeron/babylon/blob/main/LICENSE).

Back to the [BABYLON User Manual](index.md)

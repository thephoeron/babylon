# Free Text

Free text is the simplest way to state a fact: any list of words, such as
`(it has feathers)`. BABYLON doesn't look into it. Two texts are the same fact
when they are equal as lists. A configuration has free text when its `:procs`
name `free-text-mixin`, as the last of them, since it takes every term that no
other processor knows:

```lisp
(def-kb-configuration bird-config
  (:procs normal-rule-mixin normal-prolog-mixin lisp-mixin free-text-mixin)
  (:interface normal-interface-mixin))
=> BIRD-CONFIG
(def-kb-instance birds bird-config)
=> BIRDS
(defrule-set identify
  (r1 (?and (it swims) (not (it can fly)))
      ($conclude (maybe a penguin)))
  (r2 (?and (it swims) (it can fly))
      ($conclude (maybe a duck))))
=> (RULE-SET IDENTIFY DEFINED FOR BIRDS)
```

---

## Asking the User

When a rule or a clause needs a fact that isn't known, BABYLON asks for it. The
user can type:

| Answer | The fact is |
|---|---|
| `yes` or `y` | true |
| `no` or `n` | false |
| `unknown` | taken for false |
| `?` or `help` | not decided yet: BABYLON explains why it asks, or offers more help, and asks again |

Any other answer brings up a menu to choose from:

```lisp
(find-implications 'identify)
;; prints:
;;      Is this true: IT SWIMS {perhaps}
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:    Choose one of :                                           *
;; *          Expected answer: Yes                                       *
;; *                                                                     *
;; *        3  Yes                                                       *
;; *        4  No                                                        *
;; *                                                                     *
;; *        6  -- Help --                                                *
;; ***********************************************************************
;;   --->   {3}yes
;;      Is this true: IT CAN FLY {no}
=> (MAYBE A PENGUIN)
```

The answers stay until the knowledge base is reset, so that nothing is asked
twice:

```lisp
(find-implications 'identify)
=> NIL
(send-kb :print-true-facts)
;; prints:
;; following assertions are true:
;;    (MAYBE A PENGUIN)
;;    (IT SWIMS)
=> NIL
```

## Stating Facts

Rules add facts with `$conclude` and `$ask`. From Lisp, `:eval` hands a term to
the processor that knows it, with a mode, and the name of the sender for the
trace:

```lisp
(send-kb :eval '(it is black and white) :recall 'me)
=> -
(send-kb :eval '(it is black and white) :remember 'me)
=> (IT IS BLACK AND WHITE)
(send-kb :eval '(it is black and white) :recall 'me)
=> T
```

`:recall` returns `T`, `NIL`, or `-` for a fact that isn't known. `:remember`
stores a fact as true, and returns `NIL` if it was known already. `:store` does
the same, and always returns the fact. The modes work for slots in the same way,
as in `(patient soil = wet)`.

## Finding Facts

In Prolog, a goal with variables matches the facts that are true, and
`(free-text fact)` those that are false too:

```lisp
(send-kb :prolog-mult-prove '(it _verb))
=> (((_VERB . SWIMS)))
(send-kb :prolog-mult-prove '(it can _verb))
=> NIL
(send-kb :prolog-mult-prove '(free-text (it can _verb)))
=> (((_VERB . FLY)))
```

The first word has to be given in the goal, since the facts are found by it. See
[Rules and Free Text in Prolog](prolog.md#rules-and-free-text-in-prolog).

## Choosing the Words

- A text that begins with the name of a Lisp function or macro is taken for a
  Lisp form when `lisp-mixin` is in the configuration, which it usually is.
  `(open the valve)` or `(time is short)` would be evaluated. Begin with
  another word.
- A text that begins with the name of an instance, or of a predicate of Prolog,
  is taken for a term about that one.
- A slip in the wording makes another fact. When many facts share a form, as in
  `(it has feathers)` and `(it has claws)`, a [frame](frames.md) with slots and
  possible values says more, and catches mistakes.

---

Copyright &copy; 1984&ndash;2026, the [BABYLON Authors](https://github.com/thephoeron/babylon#authors). Released under the [MIT License](https://github.com/thephoeron/babylon/blob/main/LICENSE).

Back to the [BABYLON User Manual](index.md)

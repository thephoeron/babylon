# The Terminal Interface

A knowledge base talks to its user through the interface that its configuration
names. BABYLON has one for terminals, in three versions:

| Mixin | Adds |
|---|---|
| `basic-interface-mixin` | Questions, menus and traces, as text |
| `mini-interface-mixin` | The command menu of a knowledge base |
| `normal-interface-mixin` | Nothing more on a terminal; it is the one to use, and the place for extensions |

The examples on this page are about a lamp that stays dark:

```lisp
(def-kb-configuration lamp-config
  (:procs normal-rule-mixin normal-frame-mixin normal-prolog-mixin
          normal-constraint-mixin lisp-mixin free-text-mixin)
  (:interface normal-interface-mixin))
=> LAMP-CONFIG
(def-kb-instance lamp-doctor lamp-config)
=> LAMP-DOCTOR
(defframe lamp
  (slots (switch - :possible-values (:one-of on off)
                 :explain-answers ((on "~%The lever points up.")
                                   (off "~%The lever points down.")))))
=> LAMP
(definstance lamp1 of lamp)
=> LAMP1
(defrule-set diagnosis
  (power ($and (lamp1 switch = on) (other lamps are dark))
         ($conclude (check the fuse)))
  (bulb  ($and (lamp1 switch = on) (not (other lamps are dark)))
         ($conclude (change the bulb))))
=> (RULE-SET DIAGNOSIS DEFINED FOR LAMP-DOCTOR)
(instructions
  (test-hypotheses 1 '((check the fuse) (change the bulb)) 'diagnosis)
  (send-kb :print-hypotheses-verified))
=> (INSTRUCTIONS DEFINED FOR LAMP-DOCTOR)
```

---

## Menus

A menu is a list of numbered lines. Type the number, or `0` for no selection.
Lines without a number are headings. Some menus let you choose several lines:
type their numbers in one line, with spaces between them.

## The Command Menu

`:run` opens the menu of a knowledge base, and `:select-kb` makes the knowledge
base current first. The menu comes back after each command until you choose
*Exit*:

```lisp
(send-kb :select-kb)
;; prints:
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:                                                              *
;; *           KB Operations                                             *
;; *        2  Start Current KB                                          *
;; *        3  Reset Current KB                                          *
;; *        4  Toggle System Trace                                       *
;; *                                                                     *
;; *        6  Describe Current KB                                       *
;; *        7  Suspend                                                   *
;; *        8  Exit                                                      *
;; *        9  Object Operations                                         *
;; *        10  Constraint Operations                                    *
;; *        11  Rule Operations                                          *
;; *        12  Clause Operations                                        *
;; *          ------------------------                                   *
;; *        14  Submenu                                                  *
;; *          ------------------------                                   *
;; ***********************************************************************
;;   --->   {6}
;;
;; ****** State of Knowledge Base LAMP-DOCTOR ******
;;
;; - Number of RULE SETS:                1
;;   - Number of RULES in rule set
;;     DIAGNOSIS                         2
;; - Total number of RULES:              2
;; - Number of FRAMES:                   1
;; - Number of INSTANCES:                1
;; - Number of CLAUSES:                  0
;; - Number of PRIMITIVE CONSTRAINTS:    0
;; - Number of CONSTRAINT NETS:          0
;; - Number of RESTRICTION NETS:         0
;;
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:                                                              *
;; *           KB Operations                                             *
;; *        2  Start Current KB                                          *
;; *        3  Reset Current KB                                          *
;; *        4  Toggle System Trace                                       *
;; *                                                                     *
;; *        6  Describe Current KB                                       *
;; *        7  Suspend                                                   *
;; *        8  Exit                                                      *
;; *        9  Object Operations                                         *
;; *        10  Constraint Operations                                    *
;; *        11  Rule Operations                                          *
;; *        12  Clause Operations                                        *
;; *          ------------------------                                   *
;; *        14  Submenu                                                  *
;; *          ------------------------                                   *
;; ***********************************************************************
;;   --->   {8}
=> :EXIT
```

| Command | Message |
|---|---|
| Start Current KB | `:start-kb-confirmed` |
| Reset Current KB | `:reset-kb-confirmed` |
| Toggle System Trace | `:toggle-system-trace` |
| Describe Current KB | `:describe-kb` |
| Suspend | waits until you type `e` |
| Object, Constraint, Rule and Clause Operations | opens a part of the menu for that formalism, below the others |
| Submenu | closes that part again |

Every command is a message, so `send-kb` does the same without the menu.
Before it starts or resets a knowledge base, the menu asks. Type `e` to go
ahead, and anything else to leave it:

```lisp
(send-kb :start-kb-confirmed)
;; prints:
;; ===>  Start LAMP-DOCTOR
;;       System Trace OFF
;;       Rule Trace OFF
;;       Prolog Trace OFF
;;       Consat Trace OFF
;;
;;      [Type e to confirm]  {e}
;;
;;           ******  STARTING LAMP-DOCTOR  ******
;;
;;
;;    What's the value of SWITCH of LAMP1: {on}
;;      Is this true: OTHER LAMPS ARE DARK {no}
;;
;; hypotheses verified:
;;    (CHANGE THE BULB)
=> NIL
```

## Getting Help with a Question

Type `?` at any question. For a slot, it offers the explanations of the answers
in `:explain-answers`, and *CONTEXT*, which explains why the question is put.
Here the user looks at one explanation, then at the context, and then answers:

```lisp
(send-kb :reset-kb)
=> T
(send-kb :start-kb)
;; prints:
;;    What's the value of SWITCH of LAMP1: {?}
;; ***********************************************************************
;; * MENU:     Show Explanations on                                      *
;; *        1 CONTEXT                                                    *
;; *                                                                     *
;; *        2  ON                                                        *
;; *        3  OFF                                                       *
;; ***********************************************************************
;;   ---> {2}
;; The lever points up.
;;    What's the value of SWITCH of LAMP1: {?}
;; ***********************************************************************
;; * MENU:     Show Explanations on                                      *
;; *        1 CONTEXT                                                    *
;; *                                                                     *
;; *        2  ON                                                        *
;; *        3  OFF                                                       *
;; ***********************************************************************
;;   ---> {1}
;;
;;  Now I am evaluating rule DIAGNOSIS POWER.
;;  If (LAMP1 SWITCH = ON) is true,
;;  $AND (OTHER LAMPS ARE DARK) is true
;;  then I can $CONCLUDE
;;  (CHECK THE FUSE)
;; ===> [Type e to continue]  {e}
;;    What's the value of SWITCH of LAMP1: {on}
;;      Is this true: OTHER LAMPS ARE DARK {no}
;;
;; hypotheses verified:
;;    (CHANGE THE BULB)
=> NIL
```

For free text, `?` goes to the context at once.

## Explaining the Results

`:explain-results` lists the results and opens a menu. *How ?* explains the
results, *How all ?* explains what turned out false as well, and *Print Rule*
shows a rule:

```lisp
(send-kb :reset-kb)
=> T
(send-kb :start-kb)
;; prints:
;;    What's the value of SWITCH of LAMP1: {on}
;;      Is this true: OTHER LAMPS ARE DARK {no}
;;
;; hypotheses verified:
;;    (CHANGE THE BULB)
=> NIL
(send-kb :explain-results)
;; prints:
;;  The results are :
;;  1 (CHANGE THE BULB)
;;  2 (LAMP1 SWITCH = ON)
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:   further explanations                                       *
;; *        1  No.                                                       *
;; *        2  How ?                                                     *
;; *        3  How all ?                                                 *
;; *        4  Print Rule                                                *
;; ***********************************************************************
;;   --->   {3}
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:   How which fact ?                                           *
;; *        1  ****  E X I T ****                                        *
;; *                                                                     *
;; *        3 (CHANGE THE BULB)                                          *
;; *        4 (CHECK THE FUSE)                                           *
;; *        5 (OTHER LAMPS ARE DARK)                                     *
;; *        6 (LAMP1 SWITCH = ON)                                        *
;; ***********************************************************************
;;   --->   {5}
;;  You said that (OTHER LAMPS ARE DARK) is false.
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:   How which fact ?                                           *
;; *        1  ****  E X I T ****                                        *
;; *                                                                     *
;; *        3 (CHANGE THE BULB)                                          *
;; *        4 (CHECK THE FUSE)                                           *
;; *        5 (OTHER LAMPS ARE DARK)                                     *
;; *        6 (LAMP1 SWITCH = ON)                                        *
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

## Tracing

Each part has a trace of its own, and all of them print to the terminal:

| Message | Traces |
|---|---|
| `:toggle-system-trace` | which processor sends each term, and which gets it |
| `:toggle-rule-trace` | the rules that are tried, and what they conclude |
| `:toggle-prolog-trace` | the goals of Prolog |
| the function `trace-constraints` | the constraints that you choose |

```lisp
(send-kb :toggle-system-trace)
=> T
(send-kb :eval '(lamp1 switch = on) :recall 'me)
;; prints:
;;  META <- ME: :RECALL (LAMP1 SWITCH = ON)
;;  META -> FRAME :RECALL  (LAMP1 SWITCH = ON)
=> T
(send-kb :toggle-system-trace)
=> NIL
```

A rule trace can also be collected in the background and looked at later:

```lisp
(send-kb :toggle-rule-trace)
=> T
(send-kb :set-rule-trace-mode 'back)
=> BACK
(find-implications 'diagnosis)
=> NIL
(send-kb :display-rules-used)
;; prints:
;;  -> Rule [DIAGNOSIS BULB] $CONCLUDEs (CHANGE THE BULB).
=> T
(send-kb :display-rules-tried)
;; prints:
;;  -> Trying Rule [DIAGNOSIS POWER] FORWARD
;;  -> Trying Rule [DIAGNOSIS BULB] FORWARD
=> T
(progn (send-kb :set-rule-trace-mode 'direct) (send-kb :toggle-rule-trace))
=> NIL
```

`:set-rule-trace-options` opens a menu with these choices, and with one for the
rules to trace.

## Several Knowledge Bases

`make-babylon` makes the system itself, whose menu selects, loads and removes
knowledge bases. `call-babylon` opens that menu:

```lisp
(progn (make-babylon 'normal-babylon) (call-babylon))
;; prints:
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:                                                              *
;; *           Global Operations                                         *
;; *        2  Status                                                    *
;; *        3  Select Current KB                                         *
;; *        4  Select any KB                                             *
;; *        5  Load any File                                             *
;; *        6  Kill any KB                                               *
;; *        7  Exit                                                      *
;; ***********************************************************************
;;   --->   {2}
;; ===> Current KB: LAMP-DOCTOR
;;
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:                                                              *
;; *           Global Operations                                         *
;; *        2  Status                                                    *
;; *        3  Select Current KB                                         *
;; *        4  Select any KB                                             *
;; *        5  Load any File                                             *
;; *        6  Kill any KB                                               *
;; *        7  Exit                                                      *
;; ***********************************************************************
;;   --->   {7}
=> :EXIT
```

*Select any KB* opens the menu of the knowledge base that you choose, and
*Exit* leaves each menu.

## Printing from a Knowledge Base

`say` prints to the terminal of the current knowledge base with the control
strings of `format`, and the message `:babylon-format` does the same. `:confirm`
and `:choose-from-menu` ask the user something:

```lisp
(say "~%The switch is ~A." (<- lamp1 switch))
;; prints:
;; The switch is ON.
=> NIL
(send-kb :confirm "Replace the bulb")
;; prints:
;; ===> Replace the bulb
;;      [Type e to confirm]  {e}
=> :YES
(send-kb :choose-from-menu '(("LED" :value led) ("Halogen" :value halogen)) " Which bulb ")
;; prints:
;; ***********************************************************************
;; *        0 no selection                                               *
;; *  MENU:    Which bulb                                                *
;; *        1 LED                                                        *
;; *        2 Halogen                                                    *
;; ***********************************************************************
;;   --->   {1}
=> LED
```

## English and German

BABYLON speaks English and German. English is the default, and the option
`:language` of a knowledge base chooses:

```lisp
(def-kb-configuration lampen-config
  (:procs normal-rule-mixin normal-frame-mixin lisp-mixin free-text-mixin)
  (:interface normal-interface-mixin))
=> LAMPEN-CONFIG
(def-kb-instance lampen-doktor lampen-config :language 'german)
=> LAMPEN-DOKTOR
(send-kb :describe-kb)
;; prints:
;; ****** Status der Wissensbasis LAMPEN-DOKTOR ******
;;
;; - Anzahl der REGELMENGEN:             0
;; - Anzahl der FRAMES:                  0
;; - Anzahl der INSTANZEN:               0
=> LAMPEN-DOKTOR
```

The answers are `ja` and `nein` then.

## Keys

Three characters have a meaning when they are typed at a question. They are the
values of variables, which you can set:

| Variable | Value | Meaning |
|---|---|---|
| `*help-key*` | `?` | explains the question |
| `*c-help-key*` | `!` | shows what is expected, or a menu of the values |
| `*end-key*` | `e` | confirms, or goes on |

## Images

`(make-babylon-image)` saves an image that starts with BABYLON loaded, on the
Lisps that the [README](https://github.com/thephoeron/babylon#supported-platforms)
names. Saving ends most of them.

## Known Defects

- In German, one entry of the menu with the options for tracing rules sends a
  message that doesn't exist, and `:describe-kb` stops with an error when the
  configuration has `normal-constraint-mixin`.
- The word *restriction* is misspelled in what `:describe-kb` prints.

---

Copyright &copy; 1984&ndash;2026, the [BABYLON Authors](https://github.com/thephoeron/babylon#authors). Released under the [MIT License](https://github.com/thephoeron/babylon/blob/main/LICENSE).

Back to the [BABYLON User Manual](index.md)

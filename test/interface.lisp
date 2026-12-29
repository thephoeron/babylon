;;;; test/interface.lisp -- the package and the systems.

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

(in-package #:babylon/test)

(defparameter *exports*
  '("$AND" "$ASK" "$CONCLUDE" "$EVAL" "$EXECUTE" "$FALSE" "$OR" "$SEND"
    "$TRUE" "$VALUE" "*BABYLON-VERSION*" "*CURRENT-KNOWLEDGE-BASE*" "-" "/="
    "/==" "<" "<-" "<--" "<=" "=" "=.=" "=/=" "=<" "==" ">" ">=" "?AND" "?OR"
    "ABOLISH" "ACTIVE-VALUE" "ALL-OF" "AND" "ASSERTA" "ASSERTZ" "ATOM"
    "ATOMIC" "BAGOF" "BASIC-CONSTRAINT-MIXIN" "BASIC-FRAME-MIXIN"
    "BASIC-INTERFACE-MIXIN" "BASIC-PROLOG-MIXIN" "BASIC-RULE-MIXIN" "BETWEEN"
    "BOUND" "CALL" "CALLPRED" "CC-LOAD" "CLAUSE" "COMPOUND" "CONSTRAINED-P"
    "CUT" "DEF-KB-CONFIGURATION" "DEF-KB-INSTANCE" "DEFAXIOM-SET"
    "DEFBEHAVIOR" "DEFCLAUSES" "DEFCONSTRAINT" "DEFFRAME"
    "DEFINE-POSSIBLE-VALUES-BEHAVIOR" "DEFINSTANCE" "DEFRELATIONS"
    "DEFRESTRICTION" "DEFRULE-SET" "ENGLISH" "FALSE" "FIND-IMPLICATIONS"
    "FORM" "FORMAT" "FRAME" "FRAME-DEF" "FREE-TEXT" "FREE-TEXT-MIXIN"
    "GERMAN" "GET-ALL-INSTANCES" "GET-ALL-SUBFRAMES" "GET-ALL-SUPERS"
    "GET-INSTANCE" "GET-INSTANCE-LIST" "GET-SUBFRAMES" "GET-SUPERS"
    "HAS-PROPERTY" "HAS-RULE" "HAS-SLOT" "HAS-SUPER" "HELP" "INSTANCE"
    "INSTANCE-DEF" "INSTRUCTIONS" "INTEGER" "IS" "IS-FRAME" "IS-INSTANCE"
    "KB-PROCESSOR-CORE" "LEXPR-$SEND" "LISP" "LISP-MIXIN"
    "META-PROCESSOR-CORE" "MINI-CONSTRAINT-MIXIN" "MINI-FRAME-MIXIN"
    "MINI-INTERFACE-MIXIN" "MINI-PROLOG-MIXIN" "MINI-RULE-MIXIN" "NO"
    "NORMAL-CONSTRAINT-MIXIN" "NORMAL-FRAME-MIXIN" "NORMAL-INTERFACE-MIXIN"
    "NORMAL-PROLOG-MIXIN" "NORMAL-RULE-MIXIN" "NOT" "OF" "ONCE" "ONE-OF" "OR"
    "PRIMITIVE" "READ" "REPEAT" "RETRACT" "RULE-SET" "RULE-SET-DEF"
    "SATISFIED-P" "SATISFY" "SAY" "SELF" "SEND-CURRENT-KNOWLEDGE-BASE"
    "SEND-KB" "SEND-RULE" "SET-INSTANCE-POINTER" "SLOTS" "STATUS" "SUPERS"
    "TRUE" "UNCONSTRAINED" "UNKNOWN" "VAR" "VARS" "WITH" "WRITE" "YES")
  "The names that BABYLON 2.4.0 exports.")

(deftest exports-of-the-package
    (:suite interface
     :claim "each name that version 2.4.0 exports is external in BABYLON")
  (dolist (name *exports*)
    (expect (eq :external (nth-value 1 (find-symbol name "BABYLON"))) name)))

(defun symbols-of (tree)
  "The symbols in TREE."
  (cond ((null tree) '())
        ((symbolp tree) (list tree))
        ((consp tree) (union (symbols-of (car tree)) (symbols-of (cdr tree))))
        (t '())))

(defun transcribed-symbols ()
  "The symbols that the forms of the transcripts use."
  (let ((symbols '()))
    (dolist (file (directory (merge-pathnames "test/transcripts/*.txt" *root*)) symbols)
      (dolist (text (steps (lines-of file)))
        (setf symbols (union symbols (symbols-of (call-in-babylon
                                                  (lambda () (parse-step text))))))))))

(defparameter *exports-without-a-use*
  '("YES" "UNKNOWN" "HELP" "READ" "CC-LOAD" "*BABYLON-VERSION*")
  "Exported names that no transcript uses: three answers,
which the transcripts give as text, and three names that other tests use.")

(deftest exports-in-use
    (:suite interface
     :claim "a transcript shows each exported name at work, apart from those listed as an exception")
  (let ((used (transcribed-symbols)))
    (dolist (name *exports*)
      (expect (or (member name *exports-without-a-use* :test #'string=)
                  (member (find-symbol name "BABYLON") used))
              name))))

(deftest version
    (:suite interface
     :claim "*BABYLON-VERSION* is the version of the system")
  (expect-equal (asdf:component-version (asdf:find-system "babylon"))
                babylon:*babylon-version*))

(deftest a-knowledge-base-needs-a-configuration
    (:suite interface
     :claim "a configuration makes a flavor of the mixins it names, and a knowledge base is an instance of it")
  (expect-equal '(t t nil)
                (small "(list (flavor-typep small 'smallc) (flavor-typep small 'normal-rule-mixin)
                              (flavor-typep small 'normal-constraint-mixin))")))

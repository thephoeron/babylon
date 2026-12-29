;;;; test/mistakes.lisp -- what BABYLON says to a mistake.

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

(in-package #:babylon/test)

(defun complaint (text &rest answers)
  "The words of the error that stops the forms in TEXT, after those that BABYLON
printed before; or :NONE when nothing stops them."
  (let ((printed "") (message nil))
    (call-in-babylon
     (lambda ()
       (handler-case (apply #'evaluate text answers)
         (error (condition)
           (setf message (handler-case (princ-to-string condition) (error () "unprintable"))))
         (:no-error (value text)
           (declare (ignore value))
           (setf printed text)))))
    (if message (words message) (list :none printed))))

(defun small-complaint (text &rest answers)
  "The complaint about TEXT in the small knowledge base, with frames checked."
  (apply #'complaint (concatenate 'string *small-kb* "(send-kb :toggle-frcheck)" text) answers))

(defparameter *mistakes*
  '(;; Frames
    ("(defframe f slots)" . "Wrong frame specification for frame F.")
    ("(defframe f (slots a) (methods b))" . "Wrong frame specification for frame F.")
    ("(defframe f (supers (thing)) (slots a))" . "wrong supers specification in frame F.")
    ("(defframe f (slots (a 1 :x)))" . "wrong slot specification in frame F.")
    ("(defframe f (supers nobody) (slots a))" . "NOBODY is not the name of a known frame")
    ("(defbehavior (nobody :go) () 1)" . "NOBODY is not the name of a known frame")
    ("(get-supers 'nobody)" . "NOBODY is not the name of a known frame")
    ("(get-instance 'nobody)" . "NOBODY is not the name of a known instance")
    ("(definstance i of nobody)" . "NOBODY is not the name of a known frame")
    ("(definstance i of thing and x)" . "wrong instance definition.")
    ("(definstance i of thing with x is 2)" . "X: wrong slot initialization in")
    ("(definstance i of thing with y = 2)" . "Y is not a slot of instance I")
    ("(defframe f (slots (a 1 :possible-values (:one-of 2 3)))) (definstance i of f)"
     . "The value 1 does not satisfy the constraints :ONE-OF (2 3)")
    ("(defframe f (slots (a 2 :possible-values (:one-of 2 3)))) (definstance i of f with a = 4)"
     . "The value 4 does not satisfy the constraints :ONE-OF (2 3)")
    ("(defframe f (slots (a 1 :possible-values :unheard-of))) (definstance i of f)"
     . ":UNHEARD-OF unknown possible value method in slot A")
    ("(defframe f (slots (a 2 :possible-values (:one-of 2 3) :explain-answers ((4 \"four\")))))
      (definstance i of f)"
     . "wrong :EXPLAIN-ANSWERS specification in slot A")
    ("(defframe f (slots (a (active-value 1 nil :no-update-permitted)))) (definstance i of f)
      (<- i :put 'a 2)"
     . "but no update is permitted.")
    ("(<- thing1 :delete-property 'x :value)" . ":VALUE property cannot be deleted")
    ("(<- thing1 :ask 'x 'red)" . "RED: wrong argument type in")
    ("(<- thing1 x = 1 :forget)" . "Wrong mode in compute-slot-message: :FORGET.")
    ("(<- thing1 x < 1 :store)" . "Relation = is expected instead of <.")
    ;; Rules
    ("(defrule-set (r) (r1 ($true) ($conclude (a b))))" . "(R): wrong name for a rule set")
    ("(defrule-set r r1)" . "wrong syntax in rule R1 in rule set R")
    ("(defrule-set r (\"r1\" x y))" . "The right rule format is:")
    ("(defrule-set r (r1 ((a)) ((b))))" . "The right rule format is:")
    ("(find-implications 'nothing)" . "There is no rule set NOTHING")
    ("(defrule-set r (r1 ($maybe (a b)) ($conclude (b c)))) (find-implications 'r)"
     . "$MAYBE has no rule processor method")
    ("(defrule-set r (r1 ($true) ($forget (b c)))) (find-implications 'r)"
     . "$FORGET has no rule processor method")
    ("(defrule-set r (r1 ($true) ($conclude (a b))))
      (send-rule :modify-rule 'r '(r2 ($true) ($conclude (a b))))"
     . "R R2 not yet defined.")
    ("(defrule-set r (:variables _x) (r1 ($true) ($conclude (a _x))))
      (send-rule :get-rule-set 'r nil '(:bindings (_y 1)))"
     . "Wrong bindings specification")
    ;; Prolog
    ("(send-kb :prolog-prove '(p _x) 'unknown-form)" . "UNKNOWN-FORM: wrong format.")
    ("(send-kb :prolog-prove '((_x a)))" . "ERROR")
    ("(send-kb :prolog-prove '(retract _x))" . "ERROR")
    ;; Constraints
    ("(defconstraint c (:interface a) (:relation (:tuple (1))))" . "no constraint type specified")
    ("(defconstraint c (:type simple) (:interface a) (:relation (:tuple (1))))"
     . "SIMPLE is not a constraint type")
    ("(defconstraint c (:type primitive) (:relation (:tuple (1))))"
     . "no interface-variables specified")
    ("(defconstraint c (:type primitive) (:interface a))" . "no constraint-relation specified")
    ("(defconstraint c (:type primitive) (:interface a) (:relation (:tuple (1))) (:condition a b))"
     . "error in length of")
    ("(defconstraint c (:type compound) (:interface a))" . "no constraint-expressions specified")
    ("(satisfy nothing :with a = 1)" . "NOTHING is not a name of a defined constraint")
    ("(defconstraint c (:type compound) (:interface a) (:constraint-expressions (nothing a b)))
      (satisfy c :with a = 1)"
     . "NOTHING is not a name of a defined constraint")
    ("(defconstraint c (:type primitive) (:interface a) (:relation (:tuple (1)))) (satisfy c :with a 1)"
     . "syntax error in value assignment")
    ("(defconstraint c (:type primitive) (:interface a) (:relation (:tuple (1))))
      (satisfy c :with a = (:some 1))"
     . "is not a consat value specification")
    ("(defrestriction r (:guarded-slots))" . "no restrictions specified in")
    ;; Knowledge bases and files
    ("(send-kb :no-such-message)" . "SMALLC can not handle this message: :NO-SUCH-MESSAGE")
    ("(search-for-kb 'nothing)" . "The knowledge base NOTHING does not yet exists.")
    ("(def-kb-instance k no-such-configuration)" . "module NO-SUCH-CONFIGURATION not found")
    ("(def-kb-configuration k (:procs no-such-mixin))" . "module NO-SUCH-MIXIN not found")
    ("(cc-load \"babhome^no-such-file\")" . "neither")
    ("(cc-load \"unknown^file\")" . "unknown logical pathname unknown^"))
  "Forms with a mistake, each with words of the error that has to stop it.")

(deftest mistakes-in-definitions
    (:suite mistakes
     :claim "each mistake in a definition or a message stops with an error that tells what is wrong")
  (loop for (text . words) in *mistakes*
        for complaint = (small-complaint text)
        do (expect (search (words words) complaint :test #'equal) text)))

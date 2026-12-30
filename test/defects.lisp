;;;; test/defects.lisp -- known defects, as they behave today.

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

(in-package #:babylon/test)

;;; Each claim here states what is wrong, so that the commit that repairs a
;;; defect also has to change its test. Where the standard leaves the result of
;;; a mistake open, Lisps differ, and the test accepts what each may do.

;;; Printing

;;; Prolog

;;; Found while writing the user's manual

(deftest default-configuration-is-missing
    (:suite defects
     :claim "KNOWLEDGE-BASE without options stops, since the default configuration GLOBALC doesn't exist (customs.lisp)")
  (expect-equal :stops (outcome "(knowledge-base plain)"))
  (expect-equal "MADE" (symbol-name (outcome "(knowledge-base made :procs (mini-rule-mixin))
                                              (send-kb :kb-name)"))))

(deftest prolog-takes-conditions-of-constraints
    (:suite defects
     :claim "a constraint whose condition is :OR does nothing when Prolog stands before Lisp in the configuration (cstrbase.lisp, bp-mixin.lisp)")
  (flet ((filtered (mixins)
           (evaluate (format nil "(def-kb-configuration conditionc
                                    (:procs normal-constraint-mixin ~A) (:interface normal-interface-mixin))
                                  (def-kb-instance condition-kb conditionc)
                                  (defconstraint same (:type primitive) (:interface a b)
                                    (:relation (:pattern (a a) :if (constrained-p a))
                                               (:pattern (b b) :if (constrained-p b)))
                                    (:condition :or))
                                  (list (rest (second (satisfy same :with a = 1)))
                                        (satisfied-p same :with a = 1 b = 2))" mixins))))
    (expect-equal '((1) nil) (filtered "lisp-mixin"))
    (expect-equal '((1) nil) (filtered "lisp-mixin normal-prolog-mixin"))
    (expect-equal (evaluate "'(unconstrained t)") (filtered "normal-prolog-mixin lisp-mixin"))))

(deftest guarded-slots-are-not-guarded
    (:suite defects
     :claim "DEFRESTRICTION accepts :GUARDED-SLOTS, but :PUT sets them without looking at the restriction (restrict.lisp)")
  (expect-equal (evaluate "'(t 2)")
                (small-outcome "(defconstraint same (:type primitive) (:interface a b)
                                  (:relation (:tuple (1 1)) (:tuple (2 2))))
                                (defrestriction guard (:guarded-slots (thing1 size))
                                  (:restrictions (same (thing1 size) (thing2 size))))
                                (<- thing2 :put 'size 1)
                                (list (<- thing1 :put 'size 2) (<- thing1 size))")))

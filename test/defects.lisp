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

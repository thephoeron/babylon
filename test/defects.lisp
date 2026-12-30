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

;;; The files of texi/

(defun definition (file start)
  "The definition in FILE that begins with START, up to the blank line after its
documentation, as a list of the objects that the reader makes of it."
  (let* ((lines (member-if (lambda (line) (eql 0 (search start line)))
                           (lines-of (concatenate 'string "../" file))))
         (text (join lines)))
    (call-in-babylon (lambda () (values (read-from-string text))))))

(deftest quotes-inside-documentation
    (:suite defects
     :claim "a quotation mark ends the documentation of four definitions in texi/k1/ too early")
  (let ((ours (null (find-package "KS"))))
    (when ours (make-package "KS" :use '()))
    (unwind-protect
         (loop for (file start) in '(("texi/k1/tasks.lisp" "(defwhopper")
                                     ("texi/k1/tasks.lisp" "(DEFBEHAVIOR (agenda :push-task)")
                                     ("texi/k1/topdown.lisp" "(DEFBEHAVIOR (diagnose-unit :get-siblings-items)")
                                     ("texi/k1/topdown.lisp" "(DEFBEHAVIOR (diagnose-unit :get-children-items)"))
               for (documentation next) = (member-if #'stringp (definition file start))
               do (expect (stringp documentation) start)
                  (expect (and next (symbolp next)) start))
      (when ours (delete-package "KS")))))

(deftest a-parameter-hides-a-flavor
    (:suite defects
     :claim "a behavior of texi/k3/ has a parameter with the name of a flavor, which hides the flavor inside")
  (let ((parameters (third (definition "texi/k3/k3-kb.lisp"
                                       "(defbehavior (compound-unit :define-region-constraint)"))))
    (expect-equal '("CONSTRAINT")
                  (mapcar #'symbol-name (remove-if-not #'fmcs:flavorp parameters)))
    (expect-equal :stops
                  (outcome "(load \"samples/kbs/adder.lisp\")
                            (let ((constraint '(same x y)))
                              (declare (special constraint))
                              (eval '(defconstraint same (:type primitive) (:interface x y)
                                       (:relation (:tuple (1 1)))))
                              constraint)"))))

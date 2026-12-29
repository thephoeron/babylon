;;;; test/processors.lisp -- each processor, message by message.

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

(in-package #:babylon/test)

(deftest prolog
    (:suite processors
     :claim "each system predicate of Prolog, the cut, and each way to ask for a proof do what they do in 2.4.0")
  (expect-equal '() (differences "prolog")))

(deftest frames
    (:suite processors
     :claim "frames, instances, behaviors, possible values, active values and questions do what they do in 2.4.0")
  (expect-equal '() (differences "frames")))

(deftest rules
    (:suite processors
     :claim "each junctor and action, each strategy, traces and explanations do what they do in 2.4.0")
  (expect-equal '() (differences "rules")))

(deftest constraints
    (:suite processors
     :claim "constraints, nets and restrictions on slots do what they do in 2.4.0")
  (expect-equal '() (differences "constraints")))

(deftest configurations
    (:suite processors
     :claim "the mini and the basic processors and interfaces answer as recorded")
  (expect-equal '() (differences "configurations")))

(deftest consultations-start-afresh
    (:suite processors
     :claim "a second consultation in the same image prints what the first one printed")
  (expect-equal '() (append (differences "urlaub") (differences "urlaub"))))

;;; A net over drawn values: LOCAL is a sum computed without BABYLON.

(defun sets-of-integers ()
  "A generator of sets of one to four small integers, in ascending order."
  (make-generator (lambda (prng)
                    (sort (remove-duplicates (loop repeat (1+ (prng-below prng 4))
                                                   collect (- (prng-below prng 9) 4)))
                          #'<))
                  "a set of integers"))

(deftest sums-of-value-sets
    (:suite processors :trials 150 :evidence (:max-failure-rate 1/50)
     :claim "the adder filters each set of values to those that take part in a sum")
  (with-factors ((as (sets-of-integers)) (bs (sets-of-integers)) (cs (sets-of-integers)))
    (flet ((kept (set test)
             (remove-if-not test set)))
      (let ((expected (list (kept as (lambda (a) (some (lambda (b) (member (+ a b) cs)) bs)))
                            (kept bs (lambda (b) (some (lambda (a) (member (+ a b) cs)) as)))
                            (kept cs (lambda (c) (some (lambda (a) (member (- c a) bs)) as))))))
        (expect-equal expected
                      (mapcar (lambda (variable) (sort (copy-list (rest variable)) #'<))
                              (evaluate (format nil "(load \"samples/kbs/adder.lisp\")
(satisfy adder :with a = (:one-of ~{~D~^ ~}) b = (:one-of ~{~D~^ ~}) c = (:one-of ~{~D~^ ~}))"
                                                as bs cs))))))))

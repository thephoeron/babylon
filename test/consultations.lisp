;;;; test/consultations.lisp -- the knowledge bases of samples/, consulted.

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

(in-package #:babylon/test)

(deftest animals
    (:suite consultations
     :claim "backward chaining over free text finds the giraffe and the tiger, and explains the tiger")
  (expect-equal '() (differences "animals")))

(deftest reactor
    (:suite consultations
     :claim "backward chaining over frames finds the loss of coolant, and forward chaining tells it")
  (expect-equal '() (differences "reactor")))

(deftest leave-requests
    (:suite consultations
     :claim "rules, frames and Prolog together grant one application for leave and refuse two")
  (expect-equal '() (differences "urlaub")))

(deftest adder
    (:suite consultations
     :claim "a constraint is satisfied globally, with the solutions in order")
  (expect-equal '() (differences "adder")))

(deftest traffic
    (:suite consultations
     :claim "a net of restrictions keeps the traffic lights of a crossing consistent")
  (expect-equal '() (differences "traffic")))

;;; Which solution comes first depends on the order that UNION gives, which the
;;; standard leaves open. So this test asks whether the solution is one.

(deftest puzzle
    (:suite consultations
     :claim "the first solution of the nine puzzle satisfies its constraints, and another placing doesn't")
  (let ((load "(load \"samples/kbs/puzzle.lisp\")")
        (check "(eval `(satisfied-p nine-puzzle :with ~
                       ,@(loop for (position triangle) in '~S
                               append `(,position = (:one-of ,triangle)))))"))
    (flet ((satisfied-p (solution)
             (evaluate (let ((*package* (find-package "BABYLON")))
                         (format nil (concatenate 'string "~A" check) load solution)))))
      (let ((solutions (evaluate (concatenate 'string load "(send-kb :start)"))))
        (expect-equal 1 (length solutions))
        (expect-equal 9 (length (first solutions)))
        (expect (satisfied-p (first solutions)))
        (expect-equal nil (satisfied-p (mapcar (lambda (place)
                                                 (list (first place)
                                                       (second (first (first solutions)))))
                                               (first solutions))))))))

;;; The session of 1992

(deftest leave-requests-in-1992
    (:suite session-1992
     :claim "the menus and the three applications for leave print what version 2.2 printed")
  (expect-equal '() (differences "session-1992-urlaub")))

(deftest animals-in-1992
    (:suite session-1992
     :claim "the consultation, its explanation and its traces print what version 2.2 printed")
  (expect-equal '() (differences "session-1992-animals")))

(deftest print-rule-in-1992
    (:suite session-1992
     :claim "the menu Print Rule, with its way through the rules, prints what version 2.2 printed")
  (expect-equal '() (differences "session-1992-print-rule")))

(deftest reactor-in-1992
    (:suite session-1992
     :claim "help, menus and a wrong answer at the questions print what version 2.2 printed")
  (expect-equal '() (differences "session-1992-reactor")))

(deftest adder-in-1992
    (:suite session-1992
     :claim "a constraint satisfied through the menus prints what version 2.2 printed")
  (expect-equal '() (differences "session-1992-adder")))

(deftest pretty-printing-in-1992
    (:suite session-1992
     :claim "a constraint and an instance, pretty-printed, have the words that version 2.2 printed")
  (expect-equal '() (differences "session-1992-pretty" :layout nil)))

;;;; test/repairs.lisp -- what BABYLON did wrong until a repair.

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

(in-package #:babylon/test)

;;; The commit that repairs a defect moves its test here from defects.lisp, and
;;; turns its claim round. Each comment names the version with the repair.

;;; 2.4.1: loading

(deftest modules-are-found
    (:suite repairs
     :claim "BAB-REQUIRE finds a configuration of the samples and loads it (extens.lisp)")
  (expect-equal '(nil t)
                (evaluate "(progn (makunbound 'animalsc)
                                   (list (flavorp 'animalsc)
                                         (progn (bab-require 'animalsc) (flavorp 'animalsc))))")))

(defparameter *own-modules*
  '("COMMON" "META" "FREE-TEXT-MIXIN"
    "BASIC-FRAME-MIXIN" "MINI-FRAME-MIXIN" "NORMAL-FRAME-MIXIN"
    "BASIC-RULE-MIXIN" "MINI-RULE-MIXIN" "NORMAL-RULE-MIXIN"
    "BASIC-PROLOG-MIXIN" "MINI-PROLOG-MIXIN" "NORMAL-PROLOG-MIXIN"
    "BASIC-CONSTRAINT-MIXIN" "MINI-CONSTRAINT-MIXIN" "NORMAL-CONSTRAINT-MIXIN"
    "BASIC-INTERFACE-MIXIN" "MINI-INTERFACE-MIXIN")
  "The modules of the kernel and of the terminal interface.")

(deftest modules-loaded-with-babylon
    (:suite repairs
     :claim "BAB-REQUIRE knows that ASDF has loaded the modules of BABYLON itself (babylon.lisp)")
  (expect (same-set-p *own-modules* *loaded-modules*))
  (dolist (module *own-modules*)
    (expect (not (stops-p (format nil "(bab-require (quote ~A))" module))) module)))

(defun call-unattended (function)
  "Call FUNCTION in a session where a question to the user signals an error."
  (let ((*query-io* (make-two-way-stream (make-concatenated-stream)
                                         (make-broadcast-stream))))
    (call-with-session function '())))

(defun files-of (component)
  "The files of COMPONENT, a system, a module or a file, in the order of its definition."
  (if (typep component 'asdf:module)
      (mapcan #'files-of (copy-list (asdf:component-children component)))
      (list component)))

(deftest examples-through-asdf
    (:suite repairs
     :claim "ASDF compiles and loads babylon/examples, and asks nothing (samples/, kb-core.lisp)")
  (expect-equal '("ADDER" "ANIMALS" "EXTRA" "PUZZLE" "REACTOR" "TRAFFIC" "URLAUB")
                (call-unattended
                 (lambda ()
                   ;; Not LOAD-SYSTEM, which ASDF refuses here when it runs the tests.
                   (dolist (file (files-of (asdf:find-system "babylon/examples")))
                     (asdf:perform 'asdf:compile-op file)
                     (asdf:perform 'asdf:load-op file))
                   (sort (mapcar #'symbol-name babylon::*known-knowledge-bases*) #'string<)))))

(defun asks-p (function)
  "Call FUNCTION. True when it asks the user something, who doesn't answer. Any other
error is signaled again, but a compiler may handle the one of the question itself."
  (let* ((question (make-string-output-stream))
         (*query-io* (make-two-way-stream (make-concatenated-stream) question))
         (problem (handler-case (progn (funcall function) nil)
                    (error (condition) condition))))
    (cond ((plusp (length (get-output-stream-string question))) t)
          (problem (error problem)))))

(deftest defined-while-compiling
    (:suite repairs
     :claim "a knowledge base that compiling made is used again when the file is loaded, and one that was loaded only after a question (kb-core.lisp)")
  (uiop:with-temporary-file (:pathname compiled :type (pathname-type (compile-file-pathname "adder.lisp")))
    ;; Clozure CL compiles only over a compiled file.
    (delete-file compiled)
    (flet ((after (&rest steps)
             "ADDER after each of STEPS, or :ASKS."
             (call-unattended
              (lambda ()
                (loop for step in steps
                      collect (if (asks-p
                                   (lambda ()
                                     (ecase step
                                       (:compile (compile-file "samples/kbs/adder.lisp"
                                                               :output-file compiled))
                                       (:load (load compiled))
                                       (:load-source (load "samples/kbs/adder.lisp")))))
                                  :asks
                                  babylon::adder))))))
      (destructuring-bind (made used) (after :compile :load)
        (expect (fmcs:flavor-typep made 'babylon::adderc))
        (expect (eq made used)))
      (expect-equal :asks (third (after :compile :load :load)))
      (expect-equal :asks (second (after :compile :load-source)))
      (expect-equal :asks (second (after :load-source :compile))))))

;; A goal goes through the list of clauses that RETRACT shortens.

(deftest retracting-clauses-in-use
    (:suite repairs
     :claim "RETRACT finds every clause, though it takes them out one after the other (axioms.lisp)")
  (expect-equal 3 (evaluate "(def-kb-configuration likesc (:procs normal-prolog-mixin) (:interface normal-interface-mixin))
                             (def-kb-instance likes-kb likesc)
                             (defclauses facts ((likes a b)) ((likes a c)) ((likes a d)))
                             (length (send-kb :prolog-mult-prove '(retract (likes a _x))))")))

(deftest defining-an-axiom-set-again
    (:suite repairs
     :claim "an axiom set that is defined again has the new clauses alone (axioms.lisp)")
  (expect-equal '("E")
                (small "(defaxiom-set letters ((a 1)) ((b 1)) ((c 1)) ((d 1)))
                        (defaxiom-set letters ((e 1)))
                        (mapcar #'symbol-name (rest (get-preds 'letters)))")))

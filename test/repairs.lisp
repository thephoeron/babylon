;;;; test/repairs.lisp -- what BABYLON did wrong until a repair.

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

(in-package #:babylon/test)

;;; The commit that repairs a defect moves its test here from defects.lisp, and
;;; turns its claim round. Each comment names the version with the repair.

(defun outcome (text &rest answers)
  "The value of the last form in TEXT, or :STOPS when an error stops it."
  (handler-case (values (apply #'evaluate text answers))
    (error () :stops)))

(defun small-outcome (text &rest answers)
  "The outcome of TEXT in the small knowledge base."
  (apply #'outcome (concatenate 'string *small-kb* text) answers))

(defun small-words (text &rest answers)
  "The words that BABYLON prints for TEXT in the small knowledge base."
  (apply #'printed-words (concatenate 'string *small-kb* text) answers))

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

;;; 2.4.2: declarations that weren't true, at which a Lisp that checks them stopped

(deftest nets-with-a-free-variable
    (:suite repairs
     :claim "a net with a free variable, satisfied globally, leaves it unconstrained (cstrnet.lisp)")
  (flet ((solutions (value)
           (evaluate (format nil "(load \"samples/kbs/adder.lisp\")
                                  (satisfy same-sum :globally :with a1 = ~A)" value))))
    (loop for (value expected) in '(("1" "'((a1 1) (a2 . unconstrained) (b1 . unconstrained) (b2 . unconstrained))")
                                    ("(:one-of 1 2)"
                                     "'((a1 1 2) (a2 . unconstrained) (b1 . unconstrained) (b2 . unconstrained))"))
          for solutions = (solutions value)
          do (expect-equal 1 (length solutions))
             (expect (same-set-p (evaluate expected) (first solutions)) value))))

(deftest obtaining-an-atom
    (:suite repairs
     :claim "OBTAIN with an atom as its goal does the same as with the list of it (br-inter.lisp)")
  (dolist (goal '("(goal)" "goal"))
    (expect-equal (evaluate "'((goal fact))")
                  (small-outcome (format nil "(defrule-set rules (rule1 ($and (a fact)) ($conclude (goal fact))))
                                              (obtain 1 '~A 'rules)" goal)
                                 "yes"))))

;;; 2.4.2: definitions that changed the constants of the program

(defun defined-in-turn (first second value)
  "The outcome of VALUE after compiled code evaluates the definitions FIRST, SECOND and
FIRST again, in the small knowledge base. All three are texts."
  (small-outcome (format nil "(let ((first (compile nil '(lambda () ~A)))
                                    (second (compile nil '(lambda () ~A))))
                                (funcall first) (funcall second) (funcall first)
                                ~A)"
                         first second value)))

(deftest rule-sets-leave-the-program-alone
    (:suite repairs
     :claim "defining, changing or shortening a rule set doesn't change a definition inside the program (br-mixin.lisp)")
  (let ((first "(defrule-set twice (rule1 ($true) ($conclude (first set))))")
        (expected (evaluate "'((rule1 ($true) ($conclude (first set))))")))
    (dolist (second '("(defrule-set twice (rule2 ($true) ($conclude (second set))))"
                      "(send-rule :modify-rule 'twice '(rule1 ($false) ($conclude (other set))))"
                      "(let ((set (send-rule :get-rule-set 'twice)))
                          (send-rule :add-rule '(rule3 ($true) ($conclude (third set))) set)
                          (send-rule :kill-rule (second set) set))"))
      (expect-equal expected
                    (defined-in-turn first second "(rest (send-rule :get-rule-set 'twice))")))))

(deftest behaviors-leave-the-program-alone
    (:suite repairs
     :claim "defining a behavior again doesn't change the first definition inside the program (frames.lisp)")
  (expect-equal (evaluate "'(((thing :walk) () 0) ((thing :run) () 1) ((thing :stop) () 0))")
                (defined-in-turn "(progn (defbehavior (thing :walk) () 0)
                                         (defbehavior (thing :run) () 1)
                                         (defbehavior (thing :stop) () 0))"
                                 "(defbehavior (thing :run) () 2)"
                                 "(get-frame-behaviors 'thing)")))

;;; 2.4.2: input

(deftest return-ends-the-proofs
    (:suite repairs
     :claim "at the question for the next proof a semicolon goes on, and a dot or a Return alone ends the loop (bp-mixin.lisp)")
  (loop for (answers solutions) in '(((".") 1) (("") 1) ((";" "") 2) ((";" ".") 2) ((";" ";") 2))
        do (multiple-value-bind (value printed) (apply #'small "(?- (p _x))" answers)
             (expect-equal "DONE" (symbol-name value))
             (expect-equal solutions (count "_X" (words printed) :test #'string=)))))

(deftest a-return-after-a-character
    (:suite repairs
     :claim "the Return after a character that is read alone isn't the answer to the next question (t-dialog.lisp)")
  (flet ((left (typed)
           "What follows on a stream after BABYLON has read a key from TYPED, without clearing the input."
           (with-input-from-string (in typed)
             (read-char in)
             (babylon::skip-return in)
             (read-char in nil :nothing))))
    (expect-equal #\n (left (format nil ";~%next")))
    (expect-equal #\n (left ";next"))
    (expect-equal #\Newline (left (format nil ";~%~%")))
    (expect-equal :nothing (left ";"))))

(deftest prolog-reads
    (:suite repairs
     :claim "the predicate READ of Prolog reads a term, and holds when it equals its argument (bp-proc.lisp)")
  (expect-equal (evaluate "'((_x . term))") (small "(send-kb :prolog-prove '(read _x))" "term"))
  (expect-equal (evaluate "'((_y . (b c)))") (small "(send-kb :prolog-prove '(read (a . _y)))" "(a b c)"))
  (expect-equal nil (small "(send-kb :prolog-prove '(read a))" "b"))
  (loop for (answer result) in '(("a" "succeeded read:") ("b" "failed read:"))
        do (expect (search result (nth-value 1 (small "(send-kb :toggle-prolog-trace)
                                                       (send-kb :trace-preds 'all)
                                                       (send-kb :prolog-prove '(read a))" answer)))
                   result)))

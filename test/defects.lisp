;;;; test/defects.lisp -- known defects, as they behave today.

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

(in-package #:babylon/test)

;;; Each claim here states what is wrong, so that the commit that repairs a
;;; defect also has to change its test. Where the standard leaves the result of
;;; a mistake open, Lisps differ, and the test accepts what each may do.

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

;;; Declarations that aren't true. A Lisp that checks them stops; one that
;;; believes them may go on, and may go on as it was meant.

(deftest false-declarations-of-nets
    (:suite defects
     :claim "a net with a free variable, satisfied globally, stops where the Lisp checks declarations (cstrnet.lisp)")
  (expect (member (outcome "(load \"samples/kbs/adder.lisp\")
                            (satisfy same-sum :globally :with a1 = 1)")
                  (evaluate "'(:stops (((a1 1) (a2 . unconstrained) (b1 . unconstrained)
                                        (b2 . unconstrained))))")
                  :test (lambda (outcome expected)
                          (or (equal outcome expected)
                              (and (consp outcome) (consp expected)
                                   (same-set-p (first outcome) (first expected))))))))

(deftest false-declaration-of-a-goal
    (:suite defects
     :claim "OBTAIN with an atom as its goal stops where the Lisp checks declarations (br-inter.lisp)")
  (flet ((obtained (goal)
           (small-outcome (format nil "(defrule-set rules (rule1 ($and (a fact)) ($conclude (goal fact))))
                                       (obtain 1 '~A 'rules)" goal)
                          "yes")))
    (expect-equal "((GOAL FACT))" (call-in-babylon (lambda () (prin1-to-string (obtained "(goal)")))))
    (expect (member (obtained "goal") (list :stops (obtained "(goal)")) :test #'equal))))

(deftest false-declaration-of-blanks
    (:suite defects
     :claim "the menus Print Rule and Inspect Rule Terms print what they printed in 1992 or were meant to print, or stop where the Lisp checks declarations (nr-devel.lisp)")
  (dolist (name '("to-repair/session-1992-print-rule" "to-repair/rule-browser"))
    (expect-equal '() (handler-case (differences name)
                        (error () '())))))

;;; Constants that change

(deftest rule-sets-change-the-program
    (:suite defects
     :claim "defining a rule set again changes the first definition inside the program (br-mixin.lisp)")
  (expect-equal (evaluate "'((rule2 ($true) ($conclude (second set))))")
                (small-outcome "(let ((first (compile nil '(lambda ()
                                                               (defrule-set twice
                                                                 (rule1 ($true) ($conclude (first set)))))))
                                      (second (compile nil '(lambda ()
                                                               (defrule-set twice
                                                                 (rule2 ($true) ($conclude (second set))))))))
                                  (funcall first) (funcall second) (funcall first)
                                  (rest (send-rule :get-rule-set 'twice)))")))

(deftest behaviors-change-the-program
    (:suite defects
     :claim "defining a behavior again changes the first definition inside the program (frames.lisp)")
  (expect-equal (evaluate "'((thing :run) () 2)")
                (small-outcome "(let ((first (compile nil '(lambda () (defbehavior (thing :run) () 1))))
                                      (second (compile nil '(lambda () (defbehavior (thing :run) () 2)))))
                                  (funcall first) (funcall second) (funcall first)
                                  (assoc '(thing :run) (get-frame-behaviors 'thing) :test #'equal))")))

;;; Input

(deftest return-does-not-end-a-proof
    (:suite defects
     :claim "at the question for the next proof a dot ends the loop, and a Return alone doesn't (bp-mixin.lisp)")
  (expect-equal "DONE" (symbol-name (small-outcome "(?- (p _x))" ".")))
  (expect-equal :stops (small-outcome "(?- (p _x))" "")))

(deftest prolog-cannot-read
    (:suite defects
     :claim "the predicate READ of Prolog stops with an error instead of reading (bp-proc.lisp)")
  (expect-equal :stops (small-outcome "(send-kb :prolog-prove '(read _x))" "term")))

;;; Messages

(defun missing-arguments (text)
  "How many arguments the message of the error lacks that stops TEXT."
  (handler-case (progn (small text) nil)
    (simple-error (condition)
      (- (length (control-arguments (simple-condition-format-control condition)))
         (length (simple-condition-format-arguments condition))))))

(deftest messages-without-their-argument
    (:suite defects
     :claim "four errors lack an argument for their message (axioms, br-mixin, nr-expl, cstrbase)")
  (expect-equal 1 (missing-arguments "(send-kb :prolog-prove '(asserta _x))"))
  (expect-equal 1 (missing-arguments "(test-hypotheses 1 'no-list)"))
  (expect-equal 1 (missing-arguments "(send-rule :why 'fact nil nil :other)"))
  (expect-equal 1 (missing-arguments "(eval '(defconstraint wrong (:type primitive) (:interface a)
                                                (:relation (:tupel (1)))))")))

(deftest clauses-as-control-strings
    (:suite defects
     :claim "listing a clause that calls FORMAT stops, or prints something else than the clause (bp-mixin.lisp)")
  (dolist (message '(":list-axset 'saying" ":list-predicate 'say-it 'saying"))
    (let ((words (handler-case
                     (small-words (format nil "(defclauses saying ((say-it _x) <- (format \"~~% ~~S\" _x)))
                                               (send-kb ~A)" message))
                   (error () '()))))
      (expect (not (find "\"~%" words :test #'string=)) message))))

(deftest expectations-as-control-strings
    (:suite defects
     :claim "an expected value that holds a tilde stops the help for a question, or prints something else (fr-core, ask-supp)")
  (let ((words (handler-case (small-words "(<- thing1 :ask 'color '(= \"50~z\"))" "!" "red")
                 (error () '()))))
    (expect (notany (lambda (word) (search "50~z" word)) words))))

(deftest hypotheses-in-a-trace
    (:suite defects
     :claim "the trace prints a hypothesis that is an atom without the parentheses it was to get (mr-mixin.lisp)")
  (flet ((traced (term)
           (last (small-words (format nil "(send-kb :display-trace-element
                                             (make-trace-element :term '~A :rule-set-name 'rules
                                                                 :keyword :verify-hypothesis))" term)))))
    (expect-equal '("(FACT).") (traced "(fact)"))
    (expect-equal '("FACT.") (traced "fact"))))

(deftest why-not-stops
    (:suite defects
     :claim "the explanation why a hypothesis isn't true stops, since it calls the rule processor as a function (nr-expl.lisp)")
  (expect-equal nil (functionp (small "(send-kb :rule-processor)")))
  ;; ECL 21.2.1 doesn't signal the error: it ends with a segmentation fault.
  #-ecl
  (expect-equal :stops (small-outcome "(defrule-set rules (rule1 ($and (a fact)) ($conclude (goal fact))))
                                       (test-hypotheses 1 '((goal fact)) 'rules)
                                       (send-rule :why-not '(goal fact))"
                                      "no")))

(deftest keys-of-the-tables
    (:suite defects
     :claim "five entries of the tables have a wrong key or value: one lacks in English, three in German, and a German menu sends an unknown message")
  (flet ((keys (table language)
           (mapcar (lambda (entry) (symbol-name (first entry))) (entries table language))))
    (flet ((only (table one other)
             (sort (set-difference (keys table one) (keys table other) :test #'string=) #'string<)))
      (loop for (table english german) in '((babylon::babylon-io-table () ())
                                            (babylon::frame-io-table () ())
                                            (babylon::rule-io-table () ())
                                            (babylon::cmd-table () ())
                                            (babylon::prolog-io-table () ("NO-EXPLANATION-ENTRY"))
                                            (babylon::free-text-io-table ("PROMPT-ITEM") ("PROMPT-STR"))
                                            (babylon::constraint-io-table
                                             ("FAIL" "NUMBER-OF-RESTRICTIONS") ("MISSERFOLG")))
            do (expect-equal english (only table 'babylon::english 'babylon::german))
               (expect-equal german (only table 'babylon::german 'babylon::english)))))
  (flet ((sends-p (message language)
           (search message (prin1-to-string (gethash 'babylon::option-menu-items
                                                     (get 'babylon::rule-io-table language))))))
    (expect (sends-p ":MARK-ALL" 'babylon::english))
    (expect-equal nil (sends-p ":MARK-ALL" 'babylon::german))
    (expect (sends-p ":SHOW-ALL" 'babylon::german)))
  (expect-equal :stops (small-outcome "(send-kb :show-all)")))

;;; Printing

(deftest printed-frames-lose-their-behaviors
    (:suite defects
     :claim "printing a frame leaves its behaviors out (frames.lisp)")
  (let ((words (words (small "(defbehavior (thing :grow) () 1)
                              (with-output-to-string (stream) (print-frame 'thing stream))"))))
    (expect-equal '("(DEFFRAME" "THING") (subseq words 0 2))
    (expect-equal nil (find "(DEFBEHAVIOR" words :test #'string=))
    (expect (find ":GROW)" (words (small "(defbehavior (thing :grow) () 1)
                                         (prin1-to-string (get-frame-behaviors 'thing))"))
                  :test #'string=))))

(deftest printed-rules-go-elsewhere
    (:suite defects
     :claim "printing the rules to a stream sends the rule sets to the standard output (rules.lisp)")
  (multiple-value-bind (text printed)
      (small "(defrule-set rules (rule1 ($true) ($conclude (a fact))))
              (with-output-to-string (stream) (send-rule :print stream))")
    (expect-equal nil (search "DEFRULE-SET" text))
    (expect (search "DEFRULE-SET" printed))))

;;; Prolog

(deftest assumptions-inside-not-and-once
    (:suite defects
     :claim "a clause that ASSUME adds is taken back after a failure, but inside NOT or ONCE it stays and the proof stops (bp-preds.lisp)")
  (flet ((left (goals)
           (small (format nil "(ignore-errors (send-kb :prolog-prove '~A))
                               (length (get 'guess 'clauses))" goals)))
         (prove (goals)
           (small-outcome (format nil "(send-kb :prolog-prove '~A)" goals))))
    (expect-equal nil (prove "((= _x 1) (assume (guess a)) (fail))"))
    (expect-equal 0 (left "((= _x 1) (assume (guess a)) (fail))"))
    (dolist (goals '("((= _x 1) (not (assume (guess a))) (= _x _z))"
                     "((= _x 1) (once (assume (guess a))) (fail))"))
      (expect-equal :stops (prove goals))
      (expect-equal 1 (left goals)))))

(deftest printed-clauses-cannot-be-read-back
    (:suite defects
     :claim "printing the clauses of a knowledge base writes DECLAUSES, which isn't defined, instead of DEFCLAUSES (axioms.lisp)")
  (let ((text (small "(with-output-to-string (stream) (send-prolog :print stream))")))
    (expect (search "(DECLAUSES CLAUSES" text))
    (expect-equal nil (search "DEFCLAUSES" text)))
  (expect-equal nil (macro-function (find-symbol "DECLAUSES" "BABYLON"))))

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

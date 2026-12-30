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
    (expect-equal :nothing (left ";")))
  ;; What clears a stream that isn't a terminal is up to each Lisp, but no Return may be left.
  (with-input-from-string (in (format nil ";~%next"))
    (let ((dialog (fmcs:make-$instance 'babylon::tty-dialog-mixin :dialog-stream in)))
      (expect-equal #\; (fmcs:$send dialog :babylon-read '(#\;)))
      (expect (not (eql #\Newline (read-char in nil)))))))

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

;;; 2.4.2: messages

(defun complaint-about (text)
  "The message of the error that stops TEXT in the small knowledge base."
  (handler-case (progn (small text) nil)
    (error (condition) (princ-to-string condition))))

(deftest messages-with-their-arguments
    (:suite repairs
     :claim "four errors name what is wrong, for which their message lacked an argument (axioms, br-mixin, nr-expl, cstrbase)")
  (loop for (text wrong) in '(("(send-kb :prolog-prove '(asserta _x))" "_X")
                              ("(test-hypotheses 1 'no-list)" "NO-LIST")
                              ("(send-rule :why 'fact nil nil :other)" ":OTHER")
                              ("(eval '(defconstraint wrong (:type primitive) (:interface a)
                                          (:relation (:tupel (1)))))" "TUPEL"))
        do (expect (search wrong (complaint-about text)) text)))

(deftest clauses-with-format-are-listed
    (:suite repairs
     :claim "a clause that calls FORMAT is listed as it was defined (bp-mixin.lisp)")
  (dolist (message '(":list-axset 'saying" ":list-predicate 'say-it 'saying"))
    (let ((words (small-words (format nil "(defclauses saying ((say-it _x) <- (format \"~~% ~~S\" _x)))
                                           (send-kb ~A)" message))))
      (expect (search '("((SAY-IT" "_X)" "<-" "(FORMAT" "\"~%" "~S\"" "_X))") words :test #'string=) message))))

(deftest expected-values-with-a-tilde
    (:suite repairs
     :claim "the help for a question shows an expected value that holds a tilde (fr-core, pos-vals, ask-supp)")
  (flet ((helped (configuration slot)
           "The words of a question for SLOT with the expected value 50~z, helped once."
           (printed-words (format nil "(def-kb-configuration askc (:procs ~A) (:interface normal-interface-mixin))
                                       (def-kb-instance ask-kb askc)
                                       (defframe thing (slots (color red) (size - :possible-values :number)))
                                       (definstance thing1 of thing)
                                       (<- thing1 :ask '~A '(= \"50~~z\"))" configuration slot)
                          "!" "5")))
    (dolist (configuration '("basic-frame-mixin" "mini-frame-mixin" "normal-frame-mixin"))
      (dolist (slot '("color" "size"))
        (expect (some (lambda (word) (search "50~z" word)) (helped configuration slot))
                configuration)))
    (expect (search '("EXPECTED" "VALUE" "NOT" "(=" "\"50~z\")")
                    (small-words "(<- thing1 :ask 'color '(= \"50~z\") t)" "!" "red")
                    :test #'string=))))

(deftest traced-hypotheses
    (:suite repairs
     :claim "the trace prints a hypothesis in parentheses, one that is an atom too (mr-mixin.lisp)")
  (dolist (term '("(fact)" "fact"))
    (expect-equal '("(FACT).")
                  (last (small-words (format nil "(send-kb :display-trace-element
                                                    (make-trace-element :term '~A :rule-set-name 'rules
                                                                        :keyword :verify-hypothesis))" term))))))

;;; 2.4.2: explanations and tables

(deftest why-not-asks-the-processor
    (:suite repairs
     :claim "the explanation why a hypothesis isn't true gives its tree, with the last status of each term, to the tree editor (nr-expl.lisp)")
  (expect-equal '("Rule TED: (GOAL FACT) :UNPROVABLE" "(GOAL FACT) :UNPROVABLE"
                  ("<RULE1> $AND" ("(A FACT) :USER-NO")))
                (small-outcome "(def$flavor paper ((shown nil)) () :settable-instance-variables)
                                (def$method (paper :display) (tree) (setf shown tree))
                                (defrule-set rules (rule1 ($and (a fact)) ($conclude (goal fact))))
                                (test-hypotheses 1 '((goal fact)) 'rules)
                                (send-kb :set-rule-ted (make-$instance 'paper))
                                (send-rule :why-not '(goal fact))
                                ($send (send-kb :rule-ted) :shown)"
                               "no")))

(deftest both-languages-have-the-same-keys
    (:suite repairs
     :claim "each table has the same entries in English and in German")
  (dolist (table '(babylon::babylon-io-table babylon::frame-io-table babylon::rule-io-table
                   babylon::cmd-table babylon::prolog-io-table babylon::free-text-io-table
                   babylon::constraint-io-table))
    (flet ((keys (language)
             (mapcar #'first (entries table language))))
      (expect-equal '() (set-exclusive-or (keys 'babylon::english) (keys 'babylon::german))))))

(deftest german-menus-and-descriptions
    (:suite repairs
     :claim "in German, all rules can be marked for tracing, a knowledge base described, and a trace of constraints read")
  (flet ((in-german (text &rest answers)
           (apply #'small-words
                  (concatenate 'string "(send-kb :set-language 'german) (setf *language* 'german)" text)
                  answers)))
    (expect (search '("RESTRICTION-NETZE:" "0") (in-german "(send-kb :describe-kb)") :test #'string=))
    (expect (search '("MISSERFOLG:") (in-german "(send-kb :protocol :fail 'a)") :test #'string=))
    (expect-equal (evaluate "'((rule1 . show) (rule2 . show))")
                  (small-outcome "(defrule-set rules (rule1 ($true) ($conclude (a fact)))
                                                     (rule2 ($true) ($conclude (a fact))))
                                  (setf *language* 'german)
                                  (send-kb :mark-all 'hide)
                                  (send-kb :set-rule-trace-options)
                                  (send-rule :get-rules-with-mark 'rules)" "6" "1"))))

;;; 2.4.2: printed definitions

(deftest printed-definitions-can-be-read-back
    (:suite repairs
     :claim "the frames, behaviors, instances, rules and clauses that a knowledge base prints to a stream define it again (frames, rules, axioms)")
  (let ((configuration "(def-kb-configuration printc
                          (:procs normal-rule-mixin normal-frame-mixin normal-prolog-mixin)
                          (:interface normal-interface-mixin))
                        (def-kb-instance printed printc)")
        (contents "(list (mapcar #'get-frame-def (send-kb :frames))
                         (get-frame-behaviors 'plant)
                         (get-instance-def 'fern) (get-instance-def 'moss)
                         (send-kb :rules)
                         (get 'clauses 'clauses))"))
    (destructuring-bind (printed before)
        (evaluate (format nil "~A
                            (defframe plant (slots (size 1) (color green)))
                            (defbehavior (plant :grow) (by) (setf ($value 'size) (+ by ($value 'size))))
                            (defbehavior (plant :before :grow) (by) (say \"by ~~A\" by))
                            (definstance fern of plant with size = 3)
                            (definstance moss of plant)
                            (defrule-set rules (rule1 ($true) ($conclude (a fact))))
                            (defclauses clauses ((p 1)) ((q _x) <- (p _x)))
                            (list (with-output-to-string (stream)
                                    (dolist (processor '(:frame-processor :rule-processor :prolog-processor))
                                      ($send (send-kb processor) :print stream)))
                                  ~A)" configuration contents))
      (expect-equal '(1 2 2 1 1)
                    (loop for name in '("(DEFFRAME" "(DEFBEHAVIOR" "(DEFINSTANCE" "(DEFRULE-SET" "(DEFCLAUSES")
                          collect (count name (words printed) :test #'string=)))
      (expect-equal before
                    (values (evaluate (concatenate 'string configuration
                                                   "(setf (get (get-frame-name 'plant) :behaviors) nil)"
                                                   printed contents)))))))

(deftest printing-to-a-stream
    (:suite repairs
     :claim "what the processors print to a stream doesn't go to the standard output (rules.lisp)")
  (expect-equal "" (string-trim '(#\Space #\Newline)
                                (nth-value 1 (small "(defrule-set rules (rule1 ($true) ($conclude (a fact))))
                                                     (with-output-to-string (stream)
                                                       (send-rule :print stream)
                                                       (send-fp :print stream)
                                                       (send-prolog :print stream))")))))

;;; 2.4.2: assumptions

(deftest assumptions-are-taken-back
    (:suite repairs
     :claim "a clause that ASSUME adds is taken back with the goal that added it, inside NOT and ONCE too (bp-preds.lisp)")
  (flet ((proof (goals)
           "The solutions of GOALS, and how many guesses are left behind."
           (small (format nil "(let ((solutions (send-kb :prolog-mult-prove '~A)))
                                 (list solutions (length (get 'guess 'clauses))))" goals))))
    (loop for (goals solutions) in '(("((= _x 1) (assume (guess a)) (fail))" nil)
                                     ("((= _x 1) (not (assume (guess a))) (= _x _z))" nil)
                                     ("((= _x 1) (not (assume (guess a)) (guess b)))" "(((_x . 1)))")
                                     ("((= _x 1) (once (assume (guess a))) (fail))" nil)
                                     ("((p _x) (once (assume (guess _x))) (guess _y))"
                                      "(((_x . 1) (_y . 1)) ((_x . 2) (_y . 2)))")
                                     ("((p _x) (cond (assume (guess _x)) (guess _y)))"
                                      "(((_x . 1) (_y . 1)) ((_x . 2) (_y . 2)))")
                                     ("((not (once (assume (guess a)) (guess b))) (p _x))"
                                      "(((_x . 1)) ((_x . 2)))"))
          do (expect-equal (list (and solutions (evaluate (format nil "'~A" solutions))) 0)
                           (proof goals)))))

;;; 2.4.2: the files of texi/

(defun definition (file start)
  "The definition in FILE that begins with START, up to the blank line after its
documentation, as a list of the objects that the reader makes of it."
  (let* ((lines (member-if (lambda (line) (eql 0 (search start line)))
                           (lines-of (concatenate 'string "../" file))))
         (text (join lines)))
    (call-in-babylon (lambda () (values (read-from-string text))))))

(deftest documentation-with-quotation-marks
    (:suite repairs
     :claim "four definitions in texi/k1/ have their whole documentation, quotation marks included")
  (let ((ours (null (find-package "KS"))))
    (when ours (make-package "KS" :use '()))
    (unwind-protect
         (loop for (file start) in '(("texi/k1/tasks.lisp" "(defwhopper")
                                     ("texi/k1/tasks.lisp" "(DEFBEHAVIOR (agenda :push-task)")
                                     ("texi/k1/topdown.lisp" "(DEFBEHAVIOR (diagnose-unit :get-siblings-items)")
                                     ("texi/k1/topdown.lisp" "(DEFBEHAVIOR (diagnose-unit :get-children-items)"))
               for (documentation next) = (member-if #'stringp (definition file start))
               do (expect-equal 2 (count #\" documentation))
                  (expect (not (and next (symbolp next))) start))
      (when ours (delete-package "KS")))))

(deftest parameters-that-are-not-flavors
    (:suite repairs
     :claim "no parameter of the behavior of texi/k3/ that defines a constraint hides a flavor")
  (let ((parameters (third (definition "texi/k3/k3-kb.lisp"
                                       "(defbehavior (compound-unit :define-region-constraint)"))))
    (expect-equal 3 (length parameters))
    (expect-equal '() (remove-if-not #'fmcs:flavorp parameters))))

;;; 2.4.2: the default configuration

(deftest knowledge-bases-without-options
    (:suite repairs
     :claim "KNOWLEDGE-BASE without options takes the default configuration, which has the default parts (globalc.lisp)")
  (expect-equal (evaluate "'(plain globalc english 3 ((nothing named)))")
                (evaluate "(knowledge-base plain)
                           (defframe thing (slots (size 3)))
                           (definstance thing1 of thing)
                           (defrule-set rules (rule1 ($and (thing1 size = 3)) ($conclude (nothing named))))
                           (find-implications 'rules)
                           (list (send-kb :kb-name) (flavor-type-of *current-knowledge-base*)
                                 (send-kb :language) (<- thing1 size) (send-rule :get-true-facts))"))
  (expect-equal '()
                (evaluate "(knowledge-base plain)
                           (knowledge-base named :procs (mini-frame-mixin mini-rule-mixin mini-prolog-mixin
                                                         free-text-mixin lisp-mixin))
                           (remove-if (lambda (mixin)
                                        (and (flavor-typep plain mixin) (flavor-typep named mixin)))
                                      (append *default-procs* *default-interface*))")))

;;; 2.4.2: conditions of constraints

(deftest conditions-with-or
    (:suite repairs
     :claim "a constraint whose condition is :OR works wherever Prolog stands in the configuration, and is printed as before, traced or not (primcstr.lisp, mc-trace.lisp)")
  (dolist (mixins '("lisp-mixin" "lisp-mixin normal-prolog-mixin" "normal-prolog-mixin lisp-mixin"))
    (dolist (trace '("" "($send (send-kb :get 'same) :trace-on 'same)"
                     "(progn (send-kb :put-primitive 'same ($send (send-kb :get 'same) :trace-on 'same)) nil)"))
      (expect-equal (evaluate "'((1) unconstrained nil t t)")
                    (evaluate (format nil "(def-kb-configuration conditionc
                                             (:procs normal-constraint-mixin ~A) (:interface normal-interface-mixin))
                                           (def-kb-instance condition-kb conditionc)
                                           (defconstraint same (:type primitive) (:interface a b)
                                             (:relation (:pattern (a a) :if (constrained-p a))
                                                        (:pattern (b b) :if (constrained-p b)))
                                             (:condition :or))
                                           ~A
                                           (list (rest (second (satisfy same :with a = 1)))
                                                 (rest (first (satisfy same)))
                                                 (satisfied-p same :with a = 1 b = 2)
                                                 (satisfied-p same :with a = 1 b = 1)
                                                 (not (null (search \"(:CONDITION :OR)\"
                                                                    (with-output-to-string (stream)
                                                                      ($send (send-kb :get 'same) :print 'same stream))))))"
                                      mixins trace))))))

;;; 2.4.2: the order of sets. The standard leaves the order of UNION and INTERSECTION
;;; open, and each Lisp has its own.

(deftest values-in-the-order-of-their-appearance
    (:suite repairs
     :claim "a constraint gives back the values that it was given in their order, and new ones as it finds them, on every Lisp (bc-fns.lisp)")
  (expect-equal (evaluate "'(((a 4 1 3 2) (b 2 1) (c 6 5 3 2 4)) ((a 4 1 3 2) (b 1 0 4 3 2) (c 5 4)))")
                (evaluate "(load \"samples/kbs/adder.lisp\")
                           (list (satisfy adder :locally :with a = (:one-of 4 1 3 2) b = (:one-of 2 1))
                                 (satisfy adder :locally :with a = (:one-of 4 1 3 2) c = (:one-of 5 4)))"))
  (expect-equal (evaluate "'((b a c d) (c b))")
                (evaluate "(list (union-sets '(b a c) '(d c b)) (intersect-sets '(c b a) '(b c d)))")))

(deftest first-solution-of-the-puzzle
    (:suite repairs
     :claim "the nine puzzle has the same first solution on every Lisp")
  (expect-equal (evaluate "'(((position-1 ((d head) (d tail) (s tail))) (position-2 ((s head) (s tail) (d head)))
                              (position-3 ((t tail) (d head) (d tail))) (position-4 ((t head) (d head) (t tail)))
                              (position-5 ((d head) (t tail) (d tail))) (position-6 ((t head) (t tail) (d head)))
                              (position-7 ((t tail) (s head) (d head))) (position-8 ((s tail) (d tail) (d tail)))
                              (position-9 ((s head) (t tail) (t head)))))")
                (evaluate "(load \"samples/kbs/puzzle.lisp\") (send-kb :start)")))

(deftest instances-in-the-order-of-their-definition
    (:suite repairs
     :claim "the names of a frame's instances come in the order of their definition on every Lisp (frames.lisp)")
  (expect-equal (evaluate "'((boat1 boat2 boat3) (boat1 boat2 boat3 raft1 raft2))")
                (evaluate "(def-kb-configuration orderc (:procs mini-frame-mixin) (:interface normal-interface-mixin))
                           (def-kb-instance order-kb orderc)
                           (defframe boat)
                           (defframe raft (supers boat))
                           (definstance boat1 of boat)
                           (definstance raft1 of raft)
                           (definstance boat2 of boat)
                           (definstance raft2 of raft)
                           (definstance boat3 of boat)
                           (list (get-instance-list 'boat) (get-all-instances 'boat))")))

;;; 2.4.2: small repairs

(deftest axiom-sets-keep-their-list
    (:suite repairs
     :claim "taking an axiom set away makes a new list and leaves the one that the processor gave out as it was (axioms.lisp)")
  (expect-equal (evaluate "'((rel basic other) (rel basic other) (rel other))")
                (evaluate "(let ((axioms (list 'rel 'basic 'other))
                                 (processor (make-$instance 'axset-basic)))
                             ($send processor :set-axioms axioms)
                             (let ((before (copy-list axioms)))
                               ($send processor :remax 'basic)
                               (list before axioms ($send processor :axioms))))")))

(deftest default-pathname-of-the-system
    (:suite repairs
     :claim "the default pathname for the system is in the samples of the checkout (extens.lisp)")
  (expect-equal (namestring (merge-pathnames "samples/" *root*))
                (evaluate "(namestring (make-pathname :name nil :type nil :version nil
                                                      :defaults (get-babylon-default-pathname)))")))

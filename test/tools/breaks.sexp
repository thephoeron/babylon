;;; The faults for deliberate-breaks.lisp: (DESCRIPTION FILE OLD NEW . TESTS).
(;; Faults in what works
 ("the question about a fact changes" "kernel/freetext/ft-tab-e.lisp"
  "~5TIs this true: ~{~S ~}" "~5TIs it true: ~{~S ~}"
  "ANIMALS" "RULE-TOOLS" "OVERVIEW-PAGE" "BASIC-USAGE-PAGE" "RULES-PAGE" "PROLOG-PAGE"
  "FREE-TEXT-PAGE" "TERMINAL-PAGE")
 ("a reset keeps the facts of the last consultation" "kernel/freetext/ft-proc.lisp"
  "  (setf true-facts nil)
  (setf	false-facts nil))" "  (setf	false-facts nil))"
  "ANIMALS-IN-1992" "CONFIGURATIONS")
 (":REMEMBER returns a fact that is known" "kernel/freetext/ft-proc.lisp"
  "(cond ((member fact true-facts :test 'equal) nil)
	(t (setf true-facts  (cons fact true-facts))"
  "(cond ((member fact true-facts :test 'equal) fact)
	(t (setf true-facts  (cons fact true-facts))"
  "WHAT-REMEMBER-RETURNS")
 ("a menu says that 1 selects nothing" "tty/basic/tty-menu.lisp"
  "(princ \"*        0 \")" "(princ \"*        1 \")"
  "LEAVE-REQUESTS-IN-1992" "REACTOR-IN-1992" "ADDER-IN-1992" "FRAME-TOOLS" "SYSTEM")
 ("an OR of premises takes the first alone, backward" "kernel/rules/basic/br-inter.lisp"
  "  \"Internal method. Backward evaluation of OR junctor in premisses.\"
  (dolist (condition conditions nil)"
  "  \"Internal method. Backward evaluation of OR junctor in premisses.\"
  (dolist (condition (list (first conditions)) nil)"
  "RULES")
 ("an OR of premises takes the first alone, forward" "kernel/rules/basic/br-inter.lisp"
  "  (declare (ignore rule rule-set))
  (dolist (condition conditions nil)"
  "  (declare (ignore rule rule-set))
  (dolist (condition (list (first conditions)) nil)"
  "RULES")
 ("the cut lets a goal be tried again" "kernel/prolog/basic/bp-preds.lisp"
  "    (retry  'cut)))" "    (retry  'fail)))"
  "PROLOG")
 ("the trace of Prolog indents by two" "kernel/prolog/mini/mp-trace.lisp" "(* 3 level)" "(* 2 level)"
  "PROLOG-TOOLS")
 ("a union of two sets drops the second" "kernel/consat/basic/bc-fns.lisp"
  "  (append set1 (remove-if (function" "  (prog1 set1 (remove-if (function"
  "PUZZLE" "FIRST-SOLUTION-OF-THE-PUZZLE" "TABLE-OF-THE-OVERVIEW" "CONSTRAINTS" "SUMS-OF-VALUE-SETS")
 ("the trace of a constraint calls a choice an option" "kernel/consat/mini/mc-mixin.lisp"
  "\"CHOICE:  ~S = ~S\"" "\"OPTION:  ~S = ~S\""
  "TRACED-CHOICES")
 ("a constraint is printed without its type" "kernel/consat/basic/primcstr.lisp"
  "       (:type primitive)
       (:interface . ,interface)
       (:relation . ,relation)" "       (:interface . ,interface)
       (:relation . ,relation)"
  "PRETTY-PRINTING-IN-1992" "DISPLAYED-CONSTRAINTS" "CONSTRAINTS-PAGE")
 ("a dash as the value of a slot counts as a value" "kernel/consat/normal/restrict.lisp"
  "(member slot-value '(- unknown))" "(member slot-value '(unknown))"
  "TRAFFIC" "CONSTRAINT-TOOLS")
 (":PUT stores nothing after its check" "kernel/frames/normal/act-vals.lisp"
  "(if (not (eq '$ABORT$ check-result))" "(if (eq '$ABORT$ check-result)"
  "READING-AND-SETTING-A-SLOT" "FRAMES-PAGE" "API-REFERENCE-PAGE")
 ("a string that is too long stays as it is" "kernel/common/c-fns.lisp"
  "(concatenate 'string (subseq str 0 (+ (length str) nr -3)) \"...\")" "str"
  "TEXT-TO-A-LENGTH")
 ("PRINT-CLAUSE returns NIL after printing" "kernel/prolog/basic/axioms.lisp"
  "	     (t (format stream \"~%\")))
       \"\")))" "	     (t (format stream \"~%\")))
       nil)))"
  "PRINTING-A-CLAUSE")
 ("an instance is saved without the word WITH" "kernel/frames/basic/frames.lisp"
  "of ,frame-name . ,with-specification)" "of ,frame-name . ,(rest with-specification))"
  "FRAMES")
 ("a saved instance leaves out its first slot" "samples/kbs/extra.lisp"
  "(rest (rest unparsed-instance))))))" "(rest (rest (rest unparsed-instance)))))))"
  "INSTANCES-SAVED-IN-1994")
 ("a message has a directive that FORMAT doesn't know" "kernel/consat/basic/cp-tab-e.lisp"
  "no more values for variable  ~A" "no more values for variable  ~Z"
  "CONTROL-STRINGS")
 ("a message in German leaves out its argument" "kernel/frames/basic/fp-tab-g.lisp"
  "~%Inkorrekte Frame-Spezifikation fuer ~S.~@" "~%Inkorrekte Frame-Spezifikation.~@"
  "BOTH-LANGUAGES-TAKE-THE-SAME-ARGUMENTS")
 ("a knowledge base ignores an unknown message" "kernel/meta/kb-core.lisp"
  "(def$method (kb-processor-core :make-yourself-known) ()"
  "(def$method (kb-processor-core :default-handler) (message) message)

(def$method (kb-processor-core :make-yourself-known) ()"
  "UNKNOWN-MESSAGES")
 ("a configuration forgets its processors" "kernel/meta/kb-core.lisp"
  "		   ,@interface-mixins
		   ,@proc-mixins
		   meta-processor-core" "		   ,@interface-mixins
		   meta-processor-core"
  "A-KNOWLEDGE-BASE-NEEDS-A-CONFIGURATION")
 ("a frame may have a body that isn't made of lists" "kernel/frames/basic/frames.lisp"
  "(if (not (every #'listp body))" "(if (null 'checked)"
  "MISTAKES-IN-DEFINITIONS")
 ("a name isn't exported" "packages.lisp" "           #:get-all-subframes
" ""
  "EXPORTS-OF-THE-PACKAGE")
 ("a transcript no longer uses an exported name" "test/transcripts/frames.txt" "(get-all-subframes " "(length "
  "EXPORTS-IN-USE")
 ("the version is another one" "kernel/common/vars.lisp"
  "(asdf:component-version (asdf:find-system :babylon))" "\"2.3\""
  "VERSION")
 ("an assumed clause stays after a failure" "kernel/prolog/basic/bp-preds.lisp"
  "    (retry (side-reset)
	   (rem-clause (first clauses) (second clauses))" "    (retry (side-reset)"
  "ASSUMPTIONS-ARE-TAKEN-BACK" "PROLOG-PAGE")
 ("RETRACT works once" "kernel/prolog/basic/bp-preds.lisp"
  "		 (setf clauses (get pred axiom-set)))
	  (retry (normal-reset)" "		 (setf clauses (get pred axiom-set)))
	  (retry (return 'fail)"
  "RETRACTING-CLAUSES-IN-USE")
 ("a predicate is listed twice" "kernel/prolog/basic/axioms.lisp"
  "(nconc (get ,axiom-set 'preds) (list ,pred))" "(nconc (get ,axiom-set 'preds) (list ,pred ,pred))"
  "LEAVE-REQUESTS" "CONSULTATIONS-START-AFRESH" "DEFINING-AN-AXIOM-SET-AGAIN")
 ("a goal that is an atom becomes another goal" "kernel/rules/basic/br-inter.lisp"
  "(setq goal-specification `(,goal-specification))" "(setq goal-specification '((another goal)))"
  "OBTAINING-AN-ATOM")
 ("a term in the menu of rules begins with a colon" "kernel/rules/normal/nr-devel.lisp"
  "(let ((str (format nil \"~A~A\" spaces-for-item" "(let ((str (format nil \"~A:~A\" spaces-for-item"
  "PRINT-RULE-IN-1992" "RULE-BROWSER")
 ("a net never has a solution" "kernel/consat/basic/net-prop.lisp"
  "(case (state-of-net-spec net-spec)" "(case 'inconsistent"
  "NETS-WITH-A-FREE-VARIABLE")
 ("values are always consistent" "kernel/consat/basic/cstrbase.lisp"
  "	  'boolean)))" "	  'boolean)
    t))" "CONSISTENCY-OF-VALUES")
 ("a relation is tried with the first values alone" "kernel/consat/basic/primcstr.lisp"
  "			     (rest list-of-value-ass)))))


(defun activation-p" "			     nil))))


(defun activation-p" "ADDER")
 ("an AND of premises needs the first alone, backward" "kernel/rules/basic/br-inter.lisp"
  "Backward evaluation of AND junctor in premisses.\"
  (dolist (condition conditions t)" "Backward evaluation of AND junctor in premisses.\"
  (dolist (condition (list (first conditions)) t)" "REACTOR")
 ;; Repairs, each of which has to show in the test of its defect
 ("REPAIR: a guarded slot is guarded" "kernel/consat/normal/restrict.lisp"
  "(cond ((not (eq test :test))" "(cond ((not (or guarded (eq test :test)))"
  "GUARDED-SLOTS-ARE-NOT-GUARDED")
 ;; What a repair put right, wrong again
 ("a rule set takes the place of the one before in the program" "kernel/rules/basic/br-mixin.lisp"
  "(new-set (copy-tree a-rule-set))" "(new-set a-rule-set)"
  "RULE-SETS-LEAVE-THE-PROGRAM-ALONE")
 ("a behavior takes the place of the one before in the program" "kernel/frames/basic/frames.lisp"
  "(substitute behavior-def previous-def behaviors-so-far)"
  "(progn (setf (rest previous-def) (rest behavior-def)) behaviors-so-far)"
  "BEHAVIORS-LEAVE-THE-PROGRAM-ALONE")
 ("a Return doesn't end the proofs" "kernel/prolog/basic/bp-mixin.lisp"
  "(list #\\; #\\. #\\return #\\newline)" "(list #\\; #\\. #\\return)"
  "RETURN-ENDS-THE-PROOFS")
 ("a Return after a character answers the next question" "tty/basic/t-dialog.lisp"
  "             (skip-return dialog-stream))" "             nil)"
  "A-RETURN-AFTER-A-CHARACTER")
 ("READ needs a list of characters" "kernel/prolog/basic/bp-proc.lisp"
  ":babylon-read) (&optional key-list)" ":babylon-read) (key-list)"
  "PROLOG-READS" "PROLOG-PAGE")
 ("the message for a wrong relation lacks its argument" "kernel/consat/basic/cstrbase.lisp"
  "(getentry wrong-relation constraint-io-table)
		     (cdr rel-pair))" "(getentry wrong-relation constraint-io-table))"
  "MESSAGES-WITH-THEIR-ARGUMENTS")
 ("the listed clauses are control strings" "kernel/prolog/basic/bp-mixin.lisp"
  "	    ($send window :format \"~A\" (print-pred axset-name pred \"\" nil))"
  "	    ($send window :format (print-pred axset-name pred \"\" nil))"
  "CLAUSES-WITH-FORMAT-ARE-LISTED")
 ("an expected value is a control string" "kernel/frames/mini/ask-supp.lisp"
  "(send-kb :babylon-format \"~A\"" "(send-kb :babylon-format"
  "EXPECTED-VALUES-WITH-A-TILDE")
 ("an atom gets no parentheses in the trace" "kernel/rules/mini/mr-mixin.lisp"
  "(if (listp hypothesis)" "(if (lisp hypothesis)" "TRACED-HYPOTHESES")
 ("why not is asked of a function" "kernel/rules/normal/nr-expl.lisp"
  "                      ($send trace-base
                               :get-last-status-identifier term))"
  "                      (funcall trace-base
                               :get-last-status-identifier term))"
  "WHY-NOT-ASKS-THE-PROCESSOR")
 ("a table in German lacks a key of the one in English" "kernel/consat/basic/cp-tab-g.lisp"
  "(defbabylon-entry number-of-restrictions " "(defbabylon-entry number-of-nets "
  "BOTH-LANGUAGES-HAVE-THE-SAME-KEYS" "GERMAN-MENUS-AND-DESCRIPTIONS")
 ("a printed frame lacks its behaviors" "kernel/frames/basic/frames.lisp"
  "		   (get-frame-behaviors a-frame-name)))
	frame-names)"
  "		   (frame-behaviors a-frame-name)))
	frame-names)"
  "PRINTED-DEFINITIONS-CAN-BE-READ-BACK")
 ("the rule sets go elsewhere" "kernel/rules/basic/rules.lisp"
  "(print-rule-set a-rule-set stream)" "(print-rule-set a-rule-set)"
  "PRINTING-TO-A-STREAM")
 ("DEFCLAUSES is misspelled" "kernel/prolog/basic/axioms.lisp" "\"DEFCLAUSES\"" "\"DECLAUSES\""
  "PRINTED-DEFINITIONS-CAN-BE-READ-BACK")
 ("NOT keeps the clauses that were assumed inside it" "kernel/prolog/basic/bp-preds.lisp"
  "	   (succ (cut-reset)
		 (setf subgoals nil)
		 'fail)" "	   (succ (normal-reset)
		 (setf subgoals nil)
		 'fail)"
  "ASSUMPTIONS-ARE-TAKEN-BACK" "PROLOG-PAGE")
 ("a documentation ends at a quotation mark inside" "texi/k1/tasks.lisp"
  "This tag is \\\"throwable\\\" and" "This tag is \"throwable\" and"
  "DOCUMENTATION-WITH-QUOTATION-MARKS")
 ("a parameter has the name of a flavor" "texi/k3/k3-kb.lisp"
  "(defbehavior (compound-unit :define-region-constraint) (slot all-slots a-constraint)"
  "(defbehavior (compound-unit :define-region-constraint) (slot all-slots constraint)"
  "PARAMETERS-THAT-ARE-NOT-FLAVORS")
 ("the default configuration lacks a part" "samples/configs/globalc.lisp"
  "mini-rule-mixin mini-prolog-mixin" "mini-rule-mixin"
  "KNOWLEDGE-BASES-WITHOUT-OPTIONS")
 ("Prolog gets the condition :OR" "kernel/consat/basic/primcstr.lisp"
  "	   (if compiled-condition-flag" "	   (if (null (list compiled-condition-flag))"
  "CONDITIONS-WITH-OR")
 ("a traced constraint doesn't know that its condition is :OR" "kernel/consat/mini/mc-trace.lisp"
  "    'traced-constraint
    :name c-name
    :interface interface
    :relation relation
    :condition condition
    :compiled-condition-flag compiled-condition-flag" "    'traced-constraint
    :name c-name
    :interface interface
    :relation relation
    :condition condition"
  "CONDITIONS-WITH-OR")
 ("what two sets have in common comes in the order of the second" "kernel/consat/basic/bc-fns.lisp"
  "		     (member element set2 :test 'equal)))
		 set1))" "		     (member element set1 :test 'equal)))
		 set2))"
  "VALUES-IN-THE-ORDER-OF-THEIR-APPEARANCE")
 ("the instances come in the opposite order" "kernel/frames/basic/frames.lisp"
  "		   (get (get-frame-name-with-check frame-name) :INSTANCES))))"
  "		   (reverse (get (get-frame-name-with-check frame-name) :INSTANCES)))))"
  "INSTANCES-IN-THE-ORDER-OF-THEIR-DEFINITION")
 (":REMAX changes the list that it was given" "kernel/prolog/basic/axioms.lisp"
  "(remove axiom-set axioms :count 1)" "(delete axiom-set axioms :count 1)"
  "AXIOM-SETS-KEEP-THEIR-LIST")
 ("the default pathname is in no directory of the system" "tty/extens.lisp"
  "babhome^samples>foo" "babhome/samples>foo"
  "DEFAULT-PATHNAME-OF-THE-SYSTEM")
 ("the home directory is stored as a form" "tty/extens.lisp"
  "(push (list \"babhome^\" (namestring" "(push (list \"babhome^\" '(namestring"
  "MODULES-ARE-FOUND")
 ("a module of BABYLON isn't marked as loaded" "babylon.lisp"
  "basic-interface-mixin mini-interface-mixin)" "basic-interface-mixin)"
  "MODULES-LOADED-WITH-BABYLON")
 ("the user is asked about a knowledge base that compiling made" "kernel/meta/kb-core.lisp"
  "(and source (equal source (get kb-name 'compiled-from)))" "nil"
  "DEFINED-WHILE-COMPILING")
 ("a loaded knowledge base is still taken for one that compiling made" "kernel/meta/kb-core.lisp"
  "(remprop kb-name 'compiled-from)" "nil"
  "DEFINED-WHILE-COMPILING")
 ("the package TIME isn't defined before its file is read" "samples/configs/time.lisp"
  "(defpackage \"TIME\"" "(defpackage \"THYME\""
  "EXAMPLES-THROUGH-ASDF")
 ;; Mistakes in the manual
 ("a page shows another value" "docs/overview.md" "=> ((LIGHT THE STOVE))" "=> ((LIGHT THE LAMP))"
  "OVERVIEW-PAGE")
 ("the reference forgets an exported name" "docs/api-reference.md"
  "`retract`, `abolish`" "`retract`"
  "NAMES-IN-THE-REFERENCE")
 ("the reference takes an internal name for an exported one" "packages.lisp"
  "#:send-kb
" "#:send-kb #:send-bab
"
  "NAMES-IN-THE-REFERENCE")
 ("a link leads nowhere" "docs/index.md" "(frames.md)" "(frame.md)"
  "LINKS-BETWEEN-THE-PAGES"))

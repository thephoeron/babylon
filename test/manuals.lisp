;;;; test/manuals.lisp -- results that the documents of BABYLON state.

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

(in-package #:babylon/test)

;;; docs/overview23.md has a table of what the constraint A + B = C makes of some
;;; sets of values. The version of 1992, docs/v2.2/overview22.pdf, has two more
;;; rows. The documents name sets, so the order of the values doesn't count.

(defparameter *table-of-the-overview*
  '(("a = 3 b = 4" (3) (4) (7))
    ("a = (:one-of 4 5) b = (:one-of 3 4)" (4 5) (3 4) (7 8 9))
    ("a = (:one-of 1 2) b = (:one-of 3 4) c = (:one-of 6 7)" (2) (4) (6))
    ("a = (:one-of 3 4) b = (:one-of 5 6) c = (:one-of 1 2)" () () ())
    ("a = (:one-of 3 4 6) c = (:one-of 4 5)" (3 4 6) (-2 -1 0 1 2) (4 5))
    ("b = (:one-of 3 4) c = (:one-of 2 3)" (-2 -1 0) (3 4) (2 3)))
  "Values to start with, and the values of A, B and C that the constraint leaves.")

(deftest table-of-the-overview
    (:suite manuals
     :claim "the constraint A + B = C filters values as the table in the overview says")
  (loop for (start . filtered) in *table-of-the-overview*
        for result = (evaluate (format nil "(load \"samples/kbs/adder.lisp\") ~
                                            (satisfy adder :locally :with ~A)" start))
        do (expect (and (= 3 (length result))
                        (every #'same-set-p filtered (mapcar #'rest result)))
                   start)))

(deftest consistency-of-values
    (:suite manuals
     :claim "SATISFIED-P tells whether values are consistent, as the overview and the manual say")
  (flet ((consistent-p (c)
           (evaluate (format nil "(load \"samples/kbs/adder.lisp\") ~
                                  (satisfied-p adder :with a = 3 b = 4 c = ~D)" c))))
    (expect (consistent-p 7))
    (expect-equal nil (consistent-p 8))))

(defparameter *small-kb*
  "(def-kb-configuration smallc
     (:procs normal-rule-mixin normal-frame-mixin normal-prolog-mixin normal-constraint-mixin
             lisp-mixin free-text-mixin)
     (:interface normal-interface-mixin))
   (def-kb-instance small smallc)
   (defframe thing (slots (size - :possible-values :number) (color red)))
   (definstance thing1 of thing with size = 3)
   (definstance thing2 of thing)
   (defclauses clauses ((p 1)) ((p 2)) ((q _x) <- (p _x)))"
  "The text of a small knowledge base for single questions.")

(defun small (text &rest answers)
  "Evaluate TEXT in the small knowledge base; return as EVALUATE does."
  (apply #'evaluate (concatenate 'string *small-kb* text) answers))

(deftest what-remember-returns
    (:suite manuals
     :claim ":REMEMBER returns NIL for a fact that is known, and :STORE returns the fact, as the manual says")
  (expect-equal (evaluate "'((sky is blue) nil (sky is blue) t)")
                (small "(let ((fact '(sky is blue)))
                          (list (send-kb :eval fact :remember 'x) (send-kb :eval fact :remember 'x)
                                (send-kb :eval fact :store 'x) (send-kb :eval fact :recall 'x)))"))
  (expect-equal '(4 nil t nil)
                (small "(list (<- thing1 :remember 'size '= 4) (<- thing1 :remember 'size '= 4)
                              (<- thing1 :recall 'size '= 4) (<- thing1 :recall 'size '= 5))")))

(deftest text-to-a-length
    (:suite manuals
     :claim "COMPLETE-TO-N adds blanks, or shortens a string and marks it with dots, as the manual says")
  (expect-equal '("abc  " "abc..." "abc")
                (evaluate "(list (complete-to-n \"abc\" 2) (complete-to-n \"abcdefgh\" -2)
                                 (complete-to-n \"abc\" 0))")))

(deftest printing-a-clause
    (:suite manuals
     :claim "PRINT-CLAUSE returns the text without a stream and an empty string with one, as the manual says")
  (expect-equal '("L:((P" "_X)" "<-" "(Q" "_X))")
                (words (evaluate "(print-clause '((p _x) (q _x)) \"L:\" nil)")))
  (expect-equal "" (evaluate "(print-clause '((p _x) (q _x)) \"L:\" (make-broadcast-stream))")))

(deftest reading-and-setting-a-slot
    (:suite manuals
     :claim "the forms that get and set a slot from outside of a behavior agree")
  (expect-equal '(3 3 5 5)
                (small "(list (get-value 'thing1 'size) (<- thing1 size)
                              (progn (put-value 'thing1 'size 5) (get-value 'thing1 'size))
                              (<- thing1 :get 'size))")))

(deftest unknown-messages
    (:suite manuals
     :claim "an unknown message is an error that names the configuration and the message, as in 1992")
  (expect-equal '("SMALLC" ":WHICH-OERATIONS")
                (handler-case (small "(send-kb :which-oerations)")
                  (error (condition)
                    (let ((*package* (find-package "BABYLON")))
                      (loop for word in '("SMALLC" ":WHICH-OERATIONS")
                            when (search word (princ-to-string condition)) collect word))))))

;;; extra.kb is the file that a session of ExTra wrote on June 20, 1994.

(deftest instances-saved-in-1994
    (:suite manuals
     :claim "the instances that version 2.3 saved in extra.kb read back, and are saved the same way")
  (let ((forms (with-input-from-string (in (join (mapcar (lambda (line) (string-right-trim " " line))
                                                         (lines-of "../extra.kb"))))
                 (call-in-babylon (lambda ()
                                    (loop for form = (read in nil in)
                                          until (eq form in)
                                          collect form))))))
    (expect-equal 14 (length forms))
    (call-with-session
     (lambda ()
       ;; samples/configs/time.lisp needs a package that extrac.lisp defines,
       ;; and extrac.lisp needs time.lisp.
       (unless (find-package "TIME")
         (make-package "TIME" :use '("COMMON-LISP")))
       (export (mapcar (lambda (name) (intern name "TIME"))
                       '("PRINT-UNIVERSAL-TIME" "PRINT-CURRENT-TIME"
                         "PARSE-UNIVERSAL-TIME" "TIME-DIFFERENCE"))
               "TIME")
       (dolist (file '("configs/time" "configs/extrac" "kbs/extra"))
         (load (format nil "samples/~A.lisp" file)))
       (mapc #'eval forms)
       (dolist (form forms)
         (expect-equal form (babylon::send-fp :save-instance (second form)))))
     '())))

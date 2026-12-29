;;;; test/suite.lisp -- the suites, and how a test talks to BABYLON.

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

(in-package #:babylon/test)

;;; Run the tests with (asdf:test-system "babylon"), or
;;; (cl-falsify:run 'babylon/test:all).
;;;
;;; The tests record what BABYLON does. Each states a claim that a run could
;;; show to be false; a pass corroborates the claim and never proves it. Tests
;;; of one fixed case run once. Tests over drawn inputs run 150 trials and ask
;;; for a failure rate below 1/50 at 95% confidence.
;;;
;;; Most tests replay a file of test/transcripts/ (see transcript.lisp). The
;;; others evaluate text that is read in the package BABYLON, because a
;;; knowledge base and the answers to its questions belong there.
;;;
;;; No string in these files spans two lines, and the files that a test reads
;;; are read line by line, so the tests give the same result whether a
;;; checkout has LF or CR LF line endings.

(defsuite all
  :documentation "Every test of BABYLON.")
(defsuite consultations :parent all
  :documentation "The knowledge bases of samples/, consulted with fixed answers.")
(defsuite session-1992 :parent all
  :documentation "What a session of BABYLON 2.2 printed in 1992.")
(defsuite manuals :parent all
  :documentation "Results that the documents of BABYLON state.")
(defsuite processors :parent all
  :documentation "The processors for frames, rules, Prolog, constraints and free text.")
(defsuite messages :parent all
  :documentation "The tables of messages, in English and in German.")
(defsuite interface :parent all
  :documentation "The package, the systems and the documentation.")
(defsuite mistakes :parent all
  :documentation "What BABYLON says to a mistake.")
(defsuite defects :parent all
  :documentation "Known defects, as they behave today.")

;;; The translation of babhome^ in tty/extens.lisp is stored as a form, so
;;; BAB-REQUIRE stops wherever a file isn't loaded yet. Until that is repaired,
;;; the tests store the directory itself. With *RECOMPILE* false, BAB-REQUIRE
;;; loads a source file as it is, and compiles nothing into the checkout.

(defparameter *root* (asdf:system-source-directory "babylon")
  "The root of the repository.")

(defparameter *original-translations* babylon::*babylon-translations*
  "The translations of file names, as BABYLON sets them when it loads.")

(defparameter *this-checkout*
  (cons (list "babhome^" (namestring *root*))
        (remove "babhome^" babylon::*babylon-translations* :key #'first :test #'string-equal))
  "The translations of file names, with the directory of this checkout.")

(defparameter *loaded-modules* babylon::*babylon-modules*
  "The modules that are loaded with BABYLON itself.")

(defun forget-knowledge-bases ()
  "Leave BABYLON without a knowledge base."
  (dolist (name babylon::*known-knowledge-bases*)
    (setf (symbol-value name) nil))
  (setf babylon::*known-knowledge-bases* '()
        babylon::*current-knowledge-base* nil))

(defun call-in-babylon (function)
  "Call FUNCTION with what BABYLON reads and prints with set to known values.
The clauses that it defines are gone afterwards."
  (let ((*package* (find-package "BABYLON"))
        (*readtable* (copy-readtable nil))
        (*read-base* 10)
        (*read-default-float-format* 'single-float)
        (*print-base* 10)
        (*print-radix* nil)
        (*print-case* :upcase)
        (*print-circle* nil)
        (*print-escape* t)
        (*print-gensym* t)
        (*print-length* nil)
        (*print-level* nil)
        (*print-lines* nil)
        (*print-pretty* nil)
        (*print-readably* nil)
        (*load-verbose* nil)
        (*load-print* nil)
        (*compile-verbose* nil)
        (*compile-print* nil)
        (*default-pathname-defaults* *root*)
        (babylon::*babylon-translations* *this-checkout*)
        (babylon::*recompile* nil)
        (babylon::*babylon-modules* *loaded-modules*)
        (babylon::*axiom-sets* '())
        (babylon::*language* 'babylon::english))
    (unwind-protect (handler-bind ((warning #'muffle-warning))
                      (funcall function))
      (mapc #'babylon::remove-all-clauses babylon::*axiom-sets*))))

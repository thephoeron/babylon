;;;; test/messages.lisp -- the tables of messages.

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

(in-package #:babylon/test)

(defparameter *tables*
  '(babylon::babylon-io-table babylon::frame-io-table babylon::rule-io-table
    babylon::prolog-io-table babylon::constraint-io-table babylon::free-text-io-table
    babylon::cmd-table)
  "The names of the tables of messages.")

(defparameter *languages* '(babylon::english babylon::german)
  "The languages of the messages.")

(defun entries (table language)
  "The entries of TABLE in LANGUAGE, as a list of (KEY VALUE)."
  (let ((entries '()))
    (maphash (lambda (key value) (push (list key value) entries)) (get table language))
    entries))

(defun strings-in (value)
  "The strings in VALUE, an entry of a table: a string, or a tree that holds some."
  (cond ((stringp value) (list value))
        ((consp value) (append (strings-in (car value)) (strings-in (cdr value))))
        (t '())))

(defun control-arguments (string)
  "Arguments that fit STRING as a control string: one for each directive that
takes one, and an empty list for ~{ with all that it holds."
  (loop with position = 0
        for tilde = (position #\~ string :start position)
        while tilde
        append (let* ((end (position-if-not (lambda (character)
                                              (find character "0123456789,:@'"))
                                            string :start (1+ tilde)))
                      (directive (char-upcase (char string end))))
                 (setf position (1+ end))
                 (case directive
                   ((#\S #\A) (list "text"))
                   (#\D (list 1))
                   (#\C (list #\c))
                   (#\[ (if (find #\@ string :start tilde :end end)
                             '()
                             (list t)))
                   (#\{ (setf position (+ 2 (search "~}" string :start2 position)))
                    (list '()))
                   (#\? (list "text" '()))
                   (t '())))))

(deftest control-strings
    (:suite messages
     :claim "FORMAT understands each message in the tables, in either language")
  (let ((count 0))
    (dolist (table *tables*)
      (dolist (language *languages*)
        (loop for (key value) in (entries table language)
              do (dolist (string (strings-in value))
                   (incf count)
                   (expect (handler-case
                               (stringp (apply #'format nil string (control-arguments string)))
                             (error () nil))
                           (format nil "~A ~A ~A" table language key))))))
    ;; There are 906 strings in 2.4.0, so an empty table shows here.
    (expect (< 800 count))))

(deftest both-languages-take-the-same-arguments
    (:suite messages
     :claim "a message in English and in German takes the same arguments")
  (dolist (table *tables*)
    (loop for (key english) in (entries table 'babylon::english)
          for german = (gethash key (get table 'babylon::german))
          when (and (stringp english) (stringp german))
            do (expect (equal (control-arguments english) (control-arguments german))
                       (format nil "~A ~A" table key)))))

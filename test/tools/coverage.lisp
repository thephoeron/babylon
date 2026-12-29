;;;; test/tools/coverage.lisp

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

;;;; What the tests reach, on SBCL. From the root of the repository:
;;;;   sbcl --non-interactive --no-userinit --load test/tools/coverage.lisp
;;;; writes an HTML report of sb-cover to coverage/, prints the totals of each file,
;;;; and lists the methods that no test calls. DEF$METHOD copies the body of a
;;;; method, so sb-cover can't see into most of them; the list stands in for that.

(load (merge-pathnames "quicklisp/setup.lisp" (user-homedir-pathname)))
(require :sb-cover)
(push (uiop:getcwd) asdf:*central-registry*)
(ql:quickload "cl-falsify" :silent t)
(ql:quickload "fmcs" :silent t)
(declaim (optimize sb-cover:store-coverage-data))
(asdf:load-system "babylon" :force '("babylon"))
(declaim (optimize (sb-cover:store-coverage-data 0)))
(ql:quickload "babylon/test" :silent t)

(defpackage #:babylon-coverage
  (:use #:cl))

(in-package #:babylon-coverage)

(defvar *calls* (make-hash-table :test #'equal)
  "How often each method was called, by its flavor, qualifier and selector.")

(defun flavors-of-babylon ()
  "The flavors that BABYLON defines when it is loaded."
  (let ((flavors '()))
    (do-symbols (symbol "BABYLON" (remove-duplicates flavors))
      (when (and (eq (symbol-package symbol) (find-package "BABYLON"))
                 (fmcs:flavorp symbol))
        (push symbol flavors)))))

(defun accessor-names (flavor)
  "The messages that get and set a slot of FLAVOR, which fmcs answers itself."
  (loop for slot in (fmcs::mcs-slot-value (symbol-value flavor) (fmcs::index-of-all-slots))
        for name = (symbol-name slot)
        collect (intern name "KEYWORD")
        collect (intern (concatenate 'string "SET-" name) "KEYWORD")))

(defun count-calls (flavor)
  "Put a counter in front of each method that FLAVOR defines, apart from its accessors."
  (maphash (lambda (selector entry)
             (unless (member selector (accessor-names flavor))
               (dolist (method (fmcs::method-entry-methods-list entry))
                 (let ((key (list flavor (first method) selector))
                       (function (rest method)))
                   (setf (gethash key *calls*) 0
                         (rest method) (lambda (&rest arguments)
                                         (incf (gethash key *calls*))
                                         (apply function arguments)))))
               (setf (fmcs::method-entry-combined-method entry) nil)))
           (fmcs::mcs-slot-value (symbol-value flavor) (fmcs::index-of-methods))))

(defun cells (line)
  "The texts between the tags of LINE, a row of the index that sb-cover writes."
  (loop with start = 0
        for open = (position #\< line :start start)
        while open
        for text = (string-trim " " (subseq line start open))
        when (plusp (length text)) collect text
          do (setf start (1+ (or (position #\> line :start open) (1- (length line)))))))

(defun print-totals (index)
  "Print the rows of INDEX, the first page of the report."
  (format t "~&file, expressions covered, of, percent, branches covered, of, percent~%")
  (with-open-file (in index)
    (loop for line = (read-line in nil)
          while line
          do (loop for start = (search "<tr class='" line)
                     then (search "<tr class='" line :start2 end)
                   while start
                   for end = (or (search "</tr>" line :start2 start) (length line))
                   for cells = (cells (subseq line start end))
                   when (= 7 (length cells)) do (format t "~&~{~A~^  ~}~%" cells)))))

(defun print-methods-without-a-call ()
  "Print the methods that no test called, sorted by flavor."
  (let ((quiet '()))
    (maphash (lambda (key calls) (when (zerop calls) (push key quiet))) *calls*)
    (format t "~&~D of ~D methods called; not called:~%"
            (- (hash-table-count *calls*) (length quiet)) (hash-table-count *calls*))
    (dolist (key (sort quiet #'string< :key #'prin1-to-string))
      (format t "~&~{~A ~S ~S~}~%" key))))

(mapc #'count-calls (flavors-of-babylon))
(cl-falsify:run 'babylon/test:all :seed 20261229)
(sb-cover:report (merge-pathnames "coverage/" (uiop:getcwd)))
(print-totals (merge-pathnames "coverage/cover-index.html" (uiop:getcwd)))
(print-methods-without-a-call)
(uiop:quit 0)

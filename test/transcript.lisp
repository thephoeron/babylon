;;;; test/transcript.lisp -- replaying a session with BABYLON.

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

(in-package #:babylon/test)

;;; A transcript looks like the screen of a session:
;;;
;;;   BABYLON> (send-kb :start-kb)
;;;
;;;        Is this true: ANIMAL HAS HAIR {no}
;;;        Is this true: ANIMAL GIVES MILK {yes}
;;;   ...
;;;   => NIL
;;;
;;; Each form after the prompt is read in the package BABYLON and evaluated.
;;; {no} is what the user types, followed by Return. The rest is what BABYLON
;;; prints, and the last line of each step holds the value of the form. What
;;; stands above the first prompt is a comment. The files hold ASCII only.
;;;
;;; tools/record-transcripts.lisp writes the files anew after an intended change.

(defparameter *prompt* "BABYLON> "
  "What a line starts with that holds a form to evaluate.")

(defvar *transcript* nil
  "The stream that collects what BABYLON prints, or NIL outside of a session.")

(defvar *answers* '()
  "The answers still to give, as strings.")

(defun string-stream-for (answer)
  "An input stream that holds ANSWER and a newline."
  (make-string-input-stream (format nil "~A~%" answer)))

(defvar *answer-stream* 'string-stream-for
  "The function that makes the input stream for one answer.")

(defun next-answer ()
  "A dialog stream that holds the next answer alone, and prints to the transcript."
  (when (null *answers*)
    (error "BABYLON asks a question that the transcript doesn't answer."))
  (make-two-way-stream (funcall *answer-stream* (pop *answers*)) *transcript*))

;;; BABYLON clears the input after each answer. On some Lisps that empties a
;;; string stream, so each question gets a stream of its own, just before the
;;; method that asks reads from it. Outside of a session nothing changes.

(macrolet ((answer-before (&rest messages)
             "Give an answer to each of MESSAGES that asks for one."
             `(progn
                ,@(loop for message in messages
                        collect `(fmcs:def$method (babylon::tty-dialog-mixin :before ,message)
                                     (&rest arguments)
                                   (declare (ignore arguments))
                                   (when *transcript*
                                     (setf babylon::dialog-stream (next-answer))))))))
  (answer-before :babylon-read :choose-from-menu :mult-choose-from-menu
                 :confirm :type-end-to-continue :prompt-for-input))

(defun call-with-session (function answers)
  "Call FUNCTION in a session without knowledge bases, where the user gives
ANSWERS. Return its values."
  (let* ((*transcript* (make-string-output-stream))
         (*answers* answers)
         (babylon::*default-dialog-stream*
           (make-two-way-stream (make-string-input-stream "") *transcript*))
         (*standard-output* *transcript*))
    (forget-knowledge-bases)
    (unwind-protect (call-in-babylon function)
      (forget-knowledge-bases))))

;;; Reading a transcript

(defun lines-of (file &key (external-format :default))
  "The lines of FILE, a name relative to test/, without carriage returns."
  (with-open-file (in (merge-pathnames file (merge-pathnames "test/" *root*))
                      :external-format external-format)
    (loop for line = (read-line in nil)
          while line
          collect (string-right-trim '(#\Return) line))))

(defun prompt-p (line)
  "True when LINE starts with the prompt."
  (eql 0 (search *prompt* line)))

(defun join (lines)
  "LINES as one string, each with a newline at its end."
  (format nil "~{~A~%~}" lines))

(defun split-answers (text)
  "TEXT without the answers in braces, and the list of those answers."
  (loop with start = 0
        for open = (position #\{ text :start start)
        collect (subseq text start open) into parts
        while open
        collect (let ((close (position #\} text :start open)))
                  (setf start (1+ close))
                  (subseq text (1+ open) close))
          into answers
        finally (return (values (apply #'concatenate 'string parts) answers))))

(defun steps (lines)
  "The steps of a transcript: a list of (TEXT FORM-END) for each prompt in LINES,
where TEXT starts with the form, and the comment above the first."
  (loop with rest = (member-if #'prompt-p lines)
        while rest
        collect (let ((next (member-if #'prompt-p (rest rest))))
                  (prog1 (join (cons (subseq (first rest) (length *prompt*))
                                     (ldiff (rest rest) next)))
                    (setf rest next)))))

(defun parse-step (text)
  "The form at the start of TEXT, what follows it, and the answers in there."
  (multiple-value-bind (form end) (read-from-string text)
    (multiple-value-bind (expected answers)
        (split-answers (subseq text (1+ (position #\Newline text :start (1- end)))))
      (values form expected answers))))

;;; Comparing

(defun blank-p (character)
  "True when CHARACTER is blank space of any kind."
  (member (char-code character) '(9 10 13 32)))

(defun words (text)
  "The words of TEXT."
  (loop with start = 0
        for from = (position-if-not #'blank-p text :start start)
        while from
        collect (let ((to (or (position-if #'blank-p text :start from) (length text))))
                  (setf start to)
                  (subseq text from to))))

(defun lines (text)
  "The lines of TEXT, without the blanks at their ends."
  (with-input-from-string (in text)
    (loop for line = (read-line in nil)
          while line
          collect (string-right-trim " " line))))

(defun columns-known-p ()
  "True when this Lisp knows the column of the string stream below a two-way
stream, so that ~T and ~& work there. The standard lets FORMAT do without."
  (let* ((out (make-string-output-stream))
         (stream (make-two-way-stream (make-string-input-stream "") out)))
    (format stream "ab~10Tc~%~&")
    (string= (format nil "ab        c~%") (get-output-stream-string out))))

(defun run-form (form)
  "Evaluate FORM in a session; return what it prints, with its value at the end.
What a Lisp says while it loads a file, and what LOAD returns, is its own affair."
  (let ((value (eval form))
        (printed (get-output-stream-string *transcript*)))
    ;; Emptying a string stream doesn't take its column back to 0 on every Lisp.
    (terpri *transcript*)
    (get-output-stream-string *transcript*)
    (if (eq 'load (first form))
        (format nil "=> T~%")
        (format nil "~A~&=> ~S~%" printed value))))

(defun without-bars (text)
  "TEXT without the bars that some Lisps put around a symbol like _0, a potential number."
  (remove #\| text))

(defun differences (name &key (layout t))
  "Replay the transcript called NAME. Return a list of (FORM EXPECTED PRINTED),
one for each step that differs. Lines are compared, blanks at their ends and bars apart.
With LAYOUT false, or on a Lisp that doesn't know the column, words are."
  (let ((split (if (and layout (columns-known-p)) #'lines #'words))
        (steps (steps (lines-of (format nil "transcripts/~A.txt" name)))))
    (call-with-session
     (lambda ()
       (loop for text in steps
             for (form expected printed) = (multiple-value-bind (form expected answers)
                                               (parse-step text)
                                             (setf *answers* answers)
                                             (list form
                                                   (funcall split (without-bars expected))
                                                   (funcall split (without-bars (run-form form)))))
             unless (equal expected printed)
               collect (list form expected printed)
             when *answers*
               collect (list form :answers-left *answers*)))
     '())))

;;; Single forms

(defun evaluate (text &rest answers)
  "The value of the last form in TEXT, read in BABYLON, and what it prints.
The user gives ANSWERS."
  (let ((value nil))
    (values (call-with-session
             (lambda ()
               (with-input-from-string (in text)
                 (loop for form = (read in nil in)
                       until (eq form in)
                       do (setf value (eval form))))
               (setf value (list value (get-output-stream-string *transcript*)))
               (first value))
             answers)
            (second value))))

(defun stops-p (text &rest answers)
  "True when an error stops the evaluation of the forms in TEXT."
  (handler-case (progn (apply #'evaluate text answers) nil)
    (error () t)))

(defun printed-words (text &rest answers)
  "The words that BABYLON prints while it evaluates the forms in TEXT."
  (words (nth-value 1 (apply #'evaluate text answers))))

(defun same-set-p (list other)
  "True when LIST and OTHER have the same elements, in any order."
  (and (= (length list) (length other))
       (null (set-exclusive-or list other :test #'equal))))

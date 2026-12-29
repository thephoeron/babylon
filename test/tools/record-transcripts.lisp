;;;; test/tools/record-transcripts.lisp

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

;;;; Writes transcripts of test/transcripts/ anew, after an intended change of what
;;;; BABYLON prints. From the root of the repository, on SBCL:
;;;;   sbcl --non-interactive --no-userinit --load test/tools/record-transcripts.lisp NAME ...
;;;; It keeps the comment, the forms and the answers of each file that is named,
;;;; and replaces the rest by what BABYLON prints today. Without a name it takes
;;;; them all. Read the difference that git shows before you keep it: a transcript
;;;; is worth as much as the care taken there. To make a new one, write a file with
;;;; the forms, and all the answers of a form below it, each in braces.

(load (merge-pathnames "quicklisp/setup.lisp" (user-homedir-pathname)))
(push (uiop:getcwd) asdf:*central-registry*)
(ql:quickload "babylon/test" :silent t)

(in-package #:babylon/test)

(defclass marked-answer (sb-gray:fundamental-character-input-stream)
  ((answer :initarg :answer :reader answer
           :documentation "What the user types.")
   (stream :initform nil :accessor answer-stream
           :documentation "The string stream below, made when the first character is read."))
  (:documentation "The stream of one answer. It writes the answer, in braces, into
the transcript at the moment BABYLON starts to read it."))

(defmethod answer-stream :before ((stream marked-answer))
  (unless (slot-value stream 'stream)
    (format *transcript* "{~A}" (answer stream))
    (setf (slot-value stream 'stream) (string-stream-for (answer stream)))))

(defmethod sb-gray:stream-read-char ((stream marked-answer))
  (read-char (answer-stream stream) nil :eof))

(defmethod sb-gray:stream-unread-char ((stream marked-answer) character)
  (unread-char character (answer-stream stream)))

(defmethod sb-gray:stream-clear-input ((stream marked-answer))
  nil)

(defun marked-stream-for (answer)
  "A stream for ANSWER that marks where it is read."
  (make-instance 'marked-answer :answer answer))

(defun record (file)
  "Write the transcript in FILE anew."
  (let* ((lines (lines-of file))
         (comment (ldiff lines (member-if #'prompt-p lines)))
         (*answer-stream* 'marked-stream-for)
         (text (call-with-session
                (lambda ()
                  (loop for text in (steps lines)
                        collect (multiple-value-bind (form expected answers) (parse-step text)
                                  (declare (ignore expected))
                                  (setf *answers* answers)
                                  (let ((end (nth-value 1 (read-from-string text))))
                                    (format nil "~A~A~%~A" *prompt*
                                            (string-right-trim '(#\Newline) (subseq text 0 end))
                                            (run-form form))))))
                '())))
    (with-open-file (out file :direction :output :if-exists :supersede)
      (format out "~A" (join comment))
      (dolist (line (lines (apply #'concatenate 'string text)))
        (write-line line out)))
    (format t "~&~A~%" (file-namestring file))))

(let* ((files (directory (merge-pathnames "test/transcripts/*.txt" *root*)))
       (arguments (uiop:raw-command-line-arguments))
       (named (remove-if-not (lambda (file)
                               (member (pathname-name file) arguments :test #'string=))
                             files)))
  ;; BABYLON doesn't print the text of session-1992-print-rule yet: see defects.lisp.
  (mapc #'record (or named (remove "session-1992-print-rule" files
                                   :key #'pathname-name :test #'string=))))
(uiop:quit 0)

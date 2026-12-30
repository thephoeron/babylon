;;;; test/pages.lisp -- the examples of the user's manual.

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

(in-package #:babylon/test)

;;; The pages of the user's manual in docs/ show examples in blocks that start with
;;; ```lisp. After a form stands what it does:
;;;
;;;   (send-kb :start-kb)
;;;   ;; prints:
;;;   ;;      Is this true: ANIMAL HAS HAIR {no}
;;;   => NIL
;;;
;;; {no} is what the user types, followed by Return. A longer value goes on in
;;; indented lines. ";; signals:" stands before the message of an error. The
;;; examples of a page run in order, in a session of their own, and in the package
;;; BABYLON. Words are compared, without the bars around symbols like _0. A form
;;; that prints something has to show it, and one without a value isn't checked for
;;; it.

(defparameter *pages*
  '("overview" "basic-usage" "frames" "rules" "prolog" "constraints" "free-text"
    "terminal" "api-reference")
  "The pages of the user's manual, in docs/, in the order of its index.")

(defun page-lines (page)
  "The lines of the page called PAGE."
  (lines-of (format nil "../docs/~A.md" page) :external-format uiop:*utf-8-external-format*))

(defun starts-with-p (start line)
  "True when LINE starts with START."
  (eql 0 (search start line)))

(defun blocks (lines)
  "The text of each block of examples in LINES, as strings."
  (loop with rest = (member "```lisp" lines :test #'string=)
        while rest
        collect (let ((end (member "```" rest :test #'string=)))
                  (prog1 (join (ldiff (rest rest) end))
                    (setf rest (member "```lisp" end :test #'string=))))))

(defun skip-blank-lines (text start)
  "The position in TEXT, from START, where a line begins that isn't blank, or the end."
  (let ((next (position-if-not #'blank-p text :start start)))
    (if next
        (let ((newline (position #\Newline text :start start :end next :from-end t)))
          (if newline (1+ newline) start))
        (length text))))

(defun line-end (text start)
  "The position of the newline that ends the line at START in TEXT, or the end."
  (or (position #\Newline text :start start) (length text)))

(defun outcome-of (text start)
  "What TEXT says from START about the form that ends there: what it prints, its
value, and the message of its error, each a string or NIL. The last value is the
position behind that."
  (let ((outcome (list :prints nil :value nil :signals nil))
        (key nil))
    (loop for from = start then (1+ to)
          while (< from (length text))
          for to = (line-end text from)
          for line = (subseq text from to)
          for (new-key . skip) = (cond ((starts-with-p ";; prints:" line) '(:prints . 10))
                                       ((starts-with-p ";; signals:" line) '(:signals . 11))
                                       ((starts-with-p "=>" line) '(:value . 2))
                                       ((and (eq key :value) (starts-with-p " " line)) '(:value . 0))
                                       ((and key (not (eq key :value)) (starts-with-p ";;" line))
                                        (cons key 2)))
          while new-key
          do (setf key new-key
                   (getf outcome key) (format nil "~@[~A~]~A~%" (getf outcome key)
                                              (subseq line skip)))
          finally (return (values (getf outcome :prints) (getf outcome :value)
                                  (getf outcome :signals) from)))))

(defun examples-in (text)
  "The examples in TEXT, a block: a list of (FORM PRINTS VALUE SIGNALS) for each form."
  (loop with start = 0
        with length = (length text)
        while (< (setf start (skip-blank-lines text start)) length)
        if (char= #\; (char text start))
          do (setf start (min length (1+ (line-end text start))))
        else
          collect (multiple-value-bind (form end) (read-from-string text t nil :start start)
                    (multiple-value-bind (prints value signals next)
                        (outcome-of text (if (char= #\Newline (char text (1- end)))
                                             end
                                             (min length (1+ (line-end text end)))))
                      (setf start next)
                      (list form prints value signals)))))

(defun comparable (text)
  "The words of TEXT, a string or NIL, as they are compared."
  (words (without-bars (or text ""))))

(defun run-example (example)
  "Run EXAMPLE. Return what is wrong with it as a list, or NIL."
  (destructuring-bind (form prints value signals) example
    (multiple-value-bind (printed answers) (split-answers (or prints ""))
      (setf *answers* answers)
      (let* ((message nil)
             (result (handler-case (eval form)
                       (error (condition) (setf message (princ-to-string condition)) nil)))
             (actual (get-output-stream-string *transcript*)))
        (append
         (unless (equal (comparable printed) (comparable actual))
           (list :prints actual))
         (unless (if signals
                     ;; Some Lisps put the name of the function before the message.
                     (search (comparable signals) (comparable message) :test #'equal)
                     (null message))
           (list :signals message))
         (unless (or (null value) message
                     (equal (comparable value) (comparable (prin1-to-string result))))
           (list :value result))
         (when *answers*
           (list :answers-left *answers*)))))))

(defun page-differences (page)
  "Run the examples on PAGE. Return those that differ, with what they do instead,
and as a second value how many examples there are."
  (let ((count 0))
    (values (call-with-session
             (lambda ()
               (loop for text in (blocks (page-lines page))
                     append (loop for example in (examples-in text)
                                  for difference = (run-example example)
                                  do (incf count)
                                  when difference
                                    collect (cons (first example) difference))))
             '())
            count)))

(defun page-in-order-p (page)
  "Run the examples on PAGE, and expect each to do what the page shows."
  (multiple-value-bind (differences count) (page-differences page)
    (expect (plusp count) page)
    (expect-equal '() differences)))

(deftest overview-page
    (:suite pages :claim "the examples in docs/overview.md do what the page shows")
  (page-in-order-p "overview"))

(deftest basic-usage-page
    (:suite pages :claim "the examples in docs/basic-usage.md do what the page shows")
  (page-in-order-p "basic-usage"))

(deftest frames-page
    (:suite pages :claim "the examples in docs/frames.md do what the page shows")
  (page-in-order-p "frames"))

(deftest rules-page
    (:suite pages :claim "the examples in docs/rules.md do what the page shows")
  (page-in-order-p "rules"))

(deftest prolog-page
    (:suite pages :claim "the examples in docs/prolog.md do what the page shows")
  (page-in-order-p "prolog"))

(deftest constraints-page
    (:suite pages :claim "the examples in docs/constraints.md do what the page shows")
  (page-in-order-p "constraints"))

(deftest free-text-page
    (:suite pages :claim "the examples in docs/free-text.md do what the page shows")
  (page-in-order-p "free-text"))

(deftest terminal-page
    (:suite pages :claim "the examples in docs/terminal.md do what the page shows")
  (page-in-order-p "terminal"))

(deftest api-reference-page
    (:suite pages :claim "the examples in docs/api-reference.md do what the page shows")
  (page-in-order-p "api-reference"))

;;; The reference, and the links

(defun code-words (line)
  "The words in LINE that stand between backquotes, without parentheses and quotes."
  (loop with start = 0
        for open = (position #\` line :start start)
        for close = (and open (position #\` line :start (1+ open)))
        while close
        append (words (substitute-if #\Space (lambda (character) (find character "()[]{}',;"))
                                     (subseq line (1+ open) close)))
        do (setf start (1+ close))))

(deftest names-in-the-reference
    (:suite pages
     :claim "the API reference has every exported symbol, and marks those that aren't exported")
  (let* ((text (page-lines "api-reference"))
         (names (loop for line in text
                      append (code-words (if (starts-with-p "### " line)
                                             (format nil "`~A`" (subseq line 4))
                                             line))))
         (babylon (find-package "BABYLON")))
    (do-external-symbols (symbol babylon)
      (expect (find (symbol-name symbol) names :test #'string-equal) (symbol-name symbol)))
    (dolist (name names)
      (when (and (starts-with-p "babylon::" name) (string/= "babylon::" name))
        (expect (eq :internal (nth-value 1 (find-symbol (string-upcase (subseq name 9)) babylon)))
                name)))))

(defun anchor-of (heading)
  "The anchor that a heading gets on the site: lower case, with a hyphen for each
blank, and without other punctuation."
  (substitute #\- #\Space
              (remove-if-not (lambda (character)
                               (or (alphanumericp character) (find character " -_")))
                             (string-downcase heading))))

(defun headings-of (page)
  "The anchors of the headings on PAGE."
  (loop for line in (page-lines page)
        for level = (position #\# line :test-not #'char=)
        when (and level (< 1 level) (char= #\Space (char line level)))
          collect (anchor-of (subseq line (1+ level)))))

(defun links-in (line)
  "The targets of the links in LINE."
  (loop with start = 0
        for open = (search "](" line :start2 start)
        for close = (and open (position #\) line :start open))
        while close
        collect (subseq line (+ 2 open) close)
        do (setf start close)))

(deftest links-between-the-pages
    (:suite pages
     :claim "the links between the pages of the manual lead to a page or a heading that exists, and the index names every page")
  (dolist (page (cons "index" *pages*))
    (dolist (link (mapcan #'links-in (page-lines page)))
      (unless (search "://" link)
        (let* ((hash (position #\# link))
               (file (subseq link 0 hash))
               (target (if (string= "" file) page (subseq file 0 (position #\. file :from-end t)))))
          (expect (or (string= "" file)
                      (probe-file (merge-pathnames (concatenate 'string "docs/" file) *root*)))
                  link)
          (when hash
            (expect (find (subseq link (1+ hash)) (headings-of target) :test #'string=)
                    link))))))
  (let ((links (mapcan #'links-in (page-lines "index"))))
    (dolist (page *pages*)
      (expect (find (format nil "~A.md" page) links :test #'string=) page))))

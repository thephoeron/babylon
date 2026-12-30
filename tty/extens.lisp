;;; -*- Mode: Lisp; Syntax: Common-Lisp; Base: 10; Package: BABYLON -*-

(in-package "BABYLON")

;;           Copyright   1989    BY
;;           G M D
;;           Postfach 1240
;;           D-5205 St. Augustin
;;           FRG



;;  AUTHOR:  E. Gross
;;  DATE:    January 1989

;;------------------------------------------------------------------------

(defun make-local-pathname (bab-path host type)
  "The pathname of the file that BAB-PATH names, with > after each directory.
TYPE is SOURCE for a Lisp file, BIN for a file that the compiler of this Lisp
writes, or the name of another type. HOST is ignored."
  (declare (ignore host))
  (let ((true-type (case type
                     (source "lisp")
                     (bin    (pathname-type (compile-file-pathname "foo.lisp")))
                     (t      (string-downcase type)))))
    (merge-pathnames (substitute #\/ #\> bab-path)
                     (concatenate 'string "/foo." true-type))))

(setf *trans-path-fkt*  #'make-local-pathname)


;; DEFBABYLON-TRANSLATION doesn't evaluate its arguments, so this one is stored without it.
(push (list "babhome^" (namestring (asdf:system-source-directory :babylon)))
      *babylon-translations*)
(defbabylon-translation "fmcs^"     "babhome^fmcs>")
(defbabylon-translation "tty^"      "babhome^tty>")

(defbabylon-translation "basic-interface-mixin" "b-interf")
(defbabylon-translation "mini-interface-mixin"  "m-interf")

(setq *babylon-module-search-path*
      '("tty^modules>" "modules^" "configs^"))

;;-----------------------------------------------------------------
;;              system dependencies
;;-----------------------------------------------------------------

(defmacro baberror (fstr &rest args)
  "Signal an error with the control string FSTR and its ARGS."
 `(error ,fstr ,@args))


(defun babpprint (object &optional stream)
  "Pretty-print OBJECT to STREAM, on a new line."
  (pprint object stream))

;;-----------------------------------------------------------------

; (defun ignore (x) x)      ;;; use (declare (ignore ...))

(defun get-prompt-string ()
  "The prompt of BABYLON."
  "> ")

(defun load-user-babylon-init-file ()
  "Load the file .babylon in the home directory of the user, if there is one."
  (load (merge-pathnames ".babylon" (user-homedir-pathname))
	:verbose nil :if-does-not-exist nil))

(defun get-babylon-default-pathname (&optional (type 'system))
  "A pathname with the defaults for the files of the system, or with TYPE USER for
those of the user."
  (cond ((eq type 'system)
	 (transform-pathstring "babhome/samples>foo" 'source))
	((eq type 'user)
	 (merge-pathnames "foo.cl" (user-homedir-pathname)))))


(defun merge-babylon-pathnames (name default)
  "The pathname NAME, with the parts that it lacks taken from DEFAULT."
  (merge-pathnames name default))


;;-----------------------------------------------------------------

(defun get-stream-for-dialog ()
  "The stream of the dialog with the user."
  *standard-output*)

;;; eof

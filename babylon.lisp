(in-package :babylon)

;;------------------------------------------------------------------------

;; ASDF has loaded these modules, so BAB-REQUIRE needn't look for them.

(mapc #'bab-provide
      '(common meta free-text-mixin
        basic-frame-mixin mini-frame-mixin normal-frame-mixin
        basic-rule-mixin mini-rule-mixin normal-rule-mixin
        basic-prolog-mixin mini-prolog-mixin normal-prolog-mixin
        basic-constraint-mixin mini-constraint-mixin normal-constraint-mixin
        basic-interface-mixin mini-interface-mixin))

(defun babylon-hello ()
  "Print the name and the version of BABYLON on the terminal."
  (format *terminal-io*
	  "Welcome to Babylon Release ~A~%" *babylon-version*))

;;; later on you may dumplisp an image here

(defun after-image-load ()
  "What an image of BABYLON does first: load the init file of the user, and
print the welcome."
  (progn
    (load-user-babylon-init-file)
    (babylon-hello)))

(defun make-babylon-image ()
  "Save this Lisp, with BABYLON in it, to a file in the current directory. An
image that starts from the file calls AFTER-IMAGE-LOAD. Saving ends most Lisps.
ECL, ABCL and Clasp can't save an image, and signal an error."
  #+:EXCL (progn (excl:gc)
		 (excl:dumplisp :name "babylon"
				:checkpoint nil
				:restart-function #'after-image-load))

  #+:CLISP(progn t			; (gc)
		 (EXT:SAVEINITMEM "babylon.mem"
				  :quiet t
				  :init-function #'after-image-load))

  #+:LISPWORKS (hcl:save-image "babylon" :restart-function 'after-image-load)

  ;; These have a list of functions to call when an image starts.
  #+:SBCL (pushnew 'after-image-load sb-ext:*init-hooks*)
  #+:CLOZURE (pushnew 'after-image-load ccl:*lisp-startup-functions*)
  #+:CMU (setf extensions:*after-save-initializations*
                (append (remove 'after-image-load extensions:*after-save-initializations*)
                        '(after-image-load)))

  #+:CMU (extensions:save-lisp "babylon.core" :print-herald t)

  #-(or :EXCL :CLISP :CMU :LISPWORKS)
  (uiop:dump-image "babylon.image"))

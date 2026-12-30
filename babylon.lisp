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
  (format *terminal-io*
	  "Welcome to Babylon Release ~A~%" *babylon-version*))

;;; later on you may dumplisp an image here

(defun after-image-load ()
  (progn
    (load-user-babylon-init-file)
    (babylon-hello)))

(defun make-babylon-image ()
  #+:EXCL (progn (excl:gc)
		 (excl:dumplisp :name "babylon"
				:checkpoint nil
				:restart-function #'after-image-load))

  #+:CLISP(progn t			; (gc)
		 (EXT:SAVEINITMEM "babylon.mem"
				   :quiet t
				   :init-function #'after-image-load))

  #+:CMU(extensions:save-lisp "babylon.core"
			      :print-herald t
			      :init-function #'after-image-load)

  #+:AKCL(SI:SAVE-SYSTEM "babylon.kcl")

  )

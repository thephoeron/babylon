;;;; test/repairs.lisp -- what BABYLON did wrong until a repair.

;;;; Copyright (c) 2026, the BABYLON Authors.
;;;; Released under the MIT License. See babylon/LICENSE for more information.

(in-package #:babylon/test)

;;; The commit that repairs a defect moves its test here from defects.lisp, and
;;; turns its claim round. Each comment names the version with the repair.

;;; 2.4.1: loading

(deftest modules-are-found
    (:suite repairs
     :claim "BAB-REQUIRE finds a configuration of the samples and loads it (extens.lisp)")
  (expect-equal '(nil t)
                (evaluate "(progn (makunbound 'animalsc)
                                   (list (flavorp 'animalsc)
                                         (progn (bab-require 'animalsc) (flavorp 'animalsc))))")))

(defparameter *own-modules*
  '("COMMON" "META" "FREE-TEXT-MIXIN"
    "BASIC-FRAME-MIXIN" "MINI-FRAME-MIXIN" "NORMAL-FRAME-MIXIN"
    "BASIC-RULE-MIXIN" "MINI-RULE-MIXIN" "NORMAL-RULE-MIXIN"
    "BASIC-PROLOG-MIXIN" "MINI-PROLOG-MIXIN" "NORMAL-PROLOG-MIXIN"
    "BASIC-CONSTRAINT-MIXIN" "MINI-CONSTRAINT-MIXIN" "NORMAL-CONSTRAINT-MIXIN"
    "BASIC-INTERFACE-MIXIN" "MINI-INTERFACE-MIXIN")
  "The modules of the kernel and of the terminal interface.")

(deftest modules-loaded-with-babylon
    (:suite repairs
     :claim "BAB-REQUIRE knows that ASDF has loaded the modules of BABYLON itself (babylon.lisp)")
  (expect (same-set-p *own-modules* *loaded-modules*))
  (dolist (module *own-modules*)
    (expect (not (stops-p (format nil "(bab-require (quote ~A))" module))) module)))

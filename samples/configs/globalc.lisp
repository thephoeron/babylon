;;; -*- Mode: LISP; Syntax: Common-Lisp; Package: BABYLON; Base: 10 -*-

(in-package "BABYLON")

;; The value of *default-kb-configuration*, which KNOWLEDGE-BASE uses when it names
;; no parts. The parts are those of *default-procs* and *default-interface*.

(def-kb-configuration globalc
  (:procs mini-frame-mixin mini-rule-mixin mini-prolog-mixin free-text-mixin lisp-mixin)
  (:interface normal-interface-mixin))


;;; eof


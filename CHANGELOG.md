# Changelog

BABYLON follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## 2.4.2

Repairs of the defects that the tests of 2.4.1 recorded, and of those found while
the user's manual was written. No name is exported or taken away.

### Fixed

Prolog

- Return alone ends the proofs of `?-`, as `.` does. Return after `;` no longer
  answers the next question on some Lisps.
- `(read _x)` reads from the terminal.
- `assume` inside `not` and `once` works, and its clause is taken back.
- Clauses that call `format` can be listed.
- `(send-prolog :print)` writes `DEFCLAUSES`, which it misspelled.
- Taking an axiom set away no longer changes the list that `:axioms` gave out.

Rules

- `obtain` takes a word in place of a list on every Lisp. A false declaration
  stopped it on those that check declarations, such as SBCL, and stopped the menu
  of the terms of the rules as well.
- `:why-not` builds the tree of the rules that could have verified a hypothesis.
  Terminals have nothing to draw it with, so nothing shows there.
- Defining a rule set again no longer changes the constant in the code that
  defined it first.
- `(send-rule :print stream)` prints the rule sets to the stream.
- The trace puts a hypothesis that is a symbol in parentheses, as it was meant to.

Frames

- Defining a behavior again no longer changes the constant in the code that
  defined it first.
- `(send-fp :print)` prints the behaviors too.
- The help for a question prints an expected value that has a tilde in it.

Constraints

- The condition `:or` works wherever Prolog stands in the configuration. A traced
  constraint is still printed with `:or`.
- `satisfy` finds global solutions for a net with a variable that stays
  unconstrained, on Lisps that check declarations too.

Knowledge bases and messages

- `knowledge-base` works without options. The configuration that it takes then,
  `globalc`, was missing. It is in `samples/configs/`.
- Four messages for mistakes have the arguments that their text needs. Without
  them, the message for the mistake was a mistake itself.
- The tables of the messages in German have the same keys as those in English, so
  a menu for tracing rules and `:describe-kb` work in German.
- The default pathname for the system is in `samples/`.
- Five definitions in `texi/` that quotation marks or the name of a parameter had
  broken. The application there isn't restored yet.

### Changed

- The values that a constraint gives back, its global solutions and the instances
  of a frame come in the same order on every Lisp: those given first, in their
  order, then new ones as they are found. Before, each Lisp had an order of its
  own.
- `:describe-kb` prints `RESTRICTION`, which was misspelled.
- The docstring of `:prolog-mult-prove` names the parameters that the method has.
  The functions that were repaired have docstrings.

## 2.4.1

### Fixed

- BABYLON loads and runs on CLISP, whose function to save an image is in another
  package today ([#5](https://github.com/thephoeron/babylon/issues/5)).
- The terminal interface works on Clozure CL, which it took for Coral Common Lisp
  ([#4](https://github.com/thephoeron/babylon/issues/4)).
- `def-kb-configuration` can be evaluated on Clasp, and not only compiled
  ([#6](https://github.com/thephoeron/babylon/issues/6)).
- The system `babylon/examples` loads
  ([#2](https://github.com/thephoeron/babylon/issues/2)). Three files are now read
  in the package BABYLON, the package TIME is defined in the file that needs it
  first, and the compiler knows the frame that EXTRA needs. Robert Brown proposed
  the first two in [#1](https://github.com/thephoeron/babylon/pull/1).
- `def-kb-instance` no longer asks whether to use a knowledge base that compiling
  the same file made. It still asks about any other of that name.
- `bab-require` finds the modules. The directory of BABYLON was stored as a form
  and not as its value, so every file was missing. It also knows which modules are
  part of the system.
- `make-babylon-image` saves an image on SBCL, Clozure CL and LispWorks too, where
  it did nothing, and signals an error on a Lisp that can't save one. An image
  saved by CMUCL goes on to its top level after the welcome. The branch for
  LispWorks follows its manual and hasn't been tried.
- On ABCL, `retract` finds every clause, and an axiom set that is defined again
  keeps no predicate of the old one.

### Changed

- BABYLON needs FMCS 2.4.1, and no longer depends on `fare-quasiquote`. A system
  that uses the `:fare-quasiquote` readtable has to depend on it itself.
- The LICENSE names the GMD, as the headers of the original files do.

### Removed

- The code for Lisp Machines, Coral Common Lisp, Macintosh Common Lisp and AKCL,
  and for flavor systems other than FMCS. With it go the slot `file-name` and
  the message `:loaded` of the terminal interface, which existed only on Coral
  Common Lisp and Clozure CL. The files in `_deprecated/` stay as they were.

### Added

- A user's manual in `docs/`: an overview, a first knowledge base, a page for each
  formalism, the terminal interface and a reference. The historical documents stay
  beside it as they were.
- A test suite of 79 tests, run by GitHub Actions on SBCL, Clozure CL, ECL, ABCL,
  Clasp, CLISP and CMUCL. `(asdf:test-system "babylon")` runs it. It replays the
  sample consultations and a session of version 2.2 from 1992, and runs every
  example of the manual.
- Tools in `test/tools/` that record the transcripts, report the tests' coverage,
  and check that the tests catch deliberate faults.
- Docstrings in the files that were repaired.

## 2.4.0

The first version of the restoration, made in 2023 from BABYLON 2.3 in the CMU AI
Repository.

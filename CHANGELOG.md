# Changelog

BABYLON follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## 2.4.2

Repairs of the defects that the tests of 2.4.1 recorded.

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

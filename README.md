# BABYLON: AI Workbench

This is BABYLON, Jürgen Walther's AI Workbench&mdash;a modular, configurable, hybrid knowledge engineering systems framework&mdash;for Common Lisp, restored from the CMU AI Repository, powered by the Flavors Meta-Class System (FMCS) for Demonic Metaprogramming.

The [user's manual](https://thephoeron.github.io/babylon/) explains it, from an overview and a first knowledge base to a page for each formalism, the terminal interface and a reference of the names. It also links the historical documents of versions 2.1 to 2.3.

## Supported Platforms

[Continuous integration](https://github.com/thephoeron/babylon/actions/workflows/ci.yml) runs the tests on Linux with the latest binary release of each of these Common Lisp implementations except LispWorks:

| Implementation | Version tested | Result on 2026-12-30 |
|---|---|---|
| SBCL | 2.6.11 | all 79 tests pass |
| Clozure CL | 1.14 | all 79 tests pass |
| ECL | 21.2.1 | all 79 tests pass |
| ABCL | 1.9.2 | all 79 tests pass |
| Clasp | 3.0.1-432-g90f0ff882 (nightly) | all 79 tests pass |
| CLISP | 2.49.93+ | all 79 tests pass |
| CMUCL | 21f | all 79 tests pass |
| LispWorks | 8.1.2, on Windows | 65 of the 79 tests were run, and pass |

Continuous integration doesn't cover LispWorks, whose tests were run by hand. That run came before the user's manual, so the 14 tests added with the manual haven't run on LispWorks yet. The library itself hasn't changed since that run.

`make-babylon-image` saves an image on SBCL, Clozure CL, CLISP, CMUCL, LispWorks and Allegro CL, though the last two haven't been tried. The [changelog](CHANGELOG.md) says what each version repaired.

## Installing

BABYLON needs [FMCS](https://github.com/thephoeron/fmcs) 2.4.1 or later. Quicklisp still has 2.4.0, so put clones of both repositories into `~/quicklisp/local-projects/`. Then:

```lisp
(ql:quickload "babylon")
(ql:quickload "babylon/examples") ; the sample knowledge bases
```

## Tests

The tests record what BABYLON does today, the known defects that are still in it included, so that each repair shows as a change in a test. They replay the sample consultations and a session of version 2.2 from 1992, and compare every word. They also run each example of the user's manual. They need [cl-falsify](https://github.com/thephoeron/cl-falsify), which Quicklisp has:

```lisp
(ql:quickload "babylon/test")
(asdf:test-system "babylon")
```

On LispWorks, the tests print "Error between functions: End of file while reading stream". That isn't a failure: one test leaves a question of BABYLON unanswered on purpose, and the compiler of LispWorks reports it.

Three scripts in `test/tools/` need SBCL: `record-transcripts.lisp` records the transcripts again after an intended change, `coverage.lisp` shows what the tests reach, and `deliberate-breaks.lisp` puts one fault after another into a copy of the library to show that each test notices its own.

The tests, the user's manual and the changes in version 2.4.1 were written by Claude (Anthropic), with fixes by Robert Brown for the examples, and orchestrated by "the Phoeron" Colin J.E. Lupton.

## Authors

- "the Phoeron" Colin J.E. Lupton
- Jürgen Walther

## License

Copyright &copy; 1984&ndash;2026, the Authors. Released under the MIT License.
Please see the [LICENSE](LICENSE) file for details.

> **Restoration Note:** as explicitly noted in the original source-code, BABYLON
> was released by Jürgen Walther under similar terms as the X Windows System,
> X11, and the MIT License is the closest modern, standardized FOSS equivalent.

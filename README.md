# BABYLON: AI Workbench

This is BABYLON, Jürgen Walther's AI Workbench&mdash;a modular, configurable, hybrid knowledge engineering systems framework&mdash;for Common Lisp, restored from the CMU AI Repository, powered by the Flavors Meta-Class System (FMCS) for Demonic Metaprogramming.

## Supported Platforms

[Continuous integration](https://github.com/thephoeron/babylon/actions/workflows/ci.yml) runs the tests on Linux with the latest binary release of each of these Common Lisp implementations:

| Implementation | Version tested | Result on 2026-12-29 |
|---|---|---|
| SBCL | 2.6.11 | all 62 tests pass |
| ECL | 21.2.1 | all 62 tests pass |
| ABCL | 1.9.2 | all 62 tests pass |
| CMUCL | 21f | all 62 tests pass |
| Clozure CL | 1.14 | loads; 17 tests fail, since the terminal interface takes it for Macintosh Common Lisp, whose variable for the listener it lacks |
| Clasp | 3.0.1-432-g90f0ff882 (nightly) | loads; 29 tests fail, since a knowledge base configuration can only be defined in a file |
| CLISP | 2.49.93+ | doesn't load, since the function that saves an image moved to another package |

The next step of the restoration repairs the last three. Continuous integration doesn't cover LispWorks. BABYLON 2.4.0 ran on LispWorks 8.0.1 and SBCL 2.3.4 on macOS in 2023; these tests haven't been run on LispWorks yet.

## Tests

The tests record what BABYLON does today, its known defects included, so that each repair shows as a change in a test. They replay the sample consultations and a session of version 2.2 from 1992, and compare every word. They need [FMCS](https://github.com/thephoeron/fmcs) 2.4.1 or later and [cl-falsify](https://github.com/thephoeron/cl-falsify), which Quicklisp has. The FMCS there is still 2.4.0, so put a clone of its repository into `~/quicklisp/local-projects/` beside the clone of this one:

```lisp
(ql:quickload "babylon/test")
(asdf:test-system "babylon")
```

Three scripts in `test/tools/` need SBCL: `record-transcripts.lisp` records the transcripts again after an intended change, `coverage.lisp` shows what the tests reach, and `deliberate-breaks.lisp` puts one fault after another into a copy of the library to show that each test notices its own.

The tests are written by Claude (Anthropic) and orchestrated by "the Phoeron" Colin J.E. Lupton.

## Authors

- "the Phoeron" Colin J.E. Lupton
- Jürgen Walther

## License

Copyright &copy; 1984&ndash;2023, the Authors. Released under the MIT License.
Please see the [LICENSE](LICENSE) file for details.

> **Restoration Note:** as explicitly noted in the original source-code, BABYLON
> was released by Jürgen Walthers under similar terms as the X Windows System,
> X11, and the MIT License is the closest modern, standardized FOSS equivalent.

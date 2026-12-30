# BABYLON User Manual

BABYLON is Jürgen Walther's AI workbench, a modular, configurable, hybrid
framework for knowledge-based systems in Common Lisp. It has been restored from
the [CMU AI Repository][CMUAIREPO], and is built on the
[Flavors Meta-Class System][FMCS]. This manual describes version 2.4.1.

| Page | Covers |
|---|---|
| [Overview](overview.md) | What BABYLON is, and how knowledge bases, configurations and processors fit together |
| [Basic Usage](basic-usage.md) | Installing, and building, running and explaining a first knowledge base |
| [Frames](frames.md) | Things and their attributes: frames, instances, behaviors, possible values and active values |
| [Rules](rules.md) | Rule sets, forward and backward evaluation, junctors, actions and variables |
| [Prolog](prolog.md) | Clauses, proofs, the predicates of the system, and what Prolog sees of the other formalisms |
| [Constraints](constraints.md) | Primitive and compound constraints, and restrictions on slots |
| [Free Text](free-text.md) | Plain facts, and the questions about them |
| [The Terminal Interface](terminal.md) | Menus, help, explanations, traces and languages |
| [API Reference](api-reference.md) | The names that users need, with their syntax |

Conventions used on every page:

- The examples run in the package `BABYLON`, so no name needs a prefix.
- `=>` is what the form above it returns, `;; prints:` stands before what it
  prints, and `;; signals:` before the message of an error.
- `{yes}` in what BABYLON prints is what the user types there, followed by
  Return. BABYLON itself prints some answers once more.
- Lisp prints symbols in capitals, however they were typed. Spacing
  may differ from one Lisp to another.
- Each page's examples run in order, starting without a knowledge base. The
  tests of BABYLON run all of them, so they show what version 2.4.1 does.
- Known defects stand at the end of the page that they concern.

## Historical Documents

These came with BABYLON, and are kept as they were. They describe versions 2.1
to 2.3 on the machines of their time, windows and editors included.

### BABYLON 2.3

- [Babylon 2.3 README](readme23.md)
- [The AI-Workbench Babylon: A Short Description](overview23.md)
- [Babylon AI Workbench on the Macintosh](macdoc23.md)

### BABYLON 2.2

- [Babylon 2.2 README](readme22.md)
- [The AI-Workbench Babylon: A Short Description](v2.2/overview22.pdf) (PDF)
- [Babylon AI Workbench on the Macintosh](v2.2/macdoc22.pdf) (PDF)
- [Babylon AI Workbench on the TI microExplorer](tidoc22.md)
- [Symbol Index (Sorted Alphabetically)](symbol-index-sorted22.md)

### BABYLON 2.1

- [BABYLON Kernel Reference](kernel21.md)

## Authors

- ["the Phoeron" Colin J.E. Lupton][@thephoeron]
- Jürgen Walther

This manual's text was written by Claude (Anthropic), orchestrated by
["the Phoeron" Colin J.E. Lupton][@thephoeron], who planned its sections.

---

Copyright &copy; 1984&ndash;2026, the [BABYLON Authors](https://github.com/thephoeron/babylon#authors). Restored from the CMU AI Repository and released under the [MIT License](https://github.com/thephoeron/babylon/blob/main/LICENSE).

> **Restoration Note:** as explicitly noted in the original source-code, BABYLON
> was released by Jürgen Walther under similar terms as the X Windows System,
> X11, and the MIT License is the closest modern, standardized FOSS equivalent.

Back to [//thephoeron.github.io/](https://thephoeron.github.io/)

[CMUAIREPO]: https://www.cs.cmu.edu/afs/cs.cmu.edu/project/ai-repository/ai/0.html
[FMCS]: https://thephoeron.github.io/fmcs/
[@thephoeron]: https://github.com/thephoeron

# Swift ecosystem survey for an anti-slop linter

Date: 2026-11-27. Local toolchain: Swift 6.4.2, swift-format 6.4.4, SwiftLint 0.65.1.
Raw sources live in `../raw/` (SwiftLint rules table, READMEs, changelogs) and `../clones/anti-slop-swift`.
Labels: **measured** = observed locally or in fetched source, **inferred** = my reading, not checked by a run.

## 1. SwiftLint 0.65.1

256 rules total (measured: `swiftlint rules`, compacted in `../raw/rules-compact.txt`).
`*` / OPT = opt-in. ANALYZER = needs `swiftlint analyze --compiler-log-path`, so needs a full build log.

### Slop-like patterns already covered

| Slop pattern | Rule | Default? |
|---|---|---|
| `try!` | `force_try` | default (error) |
| `as!` | `force_cast` | default |
| `x!` | `force_unwrapping` | OPT |
| `Int!` IUO | `implicitly_unwrapped_optional` | OPT |
| empty `{}` (incl. `catch {}`) | `no_empty_block` (has `disabled_block_types`, `allow_compact_empty_blocks`) | OPT |
| `catch let e` untyped binding | `untyped_error_in_catch` | OPT |
| `Task { try ... }` error lost | `unhandled_throwing_task` | OPT |
| `fatalError()` without message | `fatal_error_message` | OPT |
| TODO / FIXME left behind | `todo` | default |
| TODO past expiry | `expiring_todo` | OPT |
| cyclomatic complexity | `cyclomatic_complexity` | default |
| long function / type / file / closure | `function_body_length`, `type_body_length`, `file_length` default; `closure_body_length` OPT | mixed |
| too many params / big tuples / deep nesting | `function_parameter_count`, `large_tuple`, `nesting` | default |
| many enum assoc values | `enum_case_associated_values_count` | OPT |
| unused parameter | `unused_parameter` | OPT |
| unused closure param / optional binding / enumerated / setter value / label | `unused_closure_parameter`, `unused_optional_binding`, `unused_enumerated`, `unused_setter_value`, `unused_control_flow_label` | default |
| unused declaration (dead code) | `unused_declaration` | OPT + ANALYZER |
| unused import | `unused_import` | OPT + ANALYZER |
| `async` without `await` | `async_without_await` | OPT |
| `throws` that never throws | `unneeded_throws_rethrows` | OPT |
| `let x = expr; return x` | `direct_return` | OPT |
| `flag == true` | none in SwiftLint (swift-format/SwiftFormat neither, see anti-slop-swift) | - |
| identical operands `a == a` | `identical_operands` | OPT |
| duplicate conditions / enum cases / imports / dict keys | `duplicate_*` | default |
| needless override / synthesized init / break | `unneeded_override`, `unneeded_synthesized_initializer`, `unneeded_break_in_switch` | default |
| redundant type annotation / nil coalescing / self / final | `redundant_type_annotation`, `redundant_nil_coalescing`, `redundant_self`, `redundant_final` | OPT |
| redundant `Sendable`, void return, string enum value, discardable let | `redundant_sendable`, `redundant_void_return`, `redundant_string_enum_value`, `redundant_discardable_let` | default |
| shadowing | `variable_shadowing` | OPT |
| magic numbers | `no_magic_numbers` | OPT |
| superfluous `else` after return | `superfluous_else` | OPT |
| blanket `swiftlint:disable` | `blanket_disable_command` | default |
| useless `swiftlint:disable` | `superfluous_disable_command` | default |
| missing docs (the opposite of slop) | `missing_docs` | OPT |
| doc comment in local scope | `local_doc_comment` | OPT |
| orphaned doc comment | `orphaned_doc_comment` | default |
| `.filter{}.count > 0` etc. | `contains_over_filter_count`, `empty_count`, ... | OPT |
| empty XCTest method | `empty_xctest_method` | OPT |
| legacy APIs | `legacy_*` | mostly default |

### Not covered by any built-in SwiftLint rule (candidate gaps, inferred)

- Comment slop: narrator comments ("This function handles..."), step comments ("// Step 1"), comment that restates the next line, section dividers, placeholder comments ("// ... rest of implementation", "// In a real app"), apologetic comments. Doc comment that only restates the symbol name.
- `catch { print(error) }` / `catch { }` with a comment / `try?` whose result is discarded: error swallowing beyond the empty block.
- `print(` / `debugPrint(` / `dump(` left in production code (only via regex custom rule).
- Concurrency escape hatches: `@unchecked Sendable`, `nonisolated(unsafe)`, `MainActor.assumeIsolated`, `@preconcurrency import`, `DispatchQueue.main.async` inside async code, `Task.detached` without reason.
- Generic vague names (`Manager`, `Helper`, `Util`, `data`, `result`, `handleX`), one-implementation protocols, single-caller wrappers, `// MARK:` noise.
- Defensive guards on non-optional or internal values; `?? ""` / `?? 0` defaults hiding nil.
- Over-broad types: `[String: Any]`, `Any` params/returns (covered by anti-slop-swift, not SwiftLint).

### How custom rules work in 0.65.1 (measured from README + changelog)

1. **Regex `custom_rules`** in `.swiftlint.yml`: `regex`, `match_kinds` / `excluded_match_kinds` (SyntaxKinds such as `comment`, `identifier`, `string`), `included` / `excluded` path regexes, `capture_group`, `message`, `severity`. Can be listed in `only_rules` individually. Good for `print(`, `@unchecked Sendable`, comment phrases. Cannot see AST structure (scopes, which block a comment precedes).
2. **Swift custom rules** (SwiftSyntax, same API as built-in: `@SwiftSyntaxRule struct X: Rule` + `ViolationsSyntaxVisitor`, `RuleDescription` with `#examples` triggering/non-triggering and `↓` markers). **Only available by building SwiftLint yourself with Bazel** (`swiftlint_extra_rules`, see jpsim/swiftlint-bazel-example). No SwiftPM path.
3. **No third-party / dynamically loaded rule plugins** in 0.65.1. The changelog's "plugins" are SwiftPM build-tool/command plugins that run the swiftlint binary (SimplyDanny/SwiftLintPlugins ships a prebuilt artifactbundle). No runtime rule-loading API.
4. `SwiftLintFramework` is a public SwiftPM library product, but SwiftLint main pins `swift-syntax` **exact** `605.0.0-prerelease-2026-09-15` (measured). Depending on it as a library forces that exact swift-syntax on the consumer and couples to an unstable internal API (inferred). Not recommended.

## 2. Other tools

- **swift-format** (bundled: `swift format lint`, 43 rules, measured via `dump-configuration`). Relevant: `NeverForceUnwrap`, `NeverUseForceTry`, `NeverUseImplicitlyUnwrappedOptionals`, `AllPublicDeclarationsHaveDocumentation`, `ValidateDocumentationComments`, `UseEarlyExits`, `OmitExplicitReturns` (all off by default), `NoAssignmentInExpressions`, `ReplaceForEachWithForLoop`, `UseSynthesizedInitializer`, `AvoidRetroactiveConformances` (on). Rules are `SyntaxLintRule` subclasses (`visit(_:) -> SyntaxVisitorContinueKind`, `diagnose(.msg, on: node)`), no external rule plugin API. Tests: `LintOrFormatRuleTestCase.assertLint(Rule.self, source-with-1️⃣-markers, findings: [FindingSpec("1️⃣", message:)])`. That marker style is a good fixture model.
- **SwiftFormat** (nicklockwood, 169 rules, formatter with `--lint`). Slop-adjacent: `unusedArguments`, `unusedPrivateDeclarations`, `redundantProperty`, `redundantVariable`, `redundantClosure`, `redundantThrows`, `redundantAsync`, `redundantReturn`, `redundantSelf`, `redundantType`, `redundantMemberwiseInit`, `noForceTryInTests`, `noForceUnwrapInTests`, `noGuardInTests`, `todos` (formats TODO), `docComments`, `emptyExtensions`, `preferFinalClasses`, `preferSwiftTesting`. Token-based, not SwiftSyntax. Mostly autofix-oriented.
- **Periphery** 3.8.0 (6.2k stars): whole-program dead code (unused decls, params, protocol conformances, redundant public, assign-only props) via the index store. Strictly better than SwiftLint `unused_declaration`. Do not rebuild; recommend running it alongside.
- **Harmonize** (perrystreetsoftware, 365 stars, active): architecture rules written as XCTest / Swift Testing unit tests over a SwiftSyntax-parsed model (`Harmonize.productionCode().classes()...assertTrue`). Markets itself explicitly as guardrails "in the era of AI-generated code" and has an "integrate with AI agents" section. Covers project-specific architecture rules, not generic slop.
- **swiftskim** (synodic-studio, 1 star): SwiftSyntax engine, 16 rules mostly SwiftUI structure (`skimmable_body`), wraps SwiftLint/SwiftFormat.
- **swift-linter / swift-linter-rules** (swift-compositions, 1 star): small SwiftSyntax rule-pack catalog; includes an extreme "comment" rule that flags every comment except `// REASON:`.

### Existing Swift anti-slop project: yes, one

**sawfwair/anti-slop-swift** (MIT, 0 stars, created 2026-08-23, last push 2026-08-28, cloned at `../clones/anti-slop-swift`, not run). "Opinionated SwiftSyntax rules that reject low-evidence and low-signal Swift patterns", a port of dmmulroy/anti-slop (Oxlint rules for TS, 6.5k stars).
- 19 AST rules focused on **type-evidence** slop: `no-chained-type-casts`, `require-safety-comment-for-forced-cast`, `no-force-try`, `no-force-unwrap`, `no-fatal-error` (all accept a `// SAFETY:` comment directly above), `no-implicitly-unwrapped-optionals`, `no-as-any-cast`, `no-swallowed-errors` (empty catch), `no-any-parameters`, `no-any-returns`, `no-any-typealiases`, `no-any-dictionary-value`, `no-known-value-widening`, `no-widen-then-assert`, `no-shape-in-symbol-names`, `no-key-value-coding`, `no-runtime-type-sniffing`, `no-bool-literal-comparisons`, `no-hardcoded-secrets`.
- Design: meant to be **vendored** (agent skill copies the sources). `AntiSlopCore` library + `anti-slop` executable (no ArgumentParser; hand-rolled main). swift-syntax pinned by revision to 600.0.1. `open class SlopRule: SyntaxVisitor` with `class var id/summary`, `report(node, message:)`; `AntiSlop.lint(source:fileName:rules:)` parses once, folds operators (`SwiftOperators`), runs a fresh visitor per rule. `.anti-slop.json` disables rules. XCTest with inline source strings. ~2.4k lines.
- Gaps vs. this project: no comment slop, no concurrency escape hatches, no print/debug leftovers, no structural slop (single-caller wrappers, vague names), no SwiftLint integration, no fix-its, no plugin. Module name `AntiSlop` collides with this repo's `AntiSlop` target (rename or accept).

No other Swift project found. Generic multi-language slop linters (scanaislop/aislop 779 stars, dannote/sloplint, JordanGunn/agent-slop-lint, mmartoccia/grain, rbaumier/comply, windbag) do **not** support Swift (measured: their language lists). dannote/sloplint's comment-pattern catalog (obvious-, narrator-, step-, placeholder-, apologetic-, ai-generated-comment, section-divider) is a good rule source to port.

## 3. Building with SwiftSyntax today

### Versions (measured: GitHub releases)
- swift-syntax major = Swift minor: 600 = 6.0, 601 = 6.1, 602 = 6.2, 603 = 6.3, 604 = 6.4. Latest stable **604.0.0** (2026-09-15) matches local Swift 6.4.2. 605 is prerelease.
- swift-argument-parser **1.7.2**. swift-format 604.0.0. SwiftLint 0.65.1.
- Dependency: `.package(url: "https://github.com/swiftlang/swift-syntax.git", from: "604.0.0")` for a CLI; a library meant for wide reuse uses a range such as `"602.0.0"..<"605.0.0"` so consumers on other toolchains resolve (inferred, common macro-package practice). Products: `SwiftSyntax`, `SwiftParser`, `SwiftOperators` (fold `as!`/`??`), `SwiftDiagnostics` (+ `SwiftParserDiagnostics`) for rendering, `SwiftIDEUtils` for classification if needed.
- Build cost: `--enable-experimental-prebuilts` (default on) only covers **macros** (measured: `swift build --help`). A linter executable compiles swift-syntax from source on a cold build (cost not measured; the known main pain point).

### Rule architecture (patterns observed)
- SwiftLint: one `struct` per rule, config type, `RuleDescription` with triggering/non-triggering examples embedded in the rule, `↓` marks expected location; a generic test runs all examples. Visitor subclass with `visitPost(_ node: TryExprSyntax)` appending positions. Correctable rules add a `Rewriter`.
- swift-format: `SyntaxLintRule` subclass, `diagnose(...)`, tests with emoji markers `1️⃣` and `FindingSpec`.
- anti-slop-swift: `SyntaxVisitor` subclass per rule, registry array `allRules`, one parse shared by all rules.
- Recommended shape for this repo (inferred): `AntiSlopCore` with a `Rule` protocol (`id`, `summary`, `func check(_ file: SourceFile) -> [Finding]`), visitors internal to each rule, a `Finding` value type (rule id, location, message, optional fix). Parse once per file, fold operators once, run rules over the shared tree, `viewMode: .sourceAccurate`. Comments come from `leadingTrivia` / `trailingTrivia` pieces (`.lineComment`, `.docLineComment`, `.blockComment`), so comment rules need no regex over raw text. Fixtures: inline Swift strings with markers (`↓` or `1️⃣`) parsed by a test helper into expected locations, one triggering + one non-triggering set per rule, driven by Swift Testing `@Test(arguments:)`. Suppression: `// anti-slop:disable:next <id>` and a JSON/YAML config.

### Shipping options
| Option | Pros | Cons |
|---|---|---|
| CLI (`swift-argument-parser`), output `path:line:col: warning: msg [rule]` | Xcode, SwiftPM and CI parse it; works with any build system; matches SwiftLint output | user must install (Homebrew/Mint/artifactbundle) |
| SwiftPM build tool plugin (`.buildTool` + `prebuildCommand`/`buildCommand` running the CLI) | inline diagnostics in Xcode, zero setup per target | building the tool from source pulls swift-syntax into every consumer build; SwiftLint solved this with a prebuilt `.artifactbundle` `binaryTarget` (SimplyDanny/SwiftLintPlugins) |
| SwiftPM command plugin (`swift package anti-slop`) | on-demand, can `--fix` with write permission | same build cost |
| SwiftLint integration | users already run SwiftLint | only regex `custom_rules` work without a custom Bazel-built SwiftLint; no plugin API in 0.65.1; can ship a recommended `.swiftlint.yml` that enables the opt-in rules above plus regex rules |
| Vendored sources (anti-slop-swift model) | zero supply chain, team edits rules | no updates, drift |

### Recommendation (inferred)
1. Do not rebuild what SwiftLint/Periphery cover. Ship a **recommended `.swiftlint.yml` preset** enabling the opt-in slop rules (`force_unwrapping`, `implicitly_unwrapped_optional`, `no_empty_block`, `untyped_error_in_catch`, `unhandled_throwing_task`, `fatal_error_message`, `unused_parameter`, `async_without_await`, `unneeded_throws_rethrows`, `direct_return`, `identical_operands`, `expiring_todo`, `closure_body_length`) plus a few regex `custom_rules` (`print(`, `@unchecked Sendable`, `nonisolated(unsafe)`), and point to Periphery for dead code.
2. Build the new tool as a standalone SwiftSyntax CLI: `AntiSlopCore` library + `anti-slop` executable (ArgumentParser), swift-syntax `from: "604.0.0"`, focused on what nothing else catches: comment slop (trivia-based), swallowed errors beyond empty blocks, concurrency escape hatches without justification, vague naming, single-caller wrappers. Consider reusing anti-slop-swift's `// SAFETY:` justification convention and its type-evidence rules (MIT) instead of reinventing them, crediting it.
3. Add a SwiftPM build tool plugin later, backed by a prebuilt artifactbundle to avoid swift-syntax build cost for consumers.
Tradeoff: a separate CLI means a second linter in CI and its own suppression syntax, but it is the only path with full AST access that does not require users to build SwiftLint with Bazel.

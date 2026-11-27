# Existing anti-slop tools: rule catalog and Swift transposition

Goal: catalog the rules that existing anti-slop linters check and judge which ones carry over to a Swift
anti-slop linter (`swift-anti-slop`). Research only. Read 2026-11-27 from shallow clones in
`../clones/` (untrusted data, nothing executed).

## Sources read

| Tool | Lang | Commit read | Pin in `sources.json` | License (LICENSE file / metadata) | Files read |
| --- | --- | --- | --- | --- | --- |
| dmmulroy/anti-slop | TS (Oxlint JS plugin) | `63dbb09` | same | MIT / MIT. Vendors eslint-stylistic padding rule (MIT, OpenJS) | `src/rules/*.ts`, `src/effect/rules/*.ts` (meta.docs), README "Rules" |
| cloudflare/oxlint-config | TS (config) | `4dd1bb8` (0.2.0) | same | Apache-2.0 / Apache-2.0 | `index.js` (whole, 89 lines), README |
| nkzw-tech/oxlint-config (base of the Cloudflare config) | TS (config + `quality/` plugin) | `4ee3564` | not pinned | MIT | `index.js` enabled-rule ids |
| Factory-AI/eslint-plugin | TS (ESLint) | `e713ca4` | same | **Apache-2.0 in LICENSE, MIT in package.json** | `rules/*/index.js` meta, 2 rule READMEs, `configs/*.js` enabled ids |
| gabeorlanski/scb-check | Python (ast-grep YAML + tree-walking) | `a861822` (1 commit past pin `f808b0f`, adds `low-use-short-function`) | `f808b0f` v0.2.0 | **Apache-2.0 in LICENSE, MIT in pyproject.toml** | `resources/slop_rules/*.yaml` (198 rule ids, list in `raw-scb-rules.txt`), README, docs/architecture.md |
| SprocketLab/slop-code-bench | Python (bench) | `de70a47` | same | MIT | legacy `configs/slop_rules.yaml` at `8e3a8b6~1` (214 ids, `raw-scb-legacy-slop_rules.yaml`), `configs/rubrics/llm_judge.jsonl` (45 criteria) |
| ruarfff/anti-slop-python | Python (Ruff wrapper + 3 native rules) | `e8d6a95` | same | MIT / MIT | README rule tables, `configuration.py` |
| galthran-wq/sloplint | Python target, Rust impl | `df62086` | same | **no LICENSE file**; `Cargo.toml` says MIT | README rule table + limits, `comment_tells.rs` phrase lists |
| voku/slop-scan | PHP | `697a06a` (2 commits past pin, no `src/Rule/` change) | `0f967d4` 0.1.15 | MIT / MIT | `docs/rules.md`, `src/Rule/` file list |
| realm/SwiftLint (overlap reference, not an anti-slop tool) | Swift | `5d4f0cf` | n/a | MIT | built-in rule identifiers (254, list in `swiftlint-ids.txt`) |

## Legend

- **Swift**: `direct` = same construct exists in Swift; `adapted` = the intent carries over through a different Swift construct; `n/a` = no Swift equivalent or the Swift compiler/type system already prevents it.
- **Detect**: `R` regex/token scan enough; `S` SwiftSyntax tree of one file; `X` SwiftSyntax plus a project-wide symbol index (cross-file); `T` type information (compiler, SourceKit, or index store); `L` only an LLM judge can tell.
- **SL**: existing SwiftLint rule that already covers it (fully or partly). `SL-` means none found.

---

## 1. dmmulroy/anti-slop (MIT)

18 generic rules, 5 Effect-library rules, plus it asks users to enable `oxc/no-accumulating-spread`.

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| no-array-filter-map | adjacent eager `.filter().map()` passes | adapted | `.filter { }.map { }` (and `.map{}.filter{}`, `.filter{}.count`) on an eager collection, not after `.lazy` -> `compactMap`, one loop, or `.lazy` | S | partial: `contains_over_filter_count`, `first_where`, `last_where` |
| no-reduce-accumulator-copy | reducer copies its growing accumulator each step | direct | `reduce([]) { $0 + [x] }`, `reduce([:]) { var d = $0; d[k]=v; return d }` -> `reduce(into:)` | S | `reduce_into` (opt-in, partial) |
| (oxc) no-accumulating-spread | `[...acc, x]` in reduce | direct | same as above (`$0 + [x]`) | S | `reduce_into` |
| no-chained-type-assertions | `x as unknown as T` | adapted | `(x as Any) as! T`, `x as AnyObject as! T`, `unsafeBitCast` chains | S | SL- |
| no-conditional-empty-object-spread | `...(c ? {a} : {})` | n/a | no object spread in Swift | - | - |
| no-known-value-widening | known value flows into `unknown`/`object`/open dict | adapted | literal or concrete value assigned to `Any`, `AnyObject`, `[String: Any]` targets, `as Any` | S (explicit) / T (inferred) | SL- |
| no-module-mocking | `vi.mock`/`jest.mock` module replacement | adapted | method swizzling in tests (`method_exchangeImplementations`, `class_replaceMethod`), `@testable` reaching private state instead of a protocol seam | R/S | SL- |
| no-object-parameters | `object` parameter types | adapted | `Any`, `AnyObject`, `NSObject` parameter types | S | SL- |
| no-reflect-apply | `Reflect.apply` | adapted | `perform(_:)`/`Selector` string dispatch, `NSInvocation`-style calls | S | SL- |
| no-reflect-get | `Reflect.get` | adapted | `Mirror(reflecting:)` field lookup, `value(forKey:)`/`setValue(_:forKey:)` KVC, `@dynamicMemberLookup` on a stringly bag | S | SL- |
| no-runtime-typeof | ad hoc `typeof` narrowing | adapted | `is T` / `as? T` / `type(of:) ==` probes on `Any` inside core logic (allowed at decode boundaries) | S (+T to know the subject is `Any`) | `prefer_type_checking` (style only) |
| no-shape-in-symbol-names | banned substring "shape" in identifiers | adapted | configurable banned-word list for identifiers (`Data`, `Info`, `Helper`, `Manager`, `Util`, `Impl`...) | S (identifiers) | `identifier_name` (length/case only) |
| no-unknown-parameters | `unknown` parameters | direct | `Any`/`Any?`/`any Sendable`-as-escape parameters | S | SL- |
| no-unknown-returns | `-> unknown`, `Promise<unknown>` | direct | `-> Any`, `async -> Any`, `-> [String: Any]` | S | SL- |
| no-unknown-type-aliases | alias resolving to `unknown` | direct | `typealias JSON = Any`, `typealias Payload = [String: Any]` | S | SL- |
| no-unsafe-dictionary-type | `Record<string, unknown/any/object>` | direct | `[String: Any]`, `[AnyHashable: Any]`, `[String: AnyObject]`, `NSDictionary` in signatures/properties | R/S | SL- |
| no-widen-then-assert | widen to `unknown` then assert back | direct | `let x: Any = v; ... x as! T` in the same scope | S (local flow) | `force_cast` (partial) |
| require-readable-spacing | blank lines between declarations/groups | adapted | blank-line policy; formatter territory (swift-format) | S (trivia) | `vertical_whitespace_*` (partial) |
| require-safety-comment-for-type-assertion | every non-const `as` needs a `// SAFETY:` comment | adapted | require `// SAFETY:` (or configurable marker) above `as!`, `try!`, `!` unwrap, `unsafeBitCast`, `Unsafe*Pointer`, `@unchecked Sendable`, `nonisolated(unsafe)`, `MainActor.assumeIsolated` | S (+trivia) | SL- (only bans: `force_cast`, `force_try`, `force_unwrapping`) |
| effect/no-manual-effect-error-tag | `_tag` branching inside a broad catch handler | adapted | `catch { if error is X ... else if let e = error as? Y ... }` instead of typed `catch let e as X` clauses | S | SL- |
| effect/no-manual-tag-comparison | `x._tag === "Foo"` | adapted | string discriminator compare (`x.type == "foo"`, `kind == "bar"`) instead of an enum `switch` | S | SL- |
| effect/no-manual-tagged-construction | literal `{ _tag: ... }` objects | n/a | Swift enums carry the tag | - | - |
| effect/no-service-constructor-imports | importing `makeX` service constructors outside tests | n/a | Effect Layer specific | - | - |
| effect/prefer-effect-match | chained literal ternaries over one value | adapted | `x == .a ? 1 : x == .b ? 2 : 3` -> `switch` expression | S | SL- (`void_function_in_ternary` unrelated) |

## 2. cloudflare/oxlint-config (Apache-2.0) and its nkzw base (MIT)

The Cloudflare config adds a short list on top of `@nkzw/oxlint-config`. nkzw adopted 12 anti-slop rules
as `quality/*` (same ids as section 1, not repeated). Only rules with an AI-slop angle are listed; the
rest of nkzw (React hooks, ESLint core correctness, unicorn style) are generic JS lint.

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| typescript/no-non-null-assertion | `x!` | direct | force unwrap `x!`, IUO `T!` | S | `force_unwrapping`, `implicitly_unwrapped_optional` (opt-in) |
| typescript/no-confusing-non-null-assertion | `a! == b` | n/a | Swift parses `!=` unambiguously | - | - |
| typescript/no-unnecessary-type-assertion | cast to the type it already has | direct | `x as T` / `as! T` where `x: T` | T (compiler warns for some) | SL- |
| typescript/no-unsafe-{argument,assignment,call,member-access,return} | `any` flowing into typed code | adapted | `Any` values used through `as!`, `AnyObject` dynamic calls (`obj.method?()`), `@dynamicMemberLookup` bags | T | SL- |
| typescript/no-unsafe-type-assertion | unchecked narrowing assertion | direct | `as!` | S | `force_cast` |
| typescript/switch-exhaustiveness-check (default allowed) | non-exhaustive switch | adapted | Swift checks exhaustiveness; the slop is `default:` on an own enum, hiding new cases | S heuristic / T exact | SL- |
| typescript/no-floating-promises, no-misused-promises | unawaited promise | adapted | `Task { }` / `Task.detached { }` whose handle is dropped, with throwing body and no catch | S | `unhandled_throwing_task` (partial) |
| no-promise-executor-return, promise/no-multiple-resolved | executor misuse | adapted | `withChecked(Throwing)Continuation` with two `resume` paths or a path without `resume` | S (flow) | SL- |
| typescript/use-unknown-in-catch-callback-variable, only-throw-error, no-throw-literal | throw/catch typing | n/a | Swift only throws `Error` | - | - |
| unicorn/prefer-set-has | `array.includes` in a hot path | adapted | `[a, b, c].contains(x)` inside a loop, or a `let` array used only for `contains` | S | SL- |
| eqeqeq, no-eval, import/no-self-import, consistent-type-imports, unbound-method | JS-only hazards | n/a | - | - | - |
| nkzw: no-console | `console.log` left in | direct | `print(`, `debugPrint(`, `dump(`, `NSLog(` outside tests/CLI entry points | R/S | SL- (custom regex rule common) |
| nkzw: no-empty | empty block | direct | empty `catch {}`, empty `if`/`else`, empty func body | S | `no_empty_block` (opt-in; a comment inside satisfies it) |
| nkzw: no-useless-catch | catch that only rethrows | direct | `do { try f() } catch { throw error }` | S | SL- |
| nkzw: preserve-caught-error | rethrow loses `cause` | direct | `catch { throw MyError.failed }` / `MyError(message: "\(error)")` dropping the underlying error | S | SL- |
| nkzw: ban-ts-comment, unicorn/no-abusive-eslint-disable | blanket suppressions | adapted | `// swiftlint:disable` without rule list / file-wide, `@preconcurrency import`, `nonisolated(unsafe)` without reason | R | `blanket_disable_command`, `superfluous_disable_command` |
| nkzw: no-explicit-any | `any` type | direct | `Any` (see section 1) | S | SL- |
| nkzw: no-only-tests/no-only-tests | `.only` focused tests | adapted | Quick `fit`/`fdescribe`, XCTest none; Swift Testing has no focus | R | `quick_discouraged_focused_test` |
| nkzw: no-constant-condition, no-dupe-else-if, no-self-compare, no-unreachable | dead/duplicate logic | direct | `if true`, duplicate `else if` condition, `x == x` | S | `duplicate_conditions`, `identical_operands` (compiler warns on unreachable) |
| nkzw: unicorn/consistent-function-scoping | nested function that captures nothing | adapted | nested `func` inside a func that uses no outer locals -> move to type/file scope | S | SL- |
| nkzw: unicorn/prefer-array-some/index-of/flat-map | verbose collection ops | direct | `filter{}.isEmpty` / `first(where:) != nil` -> `contains(where:)`, `map{}.joined()` -> `flatMap` | S | `contains_over_*`, `flatmap_over_map_reduce` |

## 3. Factory-AI/eslint-plugin (Apache-2.0 per LICENSE, MIT per package.json; unmaintained)

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| constants-file-organization | constants outside `constants.ts` | n/a | Factory layout | - | - |
| enum-file-organization | enums outside `enums.ts` | n/a | Factory layout | - | - |
| errors-file-organization | Error classes outside `errors.ts` | n/a | Factory layout | - | - |
| types-file-organization | types outside `types.ts` | n/a | Factory layout | - | - |
| filename-match-export | file name != exported component/function | adapted | file name matches its primary type | S | `file_name` (opt-in) |
| jest-mock-absolute-paths, jest-mock-require-actual, no-unstable-mock-module | Jest mocking conventions | n/a | - | - | - |
| no-dynamic-styled-components | styled-components created inside functions | n/a | - | - | - |
| no-exported-function-expressions | `export const f = () =>` | adapted (low value) | `public let f: (X) -> Y = { ... }` instead of `public func f` | S | SL- |
| no-exported-string-union-types | exported string-literal unions; use enums | adapted | public API taking `String` modes (`mode: String` compared to literals) -> enum | S heuristic | SL- |
| no-log-exception-with-throw | log + throw in the same block (double reporting) | direct | `logger.error(...)` / `print(...)` then `throw` in the same block or `catch` | S | SL- |
| no-plain-html-text-elements | text in raw HTML tags | n/a | - | - | - |
| no-use-effect-in-hooks | `useEffect` inside custom hooks | n/a | React | - | - |
| require-route-middleware, require-v0-route-handle-middleware, require-v0-strict-schemas | Factory API conventions | n/a | - | - | - |
| require-test-files | every TS file has a test file | adapted | `Sources/T/Foo.swift` has `Tests/TTests/FooTests.swift` (opt-in) | filesystem | SL- |
| require-tsx-test-stories-files | TSX has test + stories | adapted | SwiftUI `View` file has a `#Preview` | S | SL- |
| restrict-tsx-components | components only in `.page.tsx` etc. | n/a | Factory layout | - | - |
| structured-logging | interpolated log / error messages | adapted | `print("failed for \(id)")`, `NSError`/custom error messages built by interpolation; `os.Logger` interpolation is already structured and private-by-default, so exempt it | S | SL- |
| test-file-location, test-utils-organization | test placement | adapted (low) | SwiftPM `Tests/<Target>Tests/` layout | filesystem | SL- |
| (config) jest/expect-expect | test with no assertion | direct | XCTest `func test...` with no `XCTAssert*`/`XCTFail`/`XCTUnwrap`; Swift Testing `@Test` with no `#expect`/`#require` | S | `empty_xctest_method` (empty only) |
| (config) class-methods-use-this | method never uses `this` | adapted | instance method that never touches `self` -> `static` or free function | S | SL- |
| (config) react/jsx-max-depth | JSX nesting depth | adapted | SwiftUI view-builder nesting depth inside `body` | S | `closure_body_length` (partial) |
| (config) no-barrel-files | re-export barrels | adapted | `@_exported import` | R | SL- |
| (config) default-case | require `default` | n/a | opposite of Swift guidance | - | - |
| (config) import/no-cycle | import cycles | n/a | SwiftPM rejects target cycles | - | - |
| (config) no-console, unused-imports, no-explicit-any, no-floating-promises | see section 2 | see 2 | - | - | `unused_import` (needs compile) |

## 4. gabeorlanski/scb-check (Apache-2.0 per LICENSE, MIT per pyproject) and SprocketLab/slop-code-bench (MIT)

### 4a. Metrics and structural rules (language-agnostic, the core of SCBench)

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| verbosity score | share of SLOC flagged by clones + slop rules + structural rules | direct | same formula over Swift SLOC | S + X | SL- |
| erosion score | share of `cc * sqrt(sloc)` mass in functions with cyclomatic complexity > 10 | direct | per-function cyclomatic complexity | S | `cyclomatic_complexity` (per function, no mass score) |
| cog_erosion | same with cognitive complexity > 10 | direct | cognitive complexity | S | SL- |
| clone blocks | hashed normalized subtrees with >= 2 executable statements, repeated | direct | SwiftSyntax subtree hashing | X | SL- |
| trivial-wrapper | single-return pass-through function (identity or forwards params) | direct | `func a(x: T) -> U { b(x) }` with keep-reasons (protocol witness, `override`, `@objc`, attributes, public API) | X | SL- |
| low-use-short-function (opt-in) | short helper with few call sites that fits inline | direct | same, using call counts from the index | X | `unused_declaration` (0 callers only) |

### 4b. ast-grep slop rules (198 ids at HEAD, Python-only)

`n/a` rows are listed by id at the end of each file group. Python idioms with no Swift form
(truthiness, `dict.get`, comprehensions, `isinstance` tuples) dominate the `n/a` set.

**boolean_and_comparison.yaml (16)**

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| bool-comparison | `x == True` | direct | `x == true` / `x == false` on non-optional `Bool` | S (+T to exempt `Bool?`) | SL- |
| redundant-bool-ternary | `True if x else False` | direct | `c ? true : false` | S | SL- |
| chained-none-check | `x is not None and y is not None` | adapted | `x != nil && y != nil` followed by force unwraps -> `if let x, let y` | S | SL- |
| empty-string-or | `x == ''` | direct | `s == ""` -> `s.isEmpty` | S | `empty_string` |
| redundant-none-empty-check | `x is not None and x != ''` | adapted | `x != nil && x! != ""` / `x != nil && !x!.isEmpty` -> `x?.isEmpty == false` | S | SL- |
| len-as-condition, len-comparison | `len(x) == 0` | direct | `xs.count == 0`, `count > 0` -> `isEmpty` | S | `empty_count` |
| type-equality | `type(x) == T` | direct | `type(of: x) == T.self` -> `x is T` | S | SL- |
| multiple-isinstance-or | `isinstance(x, A) or isinstance(x, B)` | adapted | `x is A \|\| x is B` -> protocol or `switch` | S | SL- |
| chained-comparison-opportunity | `a < b and b < c` | adapted | `a <= b && b < c` -> `(a..<c).contains(b)` | S | SL- |
| n/a | | | pointless-bool-cast, redundant-bool-in-condition, isinstance-bool-exclusion, is-true-false-strict, bool-numeric-triple-guard, mutual-isinstance-or-and (truthiness / bool-is-int; Swift has neither) | | |

**conditionals.yaml (46)**

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| duplicated-if-condition | same condition in `if` and `elif` | direct | duplicate `else if` condition | S | `duplicate_conditions` |
| boolean-return-if-else, if-return-bool-else | `if c: return True else: return False` | direct | `if c { return true } else { return false }` (and `guard` form) -> `return c` | S | SL- |
| verbose-and-return, verbose-or-return, tail-predicate-chain | `if not x: return False` chains before final return | direct | `guard a else { return false }; return b` -> `return a && b` | S | SL- |
| ternary-same-value | `x if c else x` | direct | `c ? x : x` | S | SL- (`identical_operands` only for binary ops) |
| manual-min-max | manual `if a > b: m = a else: m = b` | direct | same or `a > b ? a : b` -> `max(a, b)` | S | SL- |
| nested-if-no-else | nested `if` with no else | direct | `if a { if b { } }` -> `if a, b { }` | S | SL- |
| nested-guard-invert | nested early-exit inside an `if` | adapted | invert to `guard ... else { return }` | S | SL- |
| repeated-if-continue | many `if c: continue` | adapted | many `if c { continue }` -> `for x in xs where ...` or one `guard` | S | SL- |
| unnecessary-elif, unnecessary-else-raise | `elif`/`else` after return/raise | direct | `else` after `return`/`throw`/`continue` | S | `superfluous_else` (opt-in) |
| redundant-guard-same-return | `if c: return r; return r` | direct | same | S | SL- |
| if-pass-else-action | `if c: pass else: ...` | direct | empty `if` branch with non-empty `else` | S | `no_empty_block` (partial) |
| value-compare-return-ladder, consecutive-if-same-variable | `if x == v1 ... elif x == v2` ladders | adapted | `if/else if` chain comparing one value -> `switch` | S | SL- |
| isinstance-return-ladder | isinstance ladder returning literals | adapted | `if x is A { return 1 } else if x is B` -> `switch x { case is A: }` or protocol requirement | S | SL- |
| duplicate-wrapper-return-branches, duplicate-wrapper-assign-branches, duplicate-tuple-return-branches, conditional-same-target-append/-extend/-subscript-assign, repetitive-list-append-elif | branches identical except one argument | direct | `if c { return f(a) } else { return f(b) }` -> `f(c ? a : b)`; same for `append`, `d[k] =`, tuple returns | S (subtree diff) | SL- |
| nested-attribute-guard-chain | `if x: if x.y: if x.y.z:` | adapted | `if x != nil { if x!.y != nil` -> optional chaining `x?.y?.z` | S | SL- |
| guard-return-none | `if x is None: return None` then return | adapted | `guard let x else { return nil }; return f(x)` -> `x.map(f)` / `x?.f()` | S | SL- |
| verbose-none-default | `if x is None: x = default` | direct | `if x == nil { x = d }` -> `x = x ?? d` | S | SL- |
| return-ternary-or-none, defensive-or-empty, defensive-if-return-same | ternary re-implementing `or` | direct | `x != nil ? x! : []` -> `x ?? []`; `return x != nil ? x : nil` -> `return x` | S | `redundant_nil_coalescing` (other case) |
| if-none-raise | `if x is None: raise` instead of a non-optional type | adapted | `guard let x else { fatalError() }` / `preconditionFailure` on a value that should be non-optional | S (+T) | SL- |
| defensive-isinstance-return, repeated-isinstance-validation, double-guard-same-value | type-policing guards in core logic | adapted | `guard let v = x as? T else { return/throw }` repeated on `Any` inputs | S | SL- |
| repeated-if-return-error, repeated-validation-calls | repeated per-field validation | adapted | repeated `if ... { throw ValidationError }` / `validateX()` calls -> table of validators | S (count) | SL- |
| tuple-value-err-caller-unpack | Go-style `v, err = f(); if err` | adapted | `let (v, err) = f(); if let err { ... }` -> `throws` / `Result` | S | SL- |
| optional-param-self-getter-fallback | optional param defaulted from `self` | adapted | `func f(x: T? = nil) { let x = x ?? self.y }` | S | SL- |
| lbyl-isfile-before-open | exists-check before open (TOCTOU) | direct | `FileManager.default.fileExists(atPath:)` then `Data(contentsOf:)`/`FileHandle`/`removeItem` | S | SL- |
| repeated-function-or-chain | `f(a) or f(b) or f(c) or f(d)` | adapted | `[a, b, c, d].contains(where: f)` | S | SL- |
| duplicate-regex-return | several regex searches returning same value | adapted (low) | several `firstMatch`/`range(of:options:.regularExpression)` with same result | S | SL- |
| ternary-none-comparison | `v if x is None else o` | adapted (low) | `x == nil ? v : o` -> `x.map { o } ?? v` (readability) | S | SL- |
| n/a | | | fetchone-none-check, stdout-or-if-stdout, isinstance-then-bound-check (Python API / types handle it) | | |

**defensive.yaml (26)**

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| defensive-try-soup-function | 3+ try/except blocks in one function | direct | 3+ `do { } catch { }` in one function | S | SL- |
| defensive-except-exception-heavy | 2+ catch-all handlers | direct | 2+ untyped `catch {` clauses in one function | S | `untyped_error_in_catch` (style only) |
| except-return-static-sentinel, sentinel-fallback-function, parse-and-fallback-exception | catch-all returning `None/False/[]/{}` | direct | `catch { return nil/false/[]/[:]/0/"" }`; `(try? f()) ?? default`; `Int(s) ?? 0` on untrusted input | S | SL- |
| wrap-raise-fstring | re-raise with message, loses original | direct | `catch { throw MyError.failed("\(error)") }` (stringifies, drops the underlying `Error`) | S | SL- |
| type-probe-ladder | back-to-back `if isinstance(same, T)` | direct | `if let a = x as? A { } ; if let b = x as? B { }` -> `switch x { case let a as A: }` | S | SL- |
| multi-none-or-chain | `if a is None or b is None: return` | direct | `if a == nil \|\| b == nil { return }` -> `guard let a, let b` | S | SL- |
| none-continue-in-loop | `if x is None: continue` | direct | `guard let x = ... else { continue }` / `if x == nil { continue }` -> `compactMap` / `for case let x?` | S | SL- |
| dispatch-by-string-equality | long `if op == "X" elif op == "Y"` | direct | `if s == "add" ... else if s == "sub"` or `switch s { case "add": }` on a `String` -> enum | S | SL- |
| go-style-err-tuple-return | `return None, error_msg` | direct | `-> (T?, Error?)`, `-> (T?, String?)`, `return (nil, "msg")` -> `throws` / `Result` | S | SL- |
| defensive-fstring-raise-heavy | 3+ raises with interpolated messages | adapted | 3+ `throw X("...\(v)...")` in one function | S (count) | SL- |
| defensive-none-return-heavy, return-none-guard-ladder, defensive-function-nullable-heavy | 3+ `return None` guards | adapted | 3+ `guard ... else { return nil }` in one function (threshold matters: `guard let` is idiomatic) | S (count) | SL- |
| raise-guard-ladder, function-with-many-type-guards, defensive-validator-function, defensive-validator-returnmix, defensive-function-isinstance-heavy, defensive-isinstance-raise-heavy, isinstance-guard-raise | dense guard/type-check preambles | adapted | one "guard density" rule: N+ `guard`/`if ... throw` or `as?` probes before the first real statement | S (count) | SL- |
| triple-attr-none-default-chain | `d.get(k, d1) or d2` | adapted | `d[k] ?? d1 ?? d2` with literal defaults | S | SL- |
| isinstance-return-constructor | `if isinstance(x, T): return T(x)` | adapted (low) | `if let s = x as? String { return String(s) }` | S | SL- |
| redundant-coerce-to-str | `str(x) if x is not None else ''` | adapted (low) | `x.map { String($0) } ?? ""`, `"\(x ?? "")"` on typed values | S | SL- |
| len-arity-raise | `if len(args) != N: raise` | adapted (low) | `guard args.count == N else { throw }` (CLI parsing; prefer ArgumentParser) | S | SL- |

**dict_patterns.yaml (29)**

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| dict-get-zero-default, manual-dict-counter-if-else | counter via `.get(k, 0)` / if-else | direct | `d[k] = (d[k] ?? 0) + 1`, `if d[k] == nil { d[k] = 1 } else { d[k]! += 1 }` -> `d[k, default: 0] += 1` | S | SL- |
| dict-get-empty-list-default, dict-get-empty-dict-default, manual-dict-setdefault | build-default-then-store | direct | `var a = d[k] ?? []; a.append(x); d[k] = a`, `if d[k] == nil { d[k] = [] }` -> `d[k, default: []].append(x)` | S | SL- |
| verbose-dict-key-access, get-then-none-check, manual-dict-get-assign | check-then-index | direct | `if d[k] != nil { let v = d[k]! }`, `if let v = d[k] { x = v } else { x = def }` -> `if let` / `d[k] ?? def` | S | SL- |
| check-key-in-dict-keys | `k in d.keys()` | direct | `d.keys.contains(k)` -> `d[k] != nil` | S | SL- |
| items-unused-value, items-unused-key | `for k, _ in d.items()` | direct | `for (k, _) in d` -> `d.keys`; `for (_, v) in d` -> `d.values` | S | SL- (`unused_enumerated` only for `enumerated()`) |
| verbose-dict-iteration | `for k in d.keys()` then `d[k]` | adapted | `for k in d.keys { d[k]! }` -> `for (k, v) in d` | S | SL- |
| verbose-dict-update, dict-from-pairs-loop, init-populate-iterate-dict | loop building a dict | direct | `var d = [:]; for x in xs { d[x.id] = x }` -> `Dictionary(uniqueKeysWithValues:)` / `Dictionary(grouping:)` | S | SL- |
| identity-dict-comprehension | `{k: v for k, v in d.items()}` | direct | `Dictionary(uniqueKeysWithValues: d.map { ($0.key, $0.value) })` -> `d` | S | SL- |
| repeated-dict-key-assignment | many consecutive `d[k] = ...` | direct | consecutive `d["a"] = ...; d["b"] = ...` -> literal | S | SL- |
| update-if-present-dict | `if x is not None: updates[k] = x` per arg | direct | `if let x { params["x"] = x }` repeated (assigning an optional already does this) | S | SL- |
| chained-dict-get, deep-dict-access | `.get().get()`, 4+ levels of indexing | adapted | `(json["a"] as? [String: Any])?["b"]` digging, `d["a"]?["b"]?["c"]` -> `Codable` model | S | SL- |
| dict-get-empty-string-default | `d.get(k, '')` then truthiness | adapted | `let v = d[k] ?? ""; if !v.isEmpty` conflates missing and empty | S | SL- |
| verbose-dict-elif-updates | `d[k] = v` per elif branch | adapted | same in `if/else if` chain -> `switch` returning the value | S | SL- |
| n/a | | | dict-get-default-none, list-dict-keys, sorted-dict-keys-wrap, sorted-key-indexed-dict-comprehension, dict-comprehension-from-keys, dict-get-default-inside-keyerror-try, sorted-items-default-key (Python API) | | |

**loops_and_comprehensions.yaml (35)**

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| for-range-len | `for i in range(len(x))` | direct | `for i in 0..<xs.count { xs[i] }` -> `for x in xs` / `indices` / `enumerated()` | S | SL- |
| verbose-list-append-loop, init-populate-iterate-list | append loop | direct | `var r: [T] = []; for x in xs { r.append(f(x)) }` -> `map` / `compactMap` | S | SL- |
| list-extend-from-loop | `for x in it: lst.append(x)` | direct | -> `append(contentsOf:)` | S | SL- |
| consecutive-append-calls | several `.append()` | direct | `a.append(x); a.append(y)` -> `append(contentsOf: [x, y])` | S | SL- |
| list-self-concat | `lst = lst + [x]` | direct | `xs = xs + [x]` -> `xs.append(x)` | S | SL- |
| manual-sum-loop, manual-count-loop | accumulator loops | direct | `var n = 0; for x in xs { n += x.v }` -> `reduce`; count loop -> `count(where:)` (Swift 6) / `filter{}.count` | S | `reduce_boolean` (other case) |
| set-add-loop, manual-set-union-loop | set-building loop | direct | `for x in xs { s.insert(f(x)) }` -> `Set(xs.map(f))`, `formUnion` | S | SL- |
| manual-find-return-none | loop returning first match else None | direct | `for x in xs { if c(x) { return x } }; return nil` -> `first(where:)` | S | `first_where` (only `filter{}.first`) |
| redundant-list-comprehension | `[x for x in it]` | direct | `xs.map { $0 }` -> `Array(xs)` | S | SL- |
| unnecessary-list-call, list-wrap-list, verbose-sorted-list | redundant materialization | direct | `for x in Array(seq)`, `Array([a, b])`, `Array(xs).sorted()` | S | `array_init` (partial) |
| comprehension-used-but-ignored-result | result of a comprehension discarded | direct | `_ = xs.map { sideEffect($0) }` -> `for`/`forEach` | S | SL- |
| redundant-continue | `continue` at end of loop body | direct | same | S | SL- |
| long-tuple-unpacking | 5+ tuple elements | direct | tuples of 5+ elements -> struct | S | `large_tuple` |
| manual-index-unpack | `a = p[0]; b = p[1]` | direct | `let a = p.0; let b = p.1` -> `let (a, b) = p` | S | SL- |
| split-magic-index | `s.split()[N]` | direct | `s.split(separator: ",")[2]`, `components(separatedBy:)[N]` | S | SL- |
| membership-test-list-literal, set-literal-list | list literal for membership | adapted (low) | `[a, b, c, d].contains(x)` inside a loop -> `Set` | S | SL- |
| verbose-missing-remove-loop | copy-then-remove to find missing | adapted | -> `Set(required).subtracting(present)` | S | SL- |
| redundant-blank-check | `isspace() or not line` then `strip()` | adapted | `s.isEmpty \|\| s.trimmingCharacters(in: .whitespaces).isEmpty` | S | SL- |
| materialize-then-sort-return | temp list then `sorted()` | adapted (low) | `let tmp = xs.map(f); return tmp.sorted()` | S | `direct_return` (partial) |
| verbose-range-zero-start | `range(0, n)` | adapted (low) | `stride(from: 0, to: n, by: 1)` -> `0..<n` | S | SL- |
| n/a | | | list-map-filter, listcomp-in-builtin-call, join-list-literal, join-list-comprehension, sorted-list-comprehension-wrap, set-generator-wrap, frozenset-list-wrap, slice-assign-listcomp-self, fixed-chunk-file-hash (Python comprehension/generator API) | | |

**misc.yaml (23)**

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| except-pass-silence, swallow-exception-pass-multi-stmt | `except: pass` | direct | empty `catch {}` or `catch { /* ignore */ }` | S | `no_empty_block` (opt-in, a comment satisfies it) |
| except-bare-reraise | catch only to re-raise | direct | `catch { throw error }` | S | SL- |
| unnecessary-lambda | `lambda x: f(x)` | direct | `xs.map { f($0) }` -> `xs.map(f)` | S | `prefer_key_path` (property access only) |
| pointless-lambda-call | immediately-invoked lambda | adapted | `{ ... }()` inside a function body (exempt stored-property initializers, an idiom) | S | SL- |
| empty-init | empty `__init__` | direct | `init() {}` / init that only assigns params 1:1 on a struct | S | `unneeded_synthesized_initializer` |
| redundant-return-none | `return None` at end | direct | bare `return` / `return ()` at the end of a `Void` function | S | `redundant_void_return` (signature only) |
| identity-wrapper-function | `def f(x): return g(x)` | direct | = trivial-wrapper (4a) | S/X | SL- |
| predicate-isinstance-wrapper | `def is_X(v): return isinstance(v, T)` | direct | `func isFoo(_ v: Any) -> Bool { v is Foo }` | S | SL- |
| wrapper-isvalid-oneliner | `is_valid_x` wrapping one regex call | adapted (low) | `func isValidEmail(_ s: String) -> Bool { s.wholeMatch(of: re) != nil }` | S | SL- |
| per-method-assert-not-none | `assert self.x is not None` per method | adapted | `precondition(x != nil)` / `assert(self.x != nil)` / `guard let x = self.x else { fatalError() }` at method entry -> non-optional property | S | SL- |
| del-unused-param | `del param` to silence lint | adapted | `_ = param` in body -> drop the parameter or name it `_` | S | `unused_parameter` (needs compile) |
| section-banner-comment | decorative banners | adapted | `// =====`, `// -----`, `/* ***** */` banners; keep `// MARK:` (Swift idiom) | R | SL- |
| dataclass-tagged-union-discriminator | `kind: str` + many Optional fields | direct | struct with `kind`/`type` (String or enum) + 2+ optional properties -> enum with associated values | S | SL- |
| empty-exception-subclass | empty Error subclass | adapted | `struct FooError: Error {}` per failure -> one `enum` error | S | SL- |
| dataclass-count-explosion | 10+ dataclasses in a file | adapted | 10+ small structs in one file | S | `one_declaration_per_file` (opposite policy) |
| manual-removeprefix-replace | `replace(p, '')` after `startswith` | adapted (low) | `s.hasPrefix(p) ? String(s.dropFirst(p.count)) : s` | S | SL- |
| tokenizer-char-append-branch | per-char tokenizer branches | adapted (low) | `if c == "(" { tokens.append(.lparen); i += 1 }` ladders -> table | S | SL- |
| n/a | | | except-oserror-ioerror-pair, pragma-no-cover-defensive, dataclass-few-attributes (small structs are idiomatic Swift), lambda-generator-throw, oswalk-relpath-sep-replace | | |

**type_annotations.yaml (6)**

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| generic-with-any | `List[Any]`, `Dict[str, Any]` | direct | `[Any]`, `[String: Any]`, `Set<AnyHashable>` | S | SL- |
| optional-any, union-with-any | `Optional[Any]`, `X \| Any` | adapted | `Any?` | S | SL- |
| callable-any-return | `Callable[..., Any]` | direct | `(…) -> Any` closure types | S | SL- |
| object-type-annotation | `object` annotation | adapted | `AnyObject`/`NSObject` where a protocol fits | S | SL- |
| legacy-typing-capitalized-imports | deprecated typing aliases | adapted | `NSString`, `NSArray`, `NSDictionary`, `NSNumber` in Swift code | S | `legacy_objc_type` |

**type_conversions.yaml (16)**

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| manual-str-join, manual-line-continuation-join | `+=` string build in loop | direct | `s += x + ","` in a loop -> `joined(separator:)` | S | SL- |
| json-dumps-then-loads | JSON round-trip to copy | direct | `JSONDecoder().decode(T.self, from: JSONEncoder().encode(x))` / `JSONSerialization` round-trip | S | SL- |
| verbose-type-conversion-chain, int-float-coerce, double-conversion-int-float | `str(int(x))`, `int(float(x))` | direct | `Int(Double(s)!)`, `String(Int(x))`, `Int(String(x))` | S | SL- |
| unnecessary-cast-str, redundant-str-in-fstring | `str('x')`, `f'{str(x)}'` | direct | `String("x")`, `"\(String(x))"`, `"\(x.description)"` | S | `compiler_protocol_init` (other case) |
| verbose-string-concat-str, verbose-string-literal-plus-str | `str(x) + str(y)` | direct | `String(x) + String(y)`, `"id: " + String(id)` -> interpolation | S | SL- |
| manual-bool-str-parse | `if s == 'true' ... elif s == 'false'` | direct | same, -> `Bool(s)` | S | SL- |
| manual-quote-strip | strip quotes by index | adapted (low) | `s.hasPrefix("\"") && s.hasSuffix("\"")` then `dropFirst().dropLast()` | S | SL- |
| suffix-slice-removesuffix | `s[:-len('lit')]` | adapted (low) | `String(s.dropLast("lit".count))` after `hasSuffix` | S | SL- |
| n/a | | | json-loads-read, manual-float-dot-check, returncode-int-cast | | |

### 4c. slop-code-bench legacy `slop_rules.yaml` (MIT, removed in `8e3a8b6`)

214 ids. 59 ids are not in scb-check HEAD; they are the earlier "guard-rail" family
(`guard-rail-helper-function`, `paranoid-validator-helper-function`, `nullable-forwarding-wrapper`,
`nullable-method-wrapper`, `try-except-sentinel-wrapper`, `exception-sentinel-helper-function`,
`go-style-result-function`, `ad-hoc-result-*`, `none-error-tuple-return`, `guard-helper-graveyard-module`,
`exp-*` experiments, `dict-str-any`, `list-any`, `frozen-micro-dataclass`, ...). Swift view: they collapse
into the themes already above (guard density, sentinel returns, Go-style tuples, `[String: Any]`,
nullable pass-through wrappers). One new idea worth keeping: **guard-helper-graveyard-module** /
**guard-rail-utility-module** = a file made mostly of tiny validation helpers (`Validators.swift`,
`Guards.swift`). Swift: adapted, X (count helpers per file and their callers).

### 4d. slop-code-bench LLM-judge rubric (MIT, `configs/rubrics/llm_judge.jsonl`, 45 criteria)

Language-agnostic criteria meant for an LLM judge. Static detectability in Swift:

| criterion | Swift static rule possible? | Swift construct / heuristic | Detect |
| --- | --- | --- | --- |
| narration_comments | yes | `// Step 1:`, `// First,`, `// Now we`, `// Next,` comments (same as sloplint SLP004) | R |
| echo_docstrings | partly | `/// Returns the user.` on `func user()`: doc comment whose words are a subset of the identifier words | S |
| entry_exit_logging | yes | `logger.debug("Entering ...")` / `print("enter")` as first/last statement of a function < 20 lines | S |
| class_prefix_in_members | yes | `struct User { var userName; func userValidate() }` | S |
| delegation_only_class | yes | type whose every method forwards to a stored property's same-name method | S/X |
| lonely_interface, interface_per_class, one_subclass_hierarchy | yes | protocol with exactly one conforming type in the module (exempt test doubles in Tests/) | X |
| single_entry_registry | yes | dictionary/registry literal with one entry used for dispatch | S |
| factory_returns_constant | yes | `static func make() -> P { ConcreteP() }` with no branching | S |
| strategy_never_varies | partly | stored `let strategy: any P` set once in init from a constant | X |
| cache_for_literals | partly | memo dictionary around a trivial computation | S |
| parallel_small_collection | partly | `withTaskGroup`/`concurrentPerform` over a literal or small fixed collection | S |
| lazy_always_accessed | partly | `lazy var` read in `init` or every method | X |
| redundant_null_check | yes | same optional checked twice within 10 lines; `if let x` after `guard let x` | S |
| default_on_required_field | partly | `?? default` on a non-optional value (compiler warns) or on a value set in init | T |
| silent_truncation | partly | `prefix(n)`/`dropLast` on input data with no log/throw nearby | S heuristic |
| silent_resource_creation | partly | `createDirectory(..., withIntermediateDirectories: true)` in a read path | S heuristic |
| unrequested_features, handling_excluded_cases, validation_mismatch, domain_blind_normalization | no | needs the spec | L |
| scaffold_remnants, stub_implementations | yes | `fatalError("Not implemented")`, `// TODO: implement`, `return []`/`return nil`-only bodies | S |
| unnecessary_monadic_wrappers | partly | `-> T?` that never returns `nil`; `Result<T, Error>` that never fails | S |
| unnecessary_type_wrappers | yes | `struct UserID { let value: String }` with no validation, protocol or behavior | S |
| nested_async_flows | yes | completion handlers nested 2+ deep; `Task { }` inside `Task { }` | S |
| inline_state_machines | partly | `var state: String`/`Int` mutated in several branches | S |
| boolean_success_flags | yes | `func save() -> Bool` with `catch { return false }` | S |
| sentinel_values_as_errors | yes | `return -1`, `return ""` on failure paths | S |
| error_message_destruction | yes | `catch { throw AppError.unknown }` / generic message | S |
| retry_loops_hiding_failures | yes | `for _ in 0..<n { do { try f(); break } catch { } }` | S |
| lenient_parsing | partly | `Int(s) ?? 0`, `try? decoder.decode(...) ?? T()` | S |
| type_coercion_hiding_mismatches | partly | `as? T ?? default`, `String(describing:)` used as conversion | S |
| defensive_cloning_hiding_mutation | n/a | value semantics make it moot (struct copies) | - |
| handrolled_standard_operations | yes | covered by the collection rules in 4b | S |
| log_level_hiding | partly | `logger.debug` inside `catch` | S |
| correlation_id_absence | no | | L |
| implicit_default_parameters | partly | `Bool` parameter with a default value that switches behavior (`force: Bool = false`) | S |
| silent_fallbacks | partly | chains of `?? (try? b()) ?? c()` | S |
| auto_correction_without_warning | partly | `min(max(x, lo), hi)` clamping on input with no log | S heuristic |
| null_coalescing_abuse | partly | `?? ""` / `?? 0` density per function | S (count) |
| stringly_typed_logic | yes | `String` compared against 3+ literals (see dispatch-by-string-equality) | S |
| ignoring_return_values | partly | `_ = try?` on a call that returns a value; `@discardableResult` on non-builder APIs | S |
| validation_theater | partly | validation function whose result is unused | X |

## 5. ruarfff/anti-slop-python (MIT)

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| SPY001 no-any-containers | `dict`/`list`/`set`/`tuple` of `Any` | direct | `[Any]`, `[String: Any]`, `Set<AnyHashable>`, tuples with `Any` | S | SL- |
| SPY002 no-dynamic-attribute-access | `getattr`/`setattr`/`delattr` | adapted | `value(forKey:)`, `setValue(_:forKey:)`, `Mirror` children lookup, `perform(Selector(("x")))` | S | SL- |
| SPY003 too-many-module-lines | module > 500 lines (tests > 1500) | direct | file length with separate test threshold | R | `file_length` (one threshold) |
| Ruff ANN001-003, ANN201-206 | missing annotations | n/a | Swift requires parameter and return types | - | - |
| Ruff ANN401 | `Any` parameter | direct | `Any` parameter | S | SL- |
| Ruff ASYNC2xx | blocking HTTP/subprocess/open/input/sleep in async | adapted | `Thread.sleep`, `sleep()`, `usleep`, `DispatchSemaphore.wait()`, `Data(contentsOf: remoteURL)`, `String(contentsOf:)`, `Process.waitUntilExit()`, `readLine()` inside `async` functions or actors | S | SL- |
| Ruff F403 | wildcard import | n/a | Swift imports are whole-module by design; `@_exported import` is the closer smell | R | SL- |
| Ruff C901 | cyclomatic complexity > 10 | direct | same | S | `cyclomatic_complexity` |
| Ruff PLR0915 | > 40 statements per function | direct | statements per function | S | `function_body_length` (lines, not statements) |
| Ruff TID251 | ban `mock.patch` | adapted | method swizzling in tests (see no-module-mocking) | R/S | SL- |
| Ruff E722, BLE001 | bare / broad except | adapted | untyped `catch` that swallows (Swift's bare `catch` is normal when it rethrows or handles) | S | `untyped_error_in_catch` (style only) |

## 6. galthran-wq/sloplint (no LICENSE file; Cargo.toml says MIT)

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| SLP010 | comments banned by default | adapted (opt-in) | per-path comment ban; too strict as a default for Swift (`///` docs, `// MARK:`) | R | SL- |
| SLP001 | "what" comments restating code | adapted | comment whose words mostly repeat the next line's identifiers (`// increment counter` above `counter += 1`) | S + token overlap | SL- |
| SLP002 | docstrings restating code | adapted | `///` summary whose words are the function name split | S | SL- |
| SLP004 | AI narration tells: deferral (`for now`, `in production this would`, `placeholder`, `not implemented yet`, `simplified version`), hedging (`should work`, `probably`, `I think`), step narration, ASCII dividers, `this function ...` | direct | same phrase lists in `//` and `///` comments | R | `todo` (TODO/FIXME only) |
| SLP020 | cross-file duplicate / near-duplicate functions (Jaccard >= 0.85, >= 3 statements) | direct | token-shingle similarity of function bodies | X | SL- |
| SLP030 | overly defensive try/except | direct | `do/catch` around non-throwing work, catch-all that swallows, `try?` everywhere | S | SL- |
| SLP040 | redundant type hints | direct | `let x: Int = 0`, `let u: User = User()` | S | `redundant_type_annotation` |
| SLP050 | non-ASCII source (emoji) | adapted | emoji in identifiers, comments, log strings (allow in localized user-facing strings) | R | SL- |
| SLP060 | verbose mechanical identifiers (> 4 words) | direct | `userAccountValidationResultHandler` | S | `identifier_name` (length chars, not words) |
| SLP080 | file > 400 lines | direct | same | R | `file_length` |
| SLP082 | control-flow nesting > 4 | direct | same | S | `nesting` (types/functions), `cyclomatic_complexity` |
| SLP084 | nested data literals past depth 3 | direct | `[String: Any]` literal of dict-of-array-of-dict | S | SL- |
| SLP090 | > 15 modules in one directory | direct | > N `.swift` files in one directory | filesystem | SL- |
| SLP120 | god class via LCOM4 | direct | type whose methods split into unrelated groups over stored properties | S | `type_body_length` (size only) |
| SLP130 | literal-dispatch / isinstance ladders > 3 branches | direct | `if x == "a" ... else if` / `if x is A ... else if x is B` chains | S | SL- |
| SLP180 | undeclared third-party imports | adapted | `import Foo` where `Foo` is not a dependency of the target in `Package.swift` (compiler catches it at build; useful for scripts) | X | SL- |
| SLP210 | phantom security guards (called but never defined) | adapted | call to `validateToken`/`requireAuth`-like names that resolve nowhere (compiler catches in Swift unless dynamic) | X | n/a mostly (compiler) |
| SLP220 | corrupted AI output: leftover ``` fences, merge markers, `<file>` tags, prose paste | direct | same in `.swift` files (compiler fails, but scripts/snippets and comments may hide them) | R | SL- |
| SLP230 | mock/placeholder data in prod code: `@example.com`, fake phones, nil UUIDs, `changeme`, dummy returns | direct | same literals outside `Tests/`, `#Preview`, `PreviewProvider` | R/S | SL- |
| SLP240 | ghost scaffolding: top-level decl never referenced; flag read but never defined | direct | unused top-level types/functions | X | `unused_declaration` (analyzer rule, needs compile) |
| SLP250 | cross-language pollution | direct | JS/Python/Kotlin idioms in Swift: `.length`, `console.log`, `toString()`, `len(`, `.size()`, `println(`, `null`, `this.` | R/S | SL- |
| metrics (cyclomatic, cognitive, CK class metrics, fan-out, docstring coverage, mock-heavy tests) | quality panel | direct | same metrics on Swift | S/X | partial |

## 7. voku/slop-scan (MIT)

| id | Detects | Swift | Swift construct | Detect | SL |
| --- | --- | --- | --- | --- | --- |
| php.empty-catch | catch with no statements | direct | `catch {}` | S | `no_empty_block` (opt-in) |
| php.exception-wrap-without-previous | new exception from caught one without `previous` | direct | `catch { throw MyError(message: error.localizedDescription) }` without storing `underlying: error` | S | SL- |
| php.error-obscuring-catch | replace failure with a generic exception | direct | `catch { throw AppError.unknown }` | S | SL- |
| php.error-swallowing | catch that logs/prints and continues | direct | `catch { print(error) }` / `catch { logger.error(...) }` with no `throw`/`return` | S | SL- |
| php.catch-default-fallbacks | catch returning `null`/`[]`/`''`/`false`/`0` | direct | `catch { return nil/[]/""/false/0 }` | S | SL- |
| php.catch-returns-exception-message | exception message returned/stored as data | direct | `catch { return error.localizedDescription }`, `result["error"] = "\(error)"` | S | SL- |
| php.generic-status-envelopes | `['success' => bool, 'message' => ...]` arrays | adapted | `["success": true, "data": x]` dict literals; `struct Response { let success: Bool; let message: String? }` | S | SL- |
| php.generic-array-casts | `json_decode(..., true)` into `$data`/`$payload` bags | adapted | `JSONSerialization.jsonObject(...) as? [String: Any]` assigned to `data`/`payload`/`json`/`result` | S | SL- |
| php.debug-output | `var_dump`, `print_r`, `dd()` | direct | `print`, `debugPrint`, `dump`, `NSLog` | R/S | SL- |
| php.blanket-static-analysis-suppressions | broad `@phpstan-ignore` | direct | `// swiftlint:disable all`, file-wide `swiftlint:disable` without `:next`/`:this`, `// swift-format-ignore-file` | R | `blanket_disable_command` |
| php.excessive-static-analysis-suppressions | file with too many suppressions | direct | count of `swiftlint:disable`, `@preconcurrency`, `nonisolated(unsafe)`, `@unchecked Sendable` per file | R | SL- |
| php.stacked-static-analysis-suppressions | back-to-back suppressions | direct | consecutive `// swiftlint:disable:next` lines | R | SL- |
| php.commented-out-code | comments that parse as code | direct | `// let x = ...`, `// foo(bar)` | R + parse attempt (S) | SL- |
| php.magic-numbers | numeric literals in bodies except 0/1 | direct | same | S | `no_magic_numbers` (opt-in) |
| php.misleading-phpdoc-types | doc types disagree with / duplicate native types | adapted | `/// - Parameter x: Int` / `- Returns: String` doc that restates or contradicts the Swift type; DocC parameter names that do not match | S | `orphaned_doc_comment`, `local_doc_comment` (other cases) |
| php.placeholder-comments | TODO/FIXME/HACK/placeholder/temporary | direct | same | R | `todo`, `expiring_todo` |
| php.pass-through-wrappers | functions that only forward | direct | = trivial-wrapper | S/X | SL- |
| php.directory-fanout-hotspot | many files in one dir | direct | = SLP090 | filesystem | SL- |
| php.over-fragmentation | many tiny files in one dir | direct | directory with many files under N lines | filesystem | SL- |
| php.duplicate-function-signatures | same signature repeated across repo | direct | same function signature in several files | X | SL- |
| php.clone-cluster | identical function bodies across repo | direct | = clone detection | X | SL- |
| php.return-constant-stub | only statement is `return null/[]/''/false/0` | direct | `func f() -> [T] { return [] }`, `-> T? { nil }`, `-> Bool { false }` outside protocol default impls and test doubles | S | SL- |
| php.placeholder-method-bodies | empty methods in concrete classes, not-implemented throws, `// ... existing code ...` elisions | direct | empty `func` bodies, `fatalError("Not implemented")`, `preconditionFailure("TODO")`, `// ... existing code ...` | S/R | `no_empty_block` (partial) |
| php.type-escape-hotspots | files dense in `mixed` and casts | direct | density of `Any`, `as!`, `as?`, `!` per file | S | SL- |
| php.mock-heavy-tests-without-assertions | tests that build mocks but assert nothing | direct | XCTest/Swift Testing test with mocks/stubs and no `XCTAssert`/`#expect` | S | SL- |
| php.duplicate-mock-setup | same mock setup in 3+ test files | adapted | same stub configuration block across test files | X | SL- |
| markdown.low-signal | generic checklist Markdown without anchors | direct | same on `*.md` / DocC articles | R | SL- |

---

## Deduplicated Swift-transposable rules (proposed catalog)

Each line: proposed id — Swift construct — detection — sources — SwiftLint overlap.
Only `direct` and `adapted` rules with real value; low-value style rules are left in the tables above.

### A. Error handling (largest and most AI-specific theme)

1. `empty-catch` — `catch {}` or a catch whose only content is a comment — S — slop-scan empty-catch, scb except-pass-silence, nkzw no-empty — SL `no_empty_block` partial (comment passes).
2. `catch-swallows` — catch that only logs/prints and falls through — S — slop-scan error-swallowing, scb swallow-exception-pass-multi-stmt — none.
3. `catch-returns-default` — `catch { return nil/[]/""/false/0 }`, `(try? f()) ?? default`, whole-function try/catch-to-sentinel — S — slop-scan catch-default-fallbacks, scb except-return-static-sentinel/sentinel-fallback-function/parse-and-fallback-exception, SCBench boolean_success_flags/sentinel_values_as_errors — none.
4. `catch-rethrow-only` — `catch { throw error }` — S — scb except-bare-reraise, nkzw no-useless-catch — none.
5. `error-wrap-loses-cause` — new error built from `"\(error)"`/`localizedDescription` without keeping the underlying `Error`, or replaced by a generic case — S — slop-scan exception-wrap-without-previous/error-obscuring-catch, scb wrap-raise-fstring, nkzw preserve-caught-error, SCBench error_message_destruction — none.
6. `error-as-data` — `return error.localizedDescription`, `dict["error"] = "\(error)"` — S — slop-scan catch-returns-exception-message — none.
7. `log-and-throw` — logging then throwing in the same block — S — Factory no-log-exception-with-throw — none.
8. `try-soup` — 3+ `do/catch` or 2+ catch-all clauses in one function — S — scb defensive-try-soup-function/defensive-except-exception-heavy, sloplint SLP030 — none.
9. `catch-type-ladder` — `catch { if error is A ... else if let e = error as? B }` instead of typed `catch let e as A` clauses — S — anti-slop effect/no-manual-effect-error-tag — none.
10. `go-style-error-tuple` — `-> (T?, Error?)`, `-> (T?, String?)`, `let (v, err) = f(); if let err` — S — scb go-style-err-tuple-return/tuple-value-err-caller-unpack — none.
11. `retry-swallows-failures` — retry loop with empty catch — S — SCBench retry_loops_hiding_failures — none.
12. `boolean-success-flag` — `func f() -> Bool` whose catch returns `false` — S — SCBench boolean_success_flags — none.

### B. Type escape hatches (TS `unknown`/`any` and Python `Any` rules map onto Swift `Any`)

13. `no-any-in-api` — `Any`/`Any?`/`AnyObject` as parameter, return, property, or `typealias` target — S — anti-slop no-unknown-parameters/returns/type-aliases/no-object-parameters, nkzw no-explicit-any, scb generic-with-any/optional-any/callable-any-return/object-type-annotation, Ruff ANN401 — none.
14. `no-untyped-dictionary` — `[String: Any]`, `[AnyHashable: Any]`, `NSDictionary`, nested dict digging `(d["a"] as? [String: Any])?["b"]` -> `Codable` — S — anti-slop no-unsafe-dictionary-type, SPY001, scb chained-dict-get/deep-dict-access, slop-scan generic-array-casts, sloplint SLP084 — none.
15. `force-cast-chain` / `widen-then-cast` — `(x as Any) as! T`, `let y: Any = x; y as! T` — S — anti-slop no-chained-type-assertions/no-widen-then-assert/no-known-value-widening — SL `force_cast` partial.
16. `safety-comment-required` — `// SAFETY:` (configurable) required above `as!`, `try!`, `x!`, `unsafeBitCast`, `Unsafe*Pointer`, `@unchecked Sendable`, `nonisolated(unsafe)`, `assumeIsolated` — S + trivia — anti-slop require-safety-comment-for-type-assertion — SL bans exist (`force_cast`, `force_try`, `force_unwrapping`) but no justify-instead-of-ban mode.
17. `type-probe-ladder` — back-to-back `as?`/`is` probes or `type(of:) ==` on one value -> `switch` with `case let x as T` — S — scb type-probe-ladder/isinstance-return-ladder/type-equality, anti-slop no-runtime-typeof, sloplint SLP130 — none.
18. `dynamic-member-access` — `value(forKey:)`, `setValue(_:forKey:)`, `Mirror` field lookup, `perform(Selector(...))` — S — anti-slop no-reflect-get/apply, SPY002 — none.
19. `type-escape-density` — per-file density of `Any`, `as!`, `as?`, `!`, `try!` — S — slop-scan type-escape-hotspots — none.
20. `default-on-own-enum` — `default:` in a `switch` over a module-owned enum — S heuristic / T — Cloudflare switch-exhaustiveness-check — none.

### C. Defensive noise and optional handling

21. `guard-density` — N+ `guard`/`if ... { return nil / throw }` or `as?` probes before the first real statement — S — scb defensive.yaml family (11 ids), legacy guard-rail family — none.
22. `optional-precondition-per-method` — `precondition(x != nil)`, `guard let x = self.x else { fatalError() }` repeated across methods -> make the property non-optional — S — scb per-method-assert-not-none/if-none-raise — none.
23. `redundant-nil-check` — same optional checked twice within a few lines; `x != nil && y != nil` then `!` — S — scb chained-none-check/multi-none-or-chain, SCBench redundant_null_check — none.
24. `optional-loop-skip` — `guard let x else { continue }` -> `compactMap` / `for case let x?` — S — scb none-continue-in-loop — none.
25. `nil-coalescing-chain` — `a ?? b ?? literal`, `?? ""`/`?? 0` density, `(try? x) ?? (try? y)` — S — scb triple-attr-none-default-chain, SCBench null_coalescing_abuse/silent_fallbacks/lenient_parsing — SL `redundant_nil_coalescing` (other case).
26. `toctou-file-exists` — `fileExists(atPath:)` before reading/removing the same path — S — scb lbyl-isfile-before-open — none.

### D. Hand-rolled standard operations (collections, strings, dictionaries)

27. `manual-map-loop` — append loop -> `map`/`compactMap`/`filter`; `append` loop -> `append(contentsOf:)`; consecutive `append` — S — scb verbose-list-append-loop/list-extend-from-loop/consecutive-append-calls/init-populate-iterate-list — none.
28. `manual-reduce-loop` — sum/count accumulator loops -> `reduce`/`count(where:)` — S — scb manual-sum-loop/manual-count-loop — none.
29. `manual-first-where` — `for x in xs { if c { return x } }; return nil` — S — scb manual-find-return-none — SL `first_where` partial.
30. `index-loop` — `for i in 0..<xs.count { xs[i] }` — S — scb for-range-len — none.
31. `reduce-copying-accumulator` — `reduce([]) { $0 + [x] }` -> `reduce(into:)` — S — anti-slop no-reduce-accumulator-copy, oxc no-accumulating-spread — SL `reduce_into` (opt-in).
32. `filter-map-chain` — eager `.filter{}.map{}` -> `compactMap`/`lazy`/one pass — S — anti-slop no-array-filter-map — SL `contains_over_filter_*` partial.
33. `dictionary-default-subscript` — `d[k] = (d[k] ?? 0) + 1`, `var a = d[k] ?? []; a.append; d[k] = a`, `if d[k] == nil { d[k] = v }` -> `d[k, default:]` — S — scb dict-get-zero-default/manual-dict-counter-if-else/manual-dict-setdefault/dict-get-empty-*-default — none.
34. `dictionary-build-loop` — loop filling a dict -> `Dictionary(uniqueKeysWithValues:)`/`grouping:`; identity re-map; `for (k, _) in d` -> `keys` — S — scb verbose-dict-update/dict-from-pairs-loop/identity-dict-comprehension/items-unused-* — none.
35. `check-then-index` — `if d[k] != nil { d[k]! }`, `d.keys.contains(k)` — S — scb verbose-dict-key-access/check-key-in-dict-keys/get-then-none-check — none.
36. `redundant-conversion` — `String("x")`, `Array([a])`, `xs.map { $0 }`, `Int(Double(s)!)`, `"\(String(x))"`, `String(a) + String(b)`, JSON encode/decode round-trip as copy — S — scb type_conversions.yaml, list-wrap-list, redundant-list-comprehension — SL `array_init`, `compiler_protocol_init` partial.
37. `string-concat-in-loop` — `s += ...` in a loop -> `joined(separator:)` — S — scb manual-str-join — none.
38. `unnecessary-closure` — `xs.map { f($0) }` -> `xs.map(f)`; `{ ... }()` inside a function body — S — scb unnecessary-lambda/pointless-lambda-call — SL `prefer_key_path` partial.

### E. Verbose control flow

39. `bool-literal-return` — `if c { return true } else { return false }`, `c ? true : false`, `x == true` — S — scb boolean-return-if-else/if-return-bool-else/redundant-bool-ternary/bool-comparison/verbose-and-return/tail-predicate-chain — none.
40. `duplicate-branches` — `if/else` branches identical except one argument -> hoist the ternary; `c ? x : x`; `if c { return r }; return r` — S — scb duplicate-*-branches/conditional-same-target-*/ternary-same-value/redundant-guard-same-return — SL `duplicate_conditions` (other case).
41. `collapsible-if` — `if a { if b { } }` -> `if a, b`; nested early exit -> `guard` — S — scb nested-if-no-else/nested-guard-invert/repeated-if-continue — none.
42. `literal-dispatch-ladder` / `stringly-typed` — `if x == "a" ... else if x == "b"` (3+), `switch` on `String` literals, nested ternaries on one value -> enum + `switch` — S — scb dispatch-by-string-equality/value-compare-return-ladder/consecutive-if-same-variable, sloplint SLP130, anti-slop prefer-effect-match/no-manual-tag-comparison, Factory no-exported-string-union-types, SCBench stringly_typed_logic — none.
43. `redundant-trailing-jump` — `continue` at loop end, bare `return` at end of `Void` func, `else` after `return` — S — scb redundant-continue/redundant-return-none/unnecessary-elif — SL `superfluous_else` partial.
44. `manual-min-max` — S — scb manual-min-max — none.

### F. Structure, indirection, and over-engineering

45. `trivial-wrapper` — function that only forwards its parameters (keep-reasons: protocol witness, `override`, `@objc`, attributes, public API) — X — scb trivial-wrapper/identity-wrapper-function/predicate-isinstance-wrapper, slop-scan pass-through-wrappers — none.
46. `low-use-short-function` (opt-in) — short helper with 1-2 call sites that fits inline — X — scb — SL `unused_declaration` (0 callers only).
47. `lonely-protocol` — protocol with exactly one conformer in the module (exempt test doubles) — X — SCBench lonely_interface/interface_per_class/one_subclass_hierarchy — none.
48. `delegation-only-type`, `factory-returns-constant`, `single-entry-registry`, `unnecessary-wrapper-type` (`struct X { let value: String }` with no behavior) — S/X — SCBench rubric — none.
49. `tagged-struct-should-be-enum` — struct with `kind`/`type` field plus 2+ optionals — S — scb dataclass-tagged-union-discriminator — none.
50. `empty-error-type-per-case` — many `struct FooError: Error {}` — S — scb empty-exception-subclass — none.
51. `method-ignores-self` — instance method that never touches `self` — S — Factory config class-methods-use-this — none.
52. `nested-func-captures-nothing` — S — nkzw unicorn/consistent-function-scoping — none.
53. `ghost-declaration` — top-level declaration referenced nowhere — X — sloplint SLP240 — SL `unused_declaration` (analyzer, needs build).
54. `god-type` (LCOM4) — S — sloplint SLP120 — SL `type_body_length` size only.

### G. Size, complexity, duplication metrics

55. `verbosity-score` and `erosion-score` (cyclomatic and cognitive mass share over complexity 10) — S/X — scb-check — SL `cyclomatic_complexity` per function only.
56. `clone-blocks` (exact normalized subtrees, >= 2 statements) and `near-duplicate-functions` (Jaccard >= 0.85, >= 3 statements) and `duplicate-signatures` — X — scb clones, sloplint SLP020, slop-scan clone-cluster/duplicate-function-signatures — none.
57. `file-length` with a separate test-file threshold — R — SPY003, SLP080 — SL `file_length` (one threshold).
58. `nesting-depth` (control flow > 4) and SwiftUI body nesting — S — SLP082, Factory jsx-max-depth — SL `nesting` partial.
59. `long-identifier-words` (> 4 words) — S — SLP060 — SL `identifier_name` (chars).
60. `directory-fanout` and `over-fragmentation` — filesystem — SLP090, slop-scan — none.
61. `statements-per-function` (> 40) — S — Ruff PLR0915 — SL `function_body_length` (lines).

### H. Comments and text tells

62. `narration-comment` — `// Step 1:`, `// First,`, `// Now we`, `// Next,` — R — sloplint SLP004, SCBench narration_comments — none.
63. `deferral-hedging-comment` — `for now`, `in production this would`, `placeholder`, `simplified version`, `should work`, `probably`, `adjust as needed` — R — sloplint SLP004 — SL `todo` covers only TODO/FIXME.
64. `placeholder-marker` — TODO/FIXME/HACK/XXX/temporary — R — slop-scan placeholder-comments — SL `todo`, `expiring_todo`.
65. `restating-comment` / `echo-doc-comment` — comment or `///` summary that repeats the identifiers of the next line or the function name — S + token overlap — sloplint SLP001/SLP002, SCBench echo_docstrings — none.
66. `banner-comment` — `// =====`, `// -----` (keep `// MARK:`) — R — scb section-banner-comment, SLP004 dividers — none.
67. `commented-out-code` — R + trial parse — slop-scan commented-out-code — none.
68. `emoji-in-source` — R — sloplint SLP050 — none.
69. `doc-type-mismatch` — DocC `- Parameter`/`- Returns` that restate or contradict the signature, or name missing parameters — S — slop-scan misleading-phpdoc-types — none.

### I. Leftovers, placeholders, corrupted output

70. `debug-output` — `print`, `debugPrint`, `dump`, `NSLog` outside tests and CLI entry points — R/S — slop-scan debug-output, nkzw no-console — none (people write a custom regex rule).
71. `stub-body` — `fatalError("Not implemented")`, `preconditionFailure("TODO")`, empty function in a concrete type, `return []`/`nil`/`false`-only bodies outside protocol defaults and test doubles, `// ... existing code ...` — S/R — slop-scan return-constant-stub/placeholder-method-bodies, SCBench stub_implementations/scaffold_remnants — SL `no_empty_block` partial.
72. `placeholder-data` — `@example.com`, `555-` phones, nil/all-zero UUIDs, `changeme`, `password123` outside Tests/Previews — R — sloplint SLP230 — none.
73. `corrupted-output` — leftover ``` fences, `<<<<<<<`, `<file ...>` tags, prose paragraphs in `.swift` — R — sloplint SLP220 — none.
74. `cross-language-idiom` — `.length`, `console.log`, `toString()`, `len(`, `.size()`, `println(`, `null`, `this.` — R/S — sloplint SLP250 — none.
75. `suppression-hygiene` — blanket, stacked, or excessive `swiftlint:disable`, `@preconcurrency import`, `nonisolated(unsafe)`, `@unchecked Sendable` without a reason — R — slop-scan suppression trio, nkzw ban-ts-comment — SL `blanket_disable_command`, `superfluous_disable_command` partial.
76. `generic-status-envelope` — `["success": true, "message": ...]`, `struct Result { let success: Bool; let message: String? }` — S — slop-scan generic-status-envelopes — none.

### J. Concurrency and async (adapted from TS promises and Ruff ASYNC)

77. `blocking-call-in-async` — `Thread.sleep`, `sleep()`, `DispatchSemaphore.wait()`, `Data(contentsOf:)`/`String(contentsOf:)` on URLs, `Process.waitUntilExit()`, `readLine()` inside `async` functions or actors — S — Ruff ASYNC2xx — none.
78. `fire-and-forget-task` — `Task { try ... }` handle dropped with throwing body and no catch; `Task { }` nested in `Task { }` — S — nkzw/Cloudflare no-floating-promises, SCBench nested_async_flows — SL `unhandled_throwing_task` partial.
79. `continuation-misuse` — `withChecked(Throwing)Continuation` with 2 `resume` paths or a path with none — S (flow) — nkzw promise/no-multiple-resolved — none.

### K. Tests

80. `test-without-assertion` — `func test...`/`@Test` with no `XCTAssert*`/`XCTFail`/`XCTUnwrap`/`#expect`/`#require`, including mock-heavy tests — S — Factory jest/expect-expect, slop-scan mock-heavy-tests-without-assertions — SL `empty_xctest_method` (empty only).
81. `test-swizzling` — method swizzling in tests instead of a protocol seam — R/S — anti-slop no-module-mocking, Ruff TID251 — none.
82. `duplicate-mock-setup` (3+ test files) — X — slop-scan — none.

## License constraints for copying

- Reimplementing a rule from its description in Swift copies an idea, not code; that needs no license.
  The constraints below apply when the project copies text: rule messages, docs, phrase lists, YAML,
  test fixtures, or code.
- MIT, copy with the notice: dmmulroy/anti-slop (and its vendored eslint-stylistic, OpenJS MIT),
  nkzw-tech/oxlint-config, SprocketLab/slop-code-bench (legacy YAML and LLM-judge rubric),
  ruarfff/anti-slop-python, voku/slop-scan, SwiftLint.
- Apache-2.0, copy with the license, a change notice on modified files, and any NOTICE file (none of
  the clones has one): cloudflare/oxlint-config. Factory-AI/eslint-plugin and gabeorlanski/scb-check
  ship an Apache-2.0 LICENSE file but declare MIT in package metadata. Treat both as Apache-2.0 (the
  stricter reading) for anything copied, such as scb-check rule messages or YAML patterns.
- galthran-wq/sloplint has no LICENSE file; only `Cargo.toml` says MIT. Do not copy its code or its
  phrase lists verbatim (SLP004, SLP230, SLP250); write our own lists, or ask the author to add a
  LICENSE first.
- SprocketLab's legacy `slop_rules.yaml` is MIT but superseded by scb-check (Apache-2.0 file). Copying
  from scb-check carries the Apache terms even where the same rule exists in the MIT legacy file.

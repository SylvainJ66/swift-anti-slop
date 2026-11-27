# swift-anti-slop

A linter that reports the patterns AI-generated Swift code tends to leave behind.

## What anti-slop means

"Slop" is code that compiles and often passes its tests, but carries the habits of a language model rather than the intent of its author. Typical signs in Swift:

- An error caught and only printed, or replaced with `nil` or `0`, so the failure disappears.
- Comments that narrate each step (`// Step 1: load the data`) or repeat the next line (`// load the user` above `loadUser()`).
- `print` calls left in production code.
- Force unwraps, empty `catch` blocks, and `async` functions that never await.
- `DispatchQueue` calls inside `async` code, mixing two concurrency models.
- APIs that SwiftUI has replaced, such as `NavigationView` or `ObservableObject`.
- `@unchecked Sendable` or `nonisolated(unsafe)` with no explanation of why it is safe.

An anti-slop linter finds these patterns automatically, so a reviewer does not have to. Similar tools exist for other languages, for example [anti-slop](https://github.com/dmmulroy/anti-slop) for TypeScript. This project does the same for Swift.

## Method

The project has two parts. Each part catches what the other cannot.

### 1. A SwiftLint preset

`Presets/SwiftLint/anti-slop.yml` handles patterns that are visible in the text of the code. It turns on five built-in SwiftLint rules that are off by default: `force_unwrapping`, `no_empty_block`, `unhandled_throwing_task`, `async_without_await`, and `unused_parameter`. It also adds three rules based on regular expressions:

| Rule | Reports |
|---|---|
| `debug_leftover` | `print`, `debugPrint`, `dump`, and `NSLog` calls |
| `unsafe_concurrency_without_safety` | `@unchecked Sendable` and `nonisolated(unsafe)` without a `// SAFETY:` comment on the same line |
| `superseded_swiftui_api` | `NavigationView`, `ObservableObject`, `.foregroundColor(`, and `.cornerRadius(` |

`debug_leftover` ignores calls inside comments and strings. The other two rules ignore mentions inside comments. `superseded_swiftui_api` assumes iOS 17 or macOS 14 and later.

### 2. The `anti-slop` tool

Some patterns depend on the structure of the code, not only its text. A regular expression cannot tell whether a `catch` block does anything else, or whether a call is inside an `async` function. The `anti-slop` tool parses each file with [SwiftSyntax](https://github.com/swiftlang/swift-syntax) and inspects the syntax tree.

| Rule | Reports |
|---|---|
| `swallowed_error` | A `catch` block whose only statement prints the error (`print`, `debugPrint`, `dump`, `NSLog`) or returns a default value (`nil`, `[]`, `[:]`, `""`, `false`, `0`). Also `try? … ?? <default value>`. |
| `narrative_comment` | A comment that numbers a step (`// 2. prepare things`), or a comment of 8 words or fewer whose words all appear in the identifiers of the next line. |
| `gcd_in_async` | `DispatchQueue….async`, `.sync`, or `.asyncAfter` inside an `async` function, initializer, or accessor, a `Task`, or a SwiftUI `.task` modifier. |

The tool skips doc comments (`///`), `// MARK:` comments, and `// SAFETY:` comments.

### Principles

- **Precision over coverage.** A linter that reports correct code gets disabled. When a rule must choose, it misses a case rather than reports correct code. For example, `// Increment the counter` above `counter += 1` is not reported, because recognizing it would require guessing that "increment" means `+=`.
- **Measured on real code.** The rules were run on the 321 source files of swift-syntax 604.0.0, which people wrote by hand, and a sample of the findings was checked for false positives. That check led to the rule that ignores single-letter words in `narrative_comment`.
- **Each rule starts from a test.** A rule is added only after a test that describes the expected behavior has failed. The rules have 100 % line and region coverage. Every mutant that [Muter](https://github.com/muter-mutation-testing/muter) creates fails at least one test. A mutant is a copy of the code with one small change, such as `==` replaced by `!=`.

## Usage

Requirements: Swift 6 and macOS 13 or later. The preset needs [SwiftLint](https://github.com/realm/SwiftLint).

### Run the SwiftLint preset

Use the preset alongside your own SwiftLint configuration:

```sh
swiftlint lint --config .swiftlint.yml --config path/to/anti-slop.yml
```

Or inherit from the preset in your `.swiftlint.yml`:

```yaml
parent_config: path/to/anti-slop.yml
```

Every preset rule is a warning. `swiftlint --strict` turns warnings into errors.

### Run the `anti-slop` tool

```sh
swift run anti-slop Sources
```

The tool checks each file you pass. For a directory, it checks every `.swift` file inside it and skips hidden files and folders such as `.build`. It prints one line per finding:

```text
Sources/App/Loader.swift:12:7: warning: The catch block only prints the error [swallowed_error]
```

| Exit status | Meaning |
|---|---|
| 0 | No finding |
| 1 | At least one finding |
| 2 | A path could not be read. The error is printed on standard error. |

## License

MIT. See [LICENSE](LICENSE).

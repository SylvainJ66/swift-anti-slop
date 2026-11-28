# swift-anti-slop

A linter for Swift that reports the patterns AI-generated code tends to leave behind.

## What is slop?

Slop is code that compiles, and often passes its tests, but shows the habits of a language model instead of the intent of its author. In Swift, it looks like this:

- An error is caught and only printed, or replaced with `nil` or `0`, so the failure disappears.
- A comment narrates each step (`// Step 1: load the data`) or repeats the next line (`// load the user` above `loadUser()`).
- A `print` call is left in production code.
- A force unwrap, an empty `catch` block, or an `async` function that never awaits.
- A `DispatchQueue` call inside `async` code, which mixes two concurrency models.
- An API that SwiftUI has replaced, such as `NavigationView` or `ObservableObject`.
- `@unchecked Sendable` or `nonisolated(unsafe)` with no explanation of why it is safe.

This linter finds these patterns, so a reviewer does not have to. Similar tools exist for other languages, such as [anti-slop](https://github.com/dmmulroy/anti-slop) for TypeScript.

## What this repository contains

The linter has two parts, because some patterns are visible in the text of the code and others need its structure.

| Part | What it is | What it catches |
|---|---|---|
| SwiftLint preset | A configuration file for [SwiftLint](https://github.com/realm/SwiftLint): `Presets/SwiftLint/anti-slop.yml` | Patterns visible in the text, such as a `print` call or a force unwrap |
| `anti-slop` tool | A command-line tool that parses each file with [SwiftSyntax](https://github.com/swiftlang/swift-syntax) | Patterns that need the structure, such as a `catch` block whose only statement prints the error |

Both parts only read your code. They do not run it or its tests.

## Usage

Requirements: Swift 6 and macOS 13 or later. The preset also needs SwiftLint.

### SwiftLint preset

Add the preset next to your own SwiftLint configuration:

```sh
swiftlint lint --config .swiftlint.yml --config path/to/anti-slop.yml
```

Or inherit from it in your `.swiftlint.yml`:

```yaml
parent_config: path/to/anti-slop.yml
```

Every preset rule is a warning. To make them errors, run `swiftlint --strict`.

### `anti-slop` tool

From this repository, run the tool on a file or a directory:

```sh
swift run anti-slop path/to/Sources
```

For a directory, the tool checks every `.swift` file inside it. It skips hidden files and folders, such as `.build`. It prints one line per finding:

```text
Sources/App/Loader.swift:12:7: warning: The catch block only prints the error [swallowed_error]
```

| Exit status | Meaning |
|---|---|
| 0 | No finding |
| 1 | At least one finding |
| 2 | A path could not be read. The error is printed on standard error. |

## Rules

### SwiftLint preset

The preset turns on five SwiftLint rules that are off by default: `force_unwrapping`, `no_empty_block`, `unhandled_throwing_task`, `async_without_await`, and `unused_parameter`. It adds three rules of its own:

| Rule | Reports |
|---|---|
| `debug_leftover` | `print`, `debugPrint`, `dump`, and `NSLog` calls. Calls inside comments and strings are ignored. |
| `unsafe_concurrency_without_safety` | `@unchecked Sendable` and `nonisolated(unsafe)` without a `// SAFETY:` comment on the same line |
| `superseded_swiftui_api` | `NavigationView`, `ObservableObject`, `.foregroundColor(`, and `.cornerRadius(`. This rule assumes iOS 17 or macOS 14 and later. On an older target, add `disabled_rules: [superseded_swiftui_api]`. |

### `anti-slop` tool

| Rule | Reports |
|---|---|
| `swallowed_error` | A `catch` block whose only statement prints the error (`print`, `debugPrint`, `dump`, `NSLog`) or returns a default value (`nil`, `[]`, `[:]`, `""`, `false`, `0`). Also `try? … ?? <default value>`. |
| `narrative_comment` | A comment that numbers a step, such as `// 2. prepare things`. Also a comment of 8 words or fewer whose words all appear in the names on the next line. Doc comments (`///`), `// MARK:`, and `// SAFETY:` comments are ignored. |
| `gcd_in_async` | `DispatchQueue….async`, `.sync`, or `.asyncAfter` inside an `async` function, initializer, or accessor, a `Task`, or a SwiftUI `.task` modifier |

## Limits

A linter that reports correct code gets turned off. When a rule has to choose, it misses a case instead of reporting correct code.

- `narrative_comment` does not report `// Increment the counter` above `counter += 1`. Catching it would require guessing that "increment" means `+=`.
- `gcd_in_async` does not treat async closures, such as `{ () async in }`, or `withTaskGroup` bodies as async code.
- `swallowed_error` does not report a `catch` block that only calls `Logger` or `os_log`.

The rules were run on the 321 source files of swift-syntax 604.0.0, which people wrote by hand. A sample of the findings was checked for false positives.

## How the linter itself is tested

This section is about the development of the linter, not about what it checks in your code.

- Each rule starts from a test that fails before the rule exists.
- The tests cover 100 % of the lines and regions of the rules in `Sources/AntiSlopCore`.
- The tests also pass a mutation test with [Muter](https://github.com/muter-mutation-testing/muter), with a score of 100 %. Muter makes small changes to the rules, such as replacing `==` with `!=`, and runs the tests after each change. A score of 100 % means the tests failed after every change, so they would catch that kind of bug.

## License

MIT. See [LICENSE](LICENSE).

# Swift/SwiftUI AI-code smells: evidence notes

Goal: a catalogue of patterns typical of AI-generated Swift and SwiftUI, with sources, how many
independent sources report each one, and whether a syntax tree (swift-syntax) is enough to detect it.
Research date: 2026-11-27. Raw pages are in `pages/`, text conversions in `txt/`, HN snippets in `notes_hn.txt`.

## How to read the tags

- **Evidence**: A = 4+ independent sources, at least one Swift-specific expert who names LLMs as the cause.
  B = 2-3 sources, or many sources that are generic (not Swift). C = 1 source or anecdote. X = no source found.
- **Detect**: `syntax` = a swift-syntax visitor on one file is enough. `syntax+module` = syntax, but needs
  an index across all files of the module. `syntax+config` = syntax, but the verdict depends on the
  deployment target or build settings (default isolation, Swift language mode). `types` = needs type
  checking or SourceKit / IndexStore.

An important caveat runs through most of the evidence: the experts say these patterns are
"AI-amplified, not AI-exclusive" (kenrinzero taxonomy). Old Swift code written by humans shows the same
deprecated APIs. The linter flags code that a modern Swift codebase should not contain. It does not prove
who wrote it.

## Key primary sources (most cited below)

| Key | Source | Why it weighs |
|---|---|---|
| HWS | Paul Hudson, "What to fix in AI-generated Swift code", Dec 2025. https://www.hackingwithswift.com/articles/281/what-to-fix-in-ai-generated-swift-code | Swift expert, list written explicitly about Claude/Codex/Gemini output |
| SwiftAgents | Hudson, AGENTS.md derived from HWS. https://github.com/twostraws/SwiftAgents | Rule list "to avoid common problems in AI-generated Swift code" |
| HudsonUI | Hudson, SwiftUI Pro agent skill. https://github.com/twostraws/SwiftUI-Agent-Skill (local copy: ~/.claude/skills/swiftui-pro) | README: "rules … directly target common SwiftUI mistakes made by LLMs" |
| HudsonConc | Hudson, Swift Concurrency Pro skill. https://github.com/twostraws/Swift-Concurrency-Agent-Skill (`references/bug-patterns.md`, `hotspots.md`, `bridging.md`) | "Real concurrency failure modes that LLMs produce frequently" |
| CwL | Matt Gallagher, "LLMs twelve months later", Cocoa with Love. https://cocoawithlove.com/blog/llms-twelve-months-later.html | Hands-on test of several models on one SwiftUI app |
| AvdL | Antoine van der Lee, "Agent Skills explained", Jan 2026. https://www.avanderlee.com/?p=203327 | Swift concurrency expert, reports removing AI-added @MainActor |
| LocalSk | "Cursor Rules for Swift and SwiftUI". https://localskills.sh/blog/ai-rules-for-swift-ios | Lists the "2021-era Swift" defaults |
| Olivia | "CLAUDE.md for Swift and iOS: 13 rules". https://dev.to/olivia_craft/claudemd-for-swift-and-ios-13-rules-that-stop-ai-from-writing-unsafe-non-idiomatic-apple-code-4nld | Rule list against AI Swift habits |
| AiSkill | "Is SwiftUI Ready for AI-Built Apps?". https://aiskill.market/blog/is-swiftui-ready-for-ai-built-apps | State-management mistakes of AI SwiftUI |
| Cocoacasts | https://cocoacasts.com/the-technical-debt-ai-migration-tools-leave-behind and https://cocoacasts.com/why-ai-migrated-code-compiles-but-breaks-in-production | AI Objective-C → Swift migrations |
| SwiftForum | https://forums.swift.org/t/using-large-language-models-llms-for-swift-programming/81236 | Users: old APIs, "avoid dispatch", invented syntax |
| Indragie | https://www.indragie.com/blog/i-shipped-a-macos-app-built-entirely-by-claude-code | 20k-line Claude Code app; Claude good up to Swift 5.5, confused by concurrency, picks legacy APIs |
| SimonW | https://simonwillison.net/b/8821 | "Claude … gets confused by the newer Swift Concurrency mechanisms" |
| HN | https://news.ycombinator.com/item?id=46371012 | "deprecated SwiftUI modifiers, wrong concurrency patterns (actors, Sendable violations…)" |
| Codex | OpenAI, "iOS SwiftUI view refactor" use case. https://developers.openai.com/codex/use-cases/ios-swiftui-view-refactor | Vendor names giant `body` and computed `some View` fragments as the problem to fix |
| SCB | SlopCodeBench, arXiv 2603.24755. https://arxiv.org/html/2603.24755 | Formal slop metrics (verbosity, erosion), 137 AST-grep rules; Python only |
| Paul25 | Paul, Zhu, Bayley, "Investigating the smells of LLM generated code", arXiv 2510.03029 | Java: +63% smells vs reference; Magic Number, Documentation, empty catch, Unnecessary Abstraction |
| Abbassi | Abbassi et al., "A taxonomy of inefficiencies in LLM-generated Python code", arXiv 2503.06327 | Redundant steps, duplication, unnecessary conditionals most prevalent |
| Sonar | Sonar, "Coding personalities of leading LLMs", https://www.sonarsource.com/blog/llm-coding-personality-traits/ | Claude 3.7 Sonnet comment density 16.4% vs GPT-4o 4.4%; Sonnet 4 writes 3x the LOC of a small model |
| CodeRabbit | https://www.coderabbit.ai/blog/state-of-ai-vs-human-code-generation-report | 470 PRs: AI PRs 1.7x more issues; biggest gap in readability/quality |
| Taxonomy | AI code audit taxonomy (Python). https://kenrinzero.github.io/ai-code-audit-taxonomy/ | Each entry requires evidence of an AI-vs-human differential, with GitHub issues |

## A. Deprecated or legacy APIs (training-data lag)

The most reported family by far. Every Swift-specific source names it. Root cause stated by HWS, LocalSk,
CwL, SwiftForum, betterstack ("API drift"): most public Swift code predates iOS 17 / Swift 6.

Detection for the whole family: `syntax+config`. Name or signature matching on the syntax tree is enough.
The deployment target decides whether it is a finding (`NavigationView` is fine when iOS 15 is supported).
The compiler already warns for hard deprecations; the linter adds value for soft deprecations the compiler
does not flag (`ObservableObject`, `DispatchQueue`, `String(format:)`, `DateFormatter`, `GeometryReader`).

### A1. `ObservableObject` / `@Published` / `@StateObject` / `@ObservedObject` / `@EnvironmentObject`
```swift
final class ProfileViewModel: ObservableObject {
    @Published var name = ""
}
struct ProfileView: View { @StateObject private var vm = ProfileViewModel() }
```
- Why AI: HWS ("Replace ObservableObject with the @Observable macro"); SwiftAgents; HudsonUI data.md;
  CwL ("all the solutions generated make use of ObservableObject", which broke the build under the new
  `MEMBER_IMPORT_VISIBILITY` setting; even the winner, Claude, used it); Steinberger comment on
  https://mjtsai.com/blog/2025/12/31/apple-llm-generating-swiftui/ ("it's expected that the model will use
  older API like ObservableObject"); LocalSk ("One ObservableObject view model invites ten more");
  AiSkill; Olivia's own sample code still uses it.
- Frequency: A (7+ sources).
- Detect: `syntax+config` (inheritance clause names `ObservableObject`, attribute names). Exception: Combine
  publisher actually used (`$prop.sink`), which is syntax-visible too.

### A2. SwiftUI deprecated modifiers
```swift
NavigationView { List { … } }
Text("Hi").foregroundColor(.red).cornerRadius(8)
.onChange(of: query) { newValue in search(newValue) }   // 1-parameter closure
.tabItem { Label("Home", systemImage: "house") }
```
- Why AI: HWS lists `foregroundColor`, `cornerRadius`, 1-param `onChange`, `tabItem`, `NavigationView`;
  SwiftAgents adds `showsIndicators: false`, `ScrollViewReader`, `UIScreen.main.bounds`; LocalSk
  (`NavigationView`, `.foregroundColor`, `onAppear + Task` instead of `.task`); AiSkill ("hybrid navigation
  code" mixing `NavigationView` with path binding); nativefirst.pages.dev shows the `onChange(of:perform:)`
  warning on AI output; HN 46371012 ("deprecated SwiftUI modifiers"); HN 43011214 (deprecated watchOS API).
- Frequency: A.
- Detect: `syntax+config`. `onChange` arity = count closure parameters in the trailing closure, syntax-only.

### A3. Legacy Foundation and formatting
```swift
Text(String(format: "%.2f", value))
let f = DateFormatter(); f.dateStyle = .medium
let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
s.replacingOccurrences(of: "a", with: "b")
```
- Why AI: HWS (`String(format:)`, documents directory, `UIGraphicsImageRenderer` → `ImageRenderer`);
  SwiftAgents (`DateFormatter`/`NumberFormatter`, `replacingOccurrences`, `appending(path:)`,
  `localizedStandardContains`); HudsonUI.
- Frequency: B (one author across three documents, echoed by aggregators).
- Detect: `syntax+config`.

### A4. `Task.sleep(nanoseconds:)`
```swift
try await Task.sleep(nanoseconds: 1_000_000_000)
```
- Why AI: HWS ("back from the dead"); SwiftAgents; HudsonConc / HudsonUI swift.md.
- Frequency: B (one author, repeated; aggregator echoes).
- Detect: `syntax` (argument label).

### A5. XCTest instead of Swift Testing in new tests
```swift
import XCTest
final class CartTests: XCTestCase { func testTotal() { XCTAssertEqual(cart.total, 3) } }
```
- Why AI: LocalSk ("the model writes XCTAssertEqual unless told otherwise"); Olivia
  (`XCTestExpectation`/`wait(for:)` "is how you tested completion handlers in 2019"); Steinberger comment
  ("it will def [default] to XCTest").
- Frequency: B.
- Detect: `syntax+config` (only meaningful in a package that already uses Swift Testing or targets Swift 6).

## B. Concurrency: GCD habits and Swift 6 escape hatches

Experts agree concurrency is where Claude and others are weakest (SimonW, Indragie, HN 46371012,
CwL, devto "races your agent silenced" https://dev.to/jbrackin/coding-agents-are-good-at-writing-swift-theyre-bad-at-finishing-it-md3).

### B1. `DispatchQueue.main.async` / `asyncAfter` / `DispatchQueue.global` in async-era code
```swift
func load() async {
    let items = try? await api.fetch()
    DispatchQueue.main.async { self.items = items ?? [] }
}
```
- Why AI: HWS ("If the LLM hits a concurrency problem, you can expect to see DispatchQueue.main.async used
  an unreasonable number of times"); SwiftAgents ("Never use old-style GCD"); HudsonUI swift.md;
  HudsonConc hotspots.md + interop.md; Olivia ("AI defaults to DispatchQueue.main.async — which works, but
  skips the actor isolation guarantee"; no `global().async { main.async {} }` pyramids); LocalSk; CwL
  (Claude used `DispatchQueue.main.asyncAfter` + `Timer.scheduledTimer`); Cocoacasts (AI migration keeps
  `dispatch_async` → `DispatchQueue.async` mechanically); SwiftForum user preamble "avoid using dispatch".
- Frequency: A (8+ sources). Strongest concurrency signal.
- Detect: `syntax`. Strongest form = GCD call inside an `async` function or inside a `@MainActor` type,
  both visible lexically. Low-level library code is a legitimate exception (HudsonConc hotspots.md).

### B2. `@unchecked Sendable` to silence a diagnostic
```swift
final class Cache: @unchecked Sendable {
    var store: [String: Data] = [:]   // no lock, no Mutex
}
```
- Why AI: HudsonConc bug-patterns.md ("A class is marked @unchecked Sendable to suppress compiler errors,
  but its mutable var properties have no synchronization"), bridging.md ("to silence a compiler error
  without understanding why … previously a Fix-It suggestion in Xcode, so it's not uncommon"),
  hotspots.md ("If it was added just to silence a compiler error, the real fix is usually an actor or value
  type"); LocalSk (old concurrency "will compile with @unchecked Sendable escape hatches that defeat the
  point"); tessl swift-ios-skills diagnostics; HN 46371012 ("Sendable violations").
- Frequency: B+ (one top expert explicitly ties it to LLMs, plus 3 secondary sources; no measured study,
  no GitHub PR evidence found via `gh search`).
- Detect: finding the attribute is `syntax`. A good heuristic that stays syntax-only: `@unchecked Sendable`
  on a class with stored `var` and no stored `Mutex` / `NSLock` / `OSAllocatedUnfairLock` / `DispatchQueue`
  property. Proving the lock guards every access needs `types` (or more).

### B3. `nonisolated(unsafe)` and `@preconcurrency` as silencers
```swift
nonisolated(unsafe) var sharedFormatter = DateFormatter()
@preconcurrency import SomeSDK
```
- Why AI: HudsonConc diagnostics.md ("only for genuinely immutable state … misuse will hide real races");
  HudsonConc actors.md (`@preconcurrency` "fallback only"); a dev reports it used where code was already on
  main (search result quoting mjtsai 2024-09-20); tessl diagnostics lists it as a fix option (agent skills
  themselves steer toward it).
- Frequency: C/B (expert guidance aimed at agents; no direct "AI wrote this" incident found).
- Detect: `syntax` to find; `nonisolated(unsafe) var` (mutable) is a stronger syntax-only signal than
  `nonisolated(unsafe) let`.

### B4. Redundant `@MainActor` / `MainActor.run`
```swift
@MainActor final class SettingsModel { … }
extension SettingsModel { @MainActor func save() { … } }   // already isolated
Task { await MainActor.run { self.done = true } }           // inside @MainActor code
```
- Why AI: HWS ("main actor isolation is on by default so you don't need to mark things with @MainActor");
  AvdL ("I've already removed many unnecessary @MainActor attributes in my project because the default
  actor is already the main actor"); HudsonConc actors.md ("don't redundantly annotate": subclass,
  conforming type, extension inherit it), hotspots.md (`MainActor.run` "Often unnecessary … a no-op");
  HudsonUI swift.md; CwL (Claude put the audio engine on MainActor where it should be nonisolated).
- Frequency: A- (4 sources, two of them top Swift experts naming AI).
- Detect: lexical nesting (attribute on member of a `@MainActor` type or extension in the same file,
  `MainActor.run` inside a `@MainActor` scope) is `syntax`. The default-isolation case is `syntax+config`
  (read `defaultIsolation(MainActor.self)` / `.defaultIsolation` in Package.swift, or
  `SWIFT_DEFAULT_ACTOR_ISOLATION` in the Xcode project). Inheritance through superclass or protocol
  conformance declared in another file needs `syntax+module`; through SDK protocols (`View`) needs `types`.

### B5. `Task {}` fire-and-forget: in loops, in `onAppear`, swallowing errors
```swift
for id in ids { Task { await download(id) } }
.onAppear { Task { await vm.load() } }
Task { try await riskyWork() }          // error silently lost
```
- Why AI: HudsonConc bug-patterns.md ("Unstructured tasks in a loop", "Swallowed errors in Task
  closures"); LocalSk ("unstructured Task {} blocks scattered through view lifecycle callbacks",
  "onAppear + Task instead of .task"); AiSkill (".task … AI frequently generates task code that doesn't
  handle cancellation").
- Frequency: B.
- Detect: `syntax` (Task initializer call inside `for`, inside `.onAppear` closure, closure body has `try`
  not wrapped in `do/catch`, result discarded).

### B6. `Task.detached`, semaphores, `DispatchQueue(label:)` locks in async code
```swift
Task.detached { await self.refresh() }
let semaphore = DispatchSemaphore(value: 0)
```
- Why AI: HudsonConc hotspots.md (`Task.detached` "often a bad idea"); HudsonUI swift.md; Olivia ("Whenever
  AI writes private let queue = DispatchQueue(label:) … replace it with an actor"); AvdLee skill rule "Never
  use semaphores or ad hoc locking in async contexts" (tessl listing).
- Frequency: B.
- Detect: `syntax`.

### B7. Catch-all that treats `CancellationError` as a failure
```swift
do { try await load() } catch { errorMessage = error.localizedDescription }  // fires on cancel
```
- Why AI: HudsonConc bug-patterns.md.
- Frequency: C.
- Detect: `syntax` heuristic (bare `catch` in an async context that sets UI error state, no
  `catch is CancellationError`). Knowing the callee can throw `CancellationError` needs `types`.

## C. Error handling

### C1. Swallowed errors: `try?` discarding, empty `catch`, `catch { print(error) }`
```swift
let items = (try? JSONDecoder().decode([Item].self, from: data)) ?? []
do { try save() } catch { print("Failed to save: \(error.localizedDescription)") }
do { try save() } catch { }
```
- Why AI (Swift): HudsonUI swift.md ("Flag instances where errors triggered by a user action are
  swallowed silently, e.g. using print(error.localizedDescription) rather than showing an alert");
  HudsonConc (Task closures); Cocoacasts migration articles show AI output with exactly
  `(try? JSONDecoder().decode(...)) ?? []` and `catch { print("Failed to save: …") }`.
- Why AI (cross-language, measured): Paul25 (Java: "a catch block may be missing handling logic", Empty Catch
  Block counted); Velasco et al. arXiv 2412.18989 (broad-exception-caught among the smells LLMs are most prone
  to); Taxonomy swallowed-exceptions (Python, GitHub incidents, "sticky local pattern": once one is
  generated, the next function copies it); dev.to radpdx "Fake error handling … The most common one".
- Frequency: A for the cross-language pattern, B for Swift-specific confirmation.
- Detect: `syntax`. Empty catch, catch whose only statement is `print`, `try?` as an expression statement
  (result discarded), `try? … ?? []` default. `try?` on a call that cannot meaningfully fail is a false
  positive only `types` can rule out; accept it.

### C2. Force unwraps and `try!`
```swift
let url = URL(string: endpoint)!
let user = try! JSONDecoder().decode(User.self, from: data)
```
- Why AI: SwiftAgents ("Avoid force unwraps and force try unless it is unrecoverable"); HudsonUI swift.md;
  Olivia rule 2 ("top crash signature … AI"); nativefirst ("Optional values force-unwrapped in edge
  cases"); Kodeco "Reviewing AI-generated code for iOS" lesson fixes "an unsafe force unwrap"
  (https://www.kodeco.com/ios/paths/validating-ai-code/53703811-reviewing-ai-generated-code-for-ios/01-human-in-the-loop-code-review/03);
  HudsonConc hotspots ("Force unwraps after await inside actors").
- Frequency: A- (many lists include it), but weakly AI-specific: SwiftLint's `force_unwrapping` already
  targets humans. Note the tension: other sources say AI over-corrects into silent `?? default` instead.
- Detect: `syntax`. `URL(string: "literal")!` is a common accepted exception (syntax-visible).

## D. SwiftUI structure and layout

### D1. Giant `body` and views split into computed `some View` properties
```swift
var body: some View { VStack { header; content; footer } }
private var header: some View { … 60 lines … }
private var content: some View { … 120 lines … }
```
- Why AI: HWS ("If it breaks up views by placing things into computed properties, tell it to split them out
  into separate SwiftUI views … important for performance when using @Observable"); SwiftAgents; HudsonUI
  views.md ("Flag body properties that are excessively long"); Codex use case ("Giant SwiftUI files where
  body mixes layout, branching, async work, and inline actions", "Do not replace one giant body with a pile
  of large computed some View properties"); CwL (Claude: 445 lines in one file); SCB "structural erosion"
  (complexity concentrates in already-complex functions, 77-80% of trajectories) as the general mechanism.
- Frequency: A- (two vendors/experts name it for agents; erosion measured generally).
- Detect: `syntax` (line count / node count of `body`; count of `var x: some View` and `func x() -> some View`
  members per type; side effects such as `Task {}` or network calls inside `body`).

### D2. Many types in one file
```swift
// ContentView.swift holds ContentView, ItemRow, ItemViewModel, Item, APIClient
```
- Why AI: HWS ("placing lots of types in a single file … guarantee longer build times"); SwiftAgents; CwL
  (445 lines single file).
- Frequency: B.
- Detect: `syntax`.

### D3. `GeometryReader` overuse, fixed frame and font sizes, hard-coded padding
```swift
GeometryReader { geo in Image("x").frame(width: geo.size.width * 0.8, height: 200) }
Text("Title").font(.system(size: 28)).fontWeight(.bold)
.padding(17)
```
- Why AI: HWS ("boy oh boy do LLMs love GeometryReader, often combined with … fixed frame sizes";
  "Some LLMs (particularly Claude) love to force specific font sizes"; "All three popular LLMs seem to enjoy
  over-using the fontWeight() modifier"); SwiftAgents ("Avoid specifying hard-coded values for padding and
  stack spacing"); HudsonUI; AiSkill ("AI misuses GeometryReader"); Paul25 (Magic Number is the worst
  implementation smell for every LLM, Java); CwL ("the UI is gigantic").
- Frequency: A- for GeometryReader / font sizes (Hudson + AiSkill + numeric-literal studies).
- Detect: `syntax`.

### D4. `onTapGesture` instead of `Button`; image-only buttons; `Label` where inline API fits
```swift
Image(systemName: "plus").onTapGesture { add() }
Button { add() } label: { Image(systemName: "plus") }
```
- Why AI: HWS (VoiceOver, visionOS eye tracking); SwiftAgents; HudsonUI README ("They sometimes make buttons
  invisible to VoiceOver"); daily.dev and letsdatascience summaries echo it.
- Frequency: B+ (one expert, strongly stated, echoed).
- Detect: `syntax` (exception: closure uses tap count / location, visible in the call's arguments).

### D5. Property-wrapper misuse: `@ObservedObject` owning its object; everything `@Published`; non-private `@State`
```swift
@ObservedObject var vm = ListViewModel()     // should be @StateObject / @State
@State var isOn = false                      // not private
```
- Why AI: AiSkill ("AI frequently uses @ObservedObject for both cases"; "Over-using @Published"; "State
  management is the most common source of bugs in AI-generated code"); HudsonUI data.md (`@State` private).
- Frequency: B (AiSkill is the only one framing it as AI-specific; HudsonUI rule).
- Detect: `syntax` (`@ObservedObject` with an initializer expression is a reliable syntax-only check).

### D6. `AnyView` type erasure
```swift
func makeRow(_ item: Item) -> AnyView { item.isNew ? AnyView(NewRow()) : AnyView(OldRow()) }
```
- Why AI: SwiftAgents ("Avoid AnyView unless it is absolutely required"). Other sources (dev.to 0xwdg,
  beagle swiftui-code-review) are general performance advice, not about AI.
- Frequency: C. Asked to confirm: only weakly confirmed.
- Detect: `syntax`.

### D7. `ForEach(Array(x.enumerated()), …)` and other needless conversions
```swift
ForEach(Array(items.enumerated()), id: \.element.id) { i, item in … }
```
- Why AI: HWS; SwiftAgents. SCB's verbosity rules target the same family in Python ("rebuilds the array
  rather than using filter", "assigns intermediate names used once").
- Frequency: B.
- Detect: `syntax` (needs `config` for the iOS version where `enumerated()` conforms to
  `RandomAccessCollection`).

## E. Comments and placeholder code

### E1. Narrating comments that paraphrase the code
```swift
// Check if the user is logged in
if user.isLoggedIn {
    // Load the profile
    loadProfile()
}
```
- Why AI: Sonar (Claude 3.7 Sonnet comment density 16.4%, the highest of the models tested; GPT-4o 4.4%);
  Jack Kendall, "Dealing with awful AI comments" (https://jkendall327.github.io/jkendall327/articles/dealing-with-ai-comments.html:
  Claude 3.7 and Gemini 2.5 Pro over-comment "no matter how fiercely you tell them not to");
  Taxonomy narrating-comments (GitHub issues where CLAUDE.md "no WHAT comments" was violated; "Step 1:"
  enumeration "particularly AI-typical"); HN discussions summarized at
  https://www.developersdigest.tech/blog/ai-code-human-maintainability-hn-debate; Paul25 counts
  "Documentation" among the worst smells (but that measures missing docs, the opposite direction).
  Swift-specific: none found. CwL notes Claude's SwiftUI was "all … commented and neatly divided into
  sections".
- Frequency: A for the cross-language pattern, C for Swift-specific.
- Detect: `syntax` (comments are trivia in swift-syntax). Paraphrase heuristic: comment words overlap the
  identifiers of the next statement; `// Step N:` prefix; comment directly above a one-line statement.

### E2. `// MARK:` section noise
```swift
// MARK: - Properties
private let id: UUID
// MARK: - Initialization
init(id: UUID) { self.id = id }
```
- Why AI: no source found that names `// MARK:` as an AI tell (dedicated search returned only style guides
  that recommend MARK sections for humans). CwL's "neatly divided into sections" is the closest hint.
- Frequency: X. Refuted as an evidenced pattern. A rule could still flag MARK headers over tiny types
  (MARK count vs member count), but that is a style choice, not documented AI slop.
- Detect: `syntax`.

### E3. Placeholder stubs that look complete
```swift
func renderAudio() {
    // Implement audio rendering here
}
case .pink: break // TODO: implement pink noise
```
- Why AI: CwL ("scheduleRaindrops, renderAudio functions were just a placeholder comment … the critical
  functions of the app", empty `case` branches, `onAppear` containing only a comment); dev.to radpdx
  "Placeholder stubs that look complete"; Paul25 "Incompleteness" (TODO/FIXME, missing else, empty catch).
- Frequency: B.
- Detect: `syntax` (function or closure body with zero statements and only a comment; `TODO`/`implement`
  in comment inside an otherwise empty body; `fatalError("Not implemented")`).

### E4. `print` debugging / `print` as logging
```swift
print("Loaded \(items.count) items")
print("Error: \(error)")
```
- Why AI: HudsonUI swift.md (print instead of user-visible error); Cocoacasts samples; Taxonomy
  print-instead-of-logging (Python, AI-amplified with evidence); SCB's own task fixtures treat
  `console.log`/`printf` as rule targets. No Swift source frames left-in `print` alone as an AI tell.
- Frequency: B (cross-language), C (Swift).
- Detect: `syntax` (exclude CLI targets, `#if DEBUG`, tests).

## F. Structure, abstraction, naming

### F1. Duplication and verbosity (general)
- Why AI: SCB (agent code 2.2-2.3x more verbose than human repos; structural duplication grows 96% over
  iterations); Abbassi (redundant steps, duplication, unnecessary conditionals most prevalent); Sonar
  (Sonnet 4 writes 3x the LOC of OpenCoder-8B for the same tasks); CodeRabbit (AI PRs 1.7x issues,
  readability gap largest); r/swift thread (code "gradually becoming more spaghetti").
- Frequency: A (measured, but in Python/Java, not Swift).
- Detect: `syntax+module` (token-level clone detection; per-function cyclomatic complexity concentration,
  the SCB erosion formula CC × sqrt(SLOC)).

### F2. Defensive checks the code cannot need
```swift
guard !items.isEmpty else { return [] }
for item in items { … }                       // loop already handles empty
let name = user.name ?? ""                    // name is non-optional
```
- Why AI: SCB ("guards each iteration with empty-list checks"); Abbassi ("unnecessary conditionals");
  Taxonomy unreachable-defensive-guard and defensive-programming (Python, "defensive guards in clusters");
  CwL (Gallagher himself fixed a bug with a guard instead of the root cause, a reminder that guards hide
  bugs).
- Swift note: the compiler already rejects `guard let x = nonOptional` and warns on `??` with a
  non-optional left side, so the asked-about "guard on non-optional" form mostly cannot survive a build.
  What survives is the empty-collection pre-check and `isEmpty`/`count > 0` guards before loops, `map`,
  `filter`.
- Frequency: B (cross-language), X (Swift-specific).
- Detect: empty-check-before-loop over the same identifier is `syntax`. Anything about optionality needs
  `types` (and is the compiler's job).

### F3. Protocol with a single conformer, `Manager`/`Helper`/`Service` names, base-class hierarchies
```swift
protocol ImageLoaderProtocol { func load(_ url: URL) async throws -> UIImage }
final class ImageLoader: ImageLoaderProtocol { … }      // only conformer, no test double
final class NetworkManager { static let shared = NetworkManager() }
```
- Why AI: weak. Paul25 counts "Unnecessary Abstraction" / "Unutilized Abstraction" design smells (+21%
  design smells on average, Java); SCB anti-slop prompt warns against "unnecessary abstractions";
  Watanabe et al. arXiv 2602.17091 (functions in agent PRs that reviewers delete, AUC 87%); a
  "code-slop" agent skill (skillselion) flags `*Manager/*Helper/*Util/*Wrapper`; nativefirst says AI may
  "create singletons for state management". Olivia claims the opposite habit for Swift: "AI loves class
  hierarchies — BaseViewController, BaseViewModel". No Swift-specific source on single-conformer protocols.
- Frequency: C. Refuted as Swift-specific; plausible only as a general smell.
- Detect: single conformer = `syntax+module` (count conformance clauses and extensions across the module;
  public protocols in a library are a legitimate exception). Suffix names, `static let shared` = `syntax`.

### F4. Redundant `self.`
- Why AI: no source found. Swift style guides and SwiftLint (`explicit_self` is opt-in) treat it as style.
- Frequency: X. Refuted.
- Detect: `syntax` for the obvious cases, but `self.` is required in some closures and initializers, which
  needs scope analysis to judge; not worth a rule on this evidence.

## G. Hallucinated APIs and invented code

```swift
let engine = NoiseGenerator(type: .pink)        // initializer that does not exist (CwL)
WaveformChartView(impactAmplitude: 1, delayDuration: 0.2)   // parameters that do not exist (CwL)
```
- Why AI: HWS ("how often LLMs hallucinate delightful-looking but nonexistent APIs"); CwL (calls to
  nonexistent project initializers and parameters); SwiftForum ("it literally started inventing new
  syntax"); Chris Eidhof (Claude Code "hallucinated some new code" while moving code, and built an `HStack`
  instead of the `inspector` API, https://chris.eidhof.nl/post/agentic-coding); mjtsai roundup ("master
  fabricators of incorrect information and made-up APIs"); HN 45791024, 46371012; ameyalambat.com (fewer
  hallucinated APIs once Apple docs are in context); UICoder paper via mjtsai (12-25% of generated SwiftUI
  does not compile).
- Frequency: A.
- Detect: `types`. The compiler already rejects it. Out of scope for a linter, except the subtle variant
  "re-implements an SDK feature by hand" (Eidhof's HStack vs `inspector`), which needs semantic knowledge.

## H. Other patterns found while searching (not in the brief)

| Pattern | Example | Sources | Freq | Detect |
|---|---|---|---|---|
| Missing `[weak self]` in long-lived escaping closures | `NotificationCenter…addObserver { self.reload() }` | Olivia ("AI writes them constantly"); AiSkill (Combine `sink` retain cycles) | B | `types` (escaping-ness, reference type) |
| Actor reentrancy: check-then-act across `await` | `if cache[k] == nil { cache[k] = await fetch(k) }` in an actor | HudsonConc actors.md: "the most common concurrency bug LLMs produce" | C (one expert, strong claim) | `syntax` heuristic (read of stored prop, `await`, write of same prop in one actor method) |
| Continuation resumed zero or two times | `withCheckedContinuation { c in api.load { c.resume(returning: $0) } }` with an error path that never resumes | HudsonConc bug-patterns.md | C | `syntax` heuristic (paths through closure) |
| `contains` instead of `localizedStandardContains` for user search | `items.filter { $0.name.contains(query) }` | SwiftAgents | C | `syntax` |
| `Circle()` / `BorderedProminentButtonStyle()` instead of static member lookup | `.buttonStyle(BorderedProminentButtonStyle())` | SwiftAgents | C | `syntax` |
| Mixing UIKit/AppKit or Objective-C APIs where SwiftUI or a Swift API exists | `UIColor.systemRed` in SwiftUI | Indragie ("will often try to use legacy Objective-C APIs"); SwiftAgents ("Avoid UIKit colors"); hada.io summary | B | `syntax+config` |
| `[String: Any]` / `JSONSerialization` instead of `Codable` (migrated code) | `try? JSONSerialization.jsonObject(with: d) as? [String: Any]` | Cocoacasts ("80% of collection types are [Any] or [String: Any]") | C | `syntax` |
| `@objc optional` protocol requirements (migrated code) | `@objc protocol Delegate { @objc optional func didRefresh() }` | Cocoacasts | C | `syntax` |
| Disabling warnings / `SWIFT_TREAT_WARNINGS_AS_ERRORS=NO` | build settings | Olivia | C | config file scan |

## Ranking by evidence strength (for the linter backlog)

1. A1-A2 Legacy observation and deprecated SwiftUI modifiers — A — `syntax+config`
2. B1 GCD (`DispatchQueue.main.async` etc.) in async-era code — A — `syntax`
3. G Hallucinated APIs — A — `types` (compiler's job, skip)
4. F1 Duplication / verbosity / erosion — A (non-Swift studies) — `syntax+module`
5. C1 Swallowed errors (`try?` discard, empty catch, `catch { print }`) — A cross-language, B Swift — `syntax`
6. E1 Narrating comments — A cross-language, C Swift — `syntax` (trivia)
7. B4 Redundant `@MainActor` / `MainActor.run` — A- — `syntax` lexical, `syntax+config` default isolation, `types` for inherited isolation
8. D1 Giant `body` / computed `some View` fragments — A- — `syntax`
9. D3 GeometryReader, fixed font sizes, magic layout numbers — A- — `syntax`
10. C2 Force unwrap / `try!` — A- but weakly AI-specific — `syntax`
11. B2 `@unchecked Sendable` as silencer — B+ — `syntax` heuristic, `types` to prove
12. D4 `onTapGesture` instead of Button, image-only buttons — B+ — `syntax`
13. B5 Fire-and-forget `Task {}` (loops, onAppear, throwing body) — B — `syntax`
14. A3-A5 Legacy Foundation, `Task.sleep(nanoseconds:)`, XCTest — B — `syntax(+config)`
15. D2 Many types per file; D5 `@ObservedObject` with initializer; D7 `Array(x.enumerated())`; B6 `Task.detached`/semaphores; E3 placeholder stubs; E4 print — B — `syntax`
16. B3 `nonisolated(unsafe)` / `@preconcurrency` — C/B — `syntax`
17. F2 Defensive empty checks — B cross-language, X Swift — `syntax`; non-optional guards are already compiler errors
18. D6 `AnyView` — C — `syntax`
19. F3 single-conformer protocols / Manager-Helper-Service — C — `syntax+module`
20. E2 `// MARK:` noise, F4 redundant `self.` — X (no source; refuted as evidenced AI tells)

## Gaps and limits of this research

- No study measures any of these patterns on Swift code specifically. SwiftEval (arXiv 2505.24324) measures
  correctness on Swift features (optionals, protocols, generics), not style. All quantitative slop data is
  Python or Java (SCB, Abbassi, Paul25, Sonar, CodeRabbit).
- Reddit threads could not be fetched (blocked); evidence from r/swift and r/iOSProgramming comes only from
  search summaries ("gradually becoming more spaghetti", "way more inefficient").
- Apple Developer Forums thread 802079 ("Used Xcode AI to clear 100+ Sendable warnings") holds no code and
  no criticism; not usable as evidence.
- `gh search issues/prs` for Claude-authored PRs that add `@unchecked Sendable` / `nonisolated(unsafe)`
  returned nothing usable. An empirical check on public repos (count escape hatches in commits with
  `Co-Authored-By: Claude` vs others) would turn B2/B3 into measured evidence; that is a candidate
  follow-up for this project.
- Many sources are one author (Paul Hudson) in three documents. Counted once per idea, not three times.

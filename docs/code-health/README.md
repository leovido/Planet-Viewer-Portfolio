# SWPlanetViewer — Code Health Report (Baseline)

> **Date:** 2026-07-05 · **Commit:** `6ac6069` · **Scope:** `StarWarsFeature/Sources` + `SWPlanetViewer` (production code), `StarWarsFeature/Tests` (tests)
>
> This is the **baseline measurement** for an incremental improvement program. Every number below is reproducible with `scripts/code_metrics.sh`, so the scorecard can be regenerated after each improvement and trended over time for stakeholders.

---

## 1. Scorecard (the canvas)

| # | Metric | Measured value | Healthy target | Score | Grade |
|---|--------|----------------|----------------|:-----:|:-----:|
| 1 | **Cyclomatic complexity** | avg CCN **1.8**, max **8** (`withTask`), 0 functions > 10 | avg < 4, max < 10 | 9/10 | 🟢 A |
| 2 | **Function & file size** | avg **10.9** NLOC/function, largest file 162 NLOC | fn < 40 NLOC, file < 400 | 9/10 | 🟢 A |
| 3 | **Code duplication** | **13.05 %** duplicated lines (242/1,854), 14 clones ≥ 40 tokens | < 3–5 % | 3/10 | 🔴 D |
| 4 | **Coupling** | `SWService` (concrete) fanned into **6** files via default args; `PlanetsListView` depends on **9** project types and constructs child VMs inline | views ≤ 4–5 deps; VMs depend on abstractions only | 5/10 | 🟡 C |
| 5 | **Cohesion** | Cross-domain state in VMs (person detail inside Film VM), shared protocol declared inside a view file, file/type name mismatches, protocol defined but not adopted by its primary candidate | one reason to change per type; file name = type name | 4/10 | 🟡 C− |
| 6 | **Robustness / defect risk** | 2 reachable `fatalError` crash paths in `dispatch`, 2 retain cycles, unstable `UUID()` identities, dead injected `URLSession`, detail screen never receives its data | zero reachable crash paths, zero leaks | 3/10 | 🔴 D |
| 7 | **Test health** | 84 test functions, 237 assertions, ~1:1 test-to-code line ratio; but assertion-free tests exist, live-API integration test runs by default, no view/snapshot tests | every test asserts; network tests opt-in | 6/10 | 🟡 B− |
| 8 | **CI & automation** | SwiftLint + tests + Codecov in CI; **no** duplication/complexity/coupling gates; `actions/cache@v3` outdated | quality gates ratchet every metric | 6/10 | 🟡 B− |
| | **Overall** | | | **5.6/10** | **🟡 C+** |

**One-line diagnosis:** the code is *simple* (complexity and size are excellent) but *repeated* and *entangled* — duplication, hidden concrete coupling, and a handful of crash/leak risks are where nearly all the improvement leverage lives.

---

## 2. How each metric was measured (methodology)

All tools are free and run in seconds — ideal for a recurring stakeholder report.

| Metric | Tool / method | Command |
|--------|---------------|---------|
| Cyclomatic complexity, function size | [lizard](https://github.com/terryyin/lizard) | `python3 -m lizard StarWarsFeature/Sources SWPlanetViewer -l swift` |
| Duplication | [jscpd](https://github.com/kucherenko/jscpd) | `npx jscpd StarWarsFeature/Sources SWPlanetViewer --format swift --min-tokens 40` |
| Coupling (Ce/Ca/instability) | `scripts/analyze_coupling.py` (type-reference graph) | `python3 scripts/analyze_coupling.py` |
| Cohesion | Manual review guided by the coupling graph: fields never read by any method, cross-domain references, file/type mismatches | — |
| Churn hotspots | git history | `git log --numstat --format="" -- "*.swift"` |
| Test health | grep counts + review | `rg -c "func test" Tests`, `rg -c "XCTAssert" Tests` |

Definitions used below:
- **Ce (efferent coupling):** number of distinct project types a file depends on. High Ce = fragile, changes elsewhere break it.
- **Ca (afferent coupling):** number of files that depend on the types a file declares. High Ca = load-bearing, changes here break others.
- **Instability I = Ce / (Ce + Ca):** 1.0 = depends on everything, nothing depends on it (should be leaf UI); 0.0 = pure dependency target (should be stable models/abstractions).

---

## 3. Detailed findings

### 3.1 Cyclomatic complexity — 🟢 healthy

Top functions by CCN (nothing exceeds the SwiftLint warning threshold of 10):

| Function | File | CCN | NLOC |
|----------|------|:---:|:----:|
| `withTask` | `ViewModel/SWViewModel.swift` | 8 | 33 |
| `withTask` (identical clone) | `ViewModel/SWViewModelProtocol.swift` | 8 | 33 |
| `dispatch` | `ViewModel/SWViewModel.swift` | 6 | 14 |
| `dispatch` | `ViewModel/SWPeopleViewModel.swift` | 6 | 14 |
| `fetchResource` | `Services/Networking.swift` | 5 | 23 |

58 functions total, average CCN **1.8**. This is a genuinely simple codebase — complexity is *not* where the risk is. Worth telling stakeholders explicitly: the risk profile here is duplication and coupling, not "spaghetti logic".

### 3.2 Duplication — 🔴 13.05 % (the single biggest problem)

14 clones (≥ 40 tokens) fall into **four clusters**, which means four refactorings eliminate essentially all of it:

| Cluster | Clones | Duplicated code | Fix |
|---------|:------:|-----------------|-----|
| **A. `withTask` task-lifecycle engine** | 1 × 43 lines | `SWViewModel.swift:95-137` ≡ `SWViewModelProtocol.swift:17-60` — the protocol extension was extracted but `SWPlanetViewModel` never adopted it and kept its private copy | Conform `SWPlanetViewModel` to `SWViewModelProtocol`, delete the private copy |
| **B. Card views** | 5 | `FilmCardView` ≡ `PersonCardView` ≡ `PlanetCardView` — three ~60-line views that differ only in icon/caption | One generic `CardView<T: CardDisplayable>`; the `CardDisplayable` protocol **already exists**, the views just don't share the layout |
| **C. Detail screens** | 4 | `PersonDetailView` ≡ `PlanetDetailView` including a duplicated private `infoRow(label:value:)` | Shared `DetailScaffold` + `InfoRow` components |
| **D. Model boilerplate & VM plumbing** | 4 | Memberwise inits duplicated across `Film`/`People`; `init`/`dispatch`/fetch plumbing duplicated between `SWPlanetViewModel` and `SWPeopleViewModel` | Falls out of Cluster A + removing hand-written memberwise inits where the synthesized one suffices |

Duplication is why churn is expensive here: the starfield/header/card styling changes in recent history had to be applied 2–3× each.

### 3.3 Coupling — 🟡 hidden concrete dependencies

Worst offenders by efferent coupling (Ce):

| File | Ce | Ca | I | Problem |
|------|:--:|:--:|:---:|---------|
| `Views/PlanetsListView.swift` | **9** | 1 | 0.90 | Constructs `SWPlanetDetailViewModel` inline during navigation, reaches into `planetViewModel.model.planets` (transport model) from the view, and references `SWService` in previews |
| `ViewModel/SWPeopleViewModel.swift` | 8 | 2 | 0.80 | Depends on concrete `SWService.live` as a default argument |
| `ViewModel/SWFilmViewModel.swift` | 7 | 2 | 0.78 | Same, plus a foreign domain model (see cohesion) |
| `App/PlanetsTabView.swift` | 6 | 1 | 0.86 | Acceptable for a composition view, but owns pill-tap dispatch logic that belongs in a VM |

Most-depended-on types (Ca):

| Type | Ca | Assessment |
|------|:--:|------------|
| `SWError` | 6 | Fine — stable error enum |
| **`SWService` (concrete class)** | **6** | **Not fine.** Every VM initializer defaults to `SWService.live`, so a network singleton is wired into the object graph implicitly. `SWAPIProvider` (the abstraction, Ca = 4) should be the only thing VMs see. |
| `CardDisplayable` | 5 | Fine as a protocol — but it's declared inside `Views/PlanetCard.swift`, so 5 files couple to a *view file* to reach a *model protocol* |

Two structural bugs the graph surfaced:

- **Dead dependency injection:** `SWService.init` accepts and stores a `URLSession` and mutates its configuration (a no-op after session creation), but `Networking.fetchResource` uses `URLSession.shared` directly. The injected session is never used — DI theater.
- **Broken data flow through low coupling:** `PersonDetailView` instantiates its own empty `SWPersonDetailViewModel` (`@StateObject … = .init()`) and `PlanetsListView` navigates to it **without passing the selected person** — the person detail screen always renders empty strings. The coupling is so low here it dropped below "functioning".

### 3.4 Cohesion — 🟡 responsibilities leaking across boundaries

| Finding | Location | Why it hurts |
|---------|----------|--------------|
| Film VM holds person state | `SWFilmViewModel.selectedPersonDetail: PersonDetailModel?` — never read or written by any method (LCOM red flag) | Cross-domain field; every person-model change now recompiles/retests the film domain |
| File/type mismatch | `SWViewModel.swift` declares `SWPlanetViewModel`; `PeopleListItem.swift` declares `PersonListItem`; `PlanetCard.swift` declares `CardDisplayable` + `PlanetCardView` | Navigation cost; the coupling graph shows 5 files importing a "card view" file for a protocol |
| Protocol not adopted by its primary candidate | `SWViewModelProtocol` adopted by People/Film VMs but **not** `SWPlanetViewModel`, which keeps a byte-identical private copy of `withTask` | The abstraction exists but doesn't pay rent; divergence between the two copies is a matter of time |
| Unused published state | `SWPersonDetailViewModel.person: SWPeople?` published but never set; `DetailAction` enums declared in both detail VMs but never dispatched | Dead API surface misleads readers and tests |
| View does model work | `PlanetsListView.contentView()` performs `model.planets.first(where:)` lookups to build a detail VM | Transport-model knowledge inside SwiftUI body |

### 3.5 Robustness — 🔴 crash paths and leaks

1. **Reachable `fatalError` in production dispatch:** `SWPlanetViewModel.dispatch(.didTapPill(n))` for `n ∉ {0, 1}` and the same pattern in `SWPeopleViewModel` crash the app. `HeaderView` currently only sends 0/1, but the compiler doesn't enforce that — one new pill = crash.
2. **Retain cycles:** both `SWPlanetViewModel.init` and `SWPeopleViewModel.init` subscribe with `.sink { self.… }` capturing `self` strongly; `self` retains `cancellables` retains the closure retains `self`. These VMs **never deallocate** (their `deinit` task-cancellation never runs, so in-flight tasks also outlive the screen).
3. **"You might not need an Effect" violation (same code):** `planetListItems`/`peopleListItems` are derived state maintained via a Combine subscription + `receive(on: DispatchQueue.main)` hop. A computed property (or mapping at assignment) deletes the subscription, the leak, and a frame of UI lag in one move.
4. **Unstable identity:** `SWPlanet.id` and `SWFilm.id` are `UUID().uuidString` — a new identity on every decode. Every refresh makes SwiftUI treat all rows as new (animation/scroll-position loss), and `Identifiable` semantics are meaningless. Stable `uid` exists and should be the id.
5. **Mixed identity fields:** `selectPlanet(withId:)` matches `uid` while the list navigates by `id` (`_id`). It works only because SWAPI test data has `uid == _id` — the unit test masks the mismatch because `testSelectPlanet` **has no assertions**.

### 3.6 Hotspots — churn × risk (where to refactor first)

Files with the most commits (of 53 total) mapped against the findings above:

| File | Commits | Risk overlap |
|------|:-------:|--------------|
| `Services/SWService.swift` | 13 | Concrete coupling hub (Ca = 6), 84-line hardcoded test fixture inside production code |
| `ViewModel/SWViewModel.swift` | 13 | Clone cluster A, retain cycle, crash path, name mismatch |
| `Views/PlanetsListView.swift` | 8 | Highest Ce (9), broken person-detail data flow |
| `Models/People.swift` / `Models/Planet.swift` | 7 each | Boilerplate inits (clone cluster D), unstable ids |

High churn × high duplication/coupling = the compound-interest location. These four files are where the improvement program pays off fastest.

### 3.7 Test health — 🟡 good volume, uneven rigor

- **Good:** 84 tests / 237 assertions across VMs, models, and providers; closure-based `SWService.test` makes stubbing trivial; error paths and task-cancellation (`refresh` twice) are covered.
- **Gaps:**
  - `testSelectPlanet` and `testDidTapPillUnimplemented` assert nothing — they only prove "does not crash".
  - `SWPlanetsProviderIntegrationTests` hits the live SWAPI **unless** `SKIP_INTEGRATION_TESTS=YES` is set — network flakiness lands in every default test run and in CI. Should be opt-*in*, not opt-out.
  - No snapshot/view tests, so the 13 % duplicated view code has zero regression protection during the very refactor that would fix it.

---

## 4. High-leverage improvement backlog (ranked)

Ranking = (metric movement + user-facing risk removed) ÷ effort. Effort: **S** = single-file, mechanical; **M** = few files, needs tests; **L** = cross-cutting.

| # | Task | Effort | Metrics moved | Blog post |
|:-:|------|:------:|---------------|:---------:|
| 1 | **Remove `fatalError` from `dispatch`** in planet/people VMs — make `Action` cases exhaustive (replace `didTapPill(Int)` with `didTapPill(PillSelection)`) | S | Robustness D→B; compiler now enforces what a crash used to | #5 |
| 2 | **Fix retain cycles by deleting the Combine subscriptions** — make `planetListItems`/`peopleListItems` computed properties over `model` | S | Robustness (leak gone), duplication (2 clones gone), aligns with "You Might Not Need an Effect" | #5 |
| 3 | **Conform `SWPlanetViewModel` to `SWViewModelProtocol`**, delete the 43-line private `withTask` copy; rename file to `SWPlanetViewModel.swift` | S | Duplication 13.05 %→~10.7 %; cohesion (file/type match, protocol pays rent) | #2 |
| 4 | **One generic `CardView<T: CardDisplayable>`** replacing the three card views; move `CardDisplayable` into `Models/` | M | Duplication →~7 %; coupling (5 files stop importing a view file for a protocol) | #2 |
| 5 | **Shared `InfoRow` + detail-screen scaffold** for Person/Planet detail views | M | Duplication →~4 % (at/near target) | #2 |
| 6 | **Fix person-detail data flow** — pass the selected `PersonDetailModel` into `PersonDetailView`; delete the never-populated `@Published person` and dead `DetailAction`s | M | Fixes a user-facing blank screen; cohesion (dead API removed) | #4 |
| 7 | **Remove `SWService.live` default arguments** from VM initializers; inject `SWAPIProvider` at the composition root (`MainView`/`PlanetsTabView`); move the 84-line `.test` fixture out of production sources into the test target | M | Coupling: `SWService` Ca 6→~2; VM instability drops; production binary loses fixture code | #3 |
| 8 | **Stable identities** — drop `UUID().uuidString` ids on `SWPlanet`/`SWFilm`, use `uid`; unify the `id` vs `uid` selection mismatch; add the missing assertion to `testSelectPlanet` with test data where `uid ≠ _id` | M | Robustness (SwiftUI diffing, scroll/animation stability); test rigor | #5 |
| 9 | **Honest networking DI** — route `Networking.fetchResource` through the injected `URLSession` (or delete the parameter); configure the session before creation | S | Coupling (testable without live network); removes misleading API | #3 |
| 10 | **Make the integration test opt-in** (`RUN_INTEGRATION_TESTS=YES` to enable) and give every test at least one assertion | S | Test health B−→B+; CI stops depending on swapi.tech uptime | #6 |
| 11 | **Add metric gates to CI** — `lizard --CCN 10`, `jscpd --threshold` set to *current* value then ratcheted down each sprint, plus the coupling script; upgrade `actions/cache` to v4 | M | CI B−→A; makes every other row on the scorecard enforceable and trendable | #6 |
| 12 | **Move pill-tap orchestration out of `PlanetsTabView`** into the VMs; stop reaching into `model.planets` from `PlanetsListView` (expose a `detailViewModel(for:)` factory or selection action) | M | Coupling: `PlanetsListView` Ce 9→~5; cohesion | #4 |

**Suggested sequencing:** 1–3 first (one small PR each, immediate crash/leak wins and a duplication drop the scorecard shows instantly), then 4–5 (duplication reaches target), then 7/9 (coupling), then 6/8/12 (cohesion + correctness), with 10–11 landing early in parallel since they protect everything else.

Projected scorecard after the backlog: duplication 🔴 3/10 → 🟢 9/10, coupling 🟡 5/10 → 🟢 8/10, cohesion 🟡 4/10 → 🟢 8/10, robustness 🔴 3/10 → 🟢 9/10 — **overall ~5.6 → ~8.7** with no rewrite, in 12 reviewable steps.

---

## 5. Blog series outline (the end product)

Each post = one metric story: *how to measure it → what the number told us here → the refactor → the number afterwards*. This repo is small enough that readers can follow every diff, and each post maps to specific backlog items above.

1. **"Score your codebase in an afternoon"** — building the baseline scorecard with free tools (lizard, jscpd, git churn, a 60-line coupling script). Deliverable: the canvas in §1 and the reusable `scripts/`.
2. **"The 13 % tax: making duplication visible"** — clone clusters, why *count of clusters* beats *percent* for planning, and the protocol-plus-generics refactor that took this repo from 13 % to ~4 %. (Backlog #3, #4, #5)
3. **"Your DI is lying to you"** — default-argument singletons, dead injected dependencies, and measuring coupling with Ce/Ca/instability so the argument isn't aesthetic. (Backlog #7, #9)
4. **"Cohesion smells you can grep for"** — fields no method touches, files named after types they don't contain, protocols declared in view files, and the blank screen a cohesion smell was hiding. (Backlog #6, #12)
5. **"The bugs your metrics were pointing at all along"** — `fatalError` dispatch paths, Combine retain cycles vs. computed properties ("You Might Not Need an Effect", SwiftUI edition), and unstable `Identifiable` ids. (Backlog #1, #2, #8)
6. **"Ratchets, not rewrites: quality gates stakeholders can read"** — encoding every metric as a CI gate at the *current* value and tightening per sprint; turning the scorecard into a trend chart for non-technical stakeholders. (Backlog #10, #11)

---

## 6. Regenerating this report

```bash
./scripts/code_metrics.sh          # complexity, duplication, churn, coupling — all sections
python3 scripts/analyze_coupling.py  # coupling tables only
```

Requirements: Python 3 (`pip install lizard`), Node (for `npx jscpd`), git. No Xcode required — the whole scorecard runs on Linux CI.

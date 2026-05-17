# Code Quality Standards

> Internal contract for CarveTrace contributors. Defines the linting,
> coverage, and documentation standards the codebase should converge
> on by v0.4.

## Status (v0.3)

This document defines the **target** standards. Many of the strict
enforcements below are not yet wired into CI ; the v0.4 milestone is
when each becomes a CI gate. The values below are the design intent ;
each repo has its own current-state baseline tracked in its CI config.

## Tools per language

### Java

| Tool | Purpose | Status |
|---|---|---|
| **spotless** | Format check (Google Java Style) | ✅ enforced in CI today |
| **Checkstyle** | Style violations (Google config) | 🗎 v0.4 — pom.xml plugin + `failOnViolation=true` |
| **SpotBugs** | Static analysis + security rules | 🗎 v0.4 |
| **JaCoCo** | Coverage | 🗎 v0.4 — `<haltOnFailure>true</haltOnFailure>` per module |
| **PMD** | Optional, code smell | 🗎 v0.4 (optional) |

### TypeScript (UI)

| Tool | Purpose | Status |
|---|---|---|
| **ESLint** | Lint | ✅ basic config today, strict rules v0.4 |
| **Prettier** | Format | ✅ enforced via lint-staged today |
| **tsc --noEmit** | Type check | ✅ enforced in `npm run build` today |
| **vitest --coverage** | Coverage | 🗎 v0.4 — thresholds config |

### Rust (WASM verifier)

| Tool | Purpose | Status |
|---|---|---|
| **rustfmt** | Format | ✅ enforced today |
| **clippy** | Lint | 🗎 v0.4 strict mode (`all = warn`, `pedantic = warn`, `unsafe_code = forbid`) |
| **tarpaulin** | Coverage | 🗎 v0.4 |

### Python (verifier)

| Tool | Purpose | Status |
|---|---|---|
| **Black** | Format | ✅ today |
| **Ruff** | Lint (incl. security rules `S` rule set) | 🗎 v0.4 strict |
| **mypy** | Type check | 🗎 v0.4 |
| **coverage.py** | Coverage | 🗎 v0.4 |

## Coverage thresholds (v0.4 target)

| Module | Threshold |
|---|---|
| `carvetrace-protocol` | 90% (proto-generated code excluded) |
| `carvetrace-verify` | 85% |
| `carvetrace-cli` | 75% (CLI integration tests are harder) |
| `carvetrace-sdk-java-core` | 90% |
| `carvetrace-sdk-java-pro` | 85% |
| `carvetrace-sdk-spring-boot-starter` | 80% |
| `carvetrace-sdk-adapter-*` | 80% |
| `carvetrace-verify-python` | 85% |
| `carvetrace-verify-wasm` | 80% |
| `carvetrace-ui-web` | 70% (component tests ; E2E supplements) |

### Coverage exclusions

Excluded from coverage requirement :

- Proto-generated classes (`*.proto` → `*Proto.java`)
- Main entry points (`*Application.java`, `Main.java`)
- Pure configuration classes (Spring `@Configuration` with only `@Bean` methods)
- DTO records without logic
- `package-info.java`

When adding a coverage exclusion, document the *reason* in the
JaCoCo / vitest / tarpaulin / coverage.py config, not just the
pattern.

## Documentation standards

### Java — Javadoc

- All `public` and `protected` methods, classes, fields must carry
  Javadoc
- `@param`, `@return`, `@throws` documented when non-obvious
- At least one sentence of description per element
- For high-traffic API entry-points (`ProducerContext`, `EventSink`,
  `AiActEvents`, `OperatorIdentityBuilder`, annotation interfaces),
  include a concrete example in the class-level Javadoc

Checkstyle rule `JavadocMethod` with `accessModifiers=public,protected`
will enforce this in v0.4.

### TypeScript — TSDoc

- All exports from `src/index.ts` (or equivalent) carry TSDoc
- ESLint rule `tsdoc/syntax` enforces format in v0.4

### Rust — rustdoc

- All `pub` items documented
- `#![warn(missing_docs)]` at crate root in v0.4

### Python — docstrings

- All public modules / classes / functions have docstrings
- Format : Google or NumPy style
- Ruff rule `D` (pydocstyle) enforces in v0.4

## Anti-patterns

- **Coverage cosmetics** : tests without assertions just to inflate
  the percentage. Every test must assert at least one observable
  behaviour.
- **`@SuppressWarnings` everywhere** : Suppression is allowed only
  with a comment explaining *why* the warning is the wrong call.
  Default action on a warning is to *fix it*, not suppress it.
- **Generic README copy-paste** : every repo's README must describe
  what *that* repo does — not a copy of the parent's README.
- **Hand-maintained CHANGELOG** that drifts from reality. Use
  conventional commits + automation when possible.
- **Permissive CI** : if CI doesn't fail on the checks defined
  above, the gate is theatre. CI fails or the gate doesn't exist.

## Process

When adding a new feature or fixing a bug :

1. The PR includes tests covering the change (new code → new tests)
2. The PR keeps the module's coverage above its threshold (CI gate)
3. The PR keeps lint clean (spotless + Checkstyle / ESLint / clippy /
   Ruff, depending on language)
4. The PR keeps API docs current (Javadoc / TSDoc / rustdoc /
   docstrings for any new public API)
5. CHANGELOG.md gets an entry under `[Unreleased]`
6. Conventional commit format : `feat(scope): ...`, `fix(scope): ...`,
   `docs(scope): ...`, `chore(scope): ...`

## See also

- `security-overview.md` — security audit + 5-axis findings
- `verifier-guide.md` — verifier don't-trust pattern
- `ROADMAP.md` — what's next
- `CHANGELOG.md` — what changed

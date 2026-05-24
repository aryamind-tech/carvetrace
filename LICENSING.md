# CarveTrace Licensing

This document is the authoritative per-module license matrix for the CarveTrace
product line. Any divergence between this file and a module's `LICENSE` /
`pom.xml` `<license>` element is a bug — open an issue or email
`legal@aryamind.com`.

Last updated : 2026-05-24, after `carvetrace-sdk-java-core` and
`carvetrace-sdk-java-pro` were merged into a single proprietary
`carvetrace-sdk-java` jar (Phase 5 cross-impl harness verified 22/22 byte
agreement against `carvetrace-verify-python`). The `-pro` repo will be
archived per operator gate (Phase 7).

## License matrix

| Repo / Module | License | Notes |
|---|---|---|
| `carvetrace-protocol` | **Apache License 2.0** | Open protobuf schemas, generated stubs, canonical event types. The integration surface for any third party building against CarveTrace events. |
| `carvetrace-verify` | **Apache License 2.0** | Standalone verifier library. Pure-Java, dependency-minimal so it can be embedded by any third party that wants to verify a signed CarveTrace report or anchor without trusting our backend. VCP Axis 5 (*"don't trust, verify"*) lives here. |
| `carvetrace-verify-python` | **Apache License 2.0** (FROZEN v0.2) | Reference Python verifier. Frozen at v0.2 wire formats ; see `LEGACY-V02-FROZEN.md` in that repo. v0.3+ formats verifiable via Java verifier only. |
| `carvetrace-verify-wasm` | **Apache License 2.0** | WASM verifier, **verifier of record** as of v0.4 (Path α unification, LIVE at verify.carvetrace.com). Covers v0.3+ wire formats. |
| `carvetrace-cli` | **Proprietary commercial** | Operator CLI + embedded Spring Boot server. License : *"Copyright 2026 Aryamind SARL. All rights reserved. Commercial license required for use."* |
| `carvetrace-ui-web` | **Proprietary commercial** | React SPA served by the CLI. Same commercial header as CLI. |
| `carvetrace-sdk-java` | **Proprietary commercial** | Producer-side SDK. Single jar (merged 2026-05-24 from former `carvetrace-sdk-java-core` + `carvetrace-sdk-java-pro`). Ships annotations, EventProducer, CarveSession, CarveRetention, CarveBridge, CarveMigrator, CarvePackager, TSA anchor publishers, PKCS#11 HSM signing, causal context, reorder buffer, aggregation runtime, PII pseudonymization. |
| `carvetrace-sdk-spring-boot-starter` | **Proprietary commercial** | Spring Boot auto-configuration for the SDK. |
| `carvetrace-sdk-adapter-rocksdb` | **Proprietary commercial** | RocksDB producer adapter. |
| `carvetrace-sdk-adapter-jdbc` | **Proprietary commercial** | JDBC producer adapter. |
| `carvetrace-sdk-adapter-kafka` | **Proprietary commercial** | Kafka producer adapter. |
| `carvetrace-sdk-adapter-s3` | **Proprietary commercial** | S3 producer adapter. |
| `carvetrace-sdk-adapter-file` | **Proprietary commercial** | Filesystem producer adapter. |
| `carvetrace-trust-roots` | **Apache License 2.0** | Trust-anchor metadata distribution. |

## Third-party dependency special cases

### `com.eternitywall:java-opentimestamps:1.20` — LGPL-3

Added in v0.3 to power the OpenTimestamps Bitcoin-upgrade roundtrip.
**Used UNMODIFIED.** Per operator decision B1 (recorded in
`SHIP_OTS_ROUNDTRIP.md`) the library is :

- **EXCLUDED from the `maven-shade-plugin` uber-jar** in `carvetrace-cli/pom.xml`
  (see the `<artifactSet><excludes>` block on the shade execution).
- **Copied un-shaded into `target/lib/`** by `maven-dependency-plugin` so it
  lives adjacent to the `carvetrace` launcher binary, not inside it.
- **Loaded via the launcher script's `-cp "$0:${DIR}/lib/*"`** classpath at
  runtime. This satisfies LGPL-3 §4 : a user can replace the LGPL component
  with a modified version simply by dropping a different
  `java-opentimestamps-*.jar` into `target/lib/` ; no CarveTrace rebuild
  required.
- **License text shipped alongside** : `LICENSE-LGPL3.txt` and the upstream
  `NOTICE` are distributed in the same archive as `target/carvetrace` whenever
  the launcher is packaged for release.

If we modify the library in the future, we must ship the modified source under
LGPL-3 per §5 — this is tracked as an operator gate on the modify-OTS path,
not a routine update.

### Pattern for future LGPL or copyleft dependencies

1. Direct dep in the relevant `carvetrace-verify` / `carvetrace-cli` pom.
2. Exclude from `maven-shade-plugin`'s `<artifactSet>`.
3. Copy un-shaded to `target/lib/` via `maven-dependency-plugin`.
4. Launcher script auto-adds `lib/*` to classpath.
5. Update this `LICENSING.md` with the new dependency's row.

## Source-file header conventions

| Header text | Modules | When to use |
|---|---|---|
| `Copyright (c) 2026 Aryamind SARL` + `Licensed under the Apache License, Version 2.0` | `carvetrace-protocol`, `carvetrace-verify`, `carvetrace-verify-python`, `carvetrace-verify-wasm`, `carvetrace-trust-roots` | Any new `.java` / `.py` / `.rs` / `.proto` source file in these modules |
| `Copyright (c) 2026 Aryamind SARL. All rights reserved.` + `Proprietary commercial license.` (or the longer form below) | `carvetrace-cli`, `carvetrace-ui-web`, `carvetrace-sdk-java`, `carvetrace-sdk-spring-boot-starter`, `carvetrace-sdk-adapter-*` | Any new `.java` / `.ts` / `.tsx` source file in these modules |

Long-form proprietary commercial header (use in `carvetrace-cli` for new
source files) :

```
/*
 * Copyright (c) 2026 Aryamind SARL. All rights reserved.
 *
 * This file is part of Carvetrace commercial software.
 * Use is governed by the proprietary license at the repository root
 * (see LICENSE file). Commercial license terms apply.
 *
 * Unauthorized copying, distribution, modification, or use of this
 * file, via any medium, is strictly prohibited.
 */
```

## Contact

- Commercial licensing inquiries : `licensing@aryamind.com`
- Open-source contributions to the Apache 2.0 modules : standard GitHub PRs
- Security disclosures : `security@aryamind.com`

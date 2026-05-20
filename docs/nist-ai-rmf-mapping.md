# NIST AI RMF — framework mapping

This is a **stub document** for the NIST AI Risk Management Framework
(AI RMF 1.0) mapping. Full content will land in a follow-up work order
once the proto `FrameworkMapping.NistAiRmfMapping` field is wired into
the report builders (currently the field exists as a proto stub ; the
auto-mapping logic is a v0.5 candidate).

## Status

- **Proto field** : `FrameworkMapping.NistAiRmfMapping.functions_covered`
  exists at field number 2 inside the report's `framework_mapping`
  section. Reserved for the 4 NIST AI RMF functions :
  {@code "Govern", "Map", "Measure", "Manage"}.
- **Auto-mapping** : NOT YET implemented in the builders. v0.5 work
  order will populate `functions_covered` based on the event types in
  the reporting period.
- **Renderer surfacing** : NOT YET implemented. The v0.4 renderers
  show `framework_mapping.eu_ai_act` ; NIST RMF surfacing waits for
  the auto-mapping logic.

## Manual usage today

Customers needing NIST AI RMF coverage today can :
1. Generate a v0.4 coverage report
2. Manually populate the NIST functions covered, citing the event
   types in the period
3. Embed the manual mapping in their submitted documentation

The cryptographic guarantees of the chain are framework-agnostic — the
chain integrity proves the events happened, regardless of which
framework lens the customer applies to interpret them.

## Reference

NIST AI Risk Management Framework 1.0 :
[https://www.nist.gov/itl/ai-risk-management-framework](https://www.nist.gov/itl/ai-risk-management-framework)

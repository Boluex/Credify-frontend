# Credify workspace

Flutter lives in `lib/`; backend work lives in `backend/`. Preserve existing
frontend behavior, brand assets and source design/Word documents.

For backend changes read `backend/AGENTS.md` first, then its linked status and
requirements. That file records the user's continuation/handoff agreement and
must be kept current when the user requests a handoff to a smaller model.

Do not modify other projects, including StreamForge or the Fineract source
checkout, as an incidental part of Credify work. Keep dedicated development
infrastructure isolated. Never print secrets or claim tests not actually run.

# GetEstimates Master Rules

Use this file as the source of truth for how agents must work inside `E:\Get-Estimates`.

## Always Do This

1. Read this file before changing code, content, configs, or Firebase assets.
2. Identify every affected app before editing files.
3. Update each affected app daily changelog file under `changelogs/<app>/YYYY-MM-DD.md` before ending the session.
4. Update `changelogs/YYYY-MM-DD.md` when the work is repo-wide, shared, cross-app, or rules-related.
5. Write changelogs from the end-user point of view first, then add technical notes.
6. Follow the Flutter migration standard for all app work under `apps/`.
7. Prefer safe, incremental refactors over broad rewrites.
8. When work touches Firebase, Firestore, Storage, or project config, step back to the repo root and review the shared Firebase files before finishing.

## Mandatory Rule Files

- Changelog standard: `agent-rules-skills/getestimates-master-rules/references/change-log-rules.md`
- Flutter architecture standard: `agent-rules-skills/getestimates-master-rules/references/flutter-architecture-rules.md`
- Firebase shared rules workflow: `agent-rules-skills/getestimates-master-rules/references/firebase-shared-rules-workflow.md`
- Reusable skill: `agent-rules-skills/getestimates-master-rules/SKILL.md`

## Operating Rules

- User instructions define the business goal; these rules define how the work must be delivered unless the user explicitly waives them.
- These rules apply in every workflow mode, including plan mode, agent mode, and simple agent mode.
- If the work changes behavior for homeowners, fabricators, admins, or operations, reflect that in the changelog.
- If the work is internal only, say `No direct end-user change` and explain the expected benefit such as reliability, speed, safety, or maintainability.
- Keep business logic out of screens and widgets.
- Keep Firebase, API, storage, and database calls inside the data layer.
- If Firebase files change under `apps/`, also review the root `firebase.json`, `.firebaserc`, `firestore.rules`, `firestore.indexes.json`, and `storage.rules` as the shared project source of truth.
- Use Flutter BLoC or Cubit as the default ViewModel mechanism for new or migrated presentation flows.
- Route feature behavior through BLoC or Cubit plus use cases, not through UI event handlers with inline logic.
- Prefer feature-first folders under `lib/features/` for new work and touched legacy areas that can be migrated safely.
- When touching legacy code, improve the architecture in the path you are already editing instead of starting a big-bang rewrite.
- If a rule cannot be followed because of an existing constraint, document the exception in the changelog under technical notes and mention it in the final summary.

## Change Completion Checklist

1. Relevant rule files read.
2. Code or content updated.
3. Every affected app daily changelog created or appended.
4. End-user impact stated clearly.
5. Repo-wide changelog updated when applicable.
6. Architecture exceptions documented, if any.

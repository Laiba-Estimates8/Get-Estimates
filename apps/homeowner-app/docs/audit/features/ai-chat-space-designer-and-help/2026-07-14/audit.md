# AI Chat, Space Designer, And Help Audit

Date: 2026-07-14
Audit Number: 2026-07-14-02-08
Feature Group: AI assistant, space designer, and lightweight support entry features
Scope: `apps/homeowner-app/lib/features/ai_chat`, `space_designer`, and `help`

## Summary

These features are smaller than estimates or gallery, but they still matter because they influence perceived intelligence, polish, and support quality. They also carry network sensitivity, since AI and generated-design flows degrade differently from standard Firestore-backed screens.

## Key Files Reviewed

- `features/ai_chat/data/repositories/ai_chat_repository_impl.dart`
- `features/ai_chat/data/services/home_owner_ai_chat_client.dart`
- `features/ai_chat/data/services/home_owner_ai_estimate_assistant.dart`
- `features/ai_chat/presentation/cubit/ai_chat_cubit.dart`
- `features/ai_chat/presentation/pages/home_owner_ai_chat_page.dart`
- `features/space_designer/data/repositories/space_designer_repository_impl.dart`
- `features/space_designer/presentation/cubit/space_designer_cubit.dart`
- `features/space_designer/presentation/pages/home_owner_space_designer_page.dart`
- `features/help/presentation/pages/home_owner_help_page.dart`

## Strengths

- AI chat and space designer are already feature-owned instead of being hidden utilities.
- The AI assistant uses a Cubit, repository, and service/client structure.
- Help remains a thin routing surface instead of trying to own the entire support stack.

## Risks

- AI features can feel broken during connectivity issues if they do not surface clear network states and retry behavior.
- AI-generated suggestions should not be confused with authoritative estimate outputs.
- Space designer results need a clear ownership destination if they can be saved, purchased, or converted into other homeowner flows.
- Help page entry points can become cluttered if AI and live support are not visually and behaviorally distinct.

## Recommendations

- Keep AI network failure UX explicit and lightweight.
- Make estimate calculators, not AI suggestions, the authoritative business path.
- Define whether space-designer outputs stay ephemeral, become saved designs, or connect to checkout assets.
- Keep Help simple and route feature-specific complexity to the owning feature pages.

## Verification Checklist

- AI chat shows a clear offline or retry state when network is unavailable.
- AI output does not replace formal calculator-generated estimate data.
- Space designer can fail gracefully without blocking navigation or shell state.
- Help page entry points remain clear on mobile and route to the correct destination.

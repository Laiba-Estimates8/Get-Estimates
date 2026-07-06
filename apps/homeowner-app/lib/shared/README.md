# Shared Homeowner Library

This folder owns reusable homeowner app UI and app-level presentation helpers.

## Subfolders

- `widgets/` for reusable UI components used across multiple homeowner features
- `presentation/` for app-level presentation helpers such as responsive layout utilities
- `validators/` for reusable input validators when they are shared across features
- `value_objects/` for reusable homeowner value objects that are not feature-owned
- `models/` for reusable lightweight shared models
- `enums/` for reusable shared enums

Keep feature-specific UI, state, and business logic inside `lib/features/**`.

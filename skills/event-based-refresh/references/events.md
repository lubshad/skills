# Refresh implementations

## Masar

Create one feature-owned typed helper with a stable name (`masar:<domain>-<action>`), dispatch, and subscribe/unsubscribe functions—not scattered anonymous strings. For example, profile context detail carries profile ID, optional reference DocType/name, and changed role/sport/profile field.

## React

Browser helper guards `typeof window`; dispatch a typed `CustomEvent`, subscribe in `useEffect`, and return listener cleanup. Hooks/browser users are client components. Emit from actions/completed saves, not render or self-triggering effects. Refetch mounted dependents; unopened tabs load normally when opened.

## Flutter

Flutter uses feature BLoC/events, not unrelated global singletons when feature state already owns the flow.

# Next.js Forms

Keep inputs controlled by React/established form state; autofill writes the same state.

## Inputs

Use input `type`/`inputMode`: email → email/email; phone → tel/tel; OTP → tel/numeric; decimal → text/decimal; integer → text/numeric; URL → url/url; search → search; password → password. Set applicable `autoComplete`.

Reuse `src/components/ui/` controls: `SearchSelect` with clean `SearchSelectOption`, descriptive input/search placeholders; `DatePicker` for birth/profile dates with `minYear`/`maxYear`, not native date inputs when available.

For development autofill use `frontend-dummy-data.md`.

## Verification

Check input semantics, controlled/manual/autofill parity, custom selectors/date bounds, and shared form UX.

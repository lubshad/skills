# Execution by stack

- Frappe bulk deletion: use `frappe.desk.reportview.delete_items` instead of destructive request loops.
- Flutter calls stay in repositories, not widgets/BLoCs. Start futures before awaiting; use Dart record `.wait` for differing types when SDK supports it, `Future.wait` for homogeneous lists. Dependent profile fetch precedes parallel profile-ID lookups.
- TypeScript uses `Promise.all` for independent helpers/routes; bundle related browser lookups into one route. SSR waits only for first-paint data (`frontend-page-performance.md`).
- Frappe outbound/long work first reads `frappe-async-external-apis.md`: persist/enqueue, not request blocking. Jobs may parallelize independent reads only with provider support and clear error handling. Prefer `in`-filter batching over per-record calls.

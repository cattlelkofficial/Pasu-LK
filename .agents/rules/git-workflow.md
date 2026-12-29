---
trigger: always_on
---

# Git Commit & GitHub Push Standards

Follow these rules whenever staging, committing, or pushing changes in the Pasu LK repository (`D:\The Cattle` and `pasu_mobile`).

## Commit Granularity

- Split changes into **small, focused, logical commits** grouped by feature, fix, or module (for example: web UI, mobile app, database migrations, docs/tooling) rather than bundling unrelated edits into a single large commit.
- Avoid squashing distinct logical commits before pushing unless the user explicitly asks for squashing, so each contribution stays clearly attributed in GitHub history.

## Detailed Multi-Line Commit Messages

- **Subject line**: Write a concise imperative summary (`<= 72` characters), optionally prefixed with scope (e.g., `web:`, `mobile:`, `supabase:`, `chore:`).
- **Body**: Leave one blank line after the subject, then provide structured bullet points covering:
  1. **What changed**: Specific files, components, hooks, screens, or migrations updated.
  2. **Why**: The user issue, feature requirement, or sync fix addressed.
  3. **Verification**: Exact checks run before committing (`npm run lint`, `npm run build`, `npm run db:check`, `flutter analyze`, `flutter test`, etc.) and their observed results.

## Author Identity & Safety Hygiene

- Keep commits authored with the verified GitHub email (`Nivethirh AK <niknive7@gmail.com>`) unless the user specifies otherwise.
- Inspect `git status` before staging and **never** commit or push secrets or excluded paths:
  - `.env`, `.env.local`, `.env*.local`, `.supabase-token`
  - Android signing keystores or local certificates
  - Build outputs (`dist/`, `build/`, `node_modules/`)
  - `pasu_template_reference/` local reference modifications unless explicitly requested by the user
- Always push cleanly (`git push origin main`) and confirm the remote state matches (`origin/main..HEAD` is empty).

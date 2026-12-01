---
"codama-renderers-dart": patch
---

# Pin Vite 7.3.8 for the dev-server module-id advisory

The renderer toolchain resolves Vite through Vitest. The workspace override now pins Vite 7.3.8, which closes GHSA-p4f5-76q4-ffq7 (CVE-2026-140097) in the development server. Generated Dart output is unchanged.

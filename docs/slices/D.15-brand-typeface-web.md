# D.15 The brand's typeface on the web

Status: Planned, split from D.14 (whose approved plan split it above 25 files) · Tier: T0 (a secret in CI) · Branch: `feat/brand-typeface-web`
Spec: [brand](../brand/README.md) «What is settled», [design method](../process/design-method.md) §2 step 2 · Definition of done: none of the four lists

## Goal

The panel, the portal and the page of the values show CoFo Sans Pro Arabic with its «₺», ready for the first designed web page.

## Plan

From the critique of D.14's plan (2026-12-24). Refine it with `/slice-plan`, best together with the first designed web page: neither web app uses `packages/tokens` yet, so nothing would show today.

1. **Files:** add WOFF2 copies of the six files to the private `fox-drop-fonts` (a TTF is about 260 KB a weight), and list them in `scripts/fetch-fonts.mjs`.
2. **CSS:** `@font-face` rules for both families, with a `unicode-range` of U+20BA for «₺», and `font.sign` in the family list. The files go through Vite into `/assets/`: elsewhere a missing file is answered with `index.html` and status 200 (`infra/web/spa.conf`).
3. **No inlining:** Vite turns a small font into a `data:` address, which the Content-Security-Policy refuses. Turn that off for fonts and test that the built CSS holds no `data:font`; never loosen the policy.
4. **The image:** `deploy-staging` fetches the fonts on the runner before `docker build`, which copies them. Never pass the key as a build argument: the image is public. Then the job checks that the image serves them, since `vite build` only warns about a missing file.
5. **The values page** links the files by relative address, never embedded: it is committed. It is the same with and without them, and its notes about the system font go.
6. Check that Turborepo does not replay a build made without the ignored font files.

## Stopped at

Not started.

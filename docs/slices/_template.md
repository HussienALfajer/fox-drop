# <id> <Slice title>

Status: Planned | In progress | Done · Tier: T0 | T1 | T2 · Branch: `<type>/<topic>`
Spec: <cited sections, such as RA §9.2, AP §8.3> · Definition of done: <items it closes>

## Goal

One or two sentences: what the owner or a user can do after this slice.

## Plan

1. Database and server module: tables, migration (expand, then contract), grants, services, timers and outbox events.
2. Routes, contract and generated clients (`pnpm generate:api`).
3. Web: the panel, the portal.
4. Flutter: the apps.
5. End-to-end: the journey, and what the owner tries on staging.

Size (workflow §3.1): <the expected time and compactions, and the built slice they are measured against; why it is split from its neighbours>.

Files: <every file the slice creates or changes by hand, by layer; generated files and images apart>.

Tests written first (locked in the red phase): <test files and what each proves, mapped to the definition of done>.

## The phone's list

<only in the last slice of a phone app's screen, else leave the heading out: what is to be tried on a phone from every slice of the screen, what is unknown there first (workflow §5); then what was seen beside each point>

## Stopped at

<one line, updated at every green checkpoint>

## Evidence

- `node scripts/verify.mjs --changed`: <summary line>
- Screenshots or recordings (outside the repository): <where>
- Took: <working time without the waits for the owner, and compactions; what took longer than planned>
- Review: <reviewer (and security-reviewer for T0) findings fixed; deferred to the backlog>

## Before deploying

<migrations, new variables, provisioning, app rebuilds; or "nothing">

## To check on staging

<what the owner tries after the deploy; or "nothing new">

## Notes for the next session

<decisions taken pending the owner, what is left out on purpose, only what is needed to resume>

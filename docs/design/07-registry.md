# Component registry

One line per component. A component is **done** when Figma, Flutter and React (where it applies) are built, its tests pass and the fresh review has checked it. Decisions and waves: [`07-components.md`](07-components.md).

Status: `—` not needed on that side, `planned`, `built`, `done`.

## Core

| Component    | Dart              | Wave | Figma   | Flutter (`core_ui`) | React (`@fox-drop/ui`) | First flow     |
| ------------ | ----------------- | ---- | ------- | ------------------- | ---------------------- | -------------- |
| Button       | `FoxButton`       | 1    | planned | planned             | planned                | Sign-in        |
| IconButton   | `FoxIconButton`   | 1    | planned | planned             | planned                | Sign-in        |
| Icon         | `FoxIcon`         | 1    | planned | planned             | planned                | Sign-in        |
| LtrText      | `FoxLtrText`      | 1    | planned | planned             | planned                | Sign-in        |
| TextField    | `FoxTextField`    | 1    | planned | planned             | planned                | Sign-in        |
| CodeField    | `FoxCodeField`    | 1    | planned | planned             | planned                | Sign-in        |
| Card         | `FoxCard`         | 1    | planned | planned             | planned                | Sign-in        |
| Row          | `FoxRow`          | 1    | planned | planned             | planned                | Sign-in        |
| TopBar       | `FoxTopBar`       | 1    | planned | planned             | planned                | Sign-in        |
| Sheet        | `FoxSheet`        | 1    | planned | planned             | planned                | Sign-in        |
| Dialog       | `FoxDialog`       | 1    | planned | planned             | planned                | Sign-in        |
| Banner       | `FoxBanner`       | 1    | planned | planned             | planned                | Sign-in        |
| Snackbar     | `FoxSnackbar`     | 1    | planned | planned             | planned                | Sign-in        |
| StateView    | `FoxStateView`    | 1    | planned | planned             | planned                | Sign-in        |
| Skeleton     | `FoxSkeleton`     | 1    | planned | planned             | planned                | Sign-in        |
| Badge        | `FoxBadge`        | 1    | planned | planned             | planned                | Sign-in        |
| TextAction   | `FoxTextAction`   | 1    | planned | planned             | planned                | Sign-in        |
| Chip         | `FoxChip`         | 2    | planned | planned             | planned                | Customer order |
| Stepper      | `FoxStepper`      | 2    | planned | planned             | —                      | Customer order |
| Checkbox     | `FoxCheckbox`     | 2    | planned | planned             | planned                | Customer order |
| Radio        | `FoxRadio`        | 2    | planned | planned             | planned                | Customer order |
| Tabs         | `FoxTabs`         | 2    | planned | planned             | planned                | Customer order |
| BottomNav    | `FoxBottomNav`    | 3    | planned | planned             | —                      | Restaurant     |
| Countdown    | `FoxCountdown`    | 3    | planned | planned             | planned                | Restaurant     |
| StageTag     | `FoxStageTag`     | 3    | planned | planned             | planned                | Restaurant     |
| Switch       | `FoxSwitch`       | 4    | planned | planned             | planned                | Captain        |
| StepProgress | `FoxStepProgress` | 4    | planned | planned             | planned                | Captain        |
| Table        | —                 | 6    | planned | —                   | planned                | Admin          |
| SideNav      | —                 | 6    | planned | —                   | planned                | Admin          |
| Popover      | —                 | 6    | planned | —                   | planned                | Admin          |

## Surface

Each stays in its app until a second app needs it.

| Component                              | App        | Wave |
| -------------------------------------- | ---------- | ---- |
| Bead nav                               | customer   | 2    |
| Restaurant card                        | customer   | 2    |
| Option groups                          | customer   | 2    |
| Review sheet                           | customer   | 2    |
| Order card, board                      | restaurant | 3    |
| Ring takeover                          | restaurant | 3    |
| Slide-to-confirm                       | captain    | 4    |
| Step sheet, order top card, offer card | captain    | 4    |
| Held «طوارئ»                           | captain    | 4    |
| Map tracker                            | customer   | 5    |
| Alert card, queue, tray                | admin      | 6    |
| Order panel, board columns             | admin      | 6    |
| Money preview                          | admin      | 7    |

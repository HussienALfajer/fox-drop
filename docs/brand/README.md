# FOX DROP brand files

The logo, the app icon and the logo's rules, from the owner's identity pack (V1.1, 2026-11-21). Every file is an SVG source: a PNG at any size is made from it where it is needed and is not kept here. The pack's boards and PNG files left the repository on 2026-12-23; Git history holds them.

| File                                                   | What                                                                                                                                                         |
| ------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `logo/lockups/lockup-<layout>-<script>.svg`            | The four lockups: horizontal and vertical, Arabic and Latin, for a light ground                                                                              |
| `logo/mark/mark-orange.svg`, `-blue`, `-ivory`         | The fox mark in one colour. The fox itself is transparent and shows what is behind it                                                                        |
| `logo/mark/mark-<pin>-on-<fox>-drop.svg`               | The mark with a solid fox, for a photo or a map: `orange-on-ivory`, `blue-on-ivory` and `ivory-on-blue`. The first colour is the pin's, the second the fox's |
| `app-icon/svg/app-icon-white-fox-on-orange-square.svg` | The app icon. Each system cuts its own corners; the single-colour version is the same fox, recoloured                                                        |

The six mark files share one frame that touches the drawing, so one replaces another in place, and a width set on the file is the mark's own width.

## The logo's rules

- The lockups are used unchanged: never rotated, stretched or given a shadow or an effect.
- The mark is at least 24 px wide and the horizontal lockup at least 120 px wide.
- The space kept free on every side is about half the mark's width, as the pack draws it.
- No lockup works on a coloured ground yet: the mark disappears on the orange, and the name on the blue.

## What is settled

- **The logo's colours:** orange `#FF6E31` and blue `#03428E`, with ivory `#FFFAED` for the light mark. They are the logo's: the interface's colours and their roles are chosen with the visual direction ([design method](../process/design-method.md)).
- **The typeface:** CoFo Sans Pro Arabic, which holds the Latin letters and the digits too. The owner holds its licence. The font files never enter this public repository: they are in the private `fox-drop-fonts`.

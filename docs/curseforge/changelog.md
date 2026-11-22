# CurseForge — Changelog (per-file)

> Se pega en la caja **Changelog** al subir el archivo. **En inglés.** Se REESCRIBE en cada
> subida: solo el texto de ESTA subida, desde la última versión PUBLICADA (plantilla y reglas:
> AddonTemplate `templates/curseforge/changelog_TEMPLATE.md`). No es `CHANGELOG.md`.

---

## v0.2.0-beta.1 — New History and Scarlet Monastery wings

- History redesigned: fewer columns (time of day, dungeon with difficulty and wing, run time,
  difference to your record, group, character) and runs grouped by day (Today, Yesterday, date).
- Click a run to open its detail in the middle of the window: time and record, deaths, the group
  with role and class, XP and the level you reached, gold, reputation and each boss against your
  record. "Previous" and "Next" walk the list without closing it.
- The detail lists everyone who was in the group during the run (a swap mid-run shows 6) and how
  many of the run's bosses each one killed with you ("2/3"). Runs saved before this version only
  show the group's names.
- Unfinished runs are hidden unless you tick "Show unfinished".
- Scarlet Monastery: each wing is now its own run, with its own record and history; before, the run
  waited for all 7 bosses and never ended.

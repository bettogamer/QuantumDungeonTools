# 28 — Scarlet Monastery: separar la run por alas (2026-11-21)

Investigación (addon-scout) tras una run real del owner: entró en un ala, el tracker enseñó todos
los jefes del Monasterio, en el ala solo había 2; salió, otra ala, también 2. La run nunca terminó.

## Causa

- Scarlet = instanceID **189** para las 4 alas, **un solo lockout con 7 jefes** y una sola copia.
  Medido en SavedVariables (`QuantumDungeonTools.lua:5193`):
  `Scarlet Monastery|Normal|id=189|k=0/7|list=true|Interrogator Vishas, Houndmaster Loksey, Herod,
  High Inquisitor Fairbanks, Bloodmage Thalnos, Arcanist Doan, High Inquisitor Whitemane`.
- Misma run: Vishas @99 s, Thalnos @495 s (k=2/7), luego Loksey (k=3/7): Graveyard y Library en
  la MISMA run → el zoneUID del castGUID no distingue alas (inferido, sin medir directo).
- `Run:_checkFinished` exige `killedCount() == total()` sobre los 7 (`Run.lua:186-195`) → con
  solo 2 jefes por ala la run no acaba nunca.

## Jefes y rares por ala

Fuentes: NaowhForever `Data/Dungeons/ScarletMonastery*.lua`, FDJ `Data/RunLogEncounters.lua:174-184`.

| Ala | Jefes (encounterID) | Sin encounter (no cuentan) |
|---|---|---|
| Graveyard | Interrogator Vishas 444, Bloodmage Thalnos 2779 (Naowh) / 445 (FDJ) | rares Azshir the Sleepless (npc 6490), Fallen Champion (6488), Ironspine (6489); Scorn (14693, opcional, evento) |
| Library | Houndmaster Loksey 446, Arcanist Doan 447 | — |
| Armory | Herod 448 | — |
| Cathedral | High Inquisitor Fairbanks 449, High Inquisitor Whitemane 450 | Scarlet Commander Mograine (npc 3976) |

- Coincide con `DungeonData.lua:187-201`. Rares/Scorn/Mograine faltan porque el generador salta
  jefes sin `encounters` (`scripts/gen-dungeons.lua:67`) y el lockout tampoco los lista.

## Detección de ala (cómo lo hacen las referencias)

- **FDJ** `Systems/ScarletWing.lua` (`ResolveScarletWing` :179-235): uiMap 302-305 → nombre de
  mapa → subzona; luego ala ya elegida en la visita; luego **puerta** (posición FUERA muestreada
  cada 0,3 s, la última antes de entrar; radio 0,0025; solo 2 puertas fijas medidas en mapa 1420
  :36-39, las 4 están en fila a ~0,007). 2.0.32 añade firma de trash por npcID (21 mobs,
  `RunLogWings.lua:45-72`). Un kill de jefe fija el ala. Admite (:1-2, :24-27) que dentro nada
  distingue alas en algunos clientes (entró en Cathedral y decía Graveyard).
- **Naowh**: uiMap → subzona → última ala; para runs, el **primer ENCOUNTER_END** fija el ala
  (`Runs.lua:134-149`) y la run acaba con los jefes de ESA ala (`Runs.lua:112-132`). No usa lockout.

Viable en QDT (GUID/UnitName de criaturas secretos dentro):
- ENCOUNTER_START/END encounterID → `Dungeons.forEncounter(id).dungeon` ya da la clave del ala. **Sí.**
- Diff del lockout (qué nombre pasa a killed) → `Dungeons.find(189, name).dungeon`. **Sí**, cubre /reload.
- Puerta (posición fuera, público). **Sí**, pero faltan medir las 4.
- Subzona/uiMap dentro: sin medir en Scarlet (en Ruins fueron nil/""). Trash por npcID: **no**.

## Bugs que documenta FDJ (mismo problema de fondo)

`TRACKER-WING-FIX.md` (2.0.31) y `SCARLET-TRACKER-FIX.md` (2.0.32): ala sin resolver corregida
tras el 1er kill; una vez confirmada no cambia por nombre de sala; un kill de otra ala cierra la
run y abre otra; «la última/por defecto no es prueba»; si lo primero es compartido, run genérica
hasta resolver, conservando el timestamp.

## Propuesta para QDT

1. `Run.wing` (nil hasta conocerse) y filtrar la lista del lockout por ala antes de `setBosses`
   (`Tracker.lua:98-114`).
2. Fijar ala por, en orden de certeza: encounterID del primer jefe / diff del lockout (cierto) >
   puerta (probable). Lo cierto corrige lo probable.
3. Sin ala: mostrar «Scarlet Monastery» sin X/Y y no terminar la run.
4. `lockoutWasReset` (`Run.lua:273`) sigue comparando la lista COMPLETA.
5. Kill de otra ala en la misma copia: cerrar la run del ala anterior y abrir otra (Hourly sigue
   por copia).

Contras: antes del primer jefe el ala es solo probable; rares/Mograine fuera de X/Y (decisión
2026-11-13); los tiempos pasan a ser por ala (cambia el modelo de run → decisión del owner).

## Implementado (owner 2026-11-21: «una run por ala», usar coordenadas)

- `core/Wings.lua`: puertas (semillas de FDJ: Library y Graveyard en mapa 1420) + aprendizaje
  (`db.instanceTracker.doors[189][ala]`, media de las últimas 5 entradas); radio 0,005; muestra
  fuera válida 60 s.
- `core/Dungeons.lua`: `hasWings`, y respaldo por posición en el lockout (`LOCKOUT_ORDER[189]`,
  solo con 7 entradas) para clientes no ingleses.
- `core/Run.lua`: `wing`/`wingSure`/`instanceName`/`entryPos`; `setWing`; `setBosses` filtra al
  ala; sin ala en una mazmorra con alas la run no termina; `lockKilled` sigue sobre la lista entera.
- `Records.key`/`trashKey`/`History.dungeonKey`: `189:<ala>`.
- `wow/Tracker.lua`: muestreo fuera cada 0,5 s; al entrar, puerta → ala probable (otra puerta que
  la de la run = run nueva, aunque no esté aprendida); `ENCOUNTER_START/END` → ala segura,
  aprende la puerta; jefe de otra ala con ala segura = run nueva (misma copia, no cuenta entrada).
  El reset compara `instanceName`.
- Tests: `tests/modules/InstanceTracker/Wings_spec.lua`, `tests/wow/Tracker_spec.lua` (alas).

## Pendiente de medir in-game

- Dentro de cada ala: `GetSubZoneText`, `GetMinimapZoneText`, `GetRealZoneText`,
  `C_Map.GetBestMapForUnit` (FDJ `/dj where` lo imprime, `ScarletWing.lua:319-356`).
- Posición fuera (mapa 1420) de las 4 puertas.
- zoneUID del castGUID en cada ala (se espera igual).
- ¿Aparecen rares/Scorn/Mograine en el lockout tras matarlos? ¿Marca `isKilled` en Normal?
- encounterID real de Thalnos (2779 o 445).

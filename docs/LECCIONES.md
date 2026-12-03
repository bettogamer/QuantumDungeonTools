# Lecciones — QuantumDungeonTools

> Bugs reales ya pagados y su patrón correcto. **Esta es la casa de las lecciones**: AGENTS.md
> solo lleva un puntero y las ≤10 reglas que muerden en cada sesión (doc 04 §AGENTS.md, «Techo y
> poda»). Un archivo propio puede crecer sin romper el techo de AGENTS.md; lo que no puede es
> convertirse en un diario.

<!-- Criterio de entrada: la lección REUSABLE (morderá otra vez en otro sitio). El gotcha de una
     fase concreta se queda en su plan de hito. Una lección = una entrada; si ya existe, se
     AMPLÍA con el nuevo caso, no se duplica. Taint/secret values de 12.0+: además se documentan
     en la regla global de ~/.claude/CLAUDE.md ("Casos conocidos"). -->

## Índice

| Ancla | Una línea | Fecha |
|-------|-----------|-------|
| [wow-tamano-fuente-caja-de-linea](#wow-tamano-fuente-caja-de-linea) | el texto sale ~7 % más grande que en el diseño | 2026-11-13 |
| [craft-tooltip-lines-posicionales](#craft-tooltip-lines-posicionales) | tooltip de Craft vacío (cuadro diminuto) | 2026-11-13 |
| [forever-dificultad-vacia-al-entrar](#forever-dificultad-vacia-al-entrar) | /reload dentro de la mazmorra pierde las kills | 2026-11-13 |
| [ellesmere-recoge-botones-del-minimapa](#ellesmere-recoge-botones-del-minimapa) | botón propio sobre el minimapa desaparece con EllesmereUI | 2026-11-16 |
| [copia-solo-cambia-tras-pantalla-de-carga](#copia-solo-cambia-tras-pantalla-de-carga) | la run se reinicia sin parar y marca 481/10 instancias | 2026-11-20 |
| [ping-localizado](#ping-localizado) | el ping al jefe no hace nada con el juego en español | 2026-11-20 |

---

## wow-tamano-fuente-caja-de-linea

- **Síntoma:** con los mismos px que el lienzo de diseño, el texto in-game sale más grande en
  proporción a barras y marcos (la fila de totales se salía por la izquierda de la barra).
- **Causa (confirmada in-game 2026-11-13: con ×0.932 reloj/barra = 0.32, igual que el artboard):** CSS dimensiona por el
  em (upem = 1000) y WoW ajusta la caja de línea (hhea ascender + |descender| = 740 + 192 = 932 en
  BettoGeo) a la altura pedida → glifos ×1000/932.
- **Patrón correcto:** los tamaños de fuente se quedan como en el diseño (owner: bajarlos «se
  sale del diseño») y la GEOMETRÍA crece en la misma proporción: `Style.GEO = 1000/932` multiplica
  todo `Style.SIZE` (ancho, alturas de barra, huecos). Encoger la fuente ×0.932 también cuadraba
  las proporciones, pero el owner lo rechazó. Otra fuente = recalcular con sus métricas
  (`head.unitsPerEm`, `hhea`).
- **Cómo se comprueba:** captura in-game junto al artboard: el reloj y las barras guardan la
  misma proporción.
- **Origen:** M1 F4b, revisión visual del owner contra el artboard Main.

## craft-tooltip-lines-posicionales

- **Síntoma:** al pasar el ratón sale un cuadro diminuto vacío (solo el borde y el padding).
- **Causa:** `Craft.Tooltip` lee el texto de cada línea por POSICIÓN (`spec[1]`, `spec[2]`,
  `libs/Craft/components/Tooltip.lua` `_layoutLines`); `{ left = ..., right = ... }` no pinta nada
  y no da error. Los colores sí van por clave (`leftColor`, `rightColor`, `separator`).
- **Patrón correcto:** `{ "Izquierda", "Derecha", leftColor = c1, rightColor = c2 }`.
- **Cómo se comprueba:** `grep -n "{ left =" QuantumDungeonTools/` no debe encontrar nada.
- **Origen:** M1 F4b (tooltip Detalle); el tooltip del modo compacto tenía el mismo fallo desde F2.

## texturas-dentro-de-fontstring-anclado

- **Síntoma:** una línea anclada a la derecha se sale ~11 px del borde del widget.
- **Causa:** con texturas inline (`|T...|t`, p. ej. espaciadores) en mitad del texto,
  `GetStringWidth` (y el ancho automático del FontString) sale corto; el ancla RIGHT se respeta
  pero el texto pintado desborda.
- **Patrón correcto:** separar en FontStrings sueltos encadenados con `chain` y un gap del token
  (`S.infoSep`); texturas inline solo donde ya se compensa la medida (monedas: tamaño fijo +
  espacio de cierre).
- **Cómo se comprueba:** captura in-game; el borde derecho de cada fila debe coincidir con el del reloj.
- **Origen:** M1, cotejo docs/15 (separador `·` de la línea de info), 2026-11-13.

## forever-dificultad-vacia-al-entrar

- **Síntoma:** tras un `/reload` dentro de la mazmorra la run vuelve a 0 y el reloj se reinicia; lo
  matado antes del reload desaparece (Deadmines, Normal).
- **Causa:** en el primer `PLAYER_ENTERING_WORLD` al entrar, `GetInstanceInfo` devolvió la
  dificultad VACÍA (`""`); tras el reload ya decía `"Normal"`, y `Run:canResume` exigía la misma
  dificultad → run nueva. Visto en la traza `QDT_RUN` del registro pasivo (`Deadmines||id=36` →
  `Deadmines|Normal|id=36`).
- **Patrón correcto:** un dato de `GetInstanceInfo` leído al entrar puede faltar: rellenarlo
  después (`Run:fillDifficulty` en `CheckZone`/`Refresh`, y recargar el récord, que va por
  dificultad) y no compararlo cuando falta en cualquiera de los dos lados.
- **Cómo se comprueba:** entrar, matar un jefe, `/reload`: la kill y el reloj siguen.
- **Origen:** M1, run del owner en Deadmines (2026-11-13).

## minimapa-grande-sin-terreno-bajo-tierra

- **Síntoma:** con el lens abierto, en cuevas y en Undercity solo se ven las marcas del minimapa
  (grupo, pings); el terreno no se pinta.
- **Causa:** la **opacidad**. Con el `Minimap` por debajo de alfa 1 el motor no pinta el terreno
  bajo tierra (WMO; `IsIndoors()` da false en Undercity). Al 100 % siempre funcionó; al 55 % o
  40 % nunca (owner, 2026-11-16). Una primera teoría (cambios de tamaño, zoom y máscara en el
  mismo fotograma) se «verificó» con la opacidad al 100 % y era falsa.
- **Patrón correcto:** el terreno de un nivel de zoom solo se carga si ese nivel se alcanza con
  el `Minimap` OPACO. Repintado (`flash` en `wow/Lens.lua`): alfa 1, salto de zoom a un nivel
  vecino y vuelta, y de nuevo la opacidad elegida. Un destello sin salto de zoom basta solo si el
  nivel ya se cargó antes al 100 % (sin «zoom extra»); con «zoom extra» no (owner, 2026-11-17).
  Se lanza al asentarse el lens, en `ZONE_CHANGED*`/`MINIMAP_UPDATE_ZOOM` y tras cada `SetZoom`
  ajeno (rueda, EllesmereUI; los propios se ignoran con `writing`). Al cerrar, el minimapa
  normal da el mismo salto (`nudgeRestored`). El salto de zoom se nota (parpadea aun volviendo
  en el siguiente fotograma), así que solo se usa tras un `SetZoom` ajeno; al abrir y en cambios
  de zona basta el destello, porque el owner QUITÓ «zoom extra al activarla» (2026-11-17).
- **Límite conocido:** entrar bajo tierra **con el lens ya abierto** y opacidad < 100 % lo deja
  en blanco, y **no hay señal para detectarlo**: en la puerta de Undercity no llega ningún
  `ZONE_CHANGED*` ni cambian `IsIndoors`/`IsOutdoors`, `GetSubZoneText`, `GetZoneText`,
  `GetRealZoneText`, `GetMinimapZoneText`, `C_Map.GetBestMapForUnit` ni la instancia de
  `UnitPosition` (sonda a 2 Hz, medido). Repetir el salto con alfa 1 en `ZONE_CHANGED_INDOORS`
  tampoco pinta; solo reabrir el lens. Decisión del owner: la pista del slider de opacidad avisa
  («reábrela»). No reintentar sondas de zona para esto.
- **Señal encontrada (`/qdt check door`, 2026-11-17):** en la puerta de Undercity la ÚNICA señal
  es `MINIMAP_UPDATE_ZOOM`, y en ese mismo fotograma el MOTOR cambia el zoom solo (2 → 0, el
  zoom interior; radio de vista 166,7 → 150 yd) aunque `IsIndoors` siga en false. El lens ya
  destellaba ahí, pero sin salto de zoom: el nivel nuevo se alcanzó translúcido y no carga. Ahora
  ese evento lanza `flash` CON salto. **Pendiente:** confirmarlo in-game (lens abierto al 40 %,
  cruzar la puerta) y, si pinta, quitar el aviso «reábrela» del slider.
- **Origen:** M2, pruebas del owner (2026-11-16).

## ellesmere-recoge-botones-del-minimapa

- **Síntoma:** la lupa del lens (un `Button` hijo del `Minimap`) desaparece bajo EllesmereUI.
- **Causa:** `EUI_Minimap_Buttons.lua` `GatherMinimapButtons` recoge todo hijo directo del
  `Minimap` que sea `Button`, con nombre que no acabe en dígitos y ancho ≥ 20, y lo esconde
  (`Hide` + `SetAlpha(0)` + hook a `Show`). Re-escanea en cada `ADDON_LOADED`. No hay lista de
  exclusión pública.
- **Patrón correcto:** un botón propio sobre el minimapa NO es hijo del `Minimap`: padre
  `UIParent`, anclado con `SetPoint` al `Minimap`, su strata y nivel + 10, y ocultarlo/mostrarlo
  con hooks `OnHide`/`OnShow` del `Minimap` (`MinimapLens/wow/Triggers.lua`).
- **Origen:** M2, prueba del owner (2026-11-16).

## copia-solo-cambia-tras-pantalla-de-carga

- **Síntoma:** en Excavation Site: Wetlands (2998) la run «se reinicia sin parar» y el contador
  por hora marca 481/10 con aviso continuo (reporte de un usuario en CurseForge).
- **Causa:** `_onCast` trataba CUALQUIER castGUID con otro zoneUID como «otra copia»: cerraba
  la run, abría otra y anotaba una entrada. Si en esa mazmorra el zoneUID del castGUID cambia
  dentro de la misma estancia, cada hechizo es un reset más una entrada (`Hourly` solo
  deduplica copias ya vistas). Además `ZONE_CHANGED_NEW_AREA` podía abrir runs y anotar
  entradas sin `copy`, que nunca se deduplican. Sin medir in-game cuál de las dos causas era.
- **Patrón correcto:** la copia solo puede cambiar tras una pantalla de carga. Solo el primer
  cast útil después de `PLAYER_ENTERING_WORLD` decide la copia (`copyCheck`). Otro zoneUID más
  tarde en la misma estancia marca la mazmorra en `db.unstableCopy` y desde entonces su castGUID
  se ignora. `ZONE_CHANGED_NEW_AREA` solo pausa o reanuda la run; nunca la crea ni cuenta.
- **Cómo se comprueba:** `tests/wow/Tracker_spec.lua`. In-game: run en Excavation Site con
  `/qdt check f1`, mirando si el zoneUID de los castGUIDs cambia y si el contador queda en 1.
- **Origen:** reporte en CurseForge sobre 0.1.0-beta.3 (2026-11-20).

## ping-localizado

- **Síntoma:** clic en un jefe del widget: en inglés hace ping, con el juego en español no pasa
  nada (reporte de jugadores, 2026-11-20).
- **Causa:** `/ping` y su tipo están localizados. En esES `SLASH_PING1` y `SLASH_PING2` son
  `/aviso`, así que `/ping` es un comando desconocido. En esMX `/ping` existe, pero el handler
  (`SLASH_COMMAND.PING`, `Blizzard_ChatFrameBase/Mainline/SlashCommandsOverrides.lua`, rama
  live) compara el tipo con `PING_TYPE_ATTACK` = «Atacar», no con «attack». Los otros comandos
  de la macro (`/cleartarget`, `/targetexact`, `/targetlasttarget`, `/tm`) tienen su nombre
  inglés en las GlobalStrings de esES/esMX, pero eso depende de cada idioma: no está garantizado.
- **Patrón correcto:** construir la macro con las globales del cliente (`SLASH_PING1`,
  `PING_TYPE_ATTACK`), guardadas con `issecretvalue`, y usar las inglesas solo de fallback
  (`View.pingMacro(name, command, attack)`). El tipo también admite el alias `"1"` (Attack),
  sacado de un resumen del código de Blizzard y sin verificar in-game.
- **Cómo se comprueba:** cliente esES o esMX, clic en un jefe vivo de la lista: hace ping.
  Fuentes: GlobalStrings esES/esMX de `Ketho/BlizzardInterfaceResources` (retail; las de Forever
  no se han comprobado).
- **Origen:** reporte de jugadores con el cliente en español (2026-11-20).

## bloqueo-cuenta-encuentros-de-la-otra-faccion

- **Síntoma:** en Uldaman el widget decía «Jefes 6/8» con «The Lost Dwarves» muerto a los 4:22
  sin haberlo peleado; Naowh Forever enseñaba 7 jefes.
- **Causa:** la lista del bloqueo (`GetInstanceLockTimeRemainingEncounter`) trae encuentros que
  la fuente de datos (NF) no tiene. Baelog, Eric y Olaf (encounter 548) son amistosos para la
  Alianza y el juego los da por muertos sin pelea. Un nombre desconocido se contaba como jefe.
- **Patrón correcto:** añadir el encuentro en la tabla `MISSING` de `scripts/gen-dungeons.lua`
  con `kind = "optional"` (lista sí, cuenta no) y su sitio en la ruta.
- **Ojo:** regenerar `DungeonData.lua` entero trae también cambios de la fuente de NF (Dire Maul
  partida en alas, 2026-12-02): revisarlos antes de aceptar la regeneración completa.
- **Origen:** run de Uldaman del owner (2026-12-02), commit `c7cfe6a`.

<!-- Divergencias CONSCIENTES del estándar (hallazgo de /check-conformance declarado deuda)
     también viven aquí, con motivo y con lo que se hace en su lugar. -->

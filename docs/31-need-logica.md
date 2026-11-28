# 31 - Need (PXY v0.9.12): análisis de la lógica

Addon de terceros, estudiado como **referencia**. Ruta: `F:\Games\World of Warcraft\_forever_\Interface\AddOns\Need\`.
Todas las referencias `archivo:línea` son del código leído (Rolls/Upgrade/Price/Keys completos; Gamepad y History
parcialmente: de Gamepad solo cabecera y notice; de History solo cabecera/modelo de líneas, no el dibujado).
Panel/Options/Theme/Locale NO analizados a fondo (otro agente).

**Licencia:** no hay archivo LICENSE ni cabecera de licencia en ningún .lua/.toc de Need. Por defecto, todos los derechos
reservados -> **no copiar literal**. Need declara que el código de ForeverLevelingBiS es "All Rights Reserved" y Pawn
"CC BY-NC-ND" y por eso solo los *consulta en runtime* sin copiar números (`Upgrade.lua:512-514`, `592-595`): es el mismo criterio que debemos seguir.

## 1. Qué hace cada archivo

| Archivo | Líneas | Función |
|---|---|---|
| `Need.toc` | 28 | Interface 16001, SavedVariables `NeedDB`, OptionalDeps `EllesmereUI, ForeverLevelingBiS`. Orden de carga: Locale*, Theme, Rolls, Price, Upgrade, Panel, History, Keys, Options, Gamepad. |
| `Rolls.lua` | 1223 | Núcleo. Modelo de "drops" (ítems en tirada), lectura de `C_LootHistory` + fallback por chat, registro de victorias y log de tiradas por run, previews/demo, compartir resultado, trace de depuración, filtro de chat. |
| `Price.lua` | 318 | Etiqueta BOE y precio de subasta bajo el ítem, leyendo la API pública de addons de subasta ya instalados. Con caché. |
| `Upgrade.lua` | 908 | "Upgrade %" (BETA, off por defecto): estima cuánto mejora el ítem a cada miembro del grupo. Inspecciona a los demás, puntúa con pesos de stats. |
| `History.lua` | 780 | Ventana "libro": lista de las tiradas terminadas del run, agrupadas por jefe, con plegado, búsqueda y scroll propio. Solo lee `N.Log()`. |
| `Keys.lua` | 145 | Atajos de teclado (acciones de Bindings.xml) y utilidades para asignarlos desde la página de opciones. |
| `Gamepad.lua` | 336 | Soporte de mando (Gamepad UI de Forever, beta): rescan de SmartNavigation, saltos entre ventanas de prueba, aviso de novedad. |
| `Bindings.xml` | 14 | 4 bindings en categoría ADDONS (ver §5). |

## 2. Eventos y APIs; cómo reconstruye elecciones, tiradas y ganador

**Eventos** (`Rolls.lua:1199`): `START_LOOT_ROLL`, `CANCEL_LOOT_ROLL`, `CANCEL_ALL_LOOT_ROLLS`, `LOOT_HISTORY_UPDATE_DROP`,
`CHAT_MSG_LOOT`, `PLAYER_ENTERING_WORLD`. Todos registrados con `pcall(events.RegisterEvent, ...)`. Más `INSPECT_READY`,
`UNIT_INVENTORY_CHANGED` (`Upgrade.lua:891-893`), `AUCTION_HOUSE_CLOSED` (`Price.lua:313`), `UPDATE_BINDINGS` (`Keys.lua:141`),
`CVAR_UPDATE`/`PLAYER_REGEN_ENABLED` (`Gamepad.lua:291,313-314`).

**Fuente primaria = `C_LootHistory`** (`Rolls.lua:6-8`), no el chat:
- `GetAllEncounterInfos()` -> lista de encuentros; `GetSortedDropsForEncounter(enc)` -> drops; `GetSortedInfoForDrop(enc,key)`;
  `GetInfoForEncounter(enc)` (nombre del jefe, `.encounterName`) (`Rolls.lua:399-415`, `430-448`, `217-227`).
- Campos de `info`: `itemHyperlink`, `lootListKey`, `rollInfos[]`, `winner{playerName,playerClass,isSelf}`, `allPassed`,
  `playerRollState` (solo en trace) (`Rolls.lua:339-396`, `1133-1157`).
- Campos de cada `rollInfo`: `playerName`, `playerClass`, `playerGUID`, `state`, `roll`, `isWinner`, `isSelf` (`Rolls.lua:350-370`).
- Estados con `Enum.EncounterLootDropRollState`: NeedMainSpec=0, NeedOffSpec=1, Transmog=2, Greed=3, Pass=5; el resto = "waiting" (`Rolls.lua:316-333`). Distingue Need main/off spec.
- El evento `LOOT_HISTORY_UPDATE_DROP(encounterID, lootListKey)` dispara `OnHistoryDrop` -> re-lee el drop entero y rehace la lista (`Rolls.lua:430-448`).

**Ventana de tirada de Blizzard:** `START_LOOT_ROLL(rollID, rollTime ms)` -> `GetLootRollItemLink`, `GetLootRollItemInfo` (icono, calidad, bindOnPickUp), `GetLootRollTimeLeft` (`Rolls.lua:453-489`).
`CANCEL_LOOT_ROLL`/`CANCEL_ALL_LOOT_ROLLS` solo marcan `drop.open=false` (para saber si la ventana nativa sigue). Tras `/reload`, `GetActiveLootRollIDs()` en `PLAYER_ENTERING_WORLD` re-engancha tiradas abiertas (`Rolls.lua:1217-1220`).

**Enlace tirada <-> history:** una tirada nueva (`OnStartRoll`) crea un drop y busca en el history un drop *no terminado y no
enlazado* con el mismo itemID (`BindFromHistory`, `Rolls.lua:418-428`); si llega primero el evento del history, `findOpen`
busca el drop sin `enc` (`Rolls.lua:439`). Clave de enlace: `(encounterID, lootListKey)`. Mismo itemID dos veces a la vez = heurística "el más antiguo sin enlazar".

**Fallback por chat** (`CHAT_MSG_LOOT`), solo si el history no tiene el ítem o no devuelve rollInfos legibles (`chatCanFill`, `Rolls.lua:657-659`):
- Los patrones se **derivan de GlobalStrings del cliente** (en el idioma del jugador): `LOOT_ROLL_YOU_WON`, `LOOT_ROLL_WON`,
  `LOOT_ROLL_ALL_PASSED`, `LOOT_ROLL_ROLLED_NEED[_ROLE_BONUS]`, `_TRANSMOG`, `_GREED`, `_DE`, `LOOT_ROLL_NEED[_SELF]`, `LOOT_ROLL_GREED[_SELF]`,
  `LOOT_ROLL_TRANSMOG[_SELF]`, `LOOT_ROLL_DISENCHANT[_SELF]`, `LOOT_ROLL_PASSED[_SELF][_AUTO][_FEMALE]`, `LOOT_ROLL_LOST_ROLL` (`Rolls.lua:575-599`). Con textos ingleses de respaldo.
- `N.ChatPattern` (`Rolls.lua:515-552`) convierte un format `%s/%d/%1$s` en patrón Lua con capturas y reordena posiciones; quita el prefijo `|HlootHistory:..|h[Loot]|h:` que Forever incluye en los formatos (`Rolls.lua:511`). Comprobado que un formato francés pone espacio antes de `:`.
- `N.ReadChat` devuelve `{kind, who, item, roll, mine}`; si en algún idioma ítem y jugador van invertidos, detecta cuál contiene `item:` y los intercambia (`Rolls.lua:611-627`).
- `ApplyChat` (`Rolls.lua:676-705`): crea/actualiza el jugador en el drop; un drop ya terminado solo acepta lo que le falta (nadie tira dos veces por el mismo ítem).
- Una opción oculta las líneas de elección/tirada del chat con `ChatFrameUtil.AddMessageEventFilter("CHAT_MSG_LOOT", ...)`; **deja pasar** "won" y "all passed" (`Rolls.lua:640-646,1187-1194`).
- "Tú": las líneas `*_SELF` marcan `mine=true` y usan el nombre cacheado (`MyName`) por si el nombre está oculto (`Rolls.lua:652`).

**Ganador:** `info.winner.playerName` o el `rollInfo.isWinner`; `allPassed` si todos pasan. `CheckDone` marca `done` en cuanto hay ganador o allPassed (`Rolls.lua:277-284`).
Ordenación de filas: ganador, luego Need < Transmog < Greed < Pass, por tirada descendente, por nombre (`Rolls.lua:292-312`).

**Nombres en Forever:** `UnitName` devuelve nombre y *apellido* (no reino): `N.UnitFullName` los une con `Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR` o espacio ("Vaal Kast") para coincidir con el history/chat (`Rolls.lua:80-93`). `PlainName` quita hyperlinks `|Hplayer:`, colores y la parte tras `-` (`Rolls.lua:71-78`). Lección útil: el cliente Forever usa nombre+apellido.

**Compartir:** botón que publica "X won [item] (Need 87)" por `INSTANCE_CHAT`/`RAID`/`PARTY` (nunca automático); comprueba `C_ChatInfo.InChatMessagingLockdown` y usa `pcall(send)` (`Rolls.lua:1084-1120`).

**Limitación vs. nuestro interés:** el modelo `drop` guarda en memoria y se descarta tras `LINGER` (2 s) o 300 s sin terminar (`Rolls.lua:133,719-739`).

## 3. Price.lua y Upgrade.lua

### Price.lua
- **No scrapea ni escanea la casa de subastas**; solo lee la API pública de addons de subasta ya instalados (`Price.lua:1-6`). Orden de prioridad; gana el primero con precio (`Price.lua:163-168`):
  1. **Auctioneer** `AucAdvanced.API.GetMarketValue(link)` (valor de mercado) + edad leyendo `GetScanStats` si `Auc-ScanData` está cargado; guarda la hora del último scan en `NeedDB.scans[realm|faction]` porque ese módulo no está siempre cargado (`Price.lua:39-83`).
  2. **AuctionMaster** `AuctionMaster.API.GetLowestPrice` / `GetDataAge` / `GetMarketPrice`.
  3. **Auctionator** `Auctionator.API.v1.GetAuctionPriceByItemLink("Need", link)` + `GetAuctionAgeByItemLink` (días, edad "gruesa").
  4. **TSM** `TSM_API.ToItemString` + `GetCustomPriceValue("DBMinBuyout"|"DBMarket", itemString)` (sin edad).
- No usa precio de vendedor. Caché por link: 60 s si hay precio, 5 s si no; reset a 200 entradas y en `AUCTION_HOUSE_CLOSED` (`Price.lua:18,179-205,313`).
- BOE: `info[14]` (bindType) de `C_Item.GetItemInfo`; 1=BoP, 2=BoE. No muestra precio de BoP (`Price.lua:268-276`). Fallback si el ítem no ha cargado: `drop.bop` del `GetLootRollItemInfo`.
- Dinero con las GlobalStrings `GOLD_AMOUNT_TEXTURE` etc., modo daltónico incluido (`Price.lua:212-245`). Edad en naranja si >= 7 días.

### Upgrade.lua (BETA)
- **Qué calcula:** `% = (puntuación nuevo - puntuación equipado) / equipado * 100`, por jugador del grupo; "new" si el hueco está vacío (`Upgrade.lua:740`, `729-739`). Verde/rojo/gris (`801-811`).
- **Puntuación** = suma de `stat * peso` más DPS de arma (offhand cuenta la mitad salvo que la fuente de pesos dé `ohdps`) (`356-382`). Stats vía `C_Item.GetItemStats` (claves `ITEM_MOD_*_SHORT`) (`83-94`, `335-345`). Los stats porcentuales (hit, crit) **no** cuentan (`46`).
- **Fuente de pesos, en orden** (`Up.Source`, `654-658`; `pickWeights`, `662-682`):
  1. **ForeverLevelingBiS** `ForeverLevelingBiS_API` (version >= 2): `GetWeights(class, spec, level, setup)`, `GetSpec()`, `OnChanged(cb)` para invalidar caché (`543-589`). Para el jugador propio usa el spec elegido en FLB.
  2. **Pawn**: lee `PawnCommon.Scales['"Classic":'..class..n].Values` (`618-651`), escalas integradas, nunca las del usuario.
  3. **Pesos propios** `Up.WEIGHTS` por clase/spec (tablas rough de leveling, `47-80`).
- **Spec ajeno:** Forever no da talentos, así que se infiere del rol de grupo (`UnitGroupRolesAssigned`) y, si no hay rol o la clase tiene varias ramas DPS, del equipo (¿más Int o Fue/Agi?, ¿dual wield?, ¿escudo?, ¿más heal que spell dmg?) (`446-509`).
- **Equipo ajeno:** inspección propia: `NotifyInspect` uno a uno, cada 1.5 s, fuera de combate, con `CanInspect` + `CheckInteractDistance(unit,1)`, sin ventana de Inspect abierta; espera 4 s; reintento a 30 s; equipo válido 600 s; relectura 0.5 s después y `ClearInspectPlayer` (`25-29`, `216-331`). `INSPECT_READY` también aprovecha inspecciones ajenas del propio jugador u otros addons. `UNIT_INVENTORY_CHANGED` marca `stale`.
- **¿Puede usarlo?** Tablas de armadura/arma por clase con nivel 40 para malla/placa (`399-442`). Ranuras que sustituye: `SLOTS_FOR`; anillos/trinkets = el peor; 2H = ambas manos (`385-392`, `699-727`).
- **Identidad del jugador:** GUID del `rollInfo.playerGUID` -> mapea a unit (`unitOf`) con tabla refrescada como máximo 1/s; si GUID oculto, por nombre (`123-151`, `756-767`).
- `/need score [item] [name]` explica el cálculo en chat (`827-854`); `Up.Status()` lista a quién ha inspeccionado (`857-883`).

## 4. History.lua y esquema de `NeedDB`

**History.lua no persiste nada propio**: es solo vista. Lee `N.Log()` (`History.lua:177`), que es `NeedDB.run.log` (`Rolls.lua:266-269`). Agrupa **por jefe** (`e.boss`), una cabecera por jefe consecutivo (sección nueva cuando cambia el jefe), plegable (tabla `folded` de claves débiles), con búsqueda por ítem/jugador/ganador (`180-209`). Sort interno: ganador, Need main (1) / off (+0.5), Transmog, Greed, Pass, tirada desc (`126-139`). Scroll propio por píxeles con barra (`632-648`, `735`). Modo "ejemplo" con `N:SampleLog()` (raid ficticia de 4 h).

**Esquema de `NeedDB`** (deducido; Options.lua solo grepeado):
```
NeedDB = {
  v = 2,                      -- versión de esquema (Options.lua:1284)
  -- ajustes: claves de N.DEFAULTS (Panel.lua:16): look, spot, size, details, chat, picked, spec, ah, boe,
  --          upgrades, linger, fun, listSize, opens, rightMin, combat, unfold
  pos = {point,x,y},          -- posición del panel (Panel.lua:505-507)
  notice, padNote, addonTip,  -- avisos únicos (Options/Gamepad)
  scans = { ["realm|faction"] = serverTime },   -- último scan Auctioneer (Price.lua:63-65)
  trace = { "t evento args ..." },              -- máx 80 (Rolls.lua:1126,1164)
  run = {
    instance = <instanceID>, name = "<nombre>",
    wins = { [playerName] = { link1, link2, ... } },   -- victorias del run
    log  = { {                                          -- máx 400 (LOG_MAX)
        t = time(), link, id, icon, q (calidad), boss, passed = bool,
        wn = ganador, wc = clase ganador, wme = true si eres tú,
        players = { { n, c(clase), k(kind), s(spec main/off), r(roll), w(ganador), me, st(state num) }, ... }
    } },
  },
}
```
**Retención:** SOLO un run (la instancia actual). `CheckRun` en `PLAYER_ENTERING_WORLD`: si `instanceID` cambia y el tipo no es "none", **se descarta** `NeedDB.run` y se crea uno vacío (`Rolls.lua:165-178`). Entrar/salir de la misma instancia (corpse run) no reinicia. Tope duro 400 entradas con `table.remove(r.log, 1)` (`259`). Los jugadores sin elección (WAITING) se omiten salvo ganador (`241`). **No hay histórico multi-instancia ni de 20 runs**: para nuestro Instance Tracker eso sería una diferencia (ellos guardan loot, no tiempo/XP).

**Detalle importante:** la entrada del log se rellena de nuevo si llegan tiradas tardías (`drop.logEntry`, `Rolls.lua:249-263`), de modo que no duplica.

## 5. Keys / Gamepad / Bindings

`Bindings.xml:2-12`: cuatro acciones en ADDONS (cabecera NEED): `NEED_HISTORY` (abre/cierra el libro), `NEED_LAST` (muestra/oculta las últimas tiradas), `NEED_FULL` (alterna listas completas siempre/al pasar), `NEED_OPTIONS` (ajustes). Todas llaman `Need.Hotkey(what)` (`Keys.lua:29-49`). Sin teclas por defecto (`Keys.lua:3`).
`Keys.lua`: asignación desde su página de opciones (clic en caja, pulsar tecla): `SetBinding`/`SaveBindings(GetCurrentBindingSet())` con rollback si falla; avisa si pisa otra acción; bloquea en combate (`InCombatLockdown`); ignora teclas meta con `IsKeyPressIgnoredForBinding`, `CreateKeyChordStringUsingMetaKeyState` (`51-137`). Los nombres `BINDING_NAME_*` son globals (`11-15`).
`Gamepad.lua` (solo con `InputUtil.IsGamepadUIEnabled()`): `SmartNavigation:RefreshButtonGroups` para que el stick alcance las ventanas de prueba, `SmartNavigation_AddJumpNavigationOverride` con `SMART_NAV_INPUT_DIRECTION` para saltos arriba/abajo/izq/der, paradas de la lista con `OnSmartNavSelect/Deselect`, `Settings.OpenToCategory` para abrir ajustes en el mando, aviso de novedad con `UISpecialFrames` para cerrar con Menú/Escape (`16-120,255-336`). Hook-wrap de `Panel:Refresh` (`329-335`). Todo tras `pcall`.

## 6. Taint / secret values

Es **un addon muy defensivo con secretos**, patrón uniforme:
- `readable(v)`: `if issecretvalue and issecretvalue(v) then return nil end` (`Rolls.lua:22-26`); `call(fn,...)`: `pcall` + readable de los dos primeros retornos (`29-35`). Toda API "secretable" se llama con `call(...)`. (Coincide con nuestra regla global: guard antes que cualquier test; además usa pcall = defensa en profundidad.)
- Lecturas de `C_LootHistory` y `rollInfos` pasan por `readable` campo a campo, incluida cada `rollInfo` completo (`Rolls.lua:340-392`, `1149`).
- **`UnitName` de unidades de grupo puede ser oculto en mazmorras/bandas de Forever** (`Rolls.lua:95-96`): por eso cachea `myName` (último nombre visible, o el que el history marca `isSelf`), y usa `isSelf` del history en vez de comparar nombres (`98-111`). Hallazgo que **coincide con nuestra lección de GUID/Name secretos en mazmorra** (CLAUDE global), pero aquí aplicado a unidades de *grupo*; los nombres del history sí llegan.
- `playerGUID` del history se acepta si es string legible; si el GUID de una unidad está oculto, el inspect se hace por token de unidad y el GUID se aprende de `INSPECT_READY` (`Upgrade.lua:206,262-293,295-309`).
- **`UnitGroupRolesAssigned` puede devolver secreto en Forever** (`Upgrade.lua:153-160`): si lo es en alguna unidad, apaga el Upgrade % para otros durante la instancia y avisa una vez (`checkRoles`, `162-198`). **Confirma en Forever la regla 12.1 de `UnitGroupRolesAssigned` condicional.**
- `GetInstanceInfo` se envuelve con `pcall` + `readable` (`Rolls.lua:167-168`).
- Trace de depuración escribe "?" para secretos (`Rolls.lua:1128-1131`).
- `N.ReadChat(line)`: comprueba `readable(line)` antes de `find` (`611-613`). `CHAT_MSG_LOOT` ya llega como string; ellos dicen en el comentario del filtro que "anything hidden from addons still shows" (`1183-1186`), es decir, el chat puede llegar oculto y el filtro no puede ocultarlo.
- Puntos que **podrían romper** (guards ausentes o parciales): `Upgrade.lua:305` compara `readable(call(UnitGUID,u)) == guid` (si es nil no rompe; correcto). `Rolls.lua:120` compara `N.UnitFullName(unit) == name` (nil-safe). No vi indexación de tablas con un posible secreto sin `readable` previo; la clase del jugador (`classOf`) pasa por `call` (`Rolls.lua:121`) así que `UnitClass` secreto -> nil -> color por defecto (no indexa `RAID_CLASS_COLORS` con secreto). En general, bien cubierto.
- **Lección nueva (Forever):** el `LOOT_HISTORY` (`C_LootHistory`) **sí entrega nombres, GUID, clase y tiradas de todo el grupo** aunque el `UnitName` de las unidades pueda estar oculto: es una vía fiable de identidad de jugadores sin pasar por `Unit*`. A verificar in-game por nuestra parte (no medido por mí).

## 7. Calidad del código y patrones reutilizables

**Calidad:** alta. Defensivo, comentarios útiles ("por qué"), nombres claros, caches con TTL, tolerante a clientes sin una API (`type(fn)=="function"` por todas partes), tests (comentan "as in the tests"; hay modo `/need test`). Un único namespace global `Need`. Mucho `pcall` que oculta errores reales (coste: depurar). Archivos grandes (Rolls 1223 líneas mezcla modelo, chat, demo y trace).

**Patrones/trucos reutilizables (como idea, no literal):**
1. `readable()`/`call()` como único punto de entrada a APIs secretables.
2. **Patrones de chat derivados de GlobalStrings** del cliente en vez de regex fijos en inglés: robusto a localización y a los prefijos `|HlootHistory:` de Forever; con reordenación de `%1$s`.
3. Doble fuente: history estructurado primero, chat como respaldo, unidos por `(encounterID, lootListKey)` o itemID.
4. Trace circular persistido en SavedVariables para depurar un caso real tras `/reload` (`NeedDB.trace`, 80 entradas).
5. `GetActiveLootRollIDs()` en `PLAYER_ENTERING_WORLD` para reanudar tras reload.
6. Run keyed por instanceID; el log se rellena de nuevo si llegan datos tardíos.
7. Integración opcional con otros addons sin dependencia dura: `OptionalDeps` + comprobar la tabla global y `version` en runtime.
8. Precio de subasta vía API pública de 4 addons con edad del dato y color de obsolescencia.
9. Cola de inspect serializada con GAP/WAIT/RETRY/KEEP y aprovechamiento de inspecciones ajenas.
10. `C_Item.GetItemInfo` (no `GetItemInfo`, "gone" en Forever, `Rolls.lua:37-39`): **dato de API útil.**
11. `C_ChatInfo.InChatMessagingLockdown` antes de enviar chat. `ChatFrameUtil.AddMessageEventFilter` con fallback a `ChatFrame_AddMessageEventFilter`.
12. Separador de apellido: `Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR` (verificar que existe).

## 8. Funcionalidades (base para decidir un módulo)

- Lista bajo la ventana nativa Need/Greed: quién eligió Need (main/off spec), Transmog, Greed, Pass, quién aún elige.
- Tiradas de cada jugador y ganador (resaltado); "todos pasaron".
- La ventana se mantiene tras elegir (con opciones: encoger/ocultar; tiempo de permanencia configurable; hasta 4 ítems a la vez).
- Libro de historial del run: log de hasta 400 tiradas, agrupado por jefe, plegable, con búsqueda, hora de cada tirada y tooltip de ítem.
- Contador de victorias por jugador en el run ("cuántos ítems ha ganado ya" junto a su fila).
- Etiqueta BOE y precio de subasta (Auctioneer/AuctionMaster/Auctionator/TSM) con edad del dato.
- Upgrade % por jugador (inspección del grupo, pesos de FLB/Pawn/propios), con explicación `/need score`.
- Compartir resultado por clic al chat de grupo; ocultar mensajes de tirada en el chat (opcional).
- Modos de prueba/preview (`/need test`, 40 jugadores, multi-drop) y ejemplo del historial.
- Atajos configurables (historial, últimas tiradas, listas completas, ajustes) y soporte de mando.
- Localización de 6 idiomas (en/de/fr/es/esMX/ru).

**Qué NO hace:** no guarda histórico entre instancias (solo el run actual), no conoce tiempos/XP/jefes derrotados, no usa nombres/GUID de unidades de criaturas, no tira ni pasa por ti.

**Relación con QDT (referencia para decidir):** solapamiento con nuestro Instance Tracker solo en "jefes" (aquí el nombre del jefe sale de `C_LootHistory.GetInfoForEncounter`, útil: **da el nombre del encuentro y su `encounterID` sin target/GUID**) y en "run por instancia". El valor distintivo reutilizable como idea es: **loot por jefe dentro del historial de runs** (añadir al registro de cada run las tiradas/ganadores por encuentro), usando `C_LootHistory` como fuente. Pendiente de verificar in-game por nosotros: qué devuelve `GetAllEncounterInfos` (¿`encounterID` coincide con los de `ENCOUNTER_END`?), y si los nombres/GUID del history llegan públicos en mazmorra.

## Dudas / no verificado
- No leí `History.lua:240-780` (dibujo/render) ni `Rolls.lua:810-1060` (demo/previews) ni `Gamepad.lua:120-255`: no afectan a la lógica de datos.
- Esquema de `NeedDB` ajustes: inferido de `Panel.lua:16` y grep de `Options.lua`.
- Que `C_LootHistory`/`rollInfos` lleguen públicos en mazmorra de Forever lo asume Need y no lo medimos nosotros; hay que comprobarlo in-game antes de apoyarnos en ello.

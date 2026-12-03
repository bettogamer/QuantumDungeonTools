# 35 — NaowhForever: botín / tiradas de loot (competencia del módulo «Botín»)

> Fuente: lectura de terceros (READ-ONLY, **no copiar código**, solo estudiar). Fecha: 2026-12-02.
> Referencias `archivo:línea` de ficheros abiertos en esta investigación (rutas relativas a
> `F:\Games\World of Warcraft\_forever_\Interface\AddOns\`). Lo no abierto va marcado «sin verificar».

## 0. Hallazgo clave (leer primero)

**Sí: Naowh tiene una ventana de votos de tirada** (quién votó Need/Greed/Pass, tirada, ganador),
y además re-skinea las ventanas de tirada del juego. Son DOS piezas distintas en `NaowhForever_QoL`:

1. **Loot Rolls** (`Loot/LootRolls.lua`): panel HUD propio, movible, con una fila por objeto y,
   al desplegar, una por jugador. Es el equivalente directo de nuestro módulo Botín.
2. **Roll Bars** (`Loot/RollBars.lua`): re-skin de `GroupLootFrame1..N` (tamaño, barra, botones,
   brillo/estrella BiS, contadores por botón, tooltip «quién tiró» al pasar el ratón, ganador
   escrito al lado). A diferencia de nuestro plan, **sí toca/reposiciona las ventanas del juego**.

Toda la detección es por **`C_LootHistory`** (`LOOT_HISTORY_UPDATE_DROP`), NO por parseo de chat
para las tiradas. El chat (`CHAT_MSG_LOOT`) solo se usa para saber qué objeto ha recibido el
jugador y para el valor de la run. Mecánica idéntica a la que el owner aceptó de Need.

## 1. Ubicación y ficheros

| Fichero | Contenido |
|---|---|
| `NaowhForever_QoL\Loot\LootRolls.lua` (~350 líneas) | panel «LOOT ROLLS» con votos por jugador y ganador |
| `NaowhForever_QoL\Loot\RollBars.lua` (~960) + `RollBarsSettings.lua` | skin de GroupLootFrame, contadores, ganador, brillo BiS |
| `NaowhForever_BiS\BiS\Alerts.lua` | alerta de drop BiS (`START_LOOT_ROLL`, `LOOT_READY`, `CHAT_MSG_LOOT`) |
| `NaowhForever_BiS\BiS\View\RollBadge.lua` | insignia «Tu BiS / Tu segunda elección» sobre `GroupLootFrameN` |
| `NaowhForever_BiS\BiS\Marks.lua` | líneas de tooltip BiS (rango, specs que lo quieren) |
| `NaowhForever_DungeonJournal\Looted.lua`, `Runs.lua`, `Team.lua`, `UI\RunPanel.lua` | lo looteado por run, tiradas guardadas, panel «YOU GOT» |
| `NaowhForever_DungeonJournal\UI\ItemSource.lua` | línea «Drops from <jefe>, <mazmorra> (27%)» |
| `NaowhForever_Market\UI\Tooltip.lua` | líneas Vendedor/Subasta/Desencantar y «Best/Better» |
| `NaowhForever_QoL\Loot\AuctionPrices.lua` | fuente del precio de subasta |
| `NaowhForever\Shared\Game\Items.lua` | `YourLoot` (parseo del chat propio) |
| Textos | `NaowhForever_Locales\*.lua` (10 idiomas) |

Dependen del framework propio de Naowh (`ns.Shared.Parts`, `Parts.TrackerPanel`, `UI.AttachMover`,
`ns.QoLSettings`): no portable, solo el diseño sirve.

## 2. Funcionalidades

### 2.1 Panel Loot Rolls (ventana de votos propia)
- Eventos `LOOT_HISTORY_UPDATE_DROP` y `LOOT_HISTORY_CLEAR_HISTORY` (`LootRolls.lua:24`); sin
  `START_LOOT_ROLL` ni `CANCEL_LOOT_ROLL`: todo se reconstruye leyendo
  `C_LootHistory.GetSortedInfoForDrop(encounterID, key)` entero en cada evento (`:272`).
- Estados con `Enum.EncounterLootDropRollState` (`:12`); icono por estado con atlas del juego
  `lootroll-icon-need/greed/transmog/pass` (`:25-29`). Necesidad de spec secundaria = «(off spec)» (`:118`).
- Fila de objeto: enlace + estado: «Won by X with N», «Everyone passed», «X leads with N»,
  «Tied at N», «waiting on N» (`:32-37`, `Status` `:107-114`). Fila por jugador: icono · tirada ·
  nombre en color de clase; los que aún no eligen van atenuados, «X is choosing» (`:116-120`, `:167`).
- Interacción: clic despliega los votos de ese objeto, Mayús-clic enlaza (`:130-139`); ajuste
  «Show Everyone's Rolls» los despliega todos (`:180`, `:342`). Tooltip del objeto con pista (`:122-126`).
- Vida: máx. 8 objetos, 60 s tras resolverse, 300 s abierto, alto máx. 360 (`:15-18`, `Prune` `:202-214`).
  En botín de maestro de banda ignora drops en los que nadie ha tirado (`:277`).
- Posición movible (modo desbloqueo), escala; botón cerrar marca los objetos como `closed` (`:229-232`).
- Ajustes propios solo dos: expandir y escala (`:339-345`); resto de ajustes viene del `switch` del módulo.
- No hay precio, BOE ni spec/ilvl en este panel (verificado en el fichero entero hasta `:330`).

### 2.2 Roll Bars (skin de la ventana del juego)
- Sobre `GroupLootFrame1..FRAMES`: enlaza cada frame con su drop buscando el hyperlink igual
  (`RollBars.lua:697-705`) y recupera drops ya abiertos con `GetAllEncounterInfos` /
  `GetSortedDropsForEncounter` (`:716-730`).
- Contadores por botón (Need/Greed/Pass...) y tooltip «quién tiró» ordenado por tirada, offspec al final
  (`Who` `:564-583`, `ByRoll` `:557-562`, `SetRolls` `:447-459`). Texto de ganador a izq./dcha. del frame (`:590-609`).
- Cuando el juego cierra su ventana (al votar), Naowh **conserva una copia «resultado»** con la tirada
  y el ganador un tiempo configurable (`Closed` `:645-676`, `lootRollBarsWinnerTime`). Es el análogo
  de nuestra «tarjeta tras votar», pero sin precio.
- Datos del objeto en vivo con `GetLootRollItemInfo/Link` (`LiveData` `:536-547`): icono, calidad,
  ilvl detallado, BOE (`select(14, GetItemInfo)` == OnEquip y no BoP), `canNeed/canGreed`,
  BiS. Razón de botón deshabilitado: `LOOT_ROLL_INELIGIBLE_REASON<n>` (`:444`).
- BiS: brillo + estrella (`lootRollBarsBis`, `lootRollBarsBisGlow`, `RollBarsSettings.lua:382-386`).
- Conflicto con EllesmereUI detectado: aviso y ajuste `lootRollBarsEuiOff` (`:830`, `:934-950`).
- Ajustes: decenas (tamaño, fuente, colores, borde, posiciones de ilvl/BOE/nombre/tiempo, crecimiento,
  separación, `Finished = keep`, `Counts`, `Who`, `Winner`, `WinnerSide`, `WinnerTime`; ver `:299-390`,
  `RollBarsSettings.lua`). Modo de prueba con muestras (`NewSample`, `ToggleTest` `:847-924`).

### 2.3 Panel «YOU GOT» de fin de run (DungeonJournal)
- Cabecera `YOU GOT` (`UI\RunPanel.lua:78`, uso `:739`). Por ítem una nota (`LootNote` `:238-243`):
  «BiS» si `Loot.Rank(id) == 1` y la opción BiS está activa, y/o «Need won» si el estado del
  ganador es Need principal/secundaria (`RollNote` `:228-236`: `roll.winner` y `state <= NeedOffSpec`).
  Se unen con «y» (`TEXT_AND`).
- Pie «Deaths · Outside · Need won X of Y» (`:73`, valor `:500`): `needWon` / `needLost`.
- Qué se guarda por objeto (`Looted.lua:145-146`): `id, link, at, dungeon, boss, team, rolls`.
  `rolls` es una cadena compacta `nombre,estado,tirada,w,clase;...` (`Team.lua:16,34-40,76-81`);
  los últimos 20 objetos por personaje (`KEEP = 20`, `Looted.lua:10`, `:144`), datos por personaje
  (`J.CharacterData("journalLoot")`, `:22-24`). Solo se guarda un objeto si lo suelta un jefe conocido
  o es calidad >= Poco común (`:138-141`).
- Las tiradas llegan tarde: al soltarse el objeto aún no hay ganador, así que `RollsLate`
  (`Looted.lua:64-78`) rellena `item.rolls` con `LOOT_HISTORY_UPDATE_DROP` hasta 120 s después (`LATE`).
- Contador `needWon/needLost` por run: en `OnRoll` mira la fila `isSelf` con estado <= NeedOffSpec
  cuando el drop tiene ganador o `allPassed`, una sola vez por clave (`Runs.lua:181-197`).

### 2.4 Detección del ganador y «lo que me ha tocado»
- Ganador = `drop.winner` / `rollInfos[i].isWinner` / `allPassed` de `C_LootHistory` (`LootRolls.lua:55-57`).
  **No se parsea el chat** («X won...»), por tanto no depende del idioma para tiradas.
- Objeto propio recibido: `CHAT_MSG_LOOT` filtrado por prefijo derivado de `LOOT_ITEM_SELF` (y
  `LOOT_ITEM_PUSHED_SELF` para «te lo han dado») con `LineStart(...)` y `find(start,1,true)==1`
  (`Items.lua:34-46,118-123`); si el prefijo no se puede derivar (`READS_LOOT` falso) se desactiva el
  módulo. Es robusto al idioma porque usa las globales localizadas. Para el feed de loot propio
  recorre los 4 formatos `LOOT_ITEM_SELF[_MULTIPLE]` y `PUSHED_SELF[_MULTIPLE]` (`LootFeed.lua:70-71`).
- Variante de propiedad en `Looted.lua:47-51`: `winner.isSelf` + hyperlink no secreto + mismo itemID.

### 2.5 BiS / specs
- `ns.IsBisItem(id)` devuelve rango (1 = BiS, 2 = segunda elección...) o nil (`BiS\Lists.lua:367-371`);
  `B.On()` lo apaga globalmente. La lista activa es por clase, con `spec` (`CurrentSpec` `:318-325`);
  datos: MythicSim, wowsrc.com, ForeverChanges y listas nivel 60 (`BiS\Data\BiS.lua:1`); listas de
  levelling a 30/40/50/60 en `Data\Leveling.lua:1`; lista «Auto» (mejor equipo por tu nivel y lo que
  llevas, `Auto.lua:1`) con pesos de stats (`SW`).
- Alertas: toast + chat + sonido, una vez por drop (`SAME_DROP = 300 s`, `FORGET = 3600`) y otra
  cuando es tuyo; umbral `bisAlertFor` = solo BiS / top 2 / todos (`Alerts.lua:9,21,51-95`). Se activa
  con `START_LOOT_ROLL` (`GetLootRollItemLink`), `LOOT_READY` (lee la ventana de loot,
  `ReadLootWindow` `:97-105`) y `CHAT_MSG_LOOT`; evita avisar de lo ya equipado (`:94`).
- Insignia sobre la ventana del juego: `HookScript("OnShow")` en `GroupLootFrame1..4` (`RollBadge.lua:78-86`).
- Tooltip: «Tu BiS»/«#N en tu lista» + nombre de lista (p. ej. «Auto Protection» = lista Auto + spec; `Marks.lua:87`)
  y, opcional, iconos de las specs de tu clase que lo quieren (`:67-80`). **No he localizado** la cadena
  literal «Forever Leveling BIS»: viene de nombres de lista/spec, no de una constante (sin verificar de dónde).
- Etiquetas BiS en la lista de jefes: `RunPanel.lua:402,604` (`MissingBis(boss)` + `St.BIS_RGB`).

### 2.6 Precio (vendedor, subasta, desencantar)
- Se pinta con `TooltipDataProcessor.AddTooltipPostCall(Item)` (`Market\UI\Tooltip.lua:268`), con
  guard `issecretvalue(id)` (`:241`). Estilo compacto: líneas Auction / Vendor / Disenchant (`:198-206`);
  detallado: stack, histórico, crafts, última venta (`:208-223`). «Best: X / Better: X +N over Y»
  compara vendedor, subasta (menos comisión; `false` si el objeto está ligado, `:114`) y desencantar
  (solo si tu skill llega, `:117`) (`AddBest` `:112-123`).
- Vendedor: `select(VENDOR_PRICE, C_Item.GetItemInfo(link))` (`:232`).
- Subasta (`ns.AuctionPrice`, `QoL\Loot\AuctionPrices.lua:326-336`): escaneo propio de la casa de subastas
  (fresco primero) y si caduca, **TSM** (`TSM_API.GetCustomPriceValue` con `dbminbuyout`, fallback `dbmarket`,
  bajo `pcall`, `:35-37,265-272`) o **Auctionator** (`Auctionator.API.v1.GetAuctionPriceByItemID`, `pcall`,
  `:298-301`); orden configurable `ahSource` auto / TSM / Auctionator (`:39,305-314`). Además hay un addon
  de datos (`NaowhForever_AuctionData`, feed) con prioridad según antigüedad (`:481`, `ns.AuctionPriceList` `:363`).
  Auctioneer y AuctionMaster **no** aparecen.
- Desencantar: `ns.Professions.DisenchantValues` (tabla propia, `Professions\Data\DisenchantValues.lua`) con
  `Expected(clase, calidad, ilvl, precios)` y `AfterCut`; requiere skill de Encantamiento (`Tooltip.lua:88-98`).
- Valor de la run: `AddWorth` toma el mayor entre vendedor y subasta por objeto looteado (`Runs.lua:167-179`).
- **El precio NO aparece en la ventana de tirada ni en Loot Rolls**: solo en tooltip y en el valor de la run.

### 2.7 Origen del objeto
- `ItemSource.lua`: «Drops from <jefe>, <mazmorra> (27%)», varias líneas ordenadas por probabilidad,
  máximo con «+N más» (`:9,13,18-19,54-58`). El % es dato estático empaquetado (`boss.chance[i]`, `:30`).

### 2.8 Secret values / taint
- Guards de `issecretvalue` en cada entrada: ids del evento (`LootRolls.lua:271`, `RollBars.lua:689`,
  `Looted.lua:65`, `Runs.lua:182`), hyperlink (`LootRolls.lua:274`), `playerName`/`playerClass`
  (`LootRolls.lua:69,168`; `Team.lua:23,36-37`), texto del chat (`Items.lua:119`).
- Tratamiento de campos secretos: `Plain(v)` devuelve nil si es secreto y el nombre cae a «?»
  (`RollBars.lua:553-575`); en LootRolls la fila del jugador se **omite** si el nombre es secreto (`:161`).
- Guard antes de `RAID_CLASS_COLORS[class]` (`LootRolls.lua:168`, patrón catalogado en CLAUDE global).
- `pcall` solo para las APIs de precio externas (TSM/Auctionator). Las lecturas de `C_LootHistory` van sin `pcall`.
- No usa `UnitGUID`/`UnitName` de criaturas en esta parte (consistente con lo medido en Forever).

### 2.9 Persistencia y ajustes
- Panel Loot Rolls: ajustes `lootRolls` (switch), `lootRollsExpanded`, `lootRollsScale`, `lootRollsPos`
  en `ns.QoLSettings` (`LootRolls.lua:317-323,339-345`). Estado de drops **solo en memoria** (se pierde en `/reload`;
  no recupera tiradas abiertas con `GetActiveLootRollIDs`, no aparece en estos ficheros).
- Historial: por personaje, 20 objetos (`Looted.lua:10`), run con `needWon/needLost/loot[]/worth`
  (`Runs.lua:109`). Sin libro/historial de tiradas global.

## 3. Comparativa con nuestro plan M3 (`docs/plan-m3-botin.md`)

| Aspecto | Naowh | Nuestro plan M3 | Observación |
|---|---|---|---|
| Detección de votos/ganador | `C_LootHistory` + `LOOT_HISTORY_UPDATE_DROP` | igual, más `START_LOOT_ROLL`, `CANCEL_*`, `GetActiveLootRollIDs` (plan:49-54) | Nosotros cubrimos recuperación tras `/reload`; Naowh no |
| Panel de votos propio | sí (HUD movible, 8 objetos) | sí, pegado bajo la ventana del juego (plan:3-8) | Naowh lo ancla en pantalla libre; nosotros a la ventana del juego |
| No tocar ventana del juego | NO: la re-skinea y reordena | SÍ, regla dura (plan:5-6, 79-80) | Diferencia de filosofía; Naowh avisa de conflicto con EUI |
| Tarjeta tras votar | copia «resultado» de la barra | tarjeta con tu voto, precio, barra de tiempo, «Votos 4/5» (plan:24-28) | Nosotros más rica |
| Línea de entregado | «Won by X with N» / «Everyone passed» | ✓ + ganador en color de clase + tirada / «Todos pasaron» (plan:29-30) | Equivalente |
| Spec principal/secundaria | «(off spec)» en la fila | «Principal»/«Secundaria» por Need (plan:46-47) | Equivalente |
| Precio en la tirada | NO (solo tooltip) | SÍ: vendedor/subasta/nada (plan:40-41, F4) | **Cubrimos nosotros, Naowh no** |
| Addons de subasta | propio + TSM + Auctionator (+feed) | Auctionator, TSM, Auctioneer, AuctionMaster (plan:72) | Nosotros más addons; no tenemos escaneo propio ni feed |
| Desencantar | SÍ (tabla + skill) | no | Naowh cubre, nosotros no |
| BOE | SÍ en barra | sí (LootVarios B, F4) | Equivalente |
| BiS / spec del jugador | SÍ (rango, brillo, insignia, alerta, listas por spec) | NO (fuera: % de mejora; BiS no está en alcance) | **Naowh cubre, nosotros no** |
| Origen «Drops from … (%)» | SÍ (dato estático) | no | Naowh cubre, nosotros no |
| Historial por run | 20 objetos/personaje + needWon/needLost + «YOU GOT» | botín por jefe al Historial en v1.1; sin libro propio (plan:83) | Naowh más adelantado |
| Persistencia de las tiradas | por objeto, texto compacto (`Team.lua`) | autoprueba F1 guarda lecturas (plan:56) | Ojo: formato compacto reutilizable como idea |
| Ejemplo/modo de prueba | sí (`NewSample`, `ToggleTest`) | sí (`/qdt loot demo`) | Equivalente |
| Ajustes | decenas (skin) | seis, en dos columnas (plan:37-43) | Naowh: mucho más grande, no es objetivo |
| Alertas sonido/toast | sí (BiS) | no | Naowh cubre |
| Mando | no detectado (sin verificar) | solo detectar y avisar | — |
| Idioma | globales localizadas (`LOOT_ITEM_SELF`) y `C_LootHistory` | `C_LootHistory` | sin parseo de chat de tiradas en ninguno |

## 4. Ideas a considerar

1. **Naowh confirma el enfoque**: `C_LootHistory` es suficiente, sin parsear chat para quién ganó. Los
   guards de Naowh (id del evento, hyperlink, playerName, playerClass, `RAID_CLASS_COLORS`) son el
   mínimo que debería tener `Rolls.lua`; comprobar que nuestro `wow/Rolls.lua` cubre los mismos puntos.
2. **Campo secreto → fila omitida/«?»**: Naowh omite la fila del jugador si el nombre es secreto
   (LootRolls) o lo pone «?» (RollBars). Decidir cuál queremos (plan F1/F2).
3. **Tiradas tardías**: el ganador llega después del drop; guardar `rolls` al entregarse y rellenar
   con `LOOT_HISTORY_UPDATE_DROP` en una ventana de ~120 s (`Looted.lua:12,64-78`) es la forma de
   alimentar el historial v1.1 sin depender del panel.
4. **«Need won X of Y»** por run: contador barato (una vez por clave) y buen gancho para el Historial;
   mejora sencilla que Naowh ya enseña en el pie del panel de fin de run.
5. **Precio compuesto** (subasta menos comisión, `false` si está ligado, vendedor como suelo): Naowh
   solo etiqueta Best/Better; nosotros podemos ofrecerlo en la tarjeta. Nuestros radios Vendedor/Subasta
   ya resuelven la elección sin «Best».
6. **Desencantar** es un diferencial de Naowh que requiere una tabla propia + comprobar skill: no
   merece entrar en v1; anotar como posible extra.
7. **BiS** es el mayor hueco: Naowh lo usa como motor de valor (brillo, insignia, alerta). Para QDT es
   decisión de producto (¿añadir «¿es para mí?» al panel de votos?); hoy está fuera de alcance.
8. **Origen del objeto con %** requiere datos estáticos (no hay API); no es viable sin dataset propio.
9. **Conflicto de skin**: Naowh avisa si EUI también re-skinea las ventanas de tirada. Nuestro plan
   no las toca, así que no tenemos ese conflicto; conviene destacarlo como ventaja (ver nuestro estudio
   de la ventana de EllesmereUI en `docs/` si sigue vigente).
10. **Recuperación tras `/reload`**: Naowh no la hace (estado en memoria; panel vacío tras reload). Nuestro
    `GetActiveLootRollIDs` es una ventaja real: probarlo en F6.

## 5. Límites de esta investigación

- No he leído `Features.lua`/Settings para los valores por defecto de `lootRolls` y `lootRollBars`
  (¿activados de serie?): sin verificar.
- No he abierto `Data\BiS.lua`, `Rankings.lua` ni `Leveling.lua` más allá de su cabecera; la forma
  exacta de las listas y el origen de «Forever Leveling BIS» no están verificados.
- `NaowhForever_AuctionData` y `NaowhForever_Market\Auctions.lua` (escaneo propio) no se han leído en
  detalle; solo lo que cuenta `AuctionPrices.lua`.
- No se ha probado nada in-game: todo es lectura estática.

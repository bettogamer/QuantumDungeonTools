# 32 — Need (PXY 0.9.12): análisis de su UI

> Sesión 2026-11-28. Fuente: `F:\Games\World of Warcraft\_forever_\Interface\AddOns\Need\` (TOC
> `## Interface: 16001`, autor PXY, `## Version: 0.9.12`). Código de terceros, **solo referencia, nunca se copia**.
> **Licencia:** no declara ninguna (ni en el TOC ni en cabeceras; el grep de «licen/copyright/MIT» solo
> encuentra texto de UI en los locales) → tratar como «todos los derechos reservados».
> Alcance: `Panel.lua` (2677 l.), `Options.lua` (1296), `Theme.lua` (97), `Locale*.lua`.
> Rolls/Upgrade/History/Price/Keys/Gamepad los cubre otro agente; aquí solo se citan donde Panel/Options los llaman.
> Las rutas `archivo:línea` son de `Panel.lua`/`Options.lua`/`Theme.lua`/`Locale.lua` salvo que se indique.
> No leído a detalle: `fillModern/fillClassic` (884-1003), `NewScene/SceneAt` (1901-1975), `Locale_*` (solo estructura + muestra esES).

## 1. Pantallas / superficies

### 1.1 Cómo se engancha a los GroupLootFrame de Blizzard

Need **no sustituye** las ventanas de Need/Greed del juego: las **reposiciona** y les cuelga una lista propia.

- **Fuente de verdad de ventanas abiertas:** `GroupLootContainer.rollFrames` (índice → frame), ordenado y
  filtrado por `IsShown()` (`Panel.lua:430-442`). Con Gamepad UI activo no hay ventanas (`:434`).
- **Hooks (todos `hooksecurefunc`/`HookScript`, post-hook, nada de reemplazo):**
  - `hooksecurefunc("GroupLootContainer_Update", ...)` → `forgetWindows()` + `Panel:Refresh()` (`:2413-2418`).
    Motivo (comentario `:2396-2399`): el juego recoloca sus ventanas en cada layout, incluida la que va a
    mostrar; Need olvida dónde las puso y las vuelve a colgar antes de que se pinten.
  - `GroupLootFrame1..4:HookScript("OnShow", ...)` (`:2420-2428`).
  - Panel de mando: `hooksecurefunc(panel, "DoFullRefresh"/"SelectRelativeRoll")` + `HookScript("OnHide")` (`:2054-2064`).
  - Eventos propios: `PLAYER_REGEN_DISABLED/ENABLED` → Refresh (`:2609-2613`).
- **Anclaje:** un frame ancla propio `NeedAnchor` (hijo de `UIParent`, strata DIALOG, `:339-344`). Cada ventana del
  juego se re-ancla a él con `ClearAllPoints` + `SetPoint("TOP", anchor, "BOTTOM"/"TOP", 0, top/s)` y se le aplica
  `SetScale` (`hang`, `:1719-1726`). El ancla se pega a `BottomManagedFrameContainer` (`:395-396`) o al «spot»
  medido de `GroupLootContainer` (`noteSpot`, `:408-422`, con el comentario de por qué se memoriza una vez:
  EllesmereUI mueve el contenedor según lo que crece), o a una posición guardada (`NeedDB.pos`, `:357-363`).
- **Tres modos de posición (`spot`):** `loot` (donde el juego), `free` (arrastrable, `:480-511`), `addons`
  (otro addon coloca las ventanas; Need solo cuelga una línea debajo con `hangUnder`, `:1729-1735`, y apila lo ya
  terminado al lado, `noteOthers` `:451-472`). `HandBack` devuelve las ventanas al contenedor (`:2364-2388`).
- **«La ventana se queda tras elegir»:** al elegir, el juego cierra su frame. Need detecta que el drop ya no tiene
  `frame` en `byRoll` y, si `picked ~= "hide"`, **crea una copia propia del cartel** (`newCopy`, `:718-848`) en el
  mismo sitio del stack (`slots()` `:2090-2129`; rama `else` de `Refresh` `:2194-2207`). La copia dibuja fondo,
  borde de calidad, icono, nombre, dados/moneda/pass y barra de tiempo con las **texturas del propio juego**
  (`Interface\LootFrame\LootToast` con TexCoords fijos, `:726-734`). La barra la anima el ticker cada frame
  (`:2580-2584`) y la lista sigue rellenándose (tiradas, ganador). Si la copia ocupa el lugar sin salto es porque
  `st.y/target` interpola (`approach`, `:2434-2438`) y la línea conserva su `below` (`:2268-2282`).
- **Opción `picked`:** `keep` (la ventana se queda entera), `shrink` (solo la línea; **default**), `hide` (comportamiento
  tradicional). Lógica en `shrinks()`/`hides()` (`:1794-1807`). Un clic derecho (`rightMin`) reduce/restaura
  (`toggleSmall`, `:1019-1024`). Los `drop` de prueba nunca se encogen mientras falte elegir (`stillToPick`, `:1785`).
- **Un slot por objeto** desde que cae hasta que se desvanece (`states` keyed por `drop`/frame, `:1687`); el cursor
  acumula alturas + `GAP` (`:2270,2300`). El stack crece hacia arriba o abajo según mitad de pantalla (`direction`, `:366-370`).
- **Precio sobre el icono de la ventana del juego:** crea un FontString **hijo del `IconFrame` de Blizzard** (`windowPrice`,
  `:699-716`) con `pcall(CreateFrame, ...)`; no toca nada del juego salvo colgarse (comentario `:697-698`).

### 1.2 La lista de jugadores/tiradas

Un frame «lista» por objeto (`newList`, `:1102-1225`), 263 px de ancho (`LIST_W`):

```
+---------------------------------------------------------------+  <- ventana del juego / copia (277x67)
|[icono] Nombre del objeto             [Need] [Pass]            |
|                                      [Greed]    barra tiempo  |
+---------------------------------------------------------------+
+---------------------------------------------------------------+  <- LINEA (siempre visible, 15 px + PAD 7)
| (+/-)  v Mira gana  [dados] 87            BOE 12g 3h          |  header | tags (a la derecha)
|  o al hover:   ... [libro][chat][engranaje][+/-][x]          |  botones sustituyen a los tags
|-------------------------------------------------------------- |  divider (solo abierta)
| [d] 87  [clase] Mira  gano 2  [v]          +12%     Princ.   |  fila: pick, roll, clase, nombre, wins, check, gain, spec
| [d] 54  [clase] Grimtusk                    -3%     Sec.     |
| [$] 33  [clase] Tu                                           |
| [pass]  [clase] Fulano                                      ...|  los que aun eligen: alpha 0.5 y "..."
|                                                          |  |  <- 5 filas visibles, resto scroll + thumb de 3 px
+---------------------------------------------------------------+
```

- **Resumen en la línea** (`summary`, `:292-321`): «X gana + dado/moneda + tirada», «Todos pasaron», «Tirada terminada»,
  o contadores por tipo + «N eligiendo». Se ordena ganador → Need (main antes que off, `+0.5`) → Transmog → Greed → Pass → tirada desc (`pickers`, `:267-287`).
- **Filas** (`rowAt`, `:1227-1265`): tabla `r` con textures/fontstrings creados **a mano sobre un `content` dentro de un
  `ScrollFrame`**; columnas (icono pick 14, tirada 24, clase 13, nombre, `won N`, check, gain %, Main/Off).
  `placeRows` (`:1301-1325`) mide las columnas derechas con `GetStringWidth` y recorta el nombre con «…»
  (`SetWordWrap(false)` + `SetWidth(room)`); usa `GetUnboundedStringWidth` si existe (`:1286-1296`).
  Nombre: solo primer nombre salvo duplicado (`firstName`, `:180-183`); colores `RAID_CLASS_COLORS` (`:185-191`).
- **Despliegue:** `details` = `hover` / `click` / `always` (más `unfold` point/click). La altura se interpola en el ticker
  (`approach`, `:2544-2549`) y `reveal` (`:1636-1655`) controla fade de filas + `FrameStrata` (`FULLSCREEN` al abrir para
  cubrir lo de debajo). Con `opens` = `above/left/right` el panel de filas es **otro frame** (`newPop`, `:1040-1055`,
  `POP_AT` `:1058-1062`) que crece desde el lado de la ventana (`revealPop`, `:1660-1671`).
- **Efectos «fun»** (100 dorado con estrella girando, 1 rojo con calavera): cola de ≤3 por lista, un `Frame` `FULLSCREEN_DIALOG`
  con `OnUpdate` manual (`newFx` `:1415-1427`, `playFx` `:1454-1499`, `cheer` `:1438-1446`).
- **Botones hover** en la línea: libro (historial, `:1206-1218`), compartir en chat (solo con resultado, `:1191-1203`),
  engranaje (opciones, `:1183-1189`), +/- (`details` always/hover, `:1173-1182`), cerrar (solo si la ventana del juego ya se fue, `:1167-1172`).
  Su visibilidad se decide en el ticker según `hovered` (`:2554-2575`); la línea reserva ancho para ellos (`headerCap`, `:2562-2566`).
- **Rol de `hovered`/`pointing`:** al apuntar a un objeto, `N:Hold(heldBy(...))` impide que se desvanezcan ese y los anteriores
  del stack (`:2442-2449,2597-2599`) — nada se desliza bajo el ratón.

### 1.3 El «libro» (historial)

En Panel solo existe el **botón** (`l.book`, icono `INV_Misc_Book_09`, `:101,1206-1218`) que llama a `N.History:Toggle(demo)`,
más la entrada «Roll history» de la barra lateral de Options (`Options.lua:958-962`). La ventana de historial es `History.lua`
(otro agente). Panel exporta `N.Look` (`:2628-2632`) para que historial comparta arte/colores; y `Theme.lua` es su look común.
`Panel:Apply` termina llamando `N.History:Changed()` (`:2359`).

### 1.4 Panel de opciones (`Options.lua`)

Ventana plana oscura 580x430 (`PAGE_W/H`, `:387`), **construida dos veces** con la misma función `build()` (`:894-1140`):
una en `NeedOptionsFrame` (draggable, `SetDontSavePosition`, Escape vía `UISpecialFrames`, `:1186-1200`) y otra dentro de
Opciones > AddOns > Need con `Settings.RegisterCanvasLayoutCategory` (`:1243-1261`).

```
+-------------------------------------------------------------------+
| Need [dados]                                                  x   |  barra 36 px
+-------------+-----------------------------------------------------+
| Loot window |  Nombre de la opcion                    [control]   |  filas ROW_H 46 (36 en hotkeys)
| Roll list   |  linea gris que explica lo que hace                 |  separador 1 px entre filas
| Extras      |  ...                                                |
| Hotkeys     |                                                     |
|             |                                                     |
| Try it      |                                                     |
| Roll history|                                                     |
+-------------+-----------------------------------------------------+
| Reset all            (Report a bug)         (Buy me a coffee ~~)  |  pie 30 px; "coffee" con brillo barrido
+-------------------------------------------------------------------+
```

- Controles hechos a mano con `Theme`: `switch` (pill 32x18 + knob con máscara redonda, `:405-435`), `choices` (segmentado, el
  elegido en blanco, `:438-473`), `stepper` `- valor +` con EditBox numérico opcional (`:477-512`), `flatButton`, `link`, `keyBox`
  (captura de tecla que solo activa `EnableKeyboard` mientras espera, `:603-677`), `tag` NEW/BETA (`:519-525`).
- Layout vertical **automático** (`layout`, `:555-577`): cada fila mide nombre+descripción con `GetStringHeight` y crece si el idioma
  necesita dos líneas; el control se ancla a la derecha y el texto recibe `SetWidth(room)` (`hold`, `:544-552`).
- Pestañas (`TABS`, `:877-879`): Loot window, Roll list, Extras, Hotkeys; abajo «Try it» y «Roll history».
- **Popups de aviso** con `BasicFrameTemplateWithInset` + fallback `pcall`: aviso de versión (`NeedNoticeFrame`, `:755-861`,
  una vez por jugador, `NeedDB.notice`, no en combate → espera `PLAYER_REGEN_ENABLED`, `:865-874`), nota BETA (`:277-330`),
  nota de addon recomendado (`:337-379`) y caja de copiar enlace (`ShowCopy`, `:101-141`: EditBox solo-lectura que re-escribe su texto
  en `OnTextChanged` y se preselecciona; el addon no puede abrir URL).
- **Mini escenas animadas** en el aviso de versión: `Panel:NewScene(parent, mode)` (`:1901`) crea una maqueta a escala 0.6
  del cartel+línea por opción, avanzada con `OnUpdate` por `Panel.SceneAt(sc, t)` (`:1937`, `Options.lua:813-817`); un clic en la
  escena elige la opción (`:786-796`). No leído en detalle.
- Efecto «Try it»: abrir la página llama `O:Preview()` (`:190-192`), que muestra el último roll o un demo (`N:Demo`) para ver
  los cambios en vivo.

## 2. Técnicas de UI (con file:line)

| Técnica | Dónde |
|---|---|
| Frames propios para todo, **reutilizando solo las ventanas de Blizzard** (reposicionadas) | `Panel.lua:2413-2428`, `:1719-1726` |
| **Pools** de copias y listas (`take`/`give`, `copyPool`, `listPool`) con reinicio de estado | `:1687-1715` |
| Cachés de posición con tablas `__mode="k"` (`placedAt/S/Dir/On`) para saltarse `SetPoint` redundantes | `:1690-1693`, `:1719-1722` |
| Scroll propio: `ScrollFrame` + `content` + rueda → `want`, suavizado a `offset`, thumb de 3 px dibujado a mano | `:1137-1160`, `:1011-1014`, `:1614-1624` |
| Un único `OnUpdate` (`ticker`) para deslizar, fade, desplegar, temporizadores; trabajo pesado (`Refresh`) a 4 Hz + por evento | `:2452-2603` |
| Interpolación exponencial `v += (want-v)*rate` (rate ∝ elapsed*14/18/28), no `Animation` ni Weave | `:2434-2438`, `:2459-2462` |
| Animaciones `Alpha/Scale` del motor (`CreateAnimationGroup`) solo en popups, envueltas en `pcall` por método (`try`) | `Options.lua:248-274` |
| Tooltips: `GameTooltip:SetOwner` + `SetHyperlink` bajo `pcall` (icono); texto simple en botones (`tip`) | `Panel.lua:537-544,554-559` |
| Shift-clic enlaza el objeto con `HandleModifiedItemClick` | `:566-568` |
| Clic derecho con `RegisterForClicks("LeftButtonUp","RightButtonUp")` | `:551` |
| Arrastre: `RegisterForDrag` + `StartMoving` del ancla; evita que soltar cuente como clic (`droppedAt`) y cierra arrastres huérfanos | `:480-517`, `:1028`, `:2594` |
| `SetClipsChildren` para que nada salga de la lista mientras se despliega | `:1110`, `:1047` |
| Capa negra «backing» bajo el estilo para que no se transparente la ventana de abajo | `:1350-1361` |
| Atlas moderno con **fallback a archivo clásico** por `C_Texture.GetAtlasInfo`; `GetFileIDFromPath` para saber si el arte existe en Forever | `:107-121,138-153` |
| Reset de `SetTexCoord(0,1,0,1)` antes de cambiar atlas (en Forever el corte anterior persiste) | `:146,204` |
| `BackdropTemplate` si existe y `SetBackdrop` solo cuando cambia la clave de look (`l.look`) | `:1363-1391` |
| Tipografía: fuente de chat (`ChatFontNormal`) clonada con `CreateFont("NeedFont"..size)` a pocos tamaños | `Theme.lua:24-40` |
| Máscara redonda de textura (`SetMask`) para el knob | `Options.lua:394-400` |
| Brillo que barre un texto con `loottoast-sheen`, recortado a las letras con un frame `SetClipsChildren` | `Options.lua:143-186` |
| Escape cierra ventanas con `UISpecialFrames` | `Options.lua:130,310,355,840,1200` |

**EllesmereUI (OptionalDeps):** Need le **entrega sus frames** mediante `EllesmereUI.RegisterSkin("Need", function(S) ... end)`
(`Panel.lua:2619-2625`); EUI inyecta un «painter» `skin` y Need llama `paint("Panel", frame)` (`:595-599`, `dressList` `:1333-1345`).
Need no lee nada de EUI; el jugador puede apagarlo desde las opciones de EUI. El look Classic sigue siendo de Need. Fallback si
`paint` falla: el look propio (`:589-591`). Efecto colateral documentado: EUI mueve `GroupLootContainer`, de ahí el «spot memorizado» (§1.1).
`ForeverLevelingBiS` es OptionalDep de datos (Upgrade %), no de UI.

**Temas (`Theme.lua`):** una sola paleta plana `T.COLOR` (bg, side, edge, line, text, dim, soft, field, track, knob, tab, beta, new,
coin, coinLit; `:7-13`) y helpers `say/solid/painted/flatButton/closeX/sound` (`:42-97`). No hay temas conmutables: es un único
tema, compartido con el historial. Aparte, el **look de la ventana de loot** conmuta `modern`/`classic` (`isClassic`, `:78`). El borde de
la lista usa el **color de calidad** del objeto en Modern y oro/plata (BoP o no) en Classic (`styleList`, `:1363-1391`).

## 3. Opciones (defaults en `N.DEFAULTS`, `Panel.lua:16`; validación `VALID` `:27-43`; lectura segura `N.Get` `:48-59`)

| Clave | Valores | Default | UI |
|---|---|---|---|
| `look` | modern / classic | modern | Loot window › Window style |
| `spot` | loot / free / addons | loot | Loot window position (Default/Custom/UI addon) + «Reset spot» |
| `size` | 0.6–1.6 paso 0.1 | 1 | Loot window size |
| `listSize` | 0.6–1.6 paso 0.1 | 1 | Roll list size (antes de 0.9.8 compartía `size`, `Options.lua:1288-1289`) |
| `picked` | keep / shrink / hide | shrink | Loot window after you roll |
| `linger` | 1–60 s (`N.LINGER_MIN/MAX`; default `N.LINGER`, definido en otro archivo, **no verificado aquí**) | `N.LINGER` | Keep results for (stepper + EditBox) |
| `combat` | show / wait | show | Hide loot rolls in combat (vuelven al acabar o con 15 s, `N.HOLD_LEFT`, `:1978`) |
| `details` | hover / always | hover | Show the full roll list (On hover / On click / Always) |
| `unfold` | point / click | point | misma fila: «On click» = `unfold=click` |
| `opens` | below / above / left / right | below | Roll list opens |
| `rightMin` | off / on | off | Right-click to shrink |
| `spec` | show / hide | show | Show main / off spec |
| `upgrades` | off / on | off | Upgrade % for others (BETA; abre nota al activar) |
| `ah` | show / hide | hide | Auction house price (lee Auctioneer/AuctionMaster/Auctionator/TSM, `Options.lua:211-215`) |
| `boe` | show / hide | hide | BOE label |
| `fun` | on / off | on | Fun effects (100 y 1) |
| `chat` | show / hide | show | Hide roll spam in chat (el ganador sigue saliendo) |
| acciones | – | – | Show last rolls, Try it (Raid 40 / Dungeon 5 / Several items), Reset all, Report a bug, Buy me a coffee |
| Hotkeys | lista `N.Keys.LIST` (Keys.lua, no leído) | – | pestaña Hotkeys: clic en caja + tecla; clic derecho borra |
| Internas | `pos`, `notice`, `addonTip`, `padNote`, `v` (=2) | – | `ResetAll` conserva `notice/padNote/addonTip` (`Options.lua:203-204`) |

Persistencia: `SavedVariables: NeedDB`. `N.Set` re-aplica todo (`Panel:Apply`) y refresca el panel (`:66-76`). Migración
mínima por `NeedDB.v` en `ADDON_LOADED` (`Options.lua:1281-1293`).

## 4. Slash commands (`Panel.lua:2636-2677`)

`SLASH_NEEDROLLS1 = "/need"`. Argumentos (en minúsculas): sin args o `options|settings|config|setup` → abre/cierra el Need page ·
`test|demo|preview [5|dungeon|group|party | multi|many|drops]` → roll de prueba (40 por defecto) · `history|log|book [example|test]` →
historial · `score|why [item-link] [jugador]` → explica el cálculo de Upgrade % (conserva los hipervínculos del arg crudo; el comentario
`:2643` recuerda que en Forever los links colorean con `|cnIQ3:`, no `|cff`). Más bindings (`Bindings.xml`, Keys.lua; no leídos).

## 5. Localización

- `Locale.lua`: **la clave es el propio texto inglés**. `Need.L` es una tabla con `__index` que devuelve la traducción o, si no existe, el inglés
  (`Locale.lua:12-18`). Sin AceLocale ni claves simbólicas; `N.AddLanguage(locale, {...})` registra (`:29-32`), `N.SetLocale` elige (`:23-26`);
  `esMX` reutiliza `esES` (`:21`).
- Un archivo por idioma (`Locale_deDE/esES/frFR/ruRU.lua`), cargados antes que el código (orden del TOC); cada uno es una llamada
  `Need.AddLanguage("xxXX", { ["English"] = "Traducción", ... })` con ~246 entradas; el esES incluye cabecera pidiendo conservar `%s/%d/%.1f` en orden.
- **Plurales:** `N.Count(n, one, many)` con reglas por idioma (ruso con 3.ª forma `|few` por sufijo de clave, francés cuenta 0 como singular) (`Locale.lua:39-58`).
- Textos largos (aviso, nota BETA) se traducen **línea a línea** (`BETA_LINES` indexa `L[line]`, `Options.lua:231-245`) y la UI se dimensiona al texto
  (filas que crecen, popups que se alargan: `Options.lua:299-300,350-351`). TOC con `## Notes-xxXX` por idioma.

## 6. Riesgos de taint y secret values

Qué hace bien (y qué es frágil):

- **Solo post-hooks** (`hooksecurefunc`/`HookScript`); no reemplaza funciones de Blizzard ni sobreescribe métodos. Eso evita taint de código.
- **Pero mueve frames de Blizzard desde código de addon:** `ClearAllPoints/SetPoint/SetScale/SetAlpha` sobre `GroupLootFrameN`
  (`hang` `:1719-1726`, `stash` `:2005-2011`). Las ventanas de loot en Forever **no son protegidas** (no se menciona forbidden/`InCombatLockdown`
  alrededor de esas llamadas), así que funciona incluso en combate; **mover y escalar un frame del juego desde un addon es lo que ya
  hace EllesmereUI**, no se observa error. Nunca hace `Hide()` sobre ellas: «never hidden: the game hands a hidden window to the next roll»
  (`:1975-1976`); las aparta fuera de pantalla con alpha 0 y las restaura (`stash/unstash`, `:2005-2031`). Es un punto de **taint de datos** (el
  juego lee posición propia que Need ha escrito); mitigado con `stillOurs(frame)` que comprueba `GetPoint` bajo `pcall` + `issecretvalue` (`:1757-1761`).
- **Guardas de secret values consistentes** (patrón conservador): `N.readable()` y `number()` (`:323-326`) filtran todo valor leído de
  frames ajenos (`GetTop/GetBottom/GetCenter/GetScale/GetEffectiveScale/rollID`); `firstName` comprueba `issecretvalue` antes de `match` (`:181`);
  `has()` comprueba el id de `GetFileIDFromPath` (`:112`); `N.call(...)` (otro archivo) envuelve en `pcall` las APIs de riesgo
  (`InCombatLockdown`, `UnitAffectingCombat`, `GetLootRollTimeLeft`, `IsMouseButtonDown`, `InputUtil.IsGamepadUIEnabled`). `textWidth`/`nameWidth`
  usan `pcall(GetStringWidth)` y `number()`, correcto tras lo medido en 12.1.5 (`GetStringWidth` de un FontString con texto secreto devuelve secretos).
- **Combate:** la opción `combat = wait` oculta las ventanas durante el combate **sin `Hide`** (alpha 0 + fuera de pantalla) y las devuelve al
  salir o con ≤15 s (`:1984-2003`). Usa `InCombatLockdown() or UnitAffectingCombat("player")` (`:1980-1982`), ambos bajo `N.call`. Los avisos popup
  nunca salen en combate (`Options.lua:367,867-870`).
- **Gamepad UI:** NO toca el panel ni las tarjetas del mando («moverlas molestaría al foco del mando», `:2033-2038`); solo hookea y cuelga la
  lista al lado, escribiendo el `rollID` bajo `N.readable`.
- **Riesgos que quedan:** (a) cada `GroupLootContainer_Update` dispara un `Refresh` completo que mueve frames de Blizzard (posible coste/ruido si otro
  addon también los mueve; Need lo mitiga con `placedAt`); (b) `GroupLootContainer`/`rollFrames` son detalles internos del cliente: si Blizzard los
  renombra en 12.1.x, el addon pierde el anclaje sin error (todos los accesos son `type(...) == "table"`, degrada en silencio); (c) `N.IsMe(p)`/nombres de
  jugadores vienen del parseo de mensajes de loot (Rolls.lua, otro agente): sigue siendo la zona donde los secretos de chat (`SecretInChatMessagingLockdown`)
  pueden pegar; fuera del alcance de este documento.
- No usa `GetCenter` sobre nameplates ni ningún marco restringido de los catalogados.

## 7. Qué vale para QuantumDungeonTools

Contexto de encaje: QDT usa Craft/shadcn con paleta propia (doc `26-siguiente-modulo.md`: candidato Loot Log descartado por duplicar a Naowh; Need es
una referencia de **UX de panel/ventana**, no un módulo a copiar). No se revisó `docs/ux-pantallas.md` en esta sesión.

Ideas con valor, ordenadas de más a menos:

1. **Superficie «de una línea» que se despliega** (línea compacta siempre visible → lista al apuntar/clic/siempre, 3 modos): encaja con el HUD
   transparente del Instance Tracker (resumen en una línea; detalle de jefes/splits al desplegar). Animarlo con `Weave.tween` (regla del proyecto) en
   vez del `approach` manual de Need.
2. **Opción «qué pasa tras actuar»** (keep/shrink/hide) y **«cuánto tiempo se queda el resultado»** (1–60 s): análogo a «cuánto se queda el toast
   de fin de run / jefe muerto». Presentarlo como grupo segmentado + stepper (shadcn: ToggleGroup + NumberField).
3. **Maquetas vivas de cada opción en el primer aviso** (escenas a escala 0.6 que se pueden pulsar): mejor que una descripción en texto para
   elegir entre looks del HUD. Coste alto; solo si el selector de «modo de HUD» llega a existir.
4. **Panel de opciones con filas auto-medidas** (nombre + línea gris + control a la derecha, filas que crecen si el idioma lo necesita) y **pestañas
   laterales**: es la rejilla que Craft ya cubre; copiar la **estructura de información** (nombre / qué hace / control), no el código.
5. **«Probar» con datos inventados** (`/qdt test`, botón «Try it» y vista previa automática al abrir la página de opciones): para el IT, un run
   simulado que corre los splits permite afinar el HUD sin entrar a una mazmorra (y encaja con la regla de «pruebas in-game agrupadas»).
6. **Detalles baratos que dan sensación de acabado:** celebración puntual (como el 100/1; para nosotros, récord personal o split verde),
   brillo barrido en un único CTA, hint «dónde se activa mover» (mensaje de chat limitado a 1 cada 20 s, `:482-488`), lista de filas con
   thumb propio solo si hay más que filas visibles (`:1602-1607`) y nombres recortados con «…» tras medir columnas (`placeRows`).
7. **Doble montaje del panel** (ventana propia + `Settings.RegisterCanvasLayoutCategory`) con la misma función de construcción: para QDT vale
   si se quiere acceso desde Opciones > AddOns sin duplicar código.
8. **Localización por clave = inglés + `__index` de respaldo**: simple y sin dependencias; ver si QDT ya tiene su mecanismo (no comprobado).
9. **A evitar:** reposicionar ventanas de Blizzard con `ClearAllPoints` (QDT no necesita tocar ninguna); múltiples fuentes `CreateFont`
   propias y arte clásico con fallbacks (Craft ya aporta fuentes/iconos); `OnUpdate` por frame para todo (usar Weave).

## 8. Decisiones pendientes (para el agente principal / owner)

- Si se quiere reproducir el patrón «línea compacta → panel desplegable» en el HUD del Instance Tracker, hace falta un **boceto en lienzo**
  antes de código (memoria `feedback-diseno-antes-que-codigo`); este informe no lo propone como tarea.
- `N.LINGER` (default de `linger`) y las funciones `N.readable/N.call/N.IsMe` viven en otros archivos (Rolls.lua); no se leyeron, así que su valor
  exacto y su semántica de «readable» no están verificados aquí.

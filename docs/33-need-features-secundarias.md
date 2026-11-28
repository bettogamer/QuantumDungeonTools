# 33 - Need (PXY 0.9.12): funcionalidades secundarias, valoración para QDT

> Sesión 2026-11-28. Fuente: `F:\Games\World of Warcraft\_forever_\Interface\AddOns\Need\` (Interface 16001).
> Código de terceros **sin licencia declarada**: solo referencia, no se copia. Complementa `31-need-logica.md`
> (lógica) y `32-need-ui.md` (UI); aquí no se repite lo ya dicho, solo lo nuevo y la valoración.
> Leído completo: `History.lua` (780 l.), `Keys.lua`, `Bindings.xml`, `Gamepad.lua`; de `Options.lua` las líneas 186-255 y 890-1145; de
> `Panel.lua` 1100-1225 (cabecera de la lista), 1780-1810 y 2033-2108; de `Rolls.lua` 236-270, 715-790, 1026-1064.
> Escala de coste: S = <1 sesión corta, M = una sesión, L = varias sesiones. Riesgos "Forever 12.1.5" según las notas globales de taint.

## 0. Contexto del módulo QDT y correcciones a la lista del encargo

Alcance de QDT: panel pegado a la ventana Need/Greed de Blizzard, objeto + votos debajo, colapsa a "X lo ganó", precio configurable
(vendedor o subasta). Sin "% de mejora".

Nombres del encargo que **no existen literalmente** en Need (para no buscar fantasmas):
- "Show preview" no existe: es `Try it` (Raid 40 / Dungeon 5 / Several items) más `O:Preview()` automático (`Options.lua:190-192`).
- "Look: Match the game / Classic" es `Window style: Modern / Classic` (`Options.lua:994-997`). "Modern" = arte actual del juego, "Classic" = el viejo.
- "where the game puts them / somewhere I choose" es `Loot window position: Default / Custom / UI addon` (`Options.lua:1005-1013`), con el enlace `Reset spot`. La tercera opción ("UI addon") no estaba en la lista del encargo.
- "Always show the full list" es el tooltip del botón +/- de la cabecera (`Panel.lua:1179`) y una de las 3 variantes de `Show the full roll list` (hover / click / always).
- La cabecera de la lista tiene **cinco** botones hover: libro, chat (compartir), engranaje, +/- (no "flecha"), cerrar (`Panel.lua:1167-1222`).
- La "vista de detalle de un ítem" del libro **no es una vista aparte**: es la misma lista donde se despliegan en línea las filas de jugadores bajo la tarjeta (`History.lua:357-358, 201-205`).

## 1. El libro / Roll history (`History.lua`)

### 1.1 Qué hace (verificado línea a línea)
- **Fuente:** solo lee `N.Log()` (= `NeedDB.run.log`, `Rolls.lua:266-269`) o, en modo ejemplo, `N:SampleLog()` (`History.lua:172-178`). No persiste nada propio.
  El log lo escribe `recordLog` (`Rolls.lua:249-263`) al terminar cada tirada (con `drop.logEntry` para no duplicar si llegan datos tardíos), tope `N.LOG_MAX` (400 según informe 31).
  Entradas de demo (`drop.demo`) **no se registran** (`Rolls.lua:250`).
- **Ventana:** 380x480, `DIALOG`, arrastrable, no guarda posición (`SetDontSavePosition`), Escape la cierra vía `UISpecialFrames`, centrada +40 (`History.lua:19,226-259`).
  Cabecera 36 px con título + X, línea "Instancia  N items" en gris, caja de búsqueda, lista con scroll propio de píxeles (rueda 48 px, suavizado exponencial) y barra fina arrastrable.
- **Agrupación por jefe:** `build()` recorre el log en orden cronológico y abre sección nueva **cuando cambia `e.boss`** entre entradas consecutivas (`:182-209`), no por jefe único: un jefe que reaparece tras "Other loot" genera dos cabeceras.
  Cabecera = flecha (rota con `SetRotation`), nombre del jefe o `Other loot` si `boss` es nil, a la derecha "N items   hh:mm" con la hora de la **primera** entrada de la sección (`bossInfo`, `:504-507`; `section.t = e.t`). Hora respeta el CVar `timeMgrUseMilitaryTime` (`:47-55`).
  Plegable por clic (`folded` con claves débiles; la clave es la primera entrada de la sección, `:347`). Durante una búsqueda **no se pliega nada** y el contador muestra solo los que coinciden (`:199,505`).
- **Tarjeta de ítem (46 px):** icono 32 px con borde del color de calidad (`quality()`: campo `q`, o `|cnIQn:` del link, o `C_Item.GetItemInfo`, o color hex; `:86-108`), nombre con color de calidad, y debajo "✓ [icono de clase] Ganador  [icono Need/Greed] 87", o `Everyone passed` en gris (`winnerText`, `:111-122`).
  Tooltip del objeto al pasar; **Shift-clic enlaza al chat**; clic normal despliega/pliega las filas de jugadores (`:340-376`).
- **Detalle de jugadores (18 px/fila):** icono de elección (Need/Greed/Transmog; Pass sin icono), tirada, icono de clase, nombre coloreado ("Tú" si `me`), ✓ si ganador, y a la derecha `Main spec` (verde) / `Off spec` (gris) solo si la opción `spec` está activa (`specText`, `:141-146`; `fillPlayer`, `:484-502`).
  Orden: ganador, Need main < Need off < Transmog < Greed < Pass, tirada descendente, nombre (`sorted`, `:126-139`). El ganador lleva banda blanca al 10 %.
  Los que no eligieron nunca (WAITING) no se guardaron (`Rolls.lua:241`), así que **el libro no muestra "no respondió"**.
- **Buscador:** caja plana; filtra al teclear (`OnTextChanged`, `:707-720`) por nombre de ítem, nombre de jugador, "you" o ganador (`matches`, `:156-168`). Si coincide por jugador, abre solo las filas de esos jugadores resaltadas al 5 %. `Rebuild("end")` salta al final tras cada cambio.
- **Estado vacío:** texto "No loot rolls yet..." + botón `Show an example` (`:322-329, 616-627`). Con búsqueda sin resultados: `Nothing matches "x"`.
- **Modo Example:** `N:SampleLog()` (`Rolls.lua:1026-1064`) fabrica una raid ficticia: tabla `SAMPLE` de jefes con ítems (id, calidad, nombre, clases Need, clases off-spec), reparto de 40 jugadores (5 fijos + 35 de `RAIDERS`, incluido el jugador real como "tú"), tiradas deterministas por fórmula `(i*31+j*17)%100+1`, hora = hace 4 h + 40 min por jefe. No guarda nada. Abre desde el estado vacío, desde `/need history example`, o desde el botón libro de una tirada de prueba.
- **Rendimiento:** solo hay frames para las líneas visibles, con 3 pools (boss/item/player), búsqueda binaria de la primera línea visible (`:560-569`), `OnUpdate` a 0,25 s para absorber tiradas nuevas (`dirty`/`Changed`) y suavizar el scroll.
- **Persistencia y borrado:** el log vive en `NeedDB.run` y **se descarta al entrar a una instancia distinta** (`Rolls.lua:165-178` según informe 31): un solo run, nunca multi-run. **No hay botón de borrar** ni "limpiar historial": solo se pierde por cambio de instancia, por `Reset all` (recrea `NeedDB`, `Options.lua:200-208`) o por el tope de 400.
  El estado plegado/desplegado (`folded`/`expanded`) es de sesión (claves débiles), no persiste.

### 1.2 Valor, coste, riesgos
- **Valor para el usuario:** medio-alto en banda ("¿quién se llevó X? ¿cuánto saqué?"), bajo en mazmorra de 5 con 1-4 ítems por jefe. En QDT tiene un valor **distinto** y mayor: ya existe el historial de 20 runs; el loot por jefe encajaría **dentro del detalle de un run** (jefes con sus drops y ganadores), no como ventana aparte.
- **Coste:** log + captura (ya implícita en el módulo de votos: al terminar una tirada se guarda una entrada) = **S**. Vista simple "por jefe, plegable, ganador, ✓" con Craft (lista virtualizada innecesaria con <60 ítems por run) = **M**. Buscador = S añadido. Modo Example = S-M (hay que inventar datos y mantenerlos). Réplica completa tipo Need (pools, scroll propio, buscador, detalle, ejemplo) = **L**; no hace falta: Craft aporta ScrollArea/lista.
- **Riesgos Forever 12.1.5:** (1) los nombres de jugador del `C_LootHistory` llegan legibles según Need, pero **no medido por nosotros**; sin eso el libro queda vacío o sin nombres. (2) `UnitClass` secreto en 12.1: Need pasa la clase por `call()` y cae a color por defecto; copiar el criterio (guard + `pcall` antes de indexar `RAID_CLASS_COLORS`). (3) El nombre del jefe sale de `C_LootHistory.GetInfoForEncounter` (informe 31): sin target/GUID, correcto en Forever. (4) Guardar `link` en SavedVariables: Forever colorea links con `|cnIQn:` (`History.lua:89`); si el cliente cambia el formato la calidad cae a `C_Item`.
- **Recomendación:** **v1: solo la captura** (guardar entrada por ítem: jefe, ítem, ganador, tirada, pass). **Después (v1.1):** vista dentro del detalle del run del Instance Tracker (jefe -> ítems -> ganador, desplegar jugadores). **No v1:** buscador, modo Example con datos inventados (usar el modo Try del propio módulo), ventana independiente.

## 2. Mando (`Gamepad.lua`)

### 2.1 Qué hace
Solo actúa si `InputUtil.IsGamepadUIEnabled()` (beta de Forever) y fuera de combate (`Gamepad.lua:17-21,206`). Hay **dos** piezas distintas:
1. **Lista junto al panel de rolls del mando** (en `Panel.lua:2033-2108`, no en Gamepad.lua): con Gamepad UI el juego **oculta GroupLootFrame1..4** y muestra `GamepadGroupLootRollFrame` (tarjetas con D-pad, A/X/B). Need no toca ese panel ("moverlo molestaría al foco") y cuelga la lista del ítem seleccionado al lado, abierta del todo (no hay ratón). Engancha `DoFullRefresh`, `SelectRelativeRoll` y `OnHide` con `hooksecurefunc`; lee `waitingRolls`, `selectedRollIndex` y `ScrollBox:GetFrames()` bajo `pcall` + `readable`.
2. **Navegación de las ventanas de prueba y de las opciones** (`Gamepad.lua`): `SmartNavigation:RefreshButtonGroups` para que el stick alcance los botones de Need (`:48-59`), saltos con `SmartNavigation_AddJumpNavigationOverride` y `SMART_NAV_INPUT_DIRECTION` entre Need/Greed/Pass y la lista de las ventanas **de prueba** (`:75-194`; son botones de **Need**, no del juego), `Settings.OpenToCategory` para que `/need` abra los ajustes dentro de las opciones del juego (alcanzables con mando) (`:61-73`), y un aviso único "Need now works with controllers! (BETA)" que se cierra solo a los 10 s o con Menú/Escape (`:219-311`).
   Extra: por qué NO usa popups del juego: en modo mando, abrir uno desde un addon provocó "blocked from an action only available to the Blizzard UI" (`:222-226`) -> **riesgo de taint real documentado por el autor**.
- No hay bindings de mando propios: **Need no implementa ninguna acción nueva de mando**, solo hace alcanzable su UI y muestra información junto al panel nativo.

### 2.2 Valor, coste, riesgos
- **Valor:** bajo para el grueso de usuarios (mando es beta en Forever); alto para quien juega con mando, porque en ese modo la ventana Need/Greed que QDT quiere "pegar" **no existe** (se sustituye por `GamepadGroupLootRollFrame`): **sin soporte, nuestro módulo no mostraría nada con mando**.
- **Coste:** mínimo viable = detectar `IsGamepadUIEnabled()` y **degradar con gracia** (no anclar a frames que no existen, o anclar al panel del mando) = **S**. Anclaje al panel del mando + lectura de la tarjeta seleccionada = **M**. Navegación SmartNavigation completa (saltos, stops, rescan) = **L** y muy dependiente de internos de beta.
- **Riesgos:** (a) APIs beta (`GamepadGroupLootRollFrame`, `waitingRolls`, `selectedRollIndex`, `SmartNavigation_*`) pueden cambiar sin aviso; Need protege todo con `type(...)`/`pcall` y degrada en silencio. (b) Mover/anclar a frames del mando puede romper su foco (el autor evita tocarlo). (c) Popups del juego desde addon en modo mando = bloqueo (documentado por Need). (d) Nada de lo visto toca secret values nuevos más allá de `rollID` (`N.readable`).
- **Recomendación:** **v1: solo detección y degradación** (si hay mando, no romper ni errores; el panel se oculta o se ancla a un punto fijo). **Después:** anclaje al `GamepadGroupLootRollFrame` si hay demanda. **No:** SmartNavigation/saltos.

## 3. Atajos (`Keys.lua` + `Bindings.xml`)

Cuatro bindings en la categoría ADDONS del juego (cabecera NEED), **sin tecla por defecto** (`Bindings.xml:2-12`, `Keys.lua:1-3`):

| Acción | Efecto (`N.Hotkey`, `Keys.lua:29-49`) |
|---|---|
| `NEED_HISTORY` | Abre/cierra el libro (`History:Toggle(false)`). |
| `NEED_LAST` | Si hay listas a la vista, las cierra (`N:Dismiss()`); si no, trae de vuelta las últimas tiradas (`Options:ShowLast` -> `N:Reopen`). |
| `NEED_FULL` | Alterna `details` entre `always` y `hover` y lo dice por chat. |
| `NEED_OPTIONS` | Abre/cierra la página de ajustes. |

Además, página "Hotkeys" en las opciones de Need: clic en caja + pulsar tecla (clic derecho borra), con `SetBinding`/`SaveBindings(GetCurrentBindingSet())`, rollback si falla, aviso si pisa otra acción, bloqueo en combate, ignora teclas meta (`Keys.lua:51-137`); `UPDATE_BINDINGS` refresca la página (`:139-145`). Los nombres salen de globals `BINDING_NAME_*` (`:11-15`).

- **Valor:** bajo-medio. El único realmente útil durante una tirada es `NEED_LAST` (recuperar el resultado que se cerró). Los demás son atajos a ventanas.
- **Coste:** declarar bindings (`Bindings.xml` + 3 globals por acción) = **S**. La captura propia de tecla (keyBox con rollback) = **M**; **innecesaria**: el panel de Keybindings del juego ya sirve.
- **Riesgos:** ninguno de taint de secrets. `SetBinding` en combate está bloqueado (Need lo comprueba). Un `Bindings.xml` mal formado rompe la carga del addon entero -> probar con `luac`/xml válido y recarga.
- **Recomendación:** **v1: 1 binding** ("mostrar/ocultar último resultado de votación") si el panel colapsa solo; **no** captura de tecla propia, **no** `NEED_FULL`. QDT tiene ya su propio esquema de ajustes (revisar si usa `Bindings.xml`: no comprobado).

## 4. Las 17 opciones (`Options.lua` + `Panel.lua:16`)

Defaults de `N.DEFAULTS` (`Panel.lua:16`, `N.LINGER = 2` en `Rolls.lua:13`, límites 1-60 en `Panel.lua:19`). Páginas según `build()` (`Options.lua:976-1116`). Son 16 claves de UI + `unfold` (que comparte fila con `details`).

| # | Clave | Etiqueta en UI | Default | Efecto | Coste QDT | Rec. |
|---|---|---|---|---|---|---|
| 1 | `picked` | Loot window after you roll | `shrink` | keep = la ventana se queda entera; shrink = solo la línea; hide = desaparece (ver §5.2) | S | **v1** (versión reducida, 2 valores) |
| 2 | `linger` | Keep results for | 2 s (1-60) | cuánto permanece el ganador a la vista | S | **v1** (es exactamente el "colapsa a X lo ganó") |
| 3 | `look` | Window style | modern | Modern/Classic: arte, borde por calidad (modern) u oro/plata (classic) | L (arte doble + fallbacks) | **No** (paleta única de QDT) |
| 4 | `size` | Loot window size | 1 (0,6-1,6) | escala de las ventanas del juego (`SetScale`) | S | **No** (no tocamos la ventana del juego) |
| 5 | `spot` | Loot window position | loot | loot = donde el juego; free = arrastrable y guardado; addons = otro addon las coloca y Need cuelga una línea debajo | M-L | **No** (nuestro panel va pegado a la ventana; ver riesgo de EllesmereUI) |
| 6 | `combat` | Hide loot rolls in combat | show | wait = alpha 0 + fuera de pantalla durante combate, vuelven al salir o con <=15 s | M | **No** (no ocultamos la ventana del juego; solo el panel) |
| 7 | `details` | Show the full roll list | hover | hover / click / always (el panel de filas se despliega al apuntar, clic o siempre) | M | **No** como opción; **v1** como diseño fijo (siempre visible) |
| 8 | `unfold` | (misma fila, "On click") | point | cómo se abre en hover: al apuntar o con clic | S | No |
| 9 | `opens` | Roll list opens | below | below/above/left/right: de qué lado se despliega la lista | M | **No** (siempre debajo, requisito del encargo) |
| 10 | `listSize` | Roll list size | 1 (0,6-1,6) | escala de la lista propia | S | Después (escala global del panel) |
| 11 | `rightMin` | Right-click to shrink | off | clic derecho reduce/restaura un ítem a una línea | S | Después |
| 12 | `spec` | Show main / off spec | show | muestra "Main/Off spec" en Need | S | **v1 si el dato llega** (`NeedMainSpec`/`NeedOffSpec`, informe 31) |
| 13 | `upgrades` | Upgrade % for others | off (BETA) | % de mejora por jugador | L | **Fuera** (ya excluido) |
| 14 | `ah` | Auction house price | hide | precio de subasta (Auctioneer/AuctionMaster/Auctionator/TSM) con edad | M | **v1** (modo "subasta"); modo "vendedor" lo añadimos nosotros |
| 15 | `boe` | BOE label | hide | etiqueta BOE | S | **v1** (da contexto al precio) |
| 16 | `fun` | Fun effects | on | celebración con 100/1 (estrella girando/calavera) | M | **No** (solo con Weave si el owner lo pide) |
| 17 | `chat` | Hide roll spam in chat | show | oculta líneas de tirada del chat (el ganador sigue) con `AddMessageEventFilter` | S, pero riesgo | **No** (filtra chat; chat puede ser secreto en 12.1) |

Notas:
- `rightMin`, `listSize`, `size` y `look` existen porque Need **sustituye y reposiciona** la ventana del juego. QDT no, y de ahí que 8 de las 17 opciones desaparezcan de golpe (3, 4, 5, 6, 8, 9, 13, 17) por diseño del módulo.
- `Reset all` recrea `NeedDB` conservando solo `notice/padNote/addonTip` (avisos ya vistos) y llama `ResetSpot` + `Apply` (`Options.lua:200-208`). Es un botón flojo: no pide confirmación. Coste S; **v1**: sí un "Restaurar valores" con confirmación en nuestro panel de ajustes (si Craft lo hace trivial).
- Persistencia: `N.Set` aplica al instante (re-`Apply`) y valida con `VALID` (`Panel.lua:27-43`), lectura segura `N.Get` (`:48-59`). Patrón correcto; en QDT ya tenemos el nuestro (no comprobado aquí).

### 4.1 Botones y acciones de las opciones
| Botón | Qué hace | Rec. |
|---|---|---|
| Show last rolls | `N:Reopen()`: recupera las tiradas ya cerradas/ocultas (hasta `N.recent`); si no hay, avisa por chat (`Options.lua:194-198`) | S, **después** (solo si el panel colapsado puede perderse). Equivale a `NEED_LAST`. |
| (Show) preview / Try it | `O:Preview()` muestra lo último o un demo al abrir la página para ver cambios en vivo (`:190-192`); Try it = 3 botones Start (40/5/4 ítems) con tiradas de prueba que además se pueden elegir | **v1: un único "Probar"** (S-M). Muy valioso para validar el diseño sin mazmorra y acorde a la regla de pruebas agrupadas. Los demos **no entran** al log. |
| Roll history | abre el libro (`:958-962`) | ver §1 |
| Look Match the game / Classic | `look` | No (ver tabla) |
| Where loot windows show + Reset spot | `spot` + `Panel:ResetSpot()` | No |
| Size | `size` | No |
| Always show the full list | botón +/- de la cabecera, alterna `details` | No (siempre visible) |
| Reset all | ver arriba | S, v1 con confirmación |

## 5. `Panel.lua`: cabecera de la lista y vista "shrink"

### 5.1 La línea / cabecera ("Brakka wins 87" + botones)
- La línea (15 px + padding, `COMPACT` 29 px) muestra a la izquierda el **resumen** de `summary()` (`Panel.lua:292-321`, resumido en informe 32 §1.2): "Brakka gana + icono + tirada", "Everyone passed", "Roll finished" o contadores por tipo + "N choosing". A la derecha, las etiquetas BOE/precio/edad (`l.tags`, `:1121-1124`).
- Al pasar el ratón, los botones sustituyen a las etiquetas (anchos reservados por `headerCap`). De derecha a izquierda (`:1165-1222`):
  1. **Cerrar** (X roja): descarta ese ítem (`N:Dismiss(drop)`); solo visible cuando la ventana del juego ya se fue.
  2. **+/- (`l.shrink`)**: alterna `details` entre `always` y `hover`; el tooltip dice qué hará ("Always show the full list" / "Show the list only when pointed at/clicked").
  3. **Engranaje**: abre/cierra la página de opciones de Need.
  4. **Chat (`l.share`)**: publica el resultado en el chat de grupo, **solo a clic y una vez** por ítem (`drop.shared`); el icono se atenúa tras compartir. Texto "X won [item] (Need 87)" o "Everyone passed on [item]" (`Rolls.lua:1066-1120`). Con `InChatMessagingLockdown` y `pcall(send)`.
  5. **Libro**: abre el historial (con datos de ejemplo si el ítem es una prueba).
- En Need los botones solo aparecen con hover: el estado de ratón se decide en el ticker (`:2554-2575`).
- **Valor/coste/riesgo:** 
  - Cerrar (S): útil, **v1**. 
  - Compartir en chat (S-M): útil en grupos mixtos ("yo gané"), pero **requiere `InChatMessagingLockdown` + `pcall`**; el envío es de acción del usuario, sin riesgo de secretos. **Después**.
  - Engranaje (S): atajo a ajustes del módulo; **v1** si hay una página de ajustes.
  - Libro (S si existe el historial): **después** (§1).
  - +/- details: **no** (no tenemos modos de despliegue).

### 5.2 La vista "shrink" tras elegir
- Al elegir, el juego cierra su ventana. Need detecta que el `drop` ya no tiene `frame` y, según `picked` (`shrinks()`/`hides()`, `Panel.lua:1794-1807`):
  - **keep**: crea una **copia propia** del cartel (icono, nombre, dados, barra de tiempo, con texturas del juego) en el mismo sitio; la lista sigue debajo.
  - **shrink** (default): queda solo la **línea** (un renglón) con el icono del ítem a la izquierda (`l.item`, `:1116-1120`) y el resumen. Si el ratón la apunta, se despliega.
  - **hide**: el ítem y su línea desaparecen; `Show last rolls` los trae de vuelta como líneas (`Rolls.lua:771-790`).
- Las tiradas de **prueba** nunca se encogen mientras falte elegir (`stillToPick`, `:1785`).
- Un clic derecho con `rightMin` conmuta cada ítem entre línea y ventana (`drop.small`).
- Tras terminar, `linger` (2 s por defecto) cuenta; mientras el ratón apunta al ítem, `N:Hold` impide que desaparezca (`Rolls.lua:743-748`).
- **Comparación con lo que queremos:** nuestro colapso "X lo ganó" es el `shrink`, pero **sin la copia de cartel** (la ventana del juego se cierra sola; no la reconstruimos). Lo que sí merece copiarse como idea: (a) `N:Hold` al apuntar con el ratón, (b) no pisar el slot al desaparecer la ventana del juego (interpolación de posición de la línea, `Panel.lua:2268-2282`; en QDT, `Weave.tween`), (c) `stillToPick` para pruebas.
- **Riesgo Forever 12.1.5:** anclarse al `GroupLootFrameN` y leer su posición exige `readable`/`pcall` en `GetPoint`/`GetTop` (lo hace Need: `stillOurs`, `:1757-1761`). Con mando, esas ventanas no existen (§2).

## 6. Tabla resumen de recomendaciones

| Funcionalidad | Coste QDT | Riesgo 12.1.5 | Rec. |
|---|---|---|---|
| Captura del log por ítem (jefe, ganador, tirada, pass) | S | medio (nombres del history sin medir) | **v1** |
| Libro con jefes plegables / buscador / ejemplo | L | bajo | **No v1**; vista por jefe dentro del run en v1.1 |
| Mando: detección y degradación | S | medio (beta) | **v1** |
| Mando: anclaje al panel del mando / SmartNav | M / L | alto (beta, taint) | Después / No |
| Atajo "último resultado" | S | nulo | **v1** (opcional) |
| Captura propia de teclas, NEED_FULL | M | bajo | No |
| `picked` shrink/hide + `linger` | S | bajo | **v1** |
| `spec`, `boe`, precio (`ah`) | S / S / M | bajo (`C_Item.GetItemInfo`, API de addons de subasta) | **v1** |
| Try/preview con datos inventados | S-M | nulo | **v1** (uno solo) |
| `look`, `size`, `spot`, `opens`, `combat`, `fun`, `chat`, `upgrades` | S-L | variable | **No** |
| Botones cabecera: cerrar, engranaje | S | nulo | **v1** |
| Botón compartir en chat | S-M | bajo (lockdown) | Después |
| Reset all (con confirmación) | S | nulo | **v1** |

## 7. Decisiones pendientes para el owner
1. **¿Se guarda el log de loot dentro del registro de runs (20) o solo del run actual como Need?** Afecta al esquema SavedVariables y al límite de tamaño. (Recomendación: dentro del run, con tope por run.)
2. **¿Soporte de mando en v1?** Sin él, con Gamepad UI el módulo no muestra nada (las ventanas Need/Greed no existen). Decidir entre "degradar" (S) o "anclar al panel del mando" (M).
3. **¿Atajo (binding) para recuperar el último resultado?** Depende de si el panel colapsado puede desaparecer antes de que el usuario lo vea (`linger`).
4. **Lo que sigue sin medir en Forever** (cualquier cosa de §1-§2 depende de ello): que `C_LootHistory` entregue nombres/clase/tiradas públicos dentro de mazmorra; que `GroupLootContainer.rollFrames` exista y se pueda anclar sin taint; qué ocurre con `GetPoint` de esas ventanas dentro de combate. Hacer una sonda `/qdt check` antes de diseñar.
5. Verificar que en el cliente de Forever el "ejemplo del libro" no es necesario: nuestro "Probar" ya cubre la validación visual.

## Dudas / no verificado
- No leí `Options.lua` 1-186 ni 255-890 ni 1145-1296 (popups, controles, escenas animadas), ni `Panel.lua` fuera de los rangos citados; los datos de `fillClassic/fillModern`, `newCopy` y `NewScene` vienen del informe 32.
- Valor de `N.LOG_MAX` y detalles de `CheckRun` tomados del informe 31 (no re-leídos aquí).
- `Show preview`, `Match the game` y `somewhere I choose` no existen como cadenas en el código de Need (grep sin resultados); el mapeo es por función.
- No he medido nada in-game: todo lo anterior es lectura de código.

---

## Estado y decisiones del owner (2026-11-28)

- **Aceptadas las recomendaciones de este informe** (owner: «de acuerdo con tus recomendaciones»).
  v1 = lista de votos pegada a la ventana del juego, tarjeta propia tras votar, una línea al
  entregarse, `linger`, spec, BOE, precio **elegible vendedor / subasta / nada** (subasta: Auctionator,
  TSM, Auctioneer, AuctionMaster; sin ninguno, cae a vendedor), «Probar con un ejemplo», «Ver el último
  resultado» (botón + atajo sin tecla), Restablecer, mando solo detectar y avisar.
- **Fuera:** % de mejora, aspecto/posición/tamaño de la ventana del juego, `opens`, `rightMin`, `fun`,
  filtro del chat y compartir en chat (después), libro propio (el botín por jefe irá al detalle del
  Historial, v1.1). Contador de victorias y ocultar en combate: después.
- **El owner da por buena la mecánica de detección de Need** (START_LOOT_ROLL + C_LootHistory /
  LOOT_HISTORY_UPDATE_DROP + CANCEL_*): no hace falta sonda previa.
- **Lienzo:** página «Botín (votaciones)» (artboards LootFlujo y LootVarios, con notas de
  animación) y «Ventana principal» › AppBotin (ajustes). **Diseño APROBADO por el owner (2026-11-28).** Siguiente paso: plan de hito y
  código en sesión nueva.

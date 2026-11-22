# 29 · Crítica de la ventana principal (Home, Minimap Lens, Historial) — 2026-11-21

Encuadre: 3 capturas in-game (ventana ~770 px, contenido útil ~505 px) y la queja del owner «labels sobrepuestos». Un solo patrón explica casi todo: **textos `SetWordWrap(false)` sin ancla derecha, o con ancho fijo a escala de la ventana de 980**, sobre un hueco que a 770 px no alcanza. Craft no tiene culpa en nada de esto (todo es código propio); no hace falta FR.

Aviso previo (🟡, confirmar): `core/Style.lua:104` dice `minWidth = 820` y las capturas miden ~770 px. O la captura va reducida (escala de UI) o el mínimo no se aplica. Pedir `/run print(QDT window:GetWidth())` o el dato al owner antes de elegir la anchura de diseño. Con 820 el hueco útil sería ~560 px: mejora poco, los arreglos de abajo valen igual.

Ninguna captura contradice una decisión D-N: `docs/ux-pantallas.md` es plantilla vacía, el diseño vive en el lienzo (artboards «Instance Tracker · Historial», Home, Lens). Los números "de artboard" (150 slider, 42 valor, fr de columnas) están pensados para el ancho ancho. Todo lo de la sección 1 es **fallo de implementación**: el diseño no pide solaparse ni cortar en seco.

---

## 1. Fallos de implementación (arreglo directo)

### 1.1 Home · bloque OPEN: subtítulo pasa por debajo del botón — 🔴
- **Se ve**: "100 runs of the account, with filters", "Shows on its own inside a dungeon", "Unlocks the widget and the alerts" corren bajo Open/Show/Move; el botón (translúcido, Move deshabilitado) deja ver el texto detrás.
- **Causa**: `wow/MainWindow.lua:141-143`: `h` (subtítulo) solo tiene ancla TOPLEFT, sin límite derecho; `k` (título, :138-140) igual. El botón se ancla después (:146-148, RIGHT de la fila, ancho mín. 78) y no condiciona nada. Columna de ~240 px, texto de ~250.
- **Arreglo**: crear el botón antes que los textos y anclar `k` y `h` con `SetPoint("RIGHT", bf, "LEFT", -8, 0)` (`h` ya es `SetWordWrap(false)` vía `kit.newText`, Kit.lua:37, así que truncará con "…" en vez de invadir). Además `h` a 1 línea: queda en 11 px. En español los subtítulos son aún más largos (Locale 557-563): al truncar, mover el detalle completo a `tooltip` del botón o de la fila, o acortar el copy («100 runs, con filtros»).

### 1.2 Minimap Lens · rejilla de 2 columnas: etiquetas a 1-2 letras — 🔴
- **Se ve**: "O…" (Opacity), "Vs…", "Un…", "Magnifier…", "Where the…"; "Hide herbs and ores" sí cabe porque su control (Switch) es pequeño.
- **Causa**: `modules/MinimapLens/wow/Page.lua:23` `SLIDER_W, VALUE_W = 150, 42` (medidas del artboard ancho) y `:217-247`. En celda de ~253 px: izquierda 16+punto+10 ≈ 30 px; derecha 16+42+10+150+10 = 228 px → a `k`/`h` (:263-270, anclados `RIGHT` al control) les quedan ~25 px. Mismo problema en el Select de "Magnifier corner" (ancho 150, :239-240) .
- **Arreglo**: anchos de control **proporcionales a la celda**: en `layout()` (:309-319) pasar el ancho de celda y fijar `slider/select width = clamp(cellW * 0.38, 96, 150)` (el slider de Craft acepta `SetWidth` al frame; si no, recrear no; probar `ctrl:SetWidth`). Reservar un mínimo de texto: `labelMin = 110`. Si no cabe ni así (<~240 px de celda), caer a **una columna** (rows = #CELLS en `buildFold` :297, bodyH :304, y `layout()` según `body:GetWidth()`): es el mismo patrón que ya usa `HistoryTab.layoutBar`: degradar por medida, no truncar.
- Sub-hallazgo: el hint "Under 100%, caves may show blank: reopen the lens" (Locale 188) es largo incluso con espacio: 11 px, 1 línea; mover a tooltip del control o acortar a «Under 100% caves may look blank».

### 1.3 Minimap Lens · descripción de cabecera cortada ("Leaving the dunge") — 🟡
- **Se ve**: el subtítulo corre fuera de la ventana por la derecha.
- **Causa**: `wow/MainWindow.lua:84-86`, `pageHeader`: `s` sin ancla derecha, sin wrap; el copy `LENS_P_SUB` (Locale 174-175) son ~110 caracteres. El regla se ancla a `s` (:88), así que tampoco puede crecer en alto.
- **Arreglo**: anclar `s` también a `page` RIGHT `-WIN.padX` y `s:SetWordWrap(true)` (2 líneas máx., `SetMaxLines(2)`); la regla ya cuelga de `s` y bajará sola. Alternativa de copy (preferible, es subtítulo): partir en dos frases y dejar solo «The big minimap when you ask for it: key, magnifier or /qdt lens.» Lo que se corta hoy ("Leaving the dungeon puts it back") es justo la frase que tranquiliza al usuario: no perderla.
- Mismo patrón, ⚪: "EllesmereUI resets the minimap: the lens re-applies it and warns y…" (`P.ownerHelp`, Page.lua:154): texto informativo cortado; con wrap a 2 líneas (o ancho limitado + altura de bloque) se lee entero. Y en Home la descripción del módulo ("Run time, records, gold and XP, i…") se corta: aceptable si es resumen, pero hoy pierde la mitad de la frase; limitar el copy a lo que cabe.

### 1.4 Historial · pie: «9 runs · mean … · record 42:05» se monta sobre «Instances last hour 0/10» — 🔴
- **Se ve**: el texto izquierdo termina encima de la etiqueta de la hora, ilegible.
- **Causa**: `modules/InstanceTracker/wow/HistoryTab.lua:305-317`. `footLeft` (:305-306) no tiene ancla derecha; `footHour` se ancla con RIGHT en el CENTER del pie (:312) y `footHourNum` a su derecha (:315): posición fija a mitad, sin saber lo que mide el izquierdo (~190 px) ni el derecho (`kept`, ~200 px, :307-309). Tres textos (190 + 125 + 200 + huecos) suman más que los ~505 px.
- **Arreglo**: reflujo por medida, como `layoutBar`: (1) `kept` más corto («Last 100 kept», es copy secundario; ya en Locale 307 y 612); (2) cadena de anclas en vez de CENTER: `footLeft` LEFT; `kept` RIGHT; `footHourNum` a la izquierda de `kept` y `footHour` a la izquierda de `footHourNum`; (3) `footLeft:SetPoint("RIGHT", footHour, "LEFT", -12, 0)` para que, si algo falla, trunque en vez de solapar. Con "Last 100 kept" (~80 px) caben 190+125+80+huecos ≈ 430 px. Si aún no cabe: pintar «Last hour» (no «Instances last hour») sólo en el pie.
- Hallazgo adyacente (⚪): `summary` cuenta `count` con las sin terminar pero la media/récord solo con las terminadas (History.lua:166-178): «9 runs · mean 59:05» mezcla universos. Propuesta mínima: «9 runs (3 unfinished) · mean …». Es copy, no diseño.

### 1.5 Historial · cabeceras y celdas truncadas; la FECHA pierde la hora — 🔴
- **Se ve**: "Chara…", "vs. re…", "Dea…", "unfini…", y las fechas "13 nov 21…" idénticas ×3: no se ve la hora, que es lo que distingue las runs del mismo día.
- **Causa**: `core/History.lua:184-188` pesos `fr` + `History.columns` (:192-205): reparto proporcional de ~433 px libres (505 − 2·4 padding − 8·8 gaps): date 1.1 → **59 px**, char 0.9 → 49, delta 0.8 → 54, deaths 0.6 → 37, group 1.5 → 81. "19 nov 22:14" a 12 px medium mide ~75 px, "unfinished" ~55, "Character" (11 semibold) ~58. Y `newCell` (HistoryTab.lua:86-91) corta en seco sin ellipsis visible y sin tooltip.
- **Arreglo (implementación, sin tocar el diseño)**: pasar de `fr` puro a **ancho mínimo por columna + fr para el reparto del sobrante**: `{ key="date", min=78 }, char 62, time 44, delta 62, deaths 44, xp 60, gold 76, rep 34, group = resto (min 70)`. Suma de mínimos excepto group ≈ 460 + gaps 64 + pads 8 = 532 > 505. **No caben los 9 a 770 px con textos completos aunque se afine**: por eso el arreglo honesto es el de la sección 2 (reducir columnas). Mientras tanto, lo que sí se arregla ya y sin lienzo: (a) `date` con ancho mínimo para que la hora nunca se corte (es el dato de orden); (b) cabeceras con claves cortas en `L.IT_H_COLS` ("Char.", "vs rec.", "Deaths"→"☠"/"Dth", "Rep.") (Locale 299, 604); (c) `SetMaxLines(1)` + tooltip con el texto completo en la celda truncada (hoy el usuario no puede recuperar lo cortado); (d) el delta "unfinished" → "—" + tono `pending` ya basta (la fila ya se distingue por Time "—"), o "unf." Eso evita el truncamiento más feo.
- Nota: las filas anteriores a F6 muestran "—" en Personaje (`History.row`, :139; docs en cabecera de History.lua:6): es dato antiguo, no fallo.

---

## 2. Propuestas de diseño del historial (pasan por el lienzo; no decido, solo viabilidad)

Contexto medido: hoy `History.row` muestra **todas** las runs guardadas (terminadas y no) y no hay filtro de estado; la tabla son 9 columnas en filas de 32 px, pool fijo con posición `i * histRowH` (HistoryTab.lua:108), sin interacción por fila (no hay OnEnter, ni hover, ni detalle). `Detail.lua` es solo el tooltip del **widget** (pace, rep, récords), no hay detalle por run guardada.

**Premisa común**: a ~505 px no caben 9 columnas legibles (sección 1.5). Cualquier columna nueva (mazmorra, rol) exige quitar otra o cambiar el modelo de fila. Orden de viabilidad que recomiendo: **A) fila de 2 líneas + tooltip por fila**, B) día como separador, C) columnas con prioridad de ocultación.

### a) Columna de mazmorra (con las alas: «Scarlet Monastery: Library»)
Datos: `run.name` ya está en el row (`History.row`, :140) pero **no se pinta** (no hay columna `dungeon` en COLUMNS). Con alas el nombre mide ~170 px: no cabe como columna más.
- **Mi propuesta**: fila de **dos líneas** (altura 32→40-44): línea 1 = mazmorra (cream, 12 px) + dificultad atenuada; línea 2 = fecha/hora (sand, 11 px). Date y Dungeon comparten celda; se gana el hueco sin perder columna. Coste: `histRowH` (Style.lua:120), `getRow` y la cabecera. Es el cambio de mayor impacto en lectura (la pregunta "¿qué mazmorra fue?" hoy no tiene respuesta en la tabla).
- Alternativa: columna Dungeon truncada con tooltip, quitando Rep (casi siempre "—") para pagar el ancho. Peor: sigue truncando.
- El filtro Dungeon ya separa las alas (History.dungeonKey, :25-33), pero **el nombre de la opción del Select es solo `t.name`** (`History.options`, :54): comprobar en captura que dos alas no salen duplicadas con el mismo label.

### b) El grupo no se lee en estrecho
Hoy: `group` = string de nombres ordenados, `groupLabel` los junta con ", " (History.lua:119-125), en una columna de 81 px: "Aleksandr, Ar…" no informa.
- **Mi propuesta**: sacar el grupo de la tabla y llevarlo al **tooltip de fila** (lista completa, 1 por línea) + en la fila solo un indicador compacto: nº de acompañantes («+4») o «Solo». Si el owner lo quiere visible: segunda línea de la fila de a) con nombres en `muted` truncados con «+2».
- Viabilidad: tooltip de Craft ya se usa en UI.lua (Craft.Tooltip, ver Detail/UI); añadir `OnEnter/OnLeave` a la fila (getRow, HistoryTab.lua:103-121) es barato.

### c) No se ve el orden por fecha
Dos causas distintas: (1) la hora se corta (1.5, arreglo directo); (2) **el orden de la lista es el de guardado, no el de la fecha mostrada**: `History.row` pinta `finishedAt or endedAt or startedAt` (:138), y las sin terminar usan otra marca que las terminadas; la lista se filtra manteniendo orden de guardado (`History.filter`, :73-85), nunca se reordena. Si el orden de guardado y el mostrado divergen, la columna parece desordenada.
- **Mi propuesta**: (i) ordenar explícitamente por la marca mostrada, descendente (en `History.row`/`filter`, lógica pura, testeable); (ii) **separadores de día** en la tabla: una línea «Hoy», «Ayer», «13 nov»; el campo fecha de cada fila queda solo en hora («22:14»), que cabe en 40 px y resuelve medianoche/mañana/tarde de un vistazo. Coste: filas heterogéneas (separador + run) y `getRow` pasa de `i*rowH` a posición acumulada; `History.dateLabel` se divide en `dayLabel`+`hm`.
- Alternativa más barata: añadir el día de la semana («jue 19 nov 22:14») y ensanchar la columna, sin separadores.

### d) Runs incompletas como opción (ver / no ver)
Hoy: **se ven siempre** (3 de 9 en la captura, con "unfinished" en gris); se guardan «al terminar una mazmorra o al salir con algún jefe muerto» (Locale 308). **No existe ningún filtro de estado** (filtros: dungeon, difficulty, char; `activeFilter`, HistoryTab.lua:77-81). Dato de producto: pedir «ver/no ver» implica probablemente que el defecto sea **no verlas**, lo cual cambia el comportamiento actual y la cuenta del pie.
- **Mi propuesta**: un 4.º control en la barra, pero la barra ya es el límite (`layoutBar` encoge los selects y manda la hora al pie a este ancho). Cabe como **Craft.Checkbox/Switch «Show unfinished»** a la derecha en la misma barra, o mejor en el **pie** (junto al contador: «9 runs (3 unfinished)  [x] show»), liberando la barra. Lógica: `filters.unfinished = bool` en `History.filter` (puro, testeable) y reflejo en `summary`.
- Decisión del owner: defecto (¿mostrar o no?) y si afecta a media/récord (hoy ya no cuentan, `summary` :166-178).

### e) Roles del grupo (tanque/healer/dps)
Qué se guarda hoy: **solo nombres**. `Tracker.lua:161-174` (`GroupKey`) recorre `party1..4`, toma `UnitName`+realm con guardas de secreto y devuelve `Detail.groupKey(names)` (`core/Detail.lua:29-38`: nombres ordenados y unidos con coma). `SampleGroup` (Tracker.lua:177-182) lo guarda en `run.group` mientras la run está viva. **El propio jugador no está en el grupo** (solo party1-4) y no se guarda clase ni rol. Ese string se usa también como firma para «récord con este grupo» (Detail), así que **no se debe cambiar su formato**.
- **Viabilidad del rol**: `UnitGroupRolesAssigned("partyN")` es legal en party (en 12.1 solo es secreta fuera de party/raid; CLAUDE global), así que con `pcall` + `issecretvalue` primero, como el resto de `GroupKey`, es seguro. **Riesgo real no de taint sino de dato**: el rol solo vale si lo asignó el LFG o el líder; en grupos armados a mano suele ser `"NONE"`. Y en WoW Forever (motor clásico con flags retail) hay que **medir in-game** que la API exista y qué devuelve (pedir una run con `/run print(UnitGroupRolesAssigned("party1"))`). Sin esa medida no lo consideraría fiable.
- **Mejor dato barato**: guardar también la **clase** (`UnitClassBase("partyN")`; en party no es secreta, mismo guarda) → permite pintar nombres con color de clase (lectura inmediata, sin columnas) y el rol cuando exista.
- **Modelo**: campo nuevo aparte, p. ej. `run.members = { {n="Ann-Realm", c="PALADIN", r="TANK"} ... }` incluyendo al jugador; añadirlo a la lista de campos de `Run` (`core/Run.lua:35`) y a `toTable/fromTable`. Las runs antiguas no lo tienen → la UI degrada a nombres (`History.groupLabel`). SavedVariables: 100 runs × ≤5 miembros, irrelevante.
- **Mostrarlo sin columnas**: tooltip de fila (como en b): una línea por miembro con icono de rol (los de Blizzard `UI-LFG-ICON-ROLES` / glyphs de Craft si existen; si no, texto T/H/D con color) y nombre en color de clase. En la fila, un indicador de composición compacto («T·H·3D»). Si el rol es `NONE`, mostrar clase solamente.
- Fuera del encuadre, solo idea de producto: un filtro «con [amigo]» salido de los mismos miembros.

### Resumen de costes (de menor a mayor)
1. Pie: copy corto + cadena de anclas (1.4) · header: wrap (1.3) · Home OPEN: anclas (1.1) — **directo**.
2. Anchos mínimos / `SetMaxLines`+tooltip de truncado (1.5) y Lens responsivo (1.2) — **directo**.
3. Orden explícito por fecha mostrada + resumen con «sin terminar» — lógica pura, tests en `tests/`.
4. Filtro «ver sin terminar» (d) — media: toca `filters`, `History.filter`, UI de pie.
5. Fila de 2 líneas + tooltip por fila (a, b, e) — grande: cambia `histRowH`, `getRow`, cabecera; **lienzo antes**.
6. Separadores de día (c) — grande: filas heterogéneas.
7. Guardar miembros/clase/rol (e) — media-alta: Run/Tracker + medición in-game previa.

## Lo que NO toqué
- Colores/tonos de la tabla (sand/muted/ahead/pending) y la lógica de récord/delta: parecen coherentes con la paleta y no es el encuadre.
- La barra de filtros: a 770 px los 3 selects y la etiqueta "Instances last hour" ya reflujan correctamente (hora arriba); sin queja visible.
- El sidebar, el botón Reload UI, y las otras páginas (Summary del tracker, General, What's new): no estaban en las capturas.
- Estados no mostrados: lista vacía, >9 filas con scroll, hover/tooltips, español (más largo: **pedir captura en esES** tras arreglar 1.1-1.5; es donde más sufrirán los copys).

## Decisiones del owner (2026-11-21)

- Incompletas: **ocultas por defecto**, con un interruptor para verlas.
- «Comenzamos con todo»: arreglos de implementación (§1) directos al código; rediseño del
  historial (§2: mazmorra, separadores de día, grupo «+4»/tooltip, filtro de incompletas, color de
  clase; roles tras medir in-game) primero en el lienzo, código tras su OK.

## Estado (2026-11-21, commit e1ae669)

Hecho (código directo): §1.1 Home OPEN, §1.2 rejilla de la lente (controles que se encogen +
una columna), §1.3 subtítulo a 2 líneas, §1.4 pie encadenado, §1.5(a) fecha con mínimo 78 px y
orden por fecha mostrada (`History.when`/`History.filter`). Sin probar in-game.

Siguiente (lienzo primero, código tras OK; memoria feedback-diseno-antes-que-codigo):
artboard «Historial» de la página «Ventana principal» → columna/2.ª línea de mazmorra (con ala),
separadores de día (Hoy/Ayer/fecha) con solo la hora en la fila, grupo «+4»/«Solo» con tooltip
(nombres en color de clase), interruptor «ver incompletas» (apagado por defecto), cabeceras
cortas/menos columnas. Roles: medir in-game (`UnitGroupRolesAssigned` en party de Forever) antes.

## Idea del owner (2026-11-21): menos columnas + tooltip de detalle por fila

Propuesta acordada para dibujar (pendiente del OK del owner sobre el reparto):
- **Fila (5 columnas):** fecha (solo hora, separadores Hoy/Ayer/fecha) · mazmorra (+ dificultad
  en pequeño; ala en Scarlet) · tiempo · vs récord · personaje (pequeño). Mini-indicador de grupo
  (iconos de rol o «+4»/«Solo»). Vuelve a tener sentido el filtro «All dungeons».
- **Tooltip al pasar por la fila:** grupo (icono de raza/sexo del juego + rol + nombre en color de
  clase), muertes, XP (+niveles), oro, reputación, splits de jefes si caben.
- Avatares: NO retrato 3D (solo existe con la unidad presente); SÍ icono de raza/sexo (atlas local).
  Loom no hace falta (y está en diseño v0, sin código).
- Dato nuevo a guardar por run: miembros `{ name, class, race, sex, role }` incluido el jugador
  (hoy `run.group` = solo nombres de party1..4, y es la firma del «récord con este grupo»: no
  cambiar su formato, campo aparte). Runs viejas: tooltip sin avatar. Rol: medir in-game antes.

## Lienzo dibujado (2026-11-21, versión 90 del lienzo)

Artboard «Instance Tracker · Historial con tooltip por fila (propuesta)» en la página «Ventana
principal» (`AppHistorialTooltip.dc.html`). Crítica del tooltip: `docs/30-critica-tooltip-historial.md`.
Decisiones del owner sobre el dibujo:
- Personajes con **nombre y apellido** (apellidos nuevos en WoW Forever).
- Ala de la mazmorra con aire bajo el nombre (4 px).
- Tooltip: sección «RESULTADO» (no «BOTÍN»); muertes en la cabecera junto al delta; deltas de
  jefe en gris (rojo solo delta total y muertes > 0); sin «→» (posible glifo ausente en Craft);
  el personaje no se repite en la cabecera.
- Récord en **cian «Adelantado»** como en la paleta B y el widget (opción A); Mago y tanque
  comparten ese cian, aceptado.
- Iconos de rol = **Lucide de Craft**: `shield` (tanque, cian), `heart-plus` (sanador, oro),
  `swords` (daño, coral). Paleta B no tiene verde.
- Se **mantiene el icono de raza/sexo**.
Pendiente: estados «run vieja sin grupo» y «rol desconocido»; si los tiempos de jefe son
acumulados (dibujado así) o por jefe; OK final del owner antes de código; medir roles in-game.

## Código (2026-11-21, tras el OK del owner al lienzo)

Hecho: 6 columnas (Hora · Mazmorra+dificultad+ala · Tiempo · vs. récord · Grupo «+N»/«Solo» ·
Personaje), separadores de día («HOY · SÁB 21 NOV»), «Ver incompletas» (apagado por defecto; el
pie cuenta las ocultas), hover de fila (lavado oro + barra izquierda) y tooltip propio animado
(Weave) con cabecera, GRUPO, RESULTADO y JEFES (`History.detail`, `HistoryTab.lua`). Por run se
guardan `members` `{ name, class, race, sex, role, self }` y `level` (campos nuevos; `run.group`
no cambia). Estados pendientes resueltos así: run vieja → GRUPO con los nombres (sin iconos, en
crema) más el jugador; rol desconocido → hueco vacío, nombres alineados; tiempos de jefe
acumulados (como el dibujo). Ventana estrecha: si no caben filtros + interruptor, primero baja la
hora al pie y luego se quitan las etiquetas de los filtros (la cabecera de columnas ya los nombra).
Falta: verlo in-game (captura a ancho mínimo y con tooltip) y la medición de rol/raza en una run
(lista de pruebas del plan M1).

## Detalle en modal (owner, 2026-11-21: el tooltip en hover molestaba al barrer la tabla)

Lienzo: artboards «Historial: detalle con clic» (descartado) y «Historial: detalle en modal»
(elegido). Código: el hover solo ilumina la fila y enseña un chevron en un margen derecho de
24 px; el clic abre un `Craft.Dialog` con `modal = "window"` (centrado en la ventana, bloquea solo
la ventana), 420 px, título = mazmorra + etiqueta de dificultad (anclada al título de Craft,
`dlg._title`, solo lectura y con guarda), descripción = ala · fecha · personaje, pie
«Anterior · 3 de 9 · Siguiente» por la lista filtrada; la fila queda en oro mientras está abierto.
Ajustes a Craft (sin FR, memoria «Diseño dentro de shadcn»): el fondo es el de Craft (negro 10 %,
no 55 %) y un clic fuera SACUDE el diálogo en vez de cerrarlo; se cierra con la X o Esc.
Luego (owner, 2026-11-21) el fondo pasa a 25 % en total: capa propia del 17 % dentro del backdrop
de Craft (`S.dlgDim`), con FR-156 a Craft para un `overlayAlpha`.

## Miembros acumulados y kills por miembro (owner, 2026-11-21)

La lista del detalle guarda a TODOS los que pasaron por el grupo durante la run (con un cambio a
mitad salen 6), sin marcar a los que se fueron (`Run:mergeMembers`). La firma `run.group` del
«récord con este grupo» sigue siendo el grupo del final. Además, cada miembro guarda `kills` = jefes
muertos (por evento) mientras estaba en el grupo (`Run:creditKill`); «en el grupo» no implica dentro
ni vivo (rango y posición son secretos en mazmorra). Las runs anteriores no tienen el dato.

Pintado (lienzo «Historial: detalle en modal», OK del owner 2026-11-21): columna derecha de 32 px
en GRUPO con rótulo «JEFES» y `k/total` en cada fila; total = jefes de la run (sin raros ni
pre-muertos); `3/3` apagado (tickIdle), parcial en arena. Runs sin el dato: sin columna. Los raros
ya no suman kill (`Run:creditKill(list, name)`). Visto in-game por el owner (2026-11-21), junto con
el fondo al 25 %: OK.

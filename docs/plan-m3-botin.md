# Plan M3 — Botín (votaciones Necesidad / Codicia)

> Hito M3. Tercer módulo de QDT. Cuando cae un objeto y hay que votar, el módulo cuelga debajo
> de la ventana de votar del juego la lista de quién votó qué, con sus tiradas. Al votar, una
> tarjeta propia toma el relevo. Al entregarse el objeto queda una línea con el ganador.
> **No mueve ni toca las ventanas del juego** (Need sí lo hace). Deja fuera el % de mejora, el
> libro propio y todo lo de la lista «Fuera» de §Fases. **Una sesión por fase.** Este doc es el
> registro vivo: el estado real del hito vive AQUÍ.

## Cambio de rumbo (owner, 2026-12-06): lista de tiradas aparte

Tras probar el módulo en mazmorra, el owner cambia el diseño. **Las fases F2–F6 de abajo
describen el diseño anterior y hay que replanificarlas antes de tocar código**; F1 (modelo y
eventos) sigue valiendo tal cual.

- **La ventana del juego no se toca** y ya no le colgamos nada. Desaparecen el panel pegado
  debajo (F2) y la tarjeta propia de «ya votaste» (F3).
- **Una ventana nuestra aparte**, movible, con una fila por objeto: la idea de la ventana
  «Loot Rolls» de retail, sin agrupar por jefe. Las filas entregadas se van solas tras un
  tiempo, con la X de la fila o con «Limpiar entregados».
- **Diseño elegido: versión B** del lienzo, página «Botín (votaciones)», artboards
  `LootListaB` (votando, entregado, tooltip) y `LootListaBEstados` (empate, tú pasaste, lista
  vacía). `LootFlujo` y `LootVarios` quedan SUSTITUIDOS; `LootLista` y `LootListaDetalle`,
  DESCARTADOS.
- **Decidido:** nombre del objeto en color de calidad; cabecera con dos cifras (votándose,
  entregados), sin «Tuyos»; iconos de tirada del juego (`UI-GroupLoot-Dice-Up`, `-Coin-Up`,
  `-Pass-Up`); un solo grupo «Necesidad» en el tooltip (en 30 votos reales grabados el juego
  solo mandó `NeedMainSpec`; si llega `NeedOffSpec`, se parte en dos); tira de votos en orden
  fijo (tú primero, luego el grupo).
- **Se mantiene:** precio vendedor / subasta, BOE, «Ver el último resultado», «Probar con un
  ejemplo», el atajo y la página de ajustes (hay que revisar qué ajustes de AppBotin sobran,
  p. ej. «Después de votar»).
- **Decidido (2026-12-06):** una fila entregada se va a los **60 s** por defecto (ajustable);
  la **X de la ventana la cierra hasta la siguiente tirada**, que la vuelve a abrir sola.
  El ratón sobre el **icono** enseña el tooltip del objeto del juego; sobre el resto de la
  fila, el de tiradas.
- **Página de ajustes:** propuesta en el artboard `AppBotinLista` (página «Ventana
  principal»), **pendiente del OK del owner**. Quita «Después de votar», «Lista de votos» y
  «Spec»; «Mostrar el resultado» pasa a «Quitar los entregados» (60 s); añade «Abrir la
  lista», «Cifras de la sesión» y «Posición de la ventana».
- **Abierto:** cómo desempata Forever (`isTied` llega público, sin medir el flujo).
- Crítica de UX de la versión B y lo que se aplicó: `docs/37-botin-lista-b-critica-ux.md`.

## Contexto

M1 (Instance Tracker) y M2 (Minimap Lens) están en beta para la guild (`0.2.0-beta.1`, con tag).
El módulo de botín sale del estudio del addon **Need** (PXY 0.9.12), tomado como referencia y
**sin copiar código**, porque no tiene licencia:
- `docs/31-need-logica.md`: eventos, `C_LootHistory`, estados de voto, precio y secret values.
- `docs/32-need-ui.md`: cómo se cuelga de `GroupLootContainer` y cómo es la lista.
- `docs/33-need-features-secundarias.md`: qué entra en la v1. En su §«Estado y decisiones del
  owner (2026-11-28)» está el alcance aceptado.

El diseño está **aprobado por el owner (2026-11-28)**. Lienzo:
https://claude.ai/artifact/QCFDYZLH1HU8Mj72a3VAXy. Los artboards se leen con
`Artifact read` + `path: project/<nombre>.dc.html`:
- **LootFlujo**: el ciclo de un objeto en tres columnas.
  1. Aún no has votado: la ventana del juego, y debajo nuestro panel con «Votos 3/5», el
     precio y una fila por jugador.
  2. Ya votaste: el juego cierra su ventana y aparece nuestra tarjeta. Lleva icono, nombre,
     «Tu voto: Necesidad», precio, tiempo restante, una barra de tiempo, «Votos 4/5 · falta 1»
     y la lista.
  3. Entregado: una línea por objeto, con ✓, el ganador en color de clase y su tirada, o
     «Todos pasaron». Si el objeto es tuyo, el borde va resaltado.
- **LootVarios**: varios objetos a la vez.
  - A: sin votar, la franja va plegada («Votos 2/5 · 1 Necesidad», precio).
  - B: ya votaste y tienes el ratón encima, así que la lista se despliega, con BOE.
  - C: ya votaste y el ratón no está encima, así que va plegada (tu voto y «Votos 5/5»).
  - D: líneas de objetos entregados.
  - Botón «Ver el último resultado».
- **AppBotin**: la página del módulo en la ventana principal. Tiene:
  - la tarjeta MÓDULO: switch, `/qdt loot`, «Ver el último resultado» y «Probar con un
    ejemplo»;
  - el grupo «Qué enseña y cuánto dura», con seis ajustes en dos columnas;
  - el grupo PRECIO, con radios Vendedor / Subasta / No mostrar y la línea del addon detectado;
  - un pie con el atajo sin tecla y «Restablecer el módulo».

En las filas, el icono de voto va en la columna fija de la izquierda: dado = Necesidad,
moneda = Codicia, círculo tachado = Pasar, reloj = aún eligiendo (atenuado al 55 %). La tirada
sale como «—» hasta que el juego la revela. Cada jugador lleva un cuadro con el color de su
clase, y la spec («Principal» / «Secundaria») acompaña a cada Necesidad.

El owner dio por buena la mecánica de detección de Need, así que **no hay fase de sondas
previa**:
- `START_LOOT_ROLL` más `C_LootHistory` / `LOOT_HISTORY_UPDATE_DROP`;
- `CANCEL_LOOT_ROLL` / `CANCEL_ALL_LOOT_ROLLS`;
- `GetActiveLootRollIDs()` en `PLAYER_ENTERING_WORLD`, para recuperar las tiradas abiertas
  tras un `/reload`.

Aun así, F1 trae una autoprueba (`/qdt check m3`) que guarda lo que llega en una tirada real.
Así, la run en mazmorra confirma los datos sin que el owner tenga que mirar campo por campo.

Orden de las fases: primero datos sin UI (F1). Después la lista con su ejemplo (F2), porque
permite probar la parte visual **fuera de mazmorra**: una tirada real solo ocurre en grupo, y
las pruebas de mazmorra se juntan en una sola run. Luego van las capas: tras votar (F3),
precio (F4) y página (F5). Al final, la run real (F6).

## Fases

| Fase | Feature | Estado | Nota |
|------|---------|--------|------|
| **F0** | Diseño en el lienzo | ✅ OK del owner (2026-11-28) | LootFlujo, LootVarios, AppBotin (página «Botín (votaciones)» + «Ventana principal») |
| **F1** | Modelo de la votación y eventos | 🔨 CÓDIGO LISTO (2026-11-30); falta la foto estática de `/qdt check m3` y la grabación real en F6 | `modules/Loot/core/Roll.lua` (puro) + `wow/Rolls.lua` (eventos, lecturas guardadas) + `/qdt check m3`; sin UI |
| **F2** | Lista pegada a la ventana del juego + ejemplo | 🔨 CÓDIGO LISTO (2026-11-30), desplegado; guion B1-B6 en §F2 | LootFlujo 1 y LootVarios A; «Probar con un ejemplo» / `/qdt loot demo` |
| **F3** | Tras votar y al entregar | ⬜ PENDIENTE | tarjeta propia (LootFlujo 2, LootVarios B/C), línea de entregado (LootFlujo 3, LootVarios D), permanencia (`linger`), animaciones con Weave, «Ver el último resultado» + atajo |
| **F4** | Precio, BOE y spec | ⬜ PENDIENTE | vendedor / subasta (Auctionator, TSM, Auctioneer, AuctionMaster) / nada; sin addon de subasta → vendedor |
| **F5** | Página del módulo + ajustes | ✅ PROBADA in-game (2026-12-02); arreglos: textos a dos líneas, panel encima si no cabe debajo, moneda en Codicia (los dos últimos sin ver aún) | AppBotin, `db.loot`, Restablecer, aviso con mando, entrada del sidebar, Novedades |
| **F6** | Run en mazmorra | ⬜ PENDIENTE | verificación real agrupada (con los restos de M1/M2 si siguen abiertos) |

> **Fuera de este hito** (decidido por el owner el 2026-11-28; anotado aquí para no
> re-litigarlo cada sesión):
> - **% de mejora**.
> - **Aspecto, posición o tamaño de la ventana del juego**: QDT no la mueve. Por eso caen
>   `look`, `spot`, `size`, `opens` y `rightMin` de Need.
> - **Efectos `fun`** (el 100 y el 1).
> - **Filtro del chat** y **compartir en el chat**: después.
> - **Libro / historial propio**: el botín por jefe irá al detalle del Historial en la v1.1.
> - **Contador de victorias** y **ocultar en combate**: después.
> - **Navegación con mando**: solo se detecta el mando y se avisa.

---

## F1 — Modelo de la votación y eventos

**Alcance:** datos y nada de UI. El módulo vive en `modules/Loot/{core,wow}/` (el código va en
inglés). Se añaden sus líneas al `.toc`, su bloque en `.luacheckrc` y el arranque en
`wow/Bootstrap.lua`.

- `core/Roll.lua` (puro, con tests):
  - **El modelo de un objeto en votación.**
    - Clave: `rollID`. Se enlaza con el history por `(encounterID, lootListKey)`.
    - Si el history llega antes, el enlace se hace con el drop abierto y sin enlazar que
      tenga el mismo itemID; si hay varios, el más antiguo.
  - **Las filas.** Cada una lleva nombre, clase, voto, spec, tirada, ganador y si eres tú.
    - Los estados de `Enum.EncounterLootDropRollState` se traducen a estos votos: Need
      principal o secundaria → Necesidad con spec; Transmog → Necesidad, sin icono aparte
      (punto abierto 4); Greed → Codicia; Pass → Pasar; cualquier otro → eligiendo.
  - **El orden de las filas:**
    - primero el ganador;
    - luego Necesidad (principal antes que secundaria), Codicia, Pasar y los que aún eligen;
    - dentro de cada grupo, por tirada de mayor a menor y después por nombre.
  - **El resumen:** «Votos n/total», «falta k», «1 Necesidad», el ganador y «Todos pasaron».
  - **El fin del objeto:** hay ganador o todos pasaron. A partir de ahí cuenta la permanencia;
    un objeto sin terminar se descarta a los 300 s.
  - **«Tú»:** sale del `isSelf` del history, nunca de comparar nombres. En Forever, `UnitName`
    del grupo puede llegar oculto, y los nombres llevan nombre y apellido.
- `wow/Rolls.lua`:
  - Registra `START_LOOT_ROLL`, `CANCEL_LOOT_ROLL`, `CANCEL_ALL_LOOT_ROLLS`,
    `LOOT_HISTORY_UPDATE_DROP` y `PLAYER_ENTERING_WORLD`, cada uno con `pcall`.
  - En `PLAYER_ENTERING_WORLD` recupera las tiradas abiertas con `GetActiveLootRollIDs()`.
  - **Toda lectura pasa por un único `read()`**, con `issecretvalue` primero y `pcall` como
    segunda red. Un campo secreto se trata como «no hay dato»; nunca rompe la fila.
  - Lee el objeto con `C_Item.GetItemInfo`, no con `GetItemInfo`, que en Forever ya no existe.
- `wow/CheckM3.lua` (`/qdt check m3`):
  - Arma la grabación. En la siguiente tirada real vuelca a `QuantumDungeonToolsDB._checkM3`
    lo que llega de cada API y de cada campo: si es público, si es secreto o si no llega.
  - Guarda también una traza circular de eventos (80 entradas) para depurar tras `/reload`.
  - El agente lo lee con un reductor (`scripts/read-check-m3.lua`).

**Verificación:** tests de `core/Roll.lua` (orden, resumen, enlace, fin, «tú»), luac,
luacheck y taintlint. Nada que firmar in-game en esta fase; la autoprueba se recoge en F6.

**Entregado (2026-11-30, sin versión: el módulo no tiene UI):**
- `modules/Loot/core/Roll.lua`:
  - el modelo, con el detector de secretos inyectado (`Roll.setSecretDetector`);
  - `Roll.DEFAULTS` = `{ enabled = true, linger = 10 }`, en `db.loot` (campos aditivos).
- `modules/Loot/wow/Rolls.lua`:
  - registra los eventos y avisa a quien se suscriba con `LootRolls:OnChange(fn)`, que es por
    donde se enganchará la UI de F2;
  - un ticker de 1 s, vivo solo mientras haya objetos o entradas pendientes.
- `modules/Loot/wow/CheckM3.lua` + `scripts/read-check-m3.lua`:
  - una foto estática al lanzarlo (APIs, `Enum`, separador de apellido,
    `GroupLootContainer` / `GroupLootFrameN`, mando);
  - grabación de las tiradas reales: cada campo del history marcado como público, SECRET o
    nil, la geometría de las ventanas del juego (`GetPoint` y `GetCenter` bajo `pcall`) y lo
    que entiende el modelo;
  - las primeras líneas de `CHAT_MSG_LOOT`, para decidir el punto abierto 3.
- Arranque en `wow/Bootstrap.lua`. Sigue el patrón de `itLoaded`: se lee una vez al iniciar
  sesión, y con el módulo apagado no se registran eventos.
- Tests: `tests/modules/Loot/Roll_spec.lua` (núcleo) y `Rolls_spec.lua` (eventos → modelo).
  Resultado: 294 ok, luacheck limpio y taintlint con 0 avisos.

**Autoprueba fuera de mazmorra (opcional, 1 min):**
1. `/reload`.
2. `/qdt check m3`. El chat debe decir «check m3: **10/11** loot APIs present». La que falta
   es el `GetItemInfo` global, que en Forever ya no existe y es lo esperado. Si sale un número
   menor, falta alguna otra API, y el reductor dice cuál.
3. `/reload`, para que se guarde.
4. El agente lo lee con `lua scripts/read-check-m3.lua`.

La grabación se queda armada para la run de F6.

## F2 — Lista pegada a la ventana del juego + ejemplo

**Alcance:**
- **El panel (LootFlujo 1).**
  - Es un marco propio **anclado** a `GroupLootFrameN`. Nunca se llama a `SetPoint`,
    `SetScale` ni `Hide` sobre las ventanas del juego.
  - Se refresca con post-hooks: `hooksecurefunc("GroupLootContainer_Update")` y `OnShow` de
    cada ventana.
  - Contenido: cabecera «Votos n/total» con el precio a la derecha (el valor llega en F4; en
    F2 la cabecera reserva el hueco) y una fila por jugador.
- **Varios objetos (LootVarios A).** Cada ventana del juego lleva su franja. Va plegada en una
  línea y se despliega según el ajuste «Lista de votos».
- **Si `GroupLootContainer` o `rollFrames` no existen**, el panel no se pinta y no hay error.
  Pasa, por ejemplo, con la UI de mando.
- **«Probar con un ejemplo» / `/qdt loot demo`.**
  - Un grupo de 5 inventado con los nombres del lienzo (Brakka, Isolde, Grimtusk, Tú, Celes).
  - Los votos y las tiradas van llegando poco a poco.
  - Hay un caso con varios objetos.
  - Como no se puede abrir una ventana del juego de verdad, el ejemplo pinta un **sustituto**
    marcado como ejemplo (punto abierto 1).

**Prueba in-game:** fuera de mazmorra, con el ejemplo. El guion se escribe aquí al desplegar.

**Hecho hasta ahora (2026-11-30):**
- **El informe de EllesmereUI**, en `docs/34-eui-ventana-loot.md` (punto abierto 1):
  - EUI solo reskinnea la ventana y mueve el `GroupLootContainer`. Por eso se ancla a cada
    `GroupLootFrameN`, nunca a coordenadas guardadas.
  - Su lista propia (QoL «Loot Rolls», apagada por defecto) elimina las `GroupLootFrameN`.
    Con ella activa, el panel no se pinta y no da error.
  - Geometría aproximada de la ventana del juego, sin medir por nosotros: 277×67; icono de
    34 px en (10,-11); botones de 32 px en Need (202,-7), Pass (240,-5) y Greed (202,-34);
    barra de 190×8 abajo a la izquierda. La réplica usa una caja plana de ese tamaño.
- **La parte pura de F2**, con tests en verde (301 ok):
  - `core/Style.lua`: tokens del panel, iconos de voto (`dice-3`, `coins`, `ban`,
    `clock`) y la atenuación de 0,55 para quien aún elige.
  - `core/View.lua`: qué pinta cada panel. Tiene `View.expanded(mode, nOpen, hovered)` y
    `View.panel(drop, words, maxRows)`: «Votos n/total», «—» sin tirada, «Tú» y la spec.
  - `core/Demo.lua`: los ejemplos «one» y «many», que mueven un store propio con el modelo de
    verdad. Sus rollID son negativos.

**Entregado después (2026-11-30, desplegado):**
- `wow/UI.lua`:
  - un pool de paneles, con movimiento `{alpha, altura}` mediante `Weave.tween`
    (`motionBase`);
  - el anclaje a `GroupLootFrameN` por rollID;
  - el refresco agrupado al fotograma siguiente;
  - la réplica del ejemplo, en colores de la paleta.
- `/qdt loot demo [one|many|off]`.
- Los textos en inglés y esMX.
- El ajuste `list` (por defecto «hover») en `Roll.DEFAULTS`.

**Prueba in-game (fuera de mazmorra).** Hacer antes `/reload`. Los valores son los del
cliente en español.

| Bloque | Qué mira el owner | Valor esperado | Firma |
|--------|-------------------|----------------|-------|
| B1 | `/qdt loot demo` → la réplica | Abajo en el centro, o sobre el sitio de la ventana del juego, aparece una caja oscura con borde dorado y la etiqueta «ejemplo» encima a la derecha. Lleva el icono de una espada, «Cruel Barb» en verde, los tres botones del juego (dado, pasar, moneda) y una barra dorada que se vacía despacio | ⬜ |
| B2 | El panel debajo, al arrancar | Pegado al borde inferior de la réplica, del mismo ancho, entra con un fundido. Cabecera «Votos **0/5**», una línea fina y 5 filas atenuadas con reloj y «—», en este orden: Brakka, Celes, Grimtusk, Isolde, **Tú**. Los nombres y el cuadrado van en color de clase: Brakka marrón claro, Celes blanco, Grimtusk verde, Isolde rosa, Tú cian | ⬜ |
| B3 | Los votos van llegando (≈1, 2, 3, 4,5 y 6 s) | Brakka con dado dorado y «Principal»; Isolde con moneda arena; Grimtusk con círculo tachado; Celes con moneda; Tú con dado y «Secundaria». Las filas votadas dejan de estar atenuadas. Al final, «Votos **5/5**» y el orden Brakka, Tú, Celes, Isolde, Grimtusk | ⬜ |
| B4 | A los ≈8 s | Brakka **87** en turquesa, primero; Tú **52** en crema; los demás «—». Unos 10 s después, la réplica y el panel desaparecen | ⬜ |
| B5 | `/qdt loot demo many` | Tres réplicas apiladas, de abajo arriba: Smelting Pants, Cruel Barb y Lavishly Jeweled Ring. Bajo cada una, una franja plegada «Votos n/5», con «· 1 Necesidad» en dorado cuando hay alguna. Con el ratón encima, la franja se despliega animada con la lista; al quitarlo, se pliega. El anillo llega a «Votos 5/5» sin Necesidad y, como el resto, se va hacia los 20 s | ⬜ |
| B6 | `/qdt loot demo off` mientras corre | Todo desaparece al momento y no salen errores en BugSack | ⬜ |

**Riesgo conocido (se mide en F6):**
- Desplegada, la lista de un objeto tapa la ventana del juego que tiene debajo, igual que en
  Need.
- No sabemos cuánto espacio deja el juego entre sus ventanas, así que tampoco sabemos si la
  franja plegada roza la siguiente. Lo dirá la geometría de `_checkM3` en la run.

**Falta en F2:** solo las firmas de la prueba. El detalle de lo que se planeó:
- El panel en sí:
  - un pool de paneles, anclados a `GroupLootFrameN` con el rollID del objeto (rollID bajo
    `pcall` + `issecretvalue`), o a la réplica en el ejemplo;
  - el refresco con `hooksecurefunc("GroupLootContainer_Update")` y `HookScript("OnShow")` en
    las ventanas, aplazado al fotograma siguiente;
  - la entrada y la salida con `Weave.tween` (patrón de `InstanceTracker/wow/Alerts.lua`
    §Motion), y el pliegue o despliegue con el ratón;
  - los colores de clase con `RAID_CLASS_COLORS[class]` sobre la clase ya limpia del history.
- La conexión:
  - `/qdt loot demo [one|many|off]`;
  - el bloque de globals en `.luacheckrc`;
  - los textos en inglés y esMX: «Votes», «Need», «You», «Main», «Off», «example»;
  - el deploy y el guion de la prueba.

## F3 — Tras votar y al entregar

**Alcance:**
- **La tarjeta propia (LootFlujo 2, LootVarios B/C).**
  - Ocupa el hueco de la ventana del juego cuando esta se cierra al votar.
  - Lleva: «Tu voto», precio, tiempo restante con su barra, «Votos n/total · falta k» y la
    lista.
  - Plegada o desplegada con el ratón, según el ajuste.
- **La línea de entregado (LootFlujo 3, LootVarios D).** Lleva ✓, el ganador en color de clase
  y su tirada, o «Todos pasaron». Si el objeto es tuyo, el borde va resaltado. Se queda el
  tiempo de «Mostrar el resultado» (10 s por defecto) y después se desvanece.
- **Animaciones con `Weave.tween`** al entrar y al salir (regla del proyecto); no se usa
  `OnUpdate` a mano para eso. Las notas de animación están en el lienzo.
- **Shift-clic** sobre el objeto lo enlaza en el chat. El **tooltip** del objeto va bajo
  `pcall`.
- **«Ver el último resultado».** Vuelve a mostrar las últimas líneas de entregado, solo de la
  run actual y solo en memoria.
  - Se lanza desde el botón de la página, desde `/qdt loot last` y desde el atajo `QDT_LOOT_LAST`
    de `Bindings.xml`, que va sin tecla por defecto como el de Lens.

## F4 — Precio, BOE y spec

**Alcance:**
- **El precio, según el ajuste:**
  - **Vendedor**: precio de venta al mercader, sacado de `C_Item.GetItemInfo`.
  - **Subasta**: se lee de la API pública del primer addon que responda, en este orden:
    Auctionator, TSM, Auctioneer y AuctionMaster. Se muestra la antigüedad del dato cuando el
    addon la da. Sin ningún addon de subasta, se cae a vendedor.
  - **No mostrar.**
  - El precio se guarda en caché por enlace del objeto. Ningún addon es dependencia dura:
    `## OptionalDeps` y una comprobación en tiempo de ejecución. Hay que añadirlos a la tabla
    de integraciones de AGENTS.md §4 en el mismo commit.
- **Monedas con icono**, según la memoria de estilo de widgets.
- **La etiqueta BOE** viene del `bindType` (2 = BoE). Si el objeto aún no ha cargado, se usa el
  `bindOnPickUp` de `GetLootRollItemInfo`.
- **La spec principal / secundaria** junto a cada Necesidad, con un ajuste para quitarla.

## F5 — Página del módulo + ajustes

> **Adelantada delante de F3** (owner, 2026-12-02). En grupo casi nunca se llega a ver el panel,
> así que hace falta una forma de estudiarlo sin botín real. Diseño aprobado el mismo día:
> artboard **AppBotinPreview** («Botín · Página del módulo con vista previa», página «Ventana
> principal» del lienzo) y nota b5. **Letra del panel 2 px más pequeña**, ya en el código
> (`modules/Loot/core/Style.lua`) y en LootFlujo / LootVarios.

**Alcance:**
- **La página AppBotinPreview**: lo descrito en §Contexto para AppBotin, más la **vista previa**
  dentro del grupo «Qué enseña y cuánto dura». Es una caja oscura con el panel de verdad y un grupo
  inventado, con pestañas **Sin votar · Ya votaste · Varios · Entregado**.
  - Pinta con el mismo código que el panel del juego. Hay que sacar `build`/`paint`/réplica de
    `modules/Loot/wow/UI.lua` a funciones que acepten un `parent` (hoy cuelgan de `UIParent`
    en DIALOG). Para la vista previa: sin pool ni anclaje a la ventana del juego; foto fija del
    modelo del ejemplo (`Demo.new` + `Demo.advance` a un instante dado) → `View.panel`.
  - **Mientras F3 no exista**, solo hay contenido para «Sin votar» y «Varios». «Ya votaste» y
    «Entregado» se ven atenuadas o desactivadas, y se encienden con F3.
  - Responde al momento a los ajustes que ya tienen efecto: `list` (en «Varios»: desplegada
    siempre o al pasar el ratón) y `spec`. BOE y precio entran con F4.
- **Qué ajustes actúan ya**: `enabled` (al recargar, como Instance Tracker, con el aviso de
  recarga), `linger` y `list`. Los demás (`afterVote`, `spec`, `boe`, `dungeonOnly`,
  `price`) se guardan desde ya, y su comportamiento llega en F3/F4. `spec` es barato de aplicar
  ya, porque `View.row` pone la spec y basta con no pintarla.
- **`db.loot`**, con campos aditivos: los que faltan toman su valor por defecto, así que
  **no se sube `DB_VERSION`**. Valores por defecto según el lienzo:
  - módulo encendido;
  - «Después de votar» → se queda en su sitio;
  - «Mostrar el resultado» → 10 s;
  - «Lista de votos» → se despliega con el ratón;
  - spec activada;
  - BOE activada;
  - «Solo en grupo de mazmorra» desactivado;
  - precio → Vendedor.
- **«Restablecer el módulo»**, con confirmación.
- **Aviso con mando**: si `IsGamepadUIEnabled()`, se avisa una vez de que con mando la lista
  no se muestra.
- **«Botín»** en el sidebar (sección MAZMORRAS) y su tarjeta en Inicio, igual que Lens.
- **Novedades**, CHANGELOG y textos en inglés y esMX.

**Entregado (2026-12-02, desplegado):**
- `core/Settings.lua` (puro, con tests): opciones de cada ajuste, «cambiado» (punto dorado),
  `reset` (no toca el switch del módulo), aviso de recarga y la línea resumen del plegable. Los
  valores por defecto siguen en `Roll.DEFAULTS`, ampliado con los campos nuevos (aditivo, sin
  `DB_VERSION`). `View.panel(..., { spec = false })` quita la spec; `Demo.at` / `Demo.PREVIEW`
  dan la foto fija de la vista previa.
- `wow/UI.lua`: el panel y la réplica salen a `UI.NewPanel(parent, onHover)`,
  `UI.PaintPanel`, `UI.Place`, `UI.NewReplica(parent)` y `UI.FillReplica`; aviso único con mando
  (`db.loot.padNoticed`); `UI:OnDemoChange` para el botón del ejemplo.
- `wow/Preview.lua` (la caja con pestañas) y `wow/Page.lua` (la página); «Botín» en el sidebar,
  su tarjeta en Inicio y `/qdt loot`.
- **Desvíos del lienzo, a confirmar en la prueba:**
  - En «Varios», el ratón despliega de verdad la franja que tocas; ninguna sale desplegada de
    entrada. El pie de la caja lo dice: «pasa el ratón por una para desplegarla».
  - En la vista previa, los objetos se apilan sin solaparse (hay hueco para la etiqueta «ventana
    del juego»). En pantalla, la lista desplegada tapa la ventana de arriba (riesgo de F2).
  - La línea del atajo del pie («sin tecla · Asignar…») llega con F3, que crea el atajo.
  - Las cartas de precio usan el radio de Craft más el título y la pista a su lado.

**Prueba in-game (fuera de mazmorra).** Hacer antes `/reload`. Cliente en español.

| Bloque | Qué mira el owner | Valor esperado | Firma |
|--------|-------------------|----------------|-------|
| C1 | `/qdt` → Inicio y el menú | En el menú, «Botín» con icono de dados bajo Minimap Lens (MAZMORRAS). En Inicio, una tercera tarjeta «Botín» con su switch encendido, `/qdt loot`, «Quién votó qué en cada objeto, bajo la ventana de votar del juego» y «Configurar ›». Nada se sale por abajo | ⬜ |
| C2 | «Configurar ›» o `/qdt loot` | Cabecera «Botín», encima «Botín / Resumen», pestaña «Resumen». Tarjeta MÓDULO: «Botín», switch, `/qdt loot`; a la derecha «Ver el último resultado» atenuado y «Probar con un ejemplo» en dorado | ⬜ |
| C3 | VENTANA DE VOTOS | «Qué enseña y cuánto dura · se pega al votar · resultado 10 s · con spec y BOE». Seis celdas en dos columnas: Después de votar [Se queda en su sitio], Mostrar el resultado [10 segundos], Lista de votos [Se despliega con el ratón], Spec principal / secundaria (encendido), Etiqueta BOE (encendido), Solo en grupo de mazmorra (apagado). Ningún punto dorado | ⬜ |
| C4 | Vista previa, «Sin votar» | Pestañas Sin votar (activa) · Ya votaste (atenuada) · Varios · Entregado (atenuada). En la caja oscura: la réplica con «ventana del juego» encima a la derecha, «Cruel Barb» en verde y la barra casi llena; debajo «Votos **3/5**» y las filas Brakka (dado, «Principal»), Isolde (moneda), Grimtusk (tachado) y, atenuados con reloj y «—», Celes y Tú. Pie: «Pegado debajo de la ventana del juego mientras eliges.» | ⬜ |
| C5 | «Varios» | Tres objetos de arriba abajo: Lavishly Jeweled Ring «Votos 3/5», Cruel Barb «Votos 4/5 · 2 Necesidad», Smelting Pants «Votos 1/5 · 1 Necesidad», plegados. Con el ratón encima, la franja se despliega animada; al quitarlo se pliega. La página no salta | ⬜ |
| C6 | Lista de votos → «Siempre desplegada» | Las tres listas abiertas y la caja crece; punto dorado en esa celda; pie «Varios a la vez: todas desplegadas.» Volver a «Se despliega con el ratón» | ⬜ |
| C7 | Spec → apagado | En la vista previa desaparece «Principal»/«Secundaria»; punto dorado; el resumen dice «… · con BOE» | ⬜ |
| C8 | PRECIO | Tres cartas: Vendedor (marcada, borde dorado), Subasta, No mostrar. Clic en «Subasta»: pasa a estar marcada. Debajo, la línea de subasta: «se lee de Auctionator (detectado)…» si lo tienes, o «no hay addon de subasta…» | ⬜ |
| C9 | «Restablecer el módulo ›» | Primer clic: «¿Seguro? Otro clic». Segundo: todo a su valor por defecto (Vendedor incluido) y sin puntos. Si no hay segundo clic, a los 4 s vuelve el texto | ⬜ |
| C10 | «Probar con un ejemplo» | El botón pasa a «Parar el ejemplo» y sale el ejemplo en pantalla (como B1-B4). Al acabar solo, el botón vuelve a «Probar con un ejemplo» | ⬜ |
| C11 | Switch del módulo → apagado | Aparece «Se aplica al recargar la UI» en dorado; el switch de Inicio también se apaga. Volver a encenderlo: el aviso se va | ⬜ |
| C12 | BugSack (`/sack`) tras todo lo anterior | Sin errores | ⬜ |

Las firmas B1-B6 de F2 se repasan en la misma sesión, con la letra nueva.

## F6 — Run en mazmorra

**Alcance:** una run en grupo con tiradas reales. Se lee `_checkM3` con el reductor y el owner
firma la parte visual. Las pruebas de mazmorra van todas juntas, según la memoria de pruebas
agrupadas; si M1 o M2 aún tienen restos abiertos, van en la misma run. Si la autoprueba
muestra que el history no da tiradas o nombres públicos, se reabre el punto abierto 3.

**Gotchas in-game:** _(se rellenan al probar)._

## Puntos abiertos

| # | Punto | Quién decide | Recomendación | Estado |
|---|-------|--------------|---------------|--------|
| 1 | El ejemplo no puede abrir una ventana del juego de verdad: ¿pinta un sustituto? | **owner** | Sí: una réplica plana con la etiqueta «ejemplo», en el sitio donde saldría la del juego. Sin ella, el ejemplo enseñaría la lista flotando sola | ✅ owner 2026-11-30: réplica de ejemplo; **antes de dibujarla, mirar cómo la redibuja EllesmereUI** (`addon-scout` sobre su skin de `GroupLootFrame` en `related-addons/` o AddOns, informe a `docs/34-eui-ventana-loot.md`): primer paso de F2 |
| 2 | Opciones de los tres desplegables de AppBotin | **owner** | «Después de votar»: *Se queda en su sitio* / *Solo la línea* / *Desaparece*. «Mostrar el resultado»: *5 / 10 / 20 / 30 s*. «Lista de votos»: *Se despliega con el ratón* / *Siempre desplegada* | ✅ owner 2026-11-30: las propuestas |
| 3 | ¿Respaldo leyendo el chat (`CHAT_MSG_LOOT`) si el history no trae datos? | agente | v1 sin respaldo; solo si `_checkM3` en F6 muestra huecos. El chat puede llegar secreto en 12.1 | ⬜ |
| 4 | El voto Transmog | agente | Se cuenta como Necesidad, sin icono propio (el lienzo no lo dibuja) | ⬜ |
| 5 | Versión y visibilidad mientras se desarrolla | **owner** | Desarrollo en `main`; «Botín» no aparece en el sidebar hasta F5; se publica como `0.3.0-beta.1` al cerrar F6 | ✅ owner 2026-11-30: la recomendación |

**Siguiente:** F3 en una sesión nueva. Empezar por los 3 arreglos de F2 de `docs/36-botin-capturas-run-2026-12-02.md` (panel encima si la ventana está en el tercio inferior; total M baja cuando alguien sale del grupo; franja desplegada tras la 2.ª ventana del juego) y recordar que el chat no trae los Pasar. Cargar `AGENTS.md`, este plan, `docs/35-naowh-botin-competencia.md` (competencia; decisiones abiertas del owner: indicio BiS en el panel, nombre secreto → ¿omitir la fila o «?», guardar tiradas para un historial), `modules/Loot/wow/{UI,Preview,Page}.lua`, `modules/Loot/core/*.lua` y los artboards LootFlujo 2-3 / LootVarios B-D. F3 enciende las pestañas «Ya votaste» y «Entregado» de la vista previa (`LIVE` en `Preview.lua`), el botón «Ver el último resultado» y la línea del atajo en el pie de la página. En la prueba de F3, mirar también el panel encima de la ventana del juego cuando no cabe debajo y la moneda de Codicia. Aparte (no M3): regenerar `DungeonData.lua` entero trae Dire Maul partida en alas (NF cambió su fuente); revisarlo antes de regenerar.

## Checklist de cierre del hito

- [ ] **CI en verde Y corriendo los tests**: el glob de `ci.yml` cubre `tests/modules/Loot/`.
- [ ] **Ejemplo + `deploy-local` hechos ANTES de pedir la prueba in-game**; `/qdt check m3` leído.
- [ ] `/check-conformance` corrido y sus hallazgos arreglados o declarados deuda.
- [ ] **Poda de AGENTS.md** (≤ 150 líneas): línea de estado, mapa §3 con `modules/Loot/` e
      integraciones opcionales en §4.
- [ ] Memoria del agente podada.
- [ ] UI pasada por `ui-critic` antes de cerrar.
- [ ] **`Siguiente: <qué + ruta>` escrito AQUÍ** antes de proponer cortar la sesión.
- [ ] Release: ritual de doc 04 §Release.

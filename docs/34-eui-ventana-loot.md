# 34 - Cómo EllesmereUI trata la ventana de votar (GroupLootFrame)

Informe de lectura para F2 de Botín (`docs/plan-m3-botin.md`, punto abierto 1): qué hace EllesmereUI con
`GroupLootFrame1..4` / `GroupLootContainer` y qué geometría podemos usar para la réplica de ejemplo.
Solo descripción; no se copia código (sin licencia).

## (a) Dónde está y versión

- `related-addons/` **no existe** en este repo. EUI está instalado en
  `F:\Games\World of Warcraft\_forever_\Interface\AddOns\EllesmereUI*`.
- Versión: `EllesmereUI.toc:5` = `9.9.6`; `## Interface` incluye `16001` (Forever) y 12.1.x (`EllesmereUI.toc:1`).
  `LootRolls` tiene un freno para clientes pre-12.1 (`EllesmereUIQoL_LootRolls.lua:1`) y un caso explícito
  `EllesmereUI.IS_FOREVER` (`:121`).
- **No hay código fuente de Blizzard** (`GroupLootFrame.lua/.xml`) en ningún sitio del disco (barrido de
  `**/GroupLootFrame*` en `_forever_` y en `World of Warcraft`: 0 ficheros). La geometría de Blizzard sale solo de
  comentarios/constantes de addons de terceros (ver (c)); **ningún valor está medido por nosotros**.
- Dos módulos distintos de EUI tocan estas ventanas, y **pueden estar activos o no según el perfil del usuario**:
  1. `EllesmereUIBlizzardSkin_WindowPacks.lua` (skin): `LP.SkinRollFrame` `:12791`.
  2. `EllesmereUIQoL_LootRolls.lua` (sustituto opcional, `enabled = false` por defecto, `:36`).
  Además hay un reposicionador del contenedor (`SetFramePlacer`, ver (b)).

## (b) Qué hace EUI

### b.1 Skin (reskin, no mueve ni sustituye) - `WindowPacks.lua:12784-12892`
- Comentario de diseño (`:12784-12790`): el **contenedor se deja deliberadamente sin tocar**; escribir sus
  flags de layout taintea el pase de layout de la «bottom managed column».
- `LP.SkinRollFrame(f)` (`:12791`): salta frames prohibidos; aplica un «shell» (fondo plano/atlas + borde suave,
  sin barra de título, `LP.Shell` `:12696`); pone alpha 0 a las texturas de arte de Blizzard por clave
  (`ART_KEYS` `:12674`: NameFrame, Border, Background, Decoration…); recorta el icono a cuadrado con borde de 1 px del
  color de calidad (la calidad la saca de `GetLootRollItemInfo(rollID)`, porque Blizzard usa un atlas por nombre y no hay
  color que leer, `:12805-12836`; los comunes llevan borde negro, regla croma > 0.1, `:12827`); sube el nivel del
  `Timer` un nivel por encima de la ventana porque Blizzard lo deja un nivel por debajo y el fondo nuevo lo taparía
  (`:12839-12855`); cambia solo la fuente del nombre, conservando su color de calidad (`:12857`).
- **Los botones dado/moneda/transmog/pass conservan los glifos de Blizzard** (`:12797`, comentario).
- Hooks: `hooksecurefunc` sobre `GroupLootContainer_AddFrame` y `GroupLootContainer_Update` (`:12876-12880`), más un
  frame con `START_LOOT_ROLL` como respaldo (`:12886-12889`). **Todo con debounce al fotograma siguiente**, nunca
  dentro de la llamada de Blizzard (`:12872-12874`), y **sin `OnShow` en el contenedor** (`:12882-12884`): cualquier
  código ahí dejaría el resto del layout gestionado bajo taint. Recorre `maxIndex` (mín. 4) y `rollFrames`
  (`:12861-12869`).

### b.2 Reposicionado del contenedor (EUI sí lo mueve, pero «sin escribir nada en el frame»)
- `EllesmereUI.SetFramePlacer(frame, owner, fn)` (`EllesmereUI_SharedHelpers.lua:184-188`): mantiene un frame
  de Blizzard no protegido (p. ej. `GroupLootContainer`) en un sitio de EUI re-aplicando el anclaje tras cada
  re-anclaje de Blizzard. Propietarios con prioridad fija: Shifter, luego CDM.
- **Shifter** (`EllesmereUIQoL_Shifter.lua:1053-1067`, `:1089`): el contenedor no admite arrastre (sus frames no
  reciben ratón y Blizzard lo re-ancla en cada show/layout); EUI da un *mover* en Unlock Mode que arrastra un proxy
  propio; la posición guardada llega vía placer. Entrada `GroupLootContainer` con `defW=300, defH=80, defY=340`
  (valores por defecto del mover, **no** medidas de Blizzard).
- **Cooldown Manager** (`EUI_CDM_Blizzard.lua:470-483`, `:528`, `:640-644`, `:682-684`): Blizzard apila el
  contenedor en la columna inferior sobre los tres visores del CDM; como EUI los mantiene siempre visibles, la columna
  subiría las ventanas (incluso fuera de pantalla). Con el CDM de EUI, las ventanas toman «el punto más bajo de la
  columna que no cubra nada» (barras CDM, Tracking Bar, barras de acción EUI, extra ability). Solo lo hace si el
  anclaje es el propio de la columna (TOP del contenedor al TOP de `BottomManagedFrameContainer`, `:533`). Lee con
  `issecretvalue` cada medida (`AnySecret` `:486`, `:540`) y si algo es secreto devuelve `false` (reintenta tras
  combate).
- Conclusión: con el CDM de EUI **la posición del contenedor cambia según lo que haya en pantalla** (barras que
  salen/entran), y EUI **no avisa**. Es lo que ya documentó `docs/32-need-ui.md:30` («el spot memorizado»).

### b.3 Sustituto completo - `EllesmereUIQoL_LootRolls.lua` (opcional, off por defecto)
- Reemplaza las ventanas por **una lista compacta propia** (`:3-4`). Cierra la ruta de eventos de Blizzard:
  `GameEvent.UnregisterInternalEvent("START_LOOT_ROLL")` (`:1358-1365`), así **nunca se construye una ventana
  `GroupLootFrameN` y `GroupLootContainer` no se toca** (`:8-14`). Para volver hay que `/reload` (`:12-14`).
- Con Gamepad UI no lo hace y deja a Blizzard (`:181-187`, `PadUI`).
- Datos: `GetLootRollItemInfo` (`:802`), `GetLootRollItemLink` (`:804`), `GetLootRollTimeLeft` (`:760`),
  `C_Loot.GetLootRollDuration` (`:763`), `RollOnLoot` (`:239`), `ConfirmLootRoll` hookeado (`:1392-1394`),
  `GameTooltip:SetLootRollItem` (`:401`), historial `C_LootHistory` (`:160`). Eventos `START_LOOT_ROLL`,
  `CANCEL_LOOT_ROLL`, `CANCEL_ALL_LOOT_ROLLS`, `LOOT_HISTORY_UPDATE_DROP` (`:1380-1384`).
- Secret values: helper `Plain(v, kind)` = `issecretvalue` antes del `type` (`:163-166`). Barras con
  `SetTimerDuration` (temporizador del motor, sin Lua por frame; `:16`, `:748-779`).
- Apilado: un frame ancla propio `EllesmereUILootRolls` (strata HIGH, centrado en UIParent, por defecto
  `(0, 250)`, `:1043-1051`, `:1029-1041`), y filas de alto = tamaño de icono con separación configurable;
  paso `iconSize + spacing`, crece `DOWN` (por defecto) o `UP` (`:1010-1027`, `:980-987`).
- Con este módulo activo **no existe `GroupLootFrameN` ni cambia `GroupLootContainer`**: Botín no tendría a qué
  anclarse (ver riesgos).

## (c) Geometría

### c.1 Ventana de Blizzard (NO medida por nosotros; de comentarios y constantes ajenas)
| Dato | Valor | Fuente |
|------|-------|--------|
| Ventana de tirada (frame) | **277 de ancho** | `EUI_CDM_Blizzard.lua:544` (comentario) y `Need/Panel.lua:8` |
| Alto de la ventana | **67** | `Need/Panel.lua:8` (`WIN_W, WIN_H = 277, 67`) |
| Arte (borde) | **286 x 76**, centrado en el frame | `EUI_CDM_Blizzard.lua:544`; `Need/Panel.lua:733-734` |
| Bonus Roll | 286 de ancho | `EUI_CDM_Blizzard.lua:544` |
| Ventana «clásica» (otro skin de Need) | 243 x 84 | `Need/Panel.lua:9` |
| Cuelgan centradas del contenedor y son más anchas que él | sí | `EUI_CDM_Blizzard.lua:543-544` |

Piezas dentro de los 277x67, según la copia que dibuja el addon Need «como la dibuja el juego»
(`Need/Panel.lua:718-773`, desplazamientos desde el TOPLEFT del frame):
- Fondo: textura `Interface\LootFrame\LootToast`, TexCoord fijo (`:726-729`); borde de calidad en la misma textura (`:730-734`).
- Icono del objeto: botón de **34 px** en (10, -11); anillo de calidad de 42 px centrado (0, -2) respecto al icono (`:738-742`).
- Nombre: caja **125 x 30** en (60, -15), alineado izquierda/centrado vertical, `GameFontNormal` (`:744-748`).
- Botones: **32 x 32** cada uno: Need (dado) en (202, -7), Pass en (240, -5), Greed (moneda) en (202, -34) (`:749-761`).
  Texturas `Interface\Buttons\UI-GroupLoot-Dice-Up`, `-Coin-Up`, `-Pass-Up` (`Need/Panel.lua:83-85`). No hay botón
  Transmog en Forever (EUI lo quita, `LootRolls.lua:120-125`).
- Barra de tiempo: 190 x 8, esquina inferior izquierda (3, 2), un nivel **por debajo** del frame (se ve a través del
  fondo), color amarillo (1, 1, 0), fondo negro (`:762-772`); textura `UI-Character-Skills-Bar` (`Need/Panel.lua:90`).
- Nota: son valores de **otro addon** (Need) que copia el aspecto, no de Blizzard. Aceptables como aproximación, no
  como verdad.

### c.2 Apilado en `GroupLootContainer`
- **No hay dato fiable de espaciado ni dirección** en lo leído. EUI no lo mide; Need reposiciona a su manera
  (`GAP = 12`, `Need/Panel.lua:10` es SU separación, no la de Blizzard). Blizzard re-ancla cada ventana en
  `GroupLootContainer_Update` (`Shifter.lua:1056`) y la columna inferior ancla el contenedor (`Shifter.lua:1056-1057`).
- `GroupLootContainer.maxIndex` (mín. 4) y `.rollFrames` existen (`WindowPacks.lua:12863-12867`). `CheckM3.lua`
  (`modules/Loot/wow/CheckM3.lua:84-101`) ya lee ancho/alto reales de `GroupLootFrameN`: **correr `/qdt check m3` con
  una tirada real dará las cifras de Forever** y es la única forma de cerrar este hueco.

### c.3 Versión EUI (solo si se activa su lista; ver b.3)
- Defaults (`LootRolls.lua:36-47`): ancho **500**, icono **48** (= alto de fila), barra **14**, separación **8**,
  crece `DOWN`, texto 14. Botones: `max(10, min(28, alto - barra - 4))`, hueco 4 (`:597`, `:96`), a la derecha, encima
  de la barra y con 2 px de margen (`:606`); icono a la izquierda, barra en la base desde el icono +5 hasta el borde
  derecho (`:569-579`); nombre sobre la barra (`:705-706`); borde 1 px opcional en icono y barra (`:586-587`); color de
  calidad en nombre/barra por defecto (`:49-65`). Colores de tipo de roll (`:148-149`): need verde (0.3, 1, 0.3), greed
  dorado (1, 0.82, 0), pass gris 0.6.

## (d) Qué nos sirve y riesgos

### Para la réplica de ejemplo
- Una réplica **plana** razonable: caja 277 x 67; icono cuadrado 34 con borde de calidad; nombre 125 x 30 a la
  derecha del icono; tres botones 32 x 32 (Need arriba, Greed debajo, Pass a la derecha) con las texturas del propio juego
  (`UI-GroupLoot-Dice/Coin/Pass-Up`, que EUI también usa con respaldo si faltan atlas, `LootRolls.lua:109-117`,
  `:129`); barra de tiempo 190 x 8 amarilla abajo-izquierda.
- Fondo plano: lo coherente con nuestra regla de paleta/shadcn es el fondo plano (no usar `LootToast`, es arte de
  Blizzard). EUI hace lo mismo en su skin (fondo plano + borde suave de 1 px de calidad, quitando el arte).
- Recomendación de tamaños: leer 277x67 como **valor por defecto**, pero tomar el real de `/qdt check m3`
  (ver c.2) antes de fijarlo; así la réplica coincide con la ventana que el usuario ve (Forever 1.60.x, sin Transmog).

### Riesgos para anclar nuestro panel bajo la ventana
1. **EUI mueve el contenedor** (placer de Shifter/CDM, b.2) sin avisar: la posición de `GroupLootFrameN` cambia según
   barras de EUI. Anclar a `GroupLootFrameN` (no a coordenadas absolutas) lo absorbe; leer coordenadas cacheadas no.
2. **Con la lista de EUI activa (b.3) no existe ninguna `GroupLootFrameN`**: no hay ancla. Botín debe detectar
   ausencia/`IsShown()` y degradar (no pintar, o ancla propia). Con Gamepad UI tampoco hay ventanas (b.3, Need
   `docs/32:19`).
3. **El skin cambia el aspecto, no el tamaño** (b.1): pero oculta arte y puede cambiar el alto visual de la ventana.
   Anclar a `BOTTOM` del frame sigue válido; confiar en 67 px de alto no.
4. **Taint**: EUI ejecuta todo en debounce de un fotograma y sin `OnShow` del contenedor por esa razón (`:12872-12884`).
   Botín debe hacer igual: post-hook de `GroupLootContainer_Update` (coincide con el plan, `docs/plan-m3-botin.md:165`)
   con trabajo diferido, sin tocar flags de layout. Leer geometría de esas ventanas desde código de addon puede
   devolver secretos o lanzar: `issecretvalue` + `pcall` antes de operar, como hace `EUI_CDM_Blizzard.lua:486-540`.
5. **Frames prohibidos**: EUI comprueba `IsForbidden()` antes de tocar (`WindowPacks.lua:12792`); hacerlo también.
6. **Varias ventanas**: Blizzard reancla cada una en cada Update; Botín debe anclar a la ventana **que corresponda al
   rollID** y re-anclar tras cada Update (ya cubierto en el plan).

## Pendiente de verificar in-game (nada de lo anterior lo está)
- Tamaño real y espaciado vertical de `GroupLootFrameN` y dirección de apilado en Forever: `/qdt check m3` con tirada real.
- Si el usuario tiene activos EUI Loot Rolls / Skin / CDM (cambia qué anclas existen).

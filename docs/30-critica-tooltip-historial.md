# Revisión UX — tooltip por fila del Historial (propuesta de lienzo)

Encuadre: render del artboard (no in-game) del tooltip de fila; contexto en `docs/29-critica-ventana-historial.md` §«Idea del owner (2026-11-21)». Fuera de encuadre: ala pegada al nombre en la celda (ya en curso) y apellidos «Nombre Apellido» (decidido). No existe `docs/ux/` previo con este tema; `docs/ux-pantallas.md` no fija nada sobre tooltips de fila.

Norte: el tooltip responde «¿cómo fue esta run y con quién?». La cabecera (tiempo grande + delta + récord) lo contesta a la primera. El resto es consulta secundaria: bien que sea denso, pero hoy tiene 4 bloques casi con el mismo peso.

## Hallazgos (priorizados)

### 1. 🟡 Mago (cian) choca con récord/XP (cian) y el color de clase compite con los datos
- **Se ve**: «Jun / Mago» en cian casi idéntico al «récord 29:51» y al «+38,900 · 52 → 53». Pícaro amarillo y Sacerdote blanco son los más luminosos del tooltip y tiran más del ojo que el tiempo.
- **Por qué**: los colores de clase son datos del juego (permitidos), pero los cianes de la UI son rol de paleta B: dos significados con el mismo tono. Y el color de clase en nombre + texto de clase atenuado ya es el doble de color necesario.
- **Propuesta (mía)**: color de clase SOLO en el nombre; la clase a la derecha en `muted` (ya lo está, bien). Para quitar el choque, cambiar el cian de «récord» y XP a un rol de paleta B distinto del cian (p. ej. el del acento/`good` que no sea azul-verdoso) o dejar «récord» en `muted`/foreground: el récord es contexto, no un dato a resaltar. Alternativa: aceptar el choque porque el Mago está en una columna y el récord en otra (menos recomendable: en un grupo con Mago + XP cian se lee como un único «azul»).
- **Código**: aún no hay; al implementar, tomar colores del rol de paleta, no hex (memoria «Colores solo de la paleta»); clase vía `RAID_CLASS_COLORS` con guard `issecretvalue`/`pcall` (CLAUDE global, caso `RAID_CLASS_COLORS[classFile]`), aunque aquí vienen de datos guardados, no de `UnitClass` en vivo, así que no hace falta si se persiste el token.

### 2. 🟡 Iconos de rol: tanque y sanador se distinguen, DPS no
- **Se ve**: escudo (tanque) y «+» (sanador) legibles; el DPS es una etiqueta/tag ambigua y repetida 3 veces, el más frecuente y el menos claro. Los 3 DPS más el avatar placeholder crean ruido a la izquierda.
- **Por qué**: legibilidad; el icono más repetido debe ser el más reconocible. Además el rol está en una columna de ~14 px al lado de un avatar de ~16 px: dos iconos pequeños seguidos.
- **Propuesta**: usar el atlas de rol de Blizzard (`UI-LFG-ICON-ROLES`, ya citado en doc 29 §76) o glyphs de Craft si hay espada/escudo/cruz; si no, letras T/H/D en color de rol. Y solo mostrar icono de rol si no es DPS-por-omisión (tanque y sanador destacan; DPS sin icono o punto tenue). Pedir captura in-game a tamaño real antes de decidir.

### 3. 🟡 Avatar de raza placeholder + rol + nombre: tres elementos antes del dato
- **Se ve**: caja punteada «Hu♀» + icono + nombre. El avatar roba anchura y su gran valor (reconocer a quien jugó) ya lo da el nombre en color de clase.
- **Por qué**: densidad. En un tooltip de ~360 px sobra espacio, pero el icono de raza real a 14-16 px es casi indistinguible entre razas (varias iguales de silueta); aporta poco.
- **Propuesta**: probar sin avatar, o avatar solo si el atlas local se lee bien; decisión del owner, no mía. Si se mantiene, mismo tamaño que el icono de rol y sin borde punteado (el punteado es solo del placeholder, verificar que no pase al diseño final).

### 4. 🟡 «BOTÍN» es la etiqueta equivocada
- **Se ve**: bajo «BOTÍN»: Muertes, XP, Oro, Argent Dawn.
- **Por qué**: muertes no es botín. Mezcla un coste (muertes) con ganancias.
- **Propuesta**: renombrar a «RESULTADO» (o «BALANCE»), y subir Muertes a la cabecera junto al tiempo («31:40 +1:49 · 1 muerte»), porque es lo que explica el delta de tiempo. Dejar XP/Oro/Rep bajo «RECOMPENSA». Alternativa corta: una sola sección «RESULTADO» con las 4 líneas. Revisar `Locale` (clave nueva en en/es).

### 5. 🟡 Rojo sobrecargado y sin jerarquía
- **Se ve**: delta de cabecera, «1» de muertes y 3 deltas de jefes en el mismo rojo; «+0:31», «+1:02», «+1:49» son acumulados (jefe tras jefe), no deltas por jefe.
- **Por qué**: cuando todo es rojo, no hay señal. Una muerte aislada en rojo fuerte es dramatizar; los splits acumulados repiten el dato de cabecera tres veces.
- **Propuesta**: rojo solo para el delta de cabecera y muertes >0; los deltas de jefe en `muted` (o verde/rojo suave por signo, solo si el split es por jefe, no acumulado). Aclarar qué es el segundo valor (acumulado vs tiempo del jefe): pedir al owner.

### 6. ⚪ Alineación y columnas
- Clase a la derecha alineada: bien. «tú · Paladín» en rosa y no en `muted` rompe el patrón de la columna (es la única en color); unificar a `muted` y marcar «tú» de otra forma (p. ej. nombre en negrita o «(tú)» tras el nombre).
- BOTÍN/JEFES: valores a la derecha alineados, pero «6 🟡 15 ⚪» (oro/plata) y «+38,900 · 52 → 53» son anchos variables y alineados por el borde derecho: correcto para números. El «→» de niveles es un glifo que puede faltar en la fuente Inter de Craft: verificar en juego o usar «52 → 53» con `>`/texto.
- Separadores de sección (GRUPO/BOTÍN/JEFES): etiquetas pequeñas en `muted` en mayúsculas sin línea; correcto, pero el espacio superior de cada bloque es casi igual al inferior, así que las etiquetas parecen flotar. Subir el espacio antes de la etiqueta respecto al de después (proximidad, ~+4 px).

### 7. ⚪ Jerarquía de cabecera
- Nombre de mazmorra + badge «Normal» + «Catedral · sáb 21 nov, 18:55 · Kael» en una sola línea muted: la fecha con personaje puede truncar en español. Pedir captura con nombre largo y ala larga («Armería»/«Biblioteca» + nombre real largo). Mover «Kael» al final de la línea de la cabecera o quitarlo si la fila ya lo tiene (la fila lo muestra: duplicado).

## Implementabilidad (Craft/shadcn + WoW)
- **Viable**. No usar `GameTooltip` para esto: el diseño tiene alineación derecha por columnas, iconos y colores mixtos, que `AddDoubleLine` solo cubre a medias y estiliza con Blizzard. Hacer un marco propio ligero (frame con backdrop de paleta, `FontString`s y texturas, pool de filas) anclado a la fila en `OnEnter`/`OnLeave` (`HistoryTab.lua:103-121`, doc 29 §59); es el mismo patrón que ya se usa con `Craft.Tooltip` en UI.lua si ese componente permite contenido personalizado. Si `Craft.Tooltip` solo admite texto, usar frame propio con los tokens de Craft (sin FR a Craft: memoria «Diseño dentro de shadcn»).
- Si se hace con frame propio, Weave.tween de entrada/salida (memoria «Componentes animados»); sin retardo largo, para que no moleste al barrer filas.
- Los miembros `{name, class, race, sex, role}` hay que persistir (doc 29 §123); sin rol fiable el icono de rol se cae (medir in-game): diseñar el estado «rol desconocido» y «run vieja sin grupo detallado» (no mostrado en captura: pedir captura).
- Posición: anclar a la derecha/izquierda de la ventana (la ventana ya ocupa ~505 px); comprobar que no tape la fila siguiente ni salga de pantalla.

## Lo que NO toqué
- Color de fondo #042239 y la paleta (decisión vigente; solo marqué el rol de paleta del cian).
- Ala pegada al nombre y apellidos en personajes (ya decididos).
- Estados no mostrados: grupo de 1 (solo), run sin jefes/sin XP, textos largos, español, scroll/posición del tooltip → pedir captura de cada uno antes de tratarlo como hallazgo.

Idea de producto (solo apunte): mostrar el desglose por jefe con su tiempo propio además del acumulado.

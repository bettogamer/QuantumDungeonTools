# Botín, lista B: crítica de UX del artboard (2026-12-06)

Encuadre: diseño `LootListaB.dc.html` (1180x680, tres columnas), leído desde el fuente, sin captura. Pregunta del norte para esta ventana: «¿quién ha elegido qué y qué me ha tocado?», a la primera mirada y a ~1 m. La versión B ya está elegida por el owner (2026-12-06): no se discute B contra A. Se critica B por dentro.

Contexto leído: `docs/plan-m3-botin.md` (Fuera de hito) y `docs/36-botin-capturas-run-2026-12-02.md`. No hay informes previos de este tema. Las líneas `L<n>` son del artboard.

Cuentas de contraste (WCAG, sobre navy #042239, que mide L=0,015):
- Azul raro #0070dd: **3,4:1**. El épico #a335ee da algo parecido. Para 12 px hace falta 4,5.
- Coral #ff6b4f: 5,8:1. Bien.
- Apagado #93b6c2: 7,5:1. Bien.
- Pista #06364a sobre navy: **1,27:1**. La pista de las barras es casi invisible.
- Crema al 40 % de opacidad sobre navy: ~3,4:1. Los nombres de clase al 40 % bajan hacia 3:1.

Alto estimado con 5 entregados: barra de título ~35, cifras ~51, 5 filas x 55 = 275, pie ~26. Total ~390 px. Es el 36 % de una pantalla de 1080 de alto a escala 1.

---

## 🔴 1. La tira no da identidad estable: el orden va por elección, no por jugador
**Qué se ve.** Los huecos se ordenan por lo que eligió cada uno: Necesidad primero, luego Codicia, Pasar y pendientes (L36 frente a L50). En la fila 1 «Tú» está en el 3.er hueco y en la fila 2 en el 2.º. Un hueco no equivale a una persona, ni de una fila a otra ni en el tiempo. Cada vez que alguien vota, los huecos saltan.
**Por qué importa.** Contradice el norte. La única pista de identidad es una raya de clase de 3 px y 15 px de ancho. Con dos jugadores de la misma clase (muy normal en grupo de 5) las rayas son idénticas, y sin tooltip no se sabe quién es quién. Además la raya de 3 px es poco color: el druida #FF7C0A se parece al coral de «Pasar», y el pícaro y el paladín se confunden con el oro.
**Dónde.** L36, L50 (los `span` de cada hueco). Las rayas están en `width:15px;height:3px`.
**Propuesta.**
1. **Orden fijo en todas las filas:** primero tú, luego el resto en orden de grupo. Un jugador siempre ocupa el mismo hueco, en todas las filas y todo el tiempo. Así la identidad es la columna y la raya de clase queda como apoyo. La clase repetida deja de ser un problema.
2. Raya de 4 px de alto y del ancho completo del hueco (~21 px).
3. Cuando haga falta saber quién es el hueco, tooltip por hueco (nombre y elección). El tooltip de la fila ya cubre lo demás.
4. Con orden fijo se pierde el agrupado visual «los Necesidad juntos». Se compensa con el icono de dado en crema, que es el más brillante de la tira, y con el texto «N Necesidad» en la zona de la cuenta atrás (ver 3).

## 🟡 2. El hueco «tú» y el «aún eligiendo» se atenúan justo cuando importan
**Qué se ve.** El hueco pendiente va al 60 % de opacidad, incluido su borde. El recuadro oro de «tú» pendiente (fila 1, L36) queda al 60 %: 1 px de oro tenue. Es justo cuando falta tu voto. El círculo punteado mide 1,25 px de trazo en apagado al 60 %: se lee como «hueco vacío/roto», no como «esperando».
**Propuesta.**
- El recuadro oro de «tú» va siempre al 100 %. Solo se atenúa el icono interior.
- Con el orden fijo (hallazgo 1), «tú» es siempre el primer hueco y se encuentra sin buscar.
- Punteado: trazo ≥ 1,5 px en apagado al 100 %. Lo «pendiente» se marca con el icono vacío, no con una opacidad que se pierde en un monitor lejano.
- Oro está sobrecargado: borde de «tú», moneda de Codicia, barra de tiempo, fondo de hover y botón X. Sugerencia: la barra de tiempo en cian (rol ya presente en la fila) o crema, y el oro solo para «tú» y Codicia.

## 🟡 3. La cuenta atrás (16 px, cian) gana al objeto y a «Te toca»
**Qué se ve.** El texto más grande de la fila en votación es `0:43` (16/700 cian, L39). El nombre mide 12 px. «Te toca» mide 10 px en coral (L40) y es lo único accionable. Con 3-5 objetos, 5 cuentas atrás cian casi iguales (0:43, 0:38…) son ruido. La barra inferior de 2 px dice lo mismo que el número.
**Propuesta.**
- Cuenta atrás a 12 px, apagado. Pasa a coral solo en los últimos 10 s.
- «Te toca» sube a 11 px coral y sale de debajo del número. Puede ir en el sitio de «N/5 votos» (que cuenta lo mismo que la tira).
- Orden de filas: primero las que te tocan, luego por tiempo restante.
- La barra inferior se queda (es el único indicador sin leer números). Su pista debe ser visible (hallazgo 5).
- Cian está sobrecargado: título «Botín», cuenta atrás, ✓, «Tú», TUYO, contador TUYOS, y además el color de mago (#3FC7EB) casi igual al rol cian #36c9e8. Al quitar el cian de la cuenta atrás se despeja «tuyo».

## 🟡 4. Fila entregada: la tirada (18 px) pesa más que el objeto y que «TUYO»; hay cuatro señales para lo mismo
**Qué se ve.** `87` en 18/700 crema es el elemento más grande de la fila (L67, L92…). Pero lo importante es «¿me ha tocado a mí?», y eso lo da el fondo cian + TUYO. En la fila tuya salen a la vez: tinte cian, ✓ cian, «Tú» cian y la etiqueta TUYO (L89). Y en las filas de otros, el ✓ también es cian (L100), con lo que «cian = mío» deja de valer.
**Propuesta.**
- La tirada baja a 14-15 px y sigue en la derecha: sirve para comparar, no para decidir. Subir un poco la etiqueta TUYO (10 px mínimo).
- En la fila tuya: tinte + TUYO. Quita «Tú» (es redundante con TUYO). El ✓ queda en apagado en las filas ajenas y en cian solo en las tuyas.
- Fila de otro: ✓ + nombre de clase. Es la respuesta a «¿quién se lo llevó?».
- «Todos pasaron» está bien. El `—` de 18 px a la derecha (L125) sobra: es el glifo más grande para decir «nada». Quitarlo.
- Desvanecer: la fila debe colapsar su alto al final; si no, la lista salta mientras el ratón está sobre la X y hay clics al objeto equivocado.

## 🟡 5. Contraste y tamaños reales
**Qué se ve y qué se propone.**
- Nombres azul raro / épico (L49, L88, L144): 3,4:1 a 12 px. Se puede leer con un monitor cerca, no a 1 m en combate. Propuesta: **el nombre en crema; la calidad se queda en el borde de 2 px del icono** (ya está en L45). Alternativa si el owner quiere calidad en texto: 13 px y peso 700 solo para el nombre, y se acepta 3,4:1. Es una decisión del owner.
- Texto de 9 px: etiquetas de cabecera (L28), etiqueta TUYO (L89), cabeceras del tooltip (L146). Suelo propuesto: **10 px** para cualquier cosa que lleve información (11 px si es la respuesta a una pregunta). Si se prescinde de las cifras (hallazgo 8), desaparecen la mitad.
- `letter-spacing` de 0,8-1 px en mayúsculas pequeñas (L28, L89, L146): un FontString del juego no tiene tracking. En el juego saldrán más apretadas y a 9 px se leerán peor que en el artboard.
- Fila al 40 % (L126): bien como «se va», pero con 3-3,4:1 solo se tolera si dura 1-2 s. Que no se quede ahí.
- Coral sobre navy: bien. «Te toca» a 10 px es solo problema de tamaño.

## 🟡 6. Coral tiene dos significados
**Qué se ve.** Coral = «Te toca» (L40, aviso de que debes actuar) y coral = icono de Pasar (L50, L69, L118, L166). Cuando tres jugadores pasan, la fila se llena de X coral, como si fuera una alarma, y el «Te toca» de verdad no destaca.
**Propuesta.** El icono real de Pasar será la textura del juego (`UI-GroupLoot-Pass-Up`, roja). Atenuarlo con `SetDesaturated(true)` en la tira y en el pie, y reservar el coral para «Te toca» y los últimos 10 s. Misma regla para el encabezado «PASAR» del tooltip (L166). La X con aro y el punteado son distintos a 15 px, pero ambos apagados: comprobar con captura.

## 🟡 7. Tooltip: sirve, pero las barras son adorno si no se simplifican
**Veredicto.** El tooltip aporta (ordenado por tirada, con los pasos y los que faltan), porque en el chat del juego no salen los Pasar (doc 36 §4). Las barras de color de clase aportan poco: el nombre ya lleva el color de clase, y el número está a la derecha. La barra repite dos veces lo que ya se sabe.
**Problemas concretos.**
- Priest: barra blanca #FFFFFF (L158) es lo más brillante del tooltip. Con 31 % atrae más la vista que el 90 % cian. Lo mismo el nombre blanco.
- Tiradas bajas: pista de ~181 px. Una tirada de 3 da 5 px y una de 1 da ~2 px. Parece un fallo de dibujado. La pista (#06364a, 1,27:1) es casi invisible, así que no se ve que la escala es 0-100.
- Antes de revelar (L172-L179): barra vacía + `—` en cada fila. Tres filas con barras vacías = ruido, y una barra vacía es igual que una tirada de 1.
**Propuesta.**
1. Barras neutras en apagado; el ganador en cian si eres tú y en crema si no. El color de clase solo en el nombre.
2. Pista visible: pasa de #06364a a un rol más claro, o una raya de 1 px a modo de regla. Si hace falta un tono, es «rol nuevo a aprobar».
3. Antes de revelar: **sin barras**, solo chips de nombre, como ya hacen «PASAR» y «AÚN ELIGIENDO» (L166, L181). Las barras aparecen cuando hay tirada.
4. Mínimo de barra de 3 px cuando hay tirada, para que 1-5 no parezca vacía.
5. Encabezados «NECESIDAD» (oro) y «CODICIA» (#e6d2a9) son dos beiges casi iguales: el icono es lo único que los separa. Vale, pero no contar con el color.
6. La línea «Votos 2/5 · quedan 0:43» repite la fila: opcional.

## 🟡 8. Cabecera de tres cifras y pie con recuentos: duplican lo que ya dicen las filas
**Qué se ve.** Cabecera (L28, L81): VOTÁNDOSE / ENTREGADOS / TUYOS, 51 px de alto, etiquetas de 9 px. Pie (L69, L138): recuento por tipo (dado/moneda/pasar), más «Limpiar entregados». Son seis números para decir lo que las filas ya muestran: cada fila ya tiene su icono de tipo y su estado.
**Plan.** «TUYOS» es contador de victorias, y el plan lo deja en «Fuera de este hito: Contador de victorias… después» (decisión del owner 2026-11-28). Aunque aquí cuente solo la lista visible, necesita su propio estado y se va a querer convertir en contador real.
**Propuesta (mi opción primero).**
1. Quita la cabecera de cifras entera (–51 px). Pasa a la barra de título, en apagado: `Botín · 2 votando`. Cuando no hay nada en votación, el texto desaparece.
2. Quita el recuento por tipo del pie. Deja solo «Limpiar entregados» a la derecha, como botón de tamaño pequeño (hit de 20 px, no 12).
3. Alternativa si el owner quiere cifras: solo «Votándose» y «Entregados». «TUYOS» fuera, porque ya existe la etiqueta TUYO por fila.
Ahorro: ~51 + algo del pie. El alto con 5 filas baja de ~390 a ~335.

## 🟡 9. Altura con 5-10 objetos y colocación
**Qué se ve.** El diseño no dibuja tope ni scroll. Los entregados se quedan hasta que se desvanecen o se limpian, así que tres jefes de ~4 objetos son 12 filas = ~700 px (65 % de 1080). En doc 36 el panel viejo ya tapaba la barra de acciones; esta ventana es 4 veces mayor.
**Propuesta.**
- Las filas en votación nunca se scrollean: ocupan el alto que necesiten (rara vez más de 5).
- Los entregados tienen tope de **6 visibles**, el más nuevo arriba, con scroll (ScrollArea de shadcn, a confirmar que Craft la tenga). Si no, tope duro de 6 y una línea «+N más» a un clic.
- Desvanecido automático del entregado (el plan ya prevé `linger`) para que casi nunca se llegue al tope.
- Colocación por defecto: no en el tercio inferior ni centrada (barra de acciones, doc 36 §2). Por ejemplo, a la derecha y a media altura, sin tapar la ventana del juego. La posición se recuerda. Esto es decisión de implementación, no del artboard.
- La tira con más de 5 jugadores (hermandad) se rompe: tope de 8 huecos con salto de línea. Con 5 es lo normal.

## 🟡 10. Lo que no encaja con shadcn/Craft (resolver cambiando el diseño)
| Elemento | Problema | Propuesta |
|---|---|---|
| Tooltip con barras y secciones (columna C) | El Tooltip de shadcn es de texto. Esto es un HoverCard/Popover con contenido rico | Hacerlo con el componente de panel flotante de Craft al pasar el ratón. Si no hay, es un marco propio sin FR. Con los cambios del hallazgo 7 queda un panel con texto y un `Progress` |
| Barra de color por clase | `Progress` suele tener un solo color | Con barras neutras (hallazgo 7) se resuelve |
| `letter-spacing`, `tabular-nums` | FontString no tiene tracking ni garantías de cifras fijas | Quitar tracking. Ancho fijo para el número (el roll ya tiene `min-width:30px`, la cuenta atrás no: ponerle ~44 px) |
| «Limpiar entregados» (10 px, sin padding, L69) | Hit de ~12 px. Difícil acertar en combate | `Button` pequeño, variante ghost, 20 px de alto |
| Hueco de la tira | No es un componente shadcn. Es un marco con textura + raya | No hace falta FR: son dos texturas en un Frame |
| Círculos de moneda a mano en el tooltip (L145: `#e3b341`, `#c7cdd4`) | Colores fuera de la paleta | Se reemplazan por las texturas de moneda del juego. Si no, es un rol nuevo a aprobar |
| Esquinas | Dado con `rx=4` frente a todo lo demás a 0 | Comprobar en el juego con la textura real |

---

## ⚪ Detalles
- Fondo gold 10 % en la fila de Isolde (L93) es el estado «ratón encima». Se confunde con «fila de Codicia». Mejor un tinte crema 8 %.
- «Limpiar entregados» activo en oro y apagado cuando no hay nada: la diferencia (7,5:1 frente a oro) no se lee como «desactivado». Si está inactivo, ponerlo al 50 %.
- La X de cerrar de la fila (L102) con borde oro sale solo al pasar el ratón; bien. Pero ocupa 20 px y empuja el nombre: reservar su sitio siempre.
- Iconos de dado y moneda de 15-16 px: con las texturas reales (32 px) se reducen bien. Pedir captura in-game, no hallazgo.
- Raya de clase hunter (#AAD372) frente a verde poco común (#1eff00) del nombre: comprobar en pantalla.
- Falta dibujar: empate de tirada, «tú pasaste» (estado de tu hueco), objeto que no puedes pedir como Necesidad, el paso entre «todos votaron» y «revelando tirada», y la lista vacía. Pedir artboard de esos estados antes de F3.

## Lo que NO toqué
- Elegir B frente a A (decidido por el owner el 2026-12-06).
- Que la ventana del juego no se toque (plan, Fuera de hito).
- Fondo navy sólido sin contorno de texto, fuente BettoGeo en Medium como mínimo, fondo de tinte cian para «tuyo»: son decisiones vigentes.
- Las texturas de dado, moneda y pasar: son de sustitución en el artboard.
- Ideas de producto (marcadas como tales): que el tooltip de un hueco individual de la tira indique también el «% de mejora» queda fuera por plan.

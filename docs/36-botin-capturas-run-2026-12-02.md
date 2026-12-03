# Botín: revisión de capturas de la run de Uldaman (2026-12-02)

Encuadre: ¿el panel «Votes N/M» contesta «quién ha votado qué» a la primera mirada, cuadra con el chat y está bien colocado? Capturas de 2560x1080 (las coordenadas de abajo son sobre la imagen reducida a 2000x844, ×1,28 al original). No me dieron informes previos del tema. Límite: a este tamaño los iconos de voto miden unos 8 px y NO pude distinguir moneda de reloj. Eso va como "pedir captura" y no como hallazgo.

## Por captura

1. `211626` (21:16). No hay ventana de tirada ni panel. Solo chat de botín normal («receives loot», «Your share of the loot is 68 Copper»). Sin loot de tirada.
2. `213928` (21:39, Captain's Gauntlets of the Elder). El panel aparece debajo de la ventana del juego con «Votes 3/5» y 5 filas: Aleksandr (blanco), Alfar (naranja), Meo (verde claro), You (malva), Tote My (azul). El chat muestra Greed de Alfar, Aleksandr y Meo, así que 3/5 cuadra. Los que ya votaron van primero y los pendientes (You, Tote My) al final, con la columna de estado en «—». El panel llega hasta y≈835 de 844 y tapa la barra de acciones inferior (botones de y 790-840 en x 905-1095). No se corta.
3. `214801` (21:48). No hay panel ni ventana del juego. El chat muestra «You have selected Greed for: Stoneweaver Leggings», así que el juego ya la cerró. Es el comportamiento F3 esperado y no se ve nada de resultado. Mismo caso: Meo se llevó un objeto distinto y no hay rastro en pantalla de quién ganó.
4. `220518` (22:05). No hay panel. El chat muestra el ciclo completo de Blackforge Greaves: You Greed, Tote Need, Meo Need, «Need Roll 19 Tote / 6 Meo», «Tote My won». Es F3 puro, porque el resultado solo existe en el chat. Detalle: los Pasar no salen en el chat del juego (Aleksandr y Alfar no aparecen), así que el panel es la única fuente de ese dato y hoy ya no está visible cuando importa.
5. `220831` (22:08, Furious Falchion of the Gorilla). El panel está debajo con «Votes 4/5». El chat muestra Greed de Meo, Alfar, Aleksandr y Tote, que da 4 y cuadra. «You» queda en último lugar, pendiente. Mismo solape con la barra inferior (y 765-835).
6. `222523` (22:25). Hay dos ventanas apiladas (Ebon Scimitar y Imperial Leather Pants). Cada una lleva su franja plegada «Votes 3/5» y «Votes 4/5», sin expandir. Funciona y se lee, y las franjas no tapan la ventana vecina. En el chat solo se ven 3 votos de Pants (Tote, Alfar, Aleksandr). El 4.º (Meo) salió antes, fuera de lo visible, y además el chat dice «Meo leaves the party».
7. `222526`. Transición del hover sobre la franja de arriba. Se ve el panel de Imperial Leather Pants a medio abrir bajo la 2.ª ventana, con una fila «Tote My» tenue y texto fantasma («Aleksandr…») detrás de la 2.ª ventana. Parece que el panel que se expande queda DEBAJO (strata) de la ventana vecina del juego. Es un frame suelto de animación: pedir captura del estado expandido de la franja superior.
8. `222528`. La franja de la 2.ª ventana (Imperial Leather Pants) está expandida con 5 filas y «Votes 4/5» (y 705-835). Cuadra con el chat. Llega al borde inferior de nuevo, sin cortarse. La franja de arriba sigue plegada, correcto. Sigue quedando «M=5» aunque Meo ya salió del grupo: Meo aparece en las filas del panel pese a «leaves the party» (arriba solo se ve Tote como pendiente).
9. `223054`. Sin panel ni loot de tirada (solo «You receive loot: Iron Ore»). En el tracker de la run (que no es nuestro) se ve la lista «YOU GOT» con «Need won» en varios objetos. No es de Botín.
10. `235207` (Zul'Farrak). Sin ventana de tirada ni panel. Solo un popup «Coins» con «Troll Temper x1» (loot automático) y chat de «receives loot». Sin tirada.

## Resumen de la run

Panel visible en 4 de las 10 capturas (2, 5, 6/7, 8), y en todas con ventana del juego presente: ningún panel huérfano. Los recuentos N/M cuadran con el chat en 213928, 220831 y 222528. El panel "encima" (arreglo nuevo) NO se ejercitó en ninguna captura: todos los paneles cupieron debajo, aunque rozando el borde.

## Hallazgos priorizados

### Bugs / fricciones de F2
- 🟡 **El panel tapa la barra de acciones inferior.** La ventana del juego ya está a ~y 700, así que el panel (85-90 px) acaba pegado al borde y cubre los botones de la barra principal justo en el momento de decidir la tirada. Propuesta: por defecto, anclar encima cuando la ventana esté en el tercio inferior de la pantalla o cuando el panel dejara menos de ~40 px hasta el borde (ahora solo pasa si no cabe). Dónde mirar: la lógica de colocación en `modules/Loot/wow/UI.lua`. No he leído el código; hay que localizarlo.
- 🟡 **M no baja cuando alguien se va del grupo.** «Meo Reylight leaves the party» (222523-222528) y el panel sigue contando y listando a Meo con M=5. Propuesta: quitar del recuento (o marcar gris) a quien ya no está en el grupo. Verificar con captura si Meo sigue en la lista o solo en el denominador.
- 🟡 **Strata del panel expandido vs. ventana vecina (222526).** El texto del panel superior asoma tras la 2.ª ventana del juego en lugar de colocarse por encima o desplazar. Pedir captura del estado expandido de la 1.ª franja para confirmar si se tapa la 2.ª ventana o es la animación.
- ⚪ **«You» en tono malva apagado** frente al rosa de paladín que usa la cabecera de la jugadora (Theresia). No sé si es el estado «pendiente» atenuado o un color de clase equivocado: pedir captura ampliada.

### Pedir captura (no hallazgo)
- Zoom a las columnas de iconos de voto (dado/moneda/pasar/reloj): a 8 px no distingo moneda de reloj, pero tampoco hay Need, Pasar ni Codicia mezclados en pantalla para compararlos.
- Estado con un Necesidad real en una ventana viva, y panel «encima».

### Lo que cubre F3 (no son bugs)
- Tras votar, el juego cierra su ventana y el panel desaparece (214801, 220518). En 220518 el chat tiene el resultado (rolls 19 y 6, «Tote My won») y el panel no. Los Pasar tampoco salen en el chat, así que la tarjeta propia de F3 debería conservarlos.

### Ideas (no features cerradas)
- Que las franjas plegadas muestren cuántos Necesidad hay aunque estén cerradas, porque con varias ventanas a la vez hoy «Votes 3/5» no dice si compites con alguien.

## Lo que NO toqué
- Orden de filas (votó primero, pendiente al final, «You» al fondo): coherente, no lo discuto.
- Todo lo de Naowh Forever, Instance Tracker, «Coins», chat, recuadros de daño y tracker de misiones.
- El tamaño de la tipografía del panel (~10 px): pequeño, pero sin una captura ampliada no lo califico.

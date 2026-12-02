-- core/NewsData.lua -- the "What's new" notes, WRITTEN BY HAND (core/News.lua).
--
-- One short sentence per change a PLAYER notices, "Title (optional tag): detail", in Spanish
-- (`es`) and English (`en`); newest version first. The full technical record is CHANGELOG.md
-- (CurseForge): every release adds its CHANGELOG entry AND its lines here. Internal work (libs,
-- self-tests, /qdt check) does not go here. A missing language falls back to the other one.
local _, ns = ...

ns.NewsData = {
  {
    unreleased = true,
    es = {
      "Botín (nuevo, en desarrollo): su página con los ajustes de la ventana de votos, el precio y una "
        .. "vista previa del panel con un grupo inventado; /qdt loot la abre.",
    },
    en = {
      "Loot (new, in progress): its page with the roll window settings, the price and a preview of the "
        .. "panel with a made-up group; /qdt loot opens it.",
    },
  },
  {
    version = "0.2.0-beta.1", date = "2026-11-21",
    es = {
      "Historial: menos columnas, las runs agrupadas por día y el detalle de cada run con un clic "
        .. "(tiempo, récord, grupo, XP, oro, reputación y jefes).",
      "Detalle de la run: todos los que pasaron por el grupo y cuántos jefes mató cada uno (\"2/3\").",
      "Scarlet Monastery: cada ala es su propia run, con su récord; la run ya termina.",
    },
    en = {
      "History: fewer columns, runs grouped by day and each run's detail with one click (time, "
        .. "record, group, XP, gold, reputation and bosses).",
      "Run detail: everyone who was in the group and how many bosses each one killed (\"2/3\").",
      "Scarlet Monastery: each wing is its own run, with its own record; the run now ends.",
    },
  },
  {
    version = "0.1.0-beta.4", date = "2026-11-20",
    es = {
      "Reloj de la run: arranca con el primer combate dentro, no al entrar; esperar al grupo ya "
        .. "no cuenta (los récords viejos se midieron desde la entrada).",
      "Excavation Site: Wetlands: la run ya no se reinicia sin parar ni dispara el contador por hora.",
      "Tras un /reload dentro de la mazmorra: sigue la misma run y no cuenta otra entrada.",
      "Ping al jefe: ya funciona con el juego en español.",
    },
    en = {
      "Run timer: starts with the first fight inside, not at the door; waiting for the group no "
        .. "longer counts (old records were timed from the entrance).",
      "Excavation Site: Wetlands: the run no longer keeps restarting or flooding the hourly count.",
      "After a /reload inside the dungeon: same run, no extra entry counted.",
      "Boss ping: now works with a Spanish game client.",
    },
  },
  {
    version = "0.1.0-beta.3", date = "2026-11-17",
    es = {
      "Lupa de la lente: elige su esquina en los ajustes; por defecto solo aparece al pasar el "
        .. "ratón por el minimapa.",
      "Bajo tierra: con poca opacidad la lente ya pinta el mapa de cuevas y Entrañas, también al "
        .. "cruzar puertas y bajar de nivel.",
      "Tras un /reload: la lente crece y se pinta entera a la primera.",
      "Zoom extra: se quita; la lente mantiene tu zoom.",
    },
    en = {
      "Lens magnifier: pick its corner in the settings; by default it only shows when the mouse "
        .. "is over the minimap.",
      "Underground: at low opacity the lens now paints caves and the Undercity, also through "
        .. "doors and down levels.",
      "After a /reload: the lens grows and paints in full the first time.",
      "Extra zoom: removed; the lens keeps your zoom.",
    },
  },
  {
    version = "0.1.0-beta.2", date = "2026-11-15",
    es = {
      "Minimap Lens: agranda el minimapa a demanda con un atajo, el botón lupa (dentro de una "
        .. "instancia) o /qdt lens; al apagarla todo vuelve como estaba.",
      "Ajustes de la lente: tamaño, opacidad, zoom extra, ocultar hierbas y minas, y moverla a "
        .. "donde quieras.",
      "Convivencia: funciona con EllesmereUI, ElvUI y otros minimapas, y te avisa una vez si "
        .. "otro addon no la deja.",
    },
    en = {
      "Minimap Lens: enlarges the minimap on demand with a keybinding, the magnifier button "
        .. "(inside an instance) or /qdt lens; turning it off puts everything back.",
      "Lens settings: size, opacity, extra zoom, hide herbs and ores, and move it wherever you want.",
      "Coexistence: works with EllesmereUI, ElvUI and other minimaps, and warns you once if "
        .. "another addon will not let it.",
    },
  },
  {
    version = "0.1.0-beta.1", date = "2026-11-15",
    es = {
      "Vista previa del widget: en los ajustes del Instance Tracker, el widget en curso, completado "
        .. "o en tu primera vez, y cada ajuste se ve en él al momento.",
      "Novedades: esta página, con lo que cambia en cada versión.",
      "Icono del minimapa: clic abre la ventana, mayús+clic el Historial y clic derecho un menú. "
        .. "Se oculta desde Ajustes generales o con /qdt minimap.",
      "Ventana principal (/qdt): Inicio, ajustes del Instance Tracker e Historial de runs en un solo sitio.",
      "Avisos de instancias: aviso al llegar a 10/10 con el tiempo hasta el siguiente hueco, y franja "
        .. "ámbar en la 8.ª y la 9.ª.",
      "Fin de run: tarjeta con tiempo, récord, muertes, XP, oro y reputación, y un botón para "
        .. "compartirla en el grupo.",
      "Instancias en la última hora: el detalle del widget cuenta las de toda la cuenta y cuándo "
        .. "se libera la siguiente.",
      "Copias y reinicios: entrar en otra copia de la mazmorra o reiniciarla empieza una run nueva.",
      "Pausa: al salir de la mazmorra el reloj se para y sigue al volver.",
      "Widget del Instance Tracker: reloj con tu récord y splits por jefe, barra de XP, y el oro y "
        .. "la reputación de la run.",
      "Barras: nueva textura en las barras de tiempo, de jefes y de XP.",
    },
    en = {
      "Widget preview: the Instance Tracker settings show the widget in progress, completed or on "
        .. "your first time, and every setting shows on it at once.",
      "What's new: this page, with what changes in each version.",
      "Minimap icon: click opens the window, shift+click the History and right click a menu. "
        .. "Hide it from General settings or with /qdt minimap.",
      "Main window (/qdt): Home, Instance Tracker settings and run History in one place.",
      "Instance alerts: a warning at 10/10 with the time until the next slot, and an amber strip "
        .. "on the 8th and 9th.",
      "End of run: a card with time, record, deaths, XP, gold and reputation, and a button to "
        .. "share it with the group.",
      "Instances in the last hour: the widget's detail counts the whole account's and when the "
        .. "next one frees up.",
      "Copies and resets: entering another copy of the dungeon or resetting it starts a new run.",
      "Pause: leaving the dungeon stops the clock; it goes on when you come back.",
      "Instance Tracker widget: clock with your record and boss splits, XP bar, and the run's gold "
        .. "and reputation.",
      "Bars: new texture on the time, boss and XP bars.",
    },
  },
}

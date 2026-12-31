<p align="center">
  <img src="../img/logo-sticker.png" alt="Desktop Stickers logo" width="120">
</p>

<h1 align="center">Desktop Stickers</h1>

<p align="center">
  <a href="../LICENSE"><img alt="License: GPL-3.0" src="https://img.shields.io/badge/License-GPL--3.0-blue.svg"></a>
  <a href="README-SP.md"><img alt="ES" src="https://img.shields.io/badge/lang-ES-red.svg"></a>
  <a href="README-IT.md"><img alt="IT" src="https://img.shields.io/badge/lang-IT-green.svg"></a>
  <a href="README-EN.md"><img alt="EN" src="https://img.shields.io/badge/lang-EN-blue.svg"></a>
  <a href="README-DE.md"><img alt="DE" src="https://img.shields.io/badge/lang-DE-orange.svg"></a>
  <a href="README-FR.md"><img alt="FR" src="https://img.shields.io/badge/lang-FR-9cf.svg"></a>
  <a href="README-RU.md"><img alt="RU" src="https://img.shields.io/badge/lang-RU-blueviolet.svg"></a>
  <a href="README-CN.md"><img alt="CN" src="https://img.shields.io/badge/lang-CN-yellow.svg"></a>
  <a href="README-JP.md"><img alt="JP" src="https://img.shields.io/badge/lang-JP-lightgrey.svg"></a>
</p>

Sticky notes flotantes para el escritorio de KDE Plasma. Aplicación
standalone Qt6/QML (no un plasmoid) que se instala como programa normal con
autostart — cada sticker es una ventana independiente, sin decoración, con
posición y tamaño persistentes, y visibilidad en todos los escritorios
virtuales como opción por-sticker (pin).

<p align="center">
  <img src="../img/screenshot-desktop-1.2.0.png" alt="Stickers flotantes sobre el escritorio de KDE Plasma" width="720">
</p>

## Requisitos

- Plasma 6.x (verificado con 6.7.4) y KWin, sesión Wayland o X11
- Qt 6.4+ (`Core`, `Gui`, `Qml`, `Quick`, `Widgets`, `DBus`)
- CMake, Bash

## Instalación

```bash
chmod +x scripts/install.sh
./scripts/install.sh
```

Compila el binario, lo instala en `~/.local/bin/desktop-stickers` y registra el
autostart. Ver [QUICKSTART-SP.md](QUICKSTART-SP.md) para la guía completa
(primer arranque, datos de prueba, troubleshooting) y `QA_CHECKLIST.md`
para el checklist manual de verificación.

## Features

- Crear stickers desde el icono de la bandeja o el botón "+" de un sticker
  existente (aparece en cascada, desplazado respecto al de origen), con id
  incremental
- Arrastrar por el escritorio (movimiento real vía `Window.startSystemMove()`),
  con la posición real (reportada por KWin, no por Qt) persistida tras cada
  arrastre y restaurada al reiniciar la app, vía una regla de ventana de
  KWin por sticker (`desktopstickers-sticker-<id>`)
- Redimensionar desde cualquier borde o esquina (el lado opuesto no se
  mueve), con el tamaño persistido y restaurado al reiniciar
- Los stickers se apilan como cualquier otra ventana: quedan por debajo de
  la aplicación que tenga el foco, tanto en Wayland como en X11 (no se
  quedan "siempre encima")
- Pin por sticker (botón 📍/📌): opt-in individual para que ese sticker sea
  visible en todos los escritorios virtuales a la vez, vía la misma regla
  de ventana de KWin del sticker; sin pin, el sticker solo existe en el
  escritorio donde se creó o se movió. Configurable por defecto desde
  Settings (Escritorios); de fábrica, todo sticker nuevo empieza sin pin
- Edición de texto en **Markdown completo** (encabezados, tablas, código,
  citas, listas, negrita/cursiva, enlaces, checkboxes), con alternancia
  automática: clic para editar, perder el foco para volver a la vista
  previa renderizada
- **Barra de formato Markdown** al editar, en seis grupos separados por `|`:
  estilos (negrita, cursiva, subrayado `<u>…</u>`, tachado), edición
  (deshacer, rehacer, quitar formato), encabezados H1-H3, listas (viñetas,
  numerada, tareas, reducir y aumentar sangría), texto (enlace, código en
  línea, cita) e inserción (imagen, tabla con selector de filas/columnas,
  aviso destacado, nota al pie, fecha y hora, bloque de código, línea
  horizontal). Los estilos se quitan al volver a pulsarlos y, sobre varias
  líneas, se aplican línea a línea. Al estrechar el sticker, los
  botones con menos prioridad se ocultan progresivamente de derecha a
  izquierda detrás de un botón "más opciones"; se puede ocultar del todo
  desde el header del sticker o por defecto desde Settings
- En la vista previa, los enlaces son clicables (se abren con la aplicación
  predeterminada del sistema) y los bloques de código se muestran en una caja con
  fondo diferenciado, conservando el sangrado y con la fuente monoespaciada
  del sistema
- Texto seleccionable en la vista previa: arrastrar selecciona (también
  dentro de los bloques de código) y Ctrl+C copia; un clic simple, también en
  las zonas sin texto, entra en edición. En un sticker recién creado el texto
  inicial aparece seleccionado
- Listas anidadas legibles: las subviñetas se muestran con guion (`-`) y
  sangría de 4 espacios, y las listas numeradas anidadas continúan la
  numeración del padre (`1.` → `1.1` → `1.2.1`)
- En edición, clic derecho abre un menú propio (Deshacer, Rehacer, Cortar,
  Copiar, Pegar, Seleccionar todo) sin salir del modo edición, y
  Tab/Shift+Tab sangran o des-sangran las líneas seleccionadas 4 espacios
  (lo que el Markdown necesita para anidar una sublista)
- Contenido con scroll: una nota larga no desborda el sticker, y el área de
  edición se desplaza automáticamente para mantener visible el cursor
  mientras se escribe
- Color de fondo: aleatorio, acento del sistema (sigue el tema de Plasma en
  vivo) o un color fijo elegido por el usuario — configurable desde
  Settings (Apariencia)
- Tipo y tamaño de letra configurables desde Settings: una lista de
  preferencia ordenada (ej. "Times New Roman" → "Liberation Serif") resuelta
  a la primera fuente realmente instalada en el equipo, con tamaño en
  puntos también configurable
- Nombre por sticker, editable desde el Panel de Stickers: si no se
  establece, se deriva automáticamente de la primera línea con contenido
  del texto (sin los `#` de encabezado). Se trunca a 30 caracteres tanto en
  la cabecera del sticker (`#<id> | <nombre o respaldo>`) como en el menú
  de bandeja y el Panel
- **Panel de Stickers**: listado completo sin límite, con buscador, orden
  (recientes/alfabético/color), clic para abrir, menú contextual (abrir,
  renombrar, duplicar), multi-selección y borrado con confirmación
  opcional + undo por unos segundos
- El icono de la bandeja del sistema lista las 10 notas modificadas más
  recientemente (sin paginación) — cada fila abre o reenfoca esa nota
- **Ocultar stickers / Mostrar stickers** en el menú de la bandeja (justo
  debajo de "Nuevo sticker"): esconde de golpe todos los stickers visibles
  y los vuelve a mostrar en el mismo sitio. Es temporal: no cuenta como
  cerrarlos, así que al reiniciar la app vuelven a aparecer
- El botón "✕" del sticker solo cierra su ventana — la nota sigue existiendo
  y se puede reabrir desde el menú de la bandeja o el Panel. Eliminar una
  nota es una acción aparte, siempre con opción de deshacer
- Cada sticker recuerda si estaba abierto o cerrado: uno cerrado (con "✕",
  Alt+F4 o el menú de ventana de KWin) sigue cerrado al reiniciar la app.
  Salir desde la bandeja o cerrar la sesión no cuenta como cerrarlos
- **Panel de Opciones/Settings** (clic derecho en la bandeja → Opciones →
  Configuración): apariencia (color/fuentes), comportamiento (barra
  Markdown por defecto, barra de tareas —una entrada por sticker o ninguna—,
  confirmación al borrar, acción del clic izquierdo de la bandeja: Panel,
  nuevo sticker o mostrar/ocultar), sistema (autostart, ruta de datos con botón "abrir
  carpeta", exportar/importar copia de seguridad) e idiomas
- **Interfaz multi-idioma**: selector de idioma en Settings, con el nombre
  de cada idioma escrito en sí mismo (ej. "Español", no "Spanish") junto a
  su bandera. Disponible de fábrica en español, inglés, francés, ruso,
  italiano, alemán, chino y japonés —
  cada idioma es un fichero JSON independiente en `src/i18n/`,
  auto-descubierto tanto al compilar como en tiempo de ejecución
- Submenú **"Opciones"** en el menú de la bandeja: Ayuda (documentación en
  GitHub), Aportaciones (apoyar al desarrollador), Ver licencia,
  Configuración y Acerca de
- Instancia única: si la app ya se está ejecutando, un segundo lanzamiento no
  abre una copia duplicada
- Recuperación automática si KWin se reinicia en mitad de la sesión (un
  crash, o `kwin_wayland --replace`): la persistencia de posición se
  re-engancha sola, sin reiniciar la app
- El instalador limpia reglas de KWin huérfanas de stickers ya eliminados
  en sesiones anteriores
- Autostart vía `.desktop` freedesktop estándar (no "Background Services"
  de Plasma), activable/desactivable desde Settings

<p align="center">
  <img src="../img/Desktop-stickers-markdown.png" alt="Ejemplo de sticker con Markdown renderizado: títulos, tablas y bloques de código" width="720">
</p>

## Almacenamiento

Desktop Stickers sigue el estándar **XDG Base Directory** — nada se
guarda en una carpeta propia suelta en el home.

Los stickers se guardan en `$XDG_DATA_HOME/desktop-stickers/stickers.json`
(típicamente `~/.local/share/desktop-stickers/stickers.json`):

```json
{
  "stickers": [
    {
      "id": "001",
      "name": "",
      "text": "Contenido en Markdown",
      "color": "#FFD700",
      "x": 100,
      "y": 200,
      "width": 300,
      "height": 250,
      "pinned": false,
      "visible": true,
      "fontFamily": "Liberation Serif",
      "fontSize": 10,
      "created": "2026-08-17T10:30:00Z",
      "modified": "2026-08-17T15:45:00Z"
    }
  ]
}
```

`visible` indica si la ventana del sticker se abre al arrancar la app (un
registro sin ese campo, de versiones anteriores a v1.2.0, cuenta como
visible).

Las preferencias de la app se guardan por separado en
`$XDG_CONFIG_HOME/desktop-stickers/settings.json` (típicamente
`~/.config/desktop-stickers/settings.json`) — apariencia, comportamiento,
autostart e idioma.

> Si vienes de una versión anterior a v1.1.0: la primera vez que ejecutes el
> binario nuevo, tus datos se migran automáticamente y en silencio desde
> la ruta vieja `~/.stickers/` a las dos rutas XDG de arriba. No hace
> falta ninguna acción manual.

## Descargas

Todas las versiones publicadas están en la página de
[Releases](https://github.com/JavierLobo/KDE.DESKTOPSTICKERS/releases)
del repositorio, cada una con su código fuente y notas de la versión.

## Licencia

GPL-3.0

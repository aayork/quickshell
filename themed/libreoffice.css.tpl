/* LibreOffice (GTK 3), drawn like the shell's own controls.
   Generated into ~/.local/state/aayork-quickshell/current/theme/libreoffice.css
   by bin/theme-set-templates; bin/libreoffice-themed puts Adwaita underneath
   and installs the result as a GTK theme that only LibreOffice is given.

   The tints are the ones in ui/*.qml (Field, Select, TextButton, IconButton,
   Scrollbar): the foreground at 4 to 25% over one flat background. They are
   mixed here, not see-through, because LibreOffice paints some parts itself. */

@define-color theme_fg_color {{ foreground }};
@define-color theme_text_color {{ foreground }};
@define-color theme_bg_color {{ background }};
@define-color theme_base_color {{ background }};
@define-color theme_selected_bg_color {{ accent }};
@define-color theme_selected_fg_color {{ background }};
@define-color insensitive_bg_color {{ background }};
@define-color insensitive_fg_color {{ muted }};
@define-color insensitive_base_color {{ background }};
@define-color theme_unfocused_fg_color {{ foreground }};
@define-color theme_unfocused_text_color {{ foreground }};
@define-color theme_unfocused_bg_color {{ background }};
@define-color theme_unfocused_base_color {{ background }};
@define-color theme_unfocused_selected_bg_color {{ accent }};
@define-color theme_unfocused_selected_fg_color {{ background }};
@define-color borders {{ mix background foreground 12% }};
@define-color unfocused_borders {{ mix background foreground 12% }};
@define-color warning_color {{ yellow }};
@define-color error_color {{ red }};
@define-color success_color {{ green }};

* {
  border-radius: 0;
  text-shadow: none;
  -gtk-icon-shadow: none;
  font-family: monospace;
  font-size: 12px;
}

/* One flat surface: window, bars, sidebar, status bar */
window, window:backdrop, dialog, .background, .background:backdrop,
headerbar, headerbar:backdrop, .titlebar, .titlebar:backdrop,
menubar, menubar:backdrop, .menubar,
toolbar, toolbar:backdrop, .toolbar, .primary-toolbar,
statusbar, statusbar:backdrop,
notebook, notebook > stack, notebook > stack:not(:only-child),
notebook > header, notebook > header:backdrop {
  background: {{ background }};
  color: {{ foreground }};
  border-color: {{ mix background foreground 12% }};
  box-shadow: none;
}
toolbar, menubar, statusbar { border: none; }
label { color: inherit; }
label:disabled { color: {{ muted }}; }
separator, menu separator, popover separator { background: {{ mix background foreground 12% }}; color: {{ mix background foreground 12% }}; }

/* Menus */
menubar > menuitem { color: {{ foreground }}; }
menubar > menuitem:hover { background: {{ mix background foreground 8% }}; color: {{ foreground }}; box-shadow: none; }
menu, .menu, .context-menu, popover, popover.background {
  background: {{ background }};
  color: {{ foreground }};
  border: 1px solid {{ mix background foreground 20% }};
}
menu menuitem, .menu menuitem, modelbutton { border-radius: 2px; }
menu menuitem:hover, .menu menuitem:hover, modelbutton:hover { background: {{ mix background foreground 8% }}; color: {{ foreground }}; }
menubar > menuitem:disabled, menu menuitem:disabled, .menu menuitem:disabled { color: {{ muted }}; }
menu menuitem accelerator { color: {{ dark_foreground }}; }

/* Buttons (TextButton) */
button, button:backdrop, combobox button, spinbutton button {
  background: {{ mix background foreground 5% }};
  color: {{ foreground }};
  border: 1px solid {{ mix background foreground 10% }};
  border-radius: 2px;
  box-shadow: none;
}
button:hover { background: {{ mix background foreground 10% }}; border-color: {{ mix background foreground 22% }}; }
button:active, button:checked, button:checked:backdrop { background: {{ mix background foreground 16% }}; }
button:disabled { background: {{ background }}; color: {{ muted }}; }
button.suggested-action, button.default { background: {{ accent }}; color: {{ background }}; border-color: {{ accent }}; }
button.suggested-action:hover, button.default:hover { background: {{ mix accent bright_foreground 12% }}; color: {{ background }}; }
button.destructive-action { background: {{ red }}; color: {{ background }}; border-color: {{ red }}; }

/* Toolbar buttons (IconButton): nothing until hovered */
toolbar button, toolbar button:backdrop, toolbar button:disabled,
button.flat, button.flat:backdrop, button.flat:disabled {
  background: none;
  border-color: transparent;
  box-shadow: none;
}
toolbar button:hover, button.flat:hover { background: {{ mix background foreground 8% }}; border-color: transparent; }
toolbar button:active, toolbar button:checked, toolbar button:checked:backdrop,
button.flat:active, button.flat:checked { background: {{ mix background foreground 16% }}; border-color: transparent; }

/* Fields and drop-downs (Field, Select) */
entry, entry:backdrop, spinbutton, spinbutton:backdrop, spinbutton:not(.vertical) {
  background: {{ mix background foreground 4% }};
  color: {{ foreground }};
  caret-color: {{ accent }};
  border: 1px solid {{ mix background foreground 20% }};
  border-radius: 2px;
  box-shadow: none;
}
entry:focus, spinbutton:focus { border-color: {{ accent }}; box-shadow: none; }
entry:disabled, spinbutton:disabled { background: {{ background }}; color: {{ muted }}; }
spinbutton entry, spinbutton button, spinbutton:not(.vertical) button { border: none; background: none; }
combobox button, combobox button.combo, combobox button:backdrop {
  background: {{ mix background foreground 4% }};
  color: {{ dark_foreground }};
  border-color: {{ mix background foreground 20% }};
}
combobox button:hover { background: {{ mix background foreground 8% }}; color: {{ foreground }}; }
/* Adwaita rounds only the outer corners of a joined pair, more specifically. */
.linked:not(.vertical) > entry, .linked:not(.vertical) > entry:first-child,
combobox .linked:not(.vertical) > entry, combobox .linked:not(.vertical) > entry:first-child,
combobox .linked:not(.vertical) > entry:not(:only-child) { border-radius: 2px 0 0 2px; }
.linked:not(.vertical) > button:last-child,
combobox .linked:not(.vertical) > button, combobox .linked:not(.vertical) > button:last-child,
combobox .linked:not(.vertical) > button:not(:only-child) { border-radius: 0 2px 2px 0; }
combobox .linked:not(.vertical) > button:only-child { border-radius: 2px; }

/* Lists and text */
textview, textview text, iconview, .view, .view:backdrop, list, list row, treeview.view {
  background-color: {{ background }};
  color: {{ foreground }};
}
list row:hover, row.activatable:hover, treeview.view:hover { background-color: {{ mix background foreground 8% }}; }
.view:selected, .view:selected:focus, treeview.view:selected, treeview.view:selected:focus,
iconview:selected, list row:selected, row:selected {
  background-color: {{ mix background foreground 16% }};
  color: {{ bright_foreground }};
}
selection, entry selection, textview text selection, label selection { background-color: {{ accent }}; color: {{ background }}; }
treeview.view header button, treeview.view header button:backdrop {
  background: {{ background }};
  color: {{ dark_foreground }};
  border-color: {{ mix background foreground 12% }};
  border-radius: 0;
}

/* Checks, radios, switches, sliders */
check, check:backdrop, radio, radio:backdrop {
  background: {{ mix background foreground 4% }};
  color: {{ background }};
  border: 1px solid {{ mix background foreground 25% }};
  box-shadow: none;
}
check { border-radius: 2px; }
radio { border-radius: 999px; }
check:checked, check:indeterminate, radio:checked, radio:indeterminate,
check:checked:backdrop, radio:checked:backdrop {
  background-color: {{ accent }};
  color: {{ background }};
  border-color: {{ accent }};
}
check:disabled, radio:disabled { border-color: {{ muted }}; background-color: {{ background }}; color: {{ muted }}; }
switch { background: {{ mix background foreground 15% }}; border-radius: 999px; border: none; }
switch:checked { background: {{ accent }}; }
switch slider { background: {{ bright_foreground }}; border-radius: 999px; border: none; box-shadow: none; }
scale trough, progressbar trough { background: {{ mix background foreground 15% }}; border: none; }
scale highlight, progressbar progress { background: {{ accent }}; border: none; }
scale slider { background: {{ bright_foreground }}; border: none; border-radius: 2px; box-shadow: none; }

/* Tabs and frames */
notebook > header tab { color: {{ dark_foreground }}; background: none; box-shadow: none; }
notebook > header tab:hover { color: {{ foreground }}; box-shadow: none; }
notebook > header tab:checked { color: {{ foreground }}; box-shadow: inset 0 -2px {{ accent }}; }
frame > border, scrolledwindow, .frame { border-color: {{ mix background foreground 12% }}; }
expander arrow { color: {{ dark_foreground }}; }

/* Scrollbar.qml */
scrollbar, scrollbar:backdrop, scrollbar trough { background: {{ background }}; border: none; }
scrollbar slider { background: {{ mix background foreground 25% }}; border-radius: 3px; }
scrollbar slider:hover { background: {{ mix background foreground 40% }}; }
scrollbar slider:active { background: {{ mix background foreground 55% }}; }

tooltip, tooltip.background {
  background: {{ background }};
  color: {{ foreground }};
  border: 1px solid {{ mix background foreground 20% }};
}
tooltip * { background: none; color: inherit; }
infobar, infobar > revealer > box { background: {{ mix background foreground 5% }}; color: {{ foreground }}; border-color: {{ mix background foreground 12% }}; }
*:link, link, button.link, button.link > label, label link { color: {{ accent }}; }
*:visited, link:visited { color: {{ magenta }}; }

window.csd decoration, decoration, headerbar, .titlebar:not(headerbar),
.background.csd .titlebar, .background .titlebar:first-child { border-radius: 0; }

/* No window buttons: the close-document x at the end of the menu bar, and
   any title bar's own. Hyprland's keys do that job, as everywhere else. */
grid > button.small-button, headerbar button.titlebutton, .titlebar button.titlebutton {
  opacity: 0;
  min-width: 0;
  min-height: 0;
  padding: 0;
  margin: 0;
  border: none;
  background: none;
  -gtk-icon-source: none;
}
grid > button.small-button image, headerbar button.titlebutton image, .titlebar button.titlebutton image {
  -gtk-icon-source: none;
  -gtk-icon-transform: scale(0);
  min-width: 0;
  min-height: 0;
}

/* LibreOffice sizes the toolbar's style and font boxes by the window's own
   font but writes in them with the field's, and in monospace "Default
   Paragraph Style" is wider than it allows for. So the window asks for 12pt
   (only whole points count) while everything in it stays at 12px, and the
   fields keep less padding. */
window, window.background, .background, window:backdrop { font-size: 16px; }
window *, menu, menuitem, menu *, popover * { font-size: 12px; }
entry, entry:backdrop { padding-left: 6px; padding-right: 3px; }

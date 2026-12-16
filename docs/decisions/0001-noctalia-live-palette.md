# ADR-0001: Noctalia owns live colors; Breeze-Dark icons and docx MIME icons

## Status
Accepted

## Date
2026-12-16

## Context
Desktop colors should follow the wallpaper without a rebuild. Noctalia resolves
the wallpaper palette and renders built-in templates plus the `umbriel_settings`
user template. Luciole reads `~/.config/luciole/colors.toml` and recolors SVGs
that declare `ColorScheme-*` classes. Papirus folder icons are hardcoded blue;
OnlyOffice-saved `.docx` files carry no embedded preview.

## Decision
- Noctalia is the single source of live colors:
  `theme.templates.builtin_ids` includes `kitty`, `qt`, `alacritty`, `niri`,
  `umbriel`, and `luciole`; `umbriel_settings` writes the full palette JSON for
  Umbriel Settings.
- Icon theme is `breeze-dark` (GTK3/4, Qt, xsettingsd, dconf) so folders carry
  `ColorScheme-Accent` and follow the Noctalia palette. `hicolor` maps
  `folder-projects` to Breeze's `folder-git.svg` because Breeze lacks that XDG
  special-folder name.
- `.docx` files without embedded previews show Breeze-Dark's document MIME icon;
  no custom text-preview thumbnailer is installed. PDFs keep Poppler thumbnails.

## Alternatives considered
- Papirus with `papirus-folders`: static folder color, does not follow palette.
- Custom text-render docx thumbnailer: misleading layout, removed after review.
- LibreOffice-based thumbnailer: 2.7 GiB closure for thumbnails only.

## Consequences
- Wallpaper changes update Noctalia, templates, Luciole, and Breeze folders
  live; running apps need a relaunch and Umbriel Settings needs Reload/relaunch.
- Stylix base16 scheme still comes from the repo wallpaper and rebuild.

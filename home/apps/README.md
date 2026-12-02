# App configs (dotfiles)

Each subdirectory here is a real directory in the repo that home-manager
symlinks into place. Example:

```
home/apps/MangoHud/MangoHud.conf
        ↓ (symlink)
~/.config/MangoHud -> ~/nixos-btw/home/apps/MangoHud
```

Because the **directory** is linked (not each file), apps that replace files
atomically still write into the repo. Config edits need no rebuild; the NixOS
rebuild only creates the link.

To add an app:

1. `mkdir -p home/apps/<app>`
2. Add the app's default config file(s).
3. In `home/default.nix` add:

   ```nix
   xdg.configFile."<app>".source =
     config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/<app>";
   ```

4. `bash ~/nixos-btw/activate.sh`

If `~/.config/<app>` already exists, home-manager moves it to
`~/.config/<app>.hm-backup` and replaces it with the link.

Exception: `home/apps/niri/` only keeps the live pieces (`noctalia.kdl`,
`scripts/`). The main niri config is generated from `home/niri/*.nix`.

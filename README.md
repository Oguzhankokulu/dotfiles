# My Dotfiles

Welcome to my personal configuration files (dotfiles) for **Ubuntu**. 
This setup uses **GNOME** with **PaperWM**, **Kitty** terminal, and **Zsh**.

## Preview
![alt text](<Screenshot from 2026-01-02 03-15-39.png>)
![alt text](<Screenshot from 2026-01-02 03-15-20.png>)

## What's Inside?
* **Shell:** Zsh + Starship
* **Terminal:** Kitty
* **Fetch:** Fastfetch (Custom config)
* **Window Management:** PaperWM (GNOME Extension)
* **Theme:** Colloid GTK & Icons
* **Apps:** Vencord (Discord), Spicetify (Spotify)

## Restore After a Fresh Install

1. Install Ubuntu with GNOME, open a terminal and sign in to GitHub. Choose **GitHub.com**, then **HTTPS**, and answer **Yes** when it asks to authenticate Git. This is also what lets the weekly backup upload again.

   ```bash
   sudo apt install -y git gh
   gh auth login
   ```

2. Download this repository and run the script. It asks for your password, and whether to install your other apps as well.

   ```bash
   gh repo clone Oguzhankokulu/dotfiles ~/dotfiles
   ~/dotfiles/install.sh
   ```

3. Log out and back in.
4. Go through [what is left to do by hand](#left-to-do-by-hand).

`install.sh` puts back:
* the terminal, shell, fonts, theme and icons
* the GNOME extensions, downloaded in the version that fits your GNOME
* the GNOME settings, keyboard shortcuts, extension settings and wallpaper
* the weekly backup

It is safe to run again. Files it would replace are moved to `~/dotfiles-replaced-<date>` first. To run only some steps, name them: `./install.sh files settings`. The steps are `packages`, `files`, `fonts`, `extensions`, `settings`, `timer` and `apps`.

### Left to do by hand

* Install the apps that are not in Ubuntu's archive. `install.sh` lists them at the end.
* Install [Spicetify](https://spicetify.app) and [Vencord](https://vencord.dev). Their settings are already in place.
* Copy the Obsidian settings into your vault: `cp -r ~/dotfiles/backup-misc/.obsidian /path/to/vault/`
* Put back `~/.secrets.zsh`, SSH keys and other private files from your own backup. They are never stored here.
* Check that the weekly backup works: run `~/dotfiles/backup.sh`. It should end with "Backup finished."

## Weekly Backup

`backup.sh` runs every Sunday at 20:00, or after the next login if the computer was off. It saves the settings, the lists of extensions and apps, and a few config files to `backup/`, then commits and pushes them.

```bash
./backup.sh                                       # back up now
./backup.sh --no-push                             # save only, to look at the result first
systemctl --user list-timers dotfiles-backup.timer  # when it runs next
journalctl --user -u dotfiles-backup              # what happened last time
```

Private data is kept out in two ways:
* `lib/filter_settings.py` saves only a fixed list of settings. Histories, locations and window titles are left out.
* `lib/check_private.py` looks for passwords, tokens, keys and email addresses before every upload. If it finds any, nothing is uploaded and a notification names the file.

## Structure

| Folder | Contents |
|---|---|
| `fastfetch`, `kitty`, `spicetify`, `starship`, `vencord`, `zsh`, `systemd` | Config files, linked into place with GNU Stow |
| `ui` | The Colloid theme and icons |
| `backup` | Written by `backup.sh`, do not edit |
| `backup-misc` | Obsidian settings |

#!/usr/bin/env bash

gsettings set org.gnome.desktop.interface gtk-theme 'Chicago95'
gsettings set org.gnome.desktop.interface icon-theme 'Chicago95'
gsettings set org.gnome.desktop.interface cursor-theme 'Pluto-Neon'
gsettings set org.gnome.desktop.interface cursor-size 20
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'

xdg-mime default org.gnome.Nautilus.desktop inode/directory
xdg-mime default org.gnome.Nautilus.desktop application/x-gnome-saved-search
xdg-mime default brave-browser.desktop x-scheme-handler/http
xdg-mime default brave-browser.desktop x-scheme-handler/https
xdg-mime default brave-browser.desktop text/html

hyprctl setcursor Pluto-Neon 20 >/dev/null 2>&1 || true

# Retrieve the UUID from ``metadata.json``
ifeq ($(shell id -u), 0)
  $(error "This Makefile should not be run as root. Please run as a normal user.")
endif

UUID = $(shell grep -E '^[ ]*"uuid":' ./metadata.json | sed 's@^[ ]*"uuid":[ ]*"\(.\+\)",[ ]*@\1@')
VERSION = $(shell grep version tsconfig.json | awk -F\" '{print $$4}')

ifeq ($(XDG_DATA_HOME),)
XDG_DATA_HOME = $(HOME)/.local/share
endif

ifeq ($(strip $(DESTDIR)),)
INSTALLBASE = $(XDG_DATA_HOME)/gnome-shell/extensions
SCRIPTS_BASE = $(XDG_DATA_HOME)/remy-tiling/scripts
else
INSTALLBASE = $(DESTDIR)/usr/share/gnome-shell/extensions
SCRIPTS_BASE = $(DESTDIR)/usr/lib/remy-tiling/scripts
endif
INSTALLNAME = $(UUID)

PROJECTS = floating_exceptions

ICON_NAME = dev.remyjouni.remy-tiling-exceptions
ICON_SRC = icons/mosaic-logo.svg
ICON_SIZE = scalable
ICON_INSTALL_DIR = $(XDG_DATA_HOME)/icons/hicolor/$(ICON_SIZE)/apps

SHORTCUT_NAME = $(ICON_NAME).desktop
SHORTCUT_SRC = ./$(SHORTCUT_NAME)
SHORTCUT_INSTALL_DIR = $(XDG_DATA_HOME)/applications

# Automatically find all .po files and map them to their target .mo paths
PO_FILES = $(wildcard po/*.po)
MO_FILES = $(patsubst po/%.po, _build/locale/%/LC_MESSAGES/$(UUID).mo, $(PO_FILES))

$(info UUID is "$(UUID)")

.PHONY: all clean install zip-file setup deps enable-ext my-gnome-shortcuts install-config translations

sources = src/*.ts *.css

all: depcheck compile translations

clean:
	rm -rf _build target
	rm -f tsconfig.tsbuildinfo

# Configure local settings on system
configure:
	sh scripts/configure.sh

compile: $(sources) clean
	./node_modules/.bin/tsc --build --force
	cp -r metadata.json icons *.css schemas _build

# Main build target for translations (skipped if gettext isn't installed;
# the extension then runs in English)
translations:
	@if command -v msgfmt >/dev/null 2>&1; then \
		$(MAKE) --no-print-directory $(MO_FILES); \
	else \
		echo "msgfmt not found (install gettext): skipping translations"; \
	fi

# Rule to compile a single .po file into a .mo file
_build/locale/%/LC_MESSAGES/$(UUID).mo: po/%.po
	@mkdir -p $(dir $@)
	msgfmt -o $@ $<
	@echo "Compiled translation: $< -> $@"

clean-translations:
	rm -rf _build/locale

# Rebuild, install, reconfigure local settings, restart shell, and listen to journalctl logs
debug: depcheck compile translations install enable restart-shell listen

depcheck:
	@echo depcheck
	@if [ ! -x node_modules/.bin/tsc ]; then \
		echo \
		echo 'You must install the TypeScript compiler to transpile: run "npm install" in the repository root'; \
		exit 1; \
	fi

enable:
	gnome-extensions enable "hello@remyjouni.dev"

disable:
	gnome-extensions disable "hello@remyjouni.dev"

listen:
	journalctl -o cat -n 0 -f "$$(which gnome-shell)" | grep -v warning

# One-command setup on a new machine: build, install, seed config, enable, and
# apply personal GNOME shortcuts. Never runs scripts/configure.sh.
setup: deps compile translations compile-schemas install install-config enable-ext my-gnome-shortcuts
	@echo
	@echo "Remy Tiling installed. Log out and back in to load it."

deps:
	@if [ ! -x node_modules/.bin/tsc ]; then npm ci; fi

enable-ext:
	sh scripts/enable.sh "$(UUID)"

my-gnome-shortcuts:
	sh scripts/my-gnome-shortcuts.sh

# Kept for muscle memory; same as setup (no longer rewrites GNOME shortcuts)
local-install: setup

install: install-icon install-shortcut
	rm -rf $(INSTALLBASE)/$(INSTALLNAME)
	mkdir -p $(INSTALLBASE)/$(INSTALLNAME) $(SCRIPTS_BASE)
	cp -r _build/* $(INSTALLBASE)/$(INSTALLNAME)/

# Seed the floating-exceptions config, never overwriting an existing one
ifeq ($(XDG_CONFIG_HOME),)
XDG_CONFIG_HOME = $(HOME)/.config
endif
CONFIG_DIR = $(XDG_CONFIG_HOME)/remy-tiling

install-config:
	@if [ -f "$(CONFIG_DIR)/config.json" ]; then \
		echo "Keeping existing $(CONFIG_DIR)/config.json"; \
	else \
		mkdir -p "$(CONFIG_DIR)" && cp config/config.json "$(CONFIG_DIR)/config.json" && \
		echo "Installed default floating exceptions to $(CONFIG_DIR)/config.json"; \
	fi

uninstall: uninstall-icon uninstall-shortcut
	rm -rf $(INSTALLBASE)/$(INSTALLNAME)

restart-shell:
	@echo "Restart shell!"
ifneq ($(WAYLAND_DISPLAY),) # Don't restart if WAYLAND_DISPLAY is set
	@echo "WAYLAND_DISPLAY is set, not restarting shell";
else
	if bash -c 'xprop -root &> /dev/null'; then \
		pkill -HUP gnome-shell; \
	else \
		gnome-session-quit --logout; \
	fi
	sleep 3
endif

zip-file: all
	rm -f _build/schemas/gschemas.compiled
	cd _build && zip -qr "../$(UUID)_$(VERSION).zip" .

.NOTPARALLEL: debug local-install setup

install-icon:
	mkdir -p $(ICON_INSTALL_DIR)
	cp $(ICON_SRC) $(ICON_INSTALL_DIR)/$(ICON_NAME).svg

uninstall-icon:
	rm -f $(ICON_INSTALL_DIR)/$(ICON_NAME).svg

install-shortcut:
	mkdir -p $(SHORTCUT_INSTALL_DIR)
	cp $(SHORTCUT_SRC) $(SHORTCUT_INSTALL_DIR)

uninstall-shortcut:
	rm -f $(SHORTCUT_INSTALL_DIR)/$(SHORTCUT_NAME)

compile-schemas:
	mkdir -p _build/schemas
	glib-compile-schemas schemas --targetdir=_build/schemas

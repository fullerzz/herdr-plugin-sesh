# Herdr app

In the [Herdr desktop app](https://herdr.dev), `sesh` opens a picker for local
and remote spaces, configured sessions, and zoxide directories. Pick an open
space to switch to it or a session or directory to create one. The `sesh-last`
mod returns to the previous space.

For the terminal UI, see [Herdr TUI setup](index.md#choose-your-herdr-integration).

## Desktop picker demo

![Preview and switch to atlas-api, jump back with sesh-last, and create design-system](assets/picker-demo-app.gif){ loading=lazy width=700 }

## Install

1. From the repository checkout, build `herdr-sesh` and link both mods into
   the app home (`~/.config/herdr-app` by default, or `HERDR_APP_HOME`).

    ```bash
    just install-app-mod
    ```

2. Put `herdr-sesh` on your login shell's `PATH`. If `~/.local/bin` is on that
   path, link the build there. Skip `ln -s` if the link already points to
   this checkout's binary.

    ```bash
    mkdir -p ~/.local/bin
    ln -s "$PWD/bin/herdr-sesh" ~/.local/bin/herdr-sesh
    ```

3. Merge these bindings into `keys.json` in the app home.

    ```json
    {
      "global": {
        "cmd-k": "mod.open:sesh",
        "cmd-;": "mod.open:sesh-last"
      }
    }
    ```

Press **Cmd+K** to open the picker, or run
`herdr-app do mod.open '{"name":"sesh"}'`.

Use `~/.config/herdr-sesh/config.toml` or set `HERDR_SESH_CONFIG`. Edit settings
with `herdr-sesh config edit` or the [picker shortcut](keybindings.md#native-picker-controls).
See the [configuration lookup order](config.md#configuration-file-lookup).

## Switch to the last space

Press **Cmd+semicolon** to return to the most recent other space that is still
open. Press it again to switch back. If there is no previous space, the app
shows a notification.

By default, history records switches made through Sesh. To include sidebar and
other app navigation, add a `sesh-last` block to your active layout. If you use
the built-in `main` layout, clone it first.

```bash
herdr-app do layout.clone '{"name":"main","as":"my-layout"}'
```

Append this block to the root `children` array in your active layout's JSON
file under `layouts/` in the app home. If you cloned `main`, edit
`my-layout.json` and switch to that layout after saving.

```json
{ "id": "sesh-last", "type": "block", "size": { "px": 0 }, "content": { "mod": "sesh-last" } }
```

The block records only while its layout is active and skips spaces shown for
less than 500 ms. With the block active and two spaces open, `just test-app-last`
checks switching in the running app and adds entries to its history.

## How it works

The mod runs the terminal picker in a dialog. Selecting an entry or pressing
++esc++ closes it. If the picker fails, press ++enter++ to dismiss the error.
Reopening the picker stops any earlier picker terminal.

The mods set `HERDR_SESH_BACKEND=app`. For direct CLI use, see
[backend selection](commands.md#choose-the-herdr-backend).

## Select an existing remote space

Register the machine with herdr-core using its SSH target.

```bash
hc machine add buntu26
```

In the picker, search by machine or space name, then select an entry such as
`[buntu26] api`. Selecting an open space leaves its running tabs and panes
intact. To connect or preview from the CLI, use the qualified ID from
`herdr-app ls`.

```bash
HERDR_SESH_BACKEND=app herdr-sesh connect buntu26/sp1
HERDR_SESH_BACKEND=app herdr-sesh preview buntu26/sp1
```

The native picker and CLI use a built-in remote directory listing and Git
status with a shared 3-second timeout. If Git is missing or the folder is
outside a repository, the preview shows the listing alone. Other Git errors
add one line after the listing. If the remote command fails or times out, the
preview shows space details and the error.

Live pane previews read the remote terminal. The experimental fzf picker
shows only the remote space's name, machine, and path.

## Create a remote space from a configured workspace

In your native [Sesh config](config.md#configuration-file-lookup), add a
`[[workspace]]` with a machine name from `hc machine ls`.

```toml
[[workspace]]
name = "api"
machine = "buntu26"
path = "~/src/api"
```

Select `[buntu26] api` in the picker or run
`HERDR_SESH_BACKEND=app herdr-sesh connect api`. Sesh applies the configured
layout, `env`, startup commands, and `wait_for` checks on that machine. If a
space with that name is already open there, Sesh switches to it.

- `~` and relative workspace paths start at the remote home. Relative tab
  and pane paths start at the workspace path. Use absolute paths for another
  user's home.
- `[[rule]]`, zoxide, and `workspace_defaults.startup` apply only
  to local paths.
- A local session or directory takes precedence over a remote workspace
  with the same name. Use the picker or the open space's qualified ID.
  Bare path targets always resolve locally.

## Differences from the Herdr plugin

See the [integration comparison](index.md#choose-your-herdr-integration).

| Behavior | Herdr app |
| --- | --- |
| History | Uses `$XDG_STATE_HOME/herdr-sesh/herdr-app/` with `~/.local/state` as the default state root. |
| Pane splits | Split evenly. The visible tab returns focus to the original pane. In a hidden tab the last split keeps focus. |
| Pane `env` | Shell startup files can override values. Values are visible in process arguments. Root panes with `env` run login startup files twice. |
| Pane `path` | Split panes change directory after shell startup and require sh, bash, zsh, or fish 3.4 or newer. A failed `cd` leaves the split in its starting directory. For root panes, shell startup files can change the configured directory. |
| `connect --no-focus` | Restores the previously visible tab after creation. The new space keeps its last configured tab active. |

Exiting a root pane's inner login shell drops the configured `env` overrides.
Sesh hides app creation error details that echo a configured `env` value.

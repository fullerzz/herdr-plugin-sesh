# Record the Sesh picker

The TUI take opens the installed Herdr plugin in Ghostty. The desktop take opens the Sesh mod in Herdr.app. Both use the same macOS guest and Catppuccin Mocha theme. The picker lists open Herdr workspaces, a configured project, and directories seeded from [the zoxide fixture](zoxide-projects.txt). The recorder checks each resulting focus with the corresponding Herdr API.

The TUI take filters to `atlas`, selects `atlas-api`, scrolls its live terminal preview, widens the divider, and switches to the workspace.

The desktop take follows one working session in three beats:

1. From `atlas-web`, filter to `api` and open the live preview of the `atlas-api` dev server. Widen the divider until its request lines stop wrapping, scroll to the newest requests, and switch.
2. Return to `atlas-web` with the `sesh-last` mod.
3. Open the picker again, now showing `atlas-api` as the last workspace. Filter to `des` and create `design-system` from its configured tab: a shell beside its running dev server.

## Re-record

From the repository root on the Apple Silicon recording Mac, run one of these commands. The second argument can be a commit, tag, or branch that contains the chosen integration.

```sh
just record-picker-demo                # both integrations on one clone, using HEAD
just record-picker-demo tui HEAD       # Herdr plugin in Ghostty
just record-picker-demo app HEAD       # Herdr.app mod
```

The recipe clones the stopped `sesh-demo-base`, builds the plugin from a clean export of the selected revision, and uses the recording scripts in the current checkout. It shuts down its working clone on exit and retains the disk for inspection. It writes `master.mkv`, `picker-demo.gif`, and `contact-sheet.png` in `scratch/picker-demo/<clone>/<tui-or-app>/`. The master preserves the RGB framebuffer at 30 fps. The looping GIF uses an adaptive palette at 25 fps. GIF supports 256 colors per color table.

Review the contact sheet and play the GIF at 700 pixels wide. In the TUI take, check that later route checks visibly replace the first rows during the scroll, before the divider moves, and that the final workspace shows the 30 passing route checks. In the desktop take, check that request lines wrap before the divider moves and fit afterwards, that the scroll reaches the newest request, and that the final space shows the shell beside the finished token build. In both, check the two ends of the loop for first-login prompts, and the directory and live previews for fixture-only text. After review, copy the TUI GIF to `docs/assets/picker-demo.gif` and the desktop GIF to `docs/assets/picker-demo-app.gif`. Both paths use Git LFS. The recipe leaves replacement of those assets to the reviewer. When you are finished inspecting a take, its stopped VM can be removed with `lume delete <clone>`.

A desktop take can stop with `Desktop picker did not show …` followed by an empty picker screen. The picker occasionally misses the resize that follows its launch in the app dialog and draws nothing until the next one. The recorder rejects that take; run the recipe again.

## Recording Mac and template

The prepared local template is sufficient for routine takes. To rebuild it on a different Mac:

1. On the recording Mac, install the optional VM and capture tools with `brew install lume ffmpeg jq`. These tools are only needed to record demos. Run `mise install` in this repository for Go, just, and uv. Allow disk space for the macOS restore and spare recording clones. [Lume quickstart](https://cua.ai/docs/lume/quickstart)
2. Create `sesh-demo-base` using the Tahoe unattended preset, a 1600×1000 display, 4 CPUs, 8 GiB RAM and a 64 GiB disk. Use the local `lume` user, automatic login, SSH, NAT and zero shared folders. Keep the guest signed out of Apple services. Complete first login in the guest viewer. The template used here ran macOS 26.6.2 (25G83).

   ```sh
   lume create sesh-demo-base --ipsw /path/to/Tahoe_Restore.ipsw --unattended tahoe \
     --cpu 4 --memory 8GB --disk-size 64GB --display 1600x1000 --network nat
   lume run sesh-demo-base --display vnc
   ```

3. Install the signed CuaDriver app and its CLI in the guest. Run `~/.local/bin/cua-driver telemetry disable`, then `~/.local/bin/cua-driver permissions grant`. Grant the guest app Accessibility and Screen Recording. Approve its System Events and direct screen-capture prompts when exercising the app list and screenshot. Confirm `permissions status --json` reports Accessibility and Screen Recording from the guest daemon. [Driver installation](https://cua.ai/docs/cua-driver/quickstart) · [VM permissions](https://cua.ai/docs/cua-driver/guides/vms-and-remote)
4. Install Ghostty in `/Applications`, the Retina and Bold faces of FiraCode Nerd Font, the Xcode Command Line Tools (Git, Swift and Make), Herdr TUI and zoxide in the guest. The command-line programs must resolve under `~/.local/bin` or the macOS system path. The tested versions were Ghostty 1.4.0, Herdr TUI 0.9.5, CuaDriver 0.62.1 and zoxide 0.10.0. Shut the base down before cloning.
5. For desktop takes, the host needs signed Herdr.app and Herdr Core bundles. The tested versions were 0.1.20 and 0.1.23. The workflow copies them from `~/Applications/Herdr.app` and `~/.local/share/herdr-core/active/Herdr Core.app`. Override those paths with `HERDR_DEMO_APP` and `HERDR_DEMO_CORE`. Both demos use the guest's FiraCode Nerd Font.

## Fixtures and capture

`seed.sh` creates local Git repositories with a synthetic author and fixed commit dates. `scene.sh` adds a linked worktree and verifies the names, paths, and sources of every picker entry, including each directory listed in `zoxide-projects.txt`. The app scene creates real local spaces and compares the app catalog with that same verified list. `check-routes.sh` supplies the TUI's synthetic terminal output. For the desktop take, each project gets a `Makefile` whose targets run `app-output.sh`: a finished test run in `atlas-web`, a streaming request log in `atlas-api`, and a token build in `design-system`. `app-sesh.toml` gives `design-system` its two-pane `dev` tab. The app scene then visits three spaces with `herdr-sesh connect` and returns once through the `sesh-last` mod, so the picker opens with a previous workspace and the mod is already loaded. No personal Sesh catalog, workspace history, app profile, or repository content is needed.

The driver fixes the window at 1420×840 on a 2200×1200 desktop, leaving the notification area outside the crop. The recorder samples the clone's loopback VNC framebuffer and crops to the window interior (1404×824). Keyboard input goes to the actual picker terminal. Both takes hide the CuaDriver session cursor before opening the picker. CuaDriver scrolls the TUI preview by dragging its scrollbar, then drags the divider to widen the preview. In the desktop take it drags the divider first, then scrolls the preview with the mouse wheel. herdr-core holds injected keys for about 2.5 seconds after pointer input, so the desktop take presses the Enter that follows those gestures through CuaDriver. The scripts verify each transition in the picker terminal and every selection through the host application's API. If the font, frame, or picker layout changes, recalibrate the window-local pointer coordinates in `actions.sh` and `app-actions.sh` against a fresh guest screenshot.

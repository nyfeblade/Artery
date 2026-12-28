# Artery Crimson Preview for Apple Silicon

This optional app pairs [Artery’s Blood UI](https://github.com/nyfeblade/Artery/commit/6dacf5867b02dd19ea6fc82fe33ee14560537ef2) with [Crimson](https://github.com/nyfeblade/crimson-browser/commit/181965611a67e3a5380c694bbf55530e0423856e) for networking, layout, scripting and drawing. It has its own bundle ID, `dev.artery.crimsonpreview`. It leaves the regular WebKit app and its profile alone.

**Use public test pages only.** Web content and the browser run in the same process. Avoid passwords, payments, personal data and sensitive sites. The app has a macOS sandbox with outgoing network access. Preview builds are ad hoc signed and unnotarized. No vault, extensions, downloads, default browser registration or WebKit fallback are included. Tabs, pins and navigation history last for the session. Loading runs synchronously and can briefly freeze the interface. Site compatibility, text input, forms and JavaScript are incomplete. The live Artery website loaded its images and stylesheet during verification, with overlapping headline text and a missing button label.

## Try it

Double-click **Artery Crimson.app** on an Apple Silicon Mac running macOS 15 or later. Click **Crimson Preview** in the sidebar to edit a name and see Crimson update the page and tab title using JavaScript. Follow the example link for a live HTTPS page.

- Type an address in the center field or press **⌘L**. Search phrases in these fields go to DuckDuckGo Lite.
- Press **⌘K** for tabs, commands and addresses. A typed address opens with Return or in a new tab with ⌘Return.
- Use **⌘T**, **⌘W** and **Control-Tab** for tabs. Click the pin beside a tab for a sidebar tile.
- Use **⌘[**, **⌘]** and **⌘R** for navigation. Use **⌘Q** to quit.

## Build and check

Use Blood 0.0.25, Git, Python 3 and the macOS development tools. From a full Artery checkout run the following command.

```sh
bash experiments/crimson/build.sh
```

The build uses a fresh temporary directory, pinned Git exports and the Crimson dependency lock. It fetches the Crimson commit from GitHub. To use an existing clone, pass paths to both checkouts in order, Artery then Crimson. The final output line gives the app path. A ZIP and SHA256SUMS are beside it.

The build checks the Blood package, builds for release, signs the app, verifies its signature and checks the linked frameworks. It runs the packaged executable with `--verify` offscreen, using synthetic UI input and a real request to example.com. These checks require network access. They do not exercise a visible window, the macOS menu or physical input. Run the staging executable with `--verify --capture` in a scratch directory for screenshots and a second live test on the Artery site.

## Source map

- `preview.blood.in` handles window events, per-tab page ownership, navigation and image updates.
- `adapter.blood.in` connects the page surface to Blood UI and narrows the command list to preview actions.
- `renderer.blood.in` reuses Crimson's document loader, page policy, resource cache and script dispatcher.
- `shell.patch` connects those files in a temporary export. `live-input.patch` paints current input values after edits.
- `stage.py` embeds the existing Artery wordmark and Ribbon wallpaper. The Blood templates stay outside the regular app build.
- `checks.blood.in` drives the same view and event handlers as the app.

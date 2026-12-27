# Files in the Artery desktop alpha

For the standalone Blood build, see [Downloads and uploads](blood-host.md#downloads-and-uploads). This guide and its test results describe the earlier Swift adapter introduced in 0.10.

## Save a file

Open **Library → Downloads** or press **⌥⌘L**. The arrow beside the address appears only while a file is transferring. The panel keeps the selected file in view as progress changes. Use the arrow keys or Tab to select another file. Return shows a saved item in Finder. Delete cancels an active transfer or removes a finished item from this window’s list. **Clear finished** leaves active transfers and saved files alone.

Artery asks where to save each file. Pick a fresh filename. A private window has a separate list and uses the same file system as other windows. Closing a tab leaves the transfer running. A normal close of the window or quit of the application asks before stopping active transfers.

### What happens on disk

1. WebKit suggests a filename. Artery strips path components, control characters and direction overrides and shows the source host in a Mac save sheet. The app rejects a destination that already exists.
2. The adapter asks Foundation for a temporary directory on the target volume. WebKit writes into that directory. [Apple’s destination callback](https://developer.apple.com/documentation/webkit/wkdownloaddelegate/download%28_%3Adecidedestinationusing%3Asuggestedfilename%3Acompletionhandler%3A%29) and [temporary directory API](https://developer.apple.com/documentation/foundation/filemanager/searchpathdirectory/itemreplacementdirectory) describe the two steps.
3. Only a successful WebKit completion can move the file into place. An exclusive rename fails if another writer has already created the selected path. Cleanup targets the staged payload and its empty directory. Neither cancel nor clear deletes a file at the selected path.
4. An interrupted file can be requested again from its original page. Artery discards resume data. It never silently repeats a form submission or opens a saved item. Paths are kept in memory only for this window’s list. The Mac file system and other applications can keep their own records.

## Share files with a website

A web file input opens the Mac picker with the requesting frame’s web origin. A directory request describes sharing its contents. Artery follows [WebKit’s file input parameters](https://developer.apple.com/documentation/webkit/wkopenpanelparameters) for single, multiple and folder choices.

The adapter checks the selected page, main document revision, address and window before returning the choices. Switching away and back invalidates a pending selection. Subframe delivery also depends on WebKit’s frame lifecycle. The page controls what happens to files once shared, including sending them to a server.

## Reproduce the checks

Run `scripts/build.sh --release --test`, then `ARTERY_TRANSFERS=1 python3 tests/web.py`. The harness copies the test bundle under an isolated identity, signs it with the app’s sandbox entitlements and uses a nonpersistent website store. The page, server, files and destination folder are local fixtures. The harness substitutes the native picker result, Finder operation and confirmation response. Those substitutions are absent from the shipping build.

| Check | Result on the development Mac |
| --- | --- |
| Single and multiple file inputs | WebKit delivered the selected bytes. A POST to the loopback server carried the second file. |
| Invalid choices | A cancelled folder, a cancelled file, a second file in a single-selection field and a choice after switching tabs returned no files. |
| Download integrity | A saved attachment matched the expected bytes and had a nonempty macOS quarantine attribute. |
| Name conflicts | An existing file and a competing file created during transfer retained their contents. |
| Interruption | The server closed one response early. Keyboard and pointer cancelled two concurrent responses, one with no advertised size. None left a file at its final destination. All five temporary directories from the test were removed. |
| Window lifetime | A live transfer progressed after its tab closed. Closing the window and quitting reached the confirmation path. A fresh private window had an empty list. |

The test process logs an empty-path `sandbox_extension_issue_file` warning for each download, including when the user declines the save. Uploads finished before those diagnostics began. The warning’s exact cause is unresolved. The sandboxed test verified the results in its own temporary folder.

## Still to verify

- Exercise the native sheets, replacement prompts and Finder with an ordinary user-selected destination outside the container. Test cloud and external volumes that may refuse the temporary directory or exclusive rename.
- Check folder sharing with nested files, cross-origin frame replacement, keyboard navigation in the system dialogs and VoiceOver.
- Test full disks, abrupt power loss and a force-quit during a transfer. These can leave temporary data behind. The alpha has no restartable download queue.

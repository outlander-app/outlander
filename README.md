# Commands

- [x] #alias
- [x] #goto
- [ ] #highlight
- [x] #log
- [x] #mapper
- [x] #parse
- [ ] #preset
- [x] #script
- [x] #send
- [x] #gag
- [x] #window (partially complete)
- [x] /tracker (first plugin?)
- [x] #beep
- [x] #bug
- [x] #class
- [x] #echo
- [x] #flash
- [x] #play
- [x] #var

# Features

- [x] Login sheet
- [x] Profile selector sheet
- [x] Dynamic global variables (time / date)
- [x] Global variable + alias replacement from command prompt
- [x] Macros
- [x] Map Window
- [ ] Preferences Window
- [x] Window context menus + commands (display name, clear, toggle border, toggle timestamp, close)
- [x] Window timestamps
- [x] Direction pinwheel
- [x] Hands, RT, status (bleeding, poisoned, etc.) display
- [x] Script Bar
- [x] Script Engine
- [x] Drag / re-arrange windows (or some other way to configure window settings)

# Connecting through Lich

Outlander can skip the Simutronics login server and connect straight to a host and port. This lets it work with [Lich](https://github.com/elanthia-online/lich-5) in two modes:

- **Proxy mode:** Lich logs in and launches Outlander, which connects with a login key and is Lich's frontend.
- **Detachable mode:** Lich runs headless (no frontend) with a detachable client port. Outlander attaches without a key, and can detach and attach again while Lich keeps running.

## Proxy mode: Lich launches Outlander

Lich logs in, then starts Outlander with the port and login key. In Lich's login window, set the custom launch command to:

```
/Applications/Outlander.app/Contents/MacOS/Outlander --host localhost --port %port% --key %key%
```

Add `--profile <name>` to load a specific Outlander profile and its layout.

## Detachable mode: attach to a headless Lich session

Start Lich headless (`--without-frontend`) with a detachable client port, for example:

```
ruby lich.rbw --login Mychar --without-frontend --frontend=stormfront --detachable-client=8000
```

`--frontend=stormfront` tells Lich to format its own output for a StormFront-style client like Outlander (for example, monospaced script output).

Then attach from Outlander, with no key, either at launch:

```
/Applications/Outlander.app/Contents/MacOS/Outlander --host localhost --port 8000
```

or from the command line of an open window:

```
#connect localhost 8000
```

Without a key, Outlander sends no login handshake, since the headless session is already logged in. Quitting Outlander detaches it; Lich and its scripts keep running, and you can attach again later.

`#connect <host> <port> <key>` sends the login key and handshake, like a proxy-mode launch with `--key` does.

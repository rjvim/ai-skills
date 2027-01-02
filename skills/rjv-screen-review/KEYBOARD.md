# Phone with the keyboard open

Read this when the screen has an input. The keyboard takes about half of a phone. A picture of the page with a grey block drawn over it proved nothing on 2 Jan 2027: Android Chrome shrinks the page itself, so the layout changes, not only the view.

Use a real emulator or simulator, never a resized desktop window.

1. Android: start an emulator, open the page in Chrome on it, tap the first field so the keyboard opens.
2. Photograph the screen with the emulator's own screenshot. Open the picture at full size.
3. Look for: the focused field fully visible above the keyboard, the main button visible or reachable by a scroll, nothing fixed sitting on a field, the page not zooming into the field.
4. To measure too, reach the emulator's Chrome over CDP and leave the size alone:

```sh
adb forward tcp:9222 localabstract:chrome_devtools_remote
agent-browser --session kb connect 9222
node <this skill>/scripts/screen-measure.mjs --session kb --no-resize --label "sign-in keyboard open" --out m/kb.json
```

`--no-resize` measures the page at the size the browser reports with the keyboard open. If Chrome shrank the page, every check reads the shrunk page.

5. iOS: the simulator works the same way for the picture. The page does not resize there, only the visual viewport does, so the measurement is less reliable: trust the picture.

## Pictures someone else took

Use another agent's keyboard pictures only when the report records, for each: who took it, the device and Android or iOS version, the browser, the build or commit the page ran, and the time. A picture taken before the commit under review says nothing about it. If one of these is missing, write "seen in a borrowed picture, not verified" in the cell and list it under "Borrowed pictures" in the report. Never write `ok` for a cell you only saw in a borrowed picture.

Not run on an emulator when this file was written: the commands in step 4 follow the documented Chrome remote debugging and the `agent-browser connect` help text. If one fails, say so in the report and review by picture alone.

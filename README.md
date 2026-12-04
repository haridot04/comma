# comma

comma fixes your writing in any Mac app. Select some text, press a shortcut, and the corrected version appears next to your pointer.

## Fix grammar

Select a sentence and press **⌃G**. comma crosses out the mistakes and shows the corrections in blue. Press **⌃G** again, or click the popup, to put the fix into your text. Press Esc to leave it as it was.

![comma correcting a sentence in an email](designs/popup.jpg)

## Rewrite a sentence

Press **⌃⇧G** instead to make the text clearer, with the same meaning and tone.

comma only checks the text you select, and it skips password fields. If something goes wrong, it tells you and leaves your text alone.

![The popups comma shows for fixes, rewrites and problems](designs/popup-states.jpg)

## Make it write like you

In Settings, describe how you like to write, and comma follows it in every fix and rewrite. You can also change the shortcuts, choose the AI models and have comma open when your Mac starts.

<img src="designs/settings.jpg" alt="The settings window" width="520">

## Install

You need macOS 14 or later, the Xcode command line tools (`xcode-select --install`) and a free API key from [console.groq.com](https://console.groq.com).

```sh
git clone https://github.com/haridot04/comma.git
cd comma
./build.sh
open comma.app
```

The text you select is sent to Groq to be checked. comma keeps no history, and your key is saved only on your Mac.

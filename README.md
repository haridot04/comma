# comma

Fix grammar in any Mac app with one shortcut. Free, and it lives in your menu bar.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="designs/popup-dark.jpg">
  <img src="designs/popup.jpg" alt="comma correcting a sentence in an email">
</picture>

## How to use it

1. Select some text in any app.
2. Press **⌃G** to fix the grammar, or **⌃⇧G** to rewrite it.
3. Press the same keys again, or click the popup, to apply the change. Press Esc to dismiss it.

In Settings, you can change the shortcuts and describe how you like to write.

## Install

You need macOS 14 or later, the Xcode command line tools (`xcode-select --install`) and a free API key from [console.groq.com](https://console.groq.com).

```sh
git clone https://github.com/haridot04/comma.git
cd comma
./build.sh
open comma.app
```

comma asks for your key and for Accessibility access the first time it opens.

The text you select is sent to Groq to be checked. comma keeps no history, and your key is saved only on your Mac.

## Designs

| Logo | Settings |
| --- | --- |
| ![The comma logo, a butterfly made of letters](designs/logo.jpg) | ![The settings window](designs/settings.jpg) |

The rest are in the [designs](designs) folder.

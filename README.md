# KeyFlow 2.0

KeyFlow is an iPad piano practice app for learning songs from video.
It combines a focused video player with a responsive on-screen piano keyboard, so learners can watch a lesson and practice along in the same workspace.

## Features

- Import individual video files or an entire folder of practice videos.
- Repeat a lesson with single-track looping.
- Change playback speed while the video is playing.
- Adjust video volume in 5% increments.
- Restart the current lesson from the beginning with one tap.
- Practice on a 25-key black-and-white piano keyboard.
- Multi-touch and slide-across-key interaction for connected playing.
- Adjustable keyboard sensitivity and piano volume.
- iPad-first landscape layout with compact controls and Liquid Glass styling.
- Built-in support for bundled lesson videos when local media is added to the project.

## Technology

- SwiftUI
- AVKit / AVFoundation
- AudioKit
- [PianoKeyboard](https://github.com/garynewby/PianoKeyboard)
- SF2 piano soundfonts through AudioKit's `MIDISampler`

## Getting Started

1. Open `KeyFlow/KeyFlow.xcodeproj` in Xcode.
2. Select an iPad simulator or a connected iPad.
3. Set your Apple development team under **Signing & Capabilities**.
4. Build and run.

The repository intentionally excludes personal lesson videos, portrait images, app icons, and local soundfont files. Add your own legally licensed media and soundfont files locally when needed.

## Adding Lesson Videos

For bundled lessons, add video files to:

```text
KeyFlow/初始音乐素材/
```

Supported formats include `.mp4`, `.mov`, and `.m4v`. The app also supports importing files or folders from the iPad Files app at runtime.

## Privacy

KeyFlow is designed for local practice. Imported videos are copied into the app's local Documents directory and are not uploaded by the app.

## License

The application source code is released under the MIT License. Third-party packages and soundfont files retain their respective licenses.

## Version 2.0

KeyFlow 2.0 is an iPad-focused release with a cleaner practice layout, improved video controls, responsive piano interaction, and a more polished Liquid Glass interface.

See [CHANGELOG.md](CHANGELOG.md) for the release history.

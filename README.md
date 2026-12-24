# Jetsam for Roku

Native Roku SceneGraph/BrightScript client for a self-hosted Jetsam instance.

## Features

- Home catalogue, Movies, TV, Anime, and search
- Item details and source selection
- Native Roku HLS playback
- Account sign-in, including a two-factor challenge (session lasts for the app session)
- Kids Mode preference
- Stream heartbeat and cleanup
- Default API endpoint: https://jetsam.of.to

The app only talks to the configured Jetsam API. Only index, access, or distribute media you own or are authorized to use. Follow applicable law and the terms of the services you configure.

## Build a sideload ZIP

The release workflow creates a developer-mode sideload archive. It is not a Roku-signed/encrypted PKG.

To install:
1. Enable Developer Mode on the Roku device.
2. Open the device's Development Application Installer from a browser on the same network.
3. Upload the ZIP from the GitHub release.

Roku allows one sideloaded development app at a time; installing another replaces the previous sideloaded app.

## Development

The project uses the stable BrightScript + SceneGraph SDK for broad device compatibility. The RSG 2.0 TypeScript beta is intentionally not used for this first release because Roku documents that beta-built apps cannot yet be published to the Streaming Store.

Set the API endpoint in components/MainScene.brs (m.apiBase) when building for another Jetsam instance.

## References

- https://developer.roku.com/dev/docs/developer-setup
- https://developer.roku.com/dev/docs/playing-videos
- https://developer.roku.com/dev/docs/content-metadata
- https://developer.roku.com/dev/docs/packaging-channels

## License

GPL-3.0-or-later. See LICENSE.

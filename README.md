# Clam

Clam is a player for audiobooks and personal music that live in the user's own storage.

**Free forever. No tracking forever. No ads forever. Open source.**

There is no release yet, and the plan and its state are [the milestones of the repository](https://github.com/kyukhin/clam/milestones).

## What Clam is

Many audiobooks and personal music are not on streaming services. They lie in
storage that was never meant for listening: Telegram channels, cloud drives,
home servers. Telegram is a messenger, not a player: it periodically forgets
the listening position, has no sleep timer and no bookmarks, and listening
without a network is unreliable. Regular players cannot take files from such
storage. Clam is built to play audiobooks and personal music straight from your
own storage and to keep your place.

The first source is Telegram, where one channel is one book. S3, Google Drive,
WebDAV and NFS follow. Clam is an iPhone app for iOS 26.0 or later. The first
releases play audiobooks; music comes with release 1.0. The reasons and the
whole scope are in [the product requirements](docs/product/PRD.md).

The name: Latin *clam* means "secretly", and English *clam* is the shellfish.
The books and the music do not live in a home of their own but in storage that
was never designed for them.

Clam is an independent project and is not affiliated with Telegram.

## The promises

- **Free forever.** No price, no purchases, no subscriptions, no paid features.
- **No tracking forever.** No analytics, no identifiers, no third-party code
  that sends data anywhere. The app talks only to the storage you connected
  and, once sync exists, to your own iCloud. Crash reports come only through
  Apple's own opt-in sharing.
- **No ads forever.** No ad code, no sponsored content, no promotion of other
  products inside the app.
- **Open source.** The whole app lives in this public repository under the MIT
  license, and anyone can build it with their own keys.

Clam has no server, account or cloud run by us. Clam ships no books, no
catalog, no search for channels and no suggested links; you bring the link.

## Contributing

Development is spec-first: no product code without an approved spec and a
ticket. Start with [the rules for specs](docs/specs/README.md) and
[the architecture overview](docs/architecture/OVERVIEW.md).

The plan is the milestones and the issues of this repository. A bug or an idea
is an issue, and issues are welcome. A pull request that changes the app
follows an issue that kyukhin agreed to; without one it may be closed.

Everything in the repository and on GitHub is in English: code, comments,
documents, commit messages, pull requests and issues. The one exception is the
Russian and Greek translations of the app, which live only in its localization
resources and its store listing texts.

Before a pull request run `make check`. `make format` formats the Swift
sources. A pull request gets the checks on GitHub and an automated review;
kyukhin merges it. No response time is promised.

## Security

Report a vulnerability privately, not in an issue: [SECURITY.md](SECURITY.md) says how.

## License

The code of Clam is under the [MIT License](LICENSE). The repository holds no
third-party code and no third-party asset.

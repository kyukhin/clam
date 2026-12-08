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

## Building Clam

Clam builds from a clean clone on a Mac. The Mac needs macOS 26.6 or later, with
Xcode 27 started once, and an iOS simulator runtime of iOS 26.0 or later. It
needs nothing else: no package manager, no Git LFS, no account, no key. The
build downloads nothing. Three commands build the app:

```
git clone https://github.com/kyukhin/clam.git
cd clam
make build
```

Clam promises nothing for an Xcode other than 27. If the Mac has no simulator
runtime of iOS 26.0 or later, `make build` says that it finds no simulator and
stops. To download a runtime, run `xcodebuild -downloadPlatform iOS`.

To see the app, open `Clam.xcodeproj` in Xcode, choose an iPhone simulator and
run. The [overview](docs/architecture/OVERVIEW.md#commands) lists the other
commands. To check a change, run this command:

```
make check
```

## Your own keys

The repository holds no key, no certificate, no profile and no session, and no
build takes one from it. The builds of the project carry its keys. A build from
source uses your own keys.

One local file holds your own values: `Config/Local.xcconfig`. Make it as a copy
of `Config/Local.xcconfig.example`:

```
cp Config/Local.xcconfig.example Config/Local.xcconfig
```

git ignores the copy, and `make check` fails when git tracks it. The comments in
the example file explain every key. An unfilled copy does not stop the build.

A build in the simulator never needs the file. You need it only to ship a build
to your own TestFlight under your own Apple Developer account. Then set your own
bundle id in the file, because `com.kyukhin.clam` is the bundle id of the
project. `make testflight` prints what a delivery would ship and whether the Mac
is ready for one. It builds and uploads nothing.

The steps on the Apple side are in [What kyukhin does by hand, once](docs/specs/E-01-project-skeleton.md#what-kyukhin-does-by-hand-once) (K2 to K5 and K7).
The delivery is in [Getting a build into TestFlight](docs/specs/E-01-project-skeleton.md#getting-a-build-into-testflight). Both describe the account of the project.

The project sets up no signing for a Debug build. From Xcode, Clam runs in a
simulator. Clam does not talk to Telegram yet and needs no key of Telegram. A
build with the Telegram source will need your own `api_id` and `api_hash` from
my.telegram.org, and this section will then say where they go.

A build with another bundle id carries no CarPlay entitlement and needs no grant from Apple. Clam does not appear in a car with that build.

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

## Releasing

A release is a version in the App Store, numbered by
[Semantic Versioning](https://semver.org/) and planned as the milestone of its
version, such as `v0.1.0`. `MARKETING_VERSION` in `Config/Base.xcconfig` is the
version in work. Each step waits for kyukhin's word; steps 1 and 3 are pull
requests:

1. `Unreleased` in `CHANGELOG.md` becomes the dated section of the version,
   checked against every closed issue of the milestone. From the second
   release on, the What's New of the store texts is written from it.
2. The merged commit of step 1 gets the annotated tag `vX.Y.Z`, which never
   moves.
3. `master` moves to the version of the next milestone.
4. The build for App Review is made from the tag.
5. When Apple releases the version, the GitHub Release `vX.Y.Z` gets the
   section as its text.

A fix for a released version goes to `master` first. A patch release, such as
`v0.1.1`, has a milestone of its own and a branch `release/0.1`, cut from the
tag when the first fix needs it; each fix reaches it in a backport pull request.

## Security

Report a vulnerability privately, not in an issue: [SECURITY.md](SECURITY.md) says how.

## License

The code of Clam is under the [MIT License](LICENSE). The repository holds no
third-party code and no third-party asset.

# Security policy

## How to report

Report a vulnerability privately. Open the tab "Security and quality" of the
repository, [github.com/kyukhin/clam/security](https://github.com/kyukhin/clam/security),
and choose "Report a vulnerability". Do not report it in an issue or in a pull
request: both are public.

## What counts

Anything in the app, or in what builds and ships it, that:

- exposes what the app holds on the phone: the session of a source, the
  library, the positions, the bookmarks, the downloaded files;
- makes the app talk to anything but the storage the user connected;
- lets a secret get into the repository or into a build.

A secret found in the repository or in its history is reported the same way.

## Versions

A fix goes to `master` and to the newest release. An older build gets no fix.

## What to expect

kyukhin reads every report. No response time is promised. GitHub offers you
credit in the advisory, and you are named only if you accept it.

## What is no vulnerability

A bug or a question is an issue, not a report.

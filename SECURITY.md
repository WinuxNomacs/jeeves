# Security

## Reporting a vulnerability

Report it privately through GitHub: on this repository's **Security** tab, choose **Report a
vulnerability**. Please do not open a public issue for a security problem. The maintainer works on Jeeves
in their own time and will answer as soon as they can.

Include the version (`/jeeves:version`), your operating system, and the steps that show the problem. Never
include a passphrase, a key, or the contents of your data repo.

## Supported versions

Only the latest release. Fixes ship as a new release; the plugin's marketplace entry points at the latest
release once its tag is published.

## In scope

- Anything that sends your data somewhere the README's "What Jeeves runs, sends and changes" does not
  describe, or leaks a secret or plain text from an encrypted data repo.
- A way for text Jeeves reads (a web page, a project file, a memory, a file pushed to the data repo) to
  become a rule, or to install a skill, agent, command or output style, without what the README's
  "Security model" promises (asking, holding, flagging).
- A way to get files past `jeeves-verify`, or to make the plugin run code it does not ship.
- Jeeves changing permission settings or hooks beyond what the README describes.

The limits the README's "Security model" states plainly are known; a new way around them is in scope.

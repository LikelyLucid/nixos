---
name: browse
description: Use Browse MCP or CLI for web navigation, forms, user handoff, and browser screenshots in a paired Chromium profile.
---

# Browse

Prefer Browse MCP when configured. Call `status`, choose the requested connected
browser profile, and open a task tab with `navigate` or `tabs`. Pass the tab ID to
each call. Take a fresh `snapshot` after navigation or UI changes before acting on
element refs. If MCP exposes only `execute`, `status`, and `tabs`, use
`snapshot()` and the page helpers inside `execute`. Close the tabs you opened
when finished.

For shell use, run `browse status` and `browse tools`, then check
`browse <tool> --help` for flags. The CLI connects to its local relay. If the
configured MCP connects to a shared relay over SSH, use its `status` to check
that relay and its profiles.

Use `handoff` on the current tab for sign-in or any action the user takes over.
Resume from a fresh snapshot after the user clicks Continue. For native GUI
and Electron windows without a Browse tab, use the available native GUI tool.

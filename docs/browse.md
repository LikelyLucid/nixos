# Use Browse

Use Browse MCP for navigation, form interaction, screenshots, and handoff in a
paired Chromium profile. For shell scripts or clients without MCP, use the
`browse` CLI on the relay host or on a host with a connected local profile.

## Open and close a task tab

Call Browse MCP `status` to list connected profiles and get the browser ID.
Pass the ID as `browser` to `navigate` or `tabs` with `action: "new"`. Keep the
returned tab ID and pass it to each subsequent call. Take a fresh snapshot
before using element refs after navigation or a page change. If MCP lists only
`execute`, `status`, and `tabs`, run other operations inside `execute`. For
example, call `snapshot()` or return `await page.screenshot()`.

The CLI follows the same workflow. Substitute the browser ID from
`browse status`.

```sh
browse status
browse tabs --action=new --browser=PROFILE_ID --id=docs-demo --url=https://example.com
browse snapshot --tab docs-demo
browse screenshot --tab docs-demo --output example.png
browse tabs close --tab docs-demo
```

Close task tabs when finished. If the user lends you a tab, closing it through
Browse returns it to the user.

## Ask the user to take over

Call `handoff` on the task tab for sign-in or another action the user needs to
perform. In the browser running that profile, complete the action and click
**Continue**. Take a fresh snapshot after control returns.

## Check the connection

The shared relay runs on lucidsserver. Its clients run
`~/.local/bin/browse mcp` locally. Configured remote clients reach that endpoint
via restricted SSH over Tailscale. A local `browse status` checks the relay on
the CLI host. To check the shared relay through a remote client, use its Browse
MCP `status` tool.

If the requested profile is paired but disconnected, open that profile and make
sure the Browse extension is enabled. For a fresh installation, run the Browse
installer and pair a profile before starting browser work. Use `browse tools`
and `browse <tool> --help` for the installed CLI's commands.

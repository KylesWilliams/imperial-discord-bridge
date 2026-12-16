# Imperial Discord Bridge

[![CI](https://github.com/KylesWilliams/imperial-discord-bridge/actions/workflows/tests.yml/badge.svg)](https://github.com/KylesWilliams/imperial-discord-bridge/actions)

**v0.1.0 development preview · MIT · GLua**

A standalone, server-only outbound Discord webhook queue for explicitly published, non-sensitive messages. No bot token, client network endpoint, automatic player logging or Discord-to-game commands.

## Installation (staging first)

Copy the addon into garrysmod/addons/imperial-discord-bridge. Create a dedicated Discord test-channel webhook. On the server only, place its URL in garrysmod/data/imperial_discord_bridge/webhook.txt. Treat this URL as a secret: never commit it, share it in logs or send it to clients. Use a private test channel and rotate the webhook if exposed.

From server console, set imperial_discord_bridge_enabled 1. It defaults to 0. Use imperial_discord_bridge_reload after a configuration change, and imperial_discord_bridge_status for counts. Reload discards the current in-memory queue; in-flight HTTP requests cannot be recalled.

From trusted server-side Lua:

```lua
local ok, err = ImperialDiscordBridge.Publish("Staging service ready")
if not ok then print(err) end
```

Publish means enqueued, not delivered. Messages are bounded to 1500 bytes and the queue to 50 entries. One request is attempted at a time, with a two-second gap and at most three attempts after HTTP 429 responses (60-second delay). Timeouts, other failures and exhausted retries drop the message. Counters contain no message body or URL. Mentions are disabled in the outgoing payload. Avoid player IDs, chats, IP addresses, credentials and confidential server information. Do not expose Publish directly to untrusted clients.

## Validation and limits

Run lua5.1 tests/test_core.lua from the repository root. Tests use a mocked transport, not Discord or GMod. The real HTTP adapter and Discord delivery need staging validation. There is no durable delivery guarantee, inbound integration, bot role synchronization, account linking or remote administration. No automatic player events are transmitted. Independent project; not affiliated with Discord or Facepunch.

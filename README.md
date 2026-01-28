# Kyber Discord Bridge Plugin

This project has two parts:

- LuaPlugin: The Kyber server plugin that sends[^1] messages to JavaScriptBot.
  - Contains modified versions of the http_server library in [the examples][examples], which are under the MIT license.
- JavaScriptBot: A discord.js bot that forwards the messages from LuaPlugin to your Discord channel.

## Setup

WIP

[examples]: https://github.com/ArmchairDevelopers/PluginExamples
[^1]: Technically the lua plugin only *responds*, it can't make any http calls itself.

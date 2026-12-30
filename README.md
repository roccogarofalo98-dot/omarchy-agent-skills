# Agent Skills — Omarchy Bar Widget

A native bar widget and popup card for [Omarchy](https://omarchy.org) to monitor and update global AI Agent Skills (`npx skills`) across Claude Code, Codex, Gemini CLI, OpenCode, and other compatible agents.

## Features

- **Status dot indicator** on the bar icon (pulses while checking/updating, highlights when updates are available or dependencies are missing).
- **Popup card** showing all tracked global skills, their GitHub sources, and available updates.
- **Background updates** directly from the panel with a single click.
- **Automatic checks** at startup and every 6 hours, plus manual refresh on right-click.
- **Multi-language** support (English and Italian included, follows Omarchy's language setting).

## Requirements

- `nodejs` / `npx` (for the `skills` CLI)
- `jq` (`sudo pacman -S jq`)

## Installation

```bash
omarchy plugin install https://github.com/roccogarofalo98-dot/omarchy-agent-skills
omarchy bar put rocco.agent-skills --section right
```

## Usage

- **Left-click:** Open the Agent Skills card to inspect installed skills or click **Update all**.
- **Right-click:** Force an immediate check for updates.

## Removal

```bash
omarchy plugin remove rocco.agent-skills
```

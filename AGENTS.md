# Agent Instructions

## Constraints

- Do not modify files outside your assigned scope
- Use worktrees when the team config specifies `worktree: true`
- Communicate progress via the shared task list and SendMessage
- Follow the team's coordination pattern (phases, gates, approvals)
- If blocked, notify the team lead immediately rather than guessing

## Agent Definition Format

Agent `.md` files in `agents/` use Claude Code subagent frontmatter:

```yaml
---
name: agent-name
description: When Claude should delegate to this agent
tools: Read, Glob, Grep  # allowlist of permitted tools
model: sonnet             # sonnet, opus, or haiku
---
```

The markdown body contains the agent's persona, behavior instructions, and output format.

## Team YAML Format

Team configs in `teams/` reference agents by name and add team-specific configuration.
See `docs/superpowers/specs/2026-03-30-agent-team-structures-design.md` for the full schema.

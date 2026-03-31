# AI Teams

Configuration-driven factory for Claude Code agent teams.

## Project Structure

- `agents/` — Reusable agent definitions (Claude Code subagent `.md` files)
- `teams/` — Declarative team configuration templates (YAML)
- `factory/` — Tooling: validation, launching, HTML generation
- `docs/visual-overview.html` — Generated interactive overview (do not hand-edit team/agent sections)

## Build

Requires `yq` and `jq`. Install via `mise`.

```bash
# Validate all team configs
factory/validate.sh

# Regenerate HTML overview from YAML + agent data
factory/build-overview.sh

# Launch a team (outputs JSON for lead agent)
factory/launch.sh teams/greenfield.yaml
```

## Conventions

- Agent definitions use Claude Code subagent frontmatter format
- Team YAML configs follow the schema in the design spec
- HTML overview is generated — edit `factory/build-overview.sh` or the template section, not the data sections
- Use `bd` for issue tracking

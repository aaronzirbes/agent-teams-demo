# AI Teams

Configuration-driven factory for assembling Claude Code agent teams.

Define reusable agents, compose them into teams with declarative YAML, and launch coordinated multi-agent workflows — all without writing glue code.

**[Live Overview](https://ajz.github.io/ai-teams/)** — interactive visualization of all agents and team configurations.

## How It Works

```
agents/*.md          teams/*.yaml          factory/
(agent definitions)  (team configs)        (tooling)
      │                    │                    │
      └────────┬───────────┘                    │
               ▼                                │
        factory/launch.sh  ◄────────────────────┘
               │
               ▼
     Claude Code subagents
     (coordinated team)
```

**Agents** are reusable role definitions (researcher, architect, implementer, reviewer, etc.) written as Claude Code subagent `.md` files with frontmatter specifying tools, model, and behavior.

**Teams** are YAML configs that compose agents into coordinated workflows with phases, gates, and parallel execution.

**Factory** scripts validate configs, launch teams, and generate the interactive HTML overview.

## Quick Start

### Prerequisites

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) CLI
- `yq` and `jq` — install via `mise`

### Usage

```bash
# Validate all team configs
factory/validate.sh

# Launch a team
factory/launch.sh teams/greenfield.yaml

# Regenerate the interactive overview
factory/build-overview.sh
```

## Agents

| Agent | Description |
|-------|-------------|
| `architect` | Designs system architecture and technical plans |
| `implementer` | Writes production code from specs |
| `reviewer` | Reviews code for correctness, security, and quality |
| `researcher` | Deep research and analysis |
| `web-researcher` | Web-based research and information gathering |
| `team-lead` | Coordinates work across agents, manages tasks |
| `product-owner` | Defines requirements, prioritizes work |
| `tech-writer` | Writes documentation and technical content |
| `security-engineer` | Security analysis and threat modeling |
| `observability` | Monitoring, logging, and incident analysis |
| `pragmatist` | Practical trade-off analysis and grounded decisions |
| `usability-expert` | UX review and accessibility analysis |
| `moon-shot` | Creative ideation and ambitious solutions |

## Teams

| Team | Pattern | Description |
|------|---------|-------------|
| `greenfield` | orchestrator-worker | Full-stack greenfield application development |
| `planning` | orchestrator-worker | Architecture and project planning |
| `incident-triage` | orchestrator-worker | Investigate and resolve production incidents |
| `legacy-research` | orchestrator-worker | Analyze and document legacy codebases |
| `industry-research` | orchestrator-worker | Research industry topics and trends |
| `risk-mitigation` | orchestrator-worker | Identify and mitigate project risks |

## Team YAML Schema

```yaml
name: greenfield
description: "Full-stack greenfield application development"
pattern: orchestrator-worker

sizing:
  default: 4
  max: 6

agents:
  - role: architect
    agent: architect
    model: opus
    mode: plan
    worktree: false

coordination:
  plan_approval: true
  file_ownership: true
  phases:
    - name: design
      agents: [architect]
      gate: plan_approval
    - name: implement
      agents: [backend-dev, frontend-dev]
      parallel: true
    - name: review
      agents: [reviewer]
```

## Project Structure

```
agents/     Reusable agent definitions (Claude Code subagent .md files)
teams/      Declarative team configuration templates (YAML)
factory/    Tooling: validation, launching, HTML generation
docs/       Generated interactive overview (GitHub Pages)
```

## License

MIT

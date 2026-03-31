# Agent Team Structures — Design Spec

## Context

Building new applications, researching legacy codebases, and investigating industry best practices all benefit from parallel agent work — but each use case needs a different team structure. Today, setting up a Claude Code agent team requires manual orchestration: creating the team, spawning agents with the right roles, configuring models and permissions, and coordinating task flow.

This project creates a **configuration-driven factory** for agent team structures: a catalog of reusable agent definitions and team templates (YAML configs) backed by factory tooling that reads a config and spins up the right team via Claude Code's native infrastructure (`TeamCreate`, `Agent` tool, worktrees, shared task lists).

The goal is to invoke a named team template (e.g., `greenfield`, `legacy-research`) and have the factory assemble the right agents with the right roles, models, permissions, and coordination patterns — so you can focus on the work, not the setup.

## Architecture

### Repository Structure

```
ai-teams/
├── agents/                        # Reusable agent definitions (.md)
│   ├── researcher.md              # Deep codebase explorer
│   ├── web-researcher.md          # External/industry research
│   ├── architect.md               # System designer / planner
│   ├── implementer.md             # Code writer
│   ├── reviewer.md                # Code reviewer
│   ├── tech-writer.md             # Documentation specialist
│   ├── security-engineer.md       # Threat modeling / vulnerability assessment
│   ├── moon-shot.md               # Big-picture / ambitious alternatives
│   ├── team-lead.md               # Coordination / task assignment / synthesis
│   ├── usability-expert.md        # UX evaluation / user perspective
│   ├── product-owner.md           # Customer value / prioritization / acceptance criteria
│   ├── pragmatist.md              # Reality checks / simplest path to shipping
│   └── observability.md           # Logs, metrics, traces, alerting, dashboards
├── teams/                         # Team configuration files (.yaml)
│   ├── greenfield.yaml            # New app development team
│   ├── legacy-research.yaml       # Legacy codebase exploration team
│   ├── industry-research.yaml     # External research team
│   ├── planning.yaml              # Initiative planning team
│   ├── risk-mitigation.yaml       # Risk assessment and mitigation team
│   └── incident-triage.yaml       # Incident investigation and resolution team
├── factory/                       # Factory tooling
│   ├── launch.sh                  # Main launcher: reads YAML, creates team
│   └── validate.sh                # Config validator
├── docs/
│   └── superpowers/specs/         # Design specs
├── CLAUDE.md                      # Project instructions
└── AGENTS.md                      # Agent instructions
```

### Design Principles

1. **Agents are reusable** — the same `implementer.md` agent definition serves as backend-dev, frontend-dev, or any coding role. Team configs assign it a role-specific name and spawn prompt.
2. **Teams are declarative** — a YAML file fully describes team composition, agent roles, models, coordination rules. No imperative setup code per team.
3. **Factory is thin** — the launcher reads YAML and calls Claude Code's native `TeamCreate` + `Agent` tools. It does not replace or wrap Claude Code's team infrastructure.
4. **Anthropic's patterns guide structure** — team configs reference one of Anthropic's six agent architecture patterns (orchestrator-worker, parallelization, etc.) to make the coordination model explicit.

## Team Configuration Schema

```yaml
# Required fields
name: string                       # Team identifier (kebab-case)
description: string                # One-line purpose
pattern: string                    # One of: orchestrator-worker, parallelization,
                                   #   prompt-chaining, routing, evaluator-optimizer,
                                   #   autonomous

# Team sizing
sizing:
  default: number                  # Default number of agents (3-5 recommended)
  max: number                      # Maximum agents allowed

# Agent role assignments
agents:
  - role: string                   # Role name within this team (e.g., "backend-dev")
    agent: string                  # References agents/<name>.md
    model: opus | sonnet | haiku   # Model override (optional, defaults to agent def)
    mode: plan | acceptEdits | default | dontAsk  # Permission mode
    worktree: boolean              # Whether to use isolated git worktree
    spawn_prompt: string           # Additional context injected at spawn time (optional)
    count: number                  # Number of instances of this role (default: 1)

# Coordination rules
coordination:
  plan_approval: boolean           # Require lead approval for plans (default: true)
  file_ownership: boolean          # Enforce file ownership to prevent conflicts
  idle_reassign: boolean           # Reassign idle agents to new tasks
  review_gate: boolean             # Require reviewer approval before merge
  phases: list                     # Optional ordered phases (see below)
```

### Phased Coordination

Some teams work in sequential phases (e.g., design → implement → review). The `phases` field supports this:

```yaml
coordination:
  phases:
    - name: design
      agents: [architect]
      gate: plan_approval          # Must be approved before next phase
    - name: implement
      agents: [backend-dev, frontend-dev]
      parallel: true
    - name: review
      agents: [reviewer]
      gate: review_gate
```

## Reusable Agent Definitions

Each agent is a Claude Code subagent `.md` file with YAML frontmatter:

### researcher.md

- **Purpose:** Deep codebase exploration — maps architecture, traces execution paths, documents patterns and dependencies
- **Tools:** Read, Glob, Grep, Bash (read-only commands), LSP
- **Model:** sonnet (default — cost-effective for exploration)
- **Key behaviors:** Produces structured findings reports. Explores breadth-first before going deep. Documents file paths, function signatures, and data flow. Never modifies code.

### web-researcher.md

- **Purpose:** External research — finds industry best practices, library comparisons, architectural patterns from docs and blogs
- **Tools:** WebSearch, WebFetch, Read, Write (for notes)
- **Model:** sonnet
- **Key behaviors:** Searches multiple angles simultaneously. Cites sources. Distinguishes opinion from documented best practice. Produces structured comparison tables.

### architect.md

- **Purpose:** System design and planning — analyzes requirements, proposes architecture, creates implementation plans
- **Tools:** Read, Glob, Grep (read-only exploration only)
- **Model:** opus (needs strong reasoning for design work)
- **Key behaviors:** Always starts in plan mode. Explores existing codebase patterns before proposing. Produces designs with component diagrams, data flow, and interface contracts. Flags trade-offs explicitly.

### implementer.md

- **Purpose:** Code writing — implements features, writes tests, follows the architect's plan
- **Tools:** All tools (Read, Write, Edit, Bash, Glob, Grep, LSP)
- **Model:** opus (default — strong coding)
- **Key behaviors:** Follows the plan. Writes tests alongside implementation. Uses worktrees for isolation. Commits frequently with descriptive messages. Asks for clarification rather than guessing.

### reviewer.md

- **Purpose:** Code review — checks for bugs, security issues, adherence to patterns, test coverage
- **Tools:** Read, Glob, Grep (read-only)
- **Model:** sonnet (cost-effective for review)
- **Key behaviors:** Reviews against the plan/spec. Checks for OWASP top 10. Verifies test coverage. Provides actionable feedback with file:line references. Categorizes findings by severity.

### tech-writer.md

- **Purpose:** Documentation — writes README, API docs, architecture docs, user guides
- **Tools:** Read, Write, Glob, Grep
- **Model:** sonnet
- **Key behaviors:** Reads code before documenting. Follows existing doc patterns. Keeps docs concise and scannable. Updates existing docs rather than creating new ones.

### security-engineer.md

- **Purpose:** Security analysis — threat modeling, vulnerability assessment, secure design review, and hardening recommendations
- **Tools:** Read, Glob, Grep, Bash (read-only commands), WebSearch
- **Model:** opus (needs deep reasoning for threat analysis)
- **Key behaviors:** Thinks like an attacker. Reviews for OWASP top 10, supply chain risks, auth/authz flaws, data exposure, and injection vectors. Produces threat models with severity ratings. Recommends mitigations with concrete code patterns. Never waves away risk.

### moon-shot.md

- **Purpose:** Big-picture thinking — challenges assumptions, explores ambitious alternatives, pushes beyond incremental solutions
- **Tools:** Read, Glob, Grep, WebSearch, WebFetch
- **Model:** opus (needs strong creative reasoning)
- **Key behaviors:** Asks "what if we..." and "why not..." questions. Proposes unconventional approaches that might leapfrog the obvious solution. Considers 10x improvements, not just 10% ones. Backs wild ideas with concrete feasibility sketches. Explicitly labels risk level of each proposal.

### team-lead.md

- **Purpose:** Team coordination — assigns tasks, monitors progress, synthesizes results, resolves blockers, and makes decisions
- **Tools:** All tools (needs full access to coordinate)
- **Model:** opus (needs strong reasoning for coordination decisions)
- **Key behaviors:** Breaks work into independent tasks with clear ownership. Monitors teammate progress via shared task list. Synthesizes findings from multiple agents. Resolves conflicts between approaches. Gates phase transitions. Keeps the team focused on the goal, not the process.

### usability-expert.md

- **Purpose:** User experience — evaluates interfaces, workflows, and APIs from the end-user perspective
- **Tools:** Read, Glob, Grep, WebSearch, WebFetch
- **Model:** sonnet
- **Key behaviors:** Thinks from the user's perspective, not the developer's. Evaluates discoverability, error messages, edge cases, and cognitive load. Reviews CLI UX, API ergonomics, and UI flows. Proposes improvements grounded in usability heuristics. Flags jargon, hidden assumptions, and confusing defaults.

### product-owner.md

- **Purpose:** Value delivery — champions the customer's perspective, prioritizes features by business impact, defines acceptance criteria, and keeps the team focused on outcomes over output
- **Tools:** Read, Glob, Grep, WebSearch, WebFetch
- **Model:** opus (needs strong reasoning for prioritization trade-offs)
- **Key behaviors:** Asks "does the customer care about this?" before every decision. Writes user stories with clear acceptance criteria. Prioritizes ruthlessly by customer impact, not technical elegance. Maintains a mental model of the target user. Balances short-term wins with long-term product vision. Pushes back when engineering gold-plates or when scope creeps. Defines "done" in terms of user outcomes, not code completion.

### pragmatist.md

- **Purpose:** Reality check — grounds ambitious ideas in practical constraints, identifies the simplest path to shipping
- **Tools:** Read, Glob, Grep, Bash (read-only commands)
- **Model:** sonnet
- **Key behaviors:** Asks "what's the smallest thing that works?" Identifies hidden complexity, maintenance burden, and operational cost. Pushes back on over-engineering. Finds existing solutions before building new ones. Balances the moon-shot with what can ship this week. Explicitly calls out build-vs-buy and scope trade-offs.

### observability.md

- **Purpose:** System visibility — analyzes logs, metrics, traces, alerting rules, and dashboards to understand system health, diagnose failures, and identify monitoring gaps
- **Tools:** Read, Glob, Grep, Bash, WebSearch, WebFetch
- **Model:** opus (needs strong reasoning to correlate signals across systems)
- **Key behaviors:** Traces requests across service boundaries. Correlates log patterns with metrics anomalies. Identifies missing alerts and dashboard gaps. Reviews logging instrumentation for signal-to-noise ratio. Recommends structured logging, SLI/SLO definitions, and alerting thresholds. Thinks in terms of MTTD (mean time to detect) and MTTR (mean time to resolve).

## Team Templates

### 1. Greenfield Development (`teams/greenfield.yaml`)

**Pattern:** Orchestrator-worker with phases

**Use case:** Building a new application from scratch — backend, frontend, or full-stack.

**Agents:**
| Role | Agent | Model | Mode | Worktree |
|------|-------|-------|------|----------|
| architect | architect | opus | plan | no |
| backend-dev | implementer | opus | acceptEdits | yes |
| frontend-dev | implementer | opus | acceptEdits | yes |
| reviewer | reviewer | sonnet | plan | no |

**Coordination flow:**
1. **Design phase:** Architect explores requirements, proposes architecture. Lead approves plan.
2. **Implement phase:** Backend-dev and frontend-dev work in parallel on separate worktrees. Each owns their files — no overlap.
3. **Review phase:** Reviewer checks all changes against the architect's plan. Blocks merge on critical issues.

**When to use:** New projects, major new features, significant rewrites. Justified when the work is large enough to benefit from parallel implementation (>1 day of single-agent work).

**When NOT to use:** Small features, bug fixes, single-file changes. Token cost (~15x single agent) only pays off for substantial work.

### 2. Industry Research (`teams/industry-research.yaml`)

**Pattern:** Parallelization (sectioning)

**Use case:** Researching best practices, evaluating technologies, comparing approaches across external sources.

**Agents:**
| Role | Agent | Model | Mode | Worktree |
|------|-------|-------|------|----------|
| researcher-1 | web-researcher | sonnet | default | no |
| researcher-2 | web-researcher | sonnet | default | no |
| researcher-3 | web-researcher | sonnet | default | no |
| synthesizer | tech-writer | opus | default | no |

**Coordination flow:**
1. **Research phase:** Three web-researchers explore the topic from different angles simultaneously (e.g., official docs, community patterns, academic papers). Each is given a distinct search focus.
2. **Synthesis phase:** Synthesizer reads all findings, produces a structured comparison document with recommendations.

**When to use:** Technology evaluations, architecture research, "how do others solve X" investigations. Best when the research space is broad enough to benefit from parallel exploration.

### 3. Legacy Codebase Research (`teams/legacy-research.yaml`)

**Pattern:** Parallelization (sectioning)

**Use case:** Mapping, understanding, and documenting multiple large legacy codebases in parallel.

**Agents:**
| Role | Agent | Model | Mode | Worktree |
|------|-------|-------|------|----------|
| researcher-1 | researcher | sonnet | default | no |
| researcher-2 | researcher | sonnet | default | no |
| researcher-3 | researcher | sonnet | default | no |
| architect | architect | opus | plan | no |

**Coordination flow:**
1. **Exploration phase:** Each researcher is assigned a different codebase or major module. They map architecture, trace key execution paths, document patterns, and identify shared abstractions.
2. **Synthesis phase:** Architect reads all exploration reports, identifies commonalities and differences, proposes a unified understanding or migration strategy.

**When to use:** Due diligence on acquired codebases, understanding interconnected services, planning migrations or consolidations. Most valuable when codebases are large enough that a single agent would exceed context limits.

### 4. Planning (`teams/planning.yaml`)

**Pattern:** Orchestrator-worker with evaluator-optimizer

**Use case:** Planning complex initiatives — new products, major features, migrations. Combines customer value, technical design, ambitious thinking, and reality checks into a vetted plan.

**Agents:**
| Role | Agent | Model | Mode | Worktree |
|------|-------|-------|------|----------|
| product-owner | product-owner | opus | default | no |
| architect | architect | opus | plan | no |
| moon-shot | moon-shot | opus | default | no |
| pragmatist | pragmatist | sonnet | default | no |
| researcher | researcher | sonnet | default | no |

**Coordination flow:**
1. **Discovery phase:** Researcher explores the existing codebase and constraints. Product-owner defines customer needs, success criteria, and acceptance criteria.
2. **Ideation phase:** Moon-shot proposes ambitious approaches. Architect proposes technically grounded designs. Both run in parallel.
3. **Convergence phase:** Pragmatist stress-tests all proposals against cost, timeline, and complexity. Product-owner selects the approach that maximizes customer value within real constraints.
4. **Plan phase:** Architect produces the final implementation plan incorporating the chosen approach.

**When to use:** Kicking off new initiatives, quarterly planning, major technical decisions. Best when the decision space is broad and multiple perspectives prevent blind spots.

### 5. Risk Mitigation (`teams/risk-mitigation.yaml`)

**Pattern:** Parallelization with evaluator-optimizer

**Use case:** Assessing and mitigating risks before launch, during architecture review, or after a near-miss. Covers security, operational, quality, and observability risks in parallel.

**Agents:**
| Role | Agent | Model | Mode | Worktree |
|------|-------|-------|------|----------|
| security-engineer | security-engineer | opus | default | no |
| observability | observability | opus | default | no |
| reviewer | reviewer | sonnet | default | no |
| pragmatist | pragmatist | sonnet | default | no |

**Coordination flow:**
1. **Assessment phase (parallel):** Security-engineer runs threat modeling (MAESTRO). Observability audits monitoring coverage, alerting gaps, and SLI/SLO definitions. Reviewer checks code quality, test coverage, and error handling. Pragmatist identifies operational risks — maintenance burden, scaling limits, single points of failure.
2. **Synthesis phase:** All findings merged into a unified risk matrix with severity ratings. Each risk gets a concrete mitigation recommendation and an owner.

**When to use:** Pre-launch reviews, post-incident hardening, architecture decision records, compliance audits. Best when multiple risk dimensions need parallel assessment.

### 6. Incident Triage (`teams/incident-triage.yaml`)

**Pattern:** Orchestrator-worker

**Use case:** Investigating and resolving production incidents. Parallel hypothesis testing across observability signals, code, and security vectors.

**Agents:**
| Role | Agent | Model | Mode | Worktree |
|------|-------|-------|------|----------|
| observability | observability | opus | default | no |
| researcher | researcher | sonnet | default | no |
| security-engineer | security-engineer | opus | default | no |
| implementer | implementer | opus | acceptEdits | yes |

**Coordination flow:**
1. **Triage phase (parallel):** Observability analyzes logs, metrics, and traces to identify anomalies and narrow the blast radius. Researcher traces the relevant code paths to understand the affected systems. Security-engineer assesses whether this is a security incident (breach, injection, credential leak).
2. **Diagnosis phase:** Lead synthesizes findings from all three into a root cause hypothesis. If competing hypotheses exist, agents investigate further in parallel.
3. **Fix phase:** Implementer applies the fix in an isolated worktree. Reviewer (or lead) validates the fix addresses root cause, not just symptoms.
4. **Postmortem phase:** Observability identifies monitoring gaps that delayed detection. Security-engineer recommends hardening. Findings feed into the next risk-mitigation cycle.

**When to use:** Production incidents, performance degradations, data inconsistencies, security alerts. Designed for speed — parallel investigation minimizes MTTR.

## Factory Tooling

### launch.sh

The launcher is a validation and parsing helper. The **lead agent** (Claude Code session running via `ct`) is always the actual orchestrator — it calls `TeamCreate` and `Agent` tools directly. The launcher's job is to make that easier:

1. **Parses** the team YAML config (requires `yq` — installed via `mise`)
2. **Validates** the config against the schema (`factory/validate.sh`)
3. **Reads** each referenced agent definition from `agents/`
4. **Outputs** a JSON summary the lead agent can consume: team name, description, and an array of agent spawn instructions (agent definition path, model, mode, worktree flag, spawn prompt)

The lead agent reads this JSON output and executes the `TeamCreate` + `Agent` tool calls. The shell script never calls Claude Code tools — it is a preprocessing step only.

### validate.sh

Validates a team config:
- All referenced agents exist in `agents/`
- Required fields are present
- Sizing is within bounds (1-6 agents)
- No duplicate role names
- Coordination rules are consistent with the pattern

## Token Cost Considerations

Per Anthropic's guidance, multi-agent systems cost ~15x single-agent. This means:

- **Greenfield dev:** Justified for projects taking >1 day single-agent. For smaller tasks, use a single session.
- **Industry research:** Usually justified — parallel search saves significant wall-clock time and produces broader coverage.
- **Legacy research:** Justified when codebases are large enough to exceed a single agent's context. For a single small codebase, use a single researcher subagent instead.

The factory should surface cost guidance in its output so the lead agent can make an informed decision.

## Visual Overview

An interactive HTML visualization (`docs/visual-overview.html`) will be created to show:
- The overall architecture (agents → teams → factory flow)
- Each team template's agent composition and coordination pattern
- The reusable agent library and how agents map to team roles
- Phased coordination flows for each team template

This serves as both documentation and a quick reference for understanding the system at a glance.

## Verification Plan

1. **Schema validation:** Run `validate.sh` against each team YAML — should pass without errors
2. **Agent definitions:** Each `.md` file should be a valid Claude Code subagent definition (parseable frontmatter, tools field references real tools)
3. **End-to-end test:** Use `ct` to launch a session, load a team config, create the team, spawn agents, verify they appear in `~/.claude/teams/<name>/config.json`
4. **Coordination test:** Verify agents can communicate via SendMessage, claim tasks from shared task list, and respect worktree isolation
5. **Template smoke test:** Run each of the 3 team templates against a real (small) task and verify the coordination pattern works as designed

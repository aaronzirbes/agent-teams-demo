#!/usr/bin/env bash
set -euo pipefail

# Parses a team YAML config and outputs JSON for the lead agent.
# Usage: launch.sh <team.yaml>

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
AGENTS_DIR="$REPO_ROOT/agents"

if [[ $# -ne 1 ]]; then
  echo "Usage: launch.sh <team.yaml>" >&2
  exit 1
fi

TEAM_FILE="$1"

if [[ ! -f "$TEAM_FILE" ]]; then
  echo "Error: $TEAM_FILE not found" >&2
  exit 1
fi

# Validate first
"$SCRIPT_DIR/validate.sh" "$TEAM_FILE" >&2 || {
  echo "Validation failed — aborting launch" >&2
  exit 1
}

# Extract team metadata
team_name=$(yq -r '.name' "$TEAM_FILE")
team_desc=$(yq -r '.description' "$TEAM_FILE")
team_pattern=$(yq -r '.pattern' "$TEAM_FILE")

# Build agent spawn instructions
agent_count=$(yq -r '.agents | length' "$TEAM_FILE")
agents_json="["

for i in $(seq 0 $((agent_count - 1))); do
  role=$(yq -r ".agents[$i].role" "$TEAM_FILE")
  agent=$(yq -r ".agents[$i].agent" "$TEAM_FILE")
  model=$(yq -r ".agents[$i].model" "$TEAM_FILE")
  mode=$(yq -r ".agents[$i].mode" "$TEAM_FILE")
  worktree=$(yq -r ".agents[$i].worktree" "$TEAM_FILE")

  # Read agent definition
  agent_file="$AGENTS_DIR/$agent.md"
  agent_def=""
  if [[ -f "$agent_file" ]]; then
    agent_def=$(cat "$agent_file")
  fi

  # Extract spawn_prompt if present
  spawn_prompt=$(yq -r ".agents[$i].spawn_prompt // \"\"" "$TEAM_FILE")

  if [[ $i -gt 0 ]]; then
    agents_json+=","
  fi

  agents_json+=$(jq -n \
    --arg role "$role" \
    --arg agent "$agent" \
    --arg model "$model" \
    --arg mode "$mode" \
    --argjson worktree "$worktree" \
    --arg agent_def "$agent_def" \
    --arg spawn_prompt "$spawn_prompt" \
    '{
      role: $role,
      agent: $agent,
      model: $model,
      mode: $mode,
      worktree: $worktree,
      agent_definition: $agent_def,
      spawn_prompt: $spawn_prompt
    }')
done

agents_json+="]"

# Extract coordination config
coordination=$(yq -o=json '.coordination' "$TEAM_FILE")

# Build final output
jq -n \
  --arg name "$team_name" \
  --arg description "$team_desc" \
  --arg pattern "$team_pattern" \
  --argjson agents "$agents_json" \
  --argjson coordination "$coordination" \
  '{
    team_name: $name,
    description: $description,
    pattern: $pattern,
    agents: $agents,
    coordination: $coordination
  }'

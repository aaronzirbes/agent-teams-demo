#!/usr/bin/env bash
set -euo pipefail

# Validates team YAML configs against the schema.
# Usage: validate.sh [team.yaml ...]
# If no args, validates all teams/*.yaml files.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
AGENTS_DIR="$REPO_ROOT/agents"
TEAMS_DIR="$REPO_ROOT/teams"

VALID_PATTERNS="orchestrator-worker parallelization prompt-chaining routing evaluator-optimizer autonomous"
VALID_MODELS="opus sonnet haiku"
VALID_MODES="plan acceptEdits default dontAsk"

errors=0
files_checked=0

yq_str() {
  # Safely extract a string field, returning empty string if null/missing
  yq -r "$1 // \"\"" "$2"
}

yq_num() {
  # Safely extract a numeric field, returning 0 if null/missing
  yq -r "$1 // 0" "$2"
}

validate_team() {
  local file="$1"
  local team_errors=0

  # Required top-level fields
  for field in name description pattern; do
    local val
    val=$(yq_str ".$field" "$file")
    if [[ -z "$val" ]]; then
      echo "  ERROR: missing required field '$field'"
      team_errors=$((team_errors + 1))
    fi
  done

  # Pattern must be valid
  local pattern
  pattern=$(yq_str '.pattern' "$file")
  if [[ -n "$pattern" ]] && ! echo "$VALID_PATTERNS" | grep -qw "$pattern"; then
    echo "  ERROR: invalid pattern '$pattern'"
    echo "         valid: $VALID_PATTERNS"
    team_errors=$((team_errors + 1))
  fi

  # Sizing bounds
  local sizing_default sizing_max
  sizing_default=$(yq_num '.sizing.default' "$file")
  sizing_max=$(yq_num '.sizing.max' "$file")
  if [[ "$sizing_default" -lt 1 || "$sizing_default" -gt 10 ]]; then
    echo "  ERROR: sizing.default ($sizing_default) must be 1-10"
    team_errors=$((team_errors + 1))
  fi
  if [[ "$sizing_max" -lt 1 || "$sizing_max" -gt 10 ]]; then
    echo "  ERROR: sizing.max ($sizing_max) must be 1-10"
    team_errors=$((team_errors + 1))
  fi

  # Agents array
  local agent_count
  agent_count=$(yq -r '.agents | length' "$file")
  if [[ "$agent_count" -eq 0 ]]; then
    echo "  ERROR: no agents defined"
    team_errors=$((team_errors + 1))
  fi

  # Check each agent entry
  local roles=()
  for i in $(seq 0 $((agent_count - 1))); do
    local role agent model mode
    role=$(yq_str ".agents[$i].role" "$file")
    agent=$(yq_str ".agents[$i].agent" "$file")
    model=$(yq_str ".agents[$i].model" "$file")
    mode=$(yq_str ".agents[$i].mode" "$file")

    if [[ -z "$role" ]]; then
      echo "  ERROR: agents[$i] missing 'role'"
      team_errors=$((team_errors + 1))
    fi
    if [[ -z "$agent" ]]; then
      echo "  ERROR: agents[$i] missing 'agent'"
      team_errors=$((team_errors + 1))
    fi

    # Agent definition must exist
    if [[ -n "$agent" ]] && [[ ! -f "$AGENTS_DIR/$agent.md" ]]; then
      echo "  ERROR: agents[$i] references '$agent' but agents/$agent.md does not exist"
      team_errors=$((team_errors + 1))
    fi

    if [[ -n "$model" ]] && ! echo "$VALID_MODELS" | grep -qw "$model"; then
      echo "  ERROR: agents[$i] invalid model '$model'"
      team_errors=$((team_errors + 1))
    fi

    if [[ -n "$mode" ]] && ! echo "$VALID_MODES" | grep -qw "$mode"; then
      echo "  ERROR: agents[$i] invalid mode '$mode'"
      team_errors=$((team_errors + 1))
    fi

    # Check for duplicate roles
    if [[ -n "$role" ]]; then
      for existing in "${roles[@]+"${roles[@]}"}"; do
        if [[ "$existing" == "$role" ]]; then
          echo "  ERROR: duplicate role '$role'"
          team_errors=$((team_errors + 1))
        fi
      done
      roles+=("$role")
    fi
  done

  # Validate phase agent references
  local phase_count
  phase_count=$(yq -r '.coordination.phases // [] | length' "$file")
  for i in $(seq 0 $((phase_count - 1))); do
    local phase_name
    phase_name=$(yq_str ".coordination.phases[$i].name" "$file")
    local phase_agents
    phase_agents=$(yq -r ".coordination.phases[$i].agents[]" "$file" 2>/dev/null || true)
    for pa in $phase_agents; do
      local found=false
      for r in "${roles[@]+"${roles[@]}"}"; do
        if [[ "$r" == "$pa" ]]; then
          found=true
          break
        fi
      done
      if [[ "$found" == "false" ]]; then
        echo "  ERROR: phase '$phase_name' references role '$pa' not defined in agents"
        team_errors=$((team_errors + 1))
      fi
    done
  done

  return $team_errors
}

# Determine files to check
if [[ $# -gt 0 ]]; then
  files=("$@")
else
  files=("$TEAMS_DIR"/*.yaml)
fi

for file in "${files[@]}"; do
  basename="$(basename "$file")"
  echo "Validating $basename..."
  if validate_team "$file"; then
    echo "  OK"
  else
    count=$?
    errors=$((errors + count))
  fi
  files_checked=$((files_checked + 1))
done

echo ""
echo "$files_checked file(s) checked, $errors error(s)"

if [[ $errors -gt 0 ]]; then
  exit 1
fi

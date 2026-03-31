#!/usr/bin/env bash
set -euo pipefail

# Reads teams/*.yaml and agents/*.md, generates embedded JSON data,
# and injects it into docs/visual-overview.html.
#
# The HTML file has marker comments:
#   <!-- BEGIN:AGENT_DATA --> ... <!-- END:AGENT_DATA -->
#   <!-- BEGIN:TEAM_DATA -->  ... <!-- END:TEAM_DATA -->
#
# Usage: build-overview.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
AGENTS_DIR="$REPO_ROOT/agents"
TEAMS_DIR="$REPO_ROOT/teams"
HTML_FILE="$REPO_ROOT/docs/visual-overview.html"

if [[ ! -f "$HTML_FILE" ]]; then
  echo "Error: $HTML_FILE not found" >&2
  exit 1
fi

# ── Build agents JSON from agents/*.md frontmatter ──
agents_json="["
first=true
for agent_file in "$AGENTS_DIR"/*.md; do
  [[ -f "$agent_file" ]] || continue

  name=$(sed -n '/^---$/,/^---$/{ /^name:/{ s/^name: *//; p; } }' "$agent_file")
  description=$(sed -n '/^---$/,/^---$/{ /^description:/{ s/^description: *//; p; } }' "$agent_file")
  tools=$(sed -n '/^---$/,/^---$/{ /^tools:/{ s/^tools: *//; p; } }' "$agent_file")
  model=$(sed -n '/^---$/,/^---$/{ /^model:/{ s/^model: *//; p; } }' "$agent_file")

  if [[ "$first" == "true" ]]; then
    first=false
  else
    agents_json+=","
  fi

  agents_json+=$(jq -n \
    --arg name "$name" \
    --arg description "$description" \
    --arg tools "$tools" \
    --arg model "$model" \
    '{name: $name, description: $description, tools: $tools, model: $model}')
done
agents_json+="]"

# ── Build teams JSON from teams/*.yaml ──
teams_json="["
first=true
for team_file in "$TEAMS_DIR"/*.yaml; do
  [[ -f "$team_file" ]] || continue

  if [[ "$first" == "true" ]]; then
    first=false
  else
    teams_json+=","
  fi

  teams_json+=$(yq -o=json '.' "$team_file")
done
teams_json+="]"

# ── Write JSON to temp files ──
agents_tmp=$(mktemp)
teams_tmp=$(mktemp)
trap 'rm -f "$agents_tmp" "$teams_tmp"' EXIT

echo "$agents_json" > "$agents_tmp"
echo "$teams_json" > "$teams_tmp"

# ── Inject data into HTML using python for reliable multiline replacement ──
python3 -c "
import sys, re

with open('$HTML_FILE', 'r') as f:
    html = f.read()

with open('$agents_tmp', 'r') as f:
    agents = f.read().strip()

with open('$teams_tmp', 'r') as f:
    teams = f.read().strip()

# Replace agent data block
agent_block = '''<!-- BEGIN:AGENT_DATA -->
<script>
  window.__AGENT_DATA__ = ''' + agents + ''';
</script>
<!-- END:AGENT_DATA -->'''

html = re.sub(
    r'<!-- BEGIN:AGENT_DATA -->.*?<!-- END:AGENT_DATA -->',
    agent_block,
    html,
    flags=re.DOTALL
)

# Replace team data block
team_block = '''<!-- BEGIN:TEAM_DATA -->
  <script>
    window.__TEAM_DATA__ = ''' + teams + ''';
  </script>
  <!-- END:TEAM_DATA -->'''

html = re.sub(
    r'<!-- BEGIN:TEAM_DATA -->.*?<!-- END:TEAM_DATA -->',
    team_block,
    html,
    flags=re.DOTALL
)

with open('$HTML_FILE', 'w') as f:
    f.write(html)
"

echo "Updated $HTML_FILE with data from:"
echo "  Agents: $(ls "$AGENTS_DIR"/*.md 2>/dev/null | wc -l) definitions"
echo "  Teams:  $(ls "$TEAMS_DIR"/*.yaml 2>/dev/null | wc -l) configs"

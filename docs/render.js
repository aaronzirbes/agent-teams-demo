// render.js — Data-driven rendering for visual-overview.html
// Agent cards and team panels are rendered from window.__AGENT_DATA__ and window.__TEAM_DATA__
// which are injected by factory/build-overview.sh from the YAML configs and agent definitions.
//
// Note: All data is generated from our own YAML/markdown files (not user input),
// so the template-based rendering here is safe from injection.

const AGENT_COLORS = {
  'researcher':        'var(--accent-cyan)',
  'web-researcher':    'var(--accent-blue)',
  'architect':         'var(--accent-violet)',
  'implementer':       'var(--accent-amber)',
  'reviewer':          'var(--accent-rose)',
  'tech-writer':       'var(--accent-green)',
  'security-engineer': '#ff4060',
  'moon-shot':         '#ffa040',
  'team-lead':         '#ffffff',
  'product-owner':     '#e0a0ff',
  'usability-expert':  '#40d0ff',
  'pragmatist':        '#90a060',
  'observability':     '#60e0a0',
};

function getAgentColor(name) {
  return AGENT_COLORS[name] || 'var(--accent-cyan)';
}

function esc(s) {
  if (!s) return '';
  const d = document.createElement('div');
  d.textContent = s;
  return d.innerHTML;
}

// ── Render agent cards ──
function renderAgents() {
  const grid = document.getElementById('agent-grid-target');
  if (!grid || !window.__AGENT_DATA__ || window.__AGENT_DATA__.length === 0) return;

  const fragment = document.createDocumentFragment();

  window.__AGENT_DATA__.forEach(agent => {
    const color = getAgentColor(agent.name);
    const card = document.createElement('div');
    card.className = 'agent-card';
    card.style.setProperty('--card-accent', color);

    const tools = (agent.tools || '').split(',').map(t => t.trim()).filter(Boolean);
    const toolTags = tools.map(t => {
      const span = document.createElement('span');
      span.className = 'meta-tag tool';
      span.textContent = t;
      return span.outerHTML;
    }).join('');

    const nameDiv = document.createElement('div');
    nameDiv.className = 'agent-name';
    const dot = document.createElement('span');
    dot.className = 'dot';
    nameDiv.appendChild(dot);
    nameDiv.appendChild(document.createTextNode(' ' + agent.name));

    const purposeDiv = document.createElement('div');
    purposeDiv.className = 'agent-purpose';
    purposeDiv.textContent = agent.description;

    const metaDiv = document.createElement('div');
    metaDiv.className = 'agent-meta';
    const modelSpan = document.createElement('span');
    modelSpan.className = 'meta-tag model';
    modelSpan.textContent = agent.model;
    metaDiv.appendChild(modelSpan);

    tools.forEach(t => {
      const span = document.createElement('span');
      span.className = 'meta-tag tool';
      span.textContent = t;
      metaDiv.appendChild(span);
    });

    card.appendChild(nameDiv);
    card.appendChild(purposeDiv);
    card.appendChild(metaDiv);
    fragment.appendChild(card);
  });

  grid.appendChild(fragment);
}

// ── Render team tabs and panels ──
function renderTeams() {
  const tabsContainer = document.getElementById('team-tabs-target');
  const panelsContainer = document.getElementById('team-panels-target');
  if (!tabsContainer || !panelsContainer || !window.__TEAM_DATA__ || window.__TEAM_DATA__.length === 0) return;

  // Render tabs
  window.__TEAM_DATA__.forEach((team, i) => {
    const label = team.name.replace(/-/g, ' ').replace(/\b\w/g, c => c.toUpperCase());
    const btn = document.createElement('button');
    btn.className = 'team-tab' + (i === 0 ? ' active' : '');
    btn.dataset.team = team.name;
    btn.textContent = label;
    tabsContainer.appendChild(btn);
  });

  // Render panels using template strings for complex nested HTML
  // Data source is our own YAML files, not external input
  window.__TEAM_DATA__.forEach((team, i) => {
    const label = team.name.replace(/-/g, ' ').replace(/\b\w/g, c => c.toUpperCase());

    const panel = document.createElement('div');
    panel.className = 'team-panel' + (i === 0 ? ' active' : '');
    panel.id = 'team-' + team.name;

    // Header
    const header = document.createElement('div');
    header.className = 'team-header';
    const h3 = document.createElement('h3');
    h3.textContent = label;
    const patternSpan = document.createElement('span');
    patternSpan.className = 'team-pattern';
    patternSpan.textContent = team.pattern;
    header.appendChild(h3);
    header.appendChild(patternSpan);
    panel.appendChild(header);

    // Description
    const desc = document.createElement('p');
    desc.className = 'team-desc';
    desc.textContent = team.description;
    panel.appendChild(desc);

    // Composition table
    const table = document.createElement('table');
    table.className = 'comp-table';
    const thead = document.createElement('thead');
    const headerRow = document.createElement('tr');
    ['Role', 'Agent', 'Model', 'Mode', 'Worktree'].forEach(text => {
      const th = document.createElement('th');
      th.textContent = text;
      headerRow.appendChild(th);
    });
    thead.appendChild(headerRow);
    table.appendChild(thead);

    const tbody = document.createElement('tbody');
    (team.agents || []).forEach(a => {
      const tr = document.createElement('tr');

      const tdRole = document.createElement('td');
      tdRole.className = 'role-name';
      tdRole.textContent = a.role;

      const tdAgent = document.createElement('td');
      tdAgent.textContent = a.agent;

      const tdModel = document.createElement('td');
      const modelBadge = document.createElement('span');
      modelBadge.className = 'model-badge';
      modelBadge.textContent = a.model;
      tdModel.appendChild(modelBadge);

      const tdMode = document.createElement('td');
      const modeBadge = document.createElement('span');
      modeBadge.className = 'mode-badge';
      modeBadge.textContent = a.mode;
      tdMode.appendChild(modeBadge);

      const tdWorktree = document.createElement('td');
      tdWorktree.textContent = a.worktree ? 'yes' : '\u2014';

      tr.appendChild(tdRole);
      tr.appendChild(tdAgent);
      tr.appendChild(tdModel);
      tr.appendChild(tdMode);
      tr.appendChild(tdWorktree);
      tbody.appendChild(tr);
    });
    table.appendChild(tbody);
    panel.appendChild(table);

    // Phase flow
    const phases = (team.coordination && team.coordination.phases) || [];
    if (phases.length > 0) {
      const phaseTitle = document.createElement('h3');
      phaseTitle.style.marginTop = '36px';
      phaseTitle.textContent = 'Coordination Flow';
      panel.appendChild(phaseTitle);

      const flow = document.createElement('div');
      flow.className = 'phase-flow';

      phases.forEach((phase, pi) => {
        const phaseDiv = document.createElement('div');
        phaseDiv.className = 'phase';

        const num = document.createElement('div');
        num.className = 'phase-num';
        num.textContent = String(pi + 1).padStart(2, '0');
        phaseDiv.appendChild(num);

        const name = document.createElement('div');
        name.className = 'phase-name';
        name.textContent = phase.name;
        phaseDiv.appendChild(name);

        const agentsDiv = document.createElement('div');
        agentsDiv.className = 'phase-agents';
        (phase.agents || []).forEach(aName => {
          const agentDef = (team.agents || []).find(a => a.role === aName);
          const baseAgent = agentDef ? agentDef.agent : aName;
          const color = getAgentColor(baseAgent);

          const agentLine = document.createElement('div');
          agentLine.className = 'phase-agent';
          const pip = document.createElement('span');
          pip.className = 'pip';
          pip.style.background = color;
          agentLine.appendChild(pip);
          agentLine.appendChild(document.createTextNode(' ' + aName));
          agentsDiv.appendChild(agentLine);
        });
        phaseDiv.appendChild(agentsDiv);

        if (phase.parallel) {
          const badge = document.createElement('div');
          badge.className = 'phase-badge';
          badge.textContent = 'parallel';
          phaseDiv.appendChild(badge);
        }

        if (phase.gate) {
          const gate = document.createElement('div');
          gate.className = 'phase-gate';
          gate.textContent = 'Gate: ' + phase.gate;
          phaseDiv.appendChild(gate);
        }

        flow.appendChild(phaseDiv);
      });

      panel.appendChild(flow);
    }

    panelsContainer.appendChild(panel);
  });

  // Wire up tab switching
  tabsContainer.querySelectorAll('.team-tab').forEach(tab => {
    tab.addEventListener('click', () => {
      tabsContainer.querySelectorAll('.team-tab').forEach(t => t.classList.remove('active'));
      panelsContainer.querySelectorAll('.team-panel').forEach(p => p.classList.remove('active'));
      tab.classList.add('active');
      const p = document.getElementById('team-' + tab.dataset.team);
      if (p) p.classList.add('active');
    });
  });
}

// ── Initialize ──
renderAgents();
renderTeams();

// ── Sticky nav active state ──
const sections = document.querySelectorAll('section[id]');
const navLinks = document.querySelectorAll('nav a');

const navObserver = new IntersectionObserver(entries => {
  entries.forEach(entry => {
    if (entry.isIntersecting) {
      navLinks.forEach(link => link.classList.remove('active'));
      const active = document.querySelector('nav a[href="#' + entry.target.id + '"]');
      if (active) active.classList.add('active');
    }
  });
}, { rootMargin: '-20% 0px -80% 0px' });

sections.forEach(section => navObserver.observe(section));

// ── Smooth scroll ──
navLinks.forEach(link => {
  link.addEventListener('click', e => {
    e.preventDefault();
    const target = document.querySelector(link.getAttribute('href'));
    if (target) target.scrollIntoView({ behavior: 'smooth', block: 'start' });
  });
});

// ── Staggered card entrance ──
const cards = document.querySelectorAll('.agent-card, .cost-card, .pipeline-step, .pattern-card');
const cardObserver = new IntersectionObserver(entries => {
  entries.forEach((entry, i) => {
    if (entry.isIntersecting) {
      entry.target.style.animation = 'fadeIn 0.5s ease-out ' + (i * 0.08) + 's both';
      cardObserver.unobserve(entry.target);
    }
  });
}, { threshold: 0.1 });

cards.forEach(card => {
  card.style.opacity = '0';
  cardObserver.observe(card);
});

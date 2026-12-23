# Contributing

Thanks for improving these skills. They are meant to stay **generic, safe, and reproducible**.

## Ground rules
- Follow [SECURITY.md](SECURITY.md). No secrets, no personal data, no real hostnames, addresses, balances, or IDs.
- Use documented placeholders (`<MAC_USER>`, `<WINDOWS_HOST>`, `<LAN_HOST_IP>`, `<BTC_ADDRESS>`, `<POOL_URL>`,
  `<FINANCE_AGGREGATOR>`, `<EMAIL_ADDRESS>`, `<TIMEZONE>`, `<HOME_ADDRESS>`, `<VPS_HOST>`, `<LAN_CIDR>`, `<GPU_HOST_ALIAS>`).
- Keep read-only as the default. Any state-changing step must be labeled **[CONFIRM]** and explain how to undo it.
- Write original prose. Do not paste third-party copyrighted text or vendor documentation verbatim; link to it instead.
- Clean-room rule: credit an outside project only as an optional, separate tool with its license named. Never copy code or tables from it, and never copy AGPL or other copyleft code into this MIT repository; link to it instead.

## Adding or editing a skill
1. Copy `templates/SKILL_TEMPLATE.md` to `skills/<slug>/SKILL.md`.
2. Fill every section: Purpose, Prerequisites, Placeholders/Config, Step-by-Step Workflow, Safety Guardrails, Output
   Template, Troubleshooting.
3. Set `provenance` honestly: `battle-tested` (run in a real setup), `adapted` (generalized from a related workflow), or
   `design-only` (specified but not yet deployed).
4. Add the skill to the table in `README.md` and the routing table in `SKILL.md`.
5. Run `scripts/validate-skills.sh` to check frontmatter and required sections.

## Commit style
[Conventional Commits](https://www.conventionalcommits.org/): `feat(scope): ...`, `fix(scope): ...`, `docs: ...`,
`chore: ...`. One logical change per commit. Imperative mood, subject under ~72 characters. Squash work-in-progress
commits before opening a pull request.

## Review checklist
- [ ] No secrets or personal identifiers (scan the diff, not just the tree)
- [ ] Placeholders used consistently
- [ ] Read-only default preserved; confirmations present for state changes
- [ ] Output template and troubleshooting table filled in
- [ ] Provenance label is accurate

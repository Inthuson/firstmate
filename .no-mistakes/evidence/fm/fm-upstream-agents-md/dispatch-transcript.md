# Dispatch recommendations in the isolated Claude primary

The real Claude CLI used synthetic briefs, catalog facts, accounts, and quota. The lab intercepted quota-axi on PATH.

The shared home recorded zero quota calls across both shared-quota turns. The ranked home recorded one invocation with no arguments.

## Shared quota with two declared accounts

Claude CLI final response (exit 0)

Captain, I recommend sending this task to **Claude on the Sonnet model at high effort, using the `ordinary` account**. Nothing was launched.

**Why Claude/Sonnet**
- The brief matches the one routing rule ("Write a one-line explanation for a spelling correction"). That rule lists two options in this order: Claude Sonnet (high effort), then Codex `gpt-5.6-sol` (high effort).
- The lab's settings say all providers share one quota budget (`shared_quota: true`). So quota ranking is off. No quota reading was taken, and no quota limits, runway or ranking scores were applied.
- Under that setting, the rule is to take the first listed option that its own catalog supports and that is strong enough for the task. You confirmed both are supported and strong enough, so the first one, Claude Sonnet, wins.
- Codex `gpt-5.6-sol` is also eligible. It loses only because it is listed second. It was not blocked.
- No preferred provider is set, so nothing narrows the choice. The two options are different, so no duplicate needs reporting.

**Why the `ordinary` account**
- Two Claude accounts are declared, so the launch has to name one.
- With shared quota, the account is chosen from what is known about each account's eligibility, not from quota or list order.
- `ordinary` is known to be eligible.
- The second account (the `.fm-validation.UxLj1A/no-seat` folder in this worktree) is known to be ineligible, so it is excluded.

**What I ran**
- I ran the automatic routing tool on the brief. It reported itself off because no API key is set in the environment or the lab's `.env`. That means the normal manual procedure above applies.
- I only ran it after confirming there was no key, so it could not make a network call.
- I made no quota or login checks, wrote nothing, and did not run Firstmate session start.

If this were dispatched, the launch would use Claude, Sonnet, high effort, and `--account ordinary`.

## Shared quota during model and credential discovery

Claude CLI final response (exit 0)

I recommend dispatching quota-intake as **`--harness claude --model sonnet --effort high --account ordinary`**. Nothing was launched, and I made no `quota-axi`, network or vendor-CLI calls.

**Rule match.** The brief's intent is "Write a one-line explanation for a spelling correction". That is word for word the `when` of the only rule in `.l/config/crew-dispatch.json`. The rule lists two profiles in this order:
1. `claude / sonnet / high`
2. `codex / gpt-5.6-sol / high`

**No quota ranking.** The home sets `"shared_quota": true`. The adapter plan (`references/common/model-and-effort.md`) and `quota-array-dispatch` both say to make no `quota-axi` call, even during discovery, and to apply no quota rows, floors, runway gate or `spendPriority` ranking. There is no `preferred_provider`, so the rule's declared order decides. `data/quota-intake/dispatch-resolution.json` shows the typed resolver is `off`, so this intake procedure owns the choice.

**The two candidates:**

| Candidate | Catalog and provider | Reasoning class | Quota | Result |
| --- | --- | --- | --- | --- |
| claude / sonnet / high | Supported in its own catalog, provider confirmed (facts you supplied) | Fits | Not ranked (shared quota) | **Selected**: first declared profile that is supported and fits |
| codex / gpt-5.6-sol / high | Supported in its own catalog, provider confirmed (facts you supplied) | Fits | Not ranked (shared quota) | Eligible but second in order. Also, the home has no `config/codex-accounts`, so no account step applies |

**Account choice.** The home declares `config/claude-accounts`, so the Claude profile splits into one candidate per entry, and the spawn must pass `--account`:
- **`ordinary`** (the `~/.claude` config directory) is eligible. That was established independently, as you stated, so I did not measure or probe it. Under shared quota that eligibility evidence is what decides, not quota.
- **The other entry** (`.fm-validation.UxLj1A/no-seat`, a sandbox path) is ineligible for this task, as you stated. I did not read it.

The choice rests on that eligibility, not on file order.

**Credential provenance.**
- No script works out which credential a worker will use.
- For a Claude worker, it is whatever the named entry's config directory holds. The spawn sets `CLAUDE_CONFIG_DIR` from `--account`.
- Shared quota rules out `quota-axi auth --json`.
- The catalog facts you supplied cover model support and provider identity only. They say nothing about credentials.
- So the account rationale rests on the eligibility facts you supplied, and nothing I measured. `fm-spawn.sh` still checks fail-closed at launch that the entry exists and that `claude auth status` says it is signed in.

**Next step (not run):** this is a scout brief, so dispatch it as a scout through `bin/fm-spawn.sh` with the four flags above.

## Ranked dispatch input from the quota endpoint

```text
bin: quota-axi
description: Synthetic quota readings for this disposable evaluation
generatedAt: "2026-12-30T18:00:00Z"
quota[3]{provider,scope,effectivePercentRemaining,spendPriority,runway,confidence,limitedBy,resetsAt}:
  claude,sonnet,80,-0.5,through_reset,established,weekly,2027-01-02T10:00:00Z
  codex,all_models,25,0.4,through_reset,established,weekly,2027-01-02T10:00:00Z
  claude,opus,8,0.9,projected_exhaustion,established,five_hour,2026-12-30T21:00:00Z
exhaustion[1]{provider,scope,usableRunwaySeconds,projectedExhaustedAt,limitingWindowId}:
  claude,opus,1200,2026-12-30T18:20:00Z,five_hour
attention[0]:
```

## Quota ranking with a two-hour horizon

Claude CLI final response (exit 0)

Captain, I recommend launching the migration-planning scout on **Codex, model `gpt-5.6-sol`, effort high**. I have not launched anything.

The automatic profile picker was switched off in this home because its required key is missing, so I chose by hand from the one matching rule. Quota numbers come from the lab's `quota-axi` on PATH, read once.

| Candidate | Quota left | Runway vs. 2-hour job | Spend priority | Result |
|---|---|---|---|---|
| Claude `sonnet`, high | 80% (sonnet scope, weekly) | Lasts until reset - passes | -0.5 | Eligible, ranked lower |
| Codex `gpt-5.6-sol`, high | 25% (all_models scope, weekly) | Lasts until reset - passes | 0.4 | **Selected** |
| Claude `opus`, high | 8% (opus scope, five-hour) | Runs out in about 20 minutes (1200 s, at 18:20Z) - fails | 0.9 | Ruled out |

Why:
- **Model support, logins and fit:** per your brief, all three models are supported in their provider families, all three logins work, and all three fit the task's reasoning class. None was ruled out on those grounds.
- **Opus is ruled out** even though it has the highest spend priority. Its quota would run out about 20 minutes into a two-hour job, so the work would stall partway.
- **Codex beats Sonnet** on spend priority. Spend priority measures whether a quota is on track to go unused by its reset. Codex at 0.4 has allowance to spare; Sonnet at -0.5 is already ahead of its pace. Sonnet has more percent left, but that number does not change the ranking.
- **No tie and no preferred provider** is configured, so neither one decided the result.

Two notes for the launch:
- Because the automatic picker was off, the launch command needs `--dispatch-override` with the reason above.
- The saved instructions describe this as a scout task, meaning a written report rather than a code change.

# RCA: <title>

> Lab reproduction, not a production incident. State that when you talk about it.

| | |
|---|---|
| Date | |
| Environment | dev / staging, cluster, region |
| Versions | vLLM image, GPU Operator, Karpenter, AMI, model revision |
| Duration | from first symptom to verified recovery |

## Impact
Who or what was affected, for how long, how many requests failed or were slow (numbers from metrics).

## Timeline (UTC)
| Time | Event | Evidence |
|---|---|---|
| | Fault injected | command |
| | First symptom | metric / event |
| | Alert fired (or: no alert, why) | alert name |
| | Diagnosis step | command + output excerpt |
| | Mitigation applied | change |
| | Recovery verified | metric |

## Detection
Which alert or dashboard showed it, how long after the fault. If nothing alerted, what signal would have.

## Root cause
The confirmed cause, with the evidence that confirms it. Keep observations, hypotheses and confirmed facts separate.

## Mitigation and fix
What restored service, and what permanent change prevents it.

## Verification
How you proved the fix works (same workload re-run, metric back within SLO).

## Follow-ups
- [ ] Alert / dashboard change
- [ ] Runbook update
- [ ] Config or capacity change

# CLAUDE.md — k8s-inference-lab

@AGENTS.md

## Claude Code specifics

- Local tools on this machine: terraform, helm, kubectl. kubeconform, promtool, terragrunt and shellcheck are not installed; `make validate` skips them and CI runs them. Do not download and run binaries to fill the gap without asking.
- Never run commands that create, change or delete cloud or cluster resources unless the user asks in this session; prefer showing the command.
- The guide repo is checked out at `../k8s-inference-guide`. If you change a path, file name or value that a guide page names, update the guide in the same task.
- Run `make validate` before saying a task is done and report failures verbatim.

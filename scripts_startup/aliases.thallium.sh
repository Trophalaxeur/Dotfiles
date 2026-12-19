#!/bin/sh

alias dc='docker compose'
alias xlock='LANG=fr_FR.UTF-8 xlock'

# Vercel deploy hook is a secret, TPM-sealed with `creds` (read on use only).
# unalias: zsh expands an existing alias inside a function definition on re-source.
unalias blog-publish 2>/dev/null
blog-publish() {
  local hook
  hook=$(creds get bismuth-blog-vercel-deploy-hook) || return
  curl -sf -X POST "$hook" | jq -e .job.id
}

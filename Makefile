# effect-worker-mono - the maintainer's: per-clone setup and upgrade. Nothing
# here reaches Cloudflare. An agent runs only the local tree's: help, check,
# fmt, test, -n.

include .config/make/base.mk
include .config/make/actions.mk
.DEFAULT_GOAL := help # base.mk defines `deps` first

# The TS lanes are package.json's, where an agent runs them: make delegates, one
# definition, two entries. lefthook's own are base.mk's.
check::
	bun run check

fmt::
	bun run fix

# package.json's `update`: every workspace (-r) and the catalog, past the
# declared ranges (--latest), picked by hand (-i), so a major stays a decision.
# Cooled: bunfig.toml's minimumReleaseAge. The preview lists every workspace's.
bump: bump-bun bump-skills

preview: preview-bun

bump-bun:
	bun run update

preview-bun:
	bun outdated -r

.PHONY: bump-bun preview-bun help

define HELP_AWK
BEGIN {
	FS = ":.*##"
	printf "\nUsage: make \033[1m<target>\033[0m\n"
	printf "       make -n \033[1m<target>\033[0m prints its recipe, runs nothing\n"
}
/^##@/ { printf "\n\033[1m%s\033[0m\n", substr($$0, 5) }
/^[a-zA-Z_-]+:.*?##/ { printf "  \033[36m%-22s\033[0m %s\n", $$1, $$2 }
endef
export HELP_AWK

##@ Setup
help: ## show this help
	@awk "$$HELP_AWK" $(MAKEFILE_LIST)

# mise exec: PATH was read before mise install.
deps::
	mise exec -- bun install

##@ Test

# Not a gate lane: packages/db's PostgreSQL tests need Docker running.
.PHONY: test
test: ## the workspace tests - Docker running
	bun run test

##@ Upgrade - one tool

# skills-lock.json's skills - ui-sdk, from vercel-labs/ui - to their source's
# head. The others in .agents/skills/ are this repo's own: the lock does not
# hold them, so update leaves them. Reaches GitHub: the maintainer's.
.PHONY: bump-skills
bump-skills: ## skills-lock.json's skills (vercel ui-sdk) to their latest
	bun x skills@latest update --project --yes

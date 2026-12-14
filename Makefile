# effect-worker-mono - the maintainer's: per-clone setup and upgrade. Nothing
# here reaches Cloudflare. An agent runs only the local tree's: help, check,
# fmt, test, -n.

include .config/make/base.mk
.DEFAULT_GOAL := help # base.mk defines `deps` first

# The TS lanes are package.json's, where an agent runs them: make delegates, one
# definition, two entries. lefthook's own are base.mk's.
check::
	bun run check

fmt::
	bun run fix

# The workflows' lanes: lefthook.yml's actionlint and pinact, over the tree.
check::
	actionlint
	pinact run --fix=false --no-api

# package.json's `update`: every workspace (-r) and the catalog, past the
# declared ranges (--latest), picked by hand (-i), so a major stays a decision.
# Cooled: bunfig.toml's minimumReleaseAge.
bump: bump-bun bump-actions bump-skills

bump-bun:
	bun run update

.PHONY: bump-bun help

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

# Every action to its newest release's sha, a day old at least - cooled as mise
# and bun are (-m: days). Reaches GitHub's API: the maintainer's. actionlint
# then reads what moved. Also `make upgrade`'s, through `bump`.
.PHONY: bump-actions
bump-actions: ## workflow actions to their newest sha, then lint the workflows
	pinact run -u -m 1
	actionlint

# skills-lock.json's skills - ui-sdk, from vercel-labs/ui - to their source's
# head. The others in .agents/skills/ are this repo's own: the lock does not
# hold them, so update leaves them. Reaches GitHub: the maintainer's.
.PHONY: bump-skills
bump-skills: ## skills-lock.json's skills (vercel ui-sdk) to their latest
	bun x skills@latest update --project --yes

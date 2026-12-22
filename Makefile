.PHONY: test simulator tag

test:
	swift test

# The whole way in a simulator: the token, the pushes and the taps. It needs Xcode and XcodeGen.
simulator:
	scripts/simulator.sh

# Release: make tag patch|minor|major. Bumps the version and CHANGELOG.md,
# commits "release: X.Y.Z", tags vX.Y.Z, and asks before the push. With
# make's --dry-run (-n) or DRY=1, it only shows the next version. YES=1
# pushes without asking. See scripts/release.sh.
RELEASE_DRY := $(if $(or $(DRY),$(findstring n,$(filter-out -%,$(firstword $(MAKEFLAGS))))),--dry-run)

ifneq ($(filter tag,$(firstword $(MAKECMDGOALS))),)
MAKEFLAGS += --silent
BUMP := $(word 2,$(MAKECMDGOALS))

ifneq ($(BUMP),)
$(eval $(BUMP): tag ;)
endif
endif

tag:
	+@scripts/release.sh $(or $(BUMP),patch) $(RELEASE_DRY) $(if $(YES),--yes)

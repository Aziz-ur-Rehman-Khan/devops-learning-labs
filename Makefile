.DEFAULT_GOAL := help
SHELL := /bin/bash

LAB01 := labs/01-docker-node-api
LAB02 := labs/02-go-multistage-api
LAB03 := labs/03-jenkins-as-code
LAB05 := labs/05-kubernetes-kustomize
LAB06 := labs/06-helm-go-api

help: ## Show this help
	@grep -hE '^[a-zA-Z0-9_-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "}; {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

lint: ## Lint every Dockerfile with hadolint
	@find labs -name Dockerfile -not -path '*/insecure-examples/*' -print0 | xargs -0 -r -n1 sh -c 'echo "hadolint $$0"; docker run --rm -i hadolint/hadolint < "$$0"'

test: lab01-test lab02-test ## Run all unit tests

validate: ## Validate Compose, Kustomize and Helm manifests
	@[ ! -d $(LAB01) ] || docker compose -f $(LAB01)/compose.yaml --env-file $(LAB01)/.env.example config -q
	@[ ! -d $(LAB03) ] || docker compose -f $(LAB03)/compose.yaml --env-file $(LAB03)/.env.example config -q
	@[ ! -d $(LAB05) ] || for o in dev prod; do kubectl kustomize $(LAB05)/overlays/$$o > /dev/null; done
	@[ ! -d $(LAB06) ] || helm lint $(LAB06)/chart

lab01-test: ## Run lab 01 tests
	@[ ! -d $(LAB01) ] || (cd $(LAB01) && npm ci && npm test)

lab01-up: ## Start lab 01 (Node API + MongoDB)
	cd $(LAB01) && [ -f .env ] || cp $(LAB01)/.env.example $(LAB01)/.env; docker compose -f $(LAB01)/compose.yaml up --build -d

lab01-down: ## Stop lab 01
	docker compose -f $(LAB01)/compose.yaml down

lab02-test: ## Run lab 02 Go tests
	@[ ! -d $(LAB02) ] || (cd $(LAB02) && go test -race ./...)

lab02-image: ## Build the lab 02 image and show its size
	docker build -t labs/go-api:dev $(LAB02) && docker image ls labs/go-api:dev

.PHONY: help lint test validate lab01-test lab01-up lab01-down lab02-test lab02-image

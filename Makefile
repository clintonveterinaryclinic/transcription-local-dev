# Starts and stops the databases for development. Run "make help" to see what it can do.

.PHONY: up down logs mongosh help

up: ## Start the databases, and wait until they are ready
	docker network inspect cvc > /dev/null 2>&1 || docker network create cvc
	docker compose up -d --wait

down: ## Stop the databases. Your data is kept.
	docker compose down

logs: ## Read the logs of the databases
	docker compose logs -f

mongosh: ## Look around in the database
	docker compose exec mongodb bash -c 'mongosh -u "$$MONGO_INITDB_ROOT_USERNAME" -p "$$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin transcription'

help: ## Show this list
	@awk -F ':.*## ' '/^[a-z-]+:.*## / { printf "  make %-12s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

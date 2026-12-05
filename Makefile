.PHONY: install prepare deploy monitoring lint smoke test

export ANSIBLE_CONFIG := $(CURDIR)/ansible/ansible.cfg

APP_URL ?= http://81.26.179.128
PROMETHEUS_URL ?= http://153.51.174.19:9090
GRAFANA_URL ?= http://153.51.174.19:3000

install:
	ansible-galaxy install -r ansible/requirements.yml

prepare:
	ansible-playbook -i ansible/inventory.ini ansible/playbooks/prepare.yml --ask-vault-pass

deploy:
	ansible-playbook -i ansible/inventory.ini ansible/playbooks/deploy.yml --ask-vault-pass
	
monitoring:
	ansible-playbook -i ansible/inventory.ini ansible/playbooks/monitoring.yml --ask-vault-pass

lint:
	ansible-lint --offline ansible/

smoke:
	ansible -i ansible/inventory.ini all -m ansible.builtin.ping --ask-vault-pass
	curl -fsS --max-time 10 -o /dev/null $(APP_URL)/
	curl -fsS --max-time 10 -o /dev/null $(APP_URL)/api/bulletins
	curl -fsS --max-time 10 -o /dev/null $(PROMETHEUS_URL)/-/healthy
	curl -fsS --max-time 10 -o /dev/null $(GRAFANA_URL)/api/health
	@echo "Smoke tests passed"

test: lint smoke
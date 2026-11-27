.PHONY: install prepare deploy

install:
	ansible-galaxy install -r ansible/requirements.yml

prepare:
	ansible-playbook -i ansible/inventory.ini ansible/prepare.yml --ask-vault-pass

deploy:
	ansible-playbook -i ansible/inventory.ini ansible/deploy.yml --ask-vault-pass
	
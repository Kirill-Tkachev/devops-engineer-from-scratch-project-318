.PHONY: install prepare deploy monitoring

install:
	ansible-galaxy install -r ansible/requirements.yml

prepare:
	ansible-playbook -i ansible/inventory.ini ansible/prepare.yml --ask-vault-pass

deploy:
	ansible-playbook -i ansible/inventory.ini ansible/deploy.yml --ask-vault-pass
	
monitoring:
	ansible-playbook -i ansible/inventory.ini ansible/monitoring.yml --ask-vault-pass
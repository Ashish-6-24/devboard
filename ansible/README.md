# Set up an Azure AKS operator machine with Ansible

Four small, independent playbooks that prepare an Ubuntu VM (or your local machine) to deploy DevBoard to **Azure AKS**.

```text
ansible/
  inventory.ini              target machine (localhost or Azure Ubuntu VM)
  group_vars/devboard.yml    shared Azure & repo settings

  01-install-tools.yml       apt packages, Azure CLI, Terraform, kubectl, Helm, gh
  02-configure-azure.yml     default Azure region env + kubectl `k` alias
  03-clone-repo.yml          clone Ashish-6-24/devboard (main)
  04-verify.yml              verify tool versions + `az account show`

  site.yml                   runs 01 -> 04 in order
```

No static cloud credentials are written to disk — authenticate with `az login` or an Azure VM Managed Identity.

## Run it

```bash
cd ansible
ansible-playbook -i inventory.ini site.yml --check   # dry-run first
ansible-playbook -i inventory.ini site.yml
```

## Run one step at a time

```bash
# Re-verify tools and Azure authentication
ansible-playbook -i inventory.ini 04-verify.yml
```

## Troubleshooting

| Problem | Fix |
| --- | --- |
| `Azure CLI is not logged in yet` | Run `az login` (or `az login --identity` on an Azure VM) |
| `undefined variable` | Run from inside `ansible/` so `group_vars/` is loaded |
| `sudo: a password is required` | Add `--ask-become-pass` |

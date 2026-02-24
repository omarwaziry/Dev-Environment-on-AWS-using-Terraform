
# Terraform AWS Demo — dev VPC and EC2

This repository provisions a small Dev environment on AWS for study and testing: a VPC, a public subnet with an Internet Gateway and a route table, a security group, an EC2 key pair, and an Ubuntu EC2 instance. It includes a small local provisioner that renders an SSH client configuration template for the operator's host.

This README explains what each file does, how to run the configuration, recommended best practices, and common troubleshooting steps.

---

## Architecture
![alt text](<dev env.PNG>)
## Quick overview of files

- `providers.tf` — Terraform `required_providers` and `provider "aws"` configuration (region, credentials profile).
- `datasources.tf` — `data "aws_ami" "server_ami"` selects the latest Ubuntu Jammy AMI.
- `main.tf` — Core infrastructure resources: VPC, public subnet, Internet Gateway, route table and association, security group, key pair, and an `aws_instance` resource. A `local-exec` provisioner renders an SSH config template.
- `variables.tf` — Declares `host_os` (used to pick the correct SSH config template: `windows-ssh-config.tpl` vs `linux-ssh-config.tpl`).
- `outputs.tf` — Exposes the instance public IP as `dev_node_ip`.
- `commands.md` — A compact cheatsheet for common Terraform commands.
- `windows-ssh-config.tpl` / `linux-ssh-config.tpl` (templates) — Templates rendered by the provisioner to create a host SSH config entry.
- `userdata.tpl` — Instance user-data (cloud-init) script applied at boot (if present).

---

## Prerequisites

- Terraform (use a recent v1.x). The provider constraint in this repo requires `hashicorp/aws ~> 4.0`.
- AWS CLI configured or an AWS credentials file. By default this repo's `providers.tf` uses a `profile = "terraform"` and points at `C:\Users\your_user\.aws\credentials` in the example — update this to match your environment.
- An SSH keypair: `key_name` is created from the local public key `C:\Users\your_user\.ssh\key_name.pub`.

Ensure your AWS credentials and key files are available locally and not committed to version control.

## Quick start
1. Use your own ip_address and keypair name and path in the main.tf file

2. Optionally set the `host_os` variable and AWS_REGION so the repo selects the correct SSH template & region:

```bash
terraform plan -var 'host_os=windows'    # or 'linux'
```

3. Initialize the directory:

```bash
terraform init
```

4. Preview changes and apply:

```bash
terraform plan -out=tfplan
terraform apply "tfplan"
```

5. After apply completes, get the instance public IP (also available as `dev_node_ip` output):

```bash
terraform output dev_node_ip
```

Note: the `local-exec` provisioner in `main.tf` renders an SSH config file on the machine running Terraform using the appropriate template; it does not run commands on the remote instance. The template uses variables such as `hostname` (the instance public IP) and `identityfile` (local private key path).

---

## Important notes & best practices

- Credentials and secrets: Never commit private keys or AWS credentials to the repository. Use environment variables or a secure remote backend for state.
- Remote state: Configure a remote backend (S3 + DynamoDB locking) for team-safe state management. Example backend snippet:

```hcl
terraform {
  backend "s3" {
    bucket = "your-terraform-state-bucket"
    key    = "project/dev/terraform.tfstate"
    region = "eu-central-1"
    dynamodb_table = "terraform-locks"
    encrypt = true
  }
}
```

- Security groups: The example uses a single CIDR for ingress. Replace this with your public IP `/32` and restrict to the specific port you need (e.g., TCP 22 for SSH). Avoid using `0.0.0.0/0` for SSH in production.
- Use `user_data`/cloud-init or a configuration management tool (Ansible, Chef) instead of `provisioner` blocks when possible — provisioners are a last resort and run from the machine executing Terraform (local-exec) or the remote resource (remote-exec), which may be less reliable.
- Key management: Keep your private key (e.g. `key_name`) locally and protect it with proper filesystem permissions. The repo references `key_name.pub` for `aws_key_pair` — Terraform uploads the public key to EC2.
- Immutable infrastructure: Prefer baking configuration into AMIs or using automated configuration tools rather than ad-hoc provisioning during `apply`.

---

## Common troubleshooting

- SSH connection timed out
  - Confirm instance has a Public IP: `terraform output dev_node_ip` or `aws ec2 describe-instances ...`.
  - Verify Security Group inbound rules allow TCP port 22 from your *public* IP (not your LAN/private IP). Check in Console or via `aws ec2 describe-security-groups`.
  - Ensure the subnet has a route `0.0.0.0/0` → Internet Gateway and the instance has a public IP (this repo sets `map_public_ip_on_launch = true` on the subnet and creates an IGW + route).
  - Check local network/ISP for outbound port 22 blocking, or try `Test-NetConnection -ComputerName <ip> -Port 22` on Windows.

- Terraform errors about `provisioner` blocks
  - `provisioner` is only valid inside resource blocks that support provisioners. If you get "Blocks of type 'provisioner' are not expected here" ensure the block is inside a resource (for example, `aws_instance`) and not misplaced inside other resources.

- Incorrect credential file path or provider errors
  - On Windows ensure backslashes are escaped in Terraform strings or use forward slashes. Example: `shared_credentials_files = ["C:/Users/You/.aws/credentials"]` or `"C:\\Users\\You\\.aws\\credentials"`.

---

## What to avoid

- Do not commit private keys, `terraform.tfstate`, or credential files to version control.
- Avoid open SSH security group rules (`0.0.0.0/0`) unless strictly required and understood.
- Avoid heavy provisioning logic in `provisioner` blocks that cannot be retried or are not idempotent.

---


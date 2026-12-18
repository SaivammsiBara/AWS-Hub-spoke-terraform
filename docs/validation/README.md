# AWS Hub-and-Spoke — Validation Documentation

This directory contains the deployment evidence, connectivity test results, and validation records for the AWS Multi-VPC Hub-and-Spoke Terraform project.

## Documentation Index

| Document | Description |
|---|---|
| [Testing and Validation Report](./TESTING-AND-VALIDATION.md) | Overall project architecture, validation summary, security observations, limitations, and conclusion. |
| [Connectivity Test Results](./CONNECTIVITY-TEST-RESULTS.md) | Detailed evidence for eight ICMP connectivity tests, including commands, terminal outputs, and results. |
| [Deployment and Cleanup](./DEPLOYMENT-AND-CLEANUP.md) | Terraform deployment evidence, AWS resource inventory, Transit Gateway routing, Security Groups, Flow Logs, and cleanup verification. |

## Project Overview

The project implements a multi-VPC hub-and-spoke network architecture using AWS Transit Gateway and Terraform.

| Component | Configuration |
|---|---|
| AWS Region | `ap-south-1` |
| Production VPC | `10.0.0.0/16` |
| Development VPC | `10.1.0.0/16` |
| Shared Services VPC | `10.2.0.0/16` |
| Private Subnets | 6 across 2 Availability Zones |
| EC2 Instances | 6 |
| Transit Gateway | 1 |
| EC2 Instance Connect Endpoints | 3 |
| Flow Logs | VPC and Transit Gateway |

## Validation Scope

The project validation covers:

- Terraform formatting (`terraform fmt`) and configuration validation (`terraform validate`).
- VPC and private subnet deployment.
- Transit Gateway attachments and route-table configuration.
- EC2 instance deployment across all three VPCs.
- Private instance access through EC2 Instance Connect Endpoints.
- Same-VPC connectivity testing.
- Connectivity between Production and Shared Services.
- Connectivity between Development and Shared Services.
- Production-to-Development isolation testing.
- VPC and Transit Gateway Flow Logs.
- Security Group configuration and EC2 IMDSv2 enforcement (`HttpTokens=required`).

## Key Validation Outcome

The captured ICMP tests demonstrate:

- Successful communication between instances within the same VPC.
- Successful communication between Production and Shared Services.
- Successful communication between Development and Shared Services.
- Failed ICMP communication between Production and Development in both directions.

Refer to [Connectivity Test Results](./CONNECTIVITY-TEST-RESULTS.md) for the commands and captured terminal evidence.

## Important Limitations

- Connectivity validation uses ICMP ping tests. It does not prove isolation for every TCP or UDP application protocol.
- The Transit Gateway Flow Log format used in this project does not include ACCEPT or REJECT fields.

## Cleanup Status

The project infrastructure has been successfully destroyed.

- Terraform destroy: 79 resources destroyed.
- Terraform state: Empty.
- AWS Console verification: Completed.
- Project-related Elastic Network Interfaces: None remaining.

See [Deployment and Cleanup](./DEPLOYMENT-AND-CLEANUP.md) for the detailed destruction record.


## Screenshot Evidence

Screenshots from the December 18, 2026 deployment are organized here:

| Category | Evidence |
|---|---|
| VPC Network | [VPCs, private subnets, and route tables](../screenshots/current-deployment-2026-12-18/01-vpc-network/) |
| Transit Gateway | [Attachments and Transit Gateway route tables](../screenshots/current-deployment-2026-12-18/02-transit-gateway/) |
| EC2 and Security Groups | [EC2 instances, EICE endpoints, and Security Groups](../screenshots/current-deployment-2026-12-18/03-ec2-and-security-groups/) |
| CloudWatch Flow Logs | [VPC Flow Logs configuration](../screenshots/current-deployment-2026-12-18/04-cloudwatch-flow-logs/) |

Connectivity test results and Terraform deployment evidence are documented in their respective Markdown reports.

## Project Note

This is a hands-on AWS networking and Terraform demonstration project. The documentation records the implemented configuration and the validation evidence collected during testing. It should not be interpreted as a production enterprise deployment.

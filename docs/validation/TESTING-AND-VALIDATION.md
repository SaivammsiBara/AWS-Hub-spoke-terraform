# Testing and Validation Report

## 1. Project Information

| Item | Details |
|---|---|
| Project | AWS Multi-VPC Hub-and-Spoke Network Architecture |
| Cloud Provider | Amazon Web Services |
| AWS Region | `ap-south-1` (Mumbai) |
| Infrastructure as Code | Terraform |
| Validation Date | December 17, 2026 |
| Architecture | Three-VPC Hub-and-Spoke |

## 2. Infrastructure Overview

The deployed environment consisted of:

- Three VPCs: Production, Development and Shared Services.
- Six private subnets distributed across two Availability Zones.
- Six private EC2 instances.
- One AWS Transit Gateway.
- Three Transit Gateway VPC attachments.
- Three dedicated Transit Gateway route tables.
- Three EC2 Instance Connect Endpoints.
- VPC Flow Logs for all three VPCs.
- Transit Gateway Flow Logs.
- CloudWatch log groups for centralized Flow Log storage.

### VPC CIDR Allocation

| VPC | CIDR |
|---|---|
| Production | `10.0.0.0/16` |
| Development | `10.1.0.0/16` |
| Shared Services | `10.2.0.0/16` |

No public subnets, Internet Gateway or NAT Gateway were configured.

## 3. Terraform Configuration Validation

Terraform configuration was checked using:

```bash
terraform fmt -check -recursive
terraform validate
```

TFLint was also used to inspect the Terraform configuration.

**Result:** Formatting, configuration validation and linting checks were performed during project development.

These checks validate the Terraform configuration; they do not independently prove that deployed AWS resources are functioning correctly.

## 4. Transit Gateway Route Validation

The Transit Gateway used three dedicated route tables.

| TGW Route Table | Destination CIDR | Target |
|---|---|---|
| Production | `10.2.0.0/16` | Shared Services attachment |
| Development | `10.2.0.0/16` | Shared Services attachment |
| Shared Services | `10.0.0.0/16` | Production attachment |
| Shared Services | `10.1.0.0/16` | Development attachment |

The following were inspected using AWS CLI:

- Transit Gateway route-table entries.
- Transit Gateway route-table associations.
- VPC route tables.
- Static route destinations and attachment targets.

**Result:** The deployed routing configuration matched the intended hub-and-spoke design. Production and Development had routes to Shared Services, while neither spoke had a direct route to the other.

## 5. Network Connectivity Testing

ICMP connectivity was tested between private EC2 instances.

| Source | Destination | Result |
|---|---|---|
| Production | Shared Services | Successful |
| Development | Shared Services | Successful |
| Shared Services | Production | Successful |
| Shared Services | Development | Successful |
| Production | Development | No ICMP replies |
| Development | Production | No ICMP replies |

Successful spoke-to-shared tests returned ICMP replies. Production-to-Development and Development-to-Production tests returned no replies.

**Interpretation:** The observed results were consistent with the intended network segmentation.

These tests establish ICMP behavior for the tested instance pairs. They do not prove that every TCP or UDP protocol is blocked between Production and Development.

## 6. Private EC2 Access Validation

EC2 Instance Connect Endpoints were deployed in all three VPCs.

Private EC2 instances were accessed successfully through the AWS Console using EC2 Instance Connect Endpoint connectivity.

Verified characteristics:

- EC2 instances had no public IPv4 addresses.
- SSH ingress was restricted to the corresponding EICE security group.
- No public SSH ingress rule was configured.

**Result:** Private administrative access through EICE was successfully tested.

## 7. Security Validation

The following security properties were inspected using AWS CLI.

| Security Check | Observed Result |
|---|---|
| Public IPv4 addresses | None on all six EC2 instances |
| IMDSv2 | Required on all six EC2 instances |
| Root EBS encryption | Enabled on all six root volumes |
| SSH ingress | Restricted through EICE security-group references |
| Production-Development routing | No direct VPC routes configured |

**Result:** All six instances met the inspected IMDSv2, public-IP and root-volume encryption checks.

Note: Security groups also had broad outbound rules (`0.0.0.0/0`). This is a potential hardening improvement and should not be described as a fully least-privilege egress configuration.

## 8. VPC and Transit Gateway Flow Logs

Flow Logs were configured for:

- Production VPC.
- Development VPC.
- Shared Services VPC.
- Transit Gateway.

CloudWatch delivery status was inspected for all four Flow Logs.

**Observed result:** All four Flow Logs reported successful delivery status.

CloudWatch Logs Insights queries were used to inspect actual traffic records.

Observed records included:

- Production-to-Shared Services traffic.
- Shared Services-to-Production traffic.
- Development-to-Shared Services traffic.
- Shared Services-to-Development traffic.

VPC Flow Logs showed `ACCEPT OK` records for observed successful paths.

No matching Production-to-Development records were found in the queried test window.

Transit Gateway Flow Logs showed observed spoke-to-shared traffic with zero recorded `packets-lost-no-route` and `packets-lost-blackhole` values.

**Limitation:** The absence of matching Production-to-Development records does not independently prove a Transit Gateway packet drop. The temporary route experiment was not completed, so a TGW-level no-route drop was not demonstrated.

## 9. Tests Not Completed

The following tests were not completed and are not claimed as successful:

- AWS Reachability Analyzer analysis.
- A controlled temporary-route experiment generating TGW no-route packet-loss evidence.
- Comprehensive TCP and UDP connectivity testing across all network paths.

These remain possible future validation improvements.

## 10. Infrastructure Destruction and Cleanup

### Historical Cleanup — December 17, 2026

Following the previous validation run, the infrastructure was removed using:

```bash
terraform destroy
```

Terraform reported:

```text
Plan: 0 to add, 0 to change, 79 to destroy.
Destroy complete! Resources: 79 destroyed.
```

The previous cleanup verification recorded the following results:

| Verification | Historical Result |
|---|---|
| Terraform state list | Empty |
| Six EC2 instances | All terminated |
| Transit Gateway | Deleted |
| Project VPCs | No matching VPCs returned |

**Historical result:** The December 17 deployment was successfully destroyed, according to the recorded Terraform and AWS CLI verification.

### Subsequent Deployment — December 18, 2026

The infrastructure was deployed again for a fresh validation and practice run.

The latest deployment evidence is documented separately in [Deployment and Cleanup](./DEPLOYMENT-AND-CLEANUP.md).

The December 18 deployment was successfully destroyed. Terraform confirmed that 79 resources were destroyed, the Terraform state was empty, and manual AWS Console verification confirmed removal of the project-related infrastructure. See [Deployment and Cleanup](./DEPLOYMENT-AND-CLEANUP.md), Section 11, for the recorded evidence.

AWS billing should be reviewed after cleanup for delayed usage entries and any unrelated resources.


## 11. Overall Conclusion

The project successfully implemented and validated a Terraform-managed AWS multi-VPC hub-and-spoke network.

The deployment demonstrated:

- Multi-VPC networking.
- Transit Gateway routing and route-table segmentation.
- Private EC2 workload deployment.
- Private administrative access through EC2 Instance Connect Endpoints.
- Security controls including IMDSv2 enforcement and encrypted root EBS volumes.
- VPC and Transit Gateway Flow Logs with CloudWatch integration.
- Infrastructure provisioning and cleanup using Terraform.

The validation results demonstrate practical implementation of AWS networking,
infrastructure as code, security controls and network monitoring.

The documented limitations distinguish verified behavior from tests that were not completed. The December 17 deployment was destroyed after its validation run. The subsequent December 18 deployment was also successfully destroyed after additional testing and practice. Terraform and AWS-side cleanup verification are documented in [Deployment and Cleanup](./DEPLOYMENT-AND-CLEANUP.md), Section 11.

This project is intended as a demonstration of hands-on AWS and Terraform
skills, not a claim of production enterprise deployment experience.

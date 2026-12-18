# AWS Multi-VPC Hub-and-Spoke Network Architecture

A Terraform-based AWS networking project implementing a multi-VPC hub-and-spoke architecture using AWS Transit Gateway, centralized Shared Services connectivity, controlled network segmentation, private EC2 access, VPC Flow Logs, and Transit Gateway Flow Logs.

## 1. Project Overview

This project demonstrates how to design and deploy a multi-VPC network architecture on AWS using Terraform.

The infrastructure consists of three VPCs connected through a central AWS Transit Gateway:

- **Production VPC** — hosts production workloads.
- **Development VPC** — hosts development workloads.
- **Shared Services VPC** — acts as the central communication hub between the two spoke VPCs.

The architecture allows Production and Development to communicate with Shared Services while restricting direct Production-to-Development routing through dedicated Transit Gateway route tables.

The infrastructure is defined using a reusable Terraform network module, instantiated for each VPC. Environment-specific resources and configuration are maintained in the `environments/dev` directory.

**Validation documentation:** See [`docs/validation/README.md`](docs/validation/README.md) for the validation reports, connectivity test results, deployment records, cleanup status, and supporting screenshots.

## 2. Architecture

### Network Topology

```mermaid
flowchart TB
    subgraph AWS["AWS Region: ap-south-1"]
        TGW["AWS Transit Gateway"]

        subgraph PROD["Production VPC | 10.0.0.0/16"]
            PA["Private Subnet - AZ A"]
            PB["Private Subnet - AZ B"]
            PE["Private EC2 Workloads"]
            EICE1["EC2 Instance Connect Endpoint"]
            PA --> PE
            PB --> PE
            EICE1 -. Private access .-> PE
        end

        subgraph DEV["Development VPC | 10.1.0.0/16"]
            DA["Private Subnet - AZ A"]
            DB["Private Subnet - AZ B"]
            DE["Private EC2 Workloads"]
            EICE2["EC2 Instance Connect Endpoint"]
            DA --> DE
            DB --> DE
            EICE2 -. Private access .-> DE
        end

        subgraph SHARED["Shared Services VPC | 10.2.0.0/16"]
            SA["Private Subnet - AZ A"]
            SB["Private Subnet - AZ B"]
            SE["Private EC2 Workloads"]
            EICE3["EC2 Instance Connect Endpoint"]
            SA --> SE
            SB --> SE
            EICE3 -. Private access .-> SE
        end

        PROD <-->|VPC Attachment| TGW
        DEV <-->|VPC Attachment| TGW
        SHARED <-->|VPC Attachment| TGW

        subgraph ROUTING["Dedicated Transit Gateway Route Tables"]
            PRT["Production Route Table"]
            DRT["Development Route Table"]
            SRT["Shared Services Route Table"]
        end

        TGW --- PRT
        TGW --- DRT
        TGW --- SRT

        subgraph MON["Centralized Monitoring"]
            FL["VPC Flow Logs and TGW Flow Logs"]
            CW["Amazon CloudWatch Logs"]
            FL --> CW
        end

        PROD -.-> FL
        DEV -.-> FL
        SHARED -.-> FL
    end

    POLICY["Routing Policy:<br/>Production ↔ Shared Services<br/>Development ↔ Shared Services<br/>No direct Production ↔ Development route"]
    TGW --- POLICY
```

### VPC Design

| VPC | CIDR Block | Purpose |
|---|---|---|
| Production | `10.0.0.0/16` | Production workloads |
| Development | `10.1.0.0/16` | Development workloads |
| Shared Services | `10.2.0.0/16` | Shared network services |

Each VPC contains two private subnets distributed across two Availability Zones.

| Component | Configuration |
|---|---|
| Total VPCs | 3 |
| Private subnets | 6 |
| Availability Zones | 2 |
| EC2 instances | 6 |
| Public subnets | None |
| Internet Gateway | Not configured |
| NAT Gateway | Not configured |
| Public IP assignment | Disabled for EC2 instances |

The six EC2 instances are defined through Terraform using `for_each`.

## 3. Transit Gateway Architecture

AWS Transit Gateway acts as the central routing hub connecting the three VPCs.

### Transit Gateway Components

- One AWS Transit Gateway.
- Three VPC attachments.
- Three dedicated Transit Gateway route tables.
- Explicit route table associations.
- Static routes for controlled inter-VPC connectivity.
- Default route table association and propagation disabled.

### Routing Strategy

| TGW Route Table | Destination | Target |
|---|---|---|
| Production | `10.2.0.0/16` | Shared Services attachment |
| Development | `10.2.0.0/16` | Shared Services attachment |
| Shared Services | `10.0.0.0/16` | Production attachment |
| Shared Services | `10.1.0.0/16` | Development attachment |

### Network Segmentation

The intended routing model is:

- Production ↔ Shared Services: Routed connectivity.
- Development ↔ Shared Services: Routed connectivity.
- Production ↔ Development: No direct Transit Gateway routes.

Separate Transit Gateway route tables and explicit route management implement this routing design.

Actual traffic permissions also depend on VPC route tables, security groups, network ACLs, and destination services.

## 4. Private EC2 Access

The infrastructure contains six EC2 instances deployed in private subnets without public IP addresses.

AWS EC2 Instance Connect Endpoints (EICE) provide private SSH connectivity to the instances.

### Implementation

- Three EC2 Instance Connect Endpoints.
- One endpoint per VPC.
- Dedicated security groups for endpoint access.
- SSH ingress restricted through security-group references.
- No public SSH ingress rules.
- Private EC2 workloads across all three VPCs.

This approach allows administrative access without exposing the EC2 instances directly to the public internet.

## 5. Security Design

Security controls are implemented using AWS security groups and network segmentation.

Key controls include:

- Separate security groups for EC2 instances in each VPC.
- Dedicated security groups for EC2 Instance Connect Endpoints.
- SSH access restricted through security-group references.
- ICMP rules configured for intended internal connectivity testing.
- Default security group rules emptied by the network module.
- No public IP assignment to EC2 instances.
- No direct Production-to-Development routing.
- IMDSv2 enforced on EC2 instances.

Security groups are stateful and control permitted traffic at the instance level.

## 6. Network Monitoring

The Terraform configuration defines VPC Flow Logs for all three VPCs and Transit Gateway Flow Logs for the central routing hub.

### Monitoring Components

- VPC Flow Logs for Production.
- VPC Flow Logs for Development.
- VPC Flow Logs for Shared Services.
- Transit Gateway Flow Logs.
- Amazon CloudWatch Logs for log storage and inspection.
- IAM publishing role and associated permissions.
- Seven-day log retention.

Flow Logs provide visibility into network traffic and help investigate connectivity issues, inspect traffic patterns, and troubleshoot routing behavior.

**Important limitation:** The Transit Gateway Flow Log format used in this project records packet-loss fields but does not include ACCEPT or REJECT fields. Therefore, missing records alone cannot establish that traffic was rejected.

## 7. AWS Services Used

| AWS Service | Purpose |
|---|---|
| Amazon VPC | Network isolation |
| Private Subnets | Host private workloads |
| AWS Transit Gateway | Central network connectivity |
| Amazon EC2 | Compute workloads |
| EC2 Instance Connect Endpoint | Private instance access |
| Security Groups | Instance-level traffic control |
| VPC Flow Logs | Network traffic monitoring |
| Amazon CloudWatch Logs | Flow Log storage and visibility |
| AWS IAM | Flow Logs publishing role and permissions |

## 8. Technology Stack

- Amazon Web Services (AWS)
- Terraform
- HashiCorp Configuration Language (HCL)
- Linux / Ubuntu
- Git
- GitHub

## 9. Repository Structure

```text
aws-hub-spoke-terraform-updated/
├── .gitignore
├── LICENSE
├── README.md
├── docs/
│   ├── screenshots/
│   │   └── current-deployment-2026-12-18/
│   │       ├── 01-vpc-network/
│   │       │   ├── Development-Private -1.png
│   │       │   ├── Development-Private-2.png
│   │       │   ├── Development-RT.png
│   │       │   ├── Development VPC.png
│   │       │   ├── Production-Private-1.png
│   │       │   ├── Production-Private-2.png
│   │       │   ├── Production-RT.png
│   │       │   ├── Production-VPC.png
│   │       │   ├── Shared-Services-private -1 subnet.png
│   │       │   ├── Shared-Services-private -2 subnet.png
│   │       │   ├── Shared-services-RT.png
│   │       │   └── Shared-Services-VPC.png
│   │       ├── 02-transit-gateway/
│   │       │   ├── Development-TGW-Attachment.png
│   │       │   ├── Development TGW route table — details.png
│   │       │   ├── Development-TGW-RT-Routes.png
│   │       │   ├── Production-TGW-Attachment.png
│   │       │   ├── Production TGW route table — details.png
│   │       │   ├── Production TGW route table — Routes.png
│   │       │   ├── Shared-Services-TGW-Attachment.png
│   │       │   ├── Shared Services TGW route table — detail.png
│   │       │   └── Shared services-TGW route table — Routes.png
│   │       ├── 03-ec2-and-security-groups/
│   │       │   ├── EC2 Instance Connect Endpoints.png
│   │       │   ├── Hub-spoke Instances.png
│   │       │   └── Hub-spoke Security-Groups.png
│   │       └── 04-cloudwatch-flow-logs/
│   │           ├── Development-VPC-Flow-Logs.png
│   │           ├── Production-VPC-Flow-Logs.png
│   │           └── Shared-Services-VPC-Flow-Logs.png
│   └── validation/
│       ├── README.md
│       ├── TESTING-AND-VALIDATION.md
│       ├── CONNECTIVITY-TEST-RESULTS.md
│       └── DEPLOYMENT-AND-CLEANUP.md
├── environments/
│   └── dev/
│       ├── .terraform.lock.hcl
│       ├── attachments.tf
│       ├── ec2-instances.tf
│       ├── eice-endpoints.tf
│       ├── eice-security-groups.tf
│       ├── main.tf
│       ├── providers.tf
│       ├── security-groups.tf
│       ├── ssh-ingress-rules.tf
│       ├── tgw-associations.tf
│       ├── tgw-route-tables.tf
│       ├── tgw-routes.tf
│       ├── transit-gateway.tf
│       ├── variables.tf
│       ├── vpc-flow-logs.tf
│       └── vpc-tgw-routes.tf
└── modules/
    └── network/
        ├── main.tf
        ├── outputs.tf
        ├── variables.tf
        └── versions.tf
```

**Excluded intentionally:** Terraform state files, state backups, saved plan files, and `.terraform/` provider/module runtime directories. These are local runtime artifacts and should not be committed.

Terraform state files, generated plans, provider working directories, and local credentials are runtime or sensitive artifacts and are intentionally excluded from this source-code structure.

Terraform state files, generated plans, and provider working directories are runtime artifacts and are intentionally excluded from this source-code structure.

## 10. Deployment Instructions

### Prerequisites

- An AWS account.
- AWS CLI configured with appropriate credentials.
- Terraform CLI version 1.5.0 or later.
- Appropriate IAM permissions to provision the required AWS resources.

### Configuration Inputs

The environment exposes the following Terraform variables:

| Variable | Default | Purpose |
|---|---|---|
| `region` | `ap-south-1` | AWS deployment region |
| `instance_type` | `t3.micro` | EC2 validation instance size |
| `project_tag` | `Hub-and-Spoke` | Common project tag |

Override defaults using `-var` arguments or a `terraform.tfvars` file.

### Important State Migration Note

This revision changes Terraform resource addresses by using a reusable network module for the three VPCs and managing VPC route tables within that module.

If an older Terraform state file exists, do not apply the revised configuration against it without reviewing the state migration.

Back up the state and either destroy the old deployment using its original configuration or implement and review appropriate `moved` blocks or state moves.

### Initialize Terraform

Run from the repository root:

```bash
cd environments/dev
terraform init
```

### Format Configuration

Run from the repository root:

```bash
terraform fmt -check -recursive
```

To apply formatting:

```bash
terraform fmt -recursive
```

### Validate Configuration

From the environment directory:

```bash
cd environments/dev
terraform validate
```

### Review Infrastructure Plan

```bash
terraform plan
```

### Deploy Infrastructure

After reviewing the plan and checking the expected AWS costs:

```bash
terraform apply
```

Review all proposed resource changes before approving deployment.

### Destroy Infrastructure

After completing testing:

```bash
terraform destroy
```

Review all proposed resource changes before approving destruction.

## 11. Testing and Validation

The infrastructure was tested through Terraform validation, AWS resource inspection, private instance access, ICMP connectivity tests, Transit Gateway route inspection, and CloudWatch Flow Logs.

### Connectivity Test Summary

Eight ICMP tests were performed.

| Test | Source | Destination | Result |
|---|---|---|---|
| T01 | Development EC2-1 | Development EC2-2 | PASS |
| T02 | Production EC2-1 | Production EC2-2 | PASS |
| T03 | Production EC2-1 | Shared Services EC2-1 | PASS |
| T04 | Shared Services EC2-1 | Production EC2-1 | PASS |
| T05 | Development EC2-1 | Shared Services EC2-1 | PASS |
| T06 | Shared Services EC2-1 | Development EC2-1 | PASS |
| T07 | Production EC2-1 | Development EC2-1 | BLOCKED |
| T08 | Development EC2-1 | Production EC2-1 | BLOCKED |

### Validation Outcomes

- Same-VPC ICMP communication succeeded in both Production and Development.
- Production and Shared Services ICMP communication succeeded in both directions.
- Development and Shared Services ICMP communication succeeded in both directions.
- Production-to-Development ICMP communication failed in both directions.
- VPC Flow Logs were configured and verified.
- Transit Gateway Flow Logs were configured and inspected.
- Private EC2 access through EC2 Instance Connect Endpoints was tested.

The results demonstrate the intended behavior for the tested ICMP paths. They do not prove that every TCP or UDP application protocol is blocked between Production and Development.

For detailed commands, terminal outputs, and results, see [`CONNECTIVITY-TEST-RESULTS.md`](docs/validation/CONNECTIVITY-TEST-RESULTS.md).

For the full validation methodology and limitations, see [`TESTING-AND-VALIDATION.md`](docs/validation/TESTING-AND-VALIDATION.md).

## 12. Project Evidence

Screenshots from the December 18, 2026 deployment are organized into four categories.

### 12.1 VPC Network

Evidence covering the three VPCs, six private subnets, and VPC route tables.

[View VPC Network Screenshots](docs/screenshots/current-deployment-2026-12-18/01-vpc-network/)

### 12.2 Transit Gateway Architecture

Evidence covering Transit Gateway attachments, dedicated route tables, associations, and routing entries.

[View Transit Gateway Screenshots](docs/screenshots/current-deployment-2026-12-18/02-transit-gateway/)

### 12.3 EC2 and Security Groups

Evidence covering EC2 instances, EC2 Instance Connect Endpoints, and security group configuration.

[View EC2 and Security Group Screenshots](docs/screenshots/current-deployment-2026-12-18/03-ec2-and-security-groups/)

### 12.4 CloudWatch Flow Logs

Evidence covering VPC Flow Logs configuration for Production, Development, and Shared Services VPCs.

[View CloudWatch Flow Logs Screenshots](docs/screenshots/current-deployment-2026-12-18/04-cloudwatch-flow-logs/)

### 12.5 Additional Validation Evidence

Connectivity test commands, Terraform deployment records, security validation, and cleanup records are documented in Markdown.

- [Connectivity Test Results](docs/validation/CONNECTIVITY-TEST-RESULTS.md)
- [Testing and Validation Report](docs/validation/TESTING-AND-VALIDATION.md)
- [Deployment and Cleanup Report](docs/validation/DEPLOYMENT-AND-CLEANUP.md)

See the [Validation Documentation Index](docs/validation/README.md) for the complete documentation structure.

## 13. Cost Considerations

AWS networking resources can generate charges even when workloads are idle.

Resources requiring particular cost attention include:

- Transit Gateway and attachment processing.
- EC2 Instance Connect Endpoints.
- EC2 instances.
- VPC Flow Logs and CloudWatch log ingestion and storage.

Review AWS pricing for the selected region before deployment. Remove unused resources when they are no longer required and verify the AWS account after cleanup.

## 14. Infrastructure Cleanup

### Historical Cleanup — December 17, 2026

The previous deployment was destroyed using Terraform.

- 79 resources destroyed.
- Terraform state was verified empty.
- All six EC2 instances were verified as terminated.
- Transit Gateway was verified as deleted.
- Project VPCs were verified as absent in the deployment region.

### Subsequent Deployment — December 18, 2026

A new deployment was created for additional validation and hands-on practice.

- Terraform deployment completed.
- Six EC2 instances deployed across three VPCs.
- Transit Gateway connectivity and routing configured.
- VPC Flow Logs and Transit Gateway Flow Logs configured.
- Connectivity tests completed.

### Final Cleanup — December 18, 2026

The subsequent deployment was successfully destroyed using Terraform.

- Destroy plan reviewed: 79 resources scheduled for destruction.
- Terraform destroy completed: 79 resources destroyed.
- Terraform state verified empty.
- AWS Management Console manually inspected in `ap-south-1`.
- Project VPCs, EC2 instances, Transit Gateway, attachments, EICE endpoints, Flow Logs, CloudWatch log groups, and project-specific IAM resources verified as deleted.
- No project-related Elastic Network Interfaces remained.

**Final cleanup status: Completed.**

Refer to [`DEPLOYMENT-AND-CLEANUP.md`](docs/validation/DEPLOYMENT-AND-CLEANUP.md) for the detailed deployment inventory and post-destroy verification record.

## 15. Future Enhancements

Potential improvements include:

- Reusable Terraform modules for additional infrastructure components.
- Remote Terraform state management using Amazon S3 and state locking.
- Automated infrastructure deployment using GitHub Actions.
- GitHub Actions authentication using AWS IAM OIDC.
- Automated infrastructure cost monitoring and FinOps controls.
- Expanded observability and security monitoring.
- Additional protocol-level connectivity and isolation testing.
- AWS Reachability Analyzer validation.

## 16. License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.

## 17. Author

**Bara Bawdri Saivammsi**

Aspiring Cloud Engineer | AWS | Terraform | Linux

**Project:** AWS Multi-VPC Hub-and-Spoke Network Architecture

**Cloud Platform:** Amazon Web Services (AWS)

**Infrastructure as Code:** Terraform

**GitHub:** [SaivammsiBara](https://github.com/SaivammsiBara)

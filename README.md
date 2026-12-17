# AWS Multi-VPC Hub-and-Spoke Network Architecture

A Terraform-based AWS networking project implementing a multi-VPC
hub-and-spoke architecture using AWS Transit Gateway, centralized Shared
Services connectivity, controlled network segmentation, private EC2
access, VPC Flow Logs, and Transit Gateway Flow Logs.

## 1. Project Overview

This project uses Terraform to define an AWS multi-VPC network
architecture consisting of three VPCs connected through a central AWS
Transit Gateway.

The architecture follows a hub-and-spoke model in which Production and
Development VPCs communicate with a central Shared Services VPC, while
direct Production-to-Development communication is restricted through
explicit routing controls.

The infrastructure is defined using a reusable Terraform network module
called once for each VPC, with environment-specific configuration kept in
the dev root module.

## 2. Architecture

### Network Topology

``` mermaid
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
            PRT["Production RT"]
            DRT["Development RT"]
            SRT["Shared Services RT"]
        end

        TGW --- PRT
        TGW --- DRT
        TGW --- SRT

        subgraph MON["Centralized Monitoring"]
            FL["VPC Flow Logs - Three VPCs + TGW Flow Logs"]
            CW["Amazon CloudWatch Logs"]
            FL --> CW
        end

        PROD -.-> FL
        DEV -.-> FL
        SHARED -.-> FL
    end

    POLICY["Routing policy:<br/>Production ↔ Shared Services<br/>Development ↔ Shared Services<br/>No direct Production ↔ Development route"]
    TGW --- POLICY
```

### VPC Design
| VPC | CIDR Block | Purpose |
|---|---|---|
| Production | `10.0.0.0/16` | Production workloads |
| Development | `10.1.0.0/16` | Development workloads |
| Shared Services | `10.2.0.0/16` | Shared network services |

Each VPC is designed with two private subnets distributed across two
Availability Zones.

-   Total VPCs: 3
-   Total private subnets: 6
-   Availability Zones: 2
-   Public subnets: None
-   Internet Gateway: Not configured
-   NAT Gateway: Not configured

The Terraform configuration defines six EC2 instances without public IP
addresses. The instances are created from a map using `for_each`.

## 3. Transit-Gateway Architecture

AWS Transit Gateway acts as the central routing hub connecting the three
VPCs.

### Transit-Gateway Components

-   One AWS Transit Gateway.
-   Three VPC attachments.
-   Three dedicated Transit Gateway route tables.
-   Explicit route table associations.
-   Static routes for controlled inter-VPC connectivity.
-   Default route table association and propagation disabled.

### Routing Strategy
| TGW Route Table | Destination | Target |
|---|---|---|
| Production | `10.2.0.0/16` | Shared Services attachment |
| Development | `10.2.0.0/16` | Shared Services attachment |
| Shared Services | `10.0.0.0/16` | Production attachment |
| Shared Services | `10.1.0.0/16` | Development attachment |

### Network Segmentation

The routing design defines the following connectivity model:

-   Production → Shared Services: Allowed by routing design.
-   Development → Shared Services: Allowed by routing design.
-   Shared Services → Production: Allowed by routing design.
-   Shared Services → Development: Allowed by routing design.
-   Production ↔ Development: No direct routes configured.

Separate Transit Gateway route tables and explicit route management
implement the intended routing segmentation.

Actual traffic permissions also depend on VPC route tables, security
groups, network ACLs, and destination services.

## 4. Private EC2 Access

The Terraform configuration defines six EC2 instances in private subnets
without public IP addresses. The instances are created from a map using `for_each`.

AWS EC2 Instance Connect Endpoints (EICE) are defined to provide private
connectivity to the instances.

### Implementation

-   Three EC2 Instance Connect Endpoints.
-   One endpoint per VPC.
-   Dedicated security groups for endpoint access.
-   SSH ingress restricted to the corresponding endpoint security group.
-   No public SSH ingress rules.

This design avoids exposing EC2 instances directly to the public
internet.

## 5. Security Design

Security controls are defined using AWS security groups and network
segmentation.

Key controls include:

-   Separate security groups for EC2 instances in each VPC.
-   Dedicated security groups for EC2 Instance Connect Endpoints.
-   SSH access restricted through security-group references.
-   ICMP rules configured for intended internal connectivity testing.
-   Default security group rules emptied by the network module.
-   No public IP assignment to EC2 instances.
-   No direct Production-to-Development routing.

Security groups are stateful. Their rules control which traffic is
permitted at the instance level.

## 6. Network Monitoring

The Terraform configuration defines VPC Flow Logs for all three VPCs and Transit Gateway Flow Logs for the central hub.

### Monitoring Components

-   VPC Flow Logs for each VPC.
-   Transit Gateway Flow Logs for the central routing hub.
-   Separate CloudWatch log groups for VPC and Transit Gateway Flow Logs.
-   A shared IAM publishing role scoped to the project log groups.
-   Seven-day log retention.

Flow Logs provide visibility into network traffic and can help
investigate connectivity issues, identify rejected traffic, and
understand network communication patterns.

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
| AWS IAM | Flow Logs publishing role, trust policy and CloudWatch permissions |

## 8. Technology Stack

-   Amazon Web Services (AWS)
-   Terraform
-   HashiCorp Configuration Language (HCL)
-   Linux / Ubuntu
-   Git
-   GitHub
-   TFLint

## 9. Repository Structure

```text
AWS-Hub-spoke-terraform/
├── .github/
│   └── workflows/
│       └── terraform-validation.yml
├── docs/
│   ├── screenshots/
│   │   ├── 01-VPC-Network/
│   │   ├── 02-Transit-Gateway/
│   │   ├── 03-EC2-and-Security-Groups/
│   │   └── 04-CloudWatch-Flow-Logs/
│   └── validation/
│       └── README.md
├── environments/
│   └── dev/
│       ├── main.tf
│       ├── variables.tf
│       ├── providers.tf
│       ├── attachments.tf
│       ├── ec2-instances.tf
│       ├── eice-endpoints.tf
│       ├── eice-security-groups.tf
│       ├── security-groups.tf
│       ├── ssh-ingress-rules.tf
│       ├── transit-gateway.tf
│       ├── tgw-associations.tf
│       ├── tgw-route-tables.tf
│       ├── tgw-routes.tf
│       ├── vpc-flow-logs.tf
│       ├── vpc-tgw-routes.tf
│       └── .terraform.lock.hcl
├── modules/
│   └── network/
│       ├── main.tf
│       ├── variables.tf
│       ├── outputs.tf
│       └── versions.tf
├── .gitignore
├── .tflint.hcl
├── LICENSE
└── README.md
```

## 10. Deployment Instructions

### Configuration inputs

The environment exposes these Terraform variables in `variables.tf`:

| Variable | Default | Purpose |
|---|---|---|
| `region` | `ap-south-1` | AWS deployment region |
| `instance_type` | `t3.micro` | EC2 validation instance size |
| `project_tag` | `Hub-and-Spoke` | Common project tag |

Override defaults with `-var` arguments or a `terraform.tfvars` file.

### Prerequisites

-   An AWS account.
-   AWS CLI configured with appropriate credentials.
-   Terraform CLI version 1.5.0 or later.
-   Appropriate IAM permissions to provision the required AWS resources.

Run the following commands from the repository root unless a different
directory is specified.

### Important state migration note

This revision changes Terraform resource addresses by replacing the original
three-VPC module with three instances of a reusable module and by moving VPC
route tables into that module. If an older state file still exists, do not
apply this revision directly against it. Back up the state and either destroy
the old deployment with the old configuration first, or write and review
appropriate `moved` blocks/state moves before applying.

### Initialize Terraform

``` bash
cd environments/dev
terraform init
```

### Format Configuration

From the repository root, check formatting across the root module and
child module directories:

``` bash
cd ../..
terraform fmt -check -recursive
```

To apply formatting instead of checking it, use
`terraform fmt -recursive`.

### Validate Configuration

``` bash
cd environments/dev
terraform validate
```

### Run TFLint

Run TFLint from the environment directory:

``` bash
tflint --config=../../.tflint.hcl --init
tflint --config=../../.tflint.hcl
```

### Review Infrastructure Plan

``` bash
terraform plan
```

### Deploy Infrastructure

After reviewing the plan, confirming permissions, and checking the
expected AWS costs:

``` bash
terraform apply
```

Review all resource changes before approving the deployment.

### Destroy Infrastructure

After completing testing, remove the Terraform-managed resources:

``` bash
terraform destroy
```

Review all proposed resource changes before approving destruction.

## 11. How I Tested

The following checks are intended to make the network validation repeatable.
Capture the actual command output in `docs/validation/` when running the
infrastructure. Do not treat a command being listed here as proof that it
has already been executed.

| Check | Example command / evidence | What it proves | What it does not prove |
|---|---|---|---|
| Terraform formatting | `terraform fmt -check -recursive` | Terraform files are formatted | AWS resources work |
| Terraform validation | `terraform validate` from `environments/dev` | Configuration is structurally valid | Provider-side deployment succeeds |
| TGW route inspection | `aws ec2 search-transit-gateway-routes --transit-gateway-route-table-id "$TGW_ROUTE_TABLE_ID" --filters Name=state,Values=active` | Active routes in the selected TGW route table | End-to-end application reachability |
| Private instance access | Save the successful `aws ec2-instance-connect ssh ...` command and terminal output | The selected private EC2 instance can be reached through its EICE path | Other instances or protocols are reachable |
| ICMP connectivity | Save source/destination instance details and `ping` output | ICMP behavior for that exact source/destination pair | All TCP/UDP traffic is allowed or denied |
| Reachability Analyzer | Save the analysis ID, status and explanation for Prod-to-Dev and Prod-to-Shared paths | AWS network configuration reachability for the selected ENIs and protocol | Application health or runtime service behavior |
| TGW Flow Logs | Run the Logs Insights query below and save the result | TGW flow records report packet-loss fields for observed traffic | A missing record alone proves a route was blocked |

### CloudWatch Logs Insights query

The TGW Flow Log format in this project emits the following five fields:
`tgw-id`, `srcaddr`, `dstaddr`, `packets-lost-no-route`, and
`packets-lost-blackhole`.

```sql
fields @timestamp, @message
| parse @message "* * * * *" as tgw_id, srcaddr, dstaddr, packets_lost_no_route, packets_lost_blackhole
| filter toNumber(packets_lost_no_route) > 0
    or toNumber(packets_lost_blackhole) > 0
| sort @timestamp desc
```

### Reachability Analyzer evidence

Create paths using the source and destination network interfaces of the
test instances, select the protocol/port being tested, start the analysis,
and save the result and explanation. Run separate analyses for:

- Production source ENI to Development destination ENI (expected not reachable
  under the intended route design).
- Production source ENI to Shared Services destination ENI (expected reachable
  at the network layer, subject to the selected protocol and security rules).

### Temporary route experiment

If temporarily adding a Production-to-Development route to demonstrate a
TGW `no-route` drop, record the original route table state first. Add only
the temporary route required for the experiment, capture the resulting
Flow Log evidence, and remove the route immediately afterwards. Do not leave
the temporary route in the final architecture.

## 12. Continuous Integration

GitHub Actions runs Terraform formatting, initialization, validation, and
TFLint for changes affecting the Terraform environment, network module,
TFLint configuration, or workflow itself.

Workflow file: `.github/workflows/terraform-validation.yml`.

The workflow does not run `terraform apply` and does not create AWS resources.
It validates configuration only.

## 13. Network Validation

The deployed infrastructure was validated through connectivity tests,
Transit Gateway route inspection, and CloudWatch Flow Logs.

### Validation Results
| Test | Expected Result | Actual Result |
|---|---|---|
| Production ↔ Shared Services | Connectivity allowed | Successful |
| Development ↔ Shared Services | Connectivity allowed | Successful |
| Production ↔ Development | Direct connectivity restricted | Blocked |
| VPC Flow Logs | Traffic records visible | Verified in CloudWatch |
| Private EC2 access | Access through EC2 Instance Connect Endpoints | Tested |
| Transit Gateway routing | Explicit routes and associations | Verified |

The Production and Development VPCs communicated with the Shared
Services VPC, while direct Production-to-Development communication was
restricted by the Transit Gateway routing design.

Connectivity testing confirmed the intended network segmentation.

## 14. Project Evidence

The following screenshots document the AWS infrastructure deployed and
tested during this project.

### 12.1 VPC Network

-   [VPC Overview](docs/screenshots/01-VPC-Network/VPCs.png)
-   [Subnet Configuration](docs/screenshots/01-VPC-Network/Subnets.png)

### 12.2 Transit Gateway Architecture

-   [Transit Gateway
    Overview](docs/screenshots/02-Transit-Gateway/Transit-Gateway.png)
-   [Transit Gateway
    Attachments](docs/screenshots/02-Transit-Gateway/TGW-Attachments.png)
-   [Production Route
    Table](docs/screenshots/02-Transit-Gateway/TGW-Production-Route-Table.png)
-   [Development Route
    Table](docs/screenshots/02-Transit-Gateway/TGW-Development-Route-Table.png)
-   [Shared Services Route
    Table](docs/screenshots/02-Transit-Gateway/TGW-Shared-Services-Route-Table.png)
-   [Production Route Table
    Association](docs/screenshots/02-Transit-Gateway/TGW-Production-Route-Table-Association.png)
-   [Development Route Table
    Association](docs/screenshots/02-Transit-Gateway/TGW-Development-Route-Table-Association.png)
-   [Shared Services Route Table
    Association](docs/screenshots/02-Transit-Gateway/TGW-Shared-Services-Route-Table-Association.png)
-   [Production Route
    Entries](docs/screenshots/02-Transit-Gateway/Production-Route-Table-Routes.png)
-   [Development Route
    Entries](docs/screenshots/02-Transit-Gateway/Development-Route-Table-Routes.png)
-   [Shared Services Route
    Entries](docs/screenshots/02-Transit-Gateway/Shared-Services-Route-Table-Routes.png)

### 12.3 EC2 and Security Groups

-   [EC2
    Instances](docs/screenshots/03-EC2-and-Security-Groups/EC2-Instances.png)
-   [EC2 Instance Connect
    Endpoints](docs/screenshots/03-EC2-and-Security-Groups/EC2-Instance-Connect-Endpoints.png)
-   [Security
    Groups](docs/screenshots/03-EC2-and-Security-Groups/Security-Groups.png)
-   [VPC Route Tables
    Overview](docs/screenshots/03-EC2-and-Security-Groups/VPC-Route-Tables.png)

### 12.4 CloudWatch VPC Flow Logs

The following screenshots show sample network traffic records captured
by VPC Flow Logs in CloudWatch. During the latest deployment, VPC Flow
Logs and Transit Gateway Flow Logs were both configured and verified.
Additional TGW Flow Logs records were inspected using CloudWatch Logs
Insights.

-   [Flow Logs Record
    01](docs/screenshots/04-CloudWatch-Flow-Logs/CloudWatch-Flow-Logs-01.png)
-   [Flow Logs Record
    02](docs/screenshots/04-CloudWatch-Flow-Logs/CloudWatch-Flow-Logs-02.png)
-   [Flow Logs Record
    03](docs/screenshots/04-CloudWatch-Flow-Logs/CloudWatch-Flow-Logs-03.png)
-   [Flow Logs Record
    04](docs/screenshots/04-CloudWatch-Flow-Logs/CloudWatch-Flow-Logs-04.png)
-   [Flow Logs Record
    05](docs/screenshots/04-CloudWatch-Flow-Logs/CloudWatch-Flow-Logs-05.png)
-   [Flow Logs Record
    06](docs/screenshots/04-CloudWatch-Flow-Logs/CloudWatch-Flow-Logs-06.png)
-   [Flow Logs Record
    07](docs/screenshots/04-CloudWatch-Flow-Logs/CloudWatch-Flow-Logs-07.png)
-   [Flow Logs Record
    08](docs/screenshots/04-CloudWatch-Flow-Logs/CloudWatch-Flow-Logs-08.png)

## 15. Cost Considerations

AWS networking resources can generate charges even when workloads are
idle.

Resources requiring particular cost attention include:

-   Transit Gateway and attachment processing.
-   EC2 Instance Connect Endpoints.
-   EC2 instances.
-   VPC Flow Logs and CloudWatch log ingestion and storage.

Review AWS pricing for the selected region before deployment and remove
unused resources when they are no longer required.

## 16. Infrastructure Cleanup

After completing deployment and validation, the infrastructure was
destroyed using Terraform.

- Terraform destroy completed successfully.
- 79 resources destroyed.
- Terraform state list returned no remaining managed resources.
- All six EC2 instances were verified as terminated.
- Transit Gateway was verified as deleted.
- No project VPCs remained in the deployment region.

AWS resource states were checked separately after Terraform destruction.
Billing should still be reviewed for any delayed or unrelated charges.

## 17. Future Enhancements

Potential improvements include:

-   Reusable modules for additional infrastructure components.
-   Remote Terraform state management using Amazon S3.
-   Automated infrastructure deployment using GitHub Actions.
-   GitHub Actions authentication using AWS IAM OIDC.
-   Automated infrastructure cost monitoring and FinOps controls.
-   Expanded observability and security monitoring.

## 18. License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.


## 19. Author

**Bara Bawdri Saivammsi**

Aspiring Cloud Engineer \| AWS \| Terraform \| Linux

**Project:** AWS Multi-VPC Hub-and-Spoke Network Architecture

**Cloud Platform:** Amazon Web Services(AWS)

**Infrastructure as Code:** Terraform

**GitHub:** [SaivammsiBara](https://github.com/SaivammsiBara)

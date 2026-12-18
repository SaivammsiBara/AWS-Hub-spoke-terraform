# AWS Hub-and-Spoke — Deployment and Infrastructure Validation

## 1. Environment

| Property | Value |
|---|---|
| AWS Region | `ap-south-1` (Mumbai) |
| Terraform workspace | `default` |
| Terraform version | `1.17.1` |
| Architecture | Production and Development spokes with Shared Services hub |
| Inter-VPC connectivity | AWS Transit Gateway |
| Private instance access | EC2 Instance Connect Endpoint (EICE) |
| Logging | VPC Flow Logs and Transit Gateway Flow Logs |

## 2. Terraform deployment evidence

### Terraform Plan

The deployment plan reported:

```text
Plan: 79 to add, 0 to change, 0 to destroy.
```

### Terraform Apply

The December 18, 2026 deployment was successfully applied using Terraform.

After deployment, the Terraform state contained 83 entries:
- 79 managed resources
- 4 data sources

The Terraform state file was last modified on December 18, 2026, at 10:11 AM.

The subsequent AWS CLI inspections confirmed that the networking, compute, endpoint, and logging resources were deployed.
### Representative entries from `terraform state list`

```text
aws_cloudwatch_log_group.tgw_flow_logs
aws_cloudwatch_log_group.vpc_flow_logs
aws_ec2_instance_connect_endpoint.this["development"]
aws_ec2_instance_connect_endpoint.this["production"]
aws_ec2_instance_connect_endpoint.this["shared_services"]
aws_ec2_transit_gateway.hub
aws_ec2_transit_gateway_route_table.this["development"]
aws_ec2_transit_gateway_route_table.this["production"]
aws_ec2_transit_gateway_route_table.this["shared_services"]
aws_ec2_transit_gateway_vpc_attachment.this["development"]
aws_ec2_transit_gateway_vpc_attachment.this["production"]
aws_ec2_transit_gateway_vpc_attachment.this["shared_services"]
aws_flow_log.tgw
aws_flow_log.vpc["development"]
aws_flow_log.vpc["production"]
aws_flow_log.vpc["shared_services"]
aws_instance.this["development_1"]
aws_instance.this["development_2"]
aws_instance.this["production_1"]
aws_instance.this["production_2"]
aws_instance.this["shared_services_1"]
aws_instance.this["shared_services_2"]
module.vpc["development"].aws_vpc.this
module.vpc["production"].aws_vpc.this
module.vpc["shared_services"].aws_vpc.this
```

This confirms that Terraform state includes the major networking, compute, endpoint, and logging resources.

## 3. VPC inventory

| VPC | CIDR | VPC ID |
|---|---|---|
| Production | `10.0.0.0/16` | `vpc-041ba87ecb19cccc7` |
| Development | `10.1.0.0/16` | `vpc-083f2d77ee236f884` |
| Shared Services | `10.2.0.0/16` | `vpc-04216e013c5f1fa33` |

Each VPC contains two private subnets, distributed across `ap-south-1a` and `ap-south-1b`.

## 4. EC2 inventory

The following command retrieved the project EC2 inventory:

```bash
aws ec2 describe-instances \
  --region ap-south-1 \
  --filters "Name=tag:Project,Values=Hub-and-Spoke" \
            "Name=instance-state-name,Values=running" \
  --query 'Reservations[].Instances[].{Name:Tags[?Key==`Name`]|[0].Value,InstanceId:InstanceId,PrivateIP:PrivateIpAddress,VPC:VpcId,Subnet:SubnetId,AZ:Placement.AvailabilityZone,State:State.Name}' \
  --output table
```

The captured output showed six instances in the `running` state:

| Instance | Instance ID | Private IP | VPC ID | Availability Zone |
|---|---|---|---|---|
| Production-EC2-1 | `i-0bf5865a7beac46d4` | `10.0.1.95` | `vpc-041ba87ecb19cccc7` | ap-south-1a |
| Production-EC2-2 | `i-027b8993d34330bce` | `10.0.2.43` | `vpc-041ba87ecb19cccc7` | ap-south-1b |
| Development-EC2-1 | `i-0e4edf5065b3bb310` | `10.1.1.249` | `vpc-083f2d77ee236f884` | ap-south-1a |
| Development-EC2-2 | `i-0890493f77e770f92` | `10.1.2.178` | `vpc-083f2d77ee236f884` | ap-south-1b |
| Shared-Services-EC2-1 | `i-0662212ba87070068` | `10.2.1.253` | `vpc-04216e013c5f1fa33` | ap-south-1a |
| Shared-Services-EC2-2 | `i-055d814ef282f033e` | `10.2.2.127` | `vpc-04216e013c5f1fa33` | ap-south-1b |

All six instances used private IP addresses for the tests. No public IP address was needed for the tested private connectivity.

## 5. EC2 Instance Connect Endpoints

The following command inspected the EICE endpoints:

```bash
aws ec2 describe-instance-connect-endpoints \
  --region ap-south-1 \
  --query 'InstanceConnectEndpoints[].{ID:InstanceConnectEndpointId,VPC:VpcId,State:State,Subnet:SubnetId,SG:SecurityGroups}' \
  --output table
```

The three endpoints were reported in `create-complete` state:

| VPC | Endpoint ID | Subnet ID | State |
|---|---|---|---|
| Development | `eice-0d70d1fd3aebc0260` | `subnet-0646b0b8d81c29fa5` | create-complete |
| Production | `eice-09a4ec6311ed8d213` | `subnet-0401ca6900be4b210` | create-complete |
| Shared Services | `eice-0a76e2b036d3dc2f0` | `subnet-0b908cfa0dcce42e9` | create-complete |

The endpoint Security Groups were separately inspected. Their IDs were:

```text
Development:     sg-021575a53b72448c0
Production:      sg-0cb3651b5173c704c
Shared Services: sg-084e2a8df74a0e032
```

The inspected rules allow the EICE Security Groups to send SSH traffic to their corresponding EC2 Security Groups, with matching inbound SSH permissions on the EC2 Security Groups.

**Access design:** EICE was used to establish SSH access to private EC2 instances without requiring public IP addresses.

## 6. Security Group validation

The EC2 Security Group ingress rules were inspected using:

```bash
aws ec2 describe-security-groups \
  --region ap-south-1 \
  --group-ids sg-043ca5fb873dabdfc sg-0c1b606543f085523 sg-0be52c2b56cf20f45 \
  --query 'SecurityGroups[].{GroupId:GroupId,Ingress:IpPermissions}' \
  --output json
```

The relevant ICMP rules were:

### Production EC2 Security Group — `sg-043ca5fb873dabdfc`

```text
ICMP from 10.2.0.0/16  — Shared Services
ICMP from 10.0.0.0/16  — Production VPC
SSH from Production EICE Security Group
```

### Development EC2 Security Group — `sg-0be52c2b56cf20f45`

```text
ICMP from 10.2.0.0/16  — Shared Services
ICMP from 10.1.0.0/16  — Development VPC
SSH from Development EICE Security Group
```

### Shared Services EC2 Security Group — `sg-0c1b606543f085523`

```text
ICMP from 10.0.0.0/16  — Production
ICMP from 10.1.0.0/16  — Development
ICMP from 10.2.0.0/16  — Shared Services VPC
SSH from Shared Services EICE Security Group
```

The rules permit the tested intra-VPC and spoke-to-hub ICMP paths. They do not include a direct Production-to-Development ICMP permission on either spoke's EC2 Security Group.

## 7. Transit Gateway and route-table validation

The Transit Gateway ID was:

```text
tgw-0f27b9167575853bf
```

All three VPC attachments were reported as `available`:

| VPC | Attachment ID | State |
|---|---|---|
| Shared Services | `tgw-attach-043aaed6642196a9e` | available |
| Development | `tgw-attach-05fc4427d52fb3373` | available |
| Production | `tgw-attach-0b8fea1f6ac51e46a` | available |

### Route-table associations

| Transit Gateway route table | Associated attachment |
|---|---|
| `tgw-rtb-00aa26295ba6b2f86` | Production |
| `tgw-rtb-0a24e5c4c86133bc6` | Development |
| `tgw-rtb-0ed95f98fd902fcd6` | Shared Services |

The associations were reported as `associated`.

### Active route entries

**Production route table — `tgw-rtb-00aa26295ba6b2f86`**

```text
Destination: 10.2.0.0/16
Target:      tgw-attach-043aaed6642196a9e (Shared Services)
State:       active
Type:        static
```

**Development route table — `tgw-rtb-0a24e5c4c86133bc6`**

```text
Destination: 10.2.0.0/16
Target:      tgw-attach-043aaed6642196a9e (Shared Services)
State:       active
Type:        static
```

**Shared Services route table — `tgw-rtb-0ed95f98fd902fcd6`**

```text
Destination: 10.0.0.0/16
Target:      tgw-attach-0b8fea1f6ac51e46a (Production)
State:       active
Type:        static

Destination: 10.1.0.0/16
Target:      tgw-attach-05fc4427d52fb3373 (Development)
State:       active
Type:        static
```

**Routing interpretation:** Each spoke has a route to Shared Services. Shared Services has routes back to both spokes. There is no direct Production-to-Development or Development-to-Production route in the inspected route tables.

## 8. VPC Flow Logs validation

Three VPC Flow Logs were inspected. All were `ACTIVE` with delivery status `SUCCESS`, and all were configured for traffic type `ALL`.

| VPC | Flow Log ID | Status | Delivery |
|---|---|---|---|
| Shared Services | `fl-012f78e08506aecb8` | ACTIVE | SUCCESS |
| Production | `fl-0e5d980a040f22954` | ACTIVE | SUCCESS |
| Development | `fl-09f83db5efde76a7b` | ACTIVE | SUCCESS |

**CloudWatch log group:** `/aws/vpc/flowlogs/hub-and-spoke`

A representative retrieved Production ENI record showed accepted SSH traffic:

```text
2 265193793229 eni-009ceb28815074959 10.0.1.29 10.0.1.95 38331 22 6 6 448 1797571870 1797571870 ACCEPT OK
2 265193793229 eni-009ceb28815074959 10.0.1.95 10.0.1.29 22 38331 6 4 280 1797571870 1797571870 ACCEPT OK
```

The relevant fields show source IP, destination IP, source port, destination port, protocol, packet/byte counts, action and log status. Protocol `6` is TCP, and destination port `22` is SSH.

Representative ICMP records included:

```text
2 265193793229 eni-009ceb28815074959 10.0.2.43 10.0.1.95 0 0 1 2 168 1797570570 1797570571 ACCEPT OK
2 265193793229 eni-009ceb28815074959 10.0.1.95 10.0.2.43 0 0 1 2 168 1797570570 1797570571 ACCEPT OK
2 265193793229 eni-009ceb28815074959 10.2.1.253 10.0.1.95 0 0 1 3 252 1797570653 1797570654 ACCEPT OK
2 265193793229 eni-009ceb28815074959 10.0.1.95 10.2.1.253 0 0 1 3 252 1797570653 1797570654 ACCEPT OK
```

Protocol `1` is ICMP. These records show accepted traffic for the inspected Production same-VPC and Production–Shared Services paths.

**Interpretation:** The retrieved VPC Flow Log records provide supporting evidence for accepted SSH and ICMP traffic. These representative records are not intended to represent every flow generated during testing.

## 9. Transit Gateway Flow Logs validation

The Transit Gateway Flow Log was inspected and reported:

| Property | Value |
|---|---|
| Flow Log ID | `fl-0c9f5cf96deba613a` |
| Transit Gateway ID | `tgw-0f27b9167575853bf` |
| Status | ACTIVE |
| Delivery status | SUCCESS |
| CloudWatch log group | `/aws/tgw/flowlogs/hub-and-spoke` |

The configured log format was retrieved from the Flow Log configuration:

```text
${tgw-id} ${srcaddr} ${dstaddr} ${packets-lost-no-route} ${packets-lost-blackhole}
```

Representative retrieved records:

```text
tgw-0f27b9167575853bf 10.0.1.95 10.2.1.253 0 0
tgw-0f27b9167575853bf 10.2.1.253 10.0.1.95 0 0
```

These records show Production and Shared Services source/destination addresses. The displayed counters report zero packets lost due to no route and zero packets lost due to a blackhole route.

**Important interpretation:** This configured TGW Flow Log format does not contain an ACCEPT/REJECT action field. It therefore cannot be used to claim that a Security Group rejected a particular flow. The absence of matching Production/Development records in the inspected stream filters is not, by itself, proof of rejection. The route-table configuration, Security Group rules and ICMP test results are the combined evidence for the intended segmentation.

## 10. Deployment validation summary

The deployment and inspection evidence covers:

- Three VPCs, each containing two private subnets across two Availability Zones.
- Six running EC2 instances.
- Three EC2 Instance Connect Endpoints.
- One Transit Gateway and three VPC attachments.
- Three Transit Gateway route tables and their associations.
- Static hub-and-spoke routes.
- EC2 and EICE Security Group rules.
- Three VPC Flow Logs.
- One Transit Gateway Flow Log.
- CloudWatch log groups and retrieved log records.
- Terraform state containing 79 managed resources and 4 data sources.

The eight ICMP connectivity tests and their captured outputs are documented in `CONNECTIVITY-TEST-RESULTS.md`.

## 11. Cleanup and post-destroy verification — completed

The Hub-and-Spoke infrastructure was successfully destroyed using Terraform after reviewing the destroy plan.

### Terraform destroy execution

The destroy plan proposed the following changes:

| Action | Resource count |
|---|---:|
| Add | 0 |
| Change | 0 |
| Destroy | 79 |

The destroy operation was executed using:

```bash
terraform apply destroy.tfplan
```

Terraform confirmed successful completion:

```text
Apply complete! Resources: 0 added, 0 changed, 79 destroyed.
```

### Terraform state verification

After destruction, the Terraform state was inspected using:

```bash
terraform state list
```

The command returned no resources, confirming that the Terraform state was empty.

### AWS-side cleanup verification

The AWS Management Console was manually inspected in the Mumbai region (`ap-south-1`).

The following project resources were confirmed deleted:

1. All three project VPCs and their private subnets.
2. All six EC2 instances.
3. All three EC2 Instance Connect Endpoints.
4. The Transit Gateway and its three VPC attachments.
5. Transit Gateway route tables and associated routes.
6. Project Security Groups and related networking resources.
7. VPC and Transit Gateway Flow Logs.
8. Project CloudWatch log groups.
9. Project-specific IAM logging resources.
10. Project-related Elastic Network Interfaces (ENIs).

No remaining project-related ENIs or infrastructure resources were found during the manual AWS Console verification.

### Final cleanup record

| Check | Status |
|---|---|
| Terraform destroy plan reviewed | Completed |
| Terraform destroy | 79 resources destroyed |
| Terraform state | Empty |
| Project VPCs and subnets | Deleted |
| Project EC2 instances | Deleted |
| EICE endpoints | Deleted |
| Transit Gateway and attachments | Deleted |
| Flow Logs and IAM logging resources | Deleted |
| CloudWatch log groups | Deleted |
| Project-related ENIs | None remaining |
| AWS Console verification | Completed |

**Cleanup conclusion:** The Terraform-managed Hub-and-Spoke deployment was successfully destroyed. Terraform state and manual AWS Console checks confirmed that the project infrastructure was removed from the AWS account.


## 12. Final conclusion

The deployment validation confirms that the Terraform-managed hub-and-spoke infrastructure was provisioned successfully. The inspected route tables and Security Group rules align with the intended architecture. The captured connectivity tests produced the expected results, and VPC and Transit Gateway Flow Logs delivered records successfully.

The project lifecycle is complete. Terraform successfully destroyed all 79 managed resources, the Terraform state was verified empty, and manual AWS Console checks confirmed removal of the project-related infrastructure and its network interfaces. No project infrastructure remains deployed.

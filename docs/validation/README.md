# Validation Evidence

## Validation Report

See [Testing and Validation Report](TESTING-AND-VALIDATION.md)
for the documented deployment checks, network connectivity results,
security validation, Flow Logs observations and infrastructure cleanup.


Store fresh, unedited command output and screenshots from a real deployment
in this directory. Do not add fabricated or reconstructed test transcripts.

Suggested evidence files:

- `terraform-fmt.txt` — output of `terraform fmt -check -recursive`.
- `terraform-validate.txt` — output of `terraform validate`.
- `tgw-production-routes.txt` — output from `search-transit-gateway-routes`.
- `tgw-development-routes.txt` — output from `search-transit-gateway-routes`.
- `tgw-shared-services-routes.txt` — output from `search-transit-gateway-routes`.
- `prod-to-dev-reachability.json` — Reachability Analyzer result.
- `prod-to-shared-reachability.json` — Reachability Analyzer result.
- `prod-to-dev-ping.txt` — terminal transcript including source and destination.
- `prod-to-shared-ping.txt` — terminal transcript including source and destination.
- `tgw-flow-logs-insights.png` — Logs Insights query and matching records.

## Transit Gateway route inspection

Set the route table ID for each environment, then run:

```bash
aws ec2 search-transit-gateway-routes \
  --transit-gateway-route-table-id "$TGW_ROUTE_TABLE_ID" \
  --filters Name=state,Values=active \
  --output json
```

Save each output separately and identify which route table it belongs to.

## Connectivity evidence

Run the test from the actual source EC2 instance and record:
- Source instance ID and private IP.
- Destination instance ID and private IP.
- Protocol and port (ICMP for `ping`).
- Exact command and complete output.

A failed ping alone does not prove that all traffic is blocked. ICMP can be
blocked independently of TCP/UDP, so combine the test with route-table and
Reachability Analyzer evidence.

## Reachability Analyzer

Use the AWS VPC console or the `create-network-insights-path`,
`start-network-insights-analysis`, and `describe-network-insights-analyses`
AWS CLI commands. Select the source and destination ENIs and the protocol
and port being tested. Save the analysis JSON and its explanation.

Expected network-layer outcomes for the intended design:
- Production to Development: not reachable.
- Production to Shared Services: reachable, provided the selected protocol
  is permitted by the security groups and other network controls.

## Transit Gateway Flow Logs

Use the Logs Insights query in the root README's **How I Tested** section.
Save the query and returned records together. For the temporary no-route
experiment, save the original route table output, add only the temporary
route needed for the test, collect the packet-loss evidence, and remove the
temporary route immediately.

Do not claim a test passed until the corresponding output is present here.

# AWS Hub-and-Spoke — Connectivity Test Results

## 1. Test objective and environment

This validation checks whether the deployed network behaves according to the intended hub-and-spoke design:

1. Instances in the same VPC can communicate.
2. Production and Development can communicate with the central Shared Services VPC.
3. Production and Development do not have direct ICMP connectivity to each other.

| Property | Value |
|---|---|
| AWS Region | `ap-south-1` (Mumbai) |
| Network architecture | Production + Development spokes, Shared Services hub |
| Inter-VPC routing | AWS Transit Gateway |
| Instance access | EC2 Instance Connect Endpoint (EICE) |
| Test protocol | ICMP (ping) |

Tests were executed from the source EC2 instance using the destination's private IP address.

## 2. Instance reference

| Alias | Instance | Private IP | VPC |
|---|---|---|---|
| P1 | Production-EC2-1 | `10.0.1.95` | Production |
| P2 | Production-EC2-2 | `10.0.2.43` | Production |
| D1 | Development-EC2-1 | `10.1.1.249` | Development |
| D2 | Development-EC2-2 | `10.1.2.178` | Development |
| S1 | Shared-Services-EC2-1 | `10.2.1.253` | Shared Services |
| S2 | Shared-Services-EC2-2 | `10.2.2.127` | Shared Services |

## 3. Test summary

| Test | Source → Destination | Expected behaviour | Observed result |
|---|---|---|---|
| T01 | D1 → D2 | Same-VPC ICMP allowed | PASS |
| T02 | P1 → P2 | Same-VPC ICMP allowed | PASS |
| T03 | P1 → S1 | Spoke-to-hub ICMP allowed | PASS |
| T04 | S1 → P1 | Hub-to-spoke ICMP allowed | PASS |
| T05 | D1 → S1 | Spoke-to-hub ICMP allowed | PASS |
| T06 | S1 → D1 | Hub-to-spoke ICMP allowed | PASS |
| T07 | P1 → D1 | Direct spoke-to-spoke ICMP unavailable | ISOLATION OBSERVED |
| T08 | D1 → P1 | Direct spoke-to-spoke ICMP unavailable | ISOLATION OBSERVED |

**Overall:** 6 successful connectivity tests and 2 expected isolation observations.

---

## 4. Detailed test evidence

### T01 — Development same-VPC connectivity

**Objective:** Confirm that Development instances in separate private subnets can communicate using their private IP addresses.

- **Source:** D1 — `10.1.1.249`
- **Destination:** D2 — `10.1.2.178`
- **Expected:** ICMP traffic is permitted within the Development VPC.

**Command executed**

```bash
ping -c 4 10.1.2.178
```

**Captured terminal output**

```text
PING 10.1.2.178 (10.1.2.178) 56(84) bytes of data.
64 bytes from 10.1.2.178: icmp_seq=1 ttl=64 time=0.829 ms
64 bytes from 10.1.2.178: icmp_seq=2 ttl=64 time=0.562 ms
64 bytes from 10.1.2.178: icmp_seq=3 ttl=64 time=0.560 ms
64 bytes from 10.1.2.178: icmp_seq=4 ttl=64 time=0.556 ms

--- 10.1.2.178 ping statistics ---
4 packets transmitted, 4 received, 0% packet loss, time 3054ms
rtt min/avg/max/mdev = 0.556/0.626/0.829/0.116 ms
```

**Result: PASS**

All four packets were received. This confirms the tested ICMP path between the two Development instances.

### T02 — Production same-VPC connectivity

**Objective:** Confirm that Production instances in separate private subnets can communicate privately.

- **Source:** P1 — `10.0.1.95`
- **Destination:** P2 — `10.0.2.43`
- **Expected:** ICMP traffic is permitted within the Production VPC.

**Command executed**

```bash
ping -c 4 10.0.2.43
```

**Captured terminal output**

```text
PING 10.0.2.43 (10.0.2.43) 56(84) bytes of data.
64 bytes from 10.0.2.43: icmp_seq=1 ttl=64 time=0.765 ms
64 bytes from 10.0.2.43: icmp_seq=2 ttl=64 time=0.531 ms
64 bytes from 10.0.2.43: icmp_seq=3 ttl=64 time=0.501 ms
64 bytes from 10.0.2.43: icmp_seq=4 ttl=64 time=0.591 ms

--- 10.0.2.43 ping statistics ---
4 packets transmitted, 4 received, 0% packet loss, time 3086ms
rtt min/avg/max/mdev = 0.501/0.597/0.765/0.102 ms
```

**Result: PASS**

All four packets were received. This confirms the tested ICMP path between the Production instances.

### T03 — Production to Shared Services

**Objective:** Verify that the Production spoke can reach the central Shared Services VPC through the Transit Gateway.

- **Source:** P1 — `10.0.1.95`
- **Destination:** S1 — `10.2.1.253`
- **Expected:** The Production-to-Shared Services route and corresponding ICMP permission allow the traffic.

**Command executed**

```bash
ping -c 4 10.2.1.253
```

**Captured terminal output**

```text
PING 10.2.1.253 (10.2.1.253) 56(84) bytes of data.
64 bytes from 10.2.1.253: icmp_seq=1 ttl=63 time=3.93 ms
64 bytes from 10.2.1.253: icmp_seq=2 ttl=63 time=0.394 ms
64 bytes from 10.2.1.253: icmp_seq=3 ttl=63 time=0.427 ms
64 bytes from 10.2.1.253: icmp_seq=4 ttl=63 time=0.377 ms

--- 10.2.1.253 ping statistics ---
4 packets transmitted, 4 received, 0% packet loss, time 3037ms
rtt min/avg/max/mdev = 0.377/1.281/3.928/1.528 ms
```

**Result: PASS**

All four packets were received. This validates the tested Production-to-Shared Services ICMP path through the hub-and-spoke network.

### T04 — Shared Services to Production

**Objective:** Verify the reverse ICMP path from the Shared Services hub to the Production spoke.

- **Source:** S1 — `10.2.1.253`
- **Destination:** P1 — `10.0.1.95`
- **Expected:** Shared Services can reach Production using its configured Transit Gateway route and Security Group permission.

**Command executed**

```bash
ping -c 4 10.0.1.95
```

**Captured terminal output**

```text
PING 10.0.1.95 (10.0.1.95) 56(84) bytes of data.
64 bytes from 10.0.1.95: icmp_seq=1 ttl=63 time=2.98 ms
64 bytes from 10.0.1.95: icmp_seq=2 ttl=63 time=0.390 ms
64 bytes from 10.0.1.95: icmp_seq=3 ttl=63 time=0.419 ms
64 bytes from 10.0.1.95: icmp_seq=4 ttl=63 time=0.431 ms

--- 10.0.1.95 ping statistics ---
4 packets transmitted, 4 received, 0% packet loss, time 3064ms
rtt min/avg/max/mdev = 0.390/1.055/2.980/1.111 ms
```

**Result: PASS**

All four packets were received. Together with T03, this validates ICMP connectivity in both directions between Production and Shared Services.

### T05 — Development to Shared Services

**Objective:** Verify that the Development spoke can reach the central Shared Services VPC through the Transit Gateway.

- **Source:** D1 — `10.1.1.249`
- **Destination:** S1 — `10.2.1.253`
- **Expected:** The Development-to-Shared Services route and corresponding ICMP permission allow the traffic.

**Command executed**

```bash
ping -c 4 10.2.1.253
```

**Captured terminal output**

```text
PING 10.2.1.253 (10.2.1.253) 56(84) bytes of data.
64 bytes from 10.2.1.253: icmp_seq=1 ttl=63 time=4.78 ms
64 bytes from 10.2.1.253: icmp_seq=2 ttl=63 time=0.413 ms
64 bytes from 10.2.1.253: icmp_seq=3 ttl=63 time=0.457 ms
64 bytes from 10.2.1.253: icmp_seq=4 ttl=63 time=0.459 ms

--- 10.2.1.253 ping statistics ---
4 packets transmitted, 4 received, 0% packet loss, time 3044ms
rtt min/avg/max/mdev = 0.413/1.526/4.777/1.876 ms
```

**Result: PASS**

All four packets were received. This validates the tested Development-to-Shared Services ICMP path.

### T06 — Shared Services to Development

**Objective:** Verify the reverse ICMP path from the Shared Services hub to the Development spoke.

- **Source:** S1 — `10.2.1.253`
- **Destination:** D1 — `10.1.1.249`
- **Expected:** Shared Services can reach Development using its configured Transit Gateway route and Security Group permission.

**Command executed**

```bash
ping -c 4 10.1.1.249
```

**Captured terminal output**

```text
PING 10.1.1.249 (10.1.1.249) 56(84) bytes of data.
64 bytes from 10.1.1.249: icmp_seq=1 ttl=63 time=0.763 ms
64 bytes from 10.1.1.249: icmp_seq=2 ttl=63 time=0.428 ms
64 bytes from 10.1.1.249: icmp_seq=3 ttl=63 time=0.416 ms
64 bytes from 10.1.1.249: icmp_seq=4 ttl=63 time=0.417 ms

--- 10.1.1.249 ping statistics ---
4 packets transmitted, 4 received, 0% packet loss, time 3090ms
rtt min/avg/max/mdev = 0.416/0.506/0.763/0.148 ms
```

**Result: PASS**

All four packets were received. Together with T05, this validates ICMP connectivity in both directions between Development and Shared Services.

### T07 — Production to Development isolation

**Objective:** Check that Production cannot directly reach Development over ICMP.

- **Source:** P1 — `10.0.1.95`
- **Destination:** D1 — `10.1.1.249`
- **Expected:** No ICMP replies, consistent with the absence of a direct spoke-to-spoke route and the Production Security Group rules.

**Command executed**

```bash
ping -c 4 -W 2 10.1.1.249
```

**Captured terminal output**

```text
PING 10.1.1.249 (10.1.1.249) 56(84) bytes of data.

--- 10.1.1.249 ping statistics ---
4 packets transmitted, 0 received, 100% packet loss, time 3057ms
```

**Result: ISOLATION OBSERVED**

The command completed and received no ICMP replies. This is consistent with the configured Production route table and Security Group rules. The earlier interrupted attempt was not used as the final evidence.

### T08 — Development to Production isolation

**Objective:** Check the reverse direction to ensure Development cannot directly reach Production over ICMP.

- **Source:** D1 — `10.1.1.249`
- **Destination:** P1 — `10.0.1.95`
- **Expected:** No ICMP replies, consistent with the absence of a direct spoke-to-spoke route and the Development Security Group rules.

**Command executed**

```bash
ping -c 4 -W 2 10.0.1.95
```

**Captured terminal output**

```text
PING 10.0.1.95 (10.0.1.95) 56(84) bytes of data.

--- 10.0.1.95 ping statistics ---
4 packets transmitted, 0 received, 100% packet loss, time 3108ms
```

**Result: ISOLATION OBSERVED**

The command completed and received no ICMP replies. Together with T07, this confirms that direct ICMP communication between the tested Production and Development instances was not observed in either direction.

---

## 5. Interpretation and limitations

The eight tests align with the intended architecture:

- Same-VPC ICMP connectivity works for the tested Production and Development instances.
- Production and Development can reach Shared Services over the tested ICMP paths.
- Direct ICMP connectivity between the tested Production and Development instances was not observed in either direction.

The isolation conclusion is supported by the combination of ping results, Transit Gateway route-table inspection and Security Group inspection.

**Scope limitation:** Ping validates ICMP only. It does not prove that every TCP, UDP or application protocol is isolated. The route tables and Security Group rules should be reviewed when making broader claims about network segmentation.

## 6. Final result

| Category | Result |
|---|---|
| Same-VPC connectivity | Passed |
| Production ↔ Shared Services | Passed |
| Development ↔ Shared Services | Passed |
| Production ↔ Development ICMP | No replies in either direction |
| Total tests | 8 |
| Successful connectivity tests | 6 |
| Expected isolation observations | 2 |

The tested connectivity behaviour is consistent with the intended AWS hub-and-spoke design.

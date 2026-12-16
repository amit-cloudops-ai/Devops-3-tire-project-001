# Three-Tier Web Application on AWS

A production-style 3-tier architecture (Nginx → Tomcat/Java Spring Boot → RDS MySQL) built entirely from scratch on AWS — custom VPC, subnetting, routing, security groups, EC2, and RDS — with a fully working end-to-end login flow.

Inspired by [NotHarshhaa/DevOps-Projects — DevOps-Project-01](https://github.com/NotHarshhaa/DevOps-Projects/tree/master/DevOps-Project-01), rebuilt manually through the AWS Console to understand every layer of the architecture rather than relying on IaC or automation scripts.

---

## What I Built

A 3-tier web application deployed across a custom-built AWS network:

- **Presentation tier** — Nginx reverse proxy in a public subnet
- **Application tier** — Java Spring Boot app running on Tomcat, in a private subnet
- **Data tier** — MySQL on Amazon RDS, in a private subnet with no internet access

Deployed across **2 Availability Zones** for a highly-available network foundation, with strict security group rules so each tier can only talk to the tier next to it.

---

## Architecture
<img width="2720" height="2600" alt="three_tier_aws_architecture" src="https://github.com/user-attachments/assets/74839f7f-3064-4149-8b32-ffb930dab031" />

`![Architecture](three_tier_aws_architecture.png)`



```
                                   Internet
                                       │
                                       ▼
                         ┌─────────────────────────┐
                         │   Internet Gateway (IGW)  │
                         └─────────────┬─────────────┘
                                       │
                    ┌──────────────────┴──────────────────┐
                    │              VPC (10.0.0.0/16)        │
                    │                                        │
      ┌─────────────┼────────────────────────────────────────┼─────────────┐
      │   AZ: us-east-1a                              AZ: us-east-1b        │
      │             │                                        │              │
      │  ┌──────────▼──────────┐              ┌─────────────▼───────────┐  │
      │  │  Public Subnet 1a     │              │   Public Subnet 1b        │  │
      │  │  10.0.1.0/24           │              │   10.0.2.0/24              │  │
      │  │                        │              │                            │  │
      │  │  ┌──────────────────┐ │              │   ┌────────────────────┐ │  │
      │  │  │ Nginx (nginx-tier)│ │              │   │  NAT Gateway 1b     │ │  │
      │  │  │  reverse proxy    │ │              │   └────────────────────┘ │  │
      │  │  └────────┬─────────┘ │              └────────────────────────────┘  │
      │  │           │            │                                              │
      │  │  ┌────────▼─────────┐ │                                              │
      │  │  │  NAT Gateway 1a   │ │                                              │
      │  │  └───────────────────┘ │                                              │
      │  └────────────┬───────────┘                                              │
      │               │                                                          │
      │               ▼                                                          │
      │  ┌────────────────────────┐              ┌────────────────────────────┐ │
      │  │  App Subnet 1a           │              │   App Subnet 1b             │ │
      │  │  10.0.11.0/24              │              │   10.0.12.0/24                │ │
      │  │                          │              │                              │ │
      │  │  ┌────────────────────┐ │              │                              │ │
      │  │  │ Tomcat App (app-tier)│ │              │      (reserved for HA)      │ │
      │  │  │  Spring Boot / Java │ │              │                              │ │
      │  │  └──────────┬──────────┘ │              │                              │ │
      │  └─────────────┼────────────┘              └──────────────────────────────┘ │
      │                │                                                            │
      │                ▼                                                            │
      │  ┌────────────────────────┐              ┌────────────────────────────┐   │
      │  │  Data Subnet 1a           │              │   Data Subnet 1b             │   │
      │  │  10.0.21.0/24              │              │   10.0.22.0/24                 │   │
      │  │                          │              │                              │   │
      │  │  ┌────────────────────┐ │              │                              │   │
      │  │  │  RDS MySQL (Master)│ │              │      (reserved for replica)  │   │
      │  │  └────────────────────┘ │              │                              │   │
      │  └────────────────────────┘              └────────────────────────────────┘   │
      └────────────────────────────────────────────────────────────────────────────────┘

  Request flow:
  Internet → Nginx (public, port 80) → Tomcat/App tier (private, port 8080) → RDS (private, port 3306)
```

**Traffic flow:** Internet → Nginx (reverse proxy, public subnet) → Tomcat/App tier (private subnet, reached only via Nginx) → RDS MySQL (private subnet, reached only via App tier)

---

## AWS Services Used

| Service | Role |
|---|---|
| **VPC** | Isolated network (10.0.0.0/16) spanning 2 AZs |
| **EC2** | Nginx tier + App/Tomcat tier compute (t3.micro, Ubuntu 24.04) |
| **RDS (MySQL)** | Managed database for the data tier, private subnet, no public access |
| **Internet Gateway** | Public internet access for the public subnet |
| **NAT Gateway** | Outbound internet access for the private app tier (patching, package installs) |
| **Security Groups** | Layered least-privilege access control between tiers |
| **Route Tables** | Public/private routing per subnet |

---

## Why This Design

Each tier is isolated so a compromise or failure in one layer doesn't directly expose the others:

- **nginx-sg** — allows inbound 443/80 from the internet, and 22 (SSH) from my IP only
- **app-sg** — allows inbound 8080 only from nginx-sg, and 22 only from nginx-sg (via SSH ProxyJump, no direct internet SSH)
- **db-sg** — allows inbound 3306 only from app-sg — RDS has no route to the internet at all

This means even if the Nginx layer were compromised, the attacker still can't reach the database directly — they'd have to pivot through the app tier, which has its own separate, narrower rule set.

---

## Real Problems I Hit and Fixed

Building this manually (not from a script) surfaced real issues that IaC would have silently papered over:

1. **Tomcat9 doesn't exist on Ubuntu 24.04.** Ubuntu Noble dropped the `tomcat9` package from its repos entirely. Had to switch to `tomcat10` (service name, package name, and Java 17 requirement all changed as a result).

2. **Tomcat 10's default ROOT app shadows deployed WARs.** A default `ROOT/` folder ships with `tomcat10` and takes priority over any WAR you deploy — the app would silently not load until I removed `/var/lib/tomcat10/webapps/ROOT` before every restart.

3. **Dependency conflict on `tomcat-jasper`.** The original `pom.xml` pinned `tomcat-jasper 9.0.31`, which conflicts with Tomcat 10's bundled EL jar (duplicate class fragment error at startup). Removed the dependency block — not needed on Tomcat 10.

4. **Servlet namespace mismatch (`javax` → `jakarta`).** Spring Boot 2.7 compiles against `javax.servlet.*`, but Tomcat 10 requires `jakarta.servlet.*`. Fixed by running every built WAR through Apache's `jakartaee-migration` tool before deployment:
   ```
   java -jar jakartaee-migration-shaded.jar app.war app-migrated.war
   ```

5. **Spring Security default-locked the app.** No `SecurityConfig` existed in the original repo, so Spring Security's default behavior returned 401 on every request. Added a `SecurityConfig` class explicitly permitting the app's routes.

---

## Deployment Pipeline (Manual)

```bash
# On app-tier-1a:
mvn clean package -DskipTests
java -jar jakartaee-migration-shaded.jar target/app.war app-migrated.war
sudo rm -rf /var/lib/tomcat10/webapps/ROOT /var/lib/tomcat10/webapps/ROOT.war
sudo cp app-migrated.war /var/lib/tomcat10/webapps/ROOT.war
sudo systemctl restart tomcat10
```

---

## Validation

Confirmed working end-to-end via browser, not just curl:

- Registered a real user through the app's registration form
- Logged in and received a personalized **"Welcome [email]"** authenticated session
- This proves the full chain: **Nginx → Tomcat → RDS write → RDS read → authenticated session**

Live path tested: `http://<nginx-public-ip>/login`

---

## Next Steps (Not Yet Implemented)

- [ ] Second AZ instances + Auto Scaling Group for real HA (currently single instance per tier)
- [ ] HTTPS/TLS termination (currently HTTP only)
- [ ] CI/CD pipeline (GitHub Actions) instead of manual `mvn`/`scp`/`restart`
- [ ] Infrastructure as Code (Terraform) instead of manual Console setup
- [ ] CloudWatch monitoring + alarms

---

## What I Learned

Building this manually — no Terraform, no scripts, every subnet and security group rule clicked through the Console — forced a much deeper understanding of *why* each piece exists rather than just *what* to type. Debugging the Tomcat 10 / Ubuntu 24.04 / Jakarta namespace issues in particular meant reading actual error logs and stack traces instead of following a tutorial, which is closer to what real infrastructure debugging looks like.

---

*Built by [Amit P M](https://github.com/amit-cloudops-ai)*

# Scalable, Observable E-commerce Backend on AWS (RDS + Datadog)

FastAPI e-commerce API. Reads (`SELECT`) go to an RDS **read replica**, writes go to the RDS **primary**.
Infra is Terraform (`infra/`). Observability is Datadog: Agent, APM, logs, DogStatsD custom metrics, dashboard, monitor.

```
.
├── app/                         API (main.py, db.py, Dockerfile, requirements.txt)
├── seeds/init.sql               schema + seed data
├── docker-compose.yml           local: app + db + datadog-agent
├── docker-compose.cloud.yml     cloud: app + datadog-agent sidecar (used on EC2)
├── infra/                       Terraform: VPC, subnets, IGW, route tables, SGs, RDS primary + replica, EC2, optional Datadog IAM role
├── datadog/dashboard.json       dashboard definition
├── datadog/monitor.json         RDS primary CPU > 80 (5 min) alert
├── scripts/datadog_deploy.py    creates dashboard + monitor, writes URL into submission.json
├── scripts/load_test.py         load generator
├── .env.example  submission.json
```

## 1. Run locally
```bash
cp .env.example .env            # set DD_API_KEY (optional locally)
docker-compose up -d --build
docker ps                       # app + db "healthy"
curl http://localhost:8080/products
curl http://localhost:8080/debug/db-routing
curl -X POST localhost:8080/orders -H "Content-Type: application/json" -d '{"product_id":1,"quantity":2}'
```

## 2. Deploy to AWS
```bash
git push   # infra/ clones repo_url on the EC2 host, so push this repo to GitHub (public) first
cd infra
cp terraform.tfvars.example terraform.tfvars    # set repo_url
export TF_VAR_db_password='AlphaNumeric123'     # no / @ " or spaces
export TF_VAR_dd_api_key='<datadog api key>'
terraform init && terraform validate && terraform apply
```
Outputs give `app_url` and the RDS identifiers (`ecommerce-primary`, `ecommerce-replica`). Wait ~5 min for the replica and the first build.
Check `curl <app_url>/debug/db-routing` → reader shows `"is_replica": true`.

## 3. Datadog
1. Datadog > Integrations > AWS > add account (CloudFormation or manual role). For the Terraform route, copy the External ID into `datadog_external_id` and `terraform apply`, then paste the role ARN (`datadog_integration_role_arn`) into the tile.
2. `export DD_API_KEY=... DD_APP_KEY=... DD_SITE=datadoghq.com && python scripts/datadog_deploy.py`
3. Generate traffic: `python scripts/load_test.py <app_url> 120 20`
4. Confirm `submission.json` has the public dashboard URL (Dashboard > Share > Generate public URL if the script could not).

## 4. Tear down (avoid charges)
```bash
cd infra && terraform destroy
```

Notes: FastAPI APM spans are named `fastapi.request`, so the dashboard queries `trace.fastapi.request.*{service:ecommerce-api}`.
Secrets are only passed via env vars (`.env`, `TF_VAR_*`) and are git-ignored.

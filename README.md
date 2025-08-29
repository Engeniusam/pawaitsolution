# ML Model Trainer – Cloud Deployment

This project demonstrates how to deploy a containerized Python sentiment classifier to Google Cloud Platform (GCP) using Terraform, Docker, and a secure CI/CD pipeline.
It fulfills all infrastructure and DevOps requirements outlined in the assignment.

---

## 🏗️ Architecture Overview

This solution uses the following GCP services:

- **Artifact Registry** – Stores Docker images securely
- **Google Kubernetes Engine (GKE)** – Hosts the containerized app
- **Cloud Build / GitHub Actions** – Automates CI/CD pipeline
- **IAM & Service Accounts** – Manages secure access
- **Cloud Monitoring** – Tracks app health and performance

User → /analyze (Flask API)
        ↓
   Docker Container
        ↓
   Artifact Registry
        ↓
   GKE Cluster (via Terraform)
        ↓
   Kubernetes Deployment (with probes, autoscaling)
        ↓
   Cloud Monitoring + IAM-secured access


---

## 📊 Diagram

![Architecture Diagram](https://i.imgur.com/4qJtD5e.png)

---

## 🧠 Design Decisions

- **Why GKE?**
  Chosen over Cloud Run for fine-grained control, autoscaling, and Kubernetes-native health checks.

- **Security**
  - Docker image uses a non-root user.
  - IAM roles follow least privilege principle.
  - Cloud Function (if used) is not publicly accessible—only callable by Cloud Run.

- **CI/CD Pipeline**
  - GitHub Actions or Cloud Build triggers on push.
  - Builds Docker image → pushes to Artifact Registry → deploys to GKE.
  - Secrets are injected via GitHub Secrets (`GCP_PROJECT_ID`, `GCP_SA_KEY`)—never committed.

---

## 🚀 Setup & Deployment Instructions

### 🔧 Prerequisites

- GCP account with billing enabled
- Terraform, Docker, gcloud CLI installed
- GitHub repo linked to GCP

### 🔐 Secrets Setup

In your GitHub repo settings:

```
GCP_PROJECT_ID = your-project-id
GCP_SA_KEY     = your service account JSON
```

---

## 📁 Project Structure

```
my-python-app/
├── app/
│   ├── main.py
│   └── requirements.txt
├── Dockerfile
├── deployment.yaml
├── service.yaml
├── terraform/
│   ├── main.tf
│   ├── variables.tf
│   └── terraform.tfvars
├── .github/workflows/deploy.yml
├── deploy.sh
└── README.md
```

---

## ⚙️ Configuration

Create `terraform/terraform.tfvars`:

```hcl
project_id   = "pawait"
region       = "us-central1"
zone         = "us-central1-a"
cluster_name = "my-gke-cluster"
github_owner = "Engeniusam"
github_repo  = "pawaitsolution"
```

Update `PROJECT_ID` in:

- `deploy.sh`
- `deployment.yaml`
- GitHub Secrets

---

## 📦 Deployment Steps

```sh
# Authenticate with GCP
gcloud auth login
gcloud config set project your-project-id

# Deploy infrastructure
# Infrastructure as Code (Terraform)

This project uses Terraform to define and manage GCP resources.

---

## Files

- **main.tf**: Main Terraform configuration
- **variables.tf**: Variable definitions
- **terraform.tfvars**: Variable values

---

## Usage

### 1. Initialize Terraform

Run the following command to initialize Terraform:

```sh
terraform init
```

![Terraform Initialization](image-1.png)

### 2. Visualize Planned Resources

To see the resources that will be created, run:

```sh
terraform plan
```

![Terraform Plan](image-2.png)

### 3. Deploy Resources

Apply the configuration to deploy resources:

```sh
terraform apply
```

![Terraform Apply](image-3.png)

---

# Deploy app
chmod +x deploy.sh
./deploy.sh
```

---

## 🔍 Monitoring & Verification

- App exposes `/health` endpoint for readiness checks.
![App healthy](image-4.png)
- Kubernetes `deployment.yaml` includes liveness/readiness probes.
- Use `kubectl get pods` and `kubectl get svc` to verify deployment.
- External IP is printed at the end of `deploy.sh`.

---

## 📋 Useful Commands

```sh
kubectl get pods
kubectl get services
kubectl logs -l app=my-python-app
kubectl rollout status deployment/my-python-app
```

---

## ✅ Status

This repository fulfills:

- [x] Containerization with Docker
- [x] Infrastructure as Code with Terraform
- [x] Secure CI/CD pipeline
- [x] GCP deployment with monitoring
- [x] README with architecture, design, and setup instructions
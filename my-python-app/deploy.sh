#!/bin/bash

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration - UPDATE THESE VALUES
PROJECT_ID="pawait"          # ← CHANGE THIS TO YOUR PROJECT ID
IMAGE_NAME="my-python-app"                # ← App name (can keep or change)
CLUSTER_NAME="my-gke-cluster"             # ← GKE cluster name (can keep or change)
ZONE="us-central1-a"                      # ← GCP zone (change if needed)
DEPLOYMENT_NAME="my-python-app"           # ← Kubernetes deployment name
SERVICE_NAME="my-python-app-service"      # ← Kubernetes service name

# Functions for colored output
log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

log_step() {
    echo -e "\n${BLUE}🚀 $1${NC}"
}

# Function to check if command exists
check_command() {
    if ! command -v $1 &> /dev/null; then
        log_error "$1 is not installed. Please install $1 first."
        exit 1
    fi
}

# Function to check if gcloud is authenticated
check_gcloud_auth() {
    if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" | grep -q "."; then
        log_error "Not authenticated with gcloud. Run: gcloud auth login"
        exit 1
    fi
}

# Function to wait for user input
confirm_action() {
    read -p "Continue? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log_info "Deployment cancelled."
        exit 0
    fi
}

# Cleanup function
cleanup() {
    log_info "Cleaning up temporary files..."
    # Add any cleanup commands here if needed
}

# Set trap for cleanup on exit
trap cleanup EXIT

# Main deployment function
main() {
    echo "=================================================="
    echo "🚀 GCP Kubernetes Deployment Script"
    echo "=================================================="
    echo "Project ID: $PROJECT_ID"
    echo "Image Name: $IMAGE_NAME"
    echo "Cluster: $CLUSTER_NAME"
    echo "Zone: $ZONE"
    echo "=================================================="

    # Check if configuration is updated
    if [[ "$PROJECT_ID" == "your-gcp-project-id" ]]; then
        log_error "Please update PROJECT_ID in this script with your actual GCP project ID!"
        exit 1
    fi

    log_step "Step 1: Checking Prerequisites"

    # Check required commands
    check_command "gcloud"
    check_command "kubectl"
    check_command "docker"

    # Check gcloud authentication
    check_gcloud_auth

    # Set gcloud project
    log_info "Setting gcloud project to $PROJECT_ID"
    gcloud config set project $PROJECT_ID

    log_success "Prerequisites check completed"

    log_step "Step 2: Building Docker Image"

    # Check if Dockerfile exists
    if [[ ! -f "Dockerfile" ]]; then
        log_error "Dockerfile not found in current directory!"
        exit 1
    fi

    log_info "Building Docker image: gcr.io/$PROJECT_ID/$IMAGE_NAME:latest"
    if docker build -t "gcr.io/$PROJECT_ID/$IMAGE_NAME:latest" .; then
        log_success "Docker image built successfully"
    else
        log_error "Docker build failed"
        exit 1
    fi

    log_step "Step 3: Pushing Image to Google Container Registry"

    # Configure Docker for GCR
    log_info "Configuring Docker for Google Container Registry"
    gcloud auth configure-docker --quiet

    log_info "Pushing image to GCR..."
    if docker push "gcr.io/$PROJECT_ID/$IMAGE_NAME:latest"; then
        log_success "Image pushed successfully to GCR"
    else
        log_error "Failed to push image to GCR"
        exit 1
    fi

    log_step "Step 4: Connecting to GKE Cluster"

    log_info "Getting GKE cluster credentials"
    if gcloud container clusters get-credentials $CLUSTER_NAME --zone $ZONE --project $PROJECT_ID; then
        log_success "Connected to GKE cluster: $CLUSTER_NAME"
    else
        log_error "Failed to connect to GKE cluster. Make sure cluster exists."
        log_info "Create cluster with: gcloud container clusters create $CLUSTER_NAME --zone $ZONE --num-nodes=2"
        exit 1
    fi

    log_step "Step 5: Preparing Kubernetes Manifests"

    # Check if Kubernetes files exist
    if [[ ! -f "deployment.yaml" ]]; then
        log_error "deployment.yaml not found!"
        exit 1
    fi

    if [[ ! -f "service.yaml" ]]; then
        log_error "service.yaml not found!"
        exit 1
    fi

    # Create temporary files with updated PROJECT_ID
    log_info "Updating PROJECT_ID in deployment.yaml"
    sed "s/PROJECT_ID/$PROJECT_ID/g" deployment.yaml > deployment-temp.yaml

    log_success "Kubernetes manifests prepared"

    log_step "Step 6: Deploying to Kubernetes"

    log_info "Applying deployment configuration..."
    if kubectl apply -f deployment-temp.yaml; then
        log_success "Deployment configuration applied"
    else
        log_error "Failed to apply deployment"
        exit 1
    fi

    log_info "Applying service configuration..."
    if kubectl apply -f service.yaml; then
        log_success "Service configuration applied"
    else
        log_error "Failed to apply service"
        exit 1
    fi

    log_step "Step 7: Waiting for Deployment"

    log_info "Waiting for deployment to be ready (this may take a few minutes)..."
    if kubectl rollout status deployment/$DEPLOYMENT_NAME --timeout=300s; then
        log_success "Deployment is ready!"
    else
        log_error "Deployment failed to become ready"
        log_info "Check pod status with: kubectl get pods -l app=$DEPLOYMENT_NAME"
        exit 1
    fi

    log_step "Step 8: Getting Service Information"

    log_info "Getting service details..."
    kubectl get services $SERVICE_NAME

    # Get external IP (for LoadBalancer type)
    log_info "Waiting for external IP (this may take a few minutes)..."

    EXTERNAL_IP=""
    for i in {1..20}; do
        EXTERNAL_IP=$(kubectl get service $SERVICE_NAME -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")
        if [[ -n "$EXTERNAL_IP" && "$EXTERNAL_IP" != "null" ]]; then
            break
        fi
        log_info "Waiting for external IP... ($i/20)"
        sleep 15
    done

    if [[ -n "$EXTERNAL_IP" && "$EXTERNAL_IP" != "null" ]]; then
        log_success "External IP assigned: $EXTERNAL_IP"
        log_success "Application URL: http://$EXTERNAL_IP"

        # Test the application
        log_info "Testing application health..."
        sleep 10  # Give it a moment to be ready
        if curl -f -s "http://$EXTERNAL_IP" > /dev/null; then
            log_success "Application is responding successfully!"
        else
            log_warning "Application may not be ready yet. Try accessing http://$EXTERNAL_IP in a few minutes."
        fi
    else
        log_warning "External IP not yet assigned. Check with: kubectl get services $SERVICE_NAME"
    fi

    log_step "Deployment Complete!"

    echo "=================================================="
    echo "✅ Deployment Summary"
    echo "=================================================="
    echo "🐳 Docker Image: gcr.io/$PROJECT_ID/$IMAGE_NAME:latest"
    echo "🚢 Kubernetes Cluster: $CLUSTER_NAME"
    echo "📍 Zone: $ZONE"
    echo "🌐 Service: $SERVICE_NAME"
    if [[ -n "$EXTERNAL_IP" && "$EXTERNAL_IP" != "null" ]]; then
        echo "🔗 URL: http://$EXTERNAL_IP"
    fi
    echo "=================================================="

    echo ""
    echo "📋 Useful Commands:"
    echo "• Check pods: kubectl get pods"
    echo "• Check services: kubectl get services"
    echo "• Check logs: kubectl logs -l app=$DEPLOYMENT_NAME"
    echo "• Scale deployment: kubectl scale deployment $DEPLOYMENT_NAME --replicas=5"
    echo "• Update image: kubectl set image deployment/$DEPLOYMENT_NAME $DEPLOYMENT_NAME=gcr.io/$PROJECT_ID/$IMAGE_NAME:new-tag"

    # Clean up temporary files
    rm -f deployment-temp.yaml
}

# Handle script interruption
handle_interrupt() {
    log_warning "\nDeployment interrupted by user"
    cleanup
    exit 1
}

trap handle_interrupt SIGINT

# Check if script is being run from the correct directory
if [[ ! -f "Dockerfile" ]] || [[ ! -f "deployment.yaml" ]]; then
    log_error "Please run this script from the project root directory (where Dockerfile and deployment.yaml are located)"
    exit 1
fi

# Run main deployment
main "$@"
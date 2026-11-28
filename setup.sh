#!/bin/bash

alias k kubectl

# Creates a disposable cluster with kind
kind create cluster --name gitlab --config kind-platform.yaml
k get nodes

# Check current context and create gitlab namespace
k config current-context
k create namespace gitlab

# Create gitlab entities
k apply -f gitlab.volumes.yaml -f gitlab.depl.yaml -f gitlab.service.yaml

# Register gitlab runner secret token
read -rsp "Runner authentication token: " RUNNER_TOKEN
echo

k -n gitlab create secret generic gitlab-runner-auth \
	--from-literal=runner-token="$RUNNER_TOKEN" \
	--from-literal=runner-registration-token=""

# Install gitlab runner with helm
helm repo add gitlab https://charts.gitlab.io
helm repo update gitlab
helm search repo gitlab/gitlab-runner --versions

# version 0.93.4 correspond to app version 19.4.5 and we are using
# gitlab version 19.4.11-ce.0 for the deployment

helm upgrade --install gitlab-runner gitlab/gitlab-runner \
	--namespace gitlab \
	--version 0.93.4 \
	--values gitlab-runner/values.yaml \
	--wait \
	--timeout 5m
